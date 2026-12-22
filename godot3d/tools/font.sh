#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
find data scripts ui -type f \( -name '*.json' -o -name '*.gd' \) -exec cat {} + >"$tmp/chars"
pyftsubset "$1" --text-file="$tmp/chars" --unicodes=U+0020-007E --output-file="$tmp/font.ttf"
fonttools varLib.instancer "$tmp/font.ttf" wght=650 -o data/reader.ttf
