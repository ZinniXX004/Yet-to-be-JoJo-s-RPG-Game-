//! Results of a headless batch run: plain data that can judge itself against a declared band.
//! Printing, files and exit codes belong to the binary.
//!
//! Every figure is an integer, and percentages are rounded half up. A float could differ in the
//! last decimal between two machines.

use serde::{Deserialize, Serialize};

use crate::data::{Id, Team};

/// Acceptable win rate in whole percent, inclusive at both ends.
/// An unknown key fails the parse, so nobody relies on a limit the harness never reads.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct WinRateBand {
    pub min_percent: i32,
    pub max_percent: i32,
}

impl WinRateBand {
    pub fn contains(&self, percent: i32) -> bool {
        percent >= self.min_percent && percent <= self.max_percent
    }

    /// Problems with the band itself, so a typo fails instead of accepting every result.
    pub fn issues(&self) -> Vec<String> {
        let mut issues = Vec::new();
        if !(0..=100).contains(&self.min_percent) {
            issues.push(format!(
                "min_percent {} is outside 0..=100",
                self.min_percent
            ));
        }
        if !(0..=100).contains(&self.max_percent) {
            issues.push(format!(
                "max_percent {} is outside 0..=100",
                self.max_percent
            ));
        }
        if self.min_percent > self.max_percent {
            issues.push(format!(
                "min_percent {} is above max_percent {}",
                self.min_percent, self.max_percent
            ));
        }
        issues
    }
}

/// How often one combatant used one skill across a batch.
/// A list in first-use order, because the JSON must be byte-identical between runs.
#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct SkillUse {
    pub skill: Id,
    pub uses: u32,
}

/// Per-combatant totals over every battle in a matchup.
/// They show what a win rate hides, such as an enemy the AI never attacks.
#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct CombatantStats {
    pub id: Id,
    pub name: String,
    pub team: Team,
    pub battles: u32,
    pub survived: u32,
    pub times_downed: u32,
    /// Skills used: one per turn spent acting, however many combatants it touched.
    pub actions: u32,
    /// Accuracy checks made: one per target, so an area skill against three foes adds three.
    #[serde(default)]
    pub attack_rolls: u32,
    /// Accuracy checks that failed. Always a subset of `attack_rolls`.
    pub misses: u32,
    /// `actions` by skill, in first-use order. The sum must equal `actions`.
    /// See [`MatchupReport::unattributed_combatants`].
    #[serde(default)]
    pub skill_uses: Vec<SkillUse>,
    pub damage_dealt: i64,
    pub damage_received: i64,
    /// Part of `damage_received` that came from statuses rather than attacks.
    pub status_damage_received: i64,
    pub sp_spent: i64,
    /// HP this combatant restored through its own actions. A self-heal counts once.
    /// Regeneration is absent, because [`crate::event::Event::StatusHealed`] has no actor.
    #[serde(default)]
    pub healing_done: i64,
}

impl CombatantStats {
    pub fn new(id: &str, name: &str, team: Team) -> Self {
        CombatantStats {
            id: id.to_string(),
            name: name.to_string(),
            team,
            battles: 0,
            survived: 0,
            times_downed: 0,
            actions: 0,
            attack_rolls: 0,
            misses: 0,
            skill_uses: Vec::new(),
            damage_dealt: 0,
            damage_received: 0,
            status_damage_received: 0,
            sp_spent: 0,
            healing_done: 0,
        }
    }

    /// Damage dealt per battle, rounded half up.
    pub fn damage_dealt_per_battle(&self) -> i64 {
        divide_rounded(self.damage_dealt, i64::from(self.battles))
    }

    pub fn damage_received_per_battle(&self) -> i64 {
        divide_rounded(self.damage_received, i64::from(self.battles))
    }

    /// Healing done per battle, on the same basis as [`Self::damage_dealt_per_battle`].
    pub fn healing_done_per_battle(&self) -> i64 {
        divide_rounded(self.healing_done, i64::from(self.battles))
    }

