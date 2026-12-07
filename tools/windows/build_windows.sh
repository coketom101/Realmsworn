#!/usr/bin/env bash
# Builds the Windows game folder and zip from the project: Realmsworn.exe + .pck (base content, bundled
# packs, scripts) with the art folder beside the .exe (art/ has a .gdignore, so it is never inside the PCK;
# ArtFolder looks beside the .exe first). Needs Godot 4.7.2 and its Windows export templates installed, and Python 3
# with Pillow for the pictures (tools/windows/pc_art.py).
# Usage: tools/windows/build_windows.sh [godot binary] [out dir]   ->  <out dir>/realmsworn-<version>-windows.zip
set -euo pipefail
GODOT="${1:-godot}"
OUT="${2:-build}"
cd "$(dirname "$0")/../.."
VERSION=$(sed -n 's/^const VERSION = "\(.*\)"/\1/p' src/ui/main.gd)
PROJECT_VERSION=$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot)
if [ "$VERSION" != "$PROJECT_VERSION" ]; then
  echo "VERSION in main.gd ($VERSION) and config/version in project.godot ($PROJECT_VERSION) differ" >&2
  exit 1
fi
NAME="realmsworn-${VERSION}-windows"
DIR="$OUT/$NAME"
rm -rf "$DIR" "$OUT/$NAME.zip"
mkdir -p "$DIR"
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . --export-release "Windows Desktop" "$DIR/Realmsworn.exe"
test -s "$DIR/Realmsworn.exe" && test -s "$DIR/Realmsworn.pck"
# Every art kind ArtFolder reads (cards, relics, powers, items, adventures, keywords, ...), with the JPEG pictures
# saved as same-size WebP (about two thirds of the bytes, no visible change; tools/windows/pc_art.py, needs Pillow).
# PC_ART=copy ships the pictures as they are in git; PC_ART_WIDTHS=cards:576,powers:400 would also scale kinds down.
if [ "${PC_ART:-webp}" = "copy" ]; then
  mkdir -p "$DIR/art"
  cp art/README.txt "$DIR/art/"
  for src in art/*/; do
    kind=$(basename "$src")
    mkdir -p "$DIR/art/$kind"
    cp "$src"* "$DIR/art/$kind/" 2>/dev/null || true
  done
else
  "${PYTHON:-python3}" tools/windows/pc_art.py art "$DIR/art" ${PC_ART_WIDTHS:+--max-width=$PC_ART_WIDTHS}
fi
sed "s/@VERSION@/$VERSION/g" tools/windows/HOW_TO_RUN.txt | sed 's/$/\r/' > "$DIR/HOW TO RUN.txt"
cp assets/fonts/Cinzel-OFL.txt "$DIR/Cinzel-OFL.txt"
(cd "$OUT" && rm -f "$NAME.zip" && zip -qr "$NAME.zip" "$NAME")
echo "Built $OUT/$NAME.zip ($(du -h "$OUT/$NAME.zip" | cut -f1))"
