#!/usr/bin/env python3
"""Play every encounter to the end in headless Godot, by AI and by keyboard.

    python tools/godot_smoke.py [--godot PATH] [--encounter ID] [--seed N]
    python tools/godot_smoke.py --exported build/jojo-rpg.x86_64
    python tools/godot_smoke.py --web build/web

Builds the bridge, copies it and data/ into src/game, imports the project and plays. Fails on a
non-zero exit, a missing outcome, or any ERROR or WARNING. It says nothing about look or mouse.
An exported build carries all of that, so it skips those steps and the keyboard run.
One battle is also played from a recording, and a recording with one command changed must fail.
With --web each battle is played here and in a browser, and both must end on the same line. The
browser is --browser, $BROWSER, or Chrome from PATH. It says nothing about sound, touch or speed.
With --expect the lines come from the saved output of such a run, and nothing is played here.
Godot comes from --godot, $GODOT or PATH. On Windows close the editor first: a loaded DLL cannot
be replaced, and testing a stale library is the defect this script exists to catch.
"""

from __future__ import annotations

import argparse
import functools
import http.server
import json
import os
import platform
import queue
import re
import shutil
import subprocess
import sys
import tempfile
import threading
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GAME = ROOT / "src" / "game"
GODOT_PIN = ROOT / ".github" / "actions" / "godot" / "action.yml"

PROBLEM = re.compile(r"^\s*(?:SCRIPT ERROR|USER ERROR|USER WARNING|ERROR|WARNING):")
KEYBOARD_DONE = re.compile(r"^\[keyboard\] played (\d+) encounters\s*$", re.MULTILINE)
FINISHED = re.compile(r"^\[battle\] finished encounter=(\S+) seed=(\d+) outcome=(\S+) digest=(\S+)\s*$")
EXPECTED = re.compile(r"^  ok   (\S+)\s+seed (\d+)\s+(\S+ \S+)$", re.MULTILINE)
ANSI = re.compile(r"\x1b\[[0-9;]*m")

# A headless battle ends in the first frame. This bounds one that waits for input it never gets;
# the timeout is a second, independent bound.
QUIT_AFTER_FRAMES = "600"
IMPORT_TIMEOUT_S = 300
BATTLE_TIMEOUT_S = 120
BROWSER_TIMEOUT_S = 180
BLOWS = [{"kind": "attack", "target": 1}] * 50


def fail(message: str) -> "NoReturn":  # type: ignore[name-defined]
    print(f"error: {message}", file=sys.stderr)
    sys.exit(1)


def pinned_version() -> str | None:
    """The Godot version CI pins, e.g. '4.7.1', read from the Godot action."""
    try:
        text = GODOT_PIN.read_text(encoding="utf-8")
    except OSError:
        return None
    match = re.search(r'GODOT_VERSION:\s*"?(\d+\.\d+(?:\.\d+)?)-stable', text)
    return match.group(1) if match else None


def find_godot(given: str | None) -> Path:
    candidate = given or os.environ.get("GODOT") or shutil.which("godot") or shutil.which("godot4")
    if not candidate:
        fail("Godot not found. Pass --godot <path>, set GODOT, or put godot on PATH.")
    path = Path(candidate)
    if not path.exists():
        resolved = shutil.which(candidate)
        if not resolved:
            fail(f"Godot binary does not exist: {candidate}")
        path = Path(resolved)
    if path.suffix.lower() == ".exe" and not path.stem.endswith("_console"):
        console = path.with_name(path.stem + "_console.exe")
        if console.exists():
            path = console
    return path


def library_name() -> str:
    system = platform.system()
    if system == "Windows":
        return "rpg_bridge.dll"
    if system == "Darwin":
        return "librpg_bridge.dylib"
    return "librpg_bridge.so"


