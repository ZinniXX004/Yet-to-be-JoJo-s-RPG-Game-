//! GDExtension boundary. Contains no game rules.
//!
//! Everything crosses as a JSON string: no `#[repr(C)]` structs, pointers or ownership transfer.
//! A schema mismatch is then a parse error, not undefined behavior, and new fields keep the ABI.
//!
//! Every method returns an object with `ok`, and on failure an `error` the UI must show.
//! Godot's JSON has no integer type, so incoming payloads go through [`rpg_core::json_compat`].

use godot::prelude::*;
use rpg_core::{json_compat, Battle, Command};

struct RpgBridge;

#[gdextension]
unsafe impl ExtensionLibrary for RpgBridge {}

/// Serializes a JSON value into a Godot string.
/// The only place that does: godot-rust is pre-1.0, and its string API can change again.
fn json_to_gstring(payload: &serde_json::Value) -> GString {
    GString::from(&payload.to_string())
}

fn error_json(message: &str) -> GString {
    let payload = serde_json::json!({ "ok": false, "error": message });
    json_to_gstring(&payload)
}

/// Turns the floats GDScript writes back into the integers the schema accepts.
fn normalize_incoming(json: &GString, what: &str) -> Result<String, GString> {
    json_compat::normalize_json_str(&json.to_string())
        .map_err(|error| error_json(&format!("malformed {what} json: {error}")))
}

#[derive(GodotClass)]
#[class(init, base = RefCounted)]
pub struct BattleSession {
    battle: Option<Battle>,
}

#[godot_api]
impl BattleSession {
    /// Creates the battle. `config_json` matches `rpg_core::BattleConfig`:
    /// `{ seed, stands, skills, combatants, party, foes }`. Returns `{ ok, version }`, because a
    /// recorded battle only plays back on the rules it was fought with.
    #[func]
    fn create(&mut self, config_json: GString) -> GString {
        let normalized = match normalize_incoming(&config_json, "battle config") {
            Ok(json) => json,
            Err(failure) => return failure,
        };
        match Battle::from_json(&normalized) {
            Ok(battle) => {
                self.battle = Some(battle);
                let version = env!("CARGO_PKG_VERSION");
                json_to_gstring(&serde_json::json!({ "ok": true, "version": version }))
            }
            Err(error) => error_json(&error.to_string()),
        }
    }

    /// Runs the scheduler to the next decision point. Returns `{ ok, phase, events }`.
    /// Events are drained, so calling twice without consuming them loses the first batch.
    #[func]
    fn advance(&mut self) -> GString {
        let Some(battle) = self.battle.as_mut() else {
            return error_json("session not created");
        };
        let phase = battle.advance();
        let payload = serde_json::json!({
            "ok": true,
            "phase": phase,
            "events": battle.take_events(),
        });
        json_to_gstring(&payload)
    }

    /// Submits a command such as `{"kind":"skill","skill":"skill.tempo_halt","target":3}`.
    /// A rejected command leaves the turn with the actor, so the UI can show why and ask again.
    #[func]
    fn submit(&mut self, command_json: GString) -> GString {
        let Some(battle) = self.battle.as_mut() else {
            return error_json("session not created");
        };
        let normalized = match normalize_incoming(&command_json, "command") {
            Ok(json) => json,
            Err(failure) => return failure,
        };
        let command: Command = match serde_json::from_str(&normalized) {
            Ok(command) => command,
            Err(error) => return error_json(&format!("malformed command: {error}")),
        };
        match battle.submit(&command) {
            Ok(()) => {
                let payload = serde_json::json!({
                    "ok": true,
                    "events": battle.take_events(),
                });
                json_to_gstring(&payload)
            }
            Err(reason) => error_json(&reason),
        }
    }

    /// Lets the AI act for the current actor, for enemy turns and auto-battle.
    #[func]
    fn step_with_ai(&mut self) -> GString {
        let Some(battle) = self.battle.as_mut() else {
            return error_json("session not created");
        };
        let phase = battle.step_with_ai();
        let payload = serde_json::json!({
            "ok": true,
            "phase": phase,
            "events": battle.take_events(),
        });
        json_to_gstring(&payload)
    }

    /// Full state snapshot for the HUD, and a complete save: no state lives outside BattleState.
    #[func]
    fn state_json(&self) -> GString {
        let Some(battle) = self.battle.as_ref() else {
            return error_json("session not created");
        };
        match serde_json::to_string(battle.state()) {
            Ok(json) => GString::from(&json),
            Err(error) => error_json(&error.to_string()),
        }
    }

    /// The next `count` turns as indices into the state's combatants: `{ ok, order }`.
    /// Ask here, because a copy of the scheduler in GDScript would drift from the core.
    #[func]
    fn turn_order(&self, count: u32) -> GString {
        let Some(battle) = self.battle.as_ref() else {
            return error_json("session not created");
        };
        let payload = serde_json::json!({
            "ok": true,
            "order": battle.turn_order(count as usize),
        });
        json_to_gstring(&payload)
    }
}
