#!/bin/bash
set -eu
cd "$(dirname "$0")"
godot="${GODOT:-.tools/Godot.app/Contents/MacOS/Godot}"
mkdir -p out
touch out/.gdignore
test -r .tools/templates/macos.zip || { echo '请把 Godot 4.5.1 的 macos.zip 导出模板放在 .tools/templates 下'; exit 1; }
ARCH=universal TARGET=template_release ./build.sh
"$godot" --headless --import
"$godot" --headless --export-release macOS "out/精灵公寓.app"
codesign --verify --deep --strict "out/精灵公寓.app"