def run(command: list[str], timeout: int, cwd: Path | None = None) -> tuple[int, str]:
    try:
        completed = subprocess.run(
            command,
            cwd=cwd,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            timeout=timeout,
            check=False,
        )
    except subprocess.TimeoutExpired as expired:
        output = (expired.stdout or b"").decode("utf-8", errors="replace")
        return 124, ANSI.sub("", output) + f"\n(timed out after {timeout} s)"
    return completed.returncode, ANSI.sub("", completed.stdout.decode("utf-8", errors="replace"))


def problems(output: str) -> list[str]:
    return [line.rstrip() for line in output.splitlines() if PROBLEM.match(line)]


def check_version(godot: Path) -> None:
    code, output = run([str(godot), "--headless", "--version"], timeout=60)
    reported = output.strip().splitlines()[-1] if output.strip() else ""
    if code != 0 or not reported:
        fail(f"`{godot} --version` failed:\n{output}")
    pin = pinned_version()
    print(f"godot: {reported} ({godot})")
    if pin and not reported.startswith(pin + "."):
        message = f"Godot {reported} does not match the {pin} that CI pins in .github/actions/godot/action.yml."
        if os.environ.get("CI"):
            fail(message)
        print(f"warning: {message} A pass here may not hold in CI.")


def build_and_install_bridge() -> None:
    print("building rpg-bridge (debug)...", flush=True)
    code = subprocess.run(["cargo", "build", "-p", "rpg-bridge"], cwd=ROOT / "src", check=False).returncode
    if code != 0:
        fail("cargo build -p rpg-bridge failed")
    built = ROOT / "src" / "target" / "debug" / library_name()
    if not built.exists():
        fail(f"build succeeded but {built} does not exist")
    destination = GAME / "bin"
    destination.mkdir(parents=True, exist_ok=True)
    try:
        shutil.copy2(built, destination / built.name)
    except PermissionError:
        fail(f"cannot replace {destination / built.name}: it is in use. Close the Godot editor and retry.")
    print(f"installed {built.name} into src/game/bin")


def sync_data() -> None:
    # The copy tools/sync_data.* make, repeated so this script needs no shell.
    destination = GAME / "data"
    destination.mkdir(parents=True, exist_ok=True)
    for stale in destination.glob("*.json"):
        stale.unlink()
    files = sorted((ROOT / "data").glob("*.json"))
    for source in files:
        shutil.copy2(source, destination / source.name)
    print(f"synced {len(files)} content file(s) into src/game/data")


def check_audio_sources() -> None:
    folder = GAME / "audio"
    listed = (folder / "SOURCES.md").read_text(encoding="utf-8")
    files = [p.name for p in sorted(folder.iterdir()) if p.suffix in {".ogg", ".wav", ".mp3"}]
    missing = [name for name in files if f"| `{name}` |" not in listed]
    if missing:
        fail(f"src/game/audio/SOURCES.md does not say where these came from: {', '.join(missing)}")
    print(f"{len(files)} audio file(s), each with its source")


def import_project(godot: Path) -> None:
    command = [str(godot), "--headless", "--path", str(GAME), "--import"]
    code, output = run(command, timeout=IMPORT_TIMEOUT_S)
    if code != 0 and (GAME / ".godot" / "extension_list.cfg").exists():
        # On Linux the first import without .godot/ can abort in the extension's teardown, after the
        # import itself has finished. The second run must be clean.
        print(f"note: first import exited {code}; retrying once (see the comment in this file)")
        code, output = run(command, timeout=IMPORT_TIMEOUT_S)
    found = problems(output)
    if code != 0 or found:
        fail(f"project import failed (exit {code}):\n" + "\n".join(found or output.splitlines()[-20:]))
    print("project imported")


def recording(**changes: object) -> str:
    """A battle as the game saves it. A single foe can always be hit, so this one always reaches its end."""
    return json.dumps({"encounter": "matchup.thug_solo", "seed": 1, "commands": BLOWS, **changes})


