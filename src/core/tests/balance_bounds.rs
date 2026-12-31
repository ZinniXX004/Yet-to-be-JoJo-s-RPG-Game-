//! Every encounter in `data/matchups.json` must land inside its declared band over its seeds.
//! A guaranteed win and a guaranteed loss are both defects.
//!
//! When this fails, change the numbers in `data/*.json`, not the band. The band states the design;
//! moved to fit the content, it measures nothing.

use std::collections::BTreeMap;

use rpg_core::{
    parse_matchups, run_batch, run_matchup, Battle, Command, Database, Id, Matchup, Phase,
};

const STANDS: &str = include_str!("../../../data/stands.json");
const SKILLS: &str = include_str!("../../../data/skills.json");
const COMBATANTS: &str = include_str!("../../../data/combatants.json");
const MATCHUPS: &str = include_str!("../../../data/matchups.json");

fn database() -> Database {
    Database::from_json(STANDS, SKILLS, COMBATANTS)
        .expect("shipped content in data/ must load and validate")
}

fn matchups() -> Vec<Matchup> {
    parse_matchups(MATCHUPS).expect("data/matchups.json must parse")
}

#[test]
fn every_matchup_declaration_is_well_formed() {
    let db = database();
    let matchups = matchups();
    assert!(
        !matchups.is_empty(),
        "an empty encounter list would make every other test in this file vacuous"
    );

    let mut issues: Vec<String> = Vec::new();
    let mut ids: Vec<&str> = Vec::new();
    for matchup in &matchups {
        issues.extend(matchup.issues(&db));
        if ids.contains(&matchup.id.as_str()) {
            issues.push(format!("duplicate matchup id '{}'", matchup.id));
        }
        ids.push(&matchup.id);
    }

    assert!(
        issues.is_empty(),
        "data/matchups.json is malformed:\n  - {}",
        issues.join("\n  - ")
    );
}

#[test]
fn no_encounter_stalls() {
    let db = database();
    for matchup in matchups() {
        let report = run_matchup(&db, &matchup).expect("a declared matchup must run");
        assert_eq!(
            report.stalemates, 0,
            "matchup '{}' hit the turn limit in {} of {} battles, which means the \
             scheduler ran out of turns with both sides standing",
            report.id, report.stalemates, report.battles
        );
    }
}

#[test]
fn no_combatant_sits_out_the_whole_batch() {
    let db = database();
    for matchup in matchups() {
        let report = run_matchup(&db, &matchup).expect("a declared matchup must run");
        let inert: Vec<&str> = report
            .inert_combatants()
            .iter()
            .map(|stats| stats.name.as_str())
            .collect();
        assert!(
            inert.is_empty(),
            "in matchup '{}', these combatants dealt no damage across all {} battles: {}. \
             That is a targeting defect, not a balance opinion",
            report.id,
            report.battles,
            inert.join(", ")
        );
    }
}

/// A fighter can lose its signature move to a scorer change while every win rate stays in its band.
#[test]
fn every_fighter_uses_each_of_its_skills_in_some_encounter() {
    let db = database();
    let report = run_batch(&db, &matchups()).expect("the declared encounters must run");

    let mut best_share: BTreeMap<(Id, Id), i32> = BTreeMap::new();
    for stats in report.matchups.iter().flat_map(|m| &m.combatants) {
        let def = db.combatant(&stats.id).expect("the report names content");
        for skill in db.skills_for(def) {
            let share = stats.skill_use_percent(&skill);
            let best = best_share.entry((stats.id.clone(), skill)).or_default();
            *best = share.max(*best);
        }
    }

    let unused: Vec<String> = best_share
        .iter()
        .filter(|(_, &share)| share == 0)
        .map(|((fighter, skill), _)| format!("{fighter}: {skill}"))
        .collect();
    assert!(
        unused.is_empty(),
        "never chosen, or on less than half a percent of its owner's turns, in any encounter:\n  - {}",
        unused.join("\n  - ")
    );
}

