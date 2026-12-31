//! Turns a [`Command`] into [`Event`]s.
//!
//! 1. Validate everything before mutating anything: a rejected command leaves the state untouched.
//! 2. Mutate, emitting one event per observable fact.
//! 3. Return the tempo cost actually consumed.
//!
//! Never `match` on a skill id: basic attack and guard are data, and the code knows only their ids.

use crate::command::Command;
use crate::data::{
    Database, Effect, Element, SkillDef, StatusKind, TargetKind, MAX_RESISTANCE, MIN_RESISTANCE,
};
use crate::event::Event;
use crate::state::{BattleState, Combatant, TEMPO_THRESHOLD};

/// The only content ids the code knows. Both have fallbacks, so a missing entry cannot panic.
pub const BASIC_ATTACK_ID: &str = "skill.strike";
pub const GUARD_ID: &str = "skill.guard_stance";

/// Used only if `data/skills.json` has no basic attack, so a content mistake stays playable.
fn fallback_attack() -> SkillDef {
    SkillDef {
        id: BASIC_ATTACK_ID.to_string(),
        name: "Strike".to_string(),
        description: "Fallback basic attack.".to_string(),
        sp_cost: 0,
        target: TargetKind::OneEnemy,
        accuracy: 95,
        tempo_cost: TEMPO_THRESHOLD,
        effects: vec![Effect::Damage {
            power: 100,
            element: Element::Physical,
            variance: 10,
        }],
        provenance: None,
    }
}

fn fallback_guard() -> SkillDef {
    SkillDef {
        id: GUARD_ID.to_string(),
        name: "Guard".to_string(),
        description: "Fallback defensive stance.".to_string(),
        sp_cost: 0,
        target: TargetKind::SelfOnly,
        accuracy: 100,
        tempo_cost: TEMPO_THRESHOLD * 3 / 5,
        effects: vec![Effect::Status {
            status: StatusKind::DefUp,
            potency: 50,
            duration: 2,
            chance: 100,
        }],
        provenance: None,
    }
}

/// Resolves one command and returns the tempo cost to charge the actor.
pub fn resolve_command(
    db: &Database,
    st: &mut BattleState,
    actor: usize,
    command: &Command,
    log: &mut Vec<Event>,
) -> Result<u32, String> {
    match st.get(actor) {
        Some(combatant) if combatant.alive() => {}
        Some(combatant) => return Err(format!("{} is down and cannot act", combatant.name)),
        None => return Err(format!("no combatant at index {actor}")),
    }

    // Waiting is never validated: it is the move that keeps the scheduler from deadlocking.
    let (skill, requested): (SkillDef, Option<usize>) = match command {
        Command::Wait => {
            log.push(Event::Waited { actor });
            return Ok(TEMPO_THRESHOLD / 2);
        }
        Command::Attack { target } => (
            db.skill(BASIC_ATTACK_ID)
                .cloned()
                .unwrap_or_else(fallback_attack),
            Some(*target),
        ),
        Command::Guard => (
            db.skill(GUARD_ID).cloned().unwrap_or_else(fallback_guard),
            None,
        ),
        Command::Skill { skill, target } => {
            let def = db
                .skill(skill)
                .ok_or_else(|| format!("unknown skill '{skill}'"))?;
            if !st.combatants[actor].skills.iter().any(|id| id == skill) {
                return Err(format!(
                    "{} does not know '{skill}'",
                    st.combatants[actor].name
                ));
            }
            (def.clone(), Some(*target))
        }
    };

    if st.combatants[actor].sp < skill.sp_cost {
        return Err(format!(
            "not enough SP for '{}': {} required, {} available",
            skill.name, skill.sp_cost, st.combatants[actor].sp
        ));
    }

    // The last step that can fail. After it the action is committed.
    let targets = resolve_targets(st, actor, skill.target, requested)?;

    log.push(Event::ActionUsed {
        actor,
        skill: skill.id.clone(),
        name: skill.name.clone(),
    });

    if skill.sp_cost > 0 {
        st.combatants[actor].sp -= skill.sp_cost;
        log.push(Event::SpConsumed {
            actor,
            amount: skill.sp_cost,
        });
    }

    for target in targets {
        // Rolled per target, so an area skill can partly miss. Friendly effects never roll.
        // Rolled for a helpless target too: a freeze must not shift the dice after it.
        let helpless = helpless(db, &st.combatants[target]);
        if skill.target.is_hostile() && !st.rng.chance(skill.accuracy) && !helpless {
            log.push(Event::Missed { actor, target });
            continue;
        }
        for effect in &skill.effects {
            apply_effect(st, actor, target, effect, helpless, log);
        }
    }

    Ok(skill.tempo_cost.max(1))
}