def play(launch: list[str], encounter: str, seed: int, replay: str = "") -> tuple[bool, str]:
    with tempfile.TemporaryDirectory() as folder:
        file = Path(folder) / "battle.json"
        file.write_text(replay, encoding="utf-8")
        how = f"--replay={file}" if replay else "--autoplay"
        command = [
            *launch, "--headless", "--quit-after", QUIT_AFTER_FRAMES,
            "--", f"--encounter={encounter}", f"--seed={seed}", how, "--quit-on-end",
        ]
        code, output = run(command, timeout=BATTLE_TIMEOUT_S)
    found = problems(output)
    finished = [m for m in (FINISHED.match(line) for line in output.splitlines()) if m]
    reasons = []
    if code != 0:
        reasons.append(f"exit code {code}")
    if found:
        reasons.extend(found)
    if not finished:
        reasons.append("no '[battle] finished' line: the battle never reached an outcome")
    elif finished[-1].group(1) != encounter or int(finished[-1].group(2)) != seed:
        reasons.append(f"finished line names {finished[-1].group(1)} seed {finished[-1].group(2)}")
    if reasons:
        return False, "\n      ".join(reasons)
    return True, f"{finished[-1].group(3)} {finished[-1].group(4)}"


def replay_run(launch: list[str]) -> tuple[bool, str]:
    """A recording ends as its battle did. With another first command it does not, and the game says so."""
    ok, line = play(launch, "matchup.thug_solo", 1, recording())
    if not ok:
        return ok, line
    digest = line.split()[1]
    again = play(launch, "matchup.thug_solo", 1, recording(digest=digest))
    changed = play(launch, "matchup.thug_solo", 1, recording(digest=digest, commands=[{"kind": "wait"}, *BLOWS]))
    if again != (True, line) or changed[0] or "goes another way" not in changed[1]:
        return False, f"{line}, then {again[1]}, and with a command changed {changed[1]}"
    return True, line


# Sends each line of the console back here, and goes on to the next battle after a result.
REPORTER = """<script>(() => {
const battle = Number(location.search.slice(1));
let sent = Promise.resolve();
const send = line => sent = sent.then(() => fetch('/' + battle, {method: 'POST', body: line}));
for (const level of ['log', 'warn', 'error']) {
  const show = console[level];
  console[level] = (...words) => {
    show.apply(console, words);
    send(words.join(' '));
    if (String(words[0]).startsWith('[battle] finished')) sent.then(() => location.replace('/?' + (battle + 1)));
  };
}
addEventListener('error', event => send('Uncaught ' + event.message));
addEventListener('unhandledrejection', event => send('Uncaught ' + event.reason));
})()</script>"""


class Page(http.server.SimpleHTTPRequestHandler):
    """Serves the export with no special headers, as a plain host would. `/?0` plays the first battle."""

    def do_GET(self) -> None:
        if not self.path.startswith("/?"):
            super().do_GET()
            return
        index = int(self.path[2:])
        body = b"done"
        if index < len(self.server.battles):
            encounter, seed, replay = self.server.battles[index]
            # Two frames per game second: without a graphics card a boss takes minutes at normal speed.
            how = f"--replay={replay}" if replay else "--autoplay"
            args = ["--fixed-fps", "2", "--", f"--encounter={encounter}", f"--seed={seed}", how]
            page = (Path(self.directory) / "index.html").read_text(encoding="utf-8")
            page = page.replace('"args":[]', '"args":' + json.dumps(args)).replace("<head>", "<head>" + REPORTER, 1)
            body = page.encode()
        self.send_response(200)
        self.send_header("Content-Type", "text/html")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_POST(self) -> None:
        line = self.rfile.read(int(self.headers["Content-Length"])).decode("utf-8", errors="replace")
        self.server.console.put((int(self.path[1:]), line))
        self.send_response(204)
        self.end_headers()

    def log_message(self, *args: object) -> None:
        pass


# The first lets Firefox draw without a graphics card. The others keep its welcome pages away, because
# a page behind another one stands still.
FIREFOX_PREFS = {
    "webgl.forbid-software": False,
    "browser.preonboarding.enabled": False,
    "browser.shell.checkDefaultBrowser": False,
    "browser.startup.homepage_override.mstone": "ignore",
    "datareporting.policy.dataSubmissionEnabled": False,
    "startup.homepage_welcome_url": "about:blank",
    "termsofuse.bypassNotification": True,
    "widget.windows.window_occlusion_tracking.enabled": False,
}


