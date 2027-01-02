# Development Setup (Windows-first)

Written against the exact environment this project is developed on:

```text
Windows 10.0.26200
rustc 1.94.1 (e408947bf 2026-03-25)
cargo 1.94.1 (29ea6fb6a 2026-03-24)
Godot 4.7.1.stable.official
```

Linux and macOS work too; where a command differs, both forms are given.

Every PowerShell block below is PowerShell, not `cmd.exe`. Cmdlets such as
`New-Item`, `Copy-Item` and the call operator `&` do not exist in `cmd.exe`; if
your prompt reads `C:\...>` instead of `PS C:\...>`, run `powershell` first.

Windows PowerShell 5.1, the version that ships with Windows, is enough for
everything here. PowerShell 7 (`pwsh`) is never required, and no command in this
document assumes it.

---

## 1. Requirements

### 1.1 Mandatory

| Component | Version | Why it is required | Where |
| --- | --- | --- | --- |
| Rust toolchain | **1.94.1** (pinned) | Simulation and GDExtension library. `godot` 0.5 sets the floor at 1.94.0 | [rustup.rs](https://rustup.rs) |
| MSVC Build Tools | 2022, workload *Desktop development with C++* | Rust on Windows uses `link.exe`. Without it, every build fails at link time | [Visual Studio downloads](https://visualstudio.microsoft.com/downloads/) |
| Godot | **4.7** (tested on 4.7.1), standard build (not .NET) | Runs the project and the GDExtension. `project.godot` declares the 4.7 feature, and CI tests 4.7.1 only. godot-rust compiles against the Godot 4.6 API, so 4.6 is the floor of the extension (`compatibility_minimum`), not of the project. The .NET build is unnecessary here and only adds weight | [godotengine.org/download](https://godotengine.org/download) |
| Python | 3.11+ | Content validator in CI and locally | [python.org](https://www.python.org/downloads/) |
| Git | any recent | Version control | [git-scm.com](https://git-scm.com/downloads) |
| Git LFS | any recent | `.gitattributes` routes binary assets to LFS. **Install before your first asset commit** | [git-lfs.com](https://git-lfs.com) |

The toolchain version is not a suggestion: [`rust-toolchain.toml`](../rust-toolchain.toml)
pins it, and rustup will install and use 1.94.1 automatically for any cargo
command run inside the repository.

Godot is **not** installed into this repository. It is a self-contained external
editor; extract it anywhere (`C:\Tools\Godot` is a reasonable choice) and never
commit the executable. The only things that enter the project tree are the built
library and the synced content, both gitignored.

### 1.2 Optional but recommended

| Tool | Install | What it buys you |
| --- | --- | --- |
| `cargo-watch` | `cargo install cargo-watch --locked` | Recompile on save; pair it with Godot's GDExtension hot reload |
| `cargo-deny` | `cargo install cargo-deny --locked` | Run the CI supply-chain audit locally before pushing |
| `typos-cli` | `cargo +stable install typos-cli --version <pin> --locked` | Same spellcheck CI runs; required by `tools/check.*`. `<pin>` is the version after `crate-ci/typos@v` in `ci.yml`; section 4 says why `+stable` |
| `cargo-edit` | `cargo install cargo-edit --locked` | `cargo set-version` for release bumps. It rewrites `src/Cargo.toml` and `Cargo.lock` together, which hand-editing does not |
| LLVM/clang | [LLVM releases on GitHub](https://github.com/llvm/llvm-project/releases) | Only needed if you switch godot-rust to `api-custom`; the default prebuilt bindings do not need it |
| VS Code + `rust-analyzer` + `godot-tools` | Marketplace | Editor integration; `.editorconfig` is already in the repo |

### 1.3 Rust dependencies

The whole tree is intentionally small. A short dependency list is a feature: it
keeps builds fast, audits meaningful, and the code honest about what it actually
needs.

| Crate | Version | Used by | Purpose |
| --- | --- | --- | --- |
| `serde` | `1` (feature `derive`) | `rpg-core` | Serialise state, content and events |
| `serde_json` | `1` | `rpg-core`, `rpg-bridge` | JSON at the content and FFI boundaries |
| `godot` | exact pin in `src/bridge/Cargo.toml` | `rpg-bridge` | Godot 4 GDExtension bindings ([gdext](https://github.com/godot-rust/gdext)) |

`rpg-core` has **zero engine dependencies** and builds and tests without Godot
installed. That is enforced by the CI job that compiles and tests it alone.

`godot` is pinned with `=` because godot-rust is pre-1.0 and ships breaking
changes in minor versions. Its licence is MPL-2.0, which is why `src/deny.toml`
allows MPL-2.0 explicitly.

Python tooling has **no** third-party dependencies
(`src/data-pipeline/requirements.txt` is intentionally empty).

---

## 2. First-time setup

Run each block from the repository root. PowerShell is assumed on Windows.

```powershell
# 1. Toolchain sanity check. rustup switches to the pinned 1.94.1 automatically.
rustc -V
cargo -V

# 2. Enable LFS, then clone. The other way round, assets can arrive as small text files.
git lfs install
git clone https://github.com/ZinniXX004/Yet-to-be-JoJo-s-RPG-Game-.git
cd Yet-to-be-JoJo-s-RPG-Game-
git checkout development

# 3. Build and test the simulation. This must pass before anything else matters.
cd src
cargo test -p rpg-core --all-targets
cd ..

# 4. Validate the content data.
python src/data-pipeline/validate_data.py
```

Expected result: tests green, validator exits 0. If step 3 fails, stop. The
Godot layer is meaningless if the simulation is broken.

### 2.1 Making `godot` callable

Optional, but every command below reads better for it:

```powershell
if (-not (Test-Path $PROFILE)) { New-Item -ItemType File -Path $PROFILE -Force | Out-Null }
Add-Content $PROFILE 'Set-Alias godot "C:\Tools\Godot\Godot_v4.7.1-stable_win64.exe"'
. $PROFILE
godot --version
```

Adjust the path to your own extraction directory. If the alias reports
`is not recognized`, the path is wrong, most often because the archive was
extracted into a subdirectory named after the archive itself. Verify with:

```powershell
Get-ChildItem -Recurse C:\Tools\Godot\*.exe
```

The `..._console.exe` variant beside it is the one to use from a terminal: it
keeps `print()` output and errors in the console instead of discarding them.

Run `Add-Content` once. Appending the same alias on every session leaves
duplicate lines in `$PROFILE`; they are harmless but make the file lie about
what it configures.

---

## 3. Building the GDExtension

Cargo commands run from `src\`. The copy and sync commands run from the
**repository root**, because their paths start with `src\`. Mixing the two is
the most common way to lose ten minutes here, so the directory change is its own
step rather than a comment.

```powershell
# 1. Build the cdylib (from src\).
cd src
cargo build -p rpg-bridge

# 2. Back to the repository root before anything that says src\.
cd ..

# 3. Copy the library where rpg.gdextension expects it.
New-Item -ItemType Directory -Force -Path src\game\bin | Out-Null
Copy-Item src\target\debug\rpg_bridge.dll src\game\bin\ -Force

# 4. Copy content into res:// (Godot cannot read outside the project directory).
.\tools\sync_data.ps1
```

If step 3 reports
`Cannot find path '...\src\src\target\debug\rpg_bridge.dll'`, you skipped step 2:
the shell is still inside `src\`, so `src\target\...` resolved one level too
deep. `cd ..` and retry; nothing is broken.

The sync script targets Windows PowerShell 5.1, so `pwsh` is not needed. If your
execution policy blocks it, run
`powershell -ExecutionPolicy Bypass -File tools\sync_data.ps1`, which affects
that one process only and changes no machine-wide setting.

The copy step is not optional bookkeeping. Godot loads the library from
`res://bin/`, never from `target/`, so skipping it means testing the previous
build and wondering why a fix had no effect.

Linux/macOS equivalent:

```sh
cd src && cargo build -p rpg-bridge && cd ..
mkdir -p src/game/bin
cp src/target/debug/librpg_bridge.* src/game/bin/
sh tools/sync_data.sh
```

Then open the project and run the main scene:

```powershell
godot --path src\game --editor          # editor
& "C:\Tools\Godot\Godot_v4.7.1-stable_win64_console.exe" --path src\game   # run headless-ish
```

A correct load prints, before any scene runs:

```text
Initialize godot-rust (API v4.6.stable.official, runtime v4.7.1.stable.official, safeguards strict)
```

`src/game/bin/` and `src/game/data/` are gitignored: they are build output, not
source.

### 3.1 Choosing the encounter and the seed

The game opens on a main menu. Play leads to a list of every encounter in
`data/matchups.json`, so the screen and the balance harness fight the same
battles. After a result, "Fight again" starts the encounter with a new seed, "Watch
it again" shows the same battle once more, and "Back to the list" (or Esc) returns to
the list.

Any argument after a lone `--` skips both and starts a battle at once,
`matchup.dio_boss` unless told otherwise. The arguments apply to that first
battle only (CMD shown; PowerShell needs `&` before the quoted path):

```bat
"C:\Tools\Godot\Godot_v4.7.1-stable_win64_console.exe" --path src\game -- --encounter=matchup.diavolo_boss --seed=7
"C:\Tools\Godot\Godot_v4.7.1-stable_win64_console.exe" --path src\game -- --encounter=matchup.thug_solo --autoplay
```

| Argument | Effect |
| --- | --- |
| `--encounter=<id>` | Any `id` from `data/matchups.json`. An unknown id lists the known ones |
| `--seed=<n>` | 0 to 2^53 - 1. The same encounter and seed replay the same battle. Without it the seed comes from the clock and is printed in the first log line, which is what a defect report needs ([TRIAGE.md](TRIAGE.md)) |
| `--autoplay` | The AI plays the party as well as the foes |
| `--replay=<file>` | Plays a recorded battle; give the whole path. It fails when the battle goes another way than recorded, which it does as soon as a rule or a number differs |
| `--quit-on-end` | Exit when the battle ends: 0 for any outcome, 1 if it could not be set up or advanced |

The game records every battle a person plays, and keeps the last one in
`last_battle.json`. On Windows it is in
`%APPDATA%\Godot\app_userdata\Yet-to-be JoJo's RPG`, on Linux in
`~/.local/share/godot/app_userdata/Yet-to-be JoJo's RPG`, and on macOS in
`~/Library/Application Support/Godot/app_userdata/Yet-to-be JoJo's RPG`. The page does
not write it.

### 3.2 Headless smoke test

```bat
py -3 tools\godot_smoke.py --godot "C:\Tools\Godot\Godot_v4.7.1-stable_win64_console.exe"
```

(`python` instead of `py -3` works too, when it is a real Python and not the
Microsoft Store stub.) It builds `rpg-bridge`, copies it into `src/game/bin`,
syncs `data/`, imports the project, then autoplays one battle per encounter and plays
one from a recording.
Last, `src/game/tests/keyboard_run.gd` goes through the main menu, changes every
setting with keys and with the mouse, leaves a battle in the middle of a scene, and plays
every encounter from the list to its result and back with simulated keys only. A headless battle skips the
moments of [DESIGN.md](DESIGN.md#moments), so that run plays one battle with them on. It also
draws each of them at nine points of its way, and HP bars far thinner than a pixel, because
Godot reports a shape that is too small to fill as an error.
It fails on an audio file without an entry in `src/game/audio/SOURCES.md`, a
non-zero exit, a battle that never reaches an outcome, or any
`ERROR` or `WARNING` on the Godot console, and an event kind
`battle_view.gd` has no case for is pushed as a warning. This is the `godot`
CI job. `tools/check.*` run it as well when `GODOT` points at a Godot binary. Set that
once, and every terminal opened afterwards knows it:

```bat
setx GODOT C:\Tools\Godot\Godot_v4.7.1-stable_win64_console.exe
```

Use the `_console.exe` build, or let the script find it next to the windowed
one: the windowed build may write nothing to a pipe, and the script reads the
output. Close the Godot editor first; Windows will not replace a DLL that is
loaded. The test says nothing about how the screen looks or answers the mouse, and
a headless run plays no sound; those still take a playthrough.

One behaviour it works around, stated so it is not mistaken for flakiness: the
first `--import` of a project with no `.godot/` folder can abort while shutting
down, after the import has finished, when the GDExtension is present (seen
on Linux). The script retries once,
only when the extension was registered, and the second run has to exit cleanly.

### 3.3 Recording a playthrough

Godot's Movie Maker mode writes every rendered frame to a file at a fixed frame
rate, so a battle can be recorded without screen-capture software and replayed
exactly from its seed. An `.avi` file is Motion JPEG; a `.png` path writes one
numbered image per frame instead.

```bat
mkdir recordings
"C:\Tools\Godot\Godot_v4.7.1-stable_win64_console.exe" --path src\game --write-movie "%CD%\recordings\dio_boss_seed7.avi" --fixed-fps 10 -- --encounter=matchup.dio_boss --seed=7 > recordings\dio_boss_seed7.log 2>&1
findstr /C:"ERROR" /C:"WARNING" recordings\dio_boss_seed7.log
```

**The movie path has to be absolute.** `--path` makes Godot resolve relative
paths from the project folder, so `recordings\dio_boss_seed7.avi` means
`src\game\recordings\dio_boss_seed7.avi`, which does not exist. Movie Maker
then cannot open its file, logs `ERR_CANT_OPEN` once and `ERR_UNCONFIGURED`
for every frame after it, and the game itself plays on as if nothing were
wrong: the first recording for #18 produced 34 000 such lines and no video.
`%CD%` expands to the current folder in CMD; in PowerShell write
`"$PWD\recordings\dio_boss_seed7.avi"`. The console redirect is not affected,
because the shell opens that file before Godot starts.

Play it by hand as usual; the recording runs alongside. Add `--autoplay
--quit-on-end` after the `--` for an unattended recording that stops at the
result. Keep the console output with the recording: the seed, the result line
and the absence of `ERROR` and `WARNING` are what make it evidence (#18), which
is why the `findstr` line above must print nothing. A hundred-turn boss fight at
10 fps is in the order of a hundred megabytes, so `recordings/` and `*.avi` are
gitignored; attach screenshots or a cut-down clip to a pull request instead.

### 3.4 Exporting a playable build

Install the export templates once, in the editor: *Editor → Manage Export
Templates → Download and Install*. Then build, copy and sync as in section 3,
with `cargo build -p rpg-bridge --release` and `src\target\release`, and run this
from the repository root in `cmd.exe`:

```bat
mkdir build
"C:\Tools\Godot\Godot_v4.7.1-stable_win64_console.exe" --headless --path src\game --export-release Windows ..\..\build\jojo-rpg.exe
py -3 tools\godot_smoke.py --exported build\jojo-rpg.console.exe
```

The export path is relative to `src\game`, not to the current folder. `build/` is
gitignored. The second command plays every encounter in the exported build. CI
does the same with the Linux build and with the macOS app, which is an artifact of the
`godot smoke` job for seven days; the Windows build is exported and played by `release.yml`
only.

### 3.5 Building the page

CI's `web` job builds the page on every pull request, plays every encounter on the desktop, in
Chrome and in Firefox, and fails unless all end on the same line: the outcome, and a digest of
every event the core sent. The `safari` job does the same in Safari on macOS. That says nothing
about sound, speed or a real phone, which a person has to try. The page is an artifact of the
`web` job, with the same name. To play it, unpack it and serve the folder; a browser refuses to
start it from a double-clicked file:

```bat
cd web
py -3 -m http.server 8060
```

Then open `http://localhost:8060`. The browser keeps the sound off until the first key or click.
A phone needs the published page, because Godot does not start over plain `http` from another
computer.

The same comparison runs on Windows, with that folder and any browser:

```bat
py -3 tools\godot_smoke.py --web web --browser "C:\Program Files\Mozilla Firefox\firefox.exe"
```

To build it yourself on Linux you need the `rust-src` component, the
`wasm32-unknown-emscripten` target, the web export templates and
[Emscripten 3.1.74](https://github.com/emscripten-core/emsdk), the version
[godot-rust's book](https://godot-rust.github.io/book/toolchain/export-web.html) recommends:

```sh
sh tools/build_web.sh build/web
python3 tools/godot_smoke.py --web build/web
```

CI first replaces the official web template with one that has no 3D, physics or navigation. The page
downloads 14 MB with it instead of 18, takes about 60 MB less memory, and looks the same to the
pixel. `sh tools/build_web_template.sh` builds it in a quarter of an hour, and CI keeps the result
until that script or the Godot version changes. A feature that needs a part it leaves out works in
the editor and fails in the `web` job, or only on the page: then switch the part on in the script.

Nobody has tried to build it on Windows. godot-rust calls its web support experimental, so two
choices are deliberate. The page is built without threads, which is why it needs no special
server headers. And `godot` stays at `0.5.5`, because
[`0.5.6` does not compile for the browser](https://github.com/godot-rust/gdext/issues/1731).
A newer version may go in as soon as the `web` job passes with it.

In a browser the engine unpacks a sound before it plays, about 40 MB for a theme, and each start,
seek and end of a pause makes one more copy that stays until the browser cleans up. So `sound.gd`
mutes the music and never pauses it. An `AudioStreamRandomizer` cannot be unpacked: it plays as a
stream, which breaks up whenever a frame takes longer than 43 ms. And `AudioServer.add_bus()` puts
the buses in another order than on the desktop, so set `AudioServer.bus_count`.

`low_processor_mode` in `project.godot` draws a frame only when something on screen has changed.
Its wait between frames is 0 in a browser, where waiting keeps the processor busy.

### Iteration loop

```powershell
# Terminal 1: rebuild on save.
cd src
cargo watch -c -x "clippy -p rpg-core --all-targets" -x "test -p rpg-core" -x "build -p rpg-bridge"
```

GDExtension supports hot reload from Godot 4.2, so the editor picks up a rebuilt
library without a restart in most cases. Tuning numbers does **not** require a
rebuild at all: edit `data/*.json`, re-run the sync script, restart the scene.

---

## 4. Checks to run before pushing

One command runs what CI runs. It is a script rather than a list because the
list this section used to hold had drifted from CI: it left out the probe mirror
check and called `typos` optional, and those two plus `rustfmt` account for
all five CI failures recorded between late July and September 2026 (#22, #29,
#33, `feat/ai-scored-choice`, `feat/more-enemies`). The step-by-step commands live in
[`tools/check.ps1`](../tools/check.ps1) and [`tools/check.sh`](../tools/check.sh);
when a job is added to `ci.yml`, it is added to both scripts in the same commit.

```powershell
.\tools\check.ps1          # full gate: run before opening a pull request
.\tools\check.ps1 -Fast    # rustfmt, content + probe mirror, typos, prose, balance diff self-test: seconds
```

```sh
sh tools/check.sh          # Linux, macOS, Git Bash
sh tools/check.sh --fast
```

From `cmd.exe` (a prompt reading `C:\...>` rather than `PS C:\...>`), typing
`.\tools\check.ps1` does not run the script: `cmd.exe` cannot execute `.ps1`
files and either opens it in an editor or does nothing, with no error, so the
gate looks as if it passed. Call PowerShell explicitly; the same applies to the
sync script:

```bat
powershell -ExecutionPolicy Bypass -File tools\check.ps1
powershell -ExecutionPolicy Bypass -File tools\check.ps1 -Fast
powershell -ExecutionPolicy Bypass -File tools\sync_data.ps1
```

Both run every step even after one fails and finish with a list of what failed,
the way independent CI jobs would. `cargo-deny` runs if it is installed and is
skipped otherwise, since it fetches the advisory database over the network.

`typos` is required, and its version matters: dictionaries change between
releases, and PR #36 went red on a dictionary update alone. The scripts read the
version CI pins from `ci.yml` and warn when yours differs. To match it:

```powershell
cargo +stable install typos-cli --version <pin> --locked   # <pin>: after crate-ci/typos@v in ci.yml
```

`+stable` is there because typos-cli needs a newer rustc than the one
`rust-toolchain.toml` pins, and inside this repository rustup applies that pin
to every cargo command, so the install fails.

[`tools/check_prose.py`](../tools/check_prose.py) holds the prose rule: no em
dash, en dash or double hyphen used as punctuation in any tracked Markdown file.
A comma, a colon, a semicolon, parentheses or a full stop says the same thing,
and a table cell that only marks "no value" reads `n/a`. The check skips fenced
and inline code, HTML comments, URLs, table separator rows and command-line
flags such as `--fast`, prints `file:line:column` for every dash it finds and
exits 1 if there is one. It needs nothing beyond the standard library; to run it
alone:

```powershell
py -3 tools\check_prose.py
```

[`tools/balance_diff.py`](../tools/balance_diff.py) compares two balance
reports. On every pull request, CI's `balance diff` job runs the harness, 300
seeds per encounter, on the pull request merged into its base and on the base
commit itself, and posts one comment that it updates on every push: each
encounter's base and head win percent, the change in percentage points, the
head's Wilson 95% interval, the band and the harness's in-band verdict. A
change in bold is larger than the half-width of the base interval, which is
the noise of one run. The job is not in the `needs` list of `ci`, so it never
blocks a merge. On a fork or Dependabot pull request the token is read-only,
and the table appears only in the job's summary. The comment replaces pasting
the reports by hand; it does not replace explaining them in the pull request.
The fast gate runs the script's `--self-test`. To make the same table locally,
write one report on the base commit and one on your branch, then compare them:

```sh
cd src
cargo run -q -p rpg-core --bin balance -- --json --no-fail > target/head.json
cd ..
python3 tools/balance_diff.py src/target/base.json src/target/head.json
```

A report redirected with `>` in Windows PowerShell 5.1 is UTF-16; the script
decodes every input by its byte order mark, so such a file reads as it is.

### 4.1 Pre-push hook (once per clone)

```powershell
git config core.hooksPath .githooks
```

The hook runs the fast gate before every push and refuses the push if it fails;
`git push --no-verify` overrides it for one push. It deliberately skips clippy
and the tests, because a hook slow enough to be annoying is a hook that gets
bypassed; the full gate stays a deliberate step before a pull request.

`core.hooksPath` replaces `.git/hooks` entirely, so [`.githooks/`](../.githooks)
also carries the Git LFS hooks that `git lfs install` normally writes there.
Do not delete those files: LFS would stop working without any error.

Some CI jobs cannot be reproduced locally without extra tooling: `web` and `safari` (section
3.5), `macOS app`, which needs a Mac, and the Markdown link check. The link check resolves every URL in every `.md` file over
the network, so it fails for reasons that have nothing to do with your change: a slow academic host, a
rate-limited CDN, or a link to a Git tag that does not exist yet. Exclusions live
in [`.lycheeignore`](../.lycheeignore), one regex per line, each with the reason
it is there. Add to that list only when the failure is genuinely outside the
repository's control.

### 4.2 Mutation testing (occasional, not a gate)

[cargo-mutants](https://github.com/sourcefrog/cargo-mutants) changes one
operator or return value of `rpg-core` at a time and runs the tests; a change
that every test survives marks behaviour no test checks. Run it before a
release or after a large rules change. Neither CI nor the check scripts run it.

Install it once, with `+stable` for the same reason as `typos` above:

```powershell
cargo +stable install --locked cargo-mutants
```

Do not run it in your own checkout as it stands. Its default mode copies only
the `src/` workspace to a temporary directory, the tests and the `balance`
binary read `data/` from outside it with `include_str!`, and the unmutated
baseline then fails to build, so nothing is tested. Run it in place instead,
inside a throwaway clone, so that an interrupted run can never leave a mutated
file in your working tree:

```powershell
git clone --shared . target\mutants\a
cd target\mutants\a\src
cargo mutants -p rpg-core --in-place --all-features --cargo-test-arg=--all-targets
```

```sh
git clone --shared . target/mutants/a
cd target/mutants/a/src
cargo mutants -p rpg-core --in-place --all-features --cargo-test-arg=--all-targets
```

The two flags run the tests exactly as the gate does. Results land in
`mutants.out/` next to `Cargo.toml`, and `missed.txt` is the list to read;
`.gitignore` keeps that directory out of Git wherever it appears. A full run
is about 720 mutants. To halve the wall time, make a second clone and run
`--shard 0/2` in one and `--shard 1/2` in the other at the same time; that took
11 minutes on a 4-core Linux machine. Delete `target/mutants` afterwards.

A survivor in the text formatting of the `balance` binary (`print_report`,
`verdict`, `truncate` and the like) needs no test: CI reads its exit code and
its `--json` report, and `core/tests/balance_cli.rs` checks both.

---

## 5. Troubleshooting

Every row below is a failure that actually occurred, not a hypothetical.

| Symptom | Cause | Fix |
| --- | --- | --- |
| `error: linker 'link.exe' not found` | MSVC Build Tools missing | Install VS Build Tools 2022 with *Desktop development with C++*, then reopen the terminal |
| `& was unexpected at this time.` | You are in `cmd.exe`, where `&` is not the call operator | Run `powershell`, then retry. Every block in this document is PowerShell |
| `The term 'pwsh' is not recognized` | You have Windows PowerShell 5.1, not PowerShell 7 | Run the script directly: `.\tools\sync_data.ps1`. Nothing in this project needs `pwsh` |
| `Copy-Item : Cannot find path '...\src\src\target\...'` | The command was run from inside `src\`, so `src\target\` resolved to `src\src\target\` | `cd ..` to the repository root and repeat the command |
| `where` returns a parameter-binding error | In PowerShell, `where` is an alias for `Where-Object` | Use `where.exe /r C:\ Godot*.exe`, or `Get-ChildItem -Recurse -Filter` |
| Alias `godot` reports the full path as unrecognized | The archive extracted into a directory named after the archive, so the path points at a folder | `Get-ChildItem -Recurse C:\Tools\Godot\*.exe`, flatten the directory, then `. $PROFILE` |
| Browser: `Out of memory` before the title screen | `--headless` was passed to the page | Leave it out; Chrome itself runs headless in `tools/godot_smoke.py` |
| Godot: `Can't open dynamic library` | Library not in `src/game/bin/`, or a 32-bit/64-bit mismatch | Rebuild and copy again; confirm the path in `src/game/rpg.gdextension` |
| Godot: `Class 'BattleSession' not found` | Extension not loaded | Check `entry_symbol = "gdext_rust_init"`, that `rpg.gdextension` sits beside `project.godot`, and reopen the project |
| Godot: extension built for a newer API | `compatibility_minimum` above your Godot build | Upgrade Godot to 4.7. API version must be <= runtime version ([compatibility docs](https://godot-rust.github.io/book/toolchain/compatibility.html)) |
| `GString: From<String> is not satisfied` | godot-rust takes `&str` or `&String`, never an owned `String` | Borrow it: `GString::from(&s)`. `src/bridge/src/lib.rs` funnels this through `json_to_gstring` |
| `invalid type: floating point \`95.0\`, expected i32` | Godot's JSON has no integer type, so content round-tripped through GDScript loses its integer-ness | Already handled by `rpg_core::json_compat` at the boundary. If it reappears, the library in `res://bin/` is stale; rebuild and copy |
| Event log prints `"actor":0.0` while Rust emitted `0` | Same cause, opposite direction: `_animate` re-stringifies a parsed payload | Cosmetic only. Format with `%d` or `int()` when the real UI displays numbers |
| A fix appears to do nothing | The old `.dll` is still in `res://bin/` | `Copy-Item src\target\debug\rpg_bridge.dll src\game\bin\ -Force` from the repository root, then restart Godot |
| `res://data/<file>.json is missing` | Sync script not run; `src/game/data/` is not in git, so a fresh clone has none | `powershell -ExecutionPolicy Bypass -File tools\sync_data.ps1` from the repository root |
| Assets appear as small text files | Git LFS not installed before cloning | `git lfs install` then `git lfs pull` |
| CI complains about line endings | Committed CRLF | `.gitattributes` normalises to LF; re-add the file, do not disable core.autocrlf globally |
| CI `markdown links` fails on a URL that works in your browser | lychee has no JavaScript engine and no browser user agent, and unpushed tags genuinely 404 | Read the job log for the exact URL and status, then decide: fix the link, or add a justified regex to `.lycheeignore` |
| `libclang.dll not found` | Building with the `api-custom` feature | Install LLVM and set `LIBCLANG_PATH`, or stay on the default prebuilt bindings |

---

## 6. Layering rules (enforced by review, not by the compiler)

1. `rpg-core` must never reference an engine type, a clock, a global, a thread or
   a float.
2. `rpg-bridge` must contain no game rules. Only translation.
3. The Godot layer must never recompute an outcome. Numbers reach the screen only
   through events.
4. New content must not require new code. If you find yourself matching on a
   specific skill id, the design has regressed.

See [ARCHITECTURE.md](ARCHITECTURE.md) for the reasoning and
[ENGINE-DECISION.md](ENGINE-DECISION.md) for why this stack was chosen.
