# Roadmap

Each milestone is one version tag and closes on its own exit criterion. The same
table is in [RELEASING.md](RELEASING.md#1-versioning-policy), so the two can be
checked against each other.

| Milestone | Version | Exit criterion | State |
| --- | --- | --- | --- |
| M0 Foundation | `0.1.0` | Simulation tested, deterministic, reaching Godot | Released |
| M1 Playable battle loop | `0.2.0` | One battle playable start to finish | Released |
| M2 Balance harness | `0.3.0` | Headless mass simulation reporting win rates | Released |
| M3 Content depth | `0.4.0` | Full roster, statuses and elemental resistances | Released |
| Scorer and schema | `0.5.0` | `score_action` in one unit; unknown content keys fail the load | Released |
| M4 Playable build | `0.6.0` | A stranger can play it in under 60 seconds | Next |
| M5 Polish | `1.0.0` | Sound, a stable content schema and a written account of the design | Planned |

## Planned

### M4 - Playable build (`0.6.0`)

**Exit criterion:** a stranger downloads a release, opens it and finishes a
battle in under 60 seconds, with no Rust toolchain and no Godot editor.

Until this ships, the rules in `rpg-core` and the numbers in `data/` do not
change, so the balance report stays the same.

- [x] `docs/DESIGN.md`: palette, fonts, panel rules, one accent per combatant
- [x] Skill and encounter descriptions written for the player
- [x] Battle screen: its own theme, party and foes on opposite sides, usable
      from the keyboard alone
- [x] Title screen that starts any encounter, and a way back after the result
- [ ] Original names and Stands for the six regular foes
- [x] Headless Godot export for Windows and Linux in `release.yml`
- [ ] README pictures retaken from the new screen

### M5 - Polish (`1.0.0`)

**Exit criterion:** every item below is done or struck out with a reason.

- [ ] Audio: SFX per event type, one battle track
- [ ] Web export, tried once; godot-rust calls its web support experimental
- [ ] An AI scorer that sees active statuses, then #85 and #82
- [x] `matchup.thug_solo`'s report pinned byte for byte in a test (#84)
- [ ] Write-up of the determinism design with a replay demo
- [ ] `v1.0.0-rc.1` published as a pre-release before the final tag

## Decided

- **Every encounter declares a win-rate band, and a red gate never widens it.**
  The content changes, or the log argues why the old band was wrong.
- **No skill may be unreachable.** The AI has to choose each one in at least one
  encounter.
- **A rules change voids every earlier win rate.** So does a change to who stands
  in a fight. Rules settle first, then content is measured.
- **Four balance questions are settled for now** (#81 to #84): `weaver_gambit`
  and Dio stay as they are, the guard's tempo stays unpriced, and `thug_solo`
  stays the control. The reasons are in the
  [balance log](BALANCE-LOG.md#decisions-recorded-on-2026-11-03).

## Risks to watch

| Risk | Symptom | Response |
| --- | --- | --- |
| Bands break after a rules change | `balance_bounds` fails on encounters nobody touched | Check the 95% interval first, then retune content |
| The curve goes stale | A probe sweep disagrees with [BALANCE-CURVE.md](BALANCE-CURVE.md) | Stale now: five scorer changes since the last sweep. Sweep again before using it |
| A roster edit breaks a comparison | Two win rates for one encounter describe different fights | Record a new comparability boundary |
| A skill is a downgrade the AI still picks | Its user's damage per battle falls while the skill is used constantly | Compare it with the free attack; usage is not proof |
| Longer fights stall | `no_encounter_stalls` fails on the turn limit | Shorten the fight in content |
| Godot misses a new event | The console warns about an event with no case, and the smoke test fails | Add the case in `battle_view.gd` |
| A seed reaches 2^53 | A battle started from GDScript does not replay | Keep seeds below 2^53, or pass them as strings |

## Explicit non-goals

These are out until `1.0.0` ships:

- Multiplayer or netplay
- Procedural content generation
- 3D
- Mod support / plugin API
- Mobile ports

These are real features that no milestone includes yet:

- Overworld or node-based map navigation
- Party management, equipment, levelling
- Save/load
- A dialogue system fed from `data/`

## Finished

The full plans, checklists and prediction scorecards are in
[this file as of `v0.5.0`](https://github.com/ZinniXX004/Yet-to-be-JoJo-s-RPG-Game-/blob/v0.5.0/docs/ROADMAP.md).

### M0 - Foundation (`0.1.0`)

A deterministic battle core, content in JSON with a validator, and a full battle
running from GDScript through Rust. [Changelog](../CHANGELOG.md#010---2026-07-28).

### M1 - Playable battle loop (`0.2.0`)

One battle played by hand from start to result in Godot 4.7.1, with a clean
console. The party lost, which became the first question for M2.
[Changelog](../CHANGELOG.md#020---2026-07-28).

### M2 - Balance harness (`0.3.0`)

Every encounter got a declared band, and CI began to measure it. The harness
showed the party winning the boss fight 92% of the time, so the content changed.
[Changelog](../CHANGELOG.md#030---2026-07-29),
[balance log](BALANCE-LOG.md#baseline-2026-07-28-commit-0fcfd86).

### M3 - Content depth (`0.4.0`)

Four playable characters, six regular foes and two bosses in seven encounters,
measured over 300 seeds instead of twelve. SP recovery, resistances and a scoring
AI came first. `0.4.1` re-centred both bosses.
[Changelog](../CHANGELOG.md#040---2026-10-25),
[balance log](BALANCE-LOG.md#issue-9-the-ai-scores-utility-and-sp-acquires-a-price-and-a-refill).

### Scorer and schema (`0.5.0`)

The AI prices every effect in HP, and the loader refuses a content key it does
not know. [Changelog](../CHANGELOG.md#050---2026-11-03),
[balance log](BALANCE-LOG.md#issue-63-score_action-prices-every-effect-in-hp).