def browser_command(browser: str, profile: str, url: str) -> list[str]:
    name = Path(browser).name.lower()
    if "safari" in name:
        return ["open", "-a", browser, url]
    if "firefox" in name:
        # Not with --headless, where Firefox has no WebGL: https://bugzilla.mozilla.org/show_bug.cgi?id=1375585
        prefs = "".join(f"user_pref({json.dumps(key)}, {json.dumps(value)});\n" for key, value in FIREFOX_PREFS.items())
        (Path(profile) / "user.js").write_text(prefs, encoding="utf-8")
        return [browser, "--no-remote", "--profile", profile, url]
    if "chrom" in name:
        root = ["--no-sandbox"] if hasattr(os, "geteuid") and os.geteuid() == 0 else []
        software = ["--use-angle=swiftshader", "--enable-unsafe-swiftshader"]
        return [browser, "--headless=new", *software, "--no-first-run", *root, f"--user-data-dir={profile}", url]
    return [browser, url]


def watch(console: queue.Queue, index: int) -> tuple[bool, str]:
    """How battle number `index` ended, from the lines the page sent."""
    lines = []
    finished = None
    until = time.monotonic() + BROWSER_TIMEOUT_S
    while not finished and not any("Uncaught" in line for line in lines):
        try:
            battle, line = console.get(timeout=max(until - time.monotonic(), 0))
        except queue.Empty:
            break
        if battle == index:
            lines.append(line)
            finished = FINISHED.match(line)
    reasons = [line for line in lines if PROBLEM.match(line) or "Uncaught" in line]
    if not finished:
        reasons.append("no '[battle] finished' line in the browser console: " + " | ".join(lines[-3:]))
    if reasons:
        return False, "\n      ".join(reasons)
    return True, f"{finished.group(3)} {finished.group(4)}"