    /// SP spent per battle, rounded half up like every other per-battle column.
    pub fn sp_spent_per_battle(&self) -> i64 {
        divide_rounded(self.sp_spent, i64::from(self.battles))
    }

    pub fn survival_percent(&self) -> i32 {
        percent(self.survived, self.battles)
    }

    /// Share of accuracy checks that failed, in whole percent; 0 for one that never attacked.
    /// Divide by `attack_rolls`, not `actions`: an area skill rolls per target and could pass 100%.
    pub fn miss_percent(&self) -> i32 {
        percent(self.misses, self.attack_rolls)
    }

    /// Credits one action to one skill id. Call it only where `actions` grows, so the two agree.
    pub fn record_skill_use(&mut self, skill: &str) {
        if let Some(entry) = self
            .skill_uses
            .iter_mut()
            .find(|entry| entry.skill == skill)
        {
            entry.uses += 1;
            return;
        }
        self.skill_uses.push(SkillUse {
            skill: skill.to_string(),
            uses: 1,
        });
    }

    /// Actions the breakdown accounts for. Equals `actions` unless the accounting is wrong.
    pub fn counted_skill_uses(&self) -> u32 {
        self.skill_uses.iter().map(|entry| entry.uses).sum()
    }

    /// The breakdown, most used first, ties broken by skill id. The stored order stays first-use.
    pub fn skill_uses_ranked(&self) -> Vec<&SkillUse> {
        let mut ranked: Vec<&SkillUse> = self.skill_uses.iter().collect();
        ranked.sort_by(|a, b| b.uses.cmp(&a.uses).then_with(|| a.skill.cmp(&b.skill)));
        ranked
    }

    /// Share of this combatant's own actions spent on one skill, in whole percent.
    pub fn skill_use_percent(&self, skill: &str) -> i32 {
        let uses = self
            .skill_uses
            .iter()
            .find(|entry| entry.skill == skill)
            .map(|entry| entry.uses)
            .unwrap_or(0);
        percent(uses, self.actions)
    }
}

/// Result of running one matchup over its whole seed list.
#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct MatchupReport {
    pub id: Id,
    pub name: String,
    pub battles: u32,
    pub wins: u32,
    pub losses: u32,
    pub stalemates: u32,
    pub win_rate_percent: i32,
    pub median_turns: u64,
    pub shortest_turns: u64,
    pub longest_turns: u64,
    pub band: WinRateBand,
    pub combatants: Vec<CombatantStats>,
}

impl MatchupReport {
    pub fn within_band(&self) -> bool {
        self.band.contains(self.win_rate_percent)
    }

    /// A stalemate is never acceptable: it is a content or rules defect, not a balance opinion.
    pub fn is_healthy(&self) -> bool {
        self.within_band() && self.stalemates == 0
    }

    /// Combatants that neither dealt damage nor healed in any battle. Almost always a targeting bug.
    pub fn inert_combatants(&self) -> Vec<&CombatantStats> {
        self.combatants
            .iter()
            .filter(|stats| stats.damage_dealt == 0 && stats.healing_done == 0)
            .collect()
    }

    /// Combatants with more misses than rolls, which only an accounting defect can produce.
    pub fn miscounted_combatants(&self) -> Vec<&CombatantStats> {
        self.combatants
            .iter()
            .filter(|stats| stats.misses > stats.attack_rolls)
            .collect()
    }

    /// Combatants whose per-skill breakdown does not sum to their action count.
    /// Exact equality, because one action emits exactly one `ActionUsed`.
    pub fn unattributed_combatants(&self) -> Vec<&CombatantStats> {
        self.combatants
            .iter()
            .filter(|stats| stats.counted_skill_uses() != stats.actions)
            .collect()
    }
}

/// Every matchup in one run.
#[derive(Clone, Debug, PartialEq, Eq, Serialize, Deserialize)]
pub struct BatchReport {
    pub matchups: Vec<MatchupReport>,
}

