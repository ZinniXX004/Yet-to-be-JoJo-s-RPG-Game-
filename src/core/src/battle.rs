//! The scheduler and the public entry point of the simulation.
//!
//! Each tick every living combatant gains tempo equal to its effective speed, and it acts at
//! [`TEMPO_THRESHOLD`]. Acting subtracts the action's cost, so a heavy skill delays the next turn.
//! Each turn returns [`SP_REGEN_PER_TURN`] to the combatant that took it.
//!
//! [`Battle::advance`] runs until a decision is needed; it never blocks and never calls back.

use serde::{Deserialize, Serialize};

use crate::ai;
use crate::command::Command;
use crate::data::{CombatantDef, DataError, Database, Id, SkillDef, StandDef, StatusKind, Team};
use crate::event::Event;
use crate::resolve;
use crate::state::{BattleState, SP_REGEN_PER_TURN, TEMPO_THRESHOLD};

/// Hard stop on scheduler ticks: a content bug reports a stalemate instead of hanging the game.
const MAX_TICKS: u64 = 100_000;

#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum BattleOutcome {
    PartyWins,
    PartyWipes,
    Stalemate,
}

/// What the simulation needs from the caller next.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(tag = "phase", rename_all = "snake_case")]
pub enum Phase {
    AwaitingCommand { actor: usize },
    Finished { outcome: BattleOutcome },
}

/// Everything needed to start a battle from JSON.
#[derive(Clone, Debug, Deserialize)]
pub struct BattleConfig {
    #[serde(default)]
    pub seed: u64,
    pub stands: Vec<StandDef>,
    pub skills: Vec<SkillDef>,
    pub combatants: Vec<CombatantDef>,
    pub party: Vec<Id>,
    pub foes: Vec<Id>,
}

pub struct Battle {
    db: Database,
    state: BattleState,
    log: Vec<Event>,
    /// Set while a command is expected. Kept on failure, so a rejected command can be retried.
    awaiting: Option<usize>,
    finished: Option<BattleOutcome>,
}

impl Battle {
    pub fn new(db: Database, party: &[Id], foes: &[Id], seed: u64) -> Result<Self, DataError> {
        let state = BattleState::build(&db, party, foes, seed)?;
        Ok(Battle {
            db,
            state,
            log: vec![Event::BattleStarted { seed }],
            awaiting: None,
            finished: None,
        })
    }

    pub fn from_config(config: BattleConfig) -> Result<Self, DataError> {
        let db = Database::new(config.stands, config.skills, config.combatants)?;
        Battle::new(db, &config.party, &config.foes, config.seed)
    }

    pub fn from_json(config_json: &str) -> Result<Self, DataError> {
        let config: BattleConfig = serde_json::from_str(config_json)
            .map_err(|e| DataError::Parse(format!("battle config: {e}")))?;
        Battle::from_config(config)
    }

    pub fn state(&self) -> &BattleState {
        &self.state
    }

    pub fn log(&self) -> &[Event] {
        &self.log
    }

    /// Drains the event log. Events the caller does not consume are lost.
    pub fn take_events(&mut self) -> Vec<Event> {
        std::mem::take(&mut self.log)
    }

    /// Who takes the next `count` turns if everyone takes a full one: the turn order on the screen.
    /// A forecast, so a slow skill, a new freeze or a fallen fighter still changes it.
    pub fn turn_order(&self, count: usize) -> Vec<usize> {
        let mut order = Vec::new();
        if self.check_end().is_some() {
            // Nobody may be left standing, and then no tick would ever bring a turn.
            return order;
        }
        let mut ahead = self.state.clone();
        while order.len() < count {
            let Some(actor) = ready_actor(&ahead) else {
                tick(&mut ahead);
                continue;
            };
            let fighter = &mut ahead.combatants[actor];
            fighter.tempo = fighter.tempo.saturating_sub(TEMPO_THRESHOLD);
            if fighter.has(StatusKind::Stun) {
                fighter
                    .statuses
                    .retain(|status| status.kind != StatusKind::Stun);
            } else {
                order.push(actor);
            }
        }
        order
    }