def compare_with_browser(folder: Path, browser: str, here: dict[tuple[str, int, str], tuple[bool, str]]) -> int:
    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(Page, directory=str(folder)))
    server.battles = list(here)
    server.console = queue.Queue()
    threading.Thread(target=server.serve_forever, daemon=True).start()
    right = 0
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as profile:
        command = browser_command(browser, profile, f"http://127.0.0.1:{server.server_port}/?0")
        process = subprocess.Popen(command, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        for index, (battle, expected) in enumerate(here.items()):
            encounter, seed, _ = battle
            ended, there = watch(server.console, index)
            ok = ended and expected == (True, there)
            print(f"  {'ok  ' if ok else 'FAIL'} {encounter:<26} seed {seed:<6} {there}", flush=True)
            if not ok:
                print(f"       here: {expected[1]}")
            right += ok
            if not ended:
                # The page may be stuck here, and each later battle would wait for its timeout.
                break
        process.kill()
        process.wait()
    server.shutdown()
    return len(here) - right


def keyboard_run(godot: Path, expected: int) -> tuple[bool, str]:
    command = [str(godot), "--headless", "--path", str(GAME), "--script", "res://tests/keyboard_run.gd"]
    code, output = run(command, timeout=BATTLE_TIMEOUT_S)
    reasons = problems(output)
    if code != 0:
        reasons.append(f"exit code {code}")
    done = KEYBOARD_DONE.search(output)
    if not done:
        reasons.append("no '[keyboard] played' line: the run never finished")
    elif int(done.group(1)) != expected:
        reasons.append(f"played {done.group(1)} encounters, expected {expected}")
    if reasons:
        return False, "\n      ".join(reasons)
    return True, f"{expected} encounters, title to result and back"


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--godot", help="path to the Godot binary (else $GODOT, else godot on PATH)")
    parser.add_argument("--exported", type=Path, help="play this exported build instead of the project")
    parser.add_argument("--web", type=Path, help="play this browser export too, and compare it with the project")
    parser.add_argument("--browser", help="browser to start, or Safari on macOS (else $BROWSER, else Chrome on PATH)")
    parser.add_argument("--expect", type=Path, help="with --web: the saved output of an earlier run, in place of Godot")
    parser.add_argument("--encounter", action="append", help="encounter id; repeatable; default: all")
    parser.add_argument("--seed", type=int, help="seed for every battle; default: each encounter's first seed")
    parser.add_argument("--skip-build", action="store_true", help="use the library already in src/game/bin")
    args = parser.parse_args()

    matchups = json.loads((ROOT / "data" / "matchups.json").read_text(encoding="utf-8"))
    declared = {m["id"]: m for m in matchups}
    wanted = args.encounter or list(declared)
    unknown = [e for e in wanted if e not in declared]
    if unknown:
        fail(f"unknown encounter(s): {', '.join(unknown)}")
    if args.seed is not None and not 0 <= args.seed < 2**53:
        fail("--seed must be from 0 to 2^53 - 1")

    battles = [(e, args.seed if args.seed is not None else int(declared[e]["seeds"][0]), "") for e in wanted]
    if args.web and not args.encounter:
        battles.append(("matchup.thug_solo", 1, recording()))

    if args.expect:
        saved = EXPECTED.findall(args.expect.read_text(encoding="utf-8"))
        if not args.web or [(encounter, int(seed)) for encounter, seed, _ in saved] != [b[:2] for b in battles]:
            fail(f"--expect needs --web, and one line in {args.expect} for each of: {', '.join(b[0] for b in battles)}")
    elif args.exported:
        if not args.exported.is_file():
            fail(f"exported build does not exist: {args.exported}")
        launch = [str(args.exported.resolve())]
    else:
        godot = find_godot(args.godot)
        check_version(godot)
        if not args.skip_build:
            build_and_install_bridge()
        sync_data()
        check_audio_sources()
        import_project(godot)
        launch = [str(godot), "--path", str(GAME)]

    if args.web:
        browser = args.browser or os.environ.get("BROWSER") or shutil.which("google-chrome") or shutil.which("chromium")
        if not browser:
            fail("Chrome not found. Pass --browser <path> or set BROWSER.")
        if not (args.web / "index.html").is_file():
            fail(f"no index.html in {args.web}. Run sh tools/build_web.sh {args.web} first.")
        if args.expect:
            here = {battle: (True, line) for battle, (_, _, line) in zip(battles, saved)}
        else:
            here = {battle: play(launch, *battle) for battle in battles}
        failures = compare_with_browser(args.web.resolve(), browser, here)
        if failures:
            print(f"\n{failures} of {len(here)} battle(s) did not end in the browser as they do here.")
            return 1
        print(f"\nAll {len(here)} battle(s) ended in the browser as they do here.")
        return 0

    failures = 0
    for encounter, seed, _ in battles:
        ok, detail = play(launch, encounter, seed)
        status = "ok  " if ok else "FAIL"
        print(f"  {status} {encounter:<26} seed {seed:<6} {detail}", flush=True)
        failures += 0 if ok else 1

    replay_ok = True
    if not args.encounter:
        replay_ok, detail = replay_run(launch)
        print(f"  {'ok  ' if replay_ok else 'FAIL'} recorded battle: {detail}", flush=True)

    keyboard_ok = True
    if not args.encounter and not args.exported:
        keyboard_ok, detail = keyboard_run(godot, len(declared))
        print(f"  {'ok  ' if keyboard_ok else 'FAIL'} keyboard only: {detail}", flush=True)

    if failures:
        print(f"\n{failures} of {len(wanted)} encounter(s) failed in Godot.")
    if not keyboard_ok:
        print("\nThe keyboard run failed.")
    if not replay_ok:
        print("\nThe recorded battle failed.")
    if failures or not keyboard_ok or not replay_ok:
        return 1
    print(f"\nAll {len(wanted)} encounter(s) played to an outcome with a clean console.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
