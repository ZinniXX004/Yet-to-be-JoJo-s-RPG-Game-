//! The balance harness as library code: [`run_batch`] plays each [`Matchup`] over its seeds.
//!
//! 1. No I/O: files, tables and exit codes belong to `src/bin/balance.rs`.
//! 2. No rules: the harness counts skill ids and never knows what a skill does.
//!
//! The seed list is fixed, so a win rate moves only when the content does.
//! Change the list only in a commit that says so.

use serde::{Deserialize, Serialize};

use crate::battle::{Battle, BattleOutcome};
use crate::data::{DataError, Database, Id};
use crate::event::Event;
use crate::report::{percent, BatchReport, CombatantStats, MatchupReport, WinRateBand};

/// Turn budget per battle. Turns a stall into a reported stalemate; it is not there to cut fights.
fn default_max_turns() -> u64 {
    500
}

/// One declared encounter: who fights, on which seeds, and the acceptable win rate.
/// Content from `data/matchups.json`; an unknown key fails the parse.
#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Matchup {
    pub id: Id,
    #[serde(default)]
    pub name: String,
    #[serde(default)]
    pub description: String,
    /// Advice the screen gives after a loss. The harness does not read it.
    #[serde(default)]
    pub tip: String,
    pub party: Vec<Id>,
    pub foes: Vec<Id>,
    pub seeds: Vec<u64>,
    pub band: WinRateBand,
    #[serde(default = "default_max_turns")]
    pub max_turns: u64,
}

impl Matchup {
    /// Everything wrong with this declaration, so an author sees every problem at once.
    pub fn issues(&self, db: &Database) -> Vec<String> {
        let mut issues = Vec::new();
        let label = &self.id;

        if self.party.is_empty() {
            issues.push(format!("matchup '{label}' has an empty party"));
        }
        if self.foes.is_empty() {
            issues.push(format!("matchup '{label}' has no foes"));
        }
        if self.seeds.is_empty() {
            issues.push(format!(
                "matchup '{label}' has no seeds, so it would report a win rate over zero battles"
            ));
        }
        if self.max_turns == 0 {
            issues.push(format!("matchup '{label}' has a max_turns of 0"));
        }
        for id in self.party.iter().chain(self.foes.iter()) {
            if db.combatant(id).is_none() {
                issues.push(format!(
                    "matchup '{label}' references unknown combatant '{id}'"
                ));
            }
        }
        for issue in self.band.issues() {
            issues.push(format!("matchup '{label}' band: {issue}"));
        }

        // A repeated seed counts one battle twice and skews the win rate.
        let mut seen: Vec<u64> = Vec::with_capacity(self.seeds.len());
        for &seed in &self.seeds {
            if seen.contains(&seed) {
                issues.push(format!("matchup '{label}' repeats seed {seed}"));
            } else {
                seen.push(seed);
            }
        }

        issues
    }

    pub fn label(&self) -> &str {
        if self.name.is_empty() {
            &self.id
        } else {
            &self.name
        }
    }
}

/// Parses `data/matchups.json`.
pub fn parse_matchups(json: &str) -> Result<Vec<Matchup>, DataError> {
    serde_json::from_str(json).map_err(|e| DataError::Parse(format!("matchups: {e}")))
}

