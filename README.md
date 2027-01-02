<div align="center">

# Yet-to-be JoJo's RPG

[![CI](https://github.com/ZinniXX004/Yet-to-be-JoJo-s-RPG-Game-/actions/workflows/ci.yml/badge.svg)](https://github.com/ZinniXX004/Yet-to-be-JoJo-s-RPG-Game-/actions/workflows/ci.yml)
[![Latest release](https://img.shields.io/github/v/release/ZinniXX004/Yet-to-be-JoJo-s-RPG-Game-?display_name=tag&sort=semver&logo=github)](https://github.com/ZinniXX004/Yet-to-be-JoJo-s-RPG-Game-/releases)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![Godot](https://img.shields.io/badge/Godot-4.7-478CBF?logo=godotengine&logoColor=white)](https://godotengine.org)

</div>

A turn-based RPG inspired by *JoJo's Bizarre Adventure*. You lead a party of up
to four through seven battles, two of them against bosses. Speed decides who acts
next. Every action costs time, and most skills also cost SP.

The rules are a Rust library that knows nothing about the engine. Godot shows
what the library decided and computes nothing itself. The same seed and the same
commands always replay the same battle.

<div align="center">
  <img src="docs/assets/battle-dio-boss.png" width="88%" alt="The battle screen in the middle of a boss fight. Jotaro has just hit Dio for 196 damage. The other three of his party are frozen, with their panels in negative, and the second foe is down. The turn order is at the top and the battle log below">
</div>

Half a minute from two boss fights, with sound. Jotaro stops time, Dio answers with a stop of
his own, and Diavolo erases a moment altogether:

https://github.com/user-attachments/assets/168c8ba5-a720-4555-9063-6def0fa5b08f

## How to play

**[Play it in your browser](https://zinnixx004.github.io/Yet-to-be-JoJo-s-RPG-Game-/)**,
on a computer or a phone. It is a download of 14 MB.

To install it, get the
[latest release](https://github.com/ZinniXX004/Yet-to-be-JoJo-s-RPG-Game-/releases/latest).
On Windows, run the installer, or extract all of the archive and start `jojo-rpg.exe`. On
Linux, extract the archive and start `./jojo-rpg.x86_64`. The builds are not signed, so
Windows may ask first: choose *More info*, then *Run anyway*. On a Mac, play the page, or
from `1.0.0` on start the app in the macOS archive. macOS blocks it once: allow it in
*System Settings*, under *Privacy & Security*.

Choose Play, then a battle. On your turn, choose a command, then a target.

| Input | What it does |
| --- | --- |
| Arrow keys | Move through a menu |
| Enter | Confirm, or end a scene early |
| Esc | Go back, or open the settings in a battle |
| S | Settings: sound, contrast, motion, battle speed, full screen, and a way out of a battle |
| M | All sound off and on |
| Mouse or finger | Everything the keyboard does. The first tap on a command only shows what it does |

## How the code is split

| Path | What it holds |
| --- | --- |
| [`src/core`](src/core) | Every rule: turn order, damage, statuses, the AI and the seeded random numbers |
| [`src/bridge`](src/bridge) | The link between Rust and Godot. JSON goes in and out, and it holds no rules |
| [`src/game`](src/game) | The Godot project: screens, input and animation |
| [`data`](data) | Skills, Stands, combatants and encounters as JSON. A new skill needs no code, and [CONTENT.md](docs/CONTENT.md) explains every key |

[ARCHITECTURE.md](docs/ARCHITECTURE.md) explains the layers, and
[ENGINE-DECISION.md](docs/ENGINE-DECISION.md) says why Godot and Rust.

## Balance

Every encounter declares the win rate it should produce. A test harness plays
each one over 300 fixed seeds with the AI on both sides, and CI fails when a
result leaves its band.

| Encounter | Win rate | Declared band | Median length |
| --- | --- | --- | --- |
| `matchup.thug_solo` | 100% | 85..100 | 3 turns |
| `matchup.assassin_ambush` | 59% | 45..90 | 19 turns |
| `matchup.dio_boss` | 44% | 35..75 | 51 turns |
| `matchup.dancer_rush` | 77% | 60..90 | 19 turns |
| `matchup.weaver_gambit` | 85% | 58..86 | 23 turns |
| `matchup.bell_race` | 73% | 48..80 | 15 turns |
| `matchup.diavolo_boss` | 38% | 25..55 | 69 turns |

The seeds are fixed, so this prints the same table on any machine:

```sh
cd src
cargo run -q -p rpg-core --bin balance
```

The AI never plans ahead, so read a win rate as a floor for a competent player. A
casual one wins about one boss fight in five, and gets a tip after each defeat. The
[balance log](docs/BALANCE-LOG.md) has the prediction and the result of each change,
including the wrong predictions, and what every skill is worth.

## How to build it

You need Rust, Godot 4.7, Git LFS and, on Windows, the MSVC Build Tools.
[DEVELOPMENT.md](docs/DEVELOPMENT.md) has versions, install links, the
[Linux and macOS commands](docs/DEVELOPMENT.md#3-building-the-gdextension) and
[troubleshooting](docs/DEVELOPMENT.md#5-troubleshooting).

On Windows, in PowerShell:

```powershell
git lfs install
git clone https://github.com/ZinniXX004/Yet-to-be-JoJo-s-RPG-Game-.git
cd Yet-to-be-JoJo-s-RPG-Game-\src
cargo build -p rpg-bridge
cd ..
New-Item -ItemType Directory -Force -Path src\game\bin | Out-Null
Copy-Item src\target\debug\rpg_bridge.dll src\game\bin\ -Force
powershell -ExecutionPolicy Bypass -File tools\sync_data.ps1
```

Then open `src/game/project.godot` in Godot and press F5.

## More

- [Roadmap](docs/ROADMAP.md) and [changelog](CHANGELOG.md)
- [All documentation](docs/README.md)
- [Contributing](CONTRIBUTING.md), and [what a report needs](docs/TRIAGE.md)
- [Reporting a vulnerability](SECURITY.md), privately and not as an issue

## Licence and IP notice

The code is [MIT](LICENSE) licensed. The [game fonts](src/game/fonts) are under the
SIL Open Font License 1.1, and the [sounds and music](src/game/audio/SOURCES.md) are
CC0.

This is an unaffiliated, non-commercial fan project. Some character and ability
names reference *JoJo's Bizarre Adventure* by Hirohiko Araki (Shueisha). No
official assets are included, and no rule depends on a character, so replacing
`data/*.json` gives an original game. See the
[full notice](docs/DATA-SOURCES.md#4-intellectual-property-notice).