/// A frozen fighter neither dodges nor resists a condition, unless it can stop time itself and so
/// moves while time stands still.
pub(crate) fn helpless(db: &Database, fighter: &Combatant) -> bool {
    fighter.tempo_lock > 0
        && !fighter
            .skills
            .iter()
            .filter_map(|id| db.skill(id))
            .any(stops_time)
}

/// Only a freeze that reaches every opponent is stopped time. Erasing one fighter's moment is not.
fn stops_time(def: &SkillDef) -> bool {
    def.target == TargetKind::AllEnemies
        && def
            .effects
            .iter()
            .any(|effect| matches!(effect, Effect::TempoLock { .. }))
}

/// Expands a target kind into concrete indices.
/// A missing target falls back to the first legal one, so an omitted field cannot waste a turn.
fn resolve_targets(
    st: &BattleState,
    actor: usize,
    kind: TargetKind,
    requested: Option<usize>,
) -> Result<Vec<usize>, String> {
    let team = st.combatants[actor].team;
    let single_team = match kind {
        TargetKind::SelfOnly => return Ok(vec![actor]),
        TargetKind::AllEnemies => return Ok(st.alive_on(team.opposite())),
        TargetKind::AllAllies => return Ok(st.alive_on(team)),
        TargetKind::OneEnemy => team.opposite(),
        TargetKind::OneAlly | TargetKind::OtherAlly => team,
    };

    let mut candidates = st.alive_on(single_team);
    if kind == TargetKind::OtherAlly {
        candidates.retain(|&index| index != actor);
    }
    if candidates.is_empty() {
        return Err("no legal target remains".to_string());
    }
    match requested {
        Some(index) if candidates.contains(&index) => Ok(vec![index]),
        Some(index) => Err(format!(
            "index {index} is not a legal target for this action"
        )),
        None => Ok(vec![candidates[0]]),
    }
}

fn apply_effect(
    st: &mut BattleState,
    actor: usize,
    target: usize,
    effect: &Effect,
    helpless: bool,
    log: &mut Vec<Event>,
) {
    match *effect {
        Effect::Damage {
            power,
            element,
            variance,
        } => {
            let (amount, crit) = compute_damage(st, actor, target, power, element, variance);
            deal_damage(st, actor, target, amount, crit, element, log);
        }
        Effect::Drain { power, element } => {
            let (amount, crit) = compute_damage(st, actor, target, power, element, 0);
            let dealt = deal_damage(st, actor, target, amount, crit, element, log);
            // Based on damage actually dealt, so overkill does not heal.
            let recovered = heal(st, actor, dealt / 2);
            if recovered > 0 {
                // The drainer is both the healer and the healed. A report must credit it once.
                log.push(Event::Healed {
                    actor,
                    target: actor,
                    amount: recovered,
                });
            }
        }
        Effect::Heal { power } => {
            // Scales on the healer's WILL, so support characters have a stat to invest in.
            let will = st.combatants[actor].will();
            let amount = (power * (100 + will) / 100).max(1);
            let healed = heal(st, target, amount);
            if healed > 0 {
                log.push(Event::Healed {
                    actor,
                    target,
                    amount: healed,
                });
            }
        }
        Effect::Status {
            status,
            potency,
            duration,
            chance,
        } => {
            if !st.combatants[target].alive() {
                return;
            }
            // WILL resists hostile statuses only: a buff that randomly fails is only frustrating.
            let hostile = st.combatants[target].team != st.combatants[actor].team;
            let effective = if hostile {
                landing_chance(chance, st.combatants[target].will(), helpless)
            } else {
                chance
            };
            if st.rng.chance(effective) {
                st.combatants[target].apply_status(status, potency, duration);
                log.push(Event::StatusApplied {
                    target,
                    status,
                    potency,
                    duration,
                });
            } else {
                log.push(Event::StatusResisted { target, status });
            }
        }
        Effect::TempoLock { ticks } => {
            let combatant = &mut st.combatants[target];
            if !combatant.alive() {
                return;
            }
            // One turn between two locks, so a chain of them cannot keep a target from ever acting.
            if combatant.owed_turn {
                log.push(Event::TempoLockResisted { target });
                return;
            }
            let ticks = lock_ticks(ticks, combatant.resistance(Element::Temporal));
            combatant.tempo_lock = ticks;
            combatant.owed_turn = true;
            log.push(Event::TempoLocked { target, ticks });
        }
    }
}

