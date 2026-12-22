#!/usr/bin/env sh
# Copies /data into the Godot project, which cannot read files outside res://.
# /data stays the only source: src/game/data/ is generated and gitignored.

set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
src="$root/data"
dest="$root/src/game/data"

if [ ! -d "$src" ]; then
  echo "error: $src not found" >&2
  exit 1
fi

mkdir -p "$dest"
rm -f "$dest"/*.json
cp "$src"/*.json "$dest"/

echo "synced $(ls -1 "$dest"/*.json | wc -l) content file(s) to $dest"
