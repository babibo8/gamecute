#!/bin/bash
# Render all twelve clips for each traveller. Pass --force to replace existing frames.
set -eu
cd "$(dirname "$0")/.."
studio="${STUDIO_PYTHON:-.tools/studio/bin/python}"
godot="${GODOT:-.tools/Godot.app/Contents/MacOS/Godot}"
for actor in {0..8}; do
    "$studio" tools/studio.py --traveller "$actor" --size 352 --clear --samples 7 --density .6 --out assets/crew "$@"
done
"$godot" --headless --import
"$studio" - <<'PY'
from pathlib import Path
for name in [f'crew/{i}' for i in range(9)]:
    for path in (Path('assets') / name).glob('*/*.png.import'):
        text = path.read_text()
        fixed = text.replace('mipmaps/generate=false','mipmaps/generate=true')
        fixed = fixed.replace('detect_3d/compress_to=1','detect_3d/compress_to=0')
        if text != fixed:
            path.write_text(fixed)
PY
"$godot" --headless --import