    /// Runs the scheduler until a command is required or the battle ends.
    pub fn advance(&mut self) -> Phase {
        if let Some(outcome) = self.finished {
            return Phase::Finished { outcome };
        }
        if let Some(actor) = self.awaiting {
            return Phase::AwaitingCommand { actor };
        }

        loop {
            if let Some(outcome) = self.check_end() {
                return self.finish(outcome);
            }
            if self.state.tick >= MAX_TICKS {
                return self.finish(BattleOutcome::Stalemate);
            }

            match ready_actor(&self.state) {
                None => tick(&mut self.state),
                Some(actor) => {
                    if self.state.combatants[actor].has(StatusKind::Stun) {
                        // A stunned actor pays a full turn of tempo, so stun costs time.
                        self.log.push(Event::TurnSkipped {
                            actor,
                            reason: "stun".to_string(),
                        });
                        self.end_turn(actor, TEMPO_THRESHOLD);
                        continue;
                    }
                    self.log.push(Event::TurnStarted {
                        actor,
                        tick: self.state.tick,
                    });
                    self.awaiting = Some(actor);
                    return Phase::AwaitingCommand { actor };
                }
            }
        }
    }

    /// Submits a command for the awaiting actor.
    /// On `Err` the actor keeps the turn, so illegal input never wastes one.
    pub fn submit(&mut self, command: &Command) -> Result<(), String> {
        let actor = self
            .awaiting
            .ok_or_else(|| "no actor is awaiting a command".to_string())?;
        let cost =
            resolve::resolve_command(&self.db, &mut self.state, actor, command, &mut self.log)?;
        self.awaiting = None;
        // Not in `end_turn`: a turn lost to a stun does not repay a freeze.
        self.state.combatants[actor].owed_turn = false;
        self.end_turn(actor, cost);
        Ok(())
    }

    /// Advances one decision point, letting the AI act for whoever is up.
    pub fn step_with_ai(&mut self) -> Phase {
        let phase = self.advance();
        let actor = match phase {
            Phase::AwaitingCommand { actor } => actor,
            Phase::Finished { .. } => return phase,
        };

        let command = ai::choose(&self.db, &mut self.state, actor);
        if let Err(reason) = self.submit(&command) {
            // An AI without a legal move must not stall the scheduler: burn the turn and record why.
            self.log.push(Event::TurnSkipped { actor, reason });
            self.awaiting = None;
            self.end_turn(actor, TEMPO_THRESHOLD);
        }
        self.advance()
    }

    /// Runs an unattended battle to its end. `max_turns` bounds it separately from `MAX_TICKS`.
    pub fn run_to_completion(&mut self, max_turns: u64) -> BattleOutcome {
        while self.finished.is_none() && self.state.turn < max_turns {
            self.step_with_ai();
        }
        if self.finished.is_none() {
            self.finish(BattleOutcome::Stalemate);
        }
        self.finished.unwrap_or(BattleOutcome::Stalemate)
    }

    fn check_end(&self) -> Option<BattleOutcome> {
        match (
            self.state.team_alive(Team::Party),
            self.state.team_alive(Team::Foe),
        ) {
            (false, _) => Some(BattleOutcome::PartyWipes),
            (true, false) => Some(BattleOutcome::PartyWins),
            _ => None,
        }
    }

    fn finish(&mut self, outcome: BattleOutcome) -> Phase {
        if self.finished.is_none() {
            self.finished = Some(outcome);
            self.awaiting = None;
            self.log.push(Event::BattleEnded { outcome });
        }
        Phase::Finished {
            outcome: self.finished.unwrap_or(outcome),
        }
    }

    /// Charges tempo, returns SP and ticks the actor's statuses, all per turn of that combatant.
    /// A turn lost to a stun returns SP too.
    fn end_turn(&mut self, actor: usize, cost: u32) {
        {
            let combatant = &mut self.state.combatants[actor];
            combatant.tempo = combatant.tempo.saturating_sub(cost.max(1));
            combatant.recover_sp(SP_REGEN_PER_TURN);
        }
        self.tick_statuses(actor);
        self.state.turn += 1;
    }

