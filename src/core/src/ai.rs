//! Enemy and auto-battle decisions: three readable profiles, no search, one score per action.
//! A player must be able to predict a foe, so legibility matters more than strength.
//!
//! A profile decides when to consider a class of action; only `score_action` decides which one wins.
//! Every score is in HP, after the defence toll and resistance that [`crate::resolve`] applies.
//! A score in `power` points cannot be compared with one in HP.
//! A skill is also charged for its SP, at the rate of the actor's best other affordable skill.
//! A status its recipient still carries is worth nothing, because a second one only refreshes it.

use crate::data::{
    AiProfile, Database, Effect, Element, Id, Resistances, SkillDef, StatusKind, TargetKind,
    MAX_RESISTANCE, MIN_RESISTANCE,
};
use crate::resolve::{helpless, landing_chance, lock_ticks, BASIC_ATTACK_ID};
use crate::state::{BattleState, Combatant, Status};
use crate::Command;

/// Chance to use the strongest skill instead of a basic attack. Below 100, so openings vary.
const AGGRESSIVE_SKILL_CHANCE: i32 = 65;

/// Below this fraction of max HP, a support actor triages instead of attacking.
const SUPPORT_HEAL_THRESHOLD_PERCENT: i32 = 55;

/// Chance to strike the weakest enemy instead of a random one.
/// At 100 every kill compounds the winning side's lead, and the softest target always falls.
const FOCUS_FIRE_CHANCE: i32 = 55;

/// Ticks per action: [`crate::state::TEMPO_THRESHOLD`] over the roster's average SPD of about 85.
/// A constant, so a tempo lock's score does not depend on each enemy's SPD.
const TICKS_PER_ACTION: i32 = 12;

/// A score at or below this is not worth an action.
const WORTHLESS: i32 = 0;

/// Used if `data/skills.json` has no basic attack, so a content mistake cannot zero every score.
const FALLBACK_BASELINE: i32 = 100;

/// What the scorer may know: numbers copied out of the state, so it cannot mutate it or draw RNG.
struct Situation {
    /// SP the actor can spend right now.
    sp: i32,
    /// Current effective attack: turns `power` into HP before the defence toll.
    atk: i32,
    /// Attack before statuses. `state.rs` applies percentage modifiers to this, not to `atk`.
    base_atk: i32,
    /// Defence before statuses, for the same reason.
    base_def: i32,
    /// Statuses the actor carries: its own buffs would only be refreshed.
    statuses: Vec<Status>,
    /// Living hostiles: the targets of an area attack, and the incoming hits per round.
    enemies: i32,
    /// Living allies, the actor included: those an all-ally effect reaches, and who shares the hits.
    allies: i32,
    /// Nominal power of the best affordable hit. Prices attack buffs and debuffs.
    baseline: i32,
    /// HP the best affordable hit deals to this target: the price of one action.
    baseline_hp: i32,
    /// Resistances of the hostile target `choose` already picked; empty, so neutral, without one.
    target_resist: Resistances,
    /// Defence of that same target, zero without one.
    target_def: i32,
    /// Will of that same target, which lowers the chance that a hostile status lands.
    target_will: i32,
    /// Whether that same target is frozen and cannot resist one.
    target_helpless: bool,
    /// Statuses that same target carries. They stand for everyone an area skill hits.
    target_statuses: Vec<Status>,
    /// Temporal resistance of that same target. `None` while it is owed a turn and cannot be frozen.
    target_freezable: Option<i32>,
    /// The same for every living hostile that can be frozen: they thaw and act one by one.
    freezable: Vec<i32>,
}

/// Picks a command for `actor`. `st` is mutable only because the RNG lives in it.
/// Keep the draw order, target before skill even when unused: changing it changes every battle.
pub fn choose(db: &Database, st: &mut BattleState, actor: usize) -> Command {
    // Copy what is needed before touching the RNG, to keep borrows short.
    let team = st.combatants[actor].team;
    let profile = st.combatants[actor].ai;
    let sp = st.combatants[actor].sp;
    let skills: Vec<Id> = st.combatants[actor].skills.clone();

    let enemies = st.alive_on(team.opposite());
    let allies = st.alive_on(team);
    if enemies.is_empty() {
        // Nothing hostile left; the scheduler is about to end the battle.
        return Command::Wait;
    }

    // None of this depends on the target, so it is safe to compute before the RNG draw.
    let enemy_count = enemies.len() as i32;
    let ally_count = allies.len() as i32;
    let baseline = baseline_power(db, &skills, sp);

    // Ties break on the lower index, to stay deterministic.
    let weakest_enemy = enemies
        .iter()
        .copied()
        .min_by_key(|&index| (st.combatants[index].hp, index))
        .unwrap_or(enemies[0]);

    // Read after the target is drawn. Draws nothing itself.
    let situation = |st: &BattleState, hostile: usize| {
        let own = &st.combatants[actor];
        let target = &st.combatants[hostile];
        Situation {
            sp,
            atk: own.atk(),
            base_atk: own.base.atk,
            base_def: own.base.def,
            statuses: own.statuses.clone(),
            enemies: enemy_count,
            allies: ally_count,
            baseline,
            baseline_hp: 0,
            target_resist: target.resist.clone(),
            target_def: target.def(),
            target_will: target.will(),
            target_helpless: helpless(db, target),
            target_statuses: target.statuses.clone(),
            target_freezable: freezable(target),
            freezable: enemies
                .iter()
                .filter_map(|&index| freezable(&st.combatants[index]))
                .collect(),
        }
        .priced(db, &skills)
    };

    match profile {
        AiProfile::Support => {
            let heal = affordable(db, &skills, sp, is_healing);
            let others_only = heal.is_some_and(|def| def.target == TargetKind::OtherAlly);
            let wounded = allies
                .iter()
                .copied()
                .filter(|&index| !(others_only && index == actor))
                .filter(|&index| {
                    st.combatants[index].hp * 100
                        < st.combatants[index].max_hp * SUPPORT_HEAL_THRESHOLD_PERCENT
                })
                .min_by_key(|&index| {
                    (
                        st.combatants[index].hp * 100 / st.combatants[index].max_hp.max(1),
                        index,
                    )
                });
            if let (Some(target), Some(def)) = (wounded, heal) {
                let skill = def.id.clone();
                return Command::Skill { skill, target };
            }
            // The draw order matters: pick the target before building `situation` from it.
            let hostile = pick_hostile_target(st, &enemies, weakest_enemy);
            if let Some(skill) = best_action(db, &skills, &situation(st, hostile)) {
                let target = resolved_target(db, &skill, actor, hostile);
                return Command::Skill { skill, target };
            }
            Command::Attack { target: hostile }
        }
        AiProfile::Aggressive => {
            // The draw order matters: the target comes before the skill roll.
            let hostile = pick_hostile_target(st, &enemies, weakest_enemy);
            if st.rng.chance(AGGRESSIVE_SKILL_CHANCE) {
                if let Some(skill) = best_action(db, &skills, &situation(st, hostile)) {
                    let target = resolved_target(db, &skill, actor, hostile);
                    return Command::Skill { skill, target };
                }
            }
            Command::Attack { target: hostile }
        }
        AiProfile::Trickster => {
            // Fully random on purpose: low-tier enemies must not feel optimal.
            let target = st.rng.pick(&enemies).unwrap_or(weakest_enemy);
            let usable: Vec<Id> = skills
                .iter()
                .filter_map(|id| db.skill(id))
                .filter(|def| def.sp_cost <= sp && def.target.is_hostile())
                .map(|def| def.id.clone())
                .collect();
            if usable.is_empty() {
                return Command::Attack { target };
            }
            let index = st.rng.below(usable.len() as u32) as usize;
            Command::Skill {
                skill: usable[index].clone(),
                target,
            }
        }
    }
}

