#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
node Tests/content.mjs
temp=$(mktemp -d)
trap 'rm -rf "$temp"' EXIT
"${CXX:-clang++}" -std=c++20 -Wall -Wextra -Werror -ISource/SpiritBeast Tests/check.cpp -o "$temp/check"
"$temp/check" Content/SpiritData/*.sbm