/// Runs every seed of one matchup and aggregates the result.
pub fn run_matchup(db: &Database, matchup: &Matchup) -> Result<MatchupReport, DataError> {
    let issues = matchup.issues(db);
    if !issues.is_empty() {
        return Err(DataError::Invalid(issues));
    }

    let mut wins = 0_u32;
    let mut losses = 0_u32;
    let mut stalemates = 0_u32;
    let mut turns: Vec<u64> = Vec::with_capacity(matchup.seeds.len());
    let mut combatants: Vec<CombatantStats> = Vec::new();

    for &seed in &matchup.seeds {
        // Each run gets its own clone, so no battle can observe another's state.
        let mut battle = Battle::new(db.clone(), &matchup.party, &matchup.foes, seed)?;

        if combatants.is_empty() {
            combatants = battle
                .state()
                .combatants
                .iter()
                .map(|combatant| {
                    CombatantStats::new(&combatant.id, &combatant.name, combatant.team)
                })
                .collect();
        }

        match battle.run_to_completion(matchup.max_turns) {
            BattleOutcome::PartyWins => wins += 1,
            BattleOutcome::PartyWipes => losses += 1,
            BattleOutcome::Stalemate => stalemates += 1,
        }
        turns.push(battle.state().turn);

        let events = battle.take_events();
        accumulate(&mut combatants, &events);

        for (index, combatant) in battle.state().combatants.iter().enumerate() {
            if let Some(stats) = combatants.get_mut(index) {
                stats.battles += 1;
                if combatant.alive() {
                    stats.survived += 1;
                }
            }
        }
    }

    let battles = matchup.seeds.len() as u32;
    turns.sort_unstable();

    Ok(MatchupReport {
        id: matchup.id.clone(),
        name: matchup.label().to_string(),
        battles,
        wins,
        losses,
        stalemates,
        win_rate_percent: percent(wins, battles),
        median_turns: median(&turns),
        shortest_turns: turns.first().copied().unwrap_or(0),
        longest_turns: turns.last().copied().unwrap_or(0),
        band: matchup.band,
        combatants,
    })
}

/// Runs every matchup in order.
pub fn run_batch(db: &Database, matchups: &[Matchup]) -> Result<BatchReport, DataError> {
    let mut reports = Vec::with_capacity(matchups.len());
    for matchup in matchups {
        reports.push(run_matchup(db, matchup)?);
    }
    Ok(BatchReport { matchups: reports })
}

/// Attributes each event to the combatants involved. Healing credits the healer only.
/// A status tick has no actor and rolls nothing, so it credits nobody and is not a roll.
fn accumulate(stats: &mut [CombatantStats], events: &[Event]) {
    for event in events {
        match event {
            Event::Damaged {
                actor,
                target,
                amount,
                ..
            } => {
                if let Some(entry) = stats.get_mut(*actor) {
                    entry.damage_dealt += i64::from(*amount);
                    entry.attack_rolls += 1;
                }
                if let Some(entry) = stats.get_mut(*target) {
                    entry.damage_received += i64::from(*amount);
                }
            }
            Event::StatusDamaged { target, amount, .. } => {
                if let Some(entry) = stats.get_mut(*target) {
                    entry.damage_received += i64::from(*amount);
                    entry.status_damage_received += i64::from(*amount);
                }
            }
            Event::Healed { actor, amount, .. } => {
                if let Some(entry) = stats.get_mut(*actor) {
                    entry.healing_done += i64::from(*amount);
                }
            }
            Event::SpConsumed { actor, amount } => {
                if let Some(entry) = stats.get_mut(*actor) {
                    entry.sp_spent += i64::from(*amount);
                }
            }
            Event::ActionUsed { actor, skill, .. } => {
                if let Some(entry) = stats.get_mut(*actor) {
                    entry.actions += 1;
                    entry.record_skill_use(skill);
                }
            }
            Event::Missed { actor, .. } => {
                if let Some(entry) = stats.get_mut(*actor) {
                    entry.misses += 1;
                    entry.attack_rolls += 1;
                }
            }
            Event::Downed { target } => {
                if let Some(entry) = stats.get_mut(*target) {
                    entry.times_downed += 1;
                }
            }
            _ => {}
        }
    }
}

