//! Holds docs/CONTENT.md to the loader: every key and value is on the page, and nothing else is.
//! The names come from serde's own error messages, so a new one fails here without an edit.

use std::collections::BTreeSet;

use rpg_core::{
    parse_matchups, AiProfile, CombatantDef, Database, Effect, Element, Provenance,
    ProvenanceOrigin, SkillDef, StandDef, Stats, StatusKind, TargetKind, Team, WinRateBand,
};
use serde::de::DeserializeOwned;

const PAGE: &str = include_str!("../../../docs/CONTENT.md");
const SKILLS: &str = include_str!("../../../data/skills.json");
const STANDS: &str = include_str!("../../../data/stands.json");
const COMBATANTS: &str = include_str!("../../../data/combatants.json");

/// The names serde accepts, from "unknown field `?`, expected one of `id`, `name`".
fn accepted<T: DeserializeOwned>(wrong: &str) -> BTreeSet<String> {
    let message = serde_json::from_str::<T>(wrong)
        .err()
        .expect("`?` is no key and no value")
        .to_string();
    let (_, names) = message.split_once("expected").expect(&message);
    names
        .split('`')
        .skip(1)
        .step_by(2)
        .map(String::from)
        .collect()
}

/// The first column of the table under this heading.
fn on_the_page(heading: &str) -> BTreeSet<String> {
    PAGE.lines()
        .skip_while(|line| *line != heading)
        .skip(1)
        .take_while(|line| !line.starts_with('#'))
        .filter_map(|line| line.strip_prefix("| `")?.split('`').next())
        .map(String::from)
        .collect()
}

#[test]
fn the_page_names_every_key_and_value_of_the_content() {
    const KEY: &str = r#"{"?": 0}"#;
    const VALUE: &str = r#""?""#;
    let effect = |kind: &str| accepted::<Effect>(&format!(r#"{{"kind": "{kind}", "?": 0}}"#));
    let kinds = accepted::<Effect>(r#"{"kind": "?"}"#);
    let mut expected = vec![
        ("## Skills".to_string(), accepted::<SkillDef>(KEY)),
        ("### Targets".to_string(), accepted::<TargetKind>(VALUE)),
        ("## Effects".to_string(), kinds.clone()),
        ("### Statuses".to_string(), accepted::<StatusKind>(VALUE)),
        ("### Elements".to_string(), accepted::<Element>(VALUE)),
        ("## Stands".to_string(), accepted::<StandDef>(KEY)),
        ("## Combatants".to_string(), accepted::<CombatantDef>(KEY)),
        ("### Stats".to_string(), accepted::<Stats>(KEY)),
        ("### Teams".to_string(), accepted::<Team>(VALUE)),
        ("### AI profiles".to_string(), accepted::<AiProfile>(VALUE)),
        (
            "## Encounters".to_string(),
            accepted::<rpg_core::Matchup>(KEY),
        ),
        ("### Band".to_string(), accepted::<WinRateBand>(KEY)),
        ("## Provenance".to_string(), accepted::<Provenance>(KEY)),
        (
            "### Origins".to_string(),
            accepted::<ProvenanceOrigin>(VALUE),
        ),
    ];
    for kind in &kinds {
        expected.push((
            format!("### Keys of {}", kind.replace('_', " ")),
            effect(kind),
        ));
    }
    for (heading, names) in expected {
        assert!(!names.is_empty(), "{heading}: no names in serde's message");
        assert_eq!(on_the_page(&heading), names, "docs/CONTENT.md, {heading}");
    }
}

#[test]
fn the_example_on_the_page_loads_with_the_shipped_content() {
    let example: Vec<&str> = PAGE
        .split("```json\n")
        .skip(1)
        .map(|rest| rest.split("```").next().unwrap_or_default())
        .collect();
    let [skill, stand, combatant, matchup] = example[..] else {
        panic!("{} JSON blocks, expected 4", example.len());
    };
    let with = |file: &str, entry: &str| {
        file.trim_end().trim_end_matches(']').to_string() + "," + entry + "]"
    };
    let db = Database::from_json(
        &with(STANDS, stand),
        &with(SKILLS, skill),
        &with(COMBATANTS, combatant),
    )
    .expect("the example loads");
    let matchups = parse_matchups(&format!("[{matchup}]")).expect("the encounter parses");
    assert_eq!(matchups[0].issues(&db), Vec::<String>::new());
}