/// Chance in percent that a hostile status lands. `ai.rs` prices the status with it.
pub(crate) fn landing_chance(chance: i32, target_will: i32, helpless: bool) -> i32 {
    if helpless {
        return 100;
    }
    (chance - target_will / 2).clamp(5, 100)
}

/// Ticks a tempo lock holds a target with this temporal resistance. `ai.rs` prices the lock with it.
/// At least one: like damage, a freeze is weakened by resistance and never cancelled.
pub(crate) fn lock_ticks(ticks: u32, temporal: i32) -> u32 {
    let percent = 100 - temporal.clamp(MIN_RESISTANCE, MAX_RESISTANCE);
    (ticks.saturating_mul(percent as u32) / 100).max(1)
}

/// Integer damage model, see docs/ARCHITECTURE.md.
/// The order is load-bearing: attack, minus half of defence, resistance, variance, crit.
fn compute_damage(
    st: &mut BattleState,
    actor: usize,
    target: usize,
    power: i32,
    element: Element,
    variance: i32,
) -> (i32, bool) {
    let atk = st.combatants[actor].atk();
    let will_actor = st.combatants[actor].will();
    let def = st.combatants[target].def();
    let will_target = st.combatants[target].will();
    // Clamped here too, because content can arrive through the bridge without the Python validator.
    let resist = st.combatants[target]
        .resistance(element)
        .clamp(MIN_RESISTANCE, MAX_RESISTANCE);

    let base = power * atk / 100;
    // At least 1: no defence makes a target immune, so a fight cannot stall.
    let mut damage = (base - def / 2).max(1);

    if resist != 0 {
        // The floor applies again: at 100 the modifier is gone, the hit is not.
        damage = (damage * (100 - resist) / 100).max(1);
    }

    if variance > 0 {
        let variance = variance.min(99);
        let jitter = st.rng.range_i32(100 - variance, 100 + variance);
        damage = (damage * jitter / 100).max(1);
    }

    let crit_chance = (5 + (will_actor - will_target) / 2).clamp(1, 50);
    let crit = st.rng.chance(crit_chance);
    if crit {
        damage = (damage * 3 / 2).max(1);
    }

    (damage, crit)
}

/// Subtracts HP and returns the amount lost, or `None` if the target was already down.
/// Both damage paths share this, so HP can never go negative in only one of them.
fn subtract_hp(st: &mut BattleState, target: usize, amount: i32) -> Option<i32> {
    if !st.combatants[target].alive() {
        return None;
    }
    let before = st.combatants[target].hp;
    let lost = amount.clamp(0, before);
    st.combatants[target].hp = before - lost;
    Some(lost)
}

/// Emits [`Event::Downed`] if the target just reached zero HP.
/// Every damage path shares this, so a lethal bleed ends the battle like a lethal blow.
fn note_if_downed(st: &BattleState, target: usize, log: &mut Vec<Event>) {
    if st.combatants[target].hp == 0 {
        log.push(Event::Downed { target });
    }
}

/// Applies damage from an action and returns the amount dealt, at most the HP that was left.
pub(crate) fn deal_damage(
    st: &mut BattleState,
    actor: usize,
    target: usize,
    amount: i32,
    crit: bool,
    element: Element,
    log: &mut Vec<Event>,
) -> i32 {
    let Some(dealt) = subtract_hp(st, target, amount) else {
        return 0;
    };

    log.push(Event::Damaged {
        actor,
        target,
        amount: dealt,
        crit,
        element,
    });
    note_if_downed(st, target, log);
    dealt
}

/// Applies damage from a status, such as bleed. It has no attacker, see [`Event::StatusDamaged`].
pub(crate) fn status_damage(
    st: &mut BattleState,
    target: usize,
    status: StatusKind,
    amount: i32,
    log: &mut Vec<Event>,
) -> i32 {
    let Some(dealt) = subtract_hp(st, target, amount) else {
        return 0;
    };

    log.push(Event::StatusDamaged {
        target,
        status,
        amount: dealt,
    });
    note_if_downed(st, target, log);
    dealt
}