impl BatchReport {
    pub fn all_healthy(&self) -> bool {
        self.matchups.iter().all(MatchupReport::is_healthy)
    }

    pub fn unhealthy(&self) -> Vec<&MatchupReport> {
        self.matchups
            .iter()
            .filter(|report| !report.is_healthy())
            .collect()
    }

    pub fn to_json(&self) -> Result<String, serde_json::Error> {
        serde_json::to_string_pretty(self)
    }
}

/// Whole percent of `part` in `total`, rounded half up. An empty total gives 0 instead of a panic.
pub fn percent(part: u32, total: u32) -> i32 {
    if total == 0 {
        return 0;
    }
    let part = i64::from(part);
    let total = i64::from(total);
    ((part * 100 + total / 2) / total) as i32
}

fn divide_rounded(value: i64, divisor: i64) -> i64 {
    if divisor == 0 {
        return 0;
    }
    (value + divisor / 2) / divisor
}

#[cfg(test)]
mod tests {
    use super::*;

    fn stats() -> CombatantStats {
        CombatantStats::new("pc.test", "Test", Team::Party)
    }

    fn report(combatants: Vec<CombatantStats>) -> MatchupReport {
        MatchupReport {
            id: "matchup.test".to_string(),
            name: "Test".to_string(),
            battles: 1,
            wins: 1,
            losses: 0,
            stalemates: 0,
            win_rate_percent: 100,
            median_turns: 3,
            shortest_turns: 3,
            longest_turns: 3,
            band: WinRateBand {
                min_percent: 0,
                max_percent: 100,
            },
            combatants,
        }
    }

    #[test]
    fn percentages_round_half_up_and_survive_an_empty_run() {
        assert_eq!(percent(1, 3), 33);
        assert_eq!(percent(2, 3), 67);
        assert_eq!(percent(1, 2), 50);
        assert_eq!(percent(0, 0), 0, "an empty run must not divide by zero");
    }

    /// Rounding and truncation disagree here: 170 of 300 is 57, and one in eight is 13.
    #[test]
    fn a_win_rate_rounds_up_from_a_half_rather_than_truncating() {
        assert_eq!(percent(170, 300), 57);
        assert_eq!(percent(169, 300), 56);
        assert_eq!(percent(1, 8), 13);
    }

    #[test]
    fn a_band_may_be_a_single_value() {
        let exact = WinRateBand {
            min_percent: 50,
            max_percent: 50,
        };
        assert!(exact.issues().is_empty());
        assert!(exact.contains(50));
    }

    #[test]
    fn per_battle_columns_divide_by_battles_and_round_half_up() {
        let mut fighter = stats();
        fighter.battles = 4;
        fighter.damage_dealt = 10;
        fighter.damage_received = 9;
        fighter.survived = 3;
        assert_eq!(fighter.damage_dealt_per_battle(), 3, "2.5 rounds up");
        assert_eq!(fighter.damage_received_per_battle(), 2, "2.25 rounds down");
        assert_eq!(fighter.survival_percent(), 75);
    }

    /// The verdict behind the binary's exit code: inside the band and no stalemate.
    #[test]
    fn a_matchup_is_healthy_only_inside_its_band_and_without_a_stalemate() {
        let healthy = report(Vec::new());
        assert!(healthy.is_healthy());

        let stalled = MatchupReport {
            id: "matchup.stalled".to_string(),
            stalemates: 1,
            ..report(Vec::new())
        };
        assert!(stalled.within_band());
        assert!(!stalled.is_healthy());

        let outside = MatchupReport {
            id: "matchup.outside".to_string(),
            band: WinRateBand {
                min_percent: 0,
                max_percent: 90,
            },
            ..report(Vec::new())
        };
        assert!(!outside.is_healthy());

        let mixed = BatchReport {
            matchups: vec![healthy.clone(), stalled, outside],
        };
        assert!(!mixed.all_healthy());
        let unhealthy: Vec<&str> = mixed
            .unhealthy()
            .iter()
            .map(|report| report.id.as_str())
            .collect();
        assert_eq!(unhealthy, vec!["matchup.stalled", "matchup.outside"]);

        let clean = BatchReport {
            matchups: vec![healthy],
        };
        assert!(clean.all_healthy());
        assert!(clean.unhealthy().is_empty());
    }