/// Lower median of a sorted slice: a mean could be half a turn that no battle took.
fn median(sorted: &[u64]) -> u64 {
    if sorted.is_empty() {
        return 0;
    }
    sorted[(sorted.len() - 1) / 2]
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::data::{
        AiProfile, CombatantDef, Effect, Element, Resistances, SkillDef, Stats, StatusKind,
        TargetKind, Team,
    };
    use crate::state::TEMPO_THRESHOLD;

    const STRIKE: &str = "skill.strike";

    fn skill() -> SkillDef {
        SkillDef {
            id: STRIKE.to_string(),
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
            stats: Stats {
                hp,
                sp: 50,
                atk,
                def: 10,
                spd,
                will: 10,
            },
            stand: None,
            skills: vec![STRIKE.to_string()],
            ai: AiProfile::Aggressive,
            // Empty on purpose: a resistance would change the damage figures asserted below.
            resist: Resistances::new(),
            provenance: None,
        }
    }

    fn db() -> Database {
        Database::new(
            vec![],
            vec![skill()],
            vec![
                combatant("hero", Team::Party, 400, 100, 120),
                combatant("weakling", Team::Foe, 40, 5, 30),
                combatant("titan", Team::Foe, 4000, 400, 200),
            ],
        )
        .expect("fixture content must be valid")
    }

    fn matchup(id: &str, foe: &str, band: WinRateBand) -> Matchup {
        Matchup {
            id: id.to_string(),
            name: String::new(),
            description: String::new(),
            tip: String::new(),
            party: vec!["hero".to_string()],
            foes: vec![foe.to_string()],
            seeds: vec![1, 2, 3, 4],
            band,
            max_turns: 500,
        }
    }

    fn wide_band() -> WinRateBand {
        WinRateBand {
            min_percent: 0,
            max_percent: 100,
        }
    }

    /// A dropped `max_turn` would run the encounter on a budget nobody chose.
    #[test]
    fn a_misspelled_matchup_key_fails_the_parse_and_names_the_key() {
        let json = r#"[{
            "id": "m.typo",
            "party": ["hero"],
            "foes": ["weakling"],
            "seeds": [1],
            "band": { "min_percent": 0, "max_percent": 100 },
            "max_turn": 40
        }]"#;
        match parse_matchups(json) {
            Err(DataError::Parse(message)) => {
                assert!(message.starts_with("matchups:"), "{message}");
                assert!(message.contains("unknown field `max_turn`"), "{message}");
            }
            Err(other) => panic!("expected a parse error, got: {other}"),
            Ok(_) => panic!("a matchup with an unknown key must not parse"),
        }
    }

    /// `deny_unknown_fields` on `Matchup` does not reach the band nested inside it.
    #[test]
    fn an_unknown_key_inside_a_band_fails_the_parse_and_names_the_key() {
        let json = r#"[{
            "id": "m.target",
            "party": ["hero"],
            "foes": ["weakling"],
            "seeds": [1],
            "band": { "min_percent": 45, "max_percent": 90, "target": 70 }
        }]"#;
        match parse_matchups(json) {
            Err(DataError::Parse(message)) => {
                assert!(message.starts_with("matchups:"), "{message}");
                assert!(message.contains("unknown field `target`"), "{message}");
            }
            Err(other) => panic!("expected a parse error, got: {other}"),
            Ok(_) => panic!("a band with an unknown key must not parse"),
        }
    }

    #[test]
    fn a_matchup_without_max_turns_gets_a_budget_of_five_hundred() {
        let json = r#"[{
            "id": "m.default",
            "party": ["hero"],
            "foes": ["weakling"],
            "seeds": [1],
            "band": { "min_percent": 0, "max_percent": 100 }
        }]"#;
        let parsed = parse_matchups(json).expect("a matchup without max_turns parses");
        assert_eq!(parsed[0].max_turns, 500);
    }

    #[test]
    fn a_matchup_is_labelled_by_its_name_or_else_by_its_id() {
        let mut declared = matchup("m.weak", "weakling", wide_band());
        assert_eq!(declared.label(), "m.weak");
        declared.name = "Weakling".to_string();
        assert_eq!(declared.label(), "Weakling");
    }

    /// Shipped encounters never stall, so only this shows that the stalemate counter moves.
    #[test]
    fn every_outcome_and_every_survivor_is_counted() {
        let db = db();

        let won = run_matchup(&db, &matchup("m.weak", "weakling", wide_band()))
            .expect("matchup must run");
        assert_eq!((won.wins, won.losses, won.stalemates), (4, 0, 0));
        assert_eq!(won.combatants[0].survived, 4);
        assert_eq!(won.combatants[1].survived, 0);

        let lost =
            run_matchup(&db, &matchup("m.titan", "titan", wide_band())).expect("matchup must run");
        assert_eq!((lost.wins, lost.losses, lost.stalemates), (0, 4, 0));
        assert_eq!(lost.combatants[0].survived, 0);
        assert_eq!(lost.combatants[1].survived, 4);

        // Two 400 HP heroes trading 95-point hits cannot finish in one turn.
        let mirror = Matchup {
            foes: vec!["hero".to_string()],
            max_turns: 1,
            ..matchup("m.mirror", "hero", wide_band())
        };
        let stalled = run_matchup(&db, &mirror).expect("matchup must run");
        assert_eq!(
            (stalled.wins, stalled.losses, stalled.stalemates),
            (0, 0, 4)
        );
        assert!(!stalled.is_healthy());
    }

    /// Each is credited to the combatant it belongs to.
    #[test]
    fn status_damage_spending_and_misses_are_credited_to_their_owner() {
        let mut stats = vec![
            CombatantStats::new("a", "A", Team::Party),
            CombatantStats::new("b", "B", Team::Foe),
        ];
        let events = vec![
            Event::StatusDamaged {
                target: 1,
                status: StatusKind::Bleed,
                amount: 7,
            },
            Event::StatusDamaged {
                target: 1,
                status: StatusKind::Bleed,
                amount: 5,
            },
            Event::SpConsumed {
                actor: 0,
                amount: 12,
            },
            Event::SpConsumed {
                actor: 0,
                amount: 3,
            },
            Event::Missed {
                actor: 0,
                target: 1,
            },
            Event::Missed {
                actor: 0,
                target: 1,
            },
        ];
        accumulate(&mut stats, &events);

        assert_eq!(stats[1].damage_received, 12);
        assert_eq!(stats[1].status_damage_received, 12);
        assert_eq!(stats[0].damage_received, 0);
        assert_eq!(stats[0].sp_spent, 15);
        assert_eq!((stats[0].misses, stats[0].attack_rolls), (2, 2));
        assert_eq!((stats[1].misses, stats[1].attack_rolls), (0, 0));
    }

    #[test]
    fn a_hopeless_matchup_reports_a_zero_win_rate() {
        let report = run_matchup(&db(), &matchup("m.titan", "titan", wide_band()))
            .expect("a valid matchup must run");
        assert_eq!(report.battles, 4);
        assert_eq!(report.win_rate_percent, 0);
        assert_eq!(report.stalemates, 0);
    }

    #[test]
    fn a_trivial_matchup_reports_a_full_win_rate() {
        let report = run_matchup(&db(), &matchup("m.weak", "weakling", wide_band()))
            .expect("a valid matchup must run");
        assert_eq!(report.win_rate_percent, 100);
        assert!(report.within_band());
    }

    /// The purpose of the harness: a guaranteed outcome must show as a band violation.
    #[test]
    fn a_guaranteed_outcome_falls_outside_a_meaningful_band() {
        let band = WinRateBand {
            min_percent: 20,
            max_percent: 80,
        };
        let report =
            run_matchup(&db(), &matchup("m.titan", "titan", band)).expect("matchup must run");
        assert!(!report.within_band());
        assert!(!report.is_healthy());
    }

    #[test]
    fn the_same_seed_list_produces_the_same_report_twice() {
        let db = db();
        let matchup = matchup("m.weak", "weakling", wide_band());
        let first = run_matchup(&db, &matchup).expect("matchup must run");
        let second = run_matchup(&db, &matchup).expect("matchup must run");
        assert_eq!(
            first, second,
            "a batch over a fixed seed list must be reproducible"
        );
    }

    #[test]
    fn damage_is_attributed_to_both_sides_of_every_hit() {
        let report = run_matchup(&db(), &matchup("m.titan", "titan", wide_band()))
            .expect("matchup must run");
        let hero = &report.combatants[0];
        let titan = &report.combatants[1];
        assert!(
            hero.damage_dealt > 0,
            "the hero attacked and must be credited"
        );
        assert_eq!(
            hero.damage_dealt, titan.damage_received,
            "every point dealt must land on someone"
        );
        assert_eq!(hero.battles, 4);
        // Totals cover the whole seed list, so the hero is downed once per battle.
        assert_eq!(
            hero.times_downed, 4,
            "the hero cannot survive this matchup, on any seed"
        );
        assert_eq!(hero.survived, 0, "no seed may leave the hero standing");
    }

    /// Events are built by hand: whether the AI chooses to heal is a question for `ai::choose`.
    #[test]
    fn healing_is_credited_to_the_healer_and_a_self_heal_counts_once() {
        let mut stats = vec![
            CombatantStats::new("pc.medic", "Medic", Team::Party),
            CombatantStats::new("pc.ally", "Ally", Team::Party),
        ];

        accumulate(
            &mut stats,
            &[
                // A support heal: the caster is credited, the recipient is not.
                Event::Healed {
                    actor: 0,
                    target: 1,
                    amount: 30,
                },
                // A drain's self-heal: one event that names the same combatant twice, counted once.
                Event::Healed {
                    actor: 0,
                    target: 0,
                    amount: 12,
                },
                // Regeneration: real recovery, nobody's contribution.
                Event::StatusHealed {
                    target: 1,
                    status: StatusKind::Regen,
                    amount: 50,
                },
            ],
        );

        assert_eq!(
            stats[0].healing_done, 42,
            "the healer is credited with both heals, the self-heal exactly once"
        );
        assert_eq!(
            stats[1].healing_done, 0,
            "receiving HP is not a contribution, and regeneration has no healer"
        );
    }

    /// Every skill here hits one target with perfect accuracy, so rolls, actions and hits must agree.
    #[test]
    fn an_accuracy_roll_is_counted_for_every_target_of_every_attack() {
        let report = run_matchup(&db(), &matchup("m.titan", "titan", wide_band()))
            .expect("matchup must run");

        for stats in &report.combatants {
            assert!(
                stats.attack_rolls > 0,
                "{} attacked in this matchup and must have rolled",
                stats.name
            );
            assert_eq!(
                stats.attack_rolls, stats.actions,
                "{} only used single-target skills, so rolls must equal actions",
                stats.name
            );
            assert_eq!(
                stats.misses, 0,
                "{} has 100 accuracy and cannot miss",
                stats.name
            );
            assert_eq!(stats.miss_percent(), 0);
        }

        assert!(
            report.miscounted_combatants().is_empty(),
            "no combatant may report more misses than rolls"
        );
    }

    /// Every turn must be accounted for. Asserts the sum, not which ids were used.
    #[test]
    fn every_action_is_attributed_to_the_skill_that_produced_it() {
        let report = run_matchup(&db(), &matchup("m.titan", "titan", wide_band()))
            .expect("matchup must run");

        for stats in &report.combatants {
            assert!(stats.actions > 0, "{} acted in this matchup", stats.name);
            assert_eq!(
                stats.counted_skill_uses(),
                stats.actions,
                "{}: the breakdown {:?} must account for every action",
                stats.name,
                stats.skill_uses
            );
            let shares: i32 = stats
                .skill_uses
                .iter()
                .map(|entry| stats.skill_use_percent(&entry.skill))
                .sum();
            assert_eq!(
                shares, 100,
                "{}: shares of one combatant's own actions must total 100",
                stats.name
            );
        }

        assert!(
            report.unattributed_combatants().is_empty(),
            "every action must be attributed to a skill id"
        );
    }

    #[test]
    fn a_repeated_seed_is_reported_rather_than_silently_doubled() {
        let mut duplicated = matchup("m.dupe", "weakling", wide_band());
        duplicated.seeds = vec![7, 7, 9];
        let issues = duplicated.issues(&db());
        assert_eq!(
            issues.len(),
            1,
            "exactly one issue expected, got {issues:?}"
        );
        assert!(issues[0].contains("repeats seed 7"));
    }

    #[test]
    fn an_unknown_combatant_id_is_reported_before_any_battle_runs() {
        let mut broken = matchup("m.typo", "weakling", wide_band());
        broken.foes = vec!["npc.does_not_exist".to_string()];
        let error = run_matchup(&db(), &broken).expect_err("an unknown id must not run");
        match error {
            DataError::Invalid(issues) => {
                assert!(issues
                    .iter()
                    .any(|issue| issue.contains("npc.does_not_exist")));
            }
            other => panic!("expected a validation error, got {other:?}"),
        }
    }

    #[test]
    fn an_empty_seed_list_is_rejected_rather_than_reported_as_zero_percent() {
        let mut broken = matchup("m.empty", "weakling", wide_band());
        broken.seeds = Vec::new();
        assert!(run_matchup(&db(), &broken).is_err());
    }

    #[test]
    fn the_median_is_the_lower_of_the_two_middle_values() {
        assert_eq!(median(&[]), 0);
        assert_eq!(median(&[5]), 5);
        assert_eq!(median(&[4, 8]), 4);
        assert_eq!(median(&[1, 4, 9]), 4);
    }
}