/// Restores HP and returns the amount restored. Never revives.
/// Emits nothing, because only the caller knows whether an action or a status healed.
pub(crate) fn heal(st: &mut BattleState, target: usize, amount: i32) -> i32 {
    let combatant = &mut st.combatants[target];
    if !combatant.alive() || amount <= 0 {
        return 0;
    }
    let before = combatant.hp;
    combatant.hp = (before + amount).min(combatant.max_hp);
    combatant.hp - before
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::data::{AiProfile, CombatantDef, Resistances, Stats, Team};

    /// No variance and perfect accuracy: only the crit is rolled, identically in every run below.
    fn attack(id: &str, element: Element) -> SkillDef {
        SkillDef {
            id: id.to_string(),
            name: id.to_string(),
            description: String::new(),
            sp_cost: 0,
            target: TargetKind::OneEnemy,
            accuracy: 100,
            tempo_cost: TEMPO_THRESHOLD,
            effects: vec![Effect::Damage {
                power: 100,
                element,
                variance: 0,
            }],
            provenance: None,
        }
    }

    fn fighter(id: &str, team: Team, resist: Resistances, skills: &[&str]) -> CombatantDef {
        CombatantDef {
            id: id.to_string(),
            name: id.to_string(),
            team,
            // atk 100 and def 0 make the damage before resistance equal the skill's power.
            stats: Stats {
                hp: 1000,
                sp: 0,
                atk: 100,
                def: 0,
                spd: 10,
                will: 0,
            },
            stand: None,
            skills: skills.iter().map(|id| id.to_string()).collect(),
            ai: AiProfile::Aggressive,
            resist,
            provenance: None,
        }
    }

    fn table(element: Element, percent: i32) -> Resistances {
        let mut resist = Resistances::new();
        resist.insert(element, percent);
        resist
    }

    /// The damage one hit reports against a defender carrying `resist`.
    fn hit(skill: &str, resist: Resistances) -> i32 {
        let db = Database::new(
            Vec::new(),
            vec![
                attack("skill.flame", Element::Fire),
                attack("skill.jab", Element::Physical),
            ],
            vec![
                fighter(
                    "pc.attacker",
                    Team::Party,
                    Resistances::new(),
                    &["skill.flame", "skill.jab"],
                ),
                fighter("npc.target", Team::Foe, resist, &["skill.jab"]),
            ],
        )
        .expect("the test content is valid");

        let party = vec!["pc.attacker".to_string()];
        let foes = vec!["npc.target".to_string()];
        let mut st =
            BattleState::build(&db, &party, &foes, 7).expect("the test battle instantiates");
        let mut log: Vec<Event> = Vec::new();
        let command = Command::Skill {
            skill: skill.to_string(),
            target: 1,
        };
        resolve_command(&db, &mut st, 0, &command, &mut log).expect("the command is legal");

        log.iter()
            .find_map(|event| match event {
                Event::Damaged { amount, .. } => Some(*amount),
                _ => None,
            })
            .expect("an attack at 100 accuracy always lands")
    }

    #[test]
    fn a_resisted_element_lands_for_less_and_a_vulnerable_one_for_more() {
        let neutral = hit("skill.flame", Resistances::new());
        // Ratios, not literals, so the test does not pin the crit roll.
        assert_eq!(
            hit("skill.flame", table(Element::Fire, 50)) * 2,
            neutral,
            "50 should halve the hit"
        );
        assert_eq!(
            hit("skill.flame", table(Element::Fire, -50)) * 2,
            neutral * 3,
            "-50 should make the hit half again as strong"
        );
    }

    #[test]
    fn total_resistance_removes_the_modifier_not_the_hit() {
        assert_eq!(hit("skill.flame", table(Element::Fire, 100)), 1);
    }

    #[test]
    fn resistance_applies_only_to_the_element_that_was_used() {
        let neutral = hit("skill.jab", Resistances::new());
        assert_eq!(hit("skill.jab", table(Element::Fire, 75)), neutral);
    }

    /// A drain names the same combatant twice in one event, and the report credits `actor` once.
    #[test]
    fn a_heal_names_the_combatant_that_performed_it() {
        fn mender(id: &str, team: Team, skills: &[&str]) -> CombatantDef {
            let mut def = fighter(id, team, Resistances::new(), skills);
            def.stats.will = 0;
            def
        }

        let restore = SkillDef {
            id: "skill.mend".to_string(),
            name: "Mend".to_string(),
            description: String::new(),
            sp_cost: 0,
            target: TargetKind::OneAlly,
            accuracy: 100,
            tempo_cost: TEMPO_THRESHOLD,
            effects: vec![Effect::Heal { power: 50 }],
            provenance: None,
        };
        let siphon = SkillDef {
            id: "skill.siphon".to_string(),
            name: "Siphon".to_string(),
            description: String::new(),
            sp_cost: 0,
            target: TargetKind::OneEnemy,
            accuracy: 100,
            tempo_cost: TEMPO_THRESHOLD,
            effects: vec![Effect::Drain {
                power: 100,
                element: Element::Physical,
            }],
            provenance: None,
        };

        let db = Database::new(
            Vec::new(),
            vec![restore, siphon],
            vec![
                mender("pc.healer", Team::Party, &["skill.mend", "skill.siphon"]),
                mender("pc.ally", Team::Party, &["skill.mend"]),
                mender("npc.victim", Team::Foe, &["skill.mend"]),
            ],
        )
        .expect("the test content is valid");

        let party = vec!["pc.healer".to_string(), "pc.ally".to_string()];
        let foes = vec!["npc.victim".to_string()];
        let mut st =
            BattleState::build(&db, &party, &foes, 7).expect("the test battle instantiates");

        // Wound the ally and the healer, so both heals have room to land.
        st.combatants[0].hp = 500;
        st.combatants[1].hp = 500;

        let mut log: Vec<Event> = Vec::new();
        resolve_command(
            &db,
            &mut st,
            0,
            &Command::Skill {
                skill: "skill.mend".to_string(),
                target: 1,
            },
            &mut log,
        )
        .expect("mending a wounded ally is legal");

        let mended = log
            .iter()
            .find_map(|event| match event {
                Event::Healed {
                    actor,
                    target,
                    amount,
                } => Some((*actor, *target, *amount)),
                _ => None,
            })
            .expect("a heal on a wounded ally must land");
        assert_eq!(mended.0, 0, "the caster is the healer");
        assert_eq!(mended.1, 1, "the ally is the one healed");
        assert!(mended.2 > 0);

        let mut log: Vec<Event> = Vec::new();
        resolve_command(
            &db,
            &mut st,
            0,
            &Command::Skill {
                skill: "skill.siphon".to_string(),
                target: 2,
            },
            &mut log,
        )
        .expect("draining a living foe is legal");

        let drained = log
            .iter()
            .find_map(|event| match event {
                Event::Healed { actor, target, .. } => Some((*actor, *target)),
                _ => None,
            })
            .expect("a drain against a healthy foe recovers something");
        assert_eq!(
            drained,
            (0, 0),
            "a self-heal names the same combatant as healer and healed"
        );
    }

    fn skill(id: &str, target: TargetKind, sp_cost: i32, effects: Vec<Effect>) -> SkillDef {
        SkillDef {
            id: id.to_string(),
            name: id.to_string(),
            description: String::new(),
            sp_cost,
            target,
            accuracy: 100,
            tempo_cost: TEMPO_THRESHOLD,
            effects,
            provenance: None,
        }
    }

    /// One party fighter (0) against one foe (1), both knowing every skill in `skills`, on seed 7.
    fn duel(skills: Vec<SkillDef>) -> (Database, BattleState) {
        let ids: Vec<String> = skills.iter().map(|def| def.id.clone()).collect();
        let known: Vec<&str> = ids.iter().map(String::as_str).collect();
        let db = Database::new(
            Vec::new(),
            skills,
            vec![
                fighter("pc.a", Team::Party, Resistances::new(), &known),
                fighter("npc.b", Team::Foe, Resistances::new(), &known),
            ],
        )
        .expect("the test content is valid");
        let party = vec!["pc.a".to_string()];
        let foes = vec!["npc.b".to_string()];
        let st = BattleState::build(&db, &party, &foes, 7).expect("the test battle instantiates");
        (db, st)
    }

    fn act(db: &Database, st: &mut BattleState, command: &Command) -> (u32, Vec<Event>) {
        let mut log: Vec<Event> = Vec::new();
        let cost = resolve_command(db, st, 0, command, &mut log).expect("the command is legal");
        (cost, log)
    }

    fn cast(skill: &str, target: usize) -> Command {
        Command::Skill {
            skill: skill.to_string(),
            target,
        }
    }

    fn damage(power: i32, variance: i32) -> Effect {
        Effect::Damage {
            power,
            element: Element::Physical,
            variance,
        }
    }

    #[test]
    fn waiting_costs_half_a_turn_and_is_logged() {
        let (db, mut st) = duel(vec![attack("skill.jab", Element::Physical)]);
        let (cost, log) = act(&db, &mut st, &Command::Wait);
        assert_eq!(cost, TEMPO_THRESHOLD / 2);
        assert_eq!(cost, 500);
        assert!(matches!(log.as_slice(), [Event::Waited { actor: 0 }]));
    }

    #[test]
    fn a_downed_actor_cannot_act_even_to_wait() {
        let (db, mut st) = duel(vec![attack("skill.jab", Element::Physical)]);
        st.combatants[0].hp = 0;
        let mut log: Vec<Event> = Vec::new();
        let refused = resolve_command(&db, &mut st, 0, &Command::Wait, &mut log);
        assert!(refused
            .expect_err("a downed actor must be refused")
            .contains("is down"));
        assert!(log.is_empty());
    }

    /// The built-in stance costs three fifths of a turn and raises defence by half for two turns.
    #[test]
    fn guarding_without_a_guard_skill_uses_the_built_in_stance() {
        let (db, mut st) = duel(vec![attack("skill.jab", Element::Physical)]);
        assert!(
            db.skill(GUARD_ID).is_none(),
            "guard: the fallback must be in use"
        );
        let (cost, _) = act(&db, &mut st, &Command::Guard);
        assert_eq!(cost, 600);
        assert_eq!(
            st.combatants[0].statuses,
            vec![crate::state::Status {
                kind: StatusKind::DefUp,
                potency: 50,
                remaining: 2,
            }]
        );
    }

    #[test]
    fn a_free_skill_spends_no_sp_and_logs_no_spending() {
        let paid = skill("skill.paid", TargetKind::OneEnemy, 10, vec![damage(100, 0)]);
        let free = skill("skill.free", TargetKind::OneEnemy, 0, vec![damage(100, 0)]);
        let (db, mut st) = duel(vec![paid, free]);
        st.combatants[0].sp = 30;

        let (_, log) = act(&db, &mut st, &cast("skill.free", 1));
        assert!(!log.iter().any(|e| matches!(e, Event::SpConsumed { .. })));
        assert_eq!(st.combatants[0].sp, 30);

        let (_, log) = act(&db, &mut st, &cast("skill.paid", 1));
        assert!(log.iter().any(|e| matches!(
            e,
            Event::SpConsumed {
                actor: 0,
                amount: 10
            }
        )));
        assert_eq!(st.combatants[0].sp, 20);
    }

    #[test]
    fn a_second_tempo_lock_waits_for_the_targets_next_turn() {
        let lock = skill(
            "skill.lock",
            TargetKind::OneEnemy,
            0,
            vec![Effect::TempoLock { ticks: 6 }],
        );
        let (db, mut st) = duel(vec![lock]);

        let (_, log) = act(&db, &mut st, &cast("skill.lock", 1));
        assert_eq!(st.combatants[1].tempo_lock, 6);
        assert!(log.contains(&Event::TempoLocked {
            target: 1,
            ticks: 6
        }));

        // Thawed, but it has not had its turn yet.
        st.combatants[1].tempo_lock = 0;
        let (_, log) = act(&db, &mut st, &cast("skill.lock", 1));
        assert_eq!(st.combatants[1].tempo_lock, 0);
        assert!(log.contains(&Event::TempoLockResisted { target: 1 }));
        assert!(!log.iter().any(|e| matches!(e, Event::TempoLocked { .. })));
    }

    /// Percent, floored, clamped like damage, and never down to nothing.
    #[test]
    fn temporal_resistance_shortens_a_tempo_lock() {
        assert_eq!(lock_ticks(13, 0), 13);
        assert_eq!(lock_ticks(13, 50), 6);
        assert_eq!(lock_ticks(13, -50), 19);
        assert_eq!(lock_ticks(13, 100), 1);
        assert_eq!(lock_ticks(13, -400), 26);

        let lock = skill(
            "skill.lock",
            TargetKind::OneEnemy,
            0,
            vec![Effect::TempoLock { ticks: 6 }],
        );
        for (element, ticks) in [(Element::Temporal, 3), (Element::Fire, 6)] {
            let (db, mut st) = duel(vec![lock.clone()]);
            st.combatants[1].resist = table(element, 50);
            let (_, log) = act(&db, &mut st, &cast("skill.lock", 1));
            assert_eq!(st.combatants[1].tempo_lock, ticks, "{element:?}");
            assert!(log.contains(&Event::TempoLocked { target: 1, ticks }));
        }
    }

    #[test]
    fn a_frozen_fighter_dodges_and_resists_only_if_it_can_stop_time() {
        let hopeless = SkillDef {
            accuracy: 0,
            ..attack("skill.hopeless", Element::Physical)
        };
        // It lands on 5 of 100 who can resist it.
        let curse = Effect::Status {
            status: StatusKind::Bleed,
            potency: 1,
            duration: 1,
            chance: 0,
        };
        let curse = skill("skill.curse", TargetKind::OneEnemy, 0, vec![curse]);
        let hold = |id: &str, target: TargetKind| {
            skill(id, target, 0, vec![Effect::TempoLock { ticks: 6 }])
        };
        let stop = hold("skill.stop", TargetKind::AllEnemies);
        let erase = hold("skill.erase", TargetKind::OneEnemy);
        for (known, lock, moves) in [
            (vec![], 0, true),
            (vec![], 6, false),
            (vec![erase], 6, false),
            (vec![stop], 6, true),
        ] {
            let case = format!("lock {lock}, knows {known:?}");
            let (db, mut st) = duel([vec![hopeless.clone(), curse.clone()], known].concat());
            st.combatants[1].tempo_lock = lock;
            let (_, log) = act(&db, &mut st, &cast("skill.hopeless", 1));
            let missed = log.contains(&Event::Missed {
                actor: 0,
                target: 1,
            });
            assert_eq!(missed, moves, "{case}");
            let resisted = (0..20)
                .flat_map(|_| act(&db, &mut st, &cast("skill.curse", 1)).1)
                .any(|event| matches!(event, Event::StatusResisted { target: 1, .. }));
            assert_eq!(resisted, moves, "{case}");
        }
    }

    #[test]
    fn a_skill_for_another_ally_refuses_its_user() {
        let tend = skill(
            "skill.tend",
            TargetKind::OtherAlly,
            10,
            vec![Effect::Heal { power: 50 }],
        );
        let (db, mut st) = duel(vec![tend]);
        st.combatants[0].sp = 30;
        st.combatants[0].hp = 500;
        st.combatants.push(st.combatants[0].clone());

        let mut log: Vec<Event> = Vec::new();
        assert!(resolve_command(&db, &mut st, 0, &cast("skill.tend", 0), &mut log).is_err());
        assert_eq!((st.combatants[0].hp, st.combatants[0].sp), (500, 30));
        assert!(log.is_empty());

        act(&db, &mut st, &cast("skill.tend", 2));
        assert_eq!((st.combatants[0].hp, st.combatants[2].hp), (500, 550));

        // Alone, it reaches nobody.
        st.combatants[2].hp = 0;
        assert!(resolve_command(&db, &mut st, 0, &cast("skill.tend", 2), &mut log).is_err());
    }

    #[test]
    fn a_blow_that_kills_does_not_also_freeze() {
        let finisher = skill(
            "skill.finisher",
            TargetKind::OneEnemy,
            0,
            vec![damage(100, 0), Effect::TempoLock { ticks: 6 }],
        );
        let (db, mut st) = duel(vec![finisher]);
        st.combatants[1].hp = 1;

        let (_, log) = act(&db, &mut st, &cast("skill.finisher", 1));
        assert!(log.contains(&Event::Downed { target: 1 }));
        assert!(!log.iter().any(|e| matches!(e, Event::TempoLocked { .. })));
    }

    #[test]
    fn a_drain_returns_half_the_damage_actually_dealt() {
        let siphon = skill(
            "skill.siphon",
            TargetKind::OneEnemy,
            0,
            vec![Effect::Drain {
                power: 100,
                element: Element::Physical,
            }],
        );
        let (db, mut st) = duel(vec![siphon]);
        st.combatants[0].hp = 500;

        let (_, log) = act(&db, &mut st, &cast("skill.siphon", 1));
        let dealt = log
            .iter()
            .find_map(|e| match e {
                Event::Damaged { amount, .. } => Some(*amount),
                _ => None,
            })
            .expect("a drain at 100 accuracy lands");
        assert!(dealt >= 2, "guard: half of the hit must be at least one");
        let healed: Vec<i32> = log
            .iter()
            .filter_map(|e| match e {
                Event::Healed {
                    actor: 0,
                    target: 0,
                    amount,
                } => Some(*amount),
                _ => None,
            })
            .collect();
        assert_eq!(healed, vec![dealt / 2]);
        assert_eq!(st.combatants[0].hp, 500 + dealt / 2);
    }

    #[test]
    fn a_heal_that_restores_nothing_is_not_logged() {
        let siphon = skill(
            "skill.siphon",
            TargetKind::OneEnemy,
            0,
            vec![Effect::Drain {
                power: 100,
                element: Element::Physical,
            }],
        );
        let mend = skill(
            "skill.mend",
            TargetKind::SelfOnly,
            0,
            vec![Effect::Heal { power: 50 }],
        );
        let (db, mut st) = duel(vec![siphon, mend]);

        let (_, log) = act(&db, &mut st, &cast("skill.siphon", 1));
        assert!(log.iter().any(|e| matches!(e, Event::Damaged { .. })));
        assert!(!log.iter().any(|e| matches!(e, Event::Healed { .. })));

        let (_, log) = act(&db, &mut st, &cast("skill.mend", 0));
        assert!(!log.iter().any(|e| matches!(e, Event::Healed { .. })));
    }

    #[test]
    fn healing_never_revives() {
        let (_, mut st) = duel(vec![attack("skill.jab", Element::Physical)]);
        st.combatants[1].hp = 0;
        assert_eq!(heal(&mut st, 1, 50), 0);
        assert_eq!(st.combatants[1].hp, 0);
        assert!(!st.combatants[1].alive());
    }

    #[test]
    fn only_a_lethal_hit_reports_the_target_downed() {
        let (db, mut st) = duel(vec![attack("skill.jab", Element::Physical)]);

        let (_, log) = act(&db, &mut st, &cast("skill.jab", 1));
        assert!(st.combatants[1].alive());
        assert!(!log.iter().any(|e| matches!(e, Event::Downed { .. })));

        st.combatants[1].hp = 5;
        let (_, log) = act(&db, &mut st, &cast("skill.jab", 1));
        let downed = log
            .iter()
            .filter(|e| matches!(e, Event::Downed { target: 1 }))
            .count();
        assert_eq!(downed, 1);
        assert!(!st.combatants[1].alive());
    }

    /// Variance 10 on a 100-damage hit draws every whole percent from 90 to 110 and nothing else.
    #[test]
    fn variance_spreads_a_hit_over_its_whole_declared_range() {
        let (_, mut st) = duel(vec![attack("skill.jab", Element::Physical)]);
        let mut seen = std::collections::BTreeSet::new();
        for _ in 0..3_000 {
            let (amount, crit) = compute_damage(&mut st, 0, 1, 100, Element::Physical, 10);
            if crit {
                assert!((135..=165).contains(&amount), "crit {amount}");
            } else {
                assert!((90..=110).contains(&amount), "hit {amount}");
                seen.insert(amount);
            }
        }
        assert_eq!(seen.len(), 21, "every value from 90 to 110 occurs");
    }

    /// 5% plus half the actor's lead in will: equal wills give 5%, a 60-point lead gives 35%.
    #[test]
    fn the_crit_chance_follows_the_difference_in_will() {
        let crits = |will_actor: i32, will_target: i32| {
            let (_, mut st) = duel(vec![attack("skill.jab", Element::Physical)]);
            st.combatants[0].base.will = will_actor;
            st.combatants[1].base.will = will_target;
            (0..4_000)
                .filter(|_| compute_damage(&mut st, 0, 1, 100, Element::Physical, 0).1)
                .count()
        };
        let even = crits(40, 40);
        assert!((120..=280).contains(&even), "5% of 4000, got {even}");
        let ahead = crits(60, 0);
        assert!((1_250..=1_550).contains(&ahead), "35% of 4000, got {ahead}");
    }
}
