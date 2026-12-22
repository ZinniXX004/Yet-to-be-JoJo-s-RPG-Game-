//! `rpg_core`: deterministic, engine-agnostic turn-based battle simulation.
//!
//! 1. No engine types: this crate builds and tests without Godot.
//! 2. No ambient state: the RNG lives in [`BattleState`]; no clock, no threads, no float math.
//! 3. No content in code: everything comes from `data/*.json` via [`Database`].
//!
//! So the same seed and the same [`Command`]s always produce the same [`Event`]s.
//! Replays, tests and the balance harness in [`sim`] depend on that.

pub mod ai;
pub mod battle;
pub mod command;
pub mod data;
pub mod event;
pub mod json_compat;
pub mod report;
pub mod resolve;
pub mod rng;
pub mod sim;
pub mod state;

pub use battle::{Battle, BattleConfig, BattleOutcome, Phase};
pub use command::Command;
pub use data::{
    AiProfile, CombatantDef, DataError, Database, Effect, Element, Id, Provenance,
    ProvenanceOrigin, SkillDef, StandDef, Stats, StatusKind, TargetKind, Team,
};
pub use event::Event;
pub use json_compat::{normalize_integral_floats, normalize_json_str};
pub use report::{BatchReport, CombatantStats, MatchupReport, WinRateBand};
pub use rng::Rng;
pub use sim::{parse_matchups, run_batch, run_matchup, Matchup};
pub use state::{BattleState, Combatant, Status, TEMPO_THRESHOLD};
