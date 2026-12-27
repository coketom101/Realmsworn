#!/usr/bin/env bash
# Builds the Windows game folder and zip from the project: Realmsworn.exe + .pck (base content, bundled
# packs, scripts) with the art folder beside the .exe (art/ has a .gdignore, so it is never inside the PCK;
# ArtFolder looks beside the .exe first). Needs Godot 4.7.2 and its Windows export templates installed, and Python 3
# with Pillow for the pictures (tools/windows/pc_art.py).
# Usage: tools/windows/build_windows.sh [godot binary] [out dir]   ->  <out dir>/realmsworn-<version>-windows.zip
# PC music and sounds (2026-12-08): by default (AUDIO=split) the music outside assets/music/core and the keyword,
# region and champion sounds go in <out dir>/realmsworn-<version>-pc-audio.pck beside the zip (publish both), and
# the build carries res://music_pack.json naming it (src/content/music_pack.gd; plan in tools/windows/pc_audio.py).
# The retired CC0 region tracks are left out of both. AUDIO=inside keeps all the audio in the .pck as before.
# PC card art (2026-12-08): by default (ART=split) every picture folder but art/keywords goes in
# <out dir>/realmsworn-<version>-pc-art.zip beside the zip (publish it too; tools/windows/pc_art_pack.py), and the
# build carries res://pc_art.json + res://pc_art_index.json so the game can download it and, after an update, fetch
# only the pictures that changed (src/content/pc_art.gd). The pictures must come out byte-identical from build to
# build for that: keep Pillow pinned in the workflows. ART=inside ships every picture in the zip as before.
# One download again (2026-12-09, Thomas: "i want the art to be allready in the game instand of be spared it should
# not be a 1 gig to download images"; he chose "Sharp"): ART=inside and AUDIO=inside are the defaults, and the
# pictures are WebP at q80 shrunk to PC_ART_WIDTHS (cards 528 px, powers/relics/items 384; the big screen pictures
# keep their size): the art takes ~0.6 GB instead of 1.35 GB and the zip ~0.75 GB with all music and sounds. Only the
# retired music tracks are left out. A game that downloaded the art or the audio pack lets them go at start-up
# (PcArt.drop_download, MusicPack.mount_installed). ART=split / AUDIO=split still make the separate downloads.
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
AUDIO=${AUDIO:-inside}
[ -f src/content/music_pack.gd ] || AUDIO=inside
case "$AUDIO" in split|inside) ;; *) echo "AUDIO must be split or inside" >&2; exit 1 ;; esac
ART=${ART:-inside}
[ -f src/content/pc_art.gd ] || ART=inside
case "$ART" in split|inside) ;; *) echo "ART must be split or inside" >&2; exit 1 ;; esac
AZIP="$OUT/realmsworn-${VERSION}-pc-art.zip"
case "$AZIP" in /*) ;; *) AZIP="$PWD/$AZIP" ;; esac
APCK="$OUT/realmsworn-${VERSION}-pc-audio.pck"
case "$APCK" in /*) ;; *) APCK="$PWD/$APCK" ;; esac
URL_BASE=${ART_URL_BASE:-https://github.com/coketom101/Realmsworn/releases/download}
PY="${PYTHON:-python3}"
rm -rf "$DIR" "$OUT/$NAME.zip" "$APCK" "$AZIP"
mkdir -p "$DIR"
# The output folder usually sits inside the project, where the export's import step made an .import file beside every
# picture in it (and spent minutes importing them): 16,449 useless files that took the 3.3 zip to 32,910 files.
touch "$OUT/.gdignore"
WORK=$(mktemp -d)
cp export_presets.cfg "$WORK/export_presets.cfg"
# The export filters, res://music_pack.json and res://pc_art*.json are only for this build: put them back whatever
# happens.
restore() { cp "$WORK/export_presets.cfg" export_presets.cfg; rm -f music_pack.json pc_art.json pc_art_index.json art_count.json; rm -rf "$WORK"; }
trap restore EXIT
if [ "$AUDIO" = split ]; then
  "$PY" tools/windows/pc_audio.py plan . "$WORK"
  "$PY" tools/windows/pc_audio.py exclude export_presets.cfg "$WORK/excludes.txt"
else
  "$PY" tools/windows/pc_audio.py retired . "$WORK/excludes.txt"
  "$PY" tools/windows/pc_audio.py exclude export_presets.cfg "$WORK/excludes.txt"
fi
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
if [ "$AUDIO" = split ]; then
  "$GODOT" --headless --path . -s tools/android/make_art_pack.gd -- "$APCK" "list=$WORK/pack_list.txt" > "$WORK/pack.log" 2>&1 || true
  WANT=$(grep -c . "$WORK/pack_list.txt")
  GOT=$(sed -n 's/^ART_PACK_PICTURES=//p' "$WORK/pack.log")
  if [ ! -s "$APCK" ] || [ "${GOT:-0}" != "$WANT" ] || grep -q "not imported" "$WORK/pack.log"; then
    cat "$WORK/pack.log" >&2
    echo "The PC audio pack failed ($GOT of $WANT files)" >&2
    exit 1
  fi
  "$PY" tools/windows/pc_audio.py manifest "$APCK" "$WORK" "$VERSION" "$URL_BASE" music_pack.json
fi
# Every art kind ArtFolder reads (cards, relics, powers, items, adventures, keywords, ...). PC_ART=copy ships them
# as they are in git (2.6's art download did: 1.35 GB). PC_ART=webp (the default inside the zip) saves the JPEG
# pictures as WebP q80 (tools/windows/pc_art.py, needs Pillow), scaled down to PC_ART_WIDTHS. Card pictures are
# drawn at most ~350 px wide outside the full card view, which draws ~680 px at 1080p: 528 px looked the same side
# by side (/mnt/project-files/pc-art-size). Lanczos shrink, so no grain.
if [ "$ART" = inside ]; then
  PC_ART=${PC_ART:-webp}
  PC_ART_WIDTHS=${PC_ART_WIDTHS-cards:528,powers:384,relics:384,items:384}
fi
if [ "${PC_ART:-copy}" = "copy" ]; then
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
if [ "$ART" = split ]; then
  "$PY" tools/windows/pc_art_pack.py "$DIR/art" "$AZIP" . "$VERSION" "$URL_BASE"
fi
# How many pictures of each kind stand beside the game, so it can say so when an unpacking tool left some out
# (PcArt.short_of; Thomas's 3.3 had no pictures at all).
"$PY" tools/windows/pc_art_count.py write "$DIR/art" art_count.json
"$GODOT" --headless --path . --export-release "Windows Desktop" "$DIR/Realmsworn.exe"
test -s "$DIR/Realmsworn.exe" && test -s "$DIR/Realmsworn.pck"
restore
trap - EXIT
sed "s/@VERSION@/$VERSION/g" tools/windows/HOW_TO_RUN.txt | sed 's/$/\r/' > "$DIR/HOW TO RUN.txt"
cp assets/fonts/Cinzel-OFL.txt "$DIR/Cinzel-OFL.txt"
"$PY" tools/windows/pc_art_count.py check "$DIR"
(cd "$OUT" && rm -f "$NAME.zip" && zip -qr "$NAME.zip" "$NAME")
echo "Built $OUT/$NAME.zip ($(du -h "$OUT/$NAME.zip" | cut -f1))"
if [ "$ART" = split ]; then
  echo "Built $AZIP ($(du -h "$AZIP" | cut -f1)): publish it beside the zip"
fi
if [ "$AUDIO" = split ]; then
  echo "Built $APCK ($(du -h "$APCK" | cut -f1)): publish it beside the zip"
fi
