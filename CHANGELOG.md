# Changelog

All notable changes to this project are documented here.

The format follows [Keep a Changelog 1.1.0](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html)
as interpreted in [docs/RELEASING.md](docs/RELEASING.md).

Every released version has a git tag (`vX.Y.Z`) and a matching
[GitHub Release](https://github.com/ZinniXX004/Yet-to-be-JoJo-s-RPG-Game-/releases)
with its archives. A section here without a tag is not a release.

## [Unreleased]

### Added

- **A main menu** with Play, Settings and Quit. Enter twice still leads into a battle.
- **Settings, over any screen.** `S` or the button at the lower right opens them, and in a
  battle Esc does too, which stops the battle. Music and effects have a volume each, contrast
  can be high, motion reduced and battles 1.6 times as fast, and the game can fill the screen.
  They are remembered.
- **A battle can be left before it is over,** from the settings.
- **A browser's reduce-motion setting is read,** as it already was on Windows and macOS.
- **A finger can play.** The first tap on an encounter or a command shows what it is, and the
  second one confirms. A phone held upright is asked to turn.
- **The screen fits a phone.** Play fills the screen there and turns it sideways where the
  browser allows that. No bars are left at the sides then, and everything is 25% larger. A wide
  monitor and a maximised window gain from it too.
- **The game builds for the browser.** CI exports the page, plays all seven battles in Chrome,
  Firefox and Safari and on the desktop, and fails unless every event is the same. The page is
  a download of 14 MB, because its engine leaves out 3D and other parts the game never uses.
- **Each release publishes the page.** The release workflow plays all seven battles in Chrome
  first and then puts the page on GitHub Pages. While the game loads, the page says that this
  is an unofficial fan project and links to the licences.
- **An installer for Windows.** It needs no administrator, puts the game in the Start menu,
  replaces an earlier version and can be uninstalled like any program. Settings are kept.
- **The line that ends a battle on the console carries a digest** of every event the core
  sent. Two runs with the same digest were the same battle, on any platform.
- **Dio stops time.** `skill.time_stop` freezes the whole party for 13 ticks and leaves him
  free to act inside it. He uses it in every battle, 2.7 times on average; before, he had
  not stopped time once in 10,000 battles. The predictions and the results are in
  [docs/BALANCE-LOG.md](docs/BALANCE-LOG.md#dio-stops-time).
- **Jotaro stops time too, and the player can feel it.** Tempo Halt costs 25 SP and no turn:
  the foes are frozen for 7 ticks and Jotaro acts again at once. Against Dio the party takes
  about five turns in a row after it, where it took two. It had cost 45 SP and a whole turn,
  and lowered a player's chances against both bosses. It no longer deals damage. The
  measurements are in [docs/BALANCE-LOG.md](docs/BALANCE-LOG.md#jotaros-own-stop).
- **A frozen fighter's panel turns negative** for as long as the freeze holds. Ground and ink
  trade places, so everything on it stays as readable.
- **The line at the top shows the turns to come,** as far as they fit, with the foes on
  paper. A freeze or a stun can be seen there at once. It assumes that everyone takes a full
  turn. Before, it named each fighter once and put the frozen ahead of those who could act.
- **A Stand steps out of its user.** When a fighter uses a skill of their Stand, the user
  falls back into a black shadow and the Stand fills the screen with the name of the skill.
  Before that it is faint behind them, also in the menu while such a skill is in focus. All
  Stands share one plain figure until they are drawn; each has a file name waiting in
  [docs/DESIGN.md](docs/DESIGN.md#out-of-bounds).
- **Every skill has a pattern of its own.** It is printed behind the Stand and on each panel
  the skill reaches: rings of a stopped dial for Tempo Halt, blades for Blade Volley,
  splinters that close for Restore, missing strips for Erase Time, and so on for all
  seventeen. Strike has a star, and Guard two plates that close.
- **Skills move.** The blows of a barrage land one after another, stones and blades fly past
  the Stand, a slam strikes and then the ground cracks. A fighter who acts without a Stand
  steps in, whoever is hit is knocked back, and the HP bar slides. A battle takes no longer
  for it.
- **Every skill but Strike and Guard has a sound that keeps time with the picture:** a barrage
  is heard blow by blow, Crimson Rage as four rips, Grave Toll as one bell. Most of the
  thirteen new files are made from the same CC0 packs, and
  [SOURCES.md](src/game/audio/SOURCES.md) says how.
- **Stopped time takes the whole screen.** A circle spreads from the Stand of Jotaro or Dio
  and leaves everything in negative, then nothing moves, and everyone it holds freezes in the
  same instant. The music winds down like a tape and drags at half speed until nobody is
  frozen.
- **Erased time breaks the screen.** The battle falls away in pieces. In the dark behind it
  only Diavolo and King Crimson are whole, and the one he strikes stands in six places at
  once. Then the battle is back, with the music six seconds further along.
- **Nothing on screen flickers.** Pieces come one after another and stay, below the limit
  that keeps people with photosensitive epilepsy safe. The system's reduce-motion setting
  shows every picture complete at once, with the same sounds.
- **The battle stops for what nobody should miss.** A critical hit, a fighter going down and
  the result each get the whole screen for one to two and a half seconds. Enter or a click
  goes on.
- **"Low HP" marks a fighter at a quarter of the HP or less.**
- **Tempo Halt says whom it would hold before it is used.** A frozen fighter gets a turn before
  the next freeze, and one lost to a stun does not count. The command names who is left, the
  others are marked "Must act first", and with nobody left it cannot be used.
- **A tip after each defeat:** the one habit that helps most in that encounter, measured
  for each. A casual player who takes Renzo Brand down first beats Dio 51% of the time and
  not 22%. `data/matchups.json` has a new key for it, `tip`.
- **Diavolo's Stand is King Crimson,** and the battle screen says so.
- **Four tests that keep signature moves in play,** because no win rate shows when one
  drops out. They fail when a fighter leaves a skill unused in every encounter, when Dio
  stops time less than once a battle, when Jotaro no longer thaws in half of it, and when a
  foe acts within a round of Jotaro's own stop.
- **Sound effects and music.** Hits, critical hits, misses, heals, conditions, tempo
  freezes and defeats have a sound, and so do the menus. Both bosses have their own theme
  and the other fights share two. The music starts quietly in the menus, rises when
  a battle starts and dips while an effect plays. `M` turns all sound off and on.
- **`src/game/audio/SOURCES.md` lists the origin of every audio file,** all CC0. The Godot
  smoke test fails when a file is not in it, and the page travels with the playable
  builds.

### Changed

- **Nothing is drawn while nothing changes,** so a laptop or a phone rests while the player
  thinks.
- **The display font holds only the letters that the game shows,** 53 KB instead of 2.5 MB.
- **godot-rust goes back from 0.5.6 to 0.5.5,** because 0.5.6 does not compile for the browser.
- **In stopped time nobody dodges and nobody resists a condition.** What is aimed at a frozen
  fighter always lands, unless that fighter can stop time too, as Jotaro and Dio can. It
  helped Dio most, so he has 1,670 HP and not 1,770. The party beats him in 45.9% of 10,000
  battles, where 0.6.0 had 54.8%. Against Diavolo a player who stops time gains most: his will
  turned a 75% chance into 20%. What was tried is in docs/BALANCE-LOG.md, for
  [the dodge](docs/BALANCE-LOG.md#nobody-dodges-in-stopped-time) and for
  [the conditions](docs/BALANCE-LOG.md#nobody-resists-a-condition-in-stopped-time).
- **A frozen fighter always gets a turn before it can be frozen again.** It holds for both
  sides, so also for Jotaro's Tempo Halt and Diavolo's Erase Time. A lock that does not
  land is a new event, `tempo_lock_resisted`.
- **Temporal resistance shortens a freeze.** Jotaro has 50% of it, so he thaws after 6 of
  Dio's 13 ticks and takes a turn inside half of the stops. Diavolo has 15%, so Jotaro's
  Tempo Halt holds him for 5 ticks and not 7.
- **Josuke's Restore reaches the others and never himself,** as his Stand's description
  always said. The content says it with a new target kind, `other_ally`, and the menu
  leaves him out. Each boss fight is about five points harder for it, see
  [docs/BALANCE-LOG.md](docs/BALANCE-LOG.md#signature-moves-of-the-others).
- **Odile Marrow's curse weakens attacks by 30%,** where it was 26%. It makes up for what
  Jotaro's stop adds to `matchup.weaver_gambit`.
- **The skills of four foes belong to their Stands now,** as their descriptions say: Flurry
  Cut, Wither Hex, Grave Toll and Goran Pike's Blood Drain. Nobody gains or loses a skill, and
  every battle is the same.
- **The win-rate curve is measured again.** The probe's copies of Goran Pike had an old
  defence, so its control row no longer matched `matchup.assassin_ambush`. With that fixed
  and a new control at `atk` 155, the party wins 98% to 24% of the battles as his attack
  goes from 75 to 225. The curve is higher than in July because of his defence; the rules
  changes since then add up to about two points. See
  [docs/BALANCE-CURVE.md](docs/BALANCE-CURVE.md).
- **The bridge has `turn_order` in place of `constants`,** which nothing called.
- **The AI sees which conditions are active** and no longer spends a turn on one its
  recipient still has. Renzo Brand buffs himself on 33% of his turns beside Dio, where it
  was 45%, and Odile Marrow casts her curse on 43% of hers, where it was 63%. With the two
  fixes below every win rate but `matchup.thug_solo`'s moved, none out of its band:
  `dio_boss` most, from 56% to 47%, because the AI that plays the party in the harness
  stops slowing him. No combat number changed. The predictions and the results are in
  [docs/BALANCE-LOG.md](docs/BALANCE-LOG.md#issues-85-and-82-the-scorer-sees-active-statuses).

### Fixed

- **The mouse no longer hides the name of an encounter.** Since `0.6.0` the row under the
  pointer was ink on ink.
- **The AI prices a condition at the chance it really lands** (#85). `resolve.rs` rolls
  the chance after the target's will and the AI read it before, so it counted on a 40%
  stun that lands about 5% of the time. Both now call the same function.
- **The AI prices a guard by its holder's own defence** (#82), as the rules apply it. It
  had read the percentage as a flat number of points.
- **Esc twice in one frame no longer stops the game with an error** when a battle is over.

### Known limitations

- **`matchup.weaver_gambit` sits closer to its ceiling.** It is won 254 times in 300, and
  the gate fails it at 260.
- **The AI undervalues slowing or stunning a strong foe.** It prices the action it denies
  at its own hit, not at the foe's.
- **A skill's tempo cost above about 1,100 has no effect,** so the heaviest skills do not
  delay their user as their numbers say.
- **The win rates say little about a person.** The harness AI beats Dio in under half of
  its battles, a casual player in one of five and a careful one in more than four of five. The AI
  hardly uses Jotaro's stop, because it does not price the turn he gets back.

## [0.7.0-rc.1] - 2027-01-01

A release candidate, for the three things that only a tag can start: the installer, the page
in the browser and the game on a real phone. Everything new since `0.6.0` is listed under
[Unreleased](CHANGELOG.md#unreleased). It becomes `0.7.0` together with what this candidate
turns up.

- **Time stops.** Dio freezes the whole party, Jotaro freezes the foes and acts again at once,
  and whoever is frozen can neither dodge nor resist a condition. Diavolo erases a moment.
- **Stands step out of their users,** and every skill has a movement and a sound of its own.
- **Music, effects, a main menu and settings** for sound, contrast, motion, speed and full
  screen.
- **The game runs in a browser,** also with a finger.
- **Windows has an installer.**

The harness AI, over 300 seeds. A person fares differently, see
[the balance log](docs/BALANCE-LOG.md#what-every-skill-is-worth-to-a-person):

| Encounter | `0.6.0` | Now |
| --- | --- | --- |
| Jotaro vs Dobbs | 100% | 100% |
| Renzo Brand and Goran Pike | 57% | 59% |
| Dio and Renzo Brand | 56% | 44% |
| Livia Sorrel and Goran Pike | 80% | 77% |
| Odile Marrow and Goran Pike | 82% | 85% |
| Ansel Crow and Goran Pike | 70% | 73% |
| Diavolo | 38% | 38% |

Not done yet: on a phone the text is small, all fighters share one figure, and macOS has no
game to open with a double click.

## [0.6.0] - 2026-12-23

Playable build. The Windows and Linux archives now hold a game to extract and
start, with nothing else to install, where they held a library. The title and
battle screens have their own look, the keyboard is enough to play, and the six
regular foes have original names and Stands. No rule and no combat number
changed: every encounter is won as often as in `0.5.0`. This is a minor version
because it completes milestone M4 (`docs/RELEASING.md` section 1).

### Added

- **`docs/DESIGN.md`: how the game should look.** Ink-on-paper panels, colour
  only on the fighter who acts and the one aimed at, two open-licensed fonts,
  and what stays out of bounds.
- **`matchup.thug_solo`'s report is locked byte for byte in a test** (#84). An
  intended change to that fight, its names or the report format updates the
  recorded report in the same commit.
- **A title screen that starts any encounter.** The game no longer opens inside
  the Dio fight. After a result, "Fight again" and "Back to the list" replace a
  screen with no way out. Arguments after `--` still start a battle directly.
- **A keyboard-only run in the Godot smoke test.** It plays every encounter from
  the title screen to its result and back with simulated keys.
- **The battle screen follows `docs/DESIGN.md`.** The party stands left and the
  foes right in ink-on-paper panels, and only the fighter who acts and the one
  aimed at are in colour. The focused command shows its description, its target
  and the SP left. A figure is loaded from `src/game/art/figures/` when the file
  exists; until then a plain stand-in is drawn.
- **The title screen describes the focused encounter** and uses the same two
  fonts as the battle, shipped with their Open Font License texts.
- **Playable Windows and Linux builds in every release.** `release.yml` exports
  the game and plays every encounter in both builds before publishing. They
  replace the library archives of those two platforms.
- **CI exports the Linux build** and plays every encounter in it.
- **The game has its own icon,** on the window and on the Windows program, in
  place of the Godot logo.

### Changed

- **The battle shows the turn order as names, without the tempo bars.** The order
  is still the scheduler's own. The log uses display names from its first line,
  and conditions are words such as "attack up 3 turns" where they were badges.
  The "Attack" button is now "Strike", the skill's name in `data/`.
- **CI and the release build fetch Git LFS files.** The fonts are stored there,
  and without it Godot would import pointer files.
- **The last milestone is split in two.** M4 is now `0.6.0`, a desktop build a
  stranger can open and play. M5 is `1.0.0`, which adds sound, a stable content
  schema and the design write-up.
- **Comments and docs point at the version pins instead of repeating them.** A
  Dependabot bump of godot-rust or typos no longer needs a second pull request.
- **Skill and encounter descriptions are written for the player.** Each is one
  sentence of at most 25 words, and `validate_data.py` now requires that. The
  measurement notes they carried are in `docs/BALANCE-LOG.md`.
- **The six regular foes have their own names and Stands:** Renzo Brand (Slow
  Ember), Goran Pike (Iron Hymn), Livia Sorrel (Paper Waltz), Odile Marrow (Quiet
  Thread), Ansel Crow (Last Toll) and Dobbs (Loose Change). Their ids, stats and
  skills are the same.
- **Code comments, the README and the roadmap are shorter.** The README opens
  with its title as text and a picture of the new battle screen. The banners, the
  icons and the older captures are gone.
- **`tools/probe/README.md` says that the probe sweep is void for now.** Its
  control row no longer matches `matchup.assassin_ambush`.

### Removed

- **Five public `rpg-core` functions that nothing called:** `Battle::database`,
  `Battle::outcome`, `CombatantDef::resistance`, `Combatant::status` and
  `Rng::state`. `Phase::Finished` still carries the outcome.

### Fixed

- **The battle can be played from the keyboard.** No menu ever took focus, so
  arrows and Enter did nothing. Each menu now opens on its first usable item,
  and Esc cancels choosing a target.
- **The Windows library no longer needs the Visual C++ runtime,** which a clean
  Windows does not have.
- **Three README statements.** The bridge has six methods, not five, and the
  diagram no longer counts them. "Seven of nine predictions were wrong"
  described `0.3.0` only. `rpg-core` does contain character names, in comments
  and test fixtures; no rule depends on one.

## [0.5.0] - 2026-11-03

Scorer and schema. The two defects M3 left behind are fixed, and each changes
something `0.4.x` guaranteed, so this is a minor version rather than a patch
(`docs/RELEASING.md` section 1). `score_action` prices every effect in HP
instead of a mix of HP and power points (#63), and `npc.iron_brawler`'s `atk`
went from 135 to 155, the owner's choice of three measured levers, to keep
the Iron Brawler fights in band. The loader refuses any content key it does
not declare, at every level and inside a matchup's `band`, and skills, stands
and combatants may declare a `provenance` block (#65): content that loaded in
`0.4.x` with a key the core does not read no longer loads. No FFI method
changed. Every win rate except `matchup.thug_solo`'s crossed a comparability
boundary; the figures and the scorecard are in the #63 entry of
[docs/BALANCE-LOG.md](docs/BALANCE-LOG.md).

| Encounter | Win rate | Wilson 95% | Declared band | Median length |
| --- | --- | --- | --- | --- |
| `matchup.thug_solo` | 100% | 98.7..100.0 | 85..100 | 3 turns |
| `matchup.assassin_ambush` | 57% | 51.0..62.2 | 45..90 | 19 turns |
| `matchup.dio_boss` | 56% | 50.0..61.2 | 35..75 | 52 turns |
| `matchup.dancer_rush` | 80% | 75.1..84.1 | 60..90 | 19 turns |
| `matchup.weaver_gambit` | 82% | 77.6..86.2 | 58..86 | 23 turns |
| `matchup.bell_race` | 70% | 64.9..75.2 | 48..80 | 15 turns |
| `matchup.diavolo_boss` | 38% | 32.7..43.6 | 25..55 | 73 turns |

### Added

- **`docs/BALANCE-LOG.md` records an M4 audit of four balance questions**,
  measured on throwaway builds with nothing shipped changed. `weaver_gambit`
  leaves its band under 9 of 22 single changes, because the Hex Weaver's 690
  HP sits just under the Iron Brawler's 700 and the party's focus follows the
  lower HP; pricing `guard_stance`'s tempo lowers every fight the guard is used
  in; Dio is downed holding another volley's SP in 74 of his 167 losses; and
  Jotaro and Kakyoin beat every foe alone. It also found that a hostile status
  is priced at its raw chance while `resolve.rs` rolls it after the target's
  will (#85). The owner kept every encounter as it is (#81 to #84).

- **Tests for what cargo-mutants showed `rpg-core` leaving unchecked.**
  cargo-mutants 27.1.0 made 719 mutants of `rpg-core`, and 149 of them
  survived the suite. Several were rules a balance band cannot see: a debuff
  that stopped lowering its stat, a tempo lock that never landed, a drain that
  healed four times over and a different random generator each kept all seven
  encounters inside their bands. 48 new tests (100 to 148) kill 118 of the
  149. They pin the generator against reference SplitMix64 values,
  `range_i32` and `chance` against a twin generator, status modifiers,
  refreshes and stun, the tempo lock, drain, variance and crit, the cost of
  waiting and the built-in guard, the Support heal threshold and the
  Trickster's choices, and the events Godot reads: `downed` only on a lethal
  hit, `status_expired` for the status that ran out, no heal or damage event
  of zero. They also cover the report's verdict, rounding and JSON, the
  outcome counters, the loader's defaults and reference check, and the exit
  code of the `balance` binary, in the new `core/tests/balance_cli.rs`. The
  31 survivors left are text formatting in that binary, three equivalent
  mutants and five unused public accessors. Only tests changed: the balance
  report is byte-identical, and the suite runs about 5% longer.
  `docs/DEVELOPMENT.md` section 4.2 says how to rerun the tool, and
  `.gitignore` keeps its `mutants.out/` out of Git.

- **`SECURITY.md`: a security policy.** Only the latest released minor gets
  security fixes (`0.x` has no long-term support). Reports go through
  GitHub's private vulnerability reporting, with no email address. In scope:
  `rpg-core`, the `rpg-bridge` FFI boundary, the content loader, the CI and
  release workflows and the release archives; the Godot engine and upstream
  crates are reported upstream. It promises an acknowledgement in about a
  week and no bounty. `CONTRIBUTING.md`, the README and `docs/README.md`
  link it.
- **`.github/CODEOWNERS` gives the whole tree to `@ZinniXX004`.** Its
  comment records why review from code owners is deliberately not required:
  GitHub does not let the author of a pull request approve it, so the rule
  would block every pull request the owner opens.
- **Every pull request gets its win-rate diff as a comment.** A new CI job,
  `balance diff`, runs the balance harness, 300 seeds per encounter, on the
  pull request merged into its base and on the base commit, and
  `tools/balance_diff.py` (standard library only) turns the two JSON reports
  into one Markdown table: base and head win percent, the change in
  percentage points, the head's Wilson 95% interval, the band and the
  harness's in-band verdict, with a change in bold when it is larger than the
  half-width of the base interval. The job writes the table to its summary
  and creates or updates a single pull request comment through the GitHub
  REST API, found again by a hidden marker. Its token holds `contents: read`
  and `pull-requests: write` and reaches only the posting step. It is not in
  the `needs` list of `ci`, so it never blocks a merge, and on a fork or
  Dependabot pull request, whose token is read-only, it keeps the summary
  and succeeds. The script decodes a report by its byte order mark, so a
  UTF-16 file written by PowerShell reads as it is, and its `--self-test`
  runs in the fast gate of `tools/check.sh` and `tools/check.ps1`, in the
  pre-push hook and in CI's `spelling` job. The pull request template no
  longer asks for the reports to be pasted, only for the change to be
  explained.

- **`provenance` is declared on skills, stands and combatants** (#65). The
  block `docs/DATA-SOURCES.md` section 2 reserved is now the `Provenance`
  struct in `src/core/src/data.rs`: a required `origin` (`hand-authored`,
  `derived` or `imported`) and the optional strings `source`, `source_url`,
  `retrieved`, `licence` and `transform`. No rule reads it, and an entry
  without it serialises exactly as before. `validate_data.py` now checks
  inside the block as well: an unknown key, an unknown `origin` or a field
  that is not a string is an error.

### Changed

- **The release checklist stages every document a release changes.**
  Step 4 of `docs/RELEASING.md` added only the manifest, the lockfile and
  this file, which is how five documents meant for 0.4.1 missed its release
  commit (see *Fixed*); it now stages the README, `docs/ROADMAP.md` and
  `docs/RELEASING.md` as well, and step 7 runs `git --no-pager log`, because a
  pager in `cmd.exe` can swallow the next pasted line. The checklist's
  commands are written for 0.5.0.
- **`docs/DEVELOPMENT.md` points LLVM at its GitHub releases page** rather
  than `releases.llvm.org`, which stopped answering GitHub's runners on
  2026-11-03. The link check passed on it at 12:45 UTC and then failed on it
  three runs in a row from 14:50, and since `ci` needs that job, no pull
  request into `development` could merge. The row is for an optional tool:
  LLVM is only needed if godot-rust is switched to `api-custom`.
- **The task form's milestone dropdown follows the roadmap after `0.5.0`:**
  `0.5.x patch`, `M4 (1.0.0)` and "Unplanned". The `0.4.x` option is gone.
- **`src/game/rpg.gdextension` no longer suggests pinning a lower `api-*`
  feature** to support an older engine. The project requires Godot 4.7.
- **Markdown prose uses no dash as punctuation, and a check keeps it that
  way.** Every em dash, en dash and double hyphen used as punctuation in the
  tracked Markdown, 378 of them in ten files, became a comma, a colon, a
  semicolon, parentheses or a full stop, and a table cell that held `--` for
  "no value" now reads `n/a`. In the released sections of this file and in
  the history of `docs/BALANCE-LOG.md` only punctuation changed. Headings
  changed with it, and so did their anchors; the one link in the repository
  that pointed at such an anchor follows the new one. `tools/check_prose.py`,
  standard library only, prints `file:line:column` for any that come back
  and exits 1. It runs in the fast gate of `tools/check.sh` and
  `tools/check.ps1`, so in the pre-push hook too, and in CI's `spelling` job.
- **A matchup's `band` refuses a key it does not declare** (#65).
  `deny_unknown_fields` on `Matchup` does not reach the `WinRateBand` nested
  inside it, so a band such as `{"min_percent": 45, "max_percent": 90,
  "target": 70}` still loaded and `target` vanished. `WinRateBand` is now
  `#[serde(deny_unknown_fields)]` too, and the error names the key, as the
  validator's `unknown band keys` already did. A report serializes only the
  two declared fields, so every report a release has written still loads.
  The shipped `data/` and `tools/probe/` load unchanged, and the `balance`
  report is byte-identical.
- **`score_action` prices every effect in HP** (#63). Since #33 damage was
  priced in HP after the defence toll while `Bleed` and `DefUp` were
  converted into power units and every action-valued effect rode on a
  nominal power baseline that ignored the target's defence: one decision,
  three units. Every effect now lands in HP by its own mechanic: bleed and a
  guard as they are, a tempo lock, stun or slow at the HP of the actor's
  best affordable hit against the chosen target, and an attack buff or
  debuff as a share of the hit before the toll, taken on the actor's *base*
  attack, the stat `state.rs` applies the modifier to. Taken on the current
  attack, a buffed Flame Assassin priced each refresh of `rage_focus` above
  the buff itself and stopped using `sun_flare`. No RNG draw moved. A rules
  change: every encounter but `matchup.thug_solo` crosses a comparability
  boundary (`docs/BALANCE-LOG.md`).
- **`npc.iron_brawler` `atk` 135 -> 155** (#63). With one unit Kakyoin
  prefers `emerald_splash` while both foes stand, and the three Iron Brawler
  fights without the Flame Assassin rose six to ten points, out of their
  bands. Chosen by the owner from three measured levers. Over 300 seeds,
  0.4.1 -> now: `matchup.assassin_ambush` 69.3 -> 56.7, `matchup.dio_boss`
  61.0 -> 55.7, `matchup.dancer_rush` 85.3 -> 80.0, `matchup.weaver_gambit`
  81.0 -> 82.3, `matchup.bell_race` 74.7 -> 70.3, `matchup.diavolo_boss`
  38.7 -> 38.0, `matchup.thug_solo` 100, bit-identical. No band changed.
- **The loader refuses a content key it does not declare** (#65). `Stats`,
  `SkillDef`, `StandDef`, `CombatantDef`, every `Effect` kind and `Matchup`
  are `#[serde(deny_unknown_fields)]`, so a misspelled key stops the content
  from loading, and the error names it, instead of loading as if it were
  absent, the way `npc.diavolo`'s `resistances` did from #17 to 0.4.1.
  Content that loaded in 0.4.x with a key the core does not read no longer
  loads, which is why this is in 0.5.0 (`docs/RELEASING.md` section 1). The
  shipped `data/` and `tools/probe/` load unchanged, and the `balance`
  report is byte-identical to 0.4.1's. The validator's unknown-key message no
  longer says the core would drop the key.
- **godot-rust 0.5.5** (#66). Dependabot moved `godot` from 0.5.4 to
  0.5.5 and `serde_json` from 1.0.151 to 1.0.154. godot-rust still compiles
  against the Godot 4.6 API: under Godot 4.7.1 its startup line reads
  `Initialize godot-rust (API v4.6.stable.official, ...)`, so
  `compatibility_minimum` stays 4.6. The comments in `src/bridge/Cargo.toml`
  and `src/game/rpg.gdextension`, the dependency table in
  `docs/DEVELOPMENT.md` (which still said `=0.5.3`) and the README badge now
  name 0.5.5.
- **typos 1.51.1 is installed with `cargo +stable`** (#67). typos-cli
  1.51.1 declares `rust-version` 1.95, and rustup applies
  `rust-toolchain.toml` (1.94.1) to every cargo command run inside the
  repository, so the install command the gate's hints print,
  `cargo install typos-cli --version 1.51.1 --locked`, failed there, and
  the one in `docs/DEVELOPMENT.md` still installed 1.49.0. Both now say
  `cargo +stable install typos-cli --version <pin> --locked`, with the pin
  `ci.yml` holds, 1.51.1, written out in `docs/DEVELOPMENT.md`.
- **The README asks for Godot 4.7, not 4.6+.** `project.godot` declares the
  4.7 feature, CI tests Godot 4.7.1 only, and the release notes say to open
  the project in 4.7; nothing has run it on 4.6. 4.6 is the floor of the
  GDExtension API (`compatibility_minimum`), not of the project. The README
  requirement and badge, and the Godot row and troubleshooting entry in
  `docs/DEVELOPMENT.md`, say 4.7.
- **The README shows the game.** It opens on a banner in a light and a dark
  variant, animated and still under reduced motion, and shows a twelve
  second battle clip and two framed stills taken with Godot's Movie Maker
  from seeded battles, so the same command reproduces them. Feature icons,
  GitHub callouts and a Mermaid diagram replace the text drawing of the
  layers. The images live in `docs/assets/`, which `.gitattributes` keeps
  out of Git LFS, and `docs/assets/README.md` records how each was made.
  `docs/README.md` indexes the documentation. Facts the README had left
  behind were corrected on the way: `core` and `bridge` also build on macOS,
  CI plays every encounter in headless Godot, CodeQL scans pull requests, and
  CI runs for pull requests into and pushes to `development` and `main`, not
  every push. The README and both new pages use no em dash, en dash or
  double hyphen as punctuation, and the battle screen's tempo title now reads
  `Tempo: a combatant acts on reaching 1000`.

### Fixed

- **Three stale statements found by the 0.5.0 release audit.**
  `docs/BALANCE-CURVE.md` said its table still stood, and the README pointed
  at it for the current margin; the sweep dates from `60667aa0` (2026-07-30),
  and `ai.rs` has changed under #29, #22, #33, #60 and #63 since, which its
  own *Re-running this* section says voids it. Its header now says so, and
  the README points at the intervals in `docs/BALANCE-LOG.md` instead. The
  README still summarised the curve that sweep retracted ("a plateau to
  0.81, then 8% by parity"); it now quotes the re-sweep, a smooth decline
  from 96% at a ratio of 0.61 to 12% at 1.36. The README also said the AI
  "always takes the strongest affordable skill"; an aggressive combatant
  uses a skill on 65% of its turns (`AGGRESSIVE_SKILL_CHANCE`), and an
  aggressive or support combatant picks the weakest foe on 55%
  (`FOCUS_FIRE_CHANCE`). Documentation only.
- **Two stale statements found by the M4 balance audit (#80).** The `ai.rs`
  module documentation said SP does not regenerate; it has, 4 a turn
  (`SP_REGEN_PER_TURN`), since #9. The `tools/balance_diff.py` docstring
  said `docs/BALANCE-LOG.md` quotes the Wilson interval the script
  computes; the log's #63 entry and "Current status" table quote the normal
  approximation, which differs by under half a point at the rates recorded
  there. Comments and a docstring only: the `balance` report is
  byte-identical.
- **`check_resistances` no longer says serde ignores a misspelled element**
  (#65). It never did: a `resist` table's keys are the `Element` enum, which
  has no fallback variant, so `"fyre"` has always failed the load with
  `unknown variant`. The docstring in `validate_data.py` now says so, and
  why the validator still reports it first: its message names the
  combatant and lists every bad element in one run.
- **`docs/DEVELOPMENT.md` section 4 shows `.\tools\check.ps1` again.** Since
  d0a70c8 (0.4.0) both PowerShell lines read `.`, a TAB, then
  `ools\check.ps1`: a scripted edit had turned the `\t` of `.\tools` into a
  TAB, so a pasted command failed. A search of every tracked text file for
  control characters finds nothing else; the TABs left are GDScript
  indentation.
- **Five documents meant for 0.4.1 missed its release commit.** The README
  status, the `0.5.0` rows in the milestone tables of `docs/ROADMAP.md` and
  `docs/RELEASING.md`, the release checklist retargeted at 0.4.1, and the
  #65 references in `docs/BALANCE-LOG.md` and `docs/DATA-SOURCES.md` were
  written for the release but never staged, so the `v0.4.1` tag and its
  archives carry the 0.4.0 README. They land here. The tag stays where it is,
  as `docs/RELEASING.md` requires of a published one.
- **0.4.1's date.** Its section said 2026-10-26, the day its notes were
  written; the tag and the release were published on 2026-10-29.

### Known limitations

- **A hostile status is priced at its raw chance** (#85). `resolve.rs`
  rolls it after the target's will, so `concussive_slam`'s stun, priced at
  40%, lands 4.7% of the time. Pricing the real chance alone sends
  `matchup.dio_boss` to 9.3% and `matchup.diavolo_boss` to 2.0%, because the
  scorer cannot see a status its target already holds and Polnareff then
  buys `rage_focus` again on most of his turns. Both wait for a scorer that
  can see active statuses.
- **`matchup.weaver_gambit` sits close to its ceiling.** Its Wilson
  interval reaches 86.2 against a ceiling of 86, the gate fails it at 260
  wins (13 more than now), and a 10 HP edit to either of its foes moves it
  out of band, because the party's focus follows the lower HP (#81).
- **`docs/BALANCE-CURVE.md` describes the rules of July 2026.** Five scorer
  changes have landed since its sweep, and it has not been run again.

## [0.4.1] - 2026-10-29

M3 patch. Every win rate except `matchup.thug_solo`'s moved: a scorer fix, a
skill reprice, a resistance table that never loaded, and two bosses
re-centred, each measured on its own with the prediction written first. The
figures and the scorecard are in the 0.4.1 entry of
[docs/BALANCE-LOG.md](docs/BALANCE-LOG.md).

| Encounter | Win rate | Declared band | Median length |
| --- | --- | --- | --- |
| `matchup.thug_solo` | 100% | 85..100 | 3 turns |
| `matchup.assassin_ambush` | 69% | 45..90 | 22 turns |
| `matchup.dio_boss` | 61% | 35..75 | 52 turns |
| `matchup.dancer_rush` | 85% | 60..90 | 20 turns |
| `matchup.weaver_gambit` | 81% | 58..86 | 26 turns |
| `matchup.bell_race` | 75% | 48..80 | 17 turns |
| `matchup.diavolo_boss` | 39% | 25..55 | 73 turns |

### Added

- **The validator rejects keys the game does not read** (#62).
  `validate_data.py` knows every key each kind of object may carry and
  reports any other one, for every object at once, with a file and an index;
  run on `0.4.0`'s data it names `"resistances"` on `npc.diavolo`. The
  `provenance` block `docs/DATA-SOURCES.md` reserves is accepted on skills,
  stands and combatants.

### Changed

- **A guard is priced over the hits aimed at its holder** (#60).
  `status_points` counted every living enemy as one hit on the guarding
  combatant per round; enemies spread their attacks over the whole living
  party, so the price is now divided by the number of living allies. Josuke
  guarded on 47% of his turns against Dio and 59% against Diavolo; it is 10%
  in both now, and `guard_stance` stays reachable. Two unit tests pin the
  divisor and the decision it changes. A rules change: every encounter with
  more than one party member moved.
- **`skill.emerald_snare` is a strike that also slows** (#61): power
  75 -> 100, SP 15 -> 20. At 75 it sat below the free `strike` and cost Kakyoin
  most of his damage; at 100 and 15 SP it made `skill.emerald_splash`
  unreachable, which 20 SP undoes. Kakyoin deals 208 per battle against Dio
  (77 before), and the validator's paid-below-free warning on the snare is
  gone.
- **Both bosses re-centred.** `npc.dio` `hp` 1400 -> 1650 brings
  `matchup.dio_boss` back from 76% to 61%; `npc.diavolo` `hp` 3200 -> 2900,
  with its resistance table now loading, puts `matchup.diavolo_boss` at 39%.
  Each is where its fight stood in `0.4.0`.
- **The task form's milestone list** offers the 0.4.x patch line instead of
  `0.4.0`, which has shipped.
- **`docs/BALANCE-LOG.md`'s "Current status"** had described issue #16 since
  August; it shows 0.4.1 now, and its list of comparability boundaries names
  the ones since #16 that were only declared in their own entries.
- **`docs/DATA-SOURCES.md`** no longer says the validator ignores unknown keys,
  and says where the reserved `provenance` block stands: accepted by the
  validator, not declared in the structs, dropped by the loader.

### Fixed

- **Diavolo's resistance table never loaded** (#62). `npc.diavolo`
  declared `"resistances"`; the field is `resist`. serde dropped the key and the
  validator only inspected `resist`, so the boss fought every battle measured
  since #17 with no table while the data said physical 20, psychic 15. On its
  own the table takes `matchup.diavolo_boss` from 38% to 9%. The #22 entry in
  `BALANCE-LOG.md` read the unmoved Diavolo row as the fix not reaching that
  fight; there was no table to reach, and the row now says so.

### Known limitations

- **`score_action` still mixes units** (#63). Since #33 damage is priced
  in HP while defensive and action-valued effects are priced in power units:
  the defect #9 fixed once. Pricing damage in power units, a one-line change,
  sends four encounters out of their bands, so it needs its own milestone and
  its own retune.
- **The game still loads a key it does not read.** The validator, which CI
  runs, is the only check that notices one; the loader drops it, as it
  dropped Diavolo's table. Making the loader refuse it, and declaring
  `provenance` in the structs, changes what the content files may contain,
  so it is planned for 0.5.0 (#65) rather than shipped in a patch.
- **The Iron Brawler fights sit close to their ceilings.** `dancer_rush` 85%,
  `weaver_gambit` 81% and `bell_race` 75% are each inside their band by less
  than a point at the 95% interval's upper end.

## [0.4.0] - 2026-10-25

M3. Content depth. The roster grew from three playable characters and four
foes, one of them a boss, to four playable characters and eight foes, two of
them bosses (#15, #16, #17), and from three encounters to seven, all authored
in `data/` alone. Every encounter declares the win rate it is supposed to
produce, and the harness now measures it over 300 seeds instead of twelve. All
eighteen skills are chosen by the AI in at least one encounter; `0.3.0`
shipped eleven, of which it could choose eight.

The content came last on purpose. The rules were fixed first: the AI scores
every option in one unit and pays for SP at what that SP would have bought
instead, and a turn returns a little SP to whoever took it, the first time SP
is renewable in this project (#9). Elemental resistances modify damage (#10),
the scorer weighs damage against the target's resistance and defence (#22,
#33), miss accounting was corrected (#8), and healing is credited to whoever
performed it (#11). The battle screen now shows what the log says: floating
numbers, status badges and a tempo panel (#18); CI plays every encounter
through the real bridge in headless Godot, and both boss fights were recorded
end to end with a clean console.

| Encounter | Win rate | Declared band | Median length |
| --- | --- | --- | --- |
| `matchup.thug_solo` | 100% | 85..100 | 3 turns |
| `matchup.assassin_ambush` | 58% | 45..90 | 23 turns |
| `matchup.dio_boss` | 60% | 35..75 | 56 turns |
| `matchup.dancer_rush` | 75% | 60..90 | 22 turns |
| `matchup.weaver_gambit` | 67% | 58..86 | 29 turns |
| `matchup.bell_race` | 66% | 48..80 | 19 turns |
| `matchup.diavolo_boss` | 38% | 25..55 | 79 turns |

**Every win rate published in `0.3.0` is void.** Three of the four rules-level
changes below touch `ai.rs`, `battle.rs` or `state.rs`, so the same seed no
longer produces the same battle. The numbers are not worse or better than the
old ones; they are not comparable to them. The table above is what this
release measures; the series that led to it is under *Changed*.

**Healing attribution (#11) is not one of those changes.** It adds a field, a
variant and a column, and draws no RNG. Every figure measured after step 2
survived it digit for digit, which is the evidence that it is a reporting change
and nothing more.

### Added

- **[docs/TRIAGE.md](docs/TRIAGE.md)**: how issues and defects are handled. The
  label taxonomy, four severity levels, and the distinction that matters most
  here: a defect is fixed in code and a balance finding is fixed in `data/`,
  and filing one as the other is the fastest route to a wrong fix. Because the
  simulation is deterministic, a reproduction is a seed plus a command sequence,
  so the reproduction standard is strict: meeting it costs nothing.
- **Issue forms** in `.github/ISSUE_TEMPLATE/`: a defect report that requires
  the seed, the encounter id and the version; a balance finding that requires
  the pasted harness output, the band it contradicts, and a prediction written
  before the proposed change is run; and a task form that requires a checkable
  finish line. Blank issues are disabled, and setup problems are routed to
  `DEVELOPMENT.md` rather than to the tracker.
- **`.github/pull_request_template.md`**: the local gate as a checklist, plus
  two questions CI cannot ask: whether the change touches `ai.rs`,
  `resolve.rs`, `battle.rs` or `rng.rs` and therefore voids every previously
  measured win rate, and whether a new encounter declares a band. PR #6 went up
  without a template and both of those nearly slipped.
- **The M3 plan** in [docs/ROADMAP.md](docs/ROADMAP.md): exit criteria, ordered
  work items with the reason for the order, a planned-changes-by-file table
  written before the work so it can be scored afterwards the way M2's was, and
  a risk register naming each expected failure by the symptom it will produce.
- **`tools/setup_labels.ps1`**: creates or updates the fourteen labels the issue
  forms and the triage rules refer to, idempotently and with `-WhatIf`, because
  a form that applies a label the repository does not have silently applies
  nothing.
- **A `rolls` column in the harness table**, next to `miss%`. A percentage on
  its own cannot tell an accurate attacker from one that never attacked: both
  print 0%. It is also the diagnostic for #9: a combatant whose rolls exceed
  its actions is using an area skill, which is exactly what the AI was believed
  never to do.
- **Per-skill action accounting** (`actions by skill` under every harness
  table). Win rates say who won; they cannot say what anyone did. Every action
  is now attributed to the skill that produced it, the shares are shares of that
  combatant's own turns, and the report raises an accounting defect if the
  attributed uses do not add up to the recorded actions. This shipped *before*
  the AI was changed, so the two runs on either side of the change are
  comparable action by action rather than only in outcome. It immediately
  disproved a prediction of its own: `skill.tempo_halt` was 8% of Jotaro's boss
  turns while being 71% of his SP, and a share of turns is not a share of SP.
- **SP recovery** (`state::SP_REGEN_PER_TURN`, `Combatant::recover_sp`). A
  combatant gets 4 SP back on its own turn, capped at the pool it started with.
  It is charged per turn rather than per tick, so the engine has exactly one
  notion of "a turn" (the same one status durations use), and a turn lost to
  stun still recovers, because the cost was paid in tempo either way. The amount
  is flat rather than a share of the pool, which is deliberately anti-boss: 4 is
  5% of Jotaro's 80 and 2% of Dio's 200.
- **`skill.emerald_splash`** (22 SP, all enemies, 105 psychic): Hierophant
  Green's own scatter attack, so Kakyoin has a second option that is his rather
  than borrowed.
- **Per-element resistance tables** on `CombatantDef` (#10). `data.rs` gains a
  `resist: HashMap<Element, i32>` field with `MAX_RESISTANCE = 100` and
  `MIN_RESISTANCE = -100`; `state::Combatant` mirrors it with `#[serde(default)]`
  and a `resistance(element)` accessor; `data/combatants.json` carries initial
  tables for four combatants; and the Python validator checks that every declared
  element is dealt by at least one skill and that every value falls within bounds.
- **`Event::StatusHealed { target, status, amount }`** (#11): regeneration and
  any future recovery that comes from a condition rather than from an actor.
  This is the exact mirror of `Event::StatusDamaged`, which was added in `0.1.0`
  for the same reason: a bleed tick logged as `Damaged` claimed a character
  attacked itself. Regen had the identical defect on the healing side and it had
  survived three releases unnoticed, because nothing was reading the actor.
- **`healing_done` on `CombatantStats`**, with `healing_done_per_battle()` and a
  `heal/b` column in the harness table beside `dealt/b`. The field is
  `#[serde(default)]` and appended last, so a report written by an older release
  still deserializes and reads zero, covered by an extended compatibility test.
- **`pc.polnareff`, `stand.silver_chariot`, `skill.riposte`** (#15): the fourth
  playable character, authored entirely in `data/` with no `src/` change.
  Effective `atk 94, def 80, spd 100, will 98` after the Stand bonus; speed sits
  under Jotaro's 102 so the party's action order is unchanged. `skill.riposte`:
  14 SP, one enemy, 90% accuracy, power 110 physical, plus `atk_down` 35 potency
  / 3 turns / 75% chance. `pc.polnareff` joins `matchup.dio_boss`.
- **`npc.blade_dancer`, `npc.hex_weaver`, `npc.requiem_bell`** (#16): three
  enemies, each varying one axis of design, with the Iron Brawler held constant
  as the second foe in every encounter so the three are comparable to each other
  and to `matchup.assassin_ambush`. Blade Dancer (620/60/92/38/**110**/50):
  `skill.flurry_cut`, 10 SP, power 105, `tempo_cost` 700. Hex Weaver
  (690/90/60/55/78/85): `skill.wither_hex`, 18 SP, `atk_down` 26 potency / 8
  turns / 85% chance, **the first skill in the game with no damage effect**.
  Requiem Bell (560/90/96/60/**40**/70): `skill.grave_toll`, 40 SP, power
  **240** psychic, `tempo_cost` **2000**, the largest power and the largest
  tempo cost of any skill shipped. Their encounters (`matchup.dancer_rush`,
  `matchup.weaver_gambit`, `matchup.bell_race`) ship measured at 300 seeds
  directly; there is no provisional twelve-seed reading for any of the three,
  because the seed list was already widened before #16 landed.
- **`npc.diavolo`, `skill.crimson_rage`, `skill.erase_time`** (#17): the
  second boss. Solo encounter, same four-person party as `matchup.dio_boss`:
  no new comparability boundary. Diavolo (3400/220/190/95/90/110):
  `skill.erase_time`, 50 SP, `tempo_lock` 8 ticks plus 150 physical damage,
  the first enemy skill to combine `tempo_lock` with damage in one effect
  list. `skill.crimson_rage` is free (0 SP) at power 130, the ceiling
  `validate_data.py` enforces for an unpriced skill; a draft at power 170
  tripped that check and was repriced, not exempted. `matchup.diavolo_boss`
  measures at 40%, band 25..55, the lowest declared band in the project so
  far. Kakyoin's low `def` makes him the first party member down in most
  battles (alive at battle's end in 8% of them, against 21-32% for the rest
  of the party); known and accepted, not a defect.

- **`tools/check.ps1` and `tools/check.sh`**: the local gate as one command,
  running every CI job except the markdown link check, and `-Fast`/`--fast`
  for the three checks that take seconds. All five CI failures recorded between
  late July and September 2026 were one of those three (the probe mirror in
  #29 and #33, `rustfmt` in #22 and on `feat/ai-scored-choice`, `typos` on
  `feat/more-enemies`), and none of them needed CI to catch it. The hand-written list in `DEVELOPMENT.md` had omitted
  `--mirror` and called `typos` optional, so "run the local checks" no longer
  meant "run what CI runs". The `typos` version CI pins is read from `ci.yml`
  and a mismatch is warned about, because PR #36 went red on a dictionary
  update alone.
- **`.githooks/pre-push`**, opt-in with `git config core.hooksPath .githooks`:
  runs the fast gate and refuses the push if it fails. `core.hooksPath`
  replaces `.git/hooks` wholesale, so the directory also carries the four Git
  LFS hooks; leaving them out would have broken LFS without an error.

- **A `godot` CI job and `tools/godot_smoke.py`**: the first automated check
  on the Godot layer. Godot 4.7.1 is downloaded at a pinned version and checked
  against its published SHA-512, the bridge is built and installed, `data/` is
  synced, the project imported, and every encounter in `data/matchups.json` is
  played to an outcome headless through the real bridge. The job fails on a
  non-zero exit, on a battle that never reports finishing, and on any `ERROR` or
  `WARNING` on the console. `tools/check.*` run the same script when `GODOT`
  points at a Godot binary. It does not see the screen; presentation still
  closes on a recorded playthrough.
- **Command-line arguments for the battle scene**, after `--`:
  `--encounter=<id>`, `--seed=<n>`, `--autoplay` and `--quit-on-end`. A seed
  can now be replayed on screen, which a defect report needs, and the smoke test
  is built from the same four flags rather than a separate test scene.
- **`.github/workflows/pr-guard.yml`**: fails a pull request into `main` that
  does not come from `development` of this repository, reported as the check
  `main accepts development only`. Rulesets cannot condition on a pull
  request's source branch, so "main only takes development" had been a habit,
  not a rule. It also runs on `edited`, because retargeting an open pull
  request is an edit. It has to be added to `protect-main`'s required checks to
  bind (`RELEASING.md` section 4).
- **The release workflow refuses a tag that is not on `main`.** Its `verify`
  job checks out the full history and requires the tagged commit to be an
  ancestor of `main` before anything is built. `RELEASING.md` always said to
  tag `main`, but nothing enforced it: a tag push is not a pull request, so
  neither branch ruleset applies to it. A dry run now also prints the release
  notes it would have published to the run's summary.

- **The battle screen shows what the log says** (#18). Floating numbers rise
  over a combatant's card for every hit, critical hit, heal, damage or
  recovery from a status, miss and resisted status, each built from that one
  event's own amount, so every number on screen is a number in the log.
  Status badges on each card show the active statuses with their remaining
  turns, and a `LOCK` badge while a combatant's tempo is frozen. The tempo
  panel replaces the one-line readout: a bar per combatant filling toward the
  threshold the scheduler acts at, ordered the way `Battle::ready_actor`
  breaks ties, with downed combatants kept and marked down so the panel no
  longer shrinks to one name late in a fight.
- **`BattleSession.constants()`** in the bridge: `{ ok, tempo_threshold }`.
  The tempo panel reads the threshold from the core instead of a `1000`
  copied into GDScript, which would have been a second definition of a rule.
  A library built before this method fails loudly with a rebuild message
  rather than drawing against a wrong number.
- **Recording a playthrough** with Godot's Movie Maker mode is documented in
  `DEVELOPMENT.md` section 3.3; `recordings/` and `*.avi` are gitignored.

### Changed

- **The AI scores actions instead of ranking damage** (#9). `ai::best_offensive`
  chose the highest-power affordable skill that dealt damage to an enemy, which
  made three skills unreachable by construction and made one dominant by
  accident. `score_action` now converts every effect into one unit (the damage
  a plain attack from this actor would deal), so a guard, a buff, a bleed and a
  tempo lock can be compared with a barrage without any of them being special
  cased. Healing is still handled by the support profile, not by the score.
- **SP is priced at its best other use** (#9, same file). A score that ignores
  cost spends a whole pool on the first expensive thing it can reach. Each
  candidate is now judged net of what the same SP would buy from the actor's own
  remaining options, so a skill has to beat not just the basic attack but the
  alternative that the SP is being taken away from. This is what makes Dio open
  with `tempo_halt` and fall back to knives once halting is no longer
  affordable, rather than emptying the pool on whichever came first.
- `stand.hierophant_green` now carries `skill.emerald_snare` and
  `skill.emerald_splash`. It previously reached `skill.blade_volley`, which is
  Dio's thrown steel and belongs to no version of Hierophant Green.
- `skill.blade_volley` 24 SP → 36 SP. At 24 it dominated every one of Dio's
  other options; at 40 it was priced out of the fight entirely and went unused
  across twelve boss battles, which traded a balance defect for dead content. 36
  is the only price at which Dio halts first at a full pool and throws knives
  once halting is unaffordable, and it is only reachable at all because the pool
  now refills past it.
- **Elemental resistances are applied in damage resolution** (#10).
  `resolve::compute_damage` now reads the target's resistance table: a positive
  value cuts damage by that percentage (floored at 1), a negative value amplifies
  it: `max(damage * (100 − resist) / 100, 1)`. Three unit tests cover the
  modifier, the immunity edge case, and element isolation. The initial tables
  in `data/combatants.json`: Jotaro (`temporal: 50`), Dio (`temporal: 50,
  psychic: 20`), Flame Assassin (`fire: 75`), Iron Brawler (`physical: 25,
  psychic: -25`). Street Thug carries no table, which is the intentional control:
  the `matchup.thug_solo` report must remain bit-identical.
- **`Event::Healed` gained an `actor` field** (#11). **This is a breaking change
  to the event wire format**, and the only one in this milestone. Anything
  matching exhaustively on `Event` must be recompiled, and anything reading the
  JSON stream sees a new key on `healed` and an unfamiliar `status_healed` kind.
  The Godot bridge survives the field addition because `battle_view.gd` reads
  every field by name rather than by position; it needed the *variant* handled,
  or every regeneration tick would have fallen to the catch-all and dumped raw
  JSON into the battle log.
- **A combatant is only reported as inert if it neither dealt damage nor healed**
  (#11). `MatchupReport::inert_combatants` tested `damage_dealt == 0`, which
  would have accused a dedicated healer of sitting out a fight it was carrying.
  The harness warning was reworded to match what the predicate actually selects.
- `README.md` now states `0.3.0` as released and `0.4.0` as in progress, and
  names the skills the AI can never choose, so every published win rate is read
  as measuring a subset of the content. Adds a contributing section and a link
  to the triage document. **That list is now two skills, not three:**
  `skill.tempo_halt` became Dio's opening move and `skill.blade_volley` became
  reachable once it was repriced.
- [docs/RELEASING.md](docs/RELEASING.md) records the two failures that occurred
  during the `0.3.0` release and were not caused by this repository: the
  advisory-db fetch aborting with a schannel error, and `git push` timing out on
  the LFS `locks/verify` endpoint. Both are retried, not worked around.
  Suppressing either one hides a real failure the next time it happens.
- [docs/TRIAGE.md](docs/TRIAGE.md) gained the label-creation procedure, an
  explanation of how each form field becomes issue text, and the `0.4.0`
  backlog as filed.
- **The seed list widened from twelve to 300 per encounter, in a commit that
  changed nothing else** (M3 step 4). Twelve seeds only resolve to the spacing
  between two adjacent possible readings (8.3 percentage points), and the
  actual sampling uncertainty at that size is close to ±14 points, roughly
  three times coarser than the figure this document previously reasoned from.
  At 300 seeds, `matchup.assassin_ambush` and `matchup.dio_boss` become the
  first two encounters in the project whose full confidence interval, not just
  their point estimate, lands inside the declared band.
- **`matchup.dio_boss` gained a fourth party member, `pc.polnareff`** (#15).
  This is content, not a rules change, but it moves the encounter on its own:
  47% → 68%, comparability boundary 6 in `docs/BALANCE-LOG.md`. Adding one
  combatant also changed the *enemy's* behaviour: Dio's `blade_volley` share
  rose from 3% to 46% of his actions once `affected_count` re-priced the area
  attack against a larger target field, and `tempo_halt` fell from 23% to 3%
  of his turns in response. Party composition is now documented as an input to
  enemy behaviour, not only to encounter difficulty.

Re-measured after all of the above (steps 1 through 3), twelve seeds per
encounter:

| Encounter | Win rate | Declared band | Before #9 | Before #10 | Before #11 |
| --- | --- | --- | --- | --- | --- |
| `matchup.thug_solo` | 100% | 85..100 | 100% | 100% | 100% |
| `matchup.assassin_ambush` | 50% | 45..90 | 67% | 67% | 50% |
| `matchup.dio_boss` | 42% | 35..75 | 50% | 42% | 42% |

The `matchup.thug_solo` control is **bit-identical** in every column before and
after resistances: no combatant in a three-turn fight carries a table, so the
report is a direct check that the schema change touched nothing it should not.

The ambush fell 67 → 50 when resistances landed. The Iron Brawler carries
`physical: 25` and `psychic: -25`, but the AI scorer does not read resistance
tables when pricing effects, so Kakyoin does not prefer psychic skills against
the Brawler's vulnerability and Jotaro does not discount his physical hits
against the Brawler's resistance. The band still holds at 50%. See
`docs/BALANCE-LOG.md` for the full entry and prediction scorecard.

Step 3 moved **nothing at all**: all three encounters, and every `dealt/b`,
`taken/b`, `sp/b`, `rolls`, `miss%` and `alive%` figure in all three tables, are
unchanged from the step-2 run. That was the stated pass condition, and it is the
reason #11 does not open a new comparability boundary.

The #9 figures in the "Before #10" column are coincidences of the same width,
not evidence that nothing changed: the ambush moved to 50% and back to 67% over
the four intermediate runs, and the boss passed through 8% and 0% before landing
at 42%. The thug fight is genuinely untouched, because it ends in three turns
and no SP budget binds in three turns.

**What the new column immediately showed.** In `matchup.dio_boss`, Josuke
restores **1044 HP per battle** while dealing 358; the healer's real output is
nearly three times its damage, and against 2740 HP of incoming damage per battle
it offsets 38% of everything the enemy does. Dio self-heals **183 per battle**
through `blood_drain`, sustain that was previously invisible and that inflates
its effective pool well past the 1520 printed on the sheet. Neither figure could
be derived from anything the harness printed before.

**Current state, all six encounters, 300 seeds**: the table above stops at
step 3 and twelve seeds; this is what `cargo run -p rpg-core --bin balance`
reports on `development` today, after the seed widening, `pc.polnareff`
joining `matchup.dio_boss`, and issue #16's three new encounters:

| Encounter | Win rate | Declared band |
| --- | --- | --- |
| `matchup.thug_solo` | 100% | 85..100 |
| `matchup.assassin_ambush` | 53% | 45..90 |
| `matchup.dio_boss` | 68% | 35..75 |
| `matchup.dancer_rush` | 70% | 60..90 |
| `matchup.weaver_gambit` | 77% | 58..86 |
| `matchup.bell_race` | 68% | 48..80 |

All six inside their declared band. Full per-combatant breakdowns and the
prediction scorecards for how each number was reached are in
`docs/BALANCE-LOG.md` and `docs/BALANCE-M3-ENEMIES.md`, not repeated here.
- **`score_action` weighs `Effect::Damage`/`Effect::Drain` by the target's
  resistance** (#22), matching what `compute_damage` has applied since #10.
  `Situation` carries the already-chosen hostile target's resistance table
  now; RNG draw order is unchanged (verified: `same_seed_produces_identical_logs`
  and the full band suite stayed green). `matchup.thug_solo` (no resistance
  data) came out bit-identical, as required. `matchup.assassin_ambush` 53% ->
  54%, `matchup.dio_boss` 69% -> 69% (aggregate unmoved, but Dio's `tempo_halt`
  share against temporal-resistant Jotaro dropped 3% -> 2%, the predicted
  direction). Three more encounters that share the Iron Brawler moved too and
  were checked, not assumed: `matchup.dancer_rush` 70% -> 77%,
  `matchup.weaver_gambit` 73% -> 69%, `matchup.bell_race` 68% -> 66%. All seven
  bands still hold. Full numbers in `docs/BALANCE-LOG.md`.
- **`score_action` weighs `Effect::Damage`/`Effect::Drain` by the target's
  `def` too, mirroring `compute_damage`'s full shape** (#33): `power * atk /
  100`, floored against `def / 2`, then `#22`'s resistance weighting. Also
  adds a cheap authoring warning in `validate_data.py` for a paid skill under
  100 power (Option 1); it already caught `skill.tempo_halt` alongside the
  issue's named `skill.emerald_snare`. The scorer fix alone broke three
  bands (`matchup.assassin_ambush`, `matchup.dancer_rush`,
  `matchup.weaver_gambit`) once `skill.guard_stance` (repriced in #29
  against a scorer that could not see defence) became disproportionately
  attractive against now-honestly-discounted damage skills.
  `npc.iron_brawler`'s `def` retuned 48 -> 15 by measurement to recover all
  three. `matchup.thug_solo` stayed bit-identical throughout. Full
  before/after numbers and the diagnosis in `docs/BALANCE-LOG.md`.

- **Dependabot targets `development`** (`target-branch` on both ecosystems).
  It had been opening pull requests against `main`, which only ever takes
  `development`: #48 proposed action bumps `development` already had, and #52
  started from a `godot` older than the one `development` pins. Two GitHub
  rules still apply and are written into the file and `RELEASING.md`: the
  configuration is read from the default branch only, and security updates
  always target the default branch. Making `development` the default branch is
  what fully closes the gap.
- **`src/game/data/` is no longer tracked.** Every document and both sync
  scripts already described it as generated and gitignored; it was neither.
  The committed copy dated from `0.1.0` (six combatants and eleven skills
  against `data/`'s twelve and eighteen), so the Godot project played content
  two milestones old while CI measured the current game. `tools/sync_data.*`
  is now the only way content reaches `res://data`. One transitional cost,
  verified on a scratch clone: until this reaches `main`, checking out `main`
  or any branch that still tracks the directory silently replaces the synced
  files with that branch's stale copy, and switching back deletes them. Run the
  sync script after any checkout that crosses that boundary.
- **The pull request template** points at the gate script instead of
  repeating a list, and asks for balance figures to move in the same PR as
  the change that moved them.

- **The battle scene plays a declared encounter.** `battle_view.gd` had its
  own hard-coded roster (Jotaro, Josuke and Kakyoin against Dio and the Flame
  Assassin), which matched no entry in `data/matchups.json` once Polnareff
  joined `matchup.dio_boss` in step 5, so nothing measured the fight a player
  saw. It now reads `matchups.json` (synced like the rest of `data/`) and
  defaults to `matchup.dio_boss`, four against two.
- **Setup and bridge failures in the scene are reported, not swallowed.** A
  missing content file names the sync script; an unknown encounter lists the
  known ones; a failed `step_with_ai` is no longer ignored. With
  `--quit-on-end` each exits with code 1. An event kind with no case pushes a
  warning, which turns the long-standing rule in the file's header into
  something CI enforces.
- **macOS joins the `core` and `bridge` CI matrices.** `release.yml` has
  shipped a macOS archive since `0.1.0`, and a release tag was the first time
  that platform was ever built.
- **Releases go through pull requests on both branches.** `protect-development`
  now refuses direct pushes as `protect-main` always did, so the version bump
  in `RELEASING.md` happens on `chore/release-X.Y.Z` and reaches `development`
  by pull request before `development` goes to `main`. Section 4 documents both
  rulesets and the default branch.
- **`RELEASING.md` merges `main` back before releasing, and tags `origin/main`
  without checking it out.** Every release reaches `main` as a merge commit
  that `development` never gets (three of them by this release), so the pull
  request from `development` into `main` is always behind its base, which
  `protect-main`'s up-to-date rule can hold, and *Update branch* would then
  push to `development`, which only takes pull requests. The release branch
  now merges `origin/main` first, which changes no file. Tagging `origin/main`
  directly avoids checking out a local `main` from before `src/game/data/` was
  untracked, which overwrites the synced content with the stale committed copy.
- **Release notes say what an archive is for.** The download section claimed
  each archive contained its checksums (they sit beside it) and said to drop
  the library into `src/game/bin/`, which leaves the project without `data/`.
  It now names the platforms (Apple Silicon only on macOS), says to copy
  `bin/` and `data/` into `src/game/` of the same tag, and how to clear macOS's
  quarantine flag from a library that is not notarised.
- **`docs/TRIAGE.md` no longer says the issue forms wait for `main`.** Forms
  are read from the default branch, which has been `development` since the
  change in `RELEASING.md` section 4, so they were already live.

- **`npc.diavolo` `hp` 3400 -> 3200, and `skill.restore` stays at 140** (#24).
  #33 had left `matchup.diavolo_boss` at 27% against a 25..55 band. Probes of
  ten single-number variants, with predictions written first (three of ten
  right), showed `restore` is the strongest lever on `dio_boss` (+40 potency
  puts it on its 75% ceiling), so the healer is kept and #24 closes as a
  measured decision. Of three Diavolo-only levers, `hp` is the one that also
  shortens the fight: 38% now, median 79 turns instead of 82, longest 106
  instead of 124. The other six encounters reproduce bit for bit. Dio's
  `blood_drain` was considered in the same entry and left alone: 60 HP per
  battle against 2052 taken. Full record in `docs/BALANCE-LOG.md`.

### Fixed

- **`miss%` was misses divided by actions** (#8). An accuracy roll happens once
  per target and an action once per skill use, so the two only agree for
  single-target skills. `CombatantStats` now counts `attack_rolls` and owns
  `miss_percent()`, so the binary can no longer invent its own definition of the
  column, and the report warns loudly if misses ever exceed rolls. No RNG draw
  changed in that commit, so it was verifiable against the `0.3.0` battles
  before the rules moved.

  **The old column was already wrong on shipped content, not merely at risk.**
  This fix was written as a defence against a future area skill, on the belief
  that the AI could not reach one. Reading `ai::best_offensive` disproved that:
  it filtered on affordability, hostility and non-zero power, and nothing else,
  so `skill.blade_volley` (power 110, `all_enemies`) was Kakyoin's highest
  scoring option and was chosen whenever he could pay for it. `0.3.0` therefore
  reported Kakyoin at 20% miss against a true 11% in `matchup.assassin_ambush`.
  The arithmetic closes exactly: eight misses over roughly forty actions reads
  as 20%, and the same eight misses over seventy-two accuracy rolls is 11%. The
  numerator never moved; only the denominator was wrong. Josuke moved the other
  way, to a figure *higher* than the old formula gave, because every `restore`
  was an action that made no roll and quietly inflated the old denominator.

- **Effects denominated in HP were compared against effects denominated in
  power** (#9). The first draft of the score compared a guard's prevented damage
  directly against a skill's power number, which are different units; a guard
  worth two hits scored as if it were worth a fifth of one. Both sides now pass
  through `as_power_units`, and `Situation` carries the actor's attack so the
  conversion is possible at all.

- **SP never came back** (#9). Nothing in the engine restored SP: a pool was a
  one-off budget for the whole battle. In a 52-turn boss fight that meant Jotaro
  spent 45 on one halt, 18 on one barrage, and then threw punches for forty
  turns, and it made the party 353 HP short of Dio's 1520 no matter how well it
  chose. Recovery closes that gap without touching a single stat: Jotaro's
  damage per battle went from 1132 to 1413 and the boss fight from 0% to 42%.

- **Regeneration was logged as a self-heal** (#11). `battle::tick_statuses`
  emitted `Event::Healed { target: carrier }` for a `Regen` tick, so the log
  claimed a character healed itself through an action it never took. This is the
  same defect as the `0.1.0` bleed fix, one release later and on the opposite
  sign, and it was only found because giving `Healed` an actor left the regen
  call site with no honest value to supply. It now emits `StatusHealed`, which
  names the condition and no actor at all. A regression test asserts both halves:
  that `StatusHealed` is present, and that no `Healed` event is emitted anywhere
  in a regeneration tick.

- **The README balance table and the M3 checklist were stale.** The README
  still showed six of seven encounters at their pre-#22/#33 figures, and the
  ROADMAP still listed #17 and #29 as open: the commit ticking them off sat on
  `docs/roadmap-m3-checklist`, which was never merged. Both now match a
  re-measurement at `7f958aa`, identical to the final table in `BALANCE-LOG.md`.

- **`sp/b` truncated while every column beside it rounded** (#25). The
  harness binary divided `sp_spent` by the battle count itself, against its own
  rule that it derives no statistics, and integer division biased the column
  low by up to one point. It now comes from `CombatantStats::sp_spent_per_battle`
  through the same half-up rounding as `dealt/b`, `taken/b` and `heal/b`. No
  win rate moves and no RNG is drawn; only some `sp/b` figures rise by one.

### Known limitations

Carried forward from `0.3.0` except where noted:

- **~~Two skills are still unreachable.~~ Resolved by #29, below.**
  `skill.guard_stance` at potency 60 and
  `skill.rage_focus` at potency 40 for 10 SP are both correctly declined: the
  score says they are worth less than hitting something, and two tests pin that
  conclusion at the numbers the game currently ships. This is now a content
  problem with a measurement behind it, not an AI defect, and M3's "zero
  unreachable skills" criterion is not met until those numbers change.
- **A tempo lock is still priced as a removal, not a deferral.** Locked tempo is
  delayed, not deleted, so the score overvalues `skill.tempo_halt` by however
  much of that tempo is eventually paid back. It mattered little when the skill
  was never used; Dio now uses it 44 times per batch.
- **Recovery is silent.** No event is emitted when SP returns, so a Godot HUD
  cannot show it yet. Adding a variant means touching every exhaustive match in
  the bridge, which is its own change.
- **Twelve seeds resolve to 8.3 percentage points.** One battle changing hands
  moves a reported figure by more than most of the changes in this milestone.
- **The harness plays the score, not a person.** It never sets up, never retreats
  and never saves SP for a phase change, so a reported win rate is a floor for a
  competent player rather than a forecast of their experience.
- **Healing taken is still not reported.** `heal/b` counts HP a combatant
  restored, and there is no matching column for HP a combatant received, so the
  party's damage taken still reads as if none of it was undone. The events now
  carry enough to compute it; nothing consumes them yet.
- **~~The AI is resistance-blind.~~ Resolved by #22, under *Changed*.**
  `score_action` prices `Effect::Damage` from
  its `power` field without consulting the target's resistance table, so the AI
  does not prefer psychic skills against the Iron Brawler's psychic vulnerability
  and does not avoid physical skills against its physical resistance. The measured
  consequence: `matchup.assassin_ambush` fell 67 → 50 after step 2; the band
  still holds. Tracked as a follow-up issue in milestone `0.4.0`.
- **The AI is also healing-blind in the same way.** `score_action` never sees
  `heal/b`; the support profile decides when to heal by its own rule, so Josuke's
  1044 HP per battle is a consequence of that rule rather than of any comparison
  against what the same SP would have bought as damage.
- **Two of the items above are amended, not corrected, by M3 step 4 and #16.**
  The seed list is 300, not twelve, so the 8.3-point figure no longer describes
  this project's instrument. The resistance-blindness finding is superseded by
  #33, which established that `score_action` is blind to the target's *defence*
  as well as to its resistance table, and that the defence-blindness is the more
  expensive of the two: a paid skill can deal less than the free basic attack
  while still being chosen on 99% of a character's turns. Both original bullets
  are left in place above rather than edited, so the numbers they were measured
  against stay attached to them.
- **Correction to the bullet below as first written: `skill.guard_stance` and
  `skill.rage_focus` are not blocked by `is_candidate`.** Both are
  `target: "self_only"`, which `is_candidate` allows. The real story is two
  separate problems. `skill.rage_focus` is not equipped by any combatant
  directly, but `npc.flame_assassin` reaches it through `stand.magicians_red`,
  the same blind spot this document already hit once for `pc.jotaro`
  (`rush_barrage`, `tempo_halt` via `stand.star_platinum`) and
  `pc.polnareff` (`riposte` via `stand.silver_chariot`), and missed again
  here before catching it. It had 0 recorded uses at the numbers it shipped
  with, same as `skill.guard_stance` below, for the same reason: too weak to
  beat what was already available. `skill.guard_stance` *is*
  equipped (`pc.jotaro`, `pc.josuke`) and does clear `is_candidate`, but its
  priced value can't beat the free `strike` under the numbers it ships with:
  `power_units = prevented * 100 / atk`, and with `potency 60, duration 2` the
  best case across every shipped encounter (2 enemies) comes to 63 for Jotaro
  and 73 for Josuke, against `strike`'s flat 100. It has 0 recorded uses
  across every balance run in this changelog. A pricing gap, not a candidacy
  one.
- **`is_candidate` still only admits `OneEnemy | AllEnemies | SelfOnly`, and a
  `one_ally` or `all_allies` skill can never fill an action slot at any
  price.** This is real, and it's what blocked `pc.polnareff`'s original
  debuffer concept, but it's a separate finding from the bullet above, not
  the explanation for it, since nothing shipped so far targets an ally (#29).
- **#29 resolved.** `is_candidate` now admits `OneAlly` and `AllAllies`;
  `resolved_target` already sent any non-hostile skill back to its caster, so
  no ally-selection logic had to be invented, and `Effect::Heal` stays priced
  at `WORTHLESS` regardless, so `skill.restore` is unaffected; healing is
  still the support triage's job alone. Four new tests cover the change.
  `skill.guard_stance` repriced from `potency 60, duration 2` to `duration 3`
  (potency unchanged): now clears `strike` in some fights, not others:
  194 uses in `matchup.weaver_gambit` (77% → 73%, still inside 58..86), single
  digits in `matchup.assassin_ambush` and `matchup.bell_race`, zero in the
  rest. `skill.rage_focus` assigned to `pc.polnareff` and repriced from
  `potency 40, duration 3` to `potency 35, duration 4`: `matchup.dio_boss`
  68% → 69% (inside 35..75), `matchup.diavolo_boss` 40% → 33% (inside
  25..55). `npc.flame_assassin`'s incidental access through
  `stand.magicians_red` picked it up too, 14 uses (1%) in
  `matchup.assassin_ambush`, no measurable effect on that encounter's 53%.
  All seven bands re-verified `ok` in the same run.
- **A paid skill can be strictly worse than the free attack it displaces, and
  nothing warns when it is.** `skill.riposte` at power 85 dealt 34 against the
  Iron Brawler where the free `strike` dealt 45, chosen on 99% of Polnareff's
  turns anyway. The same defect is already live in shipped content:
  `skill.emerald_snare` at power 75 deals 4 damage to Dio where Kakyoin's free
  `strike` deals 26, on 70% of his turns. Filed as #33 and deliberately not
  fixed in M3, because repricing `emerald_snare` would move
  `matchup.assassin_ambush`, the control for the entire content-addition step.
- **~~`matchup.diavolo_boss` sits two points above its band's floor~~**:
  27% against 25..55 after #33. **Resolved** by the `hp` change above: 38%.
- **`skill.guard_stance` is chosen often and costs the party.** Josuke spends
  47% of his turns on it against Dio and 59% against Diavolo; at duration 2,
  where it is almost never chosen, `dio_boss` rises from 60 to 70 and
  `diavolo_boss` from 27 to 33. The scorer overprices the damage a guard
  prevents. Not fixed here: it is a pricing question in `ai.rs` with a data
  workaround that moves four encounters.
- **`skill.emerald_snare` at power 75 still halves Kakyoin.** At power 100 his
  damage against Diavolo more than doubles and six encounters rise by seven to
  nine points. Deferred from #33 and again here, because it moves the M3
  control. Fixing either of these two raises `matchup.diavolo_boss` again,
  which will then need re-centring.
- **CI runs Godot headless, which is not the same as playing it.** The
  `godot` job proves every encounter loads and finishes with a clean console;
  it cannot tell whether the screen is right, which is why #18 closed on a
  recorded playthrough of both boss fights. It also retries the first
  `--import` once: on a project with no `.godot/` folder, Godot 4.7.1 with
  this extension aborts while shutting down after an otherwise complete
  import. The retry happens only when the extension was registered, and the
  second run must be clean.
- **Status badges are text.** `ATK+ 3`, `SPD- 2`, `BLEED 4` and so on, coloured
  by kind, until the project has art; the asset pipeline is still undecided.
- **HP and SP bars move once per action, not once per event.** They are drawn
  from the state snapshot after an action's events have played, while the
  floating numbers appear event by event, so a bar can lag its own number by a
  moment. Updating them per event would mean computing intermediate HP in
  GDScript, which the presentation rules forbid.
- **The tempo panel shows tempo, not a forecast.** It orders combatants by
  current tempo, which is exactly who acts next among those already at the
  threshold, but who reaches it first from below also depends on effective
  speed, and recomputing that here would duplicate `Combatant::spd`.

## [0.3.0] - 2026-07-29

M2. Balance stops being an opinion. Every encounter in the game now declares the
win rate it is supposed to produce, a headless harness measures whether it does,
and CI fails the build when it does not.

The measurement changed the content. Before the harness, two of three encounters
were outside the range their designer would have claimed for them: one was a
100% guaranteed win presented as a real fight, and the boss was won 92% of the
time. Both are now inside their declared bands, and the reasoning behind every
number that moved is in [docs/BALANCE-LOG.md](docs/BALANCE-LOG.md).

### Added

- **Headless batch simulator** (`rpg_core::sim`). `run_matchup` plays one
  encounter over a fixed seed list with both sides driven by the existing AI;
  `run_batch` runs every encounter in the file. No Godot, no rendering, no
  wall-clock access: the same seed produces the same battle on every machine.
- **`rpg_core::report`**: per-encounter win rate, median and min/max battle
  length, and per-combatant damage dealt, damage taken, SP spent, miss rate and
  survival rate. A report is the unit of evidence in this project; a
  playthrough is not.
- **`data/matchups.json`**: encounters as content, not as test fixtures. Each
  declares its party, its foes, twelve fixed seeds, a `min_percent..max_percent`
  win-rate band and a turn limit. The band is the design intent, written down
  where it can be checked.
- **`cargo run -p rpg-core --bin balance`**: the harness as a command. Prints a
  per-encounter breakdown, exits non-zero when any encounter leaves its band.
  Flags: `--only <id>`, `--json`, `--no-fail`, and `--combatants`/`--stands`/
  `--skills` to run against content outside `data/`.
- **`balance` CI job**, in the `ci` aggregate alongside format, clippy, tests
  and the audits. It runs the binary with no arguments, so the gate can only
  ever measure the content compiled into the crate.
- **`core/tests/balance_bounds.rs`**: the same assertion as a test, so a local
  `cargo test` catches a balance regression before a push does.
- **[docs/BALANCE-CURVE.md](docs/BALANCE-CURVE.md)**: the measured relationship
  between enemy output and win rate, swept in one run over five clones of the
  same enemy. The curve is flat up to a ratio of 0.65, bends between 0.65 and
  0.74, holds a plateau to 0.81, then falls to 8% by 0.99. Six of the seven
  changes in this milestone were sized against an interpolation that turned out
  to be wrong by 0.15; the sweep that replaced it cost a single run.
- **`tools/probe/`**: throwaway content used for that sweep, with a README
  stating plainly that it is not game content and cannot reach the game, the
  validator or the CI gate.
- The content validator now checks `data/matchups.json`: id namespacing and
  uniqueness, every combatant reference resolving, no combatant on both sides of
  a fight, duplicate seeds rejected, bands within 0..100 and correctly ordered,
  and warnings for a 0..100 band, a seed list too short to resolve a percentage,
  and any combatant that no encounter exercises.

### Changed

Seven changes, each measured before and after, each in its own commit, all
argued in [docs/BALANCE-LOG.md](docs/BALANCE-LOG.md):

- **Enemy targeting is no longer deterministic** (`FOCUS_FIRE_CHANCE = 55` in
  `ai.rs`). Unconditional lowest-HP focus fire meant Kakyoin was downed in 12 of
  12 boss battles and absorbed 63% of all enemy damage: a guaranteed casualty
  from turn one, decided before the fight started. Hostile actors now commit to
  the weakest target 55% of the time and pick at random otherwise. This is the
  only change in the milestone that touches the rules, and it is the one that
  every earlier finding turned out to be about.
- `skill.restore` heal power 230 -> 140. Healing returned 11.5 HP per SP and
  roughly 950 HP per battle from a character nobody was attacking. (Measured
  directly for the first time in `0.4.0`: 1044 HP per battle, so the estimate
  was low by 9%.)
- `npc.dio` atk 100 -> 130. With targeting fixed, the boss could not win: the
  party out-healed and out-lasted it 100% of the time.
- `npc.flame_assassin` hp 480 -> 640, so it stops dying below Kakyoin's HP pool
  and lives long enough to act.
- **New enemy `npc.iron_brawler` and new `stand.iron_hymn`**, replacing the
  300 HP thug in the ambush. That thug dealt 13 damage per battle; the encounter
  was not a fight, and no stat on a body that small could make it one.
- `npc.iron_brawler` atk 80 -> 105 -> 135, the last step taken from the curve
  sweep rather than predicted. It reproduced the swept report digit for digit.

Measured result of all of the above:

| Encounter | Win rate | Declared band |
| --- | --- | --- |
| `matchup.thug_solo` | 100% | 85..100 |
| `matchup.assassin_ambush` | 67% | 45..90 |
| `matchup.dio_boss` | 50% | 35..75 |

### Fixed

- `sim::tests::damage_is_attributed_to_both_sides_of_every_hit` asserted a
  hero could only be downed once across a whole seed list. The test had never
  been executed before it was pushed; the expectation was wrong, not the engine.
- The duplicate-seed guard in the matchup parser was a `seen` vector filtered by
  a predicate that could never return true, so it accepted duplicates silently.
  Replaced with a real membership test and a test that covers it.
- `balance-report.json` is ignored, so a local `--json` run cannot be committed
  by accident.

### Known limitations

Recorded so a win rate in this file is not read as more than it is:

- **Twelve seeds resolve to 8.3 percentage points.** 67% and 75% are not
  distinguishable results, and a win rate near a band edge is not decisively
  inside or outside it.
- **The harness plays worse than a person.** Auto-battle takes the
  highest-power affordable skill and never sets up, so a reported win rate is a
  floor for a competent player, not a forecast of their experience.
- **Five of eleven skills are unreachable.** `ai::best_offensive` filters on
  damage, so buffs, guards and area attacks are never chosen; Jotaro has never
  used `skill.guard_stance` in any recorded run. Every number here therefore
  measures a subset of the content.
- **Healing is not attributed.** `Event::Healed` carries a target and no source,
  so healing done has to be inferred from SP spent. (Fixed in `0.4.0`.)
- **`miss%` is inflated for area skills**, which count a miss per target and an
  action once.
- **A rules change resets the series.** RNG draw order is part of the rules, so
  after any edit to `ai.rs`, `resolve.rs` or `battle.rs` the same seed no longer
  reproduces the same battle, and numbers across that boundary are not
  comparable.
- **The ambush is still decided by one character.** Jotaro deals 76% of the
  party's damage and his survival rate tracks the encounter's win rate exactly
  across all five swept points. The band is closed; the roster imbalance behind
  it is not.
- **The Iron Brawler hits at an effective 157 against Dio's 160**, which is
  mechanically correct and fictionally awkward for a random-encounter enemy. The
  alternative was nerfing a skill shared with the boss fight.
- Elemental resistances are carried in events but not yet applied in damage.

## [0.2.0] - 2026-07-28

M1. The game is playable: one battle, start to finish, driven entirely by the
player. Verified by playing it in Godot 4.7.1 on Windows: commands and targets
chosen by hand, events animated in order, ending on a resolution screen with a
clean console. No CI job in this repository can make that claim, because none of
them run Godot.

### Added

- `BattleView` rebuilt around a real, procedurally-built UI: per-combatant
  HP/SP bars, a tempo gauge (sorted by each combatant's current `tempo`
  value, the same key `Battle::ready_actor` uses to pick who acts next), a
  command menu (Attack / known skills / Guard / Wait), and a target picker
  for single-target actions with a cancel path back to the command menu.
- Event animator queue in `battle_view.gd`: events are queued and played one
  at a time with a fixed delay, replacing the immediate `print` dump. The
  queue is re-entrant-safe, so a call arriving mid-drain appends instead of
  racing it.
- Real target selection, replacing the stub that always attacked the first
  living foe. Single-enemy and single-ally actions list every legal living
  target; multi-target and self-only skills submit immediately, since
  `rpg_core::resolve::resolve_targets` ignores the `target` field for those
  kinds.
- `status_damaged` now renders as its own log line, distinct from `damaged`;
  the meaningless `potency` field on binary statuses (stun) is no longer
  printed.
- Victory / defeat / stalemate resolution: the command and target menus are
  torn down and a result line is shown once `Phase::Finished` is reached.

### Fixed

- The Markdown link check no longer fails on a link that is not dead. It
  reported zero errors and two timeouts, both on the same cited URL
  (`prng.di.unimi.it`, the reference SplitMix64 source), and lychee exits
  non-zero on a timeout. That host is a single unfronted academic server;
  blocking a merge on its uptime measures nothing about this repository, so
  it joined `.lycheeignore` with the reason recorded inline. The citation
  itself stays in the prose.
- The temporary `.lycheeignore` entries for `v0.1.0` URLs were removed. They
  existed only because the release did not exist yet when they were written;
  those links now resolve and are checked for real.
- The Windows quickstart invoked the content sync script through `pwsh`,
  which is PowerShell 7 and is not present on a stock Windows install. The
  script has always been 5.1 compatible, so the documented command was the
  only obstacle. The step numbering was also corrected: the `Copy-Item` line
  is relative to the repository root, and running it from `src/` looks for
  `src/src/`.

### Known limitations

- Combat is one-sided against the player. The first real playthrough ended in
  defeat with the boss on 389 of 1520 HP and three of five combatants downed.
  One battle is an anecdote, not a measurement, which is precisely why M2
  exists: no balance claim in this repository is evidence-based until the
  harness reports win rates over thousands of seeded runs.
- The event log is the only feedback channel. Damage does not appear on the
  combatants themselves, so the fight is read by scrolling text.
- The tempo gauge shows each combatant's current `tempo` value sorted the way
  the scheduler ranks them; it is not a forecast of the next several turns.
  A real forecast would need effective, status-modified speed exposed from
  the core, which does not happen yet.
- Elemental resistances are still carried in events but not applied in damage.
- SP is still not a binding constraint for most combatants.

## [0.1.0] - 2026-07-28

First fixation. The simulation is complete and tested; the presentation layer is
a runnable stub, not a game.

### Added

- **`rpg-core`**: deterministic, engine-free turn-based battle simulation.
  - Tempo (ATB) scheduler with integer accumulation and deterministic
    tie-breaking.
  - `tempo_lock` primitive for tempo-denial abilities, with no special case in
    the scheduler.
  - Command to event pipeline: validation precedes mutation, and a rejected
    command does not consume the turn.
  - SplitMix64 RNG stored inside `BattleState`; no floats, no globals, no clock
    access, so a seed plus a command sequence fully determines the event log.
  - Data-driven content: skills, stands and combatants loaded from `data/*.json`
    with reference validation at load time.
  - Three AI profiles (aggressive, support, trickster) drawing from the battle
    RNG, so unattended battles stay replayable.
- **`rpg-bridge`**: GDExtension boundary exposing five methods that exchange JSON
  strings only, so a schema mismatch produces a parse error rather than
  undefined behaviour.
- **Godot 4 project**: `BattleView` scene and script that drive the simulation
  and animate its events without recomputing any outcome.
- **Content**: 11 skills, 5 stands, 6 combatants, plus a stdlib-only Python
  validator that checks types, enums, cross-references and balance smells.
- **Documentation**: architecture, engine decision record (ADR-0001), roadmap,
  Windows development guide, release process, data provenance policy.
- **CI/CD**: rustfmt, clippy with `-D warnings`, tests and doc builds on Linux
  and Windows, content validation, `cargo-deny` supply-chain audit, spellcheck,
  Markdown link check, Dependabot, and tag-triggered releases producing
  per-platform archives with checksums.
- `rpg_core::json_compat` with five unit tests, including a guard assertion
  that an un-normalized Godot-style payload must fail; without it the test
  would pass even if the normalizer were deleted.
- Regression test asserting both halves of the damage-over-time fix: the
  presence of `status_damaged` and the absence of any self-attributed
  `Damaged`.
- Windows setup guidance covering the failures met in practice: PowerShell
  versus `cmd.exe`, `where` shadowed by `Where-Object`, and archives that
  extract into a subdirectory named after the archive.

### Fixed

These are defects found and corrected before the first tag existed. They are
recorded rather than squashed away, because the reasoning is the useful part.

- **GDExtension no longer fails to compile.** `GString` implements
  `From<&str>` and `From<&String>` but not `From<String>`, because the
  conversion copies into Godot-managed memory. Every conversion now goes
  through a single `json_to_gstring` helper.
- **Content authored in GDScript is accepted again.** Godot's JSON has no
  integer type, so numbers round-tripped through `JSON.parse_string` and
  `JSON.stringify` arrive as `95.0` where the schema declares `i32`.
  `rpg_core::json_compat` normalizes integral floats at the FFI boundary,
  leaving the simulation's integer-only schema intact.
- **`compatibility_minimum` now states the truth.** It claimed 4.2 while
  `godot` 0.5.3 compiles against the Godot 4.6 API. Lowering that number
  never widened support; it only postponed the failure from a clear version
  rejection to a missing-symbol crash. Verified against the engine's own
  startup line: `API v4.6.stable.official, runtime v4.7.1.stable.official`.
- **Damage over time is attributed to the status, not to its victim.** A bleed
  tick was logged as `Damaged { actor, target }` with both fields set to the
  victim and the element hard-coded to `physical`, so the log claimed a
  character attacked itself with a blow it never made. It now emits
  `status_damaged { target, status, amount }`, with no attacker, no element
  and no crit, none of which exist for a condition. `Damaged` consequently
  means exactly one thing, which an animator can rely on. (The mirror defect
  on the healing side survived until `0.4.0`; see #11.)
- Removed a needless `mut` in `Database::skills_for` that would have failed
  CI, where warnings are errors.
- **CI no longer denies warnings across the dependency tree.** A
  workflow-level `RUSTFLAGS: -D warnings` applies to every crate cargo
  compiles, so a single warning from `gdext`, `glam`, `venial` or `syn` failed
  the Linux and Windows builds on commits that touched none of them. Denying
  warnings is a policy for code we own, so it is passed to clippy per job.
- **The supply-chain audit distinguishes wildcards by origin.** `cargo-deny`
  rejected `rpg-core = { path = "../core" }` as a wildcard dependency. A path
  dependency carries no version requirement by construction, but it can only
  ever resolve to a directory in this repository. Wildcards remain denied for
  registry crates, where they really do accept any future release.
- **The link checker actually checks links.** It was invoked with
  `--exclude-mail`, removed in lychee 0.24 in favour of `--include-mail`,
  which already defaults to false. The unknown argument aborted the run before
  a single link was fetched, producing a failure that looked like a dead link.
- Corrected a misspelling in `battle_view.gd` reported by the spellchecker,
  and moved every workflow to `actions/checkout@v5`, which clears the Node.js
  20 deprecation warning.

### Known limitations

- No gameplay UI yet; `battle_view.gd` auto-selects a basic attack so the loop
  can be run end to end. A battle driven by that stub is not evidence about
  balance: the party never uses a skill, never heals, and never retargets, and
  it always attacks the first living foe, so a second enemy is never touched.
- SP is not yet a meaningful constraint. In recorded runs the strongest foe
  spent 176 SP across eight uses of one skill without ever running dry.
- Elemental resistances are carried in events but not yet applied in damage.
- Combat numbers are unbalanced; only determinism and termination are tested.
- Seeds must stay below 2^53 when a battle is created from GDScript. Godot
  represents every JSON number as a 64-bit float, whose mantissa is 53 bits,
  so a larger seed would be silently rounded and the fight would not replay.
  `Time.get_unix_time_from_system()` is far below that ceiling; a full-range
  `u64` seed would have to cross the boundary as a string.

[Unreleased]: https://github.com/ZinniXX004/Yet-to-be-JoJo-s-RPG-Game-/compare/v0.6.0...HEAD
[0.7.0-rc.1]: https://github.com/ZinniXX004/Yet-to-be-JoJo-s-RPG-Game-/compare/v0.6.0...v0.7.0-rc.1
[0.6.0]: https://github.com/ZinniXX004/Yet-to-be-JoJo-s-RPG-Game-/compare/v0.5.0...v0.6.0
[0.5.0]: https://github.com/ZinniXX004/Yet-to-be-JoJo-s-RPG-Game-/compare/v0.4.1...v0.5.0
[0.4.1]: https://github.com/ZinniXX004/Yet-to-be-JoJo-s-RPG-Game-/compare/v0.4.0...v0.4.1
[0.4.0]: https://github.com/ZinniXX004/Yet-to-be-JoJo-s-RPG-Game-/compare/v0.3.0...v0.4.0
[0.3.0]: https://github.com/ZinniXX004/Yet-to-be-JoJo-s-RPG-Game-/compare/v0.2.0...v0.3.0
[0.2.0]: https://github.com/ZinniXX004/Yet-to-be-JoJo-s-RPG-Game-/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/ZinniXX004/Yet-to-be-JoJo-s-RPG-Game-/releases/tag/v0.1.0
