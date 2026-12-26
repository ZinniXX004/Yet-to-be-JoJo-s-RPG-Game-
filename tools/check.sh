#!/usr/bin/env sh
# The local gate: the same checks .github/workflows/ci.yml runs, in one command.
#
#   sh tools/check.sh          full gate, run before opening a pull request
#   sh tools/check.sh --fast   formatting, content, spelling, prose and the
#                              balance diff self-test (seconds);
#                              this is what the pre-push hook runs
#
# A job added to ci.yml goes here and into tools/check.ps1 in the same commit.
#
# --help prints lines 2 to 9 of this file. Only CI runs the link check, the exported build and the web job.
# cargo-deny and the Godot smoke run when installed; the smoke finds Godot in $GODOT or on PATH.

set -u

root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root" || exit 2

fast=0
case "${1:-}" in
  --fast) fast=1 ;;
  "") ;;
  -h|--help) sed -n '2,9p' "$0"; exit 0 ;;
  *) echo "unknown argument: $1 (expected --fast or nothing)" >&2; exit 2 ;;
esac

failed=""
passed=0

step() {
  # step <label> <command...>
  label=$1
  shift
  printf '\n==> %s\n' "$label"
  if "$@"; then
    passed=$((passed + 1))
  else
    failed="$failed\n  - $label"
  fi
}

# On Windows, `python3` can be the Microsoft Store stub, which is on PATH but runs nothing.
py=""
for candidate in python3 python; do
  if command -v "$candidate" > /dev/null 2>&1 \
      && "$candidate" -c 'import sys; sys.exit(sys.version_info < (3, 11))' > /dev/null 2>&1; then
    py=$candidate
    break
  fi
done
if [ -z "$py" ] && command -v py > /dev/null 2>&1; then
  py="py -3"
fi

run_py() {
  if [ -z "$py" ]; then
    echo "error: Python 3.11+ not found (tried python3, python, py -3)" >&2
    return 1
  fi
  # $py is deliberately unquoted: it may be the two words "py -3".
  # shellcheck disable=SC2086
  $py "$@"
}

# Read from ci.yml, so a Dependabot bump needs no edit here.
# +stable, because typos-cli needs a newer rustc than rust-toolchain.toml pins.
typos_check() {
  if ! command -v typos > /dev/null 2>&1; then
    echo "error: typos not installed. CI pins crate-ci/typos@v$typos_pin:" >&2
    echo "  cargo +stable install typos-cli --version $typos_pin --locked" >&2
    return 1
  fi
  have=$(typos --version | awk '{print $2}')
  if [ -n "$typos_pin" ] && [ "$have" != "$typos_pin" ]; then
    echo "warning: local typos $have, CI pins $typos_pin. Dictionaries differ between"
    echo "         releases, so a pass here may still fail in CI (PR #36). To match:"
    echo "         cargo +stable install typos-cli --version $typos_pin --locked"
  fi
  typos
}
typos_pin=$(sed -n 's/.*crate-ci\/typos@v\([0-9][0-9.]*\).*/\1/p' .github/workflows/ci.yml | head -n 1)

# Job: rustfmt
step "rustfmt" sh -c 'cd src && cargo fmt --all --check'

# Job: content validation
step "content: data/" run_py src/data-pipeline/validate_data.py
step "content: tools/probe mirrors data/" run_py src/data-pipeline/validate_data.py \
  --combatants tools/probe/combatants.probe.json \
  --matchups tools/probe/matchups.probe.json \
  --mirror data

# Job: spelling
step "spelling (typos)" typos_check
step "prose punctuation" run_py tools/check_prose.py
step "balance diff: self-test" run_py tools/balance_diff.py --self-test

if [ "$fast" -eq 0 ]; then
  # Job: core
  step "core: clippy" sh -c 'cd src && cargo clippy -p rpg-core --all-targets --all-features -- -D warnings'
  step "core: tests" sh -c 'cd src && cargo test -p rpg-core --all-targets --all-features'
  step "core: docs" sh -c 'cd src && cargo doc -p rpg-core --no-deps'

  # Job: balance harness
  step "balance: every encounter inside its band" sh -c 'cd src && cargo run -q -p rpg-core --bin balance'

  # Job: bridge
  step "bridge: clippy" sh -c 'cd src && cargo clippy -p rpg-bridge --all-targets -- -D warnings'
  step "bridge: build" sh -c 'cd src && cargo build -p rpg-bridge'

  # Job: godot smoke (optional locally)
  if [ -n "${GODOT:-}" ] || command -v godot > /dev/null 2>&1; then
    step "godot: every encounter plays to an outcome" run_py tools/godot_smoke.py
  else
    printf '\n==> godot smoke: skipped (set GODOT to the Godot binary; CI still runs it)\n'
  fi

  # Job: supply chain (optional locally)
  if command -v cargo-deny > /dev/null 2>&1; then
    step "supply chain (cargo-deny)" sh -c 'cd src && cargo deny check advisories bans licenses sources'
  else
    printf '\n==> supply chain: skipped (cargo-deny not installed; CI still runs it)\n'
  fi
fi

printf '\n'
if [ -n "$failed" ]; then
  printf 'FAILED:%b\n' "$failed"
  printf '%s step(s) passed. Fix the failures above before pushing.\n' "$passed"
  exit 1
fi
if [ "$fast" -eq 1 ]; then
  printf 'All %s fast checks passed. Run without --fast before opening a PR.\n' "$passed"
else
  printf 'All %s checks passed. Not run locally: markdown links, the exported build and the web job (CI only).\n' "$passed"
fi