/// Target index for the command. A self skill ignores it, but naming the actor keeps the log honest.
fn resolved_target(db: &Database, skill: &Id, actor: usize, hostile: usize) -> usize {
    match db.skill(skill) {
        Some(def) if !def.target.is_hostile() => actor,
        _ => hostile,
    }
}

/// Usually the weakest enemy, sometimes a random one. `weakest` comes from the caller's tie-break.
/// Costs one or two RNG draws, whatever the party size.
fn pick_hostile_target(st: &mut BattleState, enemies: &[usize], weakest: usize) -> usize {
    if st.rng.chance(FOCUS_FIRE_CHANCE) {
        weakest
    } else {
        st.rng.pick(enemies).unwrap_or(weakest)
    }
}

fn is_healing(def: &SkillDef) -> bool {
    def.effects
        .iter()
        .any(|effect| matches!(effect, Effect::Heal { .. }))
}

/// Total nominal offensive power of a skill, per target. Crude, but tuning the JSON tunes the AI.
fn total_power(def: &SkillDef) -> i32 {
    def.effects
        .iter()
        .map(|effect| match effect {
            Effect::Damage { power, .. } | Effect::Drain { power, .. } => *power,
            _ => 0,
        })
        .sum()
}

/// Nominal power of the best affordable hit. Only prices attack buffs and debuffs.
/// [`baseline_hp`] prices an action in HP.
fn baseline_power(db: &Database, skills: &[Id], sp: i32) -> i32 {
    let best = skills
        .iter()
        .filter_map(|id| db.skill(id))
        .filter(|def| def.sp_cost <= sp && def.target.is_hostile())
        .map(total_power)
        .max()
        .unwrap_or(0);
    if best > WORTHLESS {
        return best;
    }
    db.skill(BASIC_ATTACK_ID)
        .map(total_power)
        .unwrap_or(FALLBACK_BASELINE)
}

impl Situation {
    /// Fills in [`Situation::baseline_hp`], which needs every other field. Draws nothing from the RNG.
    fn priced(mut self, db: &Database, skills: &[Id]) -> Self {
        self.baseline_hp = baseline_hp(db, skills, &self);
        self
    }
}

/// HP one hit of `power` deals to the target.
/// Must mirror `compute_damage` in resolve.rs, same order and floors, without variance and crit.
fn hit_hp(power: i32, element: Element, at: &Situation) -> i32 {
    let base = power * at.atk / 100;
    let after_def = (base - at.target_def / 2).max(1);
    let resist = at
        .target_resist
        .get(&element)
        .copied()
        .unwrap_or(0)
        .clamp(MIN_RESISTANCE, MAX_RESISTANCE);
    if resist != 0 {
        (after_def * (100 - resist) / 100).max(1)
    } else {
        after_def
    }
}

/// HP a skill's damage deals to one target, or zero if it deals none.
fn skill_hit_hp(def: &SkillDef, at: &Situation) -> i32 {
    def.effects
        .iter()
        .map(|effect| match *effect {
            Effect::Damage { power, element, .. } | Effect::Drain { power, element, .. } => {
                hit_hp(power, element, at)
            }
            _ => 0,
        })
        .sum()
}

/// HP value of one action: the best affordable hit, chosen by HP so a resisted hit cannot set it.
/// Also prices a denied enemy action, since the scorer does not read what the enemy would do.
fn baseline_hp(db: &Database, skills: &[Id], at: &Situation) -> i32 {
    let best = skills
        .iter()
        .filter_map(|id| db.skill(id))
        .filter(|def| def.sp_cost <= at.sp && def.target.is_hostile())
        .map(|def| skill_hit_hp(def, at))
        .max()
        .unwrap_or(0);
    if best > WORTHLESS {
        return best;
    }
    db.skill(BASIC_ATTACK_ID)
        .map(|def| skill_hit_hp(def, at))
        .filter(|&hp| hp > WORTHLESS)
        .unwrap_or_else(|| hit_hp(FALLBACK_BASELINE, Element::Physical, at))
}

/// HP a percentage of attack adds to one hit, ignoring resistance and the toll, which is flat.
/// Uses `base_atk`: the current attack would price a refresh above the buff it refreshes.
fn attack_share_hp(potency: i32, at: &Situation) -> i32 {
    at.baseline * at.base_atk / 100 * potency / 100
}

/// Whether the scorer may pick this skill. Healing is decided by the support branch of `choose`.
/// An ally skill picked here lands on the caster, so one for the others only is no candidate.
fn is_candidate(def: &SkillDef) -> bool {
    matches!(
        def.target,
        TargetKind::OneEnemy
            | TargetKind::AllEnemies
            | TargetKind::SelfOnly
            | TargetKind::OneAlly
            | TargetKind::AllAllies
    )
}

/// How many combatants the skill lands on.
fn affected_count(def: &SkillDef, at: &Situation) -> i32 {
    match def.target {
        TargetKind::AllEnemies => at.enemies.max(1),
        TargetKind::AllAllies => at.allies.max(1),
        _ => 1,
    }
}

/// Price of one status, before its chance to land.
/// A self-buff counts `duration - 1` turns, because applying it costs one; a debuff counts all.
fn status_points(status: StatusKind, potency: i32, duration: u8, at: &Situation) -> i32 {
    let duration = duration as i32;
    let own_turns = (duration - 1).max(0);
    match status {
        // More attack is a larger hit on each own turn under the buff.
        StatusKind::AtkUp => attack_share_hp(potency, at) * own_turns,
        // More speed is more actions, each one worth a whole hit.
        StatusKind::SpdUp => at.baseline_hp * potency / 100 * own_turns,
        // The holder gains `base_def * potency / 100`, and the toll on each hit is half of defence.
        // A guard only stops hits aimed at its holder, so enemy hits are spread evenly over `allies`.
        StatusKind::DefUp => {
            at.base_def * potency / 200 * at.enemies.max(1) * own_turns / at.allies.max(1)
        }
        // The mirror of AtkUp, on the target's turns.
        StatusKind::AtkDown => attack_share_hp(potency, at) * duration,
        // Actions taken away from the target, each valued at one of ours.
        StatusKind::SpdDown => at.baseline_hp * potency / 100 * duration,
        // The target loses `def * potency / 100`, and the toll on each hit is half of defence.
        StatusKind::DefDown => at.target_def * potency / 200 * duration,
        // Bleed is HP, dealt over turns rather than at once.
        StatusKind::Bleed => potency * duration,
        // Healing is the triage branch's decision, not the scorer's.
        StatusKind::Regen => WORTHLESS,
        // A stunned combatant loses its action outright.
        StatusKind::Stun => at.baseline_hp * duration,
    }
}

