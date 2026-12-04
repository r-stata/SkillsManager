#!/bin/zsh
set -euo pipefail

# 用法：build.sh [arm64|x86_64] [输出 app 路径]
ROOT="$(cd "$(dirname "$0")" && pwd)"
ARCH="${1:-arm64}"
APP="${2:-$ROOT/Skills Manager.app}"

mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$ROOT/Info.plist" "$APP/Contents/Info.plist"
cp "$ROOT/Resources/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
printf 'APPL????' > "$APP/Contents/PkgInfo"

PLUGINS="/Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/usr/lib/swift/host/plugins"

swiftc -swift-version 5 -O -parse-as-library -plugin-path "$PLUGINS" \
  -target "$ARCH-apple-macosx13.0" \
  "$ROOT/Sources/SkillsManagerApp.swift" \
  "$ROOT/Sources/Models.swift" \
  "$ROOT/Sources/Views.swift" \
  -o "$APP/Contents/MacOS/SkillsManager"

codesign --force --deep --sign - "$APP"
echo "构建完成（$ARCH）：$APP"
