#!/bin/bash
set -eu
cd "$(dirname "$0")"
mkdir -p .tools
touch .tools/.gdignore
if [ ! -d .tools/godot-cpp ]; then
    git clone --depth 1 --branch godot-4.5-stable https://github.com/godotengine/godot-cpp.git .tools/godot-cpp
fi
if [ ! -x .tools/venv/bin/scons ]; then
    python3 -m venv .tools/venv
    .tools/venv/bin/python -m pip install scons==4.11.1
fi
.tools/venv/bin/scons -j6 arch="${ARCH:-$(uname -m)}" target="${TARGET:-template_release}" build_profile="$PWD/native/profile.json"