    #[test]
    fn missing_every_roll_is_not_an_accounting_defect() {
        let mut wild = stats();
        wild.attack_rolls = 3;
        wild.misses = 3;
        assert!(report(vec![wild]).miscounted_combatants().is_empty());
    }

    /// `tools/balance_diff.py` reads this JSON in CI, so it must read back as the same report.
    #[test]
    fn the_json_report_reads_back_as_the_same_report() {
        let mut fighter = stats();
        fighter.battles = 1;
        fighter.actions = 2;
        fighter.record_skill_use("skill.strike");
        fighter.record_skill_use("skill.strike");
        let batch = BatchReport {
            matchups: vec![report(vec![fighter])],
        };
        let json = batch.to_json().expect("a report serializes");
        let back: BatchReport = serde_json::from_str(&json).expect("the JSON reads back");
        assert_eq!(back, batch);
    }

    #[test]
    fn a_band_is_inclusive_at_both_ends() {
        let band = WinRateBand {
            min_percent: 20,
            max_percent: 80,
        };
        assert!(band.contains(20));
        assert!(band.contains(80));
        assert!(!band.contains(19));
        assert!(!band.contains(81));
    }

    #[test]
    fn a_reversed_or_out_of_range_band_reports_itself_as_broken() {
        let reversed = WinRateBand {
            min_percent: 90,
            max_percent: 10,
        };
        assert!(!reversed.issues().is_empty());

        let impossible = WinRateBand {
            min_percent: -5,
            max_percent: 140,
        };
        assert_eq!(impossible.issues().len(), 2);

        let sane = WinRateBand {
            min_percent: 0,
            max_percent: 100,
        };
        assert!(sane.issues().is_empty());
    }

    /// One area skill, three targets, two missed: dividing by `actions` would report 200%.
    #[test]
    fn a_miss_rate_is_a_share_of_rolls_not_of_actions() {
        let mut area = stats();
        area.actions = 1;
        area.attack_rolls = 3;
        area.misses = 2;
        assert_eq!(area.miss_percent(), 67);

        let mut single = stats();
        single.actions = 4;
        single.attack_rolls = 4;
        single.misses = 1;
        assert_eq!(
            single.miss_percent(),
            25,
            "single-target accounting must be unchanged"
        );
    }

    #[test]
    fn a_combatant_that_never_attacked_reports_no_miss_rate() {
        let mut healer = stats();
        healer.actions = 12;
        assert_eq!(healer.attack_rolls, 0);
        assert_eq!(
            healer.miss_percent(),
            0,
            "a support character must not divide by zero rolls"
        );
    }

    #[test]
    fn more_misses_than_rolls_is_reported_as_an_accounting_defect() {
        let mut broken = stats();
        broken.attack_rolls = 2;
        broken.misses = 5;

        assert_eq!(report(vec![broken]).miscounted_combatants().len(), 1);
    }

    /// The same basis as damage, so the two columns can be compared.
    #[test]
    fn healing_is_averaged_per_battle_and_rounds_half_up() {
        let mut healer = stats();
        healer.battles = 4;
        healer.healing_done = 250;
        assert_eq!(healer.healing_done_per_battle(), 63);

        let unplayed = stats();
        assert_eq!(
            unplayed.healing_done_per_battle(),
            0,
            "a combatant with no battles must not divide by zero"
        );
    }

    /// 1250 SP over 4 battles is 312.5, which truncation would report as 312.
    #[test]
    fn sp_is_averaged_per_battle_and_rounds_half_up_like_its_neighbours() {
        let mut spender = stats();
        spender.battles = 4;
        spender.sp_spent = 1250;
        assert_eq!(spender.sp_spent_per_battle(), 313);

        spender.sp_spent = 1249;
        assert_eq!(spender.sp_spent_per_battle(), 312);

        let unplayed = stats();
        assert_eq!(
            unplayed.sp_spent_per_battle(),
            0,
            "a combatant with no battles must not divide by zero"
        );
    }