    fn tick_statuses(&mut self, actor: usize) {
        let mut bleed = 0;
        let mut regen = 0;
        let mut expired: Vec<StatusKind> = Vec::new();

        for status in &mut self.state.combatants[actor].statuses {
            match status.kind {
                StatusKind::Bleed => bleed += status.potency.max(1),
                StatusKind::Regen => regen += status.potency.max(1),
                _ => {}
            }
            status.remaining = status.remaining.saturating_sub(1);
            if status.remaining == 0 {
                expired.push(status.kind);
            }
        }
        self.state.combatants[actor]
            .statuses
            .retain(|status| status.remaining > 0);

        for status in expired {
            self.log.push(Event::StatusExpired {
                target: actor,
                status,
            });
        }

        if bleed > 0 {
            // Damage over time has no attacker, so it is not logged as `Damaged`.
            resolve::status_damage(
                &mut self.state,
                actor,
                StatusKind::Bleed,
                bleed,
                &mut self.log,
            );
        }
        if regen > 0 {
            // Regeneration has no healer, so it is not logged as `Healed`.
            let healed = resolve::heal(&mut self.state, actor, regen);
            if healed > 0 {
                self.log.push(Event::StatusHealed {
                    target: actor,
                    status: StatusKind::Regen,
                    amount: healed,
                });
            }
        }
    }
}

fn tick(state: &mut BattleState) {
    state.tick += 1;
    for combatant in &mut state.combatants {
        if !combatant.alive() {
            continue;
        }
        if combatant.tempo_lock > 0 {
            combatant.tempo_lock -= 1;
        } else {
            let speed = combatant.spd().max(1) as u32;
            combatant.tempo = combatant.tempo.saturating_add(speed);
        }
    }
}

