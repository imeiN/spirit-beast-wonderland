#!/bin/zsh
set -eu
cd "$(dirname "$0")"
if [[ ! -f build/index.wasm || ! -f build/index.pck ]]; then
  mkdir -p build
  touch build/.gdignore
  /opt/homebrew/bin/godot --headless --import --path .
  /opt/homebrew/bin/godot --headless --path . --export-release Web build/index.html
fi
python3 tools/serve.py
