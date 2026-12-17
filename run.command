#!/bin/bash
set -eu
cd "$(dirname "$0")"
godot="${GODOT:-.tools/Godot.app/Contents/MacOS/Godot}"
if [ ! -x "$godot" ]; then godot=/Applications/Godot.app/Contents/MacOS/Godot; fi
if [ ! -e bin/liblife.dylib ] || [ native/life.cpp -nt bin/liblife.dylib ]; then ./build.sh; fi
"$godot" --headless --import
exec "$godot" --path "$PWD" "$@"