/// Highest tempo acts first. Ties break on the lower index, or replay would depend on iteration.
fn ready_actor(state: &BattleState) -> Option<usize> {
    state
        .combatants
        .iter()
        .enumerate()
        .filter(|(_, combatant)| {
            combatant.alive() && combatant.tempo_lock == 0 && combatant.tempo >= TEMPO_THRESHOLD
        })
        .max_by_key(|(index, combatant)| (combatant.tempo, std::cmp::Reverse(*index)))
        .map(|(index, _)| index)
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::data::{AiProfile, Effect, Element, Resistances, Stats, TargetKind};

    fn stats(hp: i32, atk: i32, spd: i32) -> Stats {
        Stats {
            hp,
            sp: 50,
            atk,
            def: 10,
            spd,
            will: 10,
        }
    }

    fn strike() -> SkillDef {
        SkillDef {
            id: resolve::BASIC_ATTACK_ID.to_string(),
            name: "Strike".to_string(),
            description: String::new(),
            sp_cost: 0,
            target: TargetKind::OneEnemy,
            accuracy: 100,
            tempo_cost: TEMPO_THRESHOLD,
            effects: vec![Effect::Damage {
                power: 100,
                element: Element::Physical,
                variance: 0,
            }],
            provenance: None,
        }
    }

    fn combatant(id: &str, team: Team, hp: i32, atk: i32, spd: i32) -> CombatantDef {
        CombatantDef {
            id: id.to_string(),
            name: id.to_string(),
            team,
            stats: stats(hp, atk, spd),
            stand: None,
            skills: vec![resolve::BASIC_ATTACK_ID.to_string()],
            ai: AiProfile::Aggressive,
            // Empty on purpose: resistance is tested in resolve.rs and would only add a variable here.
            resist: Resistances::new(),
            provenance: None,
        }
    }

    fn battle(hero_spd: i32, foe_spd: i32) -> Battle {
        let db = Database::new(
            vec![],
            vec![strike()],
            vec![
                combatant("hero", Team::Party, 200, 100, hero_spd),
                combatant("foe", Team::Foe, 60, 20, foe_spd),
            ],
        )
        .expect("fixture content must be valid");
        Battle::new(db, &["hero".to_string()], &["foe".to_string()], 42)
            .expect("fixture battle must build")
    }

    #[test]
    fn faster_combatant_acts_first() {
        let mut battle = battle(120, 40);
        match battle.advance() {
            Phase::AwaitingCommand { actor } => assert_eq!(actor, 0),
            other => panic!("expected a command request, got {other:?}"),
        }
    }

    #[test]
    fn illegal_command_does_not_consume_the_turn() {
        let mut battle = battle(120, 40);
        let Phase::AwaitingCommand { actor } = battle.advance() else {
            panic!("expected a command request");
        };
        assert!(battle.submit(&Command::Attack { target: 99 }).is_err());
        // Still the same actor's turn: the rejection cost nothing.
        match battle.advance() {
            Phase::AwaitingCommand { actor: again } => assert_eq!(actor, again),
            other => panic!("expected the same actor to retain the turn, got {other:?}"),
        }
    }

    #[test]
    fn battle_reaches_a_decisive_outcome() {
        let mut battle = battle(120, 40);
        assert_eq!(battle.run_to_completion(200), BattleOutcome::PartyWins);
        assert!(matches!(
            battle.log().last(),
            Some(Event::BattleEnded { .. })
        ));
    }

    /// Recovery is per turn taken, not per tick: only the combatant that acted gains SP.
    #[test]
    fn a_turn_returns_sp_to_the_actor_who_took_it_and_to_nobody_else() {
        let mut battle = battle(120, 40);
        let Phase::AwaitingCommand { actor } = battle.advance() else {
            panic!("expected a command request");
        };
        battle.state.combatants[0].sp = 0;
        battle.state.combatants[1].sp = 0;

        battle
            .submit(&Command::Attack { target: 1 })
            .expect("attacking the living foe is legal");

        assert_eq!(
            battle.state.combatants[actor].sp, SP_REGEN_PER_TURN,
            "the actor should recover exactly one turn's worth of SP"
        );
        assert_eq!(
            battle.state.combatants[1].sp, 0,
            "a combatant that never took a turn recovers nothing"
        );
    }

    #[test]
    fn recovery_never_pushes_a_pool_above_where_it_started() {
        let mut battle = battle(120, 40);
        let Phase::AwaitingCommand { actor } = battle.advance() else {
            panic!("expected a command request");
        };
        let full = battle.state.combatants[actor].max_sp;
        battle.state.combatants[actor].sp = full;

        battle
            .submit(&Command::Attack { target: 1 })
            .expect("attacking the living foe is legal");

        assert_eq!(
            battle.state.combatants[actor].sp, full,
            "a full pool must stay at its maximum, not drift above it"
        );
    }

    /// A bleed tick must not name the victim as its own attacker.
    #[test]
    fn bleed_is_attributed_to_the_status_not_to_its_victim() {
        let mut battle = battle(120, 40);
        let Phase::AwaitingCommand { actor } = battle.advance() else {
            panic!("expected a command request");
        };
        assert_eq!(actor, 0, "the fast hero should be up first");

        battle.state.combatants[actor].apply_status(StatusKind::Bleed, 7, 3);
        // Drop the opening events, so the assertions below see only this turn.
        battle.take_events();

        battle
            .submit(&Command::Attack { target: 1 })
            .expect("attacking the living foe is legal");
        let events = battle.take_events();

        assert!(
            events.iter().any(|event| matches!(
                event,
                Event::StatusDamaged {
                    target: 0,
                    status: StatusKind::Bleed,
                    amount: 7,
                }
            )),
            "bleed must report itself as the cause: {events:?}"
        );
        assert!(
            !events.iter().any(|event| matches!(
                event,
                Event::Damaged {
                    actor: 0,
                    target: 0,
                    ..
                }
            )),
            "no event may claim a combatant attacked itself: {events:?}"
        );
    }

    /// A regen tick must not name the carrier as its own healer.
    #[test]
    fn regeneration_is_attributed_to_the_status_not_to_its_carrier() {
        let mut battle = battle(120, 40);
        let Phase::AwaitingCommand { actor } = battle.advance() else {
            panic!("expected a command request");
        };
        assert_eq!(actor, 0, "the fast hero should be up first");

        // Wounded, because healing at full HP emits no event.
        battle.state.combatants[actor].hp = 100;
        battle.state.combatants[actor].apply_status(StatusKind::Regen, 9, 3);
        battle.take_events();

        battle
            .submit(&Command::Attack { target: 1 })
            .expect("attacking the living foe is legal");
        let events = battle.take_events();

        assert!(
            events.iter().any(|event| matches!(
                event,
                Event::StatusHealed {
                    target: 0,
                    status: StatusKind::Regen,
                    amount: 9,
                }
            )),
            "regeneration must report itself as the cause: {events:?}"
        );
        assert!(
            !events
                .iter()
                .any(|event| matches!(event, Event::Healed { .. })),
            "no event may credit a heal nobody performed: {events:?}"
        );
    }

    /// Two combatants too sturdy to finish each other inside a short budget.
    fn standoff() -> Battle {
        let db = Database::new(
            vec![],
            vec![strike()],
            vec![
                combatant("hero", Team::Party, 10_000, 100, 120),
                combatant("foe", Team::Foe, 10_000, 100, 40),
            ],
        )
        .expect("fixture content must be valid");
        Battle::new(db, &["hero".to_string()], &["foe".to_string()], 42)
            .expect("fixture battle must build")
    }

    /// Speed 120 against a threshold of 1000 is ready on the ninth tick.
    #[test]
    fn the_scheduler_counts_the_ticks_before_a_turn() {
        let mut battle = battle(120, 40);
        assert_eq!(battle.advance(), Phase::AwaitingCommand { actor: 0 });
        assert_eq!(battle.state.tick, 9);
        assert!(battle
            .log()
            .iter()
            .any(|event| matches!(event, Event::TurnStarted { actor: 0, tick: 9 })));
    }

    /// Every strike here costs a full turn, so the forecast has to come true, stun and freeze included.
    #[test]
    fn the_turn_order_is_what_happens_when_everyone_takes_full_turns() {
        let mut battle = standoff();
        battle.advance();
        battle.state.combatants[1].apply_status(StatusKind::Stun, 0, 1);
        battle.state.combatants[1].tempo_lock = 7;

        let forecast = battle.turn_order(12);
        assert_eq!(battle.turn_order(3), forecast[..3]);

        let mut taken = Vec::new();
        while taken.len() < 12 {
            let Phase::AwaitingCommand { actor } = battle.advance() else {
                panic!("the standoff ended after {taken:?}");
            };
            taken.push(actor);
            battle
                .submit(&Command::Attack { target: 1 - actor })
                .expect("both sides can always strike");
        }
        assert_eq!(forecast, taken);
        // Unhindered the foe acts at tick 25. The freeze makes that 32, and losing that turn to the stun
        // makes it 57, after the hero's sixth.
        assert_eq!(taken.iter().position(|&actor| actor == 1), Some(6));
    }

    #[test]
    fn a_decided_battle_has_no_turn_order() {
        let mut battle = battle(120, 40);
        for fighter in &mut battle.state.combatants {
            fighter.hp = 0;
        }
        assert!(battle.turn_order(8).is_empty());
    }

    #[test]
    fn an_unattended_battle_stops_at_its_turn_budget() {
        let mut battle = standoff();
        assert_eq!(battle.run_to_completion(3), BattleOutcome::Stalemate);
        assert_eq!(battle.state.turn, 3);
        assert!(matches!(
            battle.log().last(),
            Some(Event::BattleEnded {
                outcome: BattleOutcome::Stalemate
            })
        ));
    }

    /// A stunned actor pays a full turn of tempo, and the stun runs out on the skipped turn.
    #[test]
    fn a_stunned_actor_loses_its_turn_and_pays_for_it() {
        let mut battle = battle(120, 40);
        battle.state.combatants[0].apply_status(StatusKind::Stun, 0, 1);

        assert_eq!(battle.advance(), Phase::AwaitingCommand { actor: 0 });
        assert!(battle.log().iter().any(|event| matches!(
            event,
            Event::TurnSkipped { actor: 0, reason } if reason == "stun"
        )));
        // Skipped at tick 9 with 1080 tempo, left with 80, ready again at 17.
        assert_eq!(battle.state.turn, 1);
        assert_eq!(battle.state.tick, 17);
        assert!(!battle.state.combatants[0].has(StatusKind::Stun));
    }

    /// The hero freezes on every turn, and the foe loses its first turn to a stun as well.
    #[test]
    fn a_frozen_target_takes_a_real_turn_before_the_next_lock_lands() {
        let mut hold = strike();
        hold.id = "skill.hold".to_string();
        hold.effects = vec![Effect::TempoLock { ticks: 6 }];
        let mut hero = combatant("hero", Team::Party, 200, 100, 120);
        hero.skills.push(hold.id.clone());
        let db = Database::new(
            vec![],
            vec![strike(), hold],
            vec![hero, combatant("foe", Team::Foe, 60, 20, 40)],
        )
        .expect("fixture content must be valid");
        let mut battle = Battle::new(db, &["hero".to_string()], &["foe".to_string()], 42)
            .expect("fixture battle must build");
        battle.state.combatants[1].apply_status(StatusKind::Stun, 0, 1);

        let hold = Command::Skill {
            skill: "skill.hold".to_string(),
            target: 1,
        };
        let locks = |events: &[Event]| {
            events
                .iter()
                .filter(|event| matches!(event, Event::TempoLocked { .. }))
                .count()
        };

        while battle.advance() == (Phase::AwaitingCommand { actor: 0 }) {
            battle.submit(&hold).expect("the hero knows the skill");
        }
        let events = battle.take_events();
        assert_eq!(locks(&events), 1, "{events:?}");
        let skipped = events
            .iter()
            .position(|event| matches!(event, Event::TurnSkipped { actor: 1, .. }))
            .expect("the stun costs the foe its first turn");
        assert!(
            events[skipped..].contains(&Event::TempoLockResisted { target: 1 }),
            "a turn lost to a stun must not make room for the next lock: {events:?}"
        );

        battle
            .submit(&Command::Attack { target: 0 })
            .expect("attacking the living hero is legal");
        assert_eq!(battle.advance(), Phase::AwaitingCommand { actor: 0 });
        battle.submit(&hold).expect("the hero knows the skill");
        assert_eq!(locks(&battle.take_events()), 1);
    }

    #[test]
    fn a_status_expires_on_its_bearers_turn_and_the_event_names_it() {
        let mut battle = battle(120, 40);
        let Phase::AwaitingCommand { actor } = battle.advance() else {
            panic!("expected a command request");
        };
        battle.state.combatants[actor].apply_status(StatusKind::AtkUp, 10, 1);
        battle.state.combatants[actor].apply_status(StatusKind::DefUp, 10, 3);
        battle.take_events();

        battle
            .submit(&Command::Attack { target: 1 })
            .expect("attacking the living foe is legal");
        let expired: Vec<StatusKind> = battle
            .take_events()
            .iter()
            .filter_map(|event| match event {
                Event::StatusExpired { target: 0, status } => Some(*status),
                _ => None,
            })
            .collect();

        assert_eq!(expired, vec![StatusKind::AtkUp]);
        let left: Vec<(StatusKind, u8)> = battle.state.combatants[actor]
            .statuses
            .iter()
            .map(|status| (status.kind, status.remaining))
            .collect();
        assert_eq!(left, vec![(StatusKind::DefUp, 2)]);
    }

    /// Neither a missing bleed nor regeneration at full HP may log a zero-amount event.
    #[test]
    fn a_status_tick_that_changes_nothing_is_not_logged() {
        let mut battle = battle(120, 40);
        let Phase::AwaitingCommand { actor } = battle.advance() else {
            panic!("expected a command request");
        };
        battle.state.combatants[actor].apply_status(StatusKind::Regen, 9, 3);
        battle.take_events();

        battle
            .submit(&Command::Attack { target: 1 })
            .expect("attacking the living foe is legal");
        let events = battle.take_events();

        assert!(
            !events.iter().any(|event| matches!(
                event,
                Event::StatusDamaged { .. } | Event::StatusHealed { .. }
            )),
            "{events:?}"
        );
    }
}
