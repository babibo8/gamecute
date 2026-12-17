#!/bin/bash
# Render in small groups to bound Cycles' persistent scene cache. Existing
# frames are skipped unless --force is passed. Each group can be resumed.
set -eu
cd "$(dirname "$0")/.."
studio="${STUDIO_PYTHON:-.tools/studio/bin/python}"
godot="${GODOT:-.tools/Godot.app/Contents/MacOS/Godot}"
for actor in 0 1 2; do
    # Close-ups spend most of their time on the breathing/tilt cycle.
    "$studio" tools/studio.py --size 792 --clear --samples 16 --density .93 \
        --actor "$actor" --clips idle blink tilt "$@"
    for group in 'pet right left face_r face_l' 'eat sleep read' 'water snow'; do
        "$studio" tools/studio.py --size 528 --clear --samples 14 --density .93 \
            --actor "$actor" --clips $group "$@"
    done
done
"$godot" --headless --import
"$studio" - <<'PY'
from pathlib import Path
for name in ['naifu','lili','xingmian']:
    for path in (Path('assets') / name).glob('*/*.png.import'):
        text = path.read_text()
        fixed = text.replace('mipmaps/generate=false','mipmaps/generate=true')
        fixed = fixed.replace('detect_3d/compress_to=1','detect_3d/compress_to=0')
        if text != fixed:
            path.write_text(fixed)
PY
"$godot" --headless --import
