#!/usr/bin/env sh
# Builds Godot's web export template without 3D, physics, navigation and the modules this game never uses:
# sh tools/build_web_template.sh <template.zip>. The page is 4 MB smaller with it, and works without it too.
# Needs GODOT_TAG and GODOT_SOURCE_SHA512 from .github/actions/godot, and Linux with git, curl and Python 3.

set -eu

mkdir -p "$(dirname "${1:?usage: sh tools/build_web_template.sh <template.zip>}")"
template=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
: "${GODOT_TAG:?set GODOT_TAG, such as 4.7.1-stable}"
: "${GODOT_SOURCE_SHA512:?set GODOT_SOURCE_SHA512}"
work=$(mktemp -d)
cd "$work"

# The version that Godot's own template was built with; a page prints it to the console.
git clone -q --depth 1 --branch 4.0.20 https://github.com/emscripten-core/emsdk.git
emsdk/emsdk install 4.0.20
emsdk/emsdk activate 4.0.20
PATH="$work/emsdk/upstream/emscripten:$PATH"

python3 -m venv venv
venv/bin/pip install -q scons==4.11.1

source=godot-$GODOT_TAG
curl -sSfL --retry 3 -O "https://github.com/godotengine/godot-builds/releases/download/$GODOT_TAG/$source.tar.xz"
echo "$GODOT_SOURCE_SHA512  $source.tar.xz" | sha512sum -c -
tar xf "$source.tar.xz"
cd "$source"

# Not deprecated=no: godot-rust asks for a deprecated function when it loads.
# WebP holds the imported pictures, and SVG the icons of Godot's own theme.
"$work/venv/bin/scons" -j"$(nproc)" platform=web target=template_release threads=no dlink_enabled=yes \
  scu_build=yes scu_limit=16 progress=no minizip=no disable_3d=yes disable_xr=yes \
  disable_physics_2d=yes disable_physics_3d=yes disable_navigation_2d=yes disable_navigation_3d=yes \
  modules_enabled_by_default=no module_gdscript_enabled=yes module_freetype_enabled=yes \
  module_text_server_adv_enabled=yes module_ogg_enabled=yes module_vorbis_enabled=yes \
  module_svg_enabled=yes module_webp_enabled=yes

cp bin/godot.web.template_release.wasm32.nothreads.dlink.zip "$template"
rm -rf "$work"
echo "built $template"