/// Price of one effect on one full application of the skill.
fn effect_points(effect: &Effect, at: &Situation, targets: i32) -> i32 {
    match *effect {
        Effect::Damage { power, element, .. } | Effect::Drain { power, element, .. } => {
            hit_hp(power, element, at) * targets
        }
        // See status_points: the support branch owns healing.
        Effect::Heal { .. } => WORTHLESS,
        Effect::Status {
            status,
            potency,
            duration,
            chance,
        } => {
            // A debuff is resisted by the target and looked up there, any other status on the actor.
            let (carried, chance) = match status {
                StatusKind::AtkDown
                | StatusKind::DefDown
                | StatusKind::SpdDown
                | StatusKind::Bleed
                | StatusKind::Stun => (
                    &at.target_statuses,
                    landing_chance(chance, at.target_will, at.target_helpless),
                ),
                StatusKind::AtkUp | StatusKind::DefUp | StatusKind::SpdUp | StatusKind::Regen => {
                    (&at.statuses, chance)
                }
            };
            // Pricing the turns a refresh adds was measured and plays worse, see the balance log.
            if carried.iter().any(|active| active.kind == status) {
                return WORTHLESS;
            }
            status_points(status, potency, duration, at) * targets * chance / 100
        }
        Effect::TempoLock { ticks } => {
            let frozen = if targets > 1 {
                &at.freezable
            } else {
                at.target_freezable.as_slice()
            };
            let held: u32 = frozen
                .iter()
                .map(|&temporal| lock_ticks(ticks, temporal))
                .sum();
            at.baseline_hp * held as i32 / TICKS_PER_ACTION
        }
    }
}

/// Worth of a skill now, before its SP cost; `None` if unaffordable, worthless or not a candidate.
/// [`best_action`] charges the SP, because its price depends on the actor's other skills.
fn score_action(def: &SkillDef, at: &Situation) -> Option<i32> {
    if def.sp_cost > at.sp || !is_candidate(def) {
        return None;
    }
    let targets = affected_count(def, at);
    let points: i32 = def
        .effects
        .iter()
        .map(|effect| effect_points(effect, at, targets))
        .sum();
    if points > WORTHLESS {
        Some(points)
    } else {
        None
    }
}

/// Points of the best free skill. Only points above this are bought with SP.
fn free_points(candidates: &[&SkillDef], at: &Situation) -> i32 {
    candidates
        .iter()
        .filter(|def| def.sp_cost == 0)
        .filter_map(|def| score_action(def, at))
        .max()
        .unwrap_or(WORTHLESS)
}

/// Points per SP of the best paid skill other than `exclude`, which is not its own alternative.
/// Floored at zero, so bad alternatives give no discount.
fn best_other_rate(candidates: &[&SkillDef], at: &Situation, exclude: &str, free: i32) -> i32 {
    candidates
        .iter()
        .filter(|def| def.sp_cost > 0 && def.id != exclude)
        .filter_map(|def| score_action(def, at).map(|gross| (gross - free) / def.sp_cost))
        .max()
        .unwrap_or(WORTHLESS)
        .max(WORTHLESS)
}

/// Best candidate net of its SP price, or `None` when nothing scores.
/// Ties go to the last candidate, as in `Iterator::max_by_key`; changing that moves win rates.
fn best_action(db: &Database, skills: &[Id], at: &Situation) -> Option<Id> {
    let candidates: Vec<&SkillDef> = skills.iter().filter_map(|id| db.skill(id)).collect();
    let free = free_points(&candidates, at);

    let mut best: Option<(i32, Id)> = None;
    for def in &candidates {
        let Some(gross) = score_action(def, at) else {
            continue;
        };
        let points = gross - def.sp_cost * best_other_rate(&candidates, at, &def.id, free);
        if points <= WORTHLESS {
            // Not "a bad skill": the same SP buys more elsewhere right now.
            continue;
        }
        let wins = match &best {
            Some((leader, _)) => points >= *leader,
            None => true,
        };
        if wins {
            best = Some((points, def.id.clone()));
        }
    }
    best.map(|(_, id)| id)
}

fn affordable<'a>(
    db: &'a Database,
    skills: &[Id],
    sp: i32,
    predicate: fn(&SkillDef) -> bool,
) -> Option<&'a SkillDef> {
    skills
        .iter()
        .filter_map(|id| db.skill(id))
        .find(|def| def.sp_cost <= sp && predicate(def))
}

