#!/usr/bin/env sh
# Builds the page: sh tools/build_web.sh <output folder>
# Needs GODOT, the web_dlink_nothreads_release export template, and emcc 3.1.74 on PATH.
# The flags are the ones of https://godot-rust.github.io/book/toolchain/export-web.html, without threads,
# so the page needs no cross-origin isolation headers and any static host can serve it.

set -eu

root=$(cd "$(dirname "$0")/.." && pwd)
mkdir -p "${1:?usage: sh tools/build_web.sh <output folder>}"
out=$(cd "$1" && pwd)
: "${GODOT:?set GODOT to the Godot binary}"

# godot-rust's book recommends this exact version for Godot 4.3 and later.
emcc --version | head -n 1 | grep -q ' 3\.1\.74 ' || { echo "error: emcc 3.1.74 is not on PATH" >&2; exit 1; }

# RUSTC_BOOTSTRAP opens the -Z flags on the pinned compiler, so the browser and the desktop share one rustc.
# rust-toolchain.toml still decides the version; a nightly would be a second pin to keep.
cd "$root/src"
RUSTC_BOOTSTRAP=1 \
RUSTFLAGS="-C link-args=-sSIDE_MODULE=2 -C llvm-args=-enable-emscripten-cxx-exceptions=0 -Z default-visibility=hidden -Z link-native-libraries=no -Z emscripten-wasm-eh=false" \
  cargo build -p rpg-bridge --release --features web -Zbuild-std --target wasm32-unknown-emscripten

cd "$root"
mkdir -p src/game/bin
cp src/target/wasm32-unknown-emscripten/release/rpg_bridge.wasm src/game/bin/
sh tools/sync_data.sh
# The first import can abort after it has finished; tools/godot_smoke.py explains.
"$GODOT" --headless --path src/game --import || "$GODOT" --headless --path src/game --import
"$GODOT" --headless --path src/game --export-release Web "$out/index.html"
# Godot only warns when the library is missing from the export.
test -f "$out/rpg_bridge.wasm" || { echo "error: the export has no rpg_bridge.wasm" >&2; exit 1; }
echo "exported to $out"
