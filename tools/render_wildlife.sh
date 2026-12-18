#!/bin/bash
# Four seasonal species, each with three age-specific models.
set -eu
cd "$(dirname "$0")/.."
studio="${STUDIO_PYTHON:-.tools/studio/bin/python}"
godot="${GODOT:-.tools/Godot.app/Contents/MacOS/Godot}"
render_age() {
    "$studio" tools/studio.py --traveller "$1" --size 352 --clear --samples 8 --density .66 --out assets/wild --clips idle blink cheer turn move sit nap taste "${@:2}"
}
actors=( {15..26} )
if [[ -n ${WILD_ACTORS:-} ]]; then read -r -a actors <<< "$WILD_ACTORS"; fi
for id in "${actors[@]}"; do
    render_age "$id" "$@"
done
if [[ ${SKIP_IMPORT:-0} == 1 ]]; then exit 0; fi
"$godot" --headless --import
"$studio" - <<'PY'
from pathlib import Path
for p in Path('assets/wild').glob('*/*/*.png.import'):
    s=p.read_text()
    updated=s.replace('mipmaps/generate=false','mipmaps/generate=true').replace('detect_3d/compress_to=1','detect_3d/compress_to=0')
    if updated!=s: p.write_text(updated)
PY
"$godot" --headless --import