    /// A support character deals nothing and is still working.
    #[test]
    fn a_healer_that_deals_no_damage_is_not_reported_as_inert() {
        let mut healer = stats();
        healer.battles = 2;
        healer.healing_done = 400;

        let mut bystander = stats();
        bystander.battles = 2;

        let report = report(vec![healer, bystander]);
        let inert = report.inert_combatants();
        assert_eq!(
            inert.len(),
            1,
            "only the combatant that contributed nothing at all is inert"
        );
        assert_eq!(inert[0].healing_done, 0);
    }

    /// Shares are of the combatant's own actions, in a stable order.
    #[test]
    fn a_breakdown_ranks_by_use_and_reports_shares_of_the_actors_own_actions() {
        let mut jotaro = stats();
        for skill in ["skill.rush_barrage", "skill.strike", "skill.rush_barrage"] {
            jotaro.actions += 1;
            jotaro.record_skill_use(skill);
        }
        jotaro.actions += 1;
        jotaro.record_skill_use("skill.tempo_halt");

        let ranked = jotaro.skill_uses_ranked();
        assert_eq!(ranked[0].skill, "skill.rush_barrage");
        assert_eq!(ranked[0].uses, 2);
        // A tie resolves by id, so the order cannot depend on which seed ran first.
        assert_eq!(ranked[1].skill, "skill.strike");
        assert_eq!(ranked[2].skill, "skill.tempo_halt");

        assert_eq!(jotaro.counted_skill_uses(), 4);
        assert_eq!(jotaro.skill_use_percent("skill.rush_barrage"), 50);
        assert_eq!(jotaro.skill_use_percent("skill.strike"), 25);
        assert_eq!(
            jotaro.skill_use_percent("skill.guard_stance"),
            0,
            "a skill the combatant never used is 0%, not an error"
        );
    }

    /// Such a breakdown describes other turns than the totals, so it must be reported.
    #[test]
    fn a_breakdown_that_does_not_add_up_is_an_accounting_defect() {
        let mut honest = stats();
        honest.actions = 2;
        honest.record_skill_use("skill.strike");
        honest.record_skill_use("skill.strike");

        let mut drifted = stats();
        drifted.actions = 9;
        drifted.record_skill_use("skill.strike");

        let report = report(vec![honest, drifted]);
        let unattributed = report.unattributed_combatants();
        assert_eq!(unattributed.len(), 1);
        assert_eq!(unattributed[0].actions, 9);
    }

    /// A report without `attack_rolls`, `skill_uses` and `healing_done` must still load.
    #[test]
    fn a_report_from_an_older_release_still_deserializes() {
        let json = r#"{
            "id": "pc.jotaro",
            "name": "Jotaro",
            "team": "party",
            "battles": 12,
            "survived": 8,
            "times_downed": 4,
            "actions": 70,
            "misses": 6,
            "damage_dealt": 985,
            "damage_received": 339,
            "status_damage_received": 0,
            "sp_spent": 120
        }"#;

        let stats: CombatantStats =
            serde_json::from_str(json).expect("a 0.3.0 report must still load");
        assert_eq!(stats.actions, 70);
        assert_eq!(stats.attack_rolls, 0);
        assert_eq!(stats.miss_percent(), 0);
        assert_eq!(
            stats.healing_done, 0,
            "an older report has no healing column, and must default rather than fail"
        );
        assert_eq!(stats.healing_done_per_battle(), 0);
        assert!(
            stats.skill_uses.is_empty(),
            "an older report has no breakdown, and must not invent one"
        );
        // It must be reported as unattributed, not read as "used no skills".
        assert_eq!(report(vec![stats]).unattributed_combatants().len(), 1);
    }
}