/// Stopping time is what Dio is known for, and the test above is content with one stop in 200 turns.
#[test]
fn dio_stops_time_at_least_once_in_an_average_battle() {
    let db = database();
    let matchup = matchups()
        .into_iter()
        .find(|matchup| matchup.id == "matchup.dio_boss")
        .expect("Dio has an encounter");
    let report = run_matchup(&db, &matchup).expect("a declared matchup must run");
    let stops: u32 = report
        .combatants
        .iter()
        .filter(|stats| stats.id == "npc.dio")
        .flat_map(|stats| &stats.skill_uses)
        .filter(|used| used.skill == "skill.time_stop")
        .map(|used| used.uses)
        .sum();
    assert!(
        stops >= report.battles,
        "{stops} stops in {} battles",
        report.battles
    );
}

/// Jotaro is known for moving in Dio's stopped time, and no win rate shows it when he no longer can.
#[test]
fn jotaro_thaws_in_half_of_dios_time_stop_or_less() {
    let party = ["pc.jotaro", "pc.kakyoin"].map(Id::from);
    let foes = ["npc.dio"].map(Id::from);
    let mut battle = Battle::new(database(), &party, &foes, 1).expect("battle must build");
    while battle.advance() != (Phase::AwaitingCommand { actor: 2 }) {
        battle.submit(&Command::Wait).expect("waiting is legal");
    }
    let stop = Command::Skill {
        skill: Id::from("skill.time_stop"),
        target: 0,
    };
    battle.submit(&stop).expect("Dio opens with the SP for it");

    let fighters = &battle.state().combatants;
    let (jotaro, kakyoin) = (fighters[0].tempo_lock, fighters[1].tempo_lock);
    assert!(
        kakyoin > 0 && jotaro * 2 <= kakyoin,
        "Jotaro is held for {jotaro} ticks and Kakyoin for {kakyoin}"
    );
}

/// A stop has to be felt, and no win rate shows whether it is: the AI hardly ever uses this one.
#[test]
fn jotaros_stop_gives_the_party_a_round_of_its_own() {
    for matchup in matchups().iter().filter(|m| m.id.ends_with("_boss")) {
        let mut battle = Battle::new(database(), &matchup.party, &matchup.foes, 1)
            .expect("a declared matchup must build");
        while battle.advance() != (Phase::AwaitingCommand { actor: 0 }) {
            battle.submit(&Command::Wait).expect("waiting is legal");
        }
        let stop = Command::Skill {
            skill: Id::from("skill.tempo_halt"),
            target: 0,
        };
        battle
            .submit(&stop)
            .expect("Jotaro opens with the SP for it");

        let round = battle.turn_order(matchup.party.len());
        assert_eq!(round[0], 0, "'{}': Jotaro does not go on", matchup.id);
        assert!(
            round.iter().all(|&index| index < matchup.party.len()),
            "'{}': a foe acts within {round:?}",
            matchup.id
        );
    }
}

#[test]
fn every_encounter_lands_inside_its_declared_win_rate_band() {
    let db = database();
    let report = run_batch(&db, &matchups()).expect("the declared encounters must run");

    let violations: Vec<String> = report
        .matchups
        .iter()
        .filter(|matchup| !matchup.within_band())
        .map(|matchup| {
            format!(
                "'{}': {}% win rate over {} battles, outside the declared band {}..{}",
                matchup.id,
                matchup.win_rate_percent,
                matchup.battles,
                matchup.band.min_percent,
                matchup.band.max_percent
            )
        })
        .collect();

    assert!(
        violations.is_empty(),
        "balance regression:\n  - {}\n\nRun `cargo run -p rpg-core --bin balance` for the \
         per-combatant breakdown before touching any number",
        violations.join("\n  - ")
    );
}

/// Guards the harness, not the content: two identical runs must agree.
#[test]
fn a_batch_is_reproducible() {
    let db = database();
    let matchups = matchups();
    let first = run_batch(&db, &matchups).expect("the declared encounters must run");
    let second = run_batch(&db, &matchups).expect("the declared encounters must run");
    assert_eq!(
        first, second,
        "two runs over the same fixed seed list disagreed, so the simulation is \
         reading state from somewhere outside BattleState"
    );
}