/// Temporal resistance of a fighter a tempo lock would hold, or `None` if it would not.
fn freezable(fighter: &Combatant) -> Option<i32> {
    (!fighter.owed_turn).then(|| fighter.resistance(Element::Temporal))
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::state::TEMPO_THRESHOLD;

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

    fn damage(power: i32) -> Effect {
        Effect::Damage {
            power,
            element: Element::Physical,
            variance: 0,
        }
    }

    fn status(status: StatusKind, potency: i32, duration: u8, chance: i32) -> Effect {
        Effect::Status {
            status,
            potency,
            duration,
            chance,
        }
    }

    /// A database of skills alone, so there is no reference for validation to reject.
    fn database(skills: Vec<SkillDef>) -> Database {
        Database::new(Vec::new(), skills, Vec::new()).expect("test content should validate")
    }

    fn ids(skills: &[SkillDef]) -> Vec<Id> {
        skills.iter().map(|def| def.id.clone()).collect()
    }

    /// Two enemies, one ally, Jotaro's attack, a target with no defence and no will, nobody under a
    /// status: one action is a 120 HP hit, and a guard of potency 60 takes 30 HP off each hit.
    fn healthy(sp: i32) -> Situation {
        Situation {
            sp,
            atk: 120,
            base_atk: 120,
            base_def: 100,
            statuses: Vec::new(),
            enemies: 2,
            allies: 1,
            baseline: 100,
            baseline_hp: 120,
            target_resist: Resistances::new(),
            target_def: 0,
            target_will: 0,
            target_helpless: false,
            target_statuses: Vec::new(),
            target_freezable: Some(0),
            freezable: vec![0, 0],
        }
    }

    fn guard(potency: i32) -> SkillDef {
        skill(
            "guard",
            TargetKind::SelfOnly,
            0,
            vec![status(StatusKind::DefUp, potency, 2, 100)],
        )
    }

    /// Jotaro's actual repertoire.
    fn jotaro_skills() -> Vec<SkillDef> {
        vec![
            skill(BASIC_ATTACK_ID, TargetKind::OneEnemy, 0, vec![damage(100)]),
            skill("rush", TargetKind::OneEnemy, 18, vec![damage(195)]),
            skill(
                "halt",
                TargetKind::AllEnemies,
                45,
                vec![Effect::TempoLock { ticks: 6 }, damage(60)],
            ),
        ]
    }

    #[test]
    fn a_skill_the_actor_cannot_pay_for_is_not_a_candidate() {
        let expensive = skill("expensive", TargetKind::OneEnemy, 30, vec![damage(200)]);
        assert_eq!(score_action(&expensive, &healthy(29)), None);
        assert_eq!(score_action(&expensive, &healthy(30)), Some(240));
    }

    #[test]
    fn a_healing_skill_aimed_at_an_ally_still_scores_worthless() {
        // A heal is a candidate, but priced at WORTHLESS: the support branch of `choose` owns healing.
        let heal = skill(
            "heal",
            TargetKind::OneAlly,
            10,
            vec![Effect::Heal { power: 140 }],
        );
        assert_eq!(score_action(&heal, &healthy(100)), None);
    }

    #[test]
    fn an_ally_targeted_buff_is_now_a_reachable_candidate() {
        let encourage = skill(
            "encourage",
            TargetKind::OneAlly,
            0,
            vec![status(StatusKind::AtkUp, 40, 3, 100)],
        );
        assert!(score_action(&encourage, &healthy(100)).is_some());
    }

    /// The scorer aims an ally skill at its user, and the rules would refuse this one.
    #[test]
    fn a_buff_for_another_ally_is_not_a_candidate() {
        let cheer = skill(
            "cheer",
            TargetKind::OtherAlly,
            0,
            vec![status(StatusKind::AtkUp, 40, 3, 100)],
        );
        assert_eq!(score_action(&cheer, &healthy(100)), None);
    }

    #[test]
    fn an_all_allies_buff_is_now_a_reachable_candidate_and_scales_with_ally_count() {
        let rally = skill(
            "rally",
            TargetKind::AllAllies,
            0,
            vec![status(StatusKind::AtkUp, 40, 3, 100)],
        );
        let two_allies = Situation {
            allies: 2,
            ..healthy(100)
        };
        let one_ally = Situation {
            allies: 1,
            ..healthy(100)
        };
        let with_two = score_action(&rally, &two_allies).expect("should score");
        let with_one = score_action(&rally, &one_ally).expect("should score");
        assert_eq!(with_two, with_one * 2);
    }

    #[test]
    fn a_non_hostile_skill_resolves_its_target_to_the_caster() {
        let encourage = skill(
            "encourage",
            TargetKind::OneAlly,
            0,
            vec![status(StatusKind::AtkUp, 40, 3, 100)],
        );
        let db = database(vec![encourage.clone()]);
        let actor = 0;
        let some_hostile = 7;
        assert_eq!(
            resolved_target(&db, &encourage.id, actor, some_hostile),
            actor
        );
    }

    #[test]
    fn an_area_attack_is_worth_its_power_once_per_target() {
        let volley = skill("volley", TargetKind::AllEnemies, 24, vec![damage(110)]);
        assert_eq!(score_action(&volley, &healthy(24)), Some(264));
        let alone = Situation {
            enemies: 1,
            ..healthy(24)
        };
        assert_eq!(score_action(&volley, &alone), Some(132));
    }

    #[test]
    fn drain_counts_as_damage() {
        let drain = skill(
            "drain",
            TargetKind::OneEnemy,
            12,
            vec![Effect::Drain {
                power: 120,
                element: Element::Psychic,
            }],
        );
        assert_eq!(score_action(&drain, &healthy(12)), Some(144));
    }

    /// HP prevented is HP, so a guard's price does not depend on the holder's attack.
    #[test]
    fn hp_denominated_effects_are_not_converted() {
        let braced = guard(60);
        assert_eq!(score_action(&braced, &healthy(0)), Some(60));
        let weak_attacker = Situation {
            atk: 60,
            ..healthy(0)
        };
        assert_eq!(score_action(&braced, &weak_attacker), Some(60));
    }

    /// At potency 60 over two turns, bracing prevents less than an attack deals.
    #[test]
    fn bracing_is_declined_at_the_potency_the_game_ships() {
        let skills = vec![
            skill("punch", TargetKind::OneEnemy, 0, vec![damage(100)]),
            guard(60),
        ];
        let list = ids(&skills);
        let db = database(skills);
        assert_eq!(
            best_action(&db, &list, &healthy(0)).as_deref(),
            Some("punch")
        );
    }

    /// The scorer is not biased against defence: at four times the potency it chooses the guard.
    #[test]
    fn bracing_wins_once_it_prevents_more_than_an_attack_deals() {
        let skills = vec![
            skill("punch", TargetKind::OneEnemy, 0, vec![damage(100)]),
            guard(240),
        ];
        let list = ids(&skills);
        let db = database(skills);
        assert_eq!(
            best_action(&db, &list, &healthy(0)).as_deref(),
            Some("guard")
        );
    }

    /// A guard protects one body, so in a party of four it prevents a quarter as much.
    #[test]
    fn a_guard_is_priced_over_the_hits_aimed_at_its_holder() {
        let braced = guard(60);
        let party_of_four = Situation {
            allies: 4,
            ..healthy(0)
        };
        // 30 per hit, two enemies, one turn: 60 HP alone, 15 HP among four allies.
        assert_eq!(score_action(&braced, &healthy(0)), Some(60));
        assert_eq!(score_action(&braced, &party_of_four), Some(15));
    }

    /// The price is the toll `state.rs` really adds, a share of the holder's own defence.
    #[test]
    fn a_guard_is_priced_at_the_toll_it_adds() {
        let (_, mut st) = infirmary();
        let holder = &mut st.combatants[0];
        holder.base.def = 80;
        let before = holder.def() / 2;
        holder.apply_status(StatusKind::DefUp, 60, 2);
        let added = holder.def() / 2 - before;
        assert_eq!(added, 24);

        let at = Situation {
            base_def: 80,
            ..healthy(0)
        };
        // Two enemy hits over the one turn the guard covers.
        assert_eq!(score_action(&guard(60), &at), Some(added * 2));
    }

    /// A guard that beats a punch for a lone combatant loses to it in a party of four.
    #[test]
    fn a_guard_worth_taking_alone_is_declined_in_a_party_of_four() {
        let skills = vec![
            skill("punch", TargetKind::OneEnemy, 0, vec![damage(100)]),
            guard(240),
        ];
        let list = ids(&skills);
        let db = database(skills);
        let party_of_four = Situation {
            allies: 4,
            ..healthy(0)
        };
        assert_eq!(
            best_action(&db, &list, &healthy(0)).as_deref(),
            Some("guard")
        );
        assert_eq!(
            best_action(&db, &list, &party_of_four).as_deref(),
            Some("punch")
        );
    }

    /// Resistance changes a hit's price as it changes the real hit in `compute_damage`.
    #[test]
    fn a_resisted_element_is_priced_lower_than_an_unresisted_one() {
        let physical = skill("jab", TargetKind::OneEnemy, 0, vec![damage(100)]);
        let mut resisted = healthy(0);
        resisted.target_resist.insert(Element::Physical, 25);
        let mut neutral = healthy(0);
        neutral.target_resist.insert(Element::Physical, 0);

        let resisted_score = score_action(&physical, &resisted).unwrap();
        let neutral_score = score_action(&physical, &neutral).unwrap();
        assert!(resisted_score < neutral_score);
        assert_eq!(resisted_score, neutral_score * 75 / 100);
    }

    /// An area skill is worth its power once per living enemy, so it loses its edge with one left.
    /// That is why emerald_snare's share falls as enemy attack rises: Kakyoin rarely sees one left.
    #[test]
    fn an_all_enemies_skill_loses_its_edge_once_only_one_enemy_remains() {
        let skills = vec![
            skill(BASIC_ATTACK_ID, TargetKind::OneEnemy, 0, vec![damage(100)]),
            skill(
                "snare",
                TargetKind::OneEnemy,
                15,
                vec![damage(75), status(StatusKind::SpdDown, 30, 3, 80)],
            ),
            skill("splash", TargetKind::AllEnemies, 22, vec![damage(105)]),
        ];
        let list = ids(&skills);
        let db = database(skills);

        let two_enemies = Situation {
            enemies: 2,
            ..healthy(145)
        };
        let one_enemy = Situation {
            enemies: 1,
            ..healthy(145)
        };

        assert_eq!(
            best_action(&db, &list, &two_enemies).as_deref(),
            Some("splash"),
            "with two enemies up, the AllEnemies multiplier should win"
        );
        assert_eq!(
            best_action(&db, &list, &one_enemy).as_deref(),
            Some("snare"),
            "drop to one enemy and the OneEnemy skill should win instead"
        );
    }

    /// 40% over three turns returns 0.8 of a hit for the price of one.
    #[test]
    fn an_attack_buff_worth_less_than_one_hit_is_declined() {
        let rage = skill(
            "rage",
            TargetKind::SelfOnly,
            10,
            vec![status(StatusKind::AtkUp, 40, 3, 100)],
        );
        let punch = skill("punch", TargetKind::OneEnemy, 0, vec![damage(100)]);
        // 40% of a 120 HP hit is 48, on each of two own turns under the buff.
        assert_eq!(score_action(&rage, &healthy(10)), Some(96));
        let skills = vec![rage, punch];
        let list = ids(&skills);
        let db = database(skills);
        assert_eq!(
            best_action(&db, &list, &healthy(10)).as_deref(),
            Some("punch")
        );
    }

    #[test]
    fn a_tempo_lock_is_priced_in_the_enemy_actions_it_denies() {
        let halt = skill(
            "halt",
            TargetKind::AllEnemies,
            45,
            vec![Effect::TempoLock { ticks: 6 }, damage(60)],
        );
        let against_three = Situation {
            enemies: 3,
            freezable: vec![0, 0, 0],
            baseline: 140,
            baseline_hp: 168,
            ..healthy(45)
        };
        // 252 HP of denied actions (168 * 6 * 3 / 12) plus 72 damage on each of three targets.
        assert_eq!(score_action(&halt, &against_three), Some(468));
    }

    /// A lock on an area counts heads, a lock on one fighter looks at that fighter, and both shorten
    /// it by the temporal resistance they meet.
    #[test]
    fn a_tempo_lock_is_priced_only_for_those_it_would_hold() {
        let lock = Effect::TempoLock {
            ticks: TICKS_PER_ACTION as u32,
        };
        let price = |target_freezable: Option<i32>, freezable: &[i32], targets: i32| {
            let at = Situation {
                enemies: 3,
                target_freezable,
                freezable: freezable.to_vec(),
                ..healthy(0)
            };
            effect_points(&lock, &at, targets)
        };
        // One denied action is 120 HP.
        assert_eq!(price(Some(0), &[0, 0, 0], 3), 360);
        assert_eq!(price(None, &[0, 0], 3), 240);
        assert_eq!(price(Some(50), &[50, 0], 3), 180);
        assert_eq!(price(Some(0), &[50, 0], 1), 120);
        assert_eq!(price(Some(50), &[50, 0], 1), 60);
        assert_eq!(price(None, &[0, 0], 1), WORTHLESS);
    }

    /// Eight ticks deny two thirds of an action each: worth a turn on two fighters, not on one, and
    /// not on three who shrug off three quarters of it.
    #[test]
    fn choose_holds_an_area_lock_until_enough_fighters_can_be_frozen() {
        let (_, mut st) = infirmary();
        let hold = skill(
            "hold",
            TargetKind::AllEnemies,
            0,
            vec![Effect::TempoLock { ticks: 8 }],
        );
        let db = database(vec![
            skill(BASIC_ATTACK_ID, TargetKind::OneEnemy, 0, vec![damage(100)]),
            hold.clone(),
        ]);
        let foe = 3;
        st.combatants[foe].skills = vec![BASIC_ATTACK_ID.to_string(), hold.id];
        let mut holds = |owed: [bool; 4], temporal: i32| {
            for (fighter, owed_turn) in st.combatants.iter_mut().zip(owed) {
                fighter.owed_turn = owed_turn;
                fighter.resist.insert(Element::Temporal, temporal);
            }
            (0..50).any(|_| {
                matches!(choose(&db, &mut st, foe), Command::Skill { skill, .. } if skill == "hold")
            })
        };

        assert!(holds([false, false, false, false], 0));
        assert!(holds([true, false, false, true], 0));
        assert!(!holds([true, true, false, false], 0));
        assert!(!holds([false, false, false, false], 75));
    }

    #[test]
    fn a_status_that_may_not_land_is_priced_at_its_chance() {
        let slam = skill(
            "slam",
            TargetKind::OneEnemy,
            22,
            vec![damage(140), status(StatusKind::Stun, 0, 1, 40)],
        );
        // 168 damage (140 power at atk 120) plus 40% of one denied 120 HP action.
        assert_eq!(score_action(&slam, &healthy(22)), Some(216));
    }

    /// The will that resists a status in `resolve.rs` lowers its price too. Nobody resists a buff.
    #[test]
    fn a_hostile_status_is_priced_after_the_targets_will() {
        let against = |target_will: i32| Situation {
            target_will,
            ..healthy(0)
        };
        let stun = status(StatusKind::Stun, 0, 1, 40);
        // A denied action is 120 HP: 40% of it, 20% against a will of 40, and never under 5%.
        assert_eq!(effect_points(&stun, &against(0), 1), 48);
        assert_eq!(effect_points(&stun, &against(40), 1), 24);
        assert_eq!(effect_points(&stun, &against(200), 1), 6);
        // All of it, whatever the will, once the target cannot resist.
        let frozen = Situation {
            target_helpless: true,
            ..against(200)
        };
        assert_eq!(effect_points(&stun, &frozen, 1), 120);

        let rage = status(StatusKind::AtkUp, 35, 2, 100);
        assert_eq!(effect_points(&rage, &against(200), 1), 42);
    }

    /// A buff is looked up on the actor and a debuff on the target. Even one turn left is enough.
    #[test]
    fn a_status_its_recipient_still_carries_is_worth_nothing() {
        use StatusKind::*;
        let carry = |kinds: &[StatusKind]| -> Vec<Status> {
            kinds
                .iter()
                .map(|&kind| Status {
                    kind,
                    potency: 40,
                    remaining: 1,
                })
                .collect()
        };
        let price = |kind: StatusKind, own: &[StatusKind], target: &[StatusKind]| {
            let at = Situation {
                statuses: carry(own),
                target_statuses: carry(target),
                ..armoured(0)
            };
            effect_points(&status(kind, 40, 3, 100), &at, 1)
        };

        for kind in [AtkUp, DefUp, SpdUp] {
            let fresh = price(kind, &[], &[]);
            assert!(fresh > WORTHLESS, "{kind:?}");
            assert_eq!(price(kind, &[kind], &[]), WORTHLESS, "{kind:?}");
            assert_eq!(price(kind, &[Regen], &[kind]), fresh, "{kind:?}");
        }
        for kind in [AtkDown, DefDown, SpdDown, Bleed, Stun] {
            let fresh = price(kind, &[], &[]);
            assert!(fresh > WORTHLESS, "{kind:?}");
            assert_eq!(price(kind, &[], &[kind]), WORTHLESS, "{kind:?}");
            assert_eq!(price(kind, &[kind], &[Regen]), fresh, "{kind:?}");
        }
    }

    #[test]
    fn bleed_is_priced_as_the_damage_it_will_deal() {
        let flare = skill(
            "flare",
            TargetKind::OneEnemy,
            16,
            vec![damage(150), status(StatusKind::Bleed, 25, 3, 60)],
        );
        // 180 damage (150 power at atk 120) plus 60% of 75 HP over three turns: 45.
        assert_eq!(score_action(&flare, &healthy(16)), Some(225));
    }

    /// The barrage buys 114 HP above a free strike for 18 SP; the tempo lock buys 144 for 45.
    #[test]
    fn sp_is_priced_at_the_best_other_use_of_it() {
        let skills = jotaro_skills();
        let candidates: Vec<&SkillDef> = skills.iter().collect();
        let at = healthy(80);

        assert_eq!(free_points(&candidates, &at), 120);
        // Pricing the lock, the alternative is the barrage: (234 - 120) / 18 = 6.
        assert_eq!(best_other_rate(&candidates, &at, "halt", 120), 6);
        // Pricing the barrage, the alternative is the lock: (264 - 120) / 45 = 3.
        assert_eq!(best_other_rate(&candidates, &at, "rush", 120), 3);
        // 264 is the lock's own score, so no alternative beats it and nothing is charged.
        assert_eq!(best_other_rate(&candidates, &at, "rush", 264), 0);
    }

    /// The lock is outbid, not disliked: take the barrage away and the same arithmetic picks it.
    #[test]
    fn an_expensive_denial_loses_to_the_barrage_it_would_forgo() {
        let skills = jotaro_skills();
        let list = ids(&skills);
        let db = database(skills);
        assert_eq!(
            best_action(&db, &list, &healthy(80)).as_deref(),
            Some("rush")
        );

        let without_barrage: Vec<SkillDef> = jotaro_skills()
            .into_iter()
            .filter(|def| def.id != "rush")
            .collect();
        let list = ids(&without_barrage);
        let db = database(without_barrage);
        assert_eq!(
            best_action(&db, &list, &healthy(80)).as_deref(),
            Some("halt")
        );
    }

    /// A cheap efficient skill outbids a bigger one, which returns once the cheap one is gone.
    #[test]
    fn a_skill_is_declined_when_the_same_sp_buys_more_elsewhere() {
        let cheap = skill("cheap", TargetKind::OneEnemy, 5, vec![damage(150)]);
        let heavy = skill("heavy", TargetKind::OneEnemy, 40, vec![damage(120)]);
        let strike = skill(BASIC_ATTACK_ID, TargetKind::OneEnemy, 0, vec![damage(100)]);

        let skills = vec![strike.clone(), heavy.clone(), cheap];
        let list = ids(&skills);
        let db = database(skills);
        assert_eq!(
            best_action(&db, &list, &healthy(80)).as_deref(),
            Some("cheap")
        );

        let skills = vec![strike, heavy];
        let list = ids(&skills);
        let db = database(skills);
        assert_eq!(
            best_action(&db, &list, &healthy(80)).as_deref(),
            Some("heavy"),
            "with no cheaper converter to forgo, the heavy skill is worth its SP"
        );
    }

    #[test]
    fn a_tie_resolves_to_the_last_declared_skill() {
        let skills = vec![
            skill("first", TargetKind::OneEnemy, 0, vec![damage(100)]),
            skill("second", TargetKind::OneEnemy, 0, vec![damage(100)]),
        ];
        let list = ids(&skills);
        let db = database(skills);
        assert_eq!(
            best_action(&db, &list, &healthy(0)).as_deref(),
            Some("second")
        );
    }

    #[test]
    fn an_actor_with_nothing_affordable_scores_nothing() {
        let skills = vec![skill("costly", TargetKind::OneEnemy, 45, vec![damage(60)])];
        let list = ids(&skills);
        let db = database(skills);
        assert_eq!(best_action(&db, &list, &healthy(10)), None);
    }

    #[test]
    fn the_baseline_falls_back_to_the_basic_attack_when_nothing_is_affordable() {
        let skills = vec![
            skill(BASIC_ATTACK_ID, TargetKind::OneEnemy, 0, vec![damage(100)]),
            skill("costly", TargetKind::OneEnemy, 45, vec![damage(195)]),
        ];
        let list = ids(&skills);
        let db = database(skills);
        assert_eq!(baseline_power(&db, &list, 45), 195);
        assert_eq!(baseline_power(&db, &list, 0), 100);
    }

    /// Defence 40 is a 20 HP toll, with no resistances: one action is a 100-power hit, 120 - 20.
    fn armoured(sp: i32) -> Situation {
        Situation {
            target_def: 40,
            baseline_hp: 100,
            ..healthy(sp)
        }
    }

    /// An action denied in any way costs exactly one hit; bleed and guard are the HP they move.
    #[test]
    fn every_effect_kind_is_priced_in_hp() {
        let at = Situation {
            enemies: 1,
            ..armoured(0)
        };
        let one = |effect: Effect| effect_points(&effect, &at, 1);

        // The hit itself: 120 before the toll, 100 after it.
        assert_eq!(one(damage(100)), 100);
        assert_eq!(
            one(Effect::Drain {
                power: 100,
                element: Element::Physical,
            }),
            100
        );
        // One action denied, three ways, each worth that same hit.
        assert_eq!(one(status(StatusKind::Stun, 0, 1, 100)), 100);
        assert_eq!(
            one(Effect::TempoLock {
                ticks: TICKS_PER_ACTION as u32
            }),
            100
        );
        assert_eq!(one(status(StatusKind::SpdDown, 100, 1, 100)), 100);
        // HP as HP: no conversion by the actor's attack.
        assert_eq!(one(status(StatusKind::Bleed, 25, 3, 100)), 75);
        assert_eq!(one(status(StatusKind::DefUp, 60, 2, 100)), 30);
        // A share of the hit before the toll: 25% of 120, not of 100.
        assert_eq!(one(status(StatusKind::AtkDown, 25, 1, 100)), 30);
        assert_eq!(one(status(StatusKind::AtkUp, 25, 2, 100)), 30);
        // Half of the defence the target loses comes off each hit's toll.
        assert_eq!(one(status(StatusKind::DefDown, 50, 1, 100)), 10);
    }

    /// Halving attack lowers the hit and every effect priced in actions, not the bleed or the guard.
    #[test]
    fn only_hit_valued_effects_follow_the_actors_attack() {
        let strong = armoured(0);
        let weak = Situation {
            atk: 60,
            baseline_hp: 40,
            ..armoured(0)
        };
        let bleed = status(StatusKind::Bleed, 25, 3, 100);
        let guard = status(StatusKind::DefUp, 60, 3, 100);
        let stun = status(StatusKind::Stun, 0, 1, 100);

        assert_eq!(effect_points(&bleed, &strong, 1), 75);
        assert_eq!(effect_points(&bleed, &weak, 1), 75);
        assert_eq!(effect_points(&guard, &strong, 1), 120);
        assert_eq!(effect_points(&guard, &weak, 1), 120);
        assert_eq!(effect_points(&damage(100), &weak, 1), 40);
        assert_eq!(effect_points(&stun, &weak, 1), 40);
    }

    /// The baseline counts defence and resistance, so a resisted element can lose to a weaker hit.
    #[test]
    fn the_hp_baseline_is_the_best_affordable_hit_against_the_target() {
        let skills = vec![
            skill(BASIC_ATTACK_ID, TargetKind::OneEnemy, 0, vec![damage(100)]),
            skill(
                "flare",
                TargetKind::OneEnemy,
                16,
                vec![Effect::Damage {
                    power: 150,
                    element: Element::Fire,
                    variance: 0,
                }],
            ),
        ];
        let list = ids(&skills);
        let db = database(skills);

        // 150 power at atk 120 is 180, minus the 20 toll.
        assert_eq!(baseline_hp(&db, &list, &armoured(16)), 160);
        // Unaffordable: the strike, 120 - 20.
        assert_eq!(baseline_hp(&db, &list, &armoured(15)), 100);
        // Fire resisted 75%: 160 becomes 40, and the strike's 100 wins.
        let mut fireproof = armoured(16);
        fireproof.target_resist.insert(Element::Fire, 75);
        assert_eq!(baseline_hp(&db, &list, &fireproof), 100);
    }

    #[test]
    fn the_hp_baseline_falls_back_to_a_nominal_hit_without_a_basic_attack() {
        let skills = vec![skill("costly", TargetKind::OneEnemy, 45, vec![damage(195)])];
        let list = ids(&skills);
        let db = database(skills);
        // FALLBACK_BASELINE is 100 power: 120 at atk 120, minus the 20 toll.
        assert_eq!(baseline_hp(&db, &list, &armoured(0)), 100);
    }

    /// `priced` fills in the baseline and nothing else.
    #[test]
    fn pricing_a_situation_sets_only_its_baseline() {
        let skills = vec![skill(
            BASIC_ATTACK_ID,
            TargetKind::OneEnemy,
            0,
            vec![damage(100)],
        )];
        let list = ids(&skills);
        let db = database(skills);
        let priced = Situation {
            baseline_hp: 0,
            ..armoured(7)
        }
        .priced(&db, &list);
        assert_eq!(priced.baseline_hp, 100);
        assert_eq!(priced.sp, 7);
        assert_eq!(priced.baseline, 100);
        assert_eq!(priced.target_def, 40);
    }

    /// At +35% the current attack is 162, but the next +35% is still priced on the base of 120.
    /// Otherwise every refresh outbids the buff it refreshes.
    #[test]
    fn an_attack_buff_is_priced_on_the_base_attack_not_the_buffed_one() {
        let rage = status(StatusKind::AtkUp, 35, 2, 100);
        let fresh = healthy(0);
        let buffed = Situation {
            atk: 162,
            ..healthy(0)
        };
        // 100 power at base 120 is 120 HP; 35% of it is 42, for one own turn.
        assert_eq!(effect_points(&rage, &fresh, 1), 42);
        assert_eq!(effect_points(&rage, &buffed, 1), 42);
        // The debuff mirrors it, on the actor's own exchange rate.
        let wither = status(StatusKind::AtkDown, 35, 1, 100);
        assert_eq!(effect_points(&wither, &buffed, 1), 42);
        // The hit itself does use the buffed attack: 162 against no defence.
        assert_eq!(effect_points(&damage(100), &buffed, 1), 162);
    }

    /// Durations above one tell multiplying from dividing.
    /// `spd_up` and `def_down` are in no shipped skill yet, so only this pins their prices.
    #[test]
    fn statuses_are_priced_over_their_whole_duration() {
        let at = armoured(0);
        let one = |effect: Effect| effect_points(&effect, &at, 1);

        // Two denied actions at 100 HP each.
        assert_eq!(one(status(StatusKind::Stun, 0, 2, 100)), 200);
        // 60% of the 100 HP action again on each of two own turns (3 - 1).
        assert_eq!(one(status(StatusKind::SpdUp, 60, 3, 100)), 120);
        // 50% of 40 defence is 20, half of that off each of three hits.
        assert_eq!(one(status(StatusKind::DefDown, 50, 3, 100)), 30);
    }

    /// An actor with no affordable hit is priced by the database's basic attack, not by zero.
    #[test]
    fn the_power_baseline_reads_the_basic_attack_even_when_the_actor_lacks_it() {
        let skills = vec![
            skill(BASIC_ATTACK_ID, TargetKind::OneEnemy, 0, vec![damage(100)]),
            skill("costly", TargetKind::OneEnemy, 45, vec![damage(195)]),
        ];
        let db = database(skills);
        let own = vec!["costly".to_string()];
        assert_eq!(baseline_power(&db, &own, 0), 100);
    }

    /// The content's basic attack comes before the built-in 100-power hit, unless it deals no damage.
    #[test]
    fn the_hp_baseline_prefers_the_contents_basic_attack_to_the_built_in_one() {
        let own = vec!["costly".to_string()];
        let costly = skill("costly", TargetKind::OneEnemy, 45, vec![damage(195)]);

        let heavy_strike = skill(BASIC_ATTACK_ID, TargetKind::OneEnemy, 0, vec![damage(150)]);
        let db = database(vec![heavy_strike, costly.clone()]);
        // 150 power at atk 120 is 180, minus the 20 toll.
        assert_eq!(baseline_hp(&db, &own, &armoured(0)), 160);

        let harmless_strike = skill(
            BASIC_ATTACK_ID,
            TargetKind::OneEnemy,
            0,
            vec![status(StatusKind::AtkDown, 10, 1, 100)],
        );
        let db = database(vec![harmless_strike, costly]);
        // The built-in 100 power: 120 - 20.
        assert_eq!(baseline_hp(&db, &own, &armoured(0)), 100);
    }

    /// A Support medic (0), two allies (1, 2) and one foe (3), with a free heal and the basic attack.
    fn infirmary() -> (Database, BattleState) {
        use crate::data::{CombatantDef, Stats, Team};
        let member = |id: &str, team: Team, ai: AiProfile| CombatantDef {
            id: id.to_string(),
            name: id.to_string(),
            team,
            stats: Stats {
                hp: 100,
                sp: 50,
                atk: 100,
                def: 0,
                spd: 10,
                will: 0,
            },
            stand: None,
            skills: vec![BASIC_ATTACK_ID.to_string(), "mend".to_string()],
            ai,
            resist: Resistances::new(),
            provenance: None,
        };
        let db = Database::new(
            Vec::new(),
            vec![
                skill(BASIC_ATTACK_ID, TargetKind::OneEnemy, 0, vec![damage(100)]),
                skill(
                    "mend",
                    TargetKind::OneAlly,
                    0,
                    vec![Effect::Heal { power: 30 }],
                ),
            ],
            vec![
                member("pc.medic", Team::Party, AiProfile::Support),
                member("pc.a", Team::Party, AiProfile::Aggressive),
                member("pc.b", Team::Party, AiProfile::Aggressive),
                member("npc.foe", Team::Foe, AiProfile::Aggressive),
            ],
        )
        .expect("test content should validate");
        let party: Vec<Id> = ["pc.medic", "pc.a", "pc.b"]
            .iter()
            .map(|id| id.to_string())
            .collect();
        let st = BattleState::build(&db, &party, &["npc.foe".to_string()], 11)
            .expect("the test battle instantiates");
        (db, st)
    }

    fn heals(command: &Command) -> Option<usize> {
        match command {
            Command::Skill { skill, target } if skill == "mend" => Some(*target),
            _ => None,
        }
    }

    /// The medic heals below 55% of HP and fights on at 55% or above.
    #[test]
    fn support_heals_below_the_threshold_and_not_at_it() {
        let (db, mut st) = infirmary();
        st.combatants[1].hp = 90;
        assert_eq!(heals(&choose(&db, &mut st, 0)), None, "90% is healthy");
        st.combatants[1].hp = 55;
        assert_eq!(
            heals(&choose(&db, &mut st, 0)),
            None,
            "55% is not below 55%"
        );
        st.combatants[1].hp = 54;
        assert_eq!(heals(&choose(&db, &mut st, 0)), Some(1));
    }

    /// The lowest share of HP, not the lowest number: 60 of 200 is worse off than 50 of 100.
    #[test]
    fn support_heals_the_lowest_share_of_hp_first() {
        let (db, mut st) = infirmary();
        st.combatants[1].hp = 50;
        st.combatants[2].max_hp = 200;
        st.combatants[2].hp = 60;
        assert_eq!(heals(&choose(&db, &mut st, 0)), Some(2));
    }

    /// A medic worse off than everyone still heals the others, when the heal cannot reach the medic.
    #[test]
    fn support_skips_itself_when_its_heal_reaches_only_the_others() {
        let (db, mut st) = infirmary();
        st.combatants[0].hp = 10;
        st.combatants[2].hp = 40;
        assert_eq!(heals(&choose(&db, &mut st, 0)), Some(0));

        let mut mend = db.skill("mend").expect("the medic's heal").clone();
        mend.target = TargetKind::OtherAlly;
        let strike = skill(BASIC_ATTACK_ID, TargetKind::OneEnemy, 0, vec![damage(100)]);
        let db = database(vec![strike, mend]);
        assert_eq!(heals(&choose(&db, &mut st, 0)), Some(2));
        st.combatants[2].hp = 100;
        assert_eq!(heals(&choose(&db, &mut st, 0)), None);
    }

    /// One party member (0) against one foe (1), both with `ai` and every skill in `skills`.
    fn duel(ai: AiProfile, skills: Vec<SkillDef>) -> (Database, BattleState) {
        use crate::data::{CombatantDef, Stats, Team};
        let known = ids(&skills);
        let fighter = |id: &str, team: Team| CombatantDef {
            id: id.to_string(),
            name: id.to_string(),
            team,
            stats: Stats {
                hp: 100,
                sp: 10,
                atk: 100,
                def: 0,
                spd: 10,
                will: 0,
            },
            stand: None,
            skills: known.clone(),
            ai,
            resist: Resistances::new(),
            provenance: None,
        };
        let db = Database::new(
            Vec::new(),
            skills,
            vec![
                fighter("npc.imp", Team::Foe),
                fighter("pc.mark", Team::Party),
            ],
        )
        .expect("test content should validate");
        let st = BattleState::build(&db, &["pc.mark".to_string()], &["npc.imp".to_string()], 5)
            .expect("the test battle instantiates");
        (db, st)
    }

    /// Each row changes the foe that chooses (1) or its target (0) and says whether the skill still
    /// beats a strike. A row on the wrong combatant catches a `Situation` read off the other side.
    #[test]
    fn choose_reads_every_fact_off_the_right_combatant() {
        use StatusKind::*;
        type Change = fn(&mut [Combatant]);
        fn temporal(percent: i32) -> Resistances {
            [(Element::Temporal, percent)].into_iter().collect()
        }
        let rage = (TargetKind::SelfOnly, status(AtkUp, 100, 4, 100));
        let wither = (TargetKind::OneEnemy, status(AtkDown, 100, 3, 40));
        let brace = (TargetKind::SelfOnly, status(DefUp, 60, 2, 100));
        let hold = (TargetKind::OneEnemy, Effect::TempoLock { ticks: 24 });
        let rows: [((TargetKind, Effect), Change, bool); 17] = [
            (rage, |_| {}, true),
            (rage, |c| c[1].apply_status(AtkUp, 100, 1), false),
            (rage, |c| c[0].apply_status(AtkUp, 100, 1), true),
            (wither, |_| {}, true),
            (wither, |c| c[0].apply_status(AtkDown, 100, 1), false),
            (wither, |c| c[1].apply_status(AtkDown, 100, 1), true),
            (wither, |c| c[0].base.will = 60, false),
            (wither, |c| c[1].base.will = 60, true),
            (
                wither,
                |c| {
                    c[0].base.will = 60;
                    c[0].tempo_lock = 1;
                },
                true,
            ),
            (
                wither,
                |c| {
                    c[0].base.will = 60;
                    c[1].tempo_lock = 1;
                },
                false,
            ),
            (
                brace,
                |c| {
                    // A guard adds a share of the base, whatever else moves the stat.
                    c[1].base.def = 400;
                    c[1].apply_status(DefDown, 50, 1);
                },
                true,
            ),
            (brace, |c| c[0].base.def = 400, false),
            (hold, |_| {}, true),
            (hold, |c| c[0].owed_turn = true, false),
            (hold, |c| c[1].owed_turn = true, true),
            (hold, |c| c[0].resist = temporal(75), false),
            (hold, |c| c[1].resist = temporal(75), true),
        ];

        for ai in [AiProfile::Aggressive, AiProfile::Support] {
            for (row, ((target, effect), change, chosen)) in rows.into_iter().enumerate() {
                let (db, mut st) = duel(
                    ai,
                    vec![
                        skill(BASIC_ATTACK_ID, TargetKind::OneEnemy, 0, vec![damage(100)]),
                        skill("other", target, 0, vec![effect]),
                    ],
                );
                change(&mut st.combatants);
                // Many tries: the aggressive profile strikes without scoring on 35% of its turns.
                let picked = (0..50).any(|_| match choose(&db, &mut st, 1) {
                    Command::Skill { skill, .. } => skill == "other",
                    _ => false,
                });
                assert_eq!(picked, chosen, "{ai:?}, row {row}");
            }
        }
    }

    /// Random, but only among hostile skills it can pay for: never a self-buff.
    #[test]
    fn a_trickster_only_picks_affordable_hostile_skills() {
        let (db, mut st) = duel(
            AiProfile::Trickster,
            vec![
                skill(BASIC_ATTACK_ID, TargetKind::OneEnemy, 0, vec![damage(100)]),
                skill("costly", TargetKind::OneEnemy, 40, vec![damage(200)]),
                skill(
                    "pump",
                    TargetKind::SelfOnly,
                    0,
                    vec![status(StatusKind::AtkUp, 30, 2, 100)],
                ),
            ],
        );

        for _ in 0..200 {
            match choose(&db, &mut st, 1) {
                Command::Skill { skill, target } => {
                    assert_eq!(skill, BASIC_ATTACK_ID);
                    assert_eq!(target, 0);
                }
                other => panic!("one usable skill was available, got {other:?}"),
            }
        }
    }
}
