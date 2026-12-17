#!/bin/bash
set -eu
cd "$(dirname "$0")"
arch="$(uname -m)"
if [ "$arch" = x86_64 ]; then arch=x64; fi
exec "./runtime/node-$arch" server/local.mjs "$@"
