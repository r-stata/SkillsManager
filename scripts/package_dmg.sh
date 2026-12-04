#!/bin/zsh
set -euo pipefail

# 按芯片分别打包：M 系列（arm64）与 Intel（x86_64）
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DIST="$ROOT/dist"
mkdir -p "$DIST"

rm -f "$DIST/Skills_Manager_安装版.dmg" "$DIST/Skills_Manager_开发版.dmg" \
      "$DIST/Skills_Manager_M系列芯片.dmg" "$DIST/Skills_Manager_Intel芯片.dmg"

for ARCH in arm64 x86_64; do
  "$ROOT/build.sh" "$ARCH" "$ROOT/build/$ARCH/Skills Manager.app"

  WORK="$ROOT/build/dmg-$ARCH"
  rm -rf "$WORK"
  mkdir -p "$WORK"

  cp -R "$ROOT/build/$ARCH/Skills Manager.app" "$WORK/"
  ln -s /Applications "$WORK/Applications"

  if [[ "$ARCH" == "arm64" ]]; then
    VOL="Skills Manager Apple Silicon"
    OUT="$DIST/Skills_Manager_AppleSilicon.dmg"
  else
    VOL="Skills Manager Intel"
    OUT="$DIST/Skills_Manager_Intel.dmg"
  fi

  hdiutil create -volname "$VOL" -srcfolder "$WORK" -ov -format UDZO "$OUT"
  echo "已生成：$OUT"
  rm -rf "$WORK"
done
