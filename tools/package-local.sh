#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
version=0.30.0
node_version=24.19.0
dest="out/精灵公寓-$version-本机版"
mkdir -p "$dest/runtime" "$dest/server" .tools
test -d "out/精灵公寓.app"
for arch in arm64 x64; do
  if [ "$arch" = arm64 ]; then
    hash=8294b7aa9b03997481c06babf1e8b270c859358f27da57a11509afe537ac381d
  else
    hash=d1b5e999db158c62fe8f7267a4476b035d8bd93b1a605bac24a3f0dd166e3316
  fi
  name="node-v$node_version-darwin-$arch"
  archive=".tools/$name.tar.gz"
  if [ ! -f "$archive" ]; then
    curl -fsSL --retry 2 "https://nodejs.org/dist/v$node_version/$name.tar.gz" -o "$archive"
  fi
  echo "$hash  $archive" | shasum -a 256 -c -
  tar -xOf "$archive" "$name/bin/node" > "$dest/runtime/node-$arch"
  tar -xOf "$archive" "$name/LICENSE" > "$dest/runtime/LICENSE-$arch"
  chmod +x "$dest/runtime/node-$arch"
done
cp server/{main,planet,local}.mjs "$dest/server/"
cp server/启动星球广场.command "$dest/"
cp server/试玩说明.txt "$dest/"
ditto out/精灵公寓.app "$dest/精灵公寓.app"
codesign --verify --deep --strict "$dest/精灵公寓.app"
ditto -c -k --sequesterRsrc --keepParent "$dest" "$dest.zip"
COPYFILE_DISABLE=1 tar -czf "out/gamecute-server-$version.tar.gz" server/{main.mjs,planet.mjs,main.test.mjs,README.md,Dockerfile,compose.yaml,.dockerignore}
du -h "$dest.zip" "out/gamecute-server-$version.tar.gz"
