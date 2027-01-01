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
| M4 Playable build | `0.6.0` | A stranger can play it in under 60 seconds | Released |
| Sound and browser | `0.7.0` | Every battle plays in a browser, from a link, with sound | Next |
| M5 Polish | `1.0.0` | A stable content schema and a written account of the design | Planned |
| M6 Cutscenes | `1.1.0` | Every battle opens and ends with a drawn scene that can be skipped | Planned |

## Planned

### Sound and browser (`0.7.0`)

**Exit criterion:** the page opens from a link, and in CI all seven battles end in
the browser as they do on the desktop.

- [x] Audio: a sound for each event a player must notice, and three battle themes
- [x] An AI scorer that sees active statuses, with #85 and #82 on top of it
- [x] Skills that move, with a sound for each that keeps time with the picture
- [x] Stopped time and erased time that take the whole screen, and the music with it
- [x] The web build. CI plays all seven battles in Chrome and on the desktop, and compares
  every event. godot-rust still calls its web support experimental
- [x] A main menu, and settings for sound, contrast, motion, battle speed and full screen
- [x] An installer for Windows, built and tried out with each release
- [ ] The page, published with each release

### M5 - Polish (`1.0.0`)

**Exit criterion:** every item below is done or struck out with a reason.

- [x] `matchup.thug_solo`'s report pinned byte for byte in a test (#84)
- [ ] Five people who have never seen the game open the page, and at least four
  choose a first command within 60 seconds. `0.6.0` set that goal and nobody
  measured it
- [ ] The page works where people open it: in Chrome, Firefox and Safari on a computer, on an
  iPhone and on an Android phone. On each, one person plays from the link to a result, with
  sound, and then against Dio without the page reloading. CI only compares the events
- [ ] On a phone every command is at least 24 CSS pixels tall and a description can be read
  without zooming. A simulated phone shows 24 to 27 pixels and descriptions of 12 to 14, and
  nobody has tried it on a real one
- [ ] A macOS app that opens with a double click. The macOS archive of a release is a
  library and its content, not a game
- [ ] The last battle saved as a replay that plays back the same on every platform
- [ ] One page that explains every key in `data/*.json`, and a test that fails when
  a key is missing from it
- [ ] Write-up of the determinism design, with the replay as its demo
- [ ] A drawn figure for each of the twelve fighters. Their Stands have a slot each too,
  and `1.0.0` does not wait for those
- [ ] `v1.0.0-rc.1` published as a pre-release, then seven days without a bug that
  stops play

### M6 - Cutscenes (`1.1.0`)

**Exit criterion:** every battle has a scene before it, one for a win and one for a
loss, and any key ends each of them.

The battle already stops for a Stand, a critical hit, a fighter going down and the
result, for one picture each. A scene is several panels of drawn art in a row, so it waits
for the figures of `1.0.0`.

- [ ] A scene is content: a file in `data/` that names its panels and lines
- [ ] A scene for a fighter who goes down, at most once per battle
- [ ] A battle plays the same with every scene skipped, seed for seed

## Decided

- **Every encounter declares a win-rate band, and a red gate never widens it.**
  The content changes, or the log argues why the old band was wrong.
- **No skill may be unreachable.** Every fighter has to choose each of its own in
  at least one encounter, and a test checks it.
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
| The curve goes stale | A probe sweep disagrees with [BALANCE-CURVE.md](BALANCE-CURVE.md) | Swept on 2026-12-26 at `5b3417a`. Sweep again after a change to the rules, the party or Goran Pike |
| A roster edit breaks a comparison | Two win rates for one encounter describe different fights | Record a new comparability boundary |
| A skill is a downgrade the AI still picks | Its user's damage per battle falls while the skill is used constantly | Compare it with the free attack; usage is not proof |
| Longer fights stall | `no_encounter_stalls` fails on the turn limit | Shorten the fight in content |
| Godot misses a new event | The console warns about an event with no case, and the smoke test fails | Add the case in `battle_view.gd` |
| The page reloads by itself on an iPhone | It takes too much memory: 500 to 600 MB in Chrome and 900 MB in WebKit during a boss fight | Set `audio/driver/mix_rate.web` to 32000 first. It saves about 50 MB, but nobody has heard it on an iPhone |
| godot-rust stops compiling for the browser | The `web` job fails on a Dependabot pull request, as `0.5.6` would have | Stay on the last version that passes |
| A seed reaches 2^53 | A battle started from GDScript does not replay | Keep seeds below 2^53, or pass them as strings |

## Explicit non-goals

These are out until `1.0.0` ships:

- Multiplayer or netplay
- Procedural content generation
- 3D
- Mod support / plugin API
- Phone apps. A phone plays the page. An app can be weighed again after `1.0.0`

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

### M4 - Playable build (`0.6.0`)

Windows and Linux archives that start with nothing else installed, a title screen
for every encounter, a battle screen with its own look that the keyboard alone can
play, and original names for the six regular foes. The rules and the numbers did
not change. [Changelog](../CHANGELOG.md#060---2026-12-23), [design](DESIGN.md).
