#!/usr/bin/env sh
# Builds the macOS library on a Mac, for Apple Silicon and Intel in one file: sh tools/build_macos.sh

set -eu

cd "$(dirname "$0")/../src"
rustup target add aarch64-apple-darwin x86_64-apple-darwin
cargo build -p rpg-bridge --release --target aarch64-apple-darwin --target x86_64-apple-darwin
mkdir -p target/universal-apple-darwin/release
lipo -create -output target/universal-apple-darwin/release/librpg_bridge.dylib \
  target/aarch64-apple-darwin/release/librpg_bridge.dylib target/x86_64-apple-darwin/release/librpg_bridge.dylib
