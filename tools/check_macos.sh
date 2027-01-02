#!/usr/bin/env sh
# Checks the macOS archive on a Mac: sh tools/check_macos.sh <archive>
# The signature holds, every encounter plays, and the app opens in a window as after a double click.
# It says nothing about Gatekeeper, which asks only about a download.

set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
unzip -q "${1:?usage: sh tools/check_macos.sh <archive>}" -d "$work"
app=$(find "$work" -name '*.app' -prune)
codesign --verify --deep --strict "$app"
python3 "$root/tools/godot_smoke.py" --exported "$app"/Contents/MacOS/*
open -W "$app" --args --log-file "$work/log.txt" -- --encounter=matchup.thug_solo --autoplay --quit-on-end
cat "$work/log.txt"
grep -q '^\[battle\] finished' "$work/log.txt"
