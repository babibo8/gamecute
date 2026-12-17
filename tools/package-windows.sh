#!/bin/bash
# Build Windows x64 on macOS. Keep binary dependencies in the ignored tools directory.
set -eu
cd "$(dirname "$0")/.."
mkdir -p .tools/templates out
touch .tools/.gdignore out/.gdignore
godot="${GODOT:-.tools/Godot.app/Contents/MacOS/Godot}"
name=GameCute-0.17.0-Windows-x64
dest="out/$name"
mkdir -p "$dest/runtime" "$dest/server"
fetch() {
  if [ ! -f "$1" ]; then
    curl -fsSL --retry 2 "$2" -o "$1.part"
    mv "$1.part" "$1"
  fi
  echo "$3  $1" | shasum -a 256 -c -
}
toolchain="$PWD/.tools/llvmwin"
if [ ! -x "$toolchain/bin/x86_64-w64-mingw32-clang++" ]; then
  fetch .tools/llvmwin.tar.xz https://github.com/mstorsjo/llvm-mingw/releases/download/20261215/llvm-mingw-20261215-ucrt-macos-universal.tar.xz \
    b4351e7d29b9b0a706802a29e9006b0c617e06608d8d781d521d463c783bf46c
  mkdir -p "$toolchain"
  tar -xf .tools/llvmwin.tar.xz -C "$toolchain" --strip-components=1
fi
template=templates/windows_release_x86_64.exe
if [ ! -f ".tools/$template" ]; then
  fetch .tools/godot-4.5.1.tpz https://github.com/godotengine/godot-builds/releases/download/4.5.1-stable/Godot_v4.5.1-stable_export_templates.tpz \
    1998af37f1387684e2c211cdb483daf492fc64dc6b12096bddcdca25b6910c86
  unzip -p .tools/godot-4.5.1.tpz "$template" > ".tools/$template"
fi
echo "78ccc576e8f8bffd7ef6ad6f36ebd72a41e609a1052225a55b3407c96ea84065  .tools/$template" | shasum -a 256 -c -
runtime=node-v24.19.0-win-x64
fetch ".tools/$runtime.zip" "https://nodejs.org/dist/v24.19.0/$runtime.zip" \
  57f71ab3652e797d84acddc79c81cc9ff1c6ddb2a1974cdb83f00fee9bff4c73
if [ ! -d .tools/godot-cpp ] || [ ! -x .tools/venv/bin/scons ] || [ ! -f bin/liblife.dylib ]; then
  ./build.sh
fi
.tools/venv/bin/scons -j6 platform=windows arch=x86_64 use_mingw=yes use_llvm=yes \
  mingw_prefix="$toolchain" lto=none target=template_release build_profile="$PWD/native/profile.json"
"$godot" --headless --import
"$godot" --headless --export-release Windows "$dest/GameCute.exe"
"$toolchain/bin/llvm-objdump" -p "$dest/liblife.dll" | grep -w life_init
unzip -p ".tools/$runtime.zip" "$runtime/node.exe" > "$dest/runtime/node.exe"
unzip -p ".tools/$runtime.zip" "$runtime/LICENSE" > "$dest/runtime/LICENSE-node.txt"
cp "$toolchain/LICENSE.TXT" "$dest/runtime/LICENSE-llvm.txt"
cp .tools/godot-cpp/LICENSE.md "$dest/runtime/LICENSE-godot-cpp.txt"
cp server/{main,planet,local}.mjs "$dest/server"
python3 - "$dest" <<'PY'
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED
import sys
root = Path(sys.argv[1])
for source, target, encoding in [('Start-Game.cmd','Start-Game.cmd','ascii'),('试玩说明.txt','ReadMe.txt','utf-8-sig')]:
    text = (Path('server') / source).read_text(encoding='utf-8')
    (root / target).write_bytes(text.replace('\n','\r\n').encode(encoding))
files = ['Start-Game.cmd','ReadMe.txt','GameCute.exe','GameCute.pck','liblife.dll',
         'server/main.mjs','server/planet.mjs','server/local.mjs','runtime/node.exe',
         'runtime/LICENSE-node.txt','runtime/LICENSE-llvm.txt','runtime/LICENSE-godot-cpp.txt']
archive = root.parent / (root.name + '.zip')
with ZipFile(archive,'w',ZIP_DEFLATED,compresslevel=5) as z:
    for name in files:
        assert (root / name).stat().st_size > 0, name
        z.write(root / name, root.name + '/' + name)
with ZipFile(archive) as z:
    assert z.testzip() is None
print(archive, archive.stat().st_size, 'bytes, CRC OK')
PY
