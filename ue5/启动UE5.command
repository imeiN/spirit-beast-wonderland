#!/bin/bash
set -eu
cd "$(dirname "$0")"
ROOT="${UE_ROOT:-/Users/Shared/Epic Games/UE_5.7}"
if [[ -z "${UE_ROOT:-}" && ! -d "$ROOT" ]]; then ROOT=/Users/Shared/Epic/UE_5.7; fi
if [[ -z "${DEVELOPER_DIR:-}" && -d /Applications/Xcode.app/Contents/Developer ]]; then
  export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
fi
BUILD="$ROOT/Engine/Build/BatchFiles/Mac/Build.sh"
EDITOR="$ROOT/Engine/Binaries/Mac/UnrealEditor.app/Contents/MacOS/UnrealEditor"
PROJECT="$PWD/SpiritBeast.uproject"
missing=0
if ! xcodebuild -version >/dev/null 2>&1; then echo "缺少完整 Xcode，请安装并首次打开 Xcode。"; missing=1; fi
if ! xcrun metal --version >/dev/null 2>&1; then echo "未找到可用的 Metal 编译器，请在 Xcode 设置的 Components 中安装 Metal Toolchain。"; missing=1; fi
if [[ ! -f "$BUILD" || ! -x "$EDITOR" ]]; then echo "未在 $ROOT 检测到 UE 5.7，可通过 UE_ROOT 指定引擎目录。"; missing=1; fi
if [[ ! -s Content/SpiritData/World.json ]]; then echo "缺少内容包，请运行 node Tools/export.mjs。"; missing=1; fi
if (( missing )); then exit 1; fi
if [[ "${1:-}" == --check ]]; then echo '工具链检查通过'; exit 0; fi
/bin/bash "$BUILD" SpiritBeastEditor Mac Development "-Project=$PROJECT" -WaitMutex
if [[ "${1:-}" == --editor ]]; then exec "$EDITOR" "$PROJECT"; fi
exec "$EDITOR" "$PROJECT" -game -windowed -ResX=1440 -ResY=900 -log
