#!/usr/bin/env bash
# Builds the Android APK: stages a copy of the project (art packed in as plain files, see stage_project.py), imports
# it and exports the "Android" preset as a RELEASE build (not debuggable, so Play Protect does not treat it as a
# developer test build). Set APK_MODE=debug for a debuggable build.
#   tools/android/build_apk.sh [out.apk]
# Phone art (2026-12-06): the card pictures do not fit in a sub-100 MB APK any more, so by default (ART=split) they go
# in realmsworn-<version>-phone-art.pck beside the APK (ART_PCK to name it elsewhere), and the APK carries
# res://art_pack.json naming that file, its SHA-256 and its download address (ART_URL_BASE/v<version>/<file>). The
# game downloads it from the release page or installs it from a file (src/content/art_pack.gd). ART=inside builds
# one APK with all the art, as before (also used for older refs, which can't load a pack).
# Phone music (2026-12-07): the same for the music. By default (MUSIC=split) every track outside assets/music/core goes
# in realmsworn-<version>-phone-music.pck (MUSIC_PCK to name it elsewhere) and the APK carries res://music_pack.json
# (src/content/music_pack.gd); MUSIC=inside keeps all of it in the APK.
# Needs: Godot 4.7.2 (GODOT, default "godot") with its export templates installed, a JDK 17 and an Android SDK with
# build-tools (apksigner) and platform-tools, set in Godot's editor settings or through JAVA_HOME / ANDROID_HOME.
# Signing: tools/android/debug.keystore (password "android", committed on purpose so every build, from CI or a
# laptop, has the same signature and installs over the last one without wiping saves). Release builds are signed
# with that same key unless GODOT_ANDROID_KEYSTORE_RELEASE_PATH/_USER/_PASSWORD name another one (changing the key
# stops updates installing over old builds: see docs/SECURITY_WARNINGS.md first).
set -euo pipefail
GODOT=${GODOT:-godot}
PYTHON=${PYTHON:-python3}
ROOT=$(cd "$(dirname "$0")/../.." && pwd)
STAGE=${STAGE:-$ROOT/build/android_stage}
OUT=${1:-$ROOT/build/android/realmsworn-android.apk}
case "$OUT" in /*) ;; *) OUT="$PWD/$OUT" ;; esac
export GODOT_ANDROID_KEYSTORE_DEBUG_PATH=${GODOT_ANDROID_KEYSTORE_DEBUG_PATH:-$ROOT/tools/android/debug.keystore}
export GODOT_ANDROID_KEYSTORE_DEBUG_USER=${GODOT_ANDROID_KEYSTORE_DEBUG_USER:-androiddebugkey}
export GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD=${GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD:-android}
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=${GODOT_ANDROID_KEYSTORE_RELEASE_PATH:-$GODOT_ANDROID_KEYSTORE_DEBUG_PATH}
export GODOT_ANDROID_KEYSTORE_RELEASE_USER=${GODOT_ANDROID_KEYSTORE_RELEASE_USER:-$GODOT_ANDROID_KEYSTORE_DEBUG_USER}
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=${GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD:-$GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD}
APK_MODE=${APK_MODE:-release}
ART=${ART:-split}
[ -f "$ROOT/src/content/art_pack.gd" ] || ART=inside
case "$ART" in split|inside) ;; *) echo "ART must be split or inside" >&2; exit 1 ;; esac
MUSIC=${MUSIC:-split}
[ -f "$ROOT/src/content/music_pack.gd" ] || MUSIC=inside
case "$MUSIC" in split|inside) ;; *) echo "MUSIC must be split or inside" >&2; exit 1 ;; esac
VERSION=$(sed -n 's/^const VERSION = "\(.*\)"/\1/p' "$ROOT/src/ui/main.gd")
PCK=${ART_PCK:-$(dirname "$OUT")/realmsworn-$VERSION-phone-art.pck}
case "$PCK" in /*) ;; *) PCK="$PWD/$PCK" ;; esac
MPCK=${MUSIC_PCK:-$(dirname "$OUT")/realmsworn-$VERSION-phone-music.pck}
case "$MPCK" in /*) ;; *) MPCK="$PWD/$MPCK" ;; esac
ART_URL_BASE=${ART_URL_BASE:-https://github.com/coketom101/Realmsworn/releases/download}
case "$APK_MODE" in release|debug) ;; *) echo "APK_MODE must be release or debug" >&2; exit 1 ;; esac
mkdir -p "$(dirname "$OUT")"
# res://<kind>_pack.json for src/content/<kind>_pack.gd: the pack's file, exact SHA-256, size and download address.
write_manifest() {
	"$PYTHON" - "$STAGE" "$2" "$VERSION" "$ART_URL_BASE" "$1" <<'PY'
import hashlib, json, os, sys
stage, pck, version, base, kind = sys.argv[1:6]
with open(pck, "rb") as fh:
    sha = hashlib.sha256(fh.read()).hexdigest()
with open(os.path.join(stage, "build_%s_id.txt" % kind)) as fh:
    pack_id = fh.read().strip()
name = os.path.basename(pck)
manifest = {"%s_id" % kind: pack_id, "sha256": sha, "bytes": os.path.getsize(pck), "file": name, "version": version,
            "url": "%s/v%s/%s" % (base.rstrip("/"), version, name)}
with open(os.path.join(stage, "%s_pack.json" % kind), "w") as fh:
    json.dump(manifest, fh, indent="\t")
print("%s pack: %s (%.1f MB, sha256 %s)" % (kind.capitalize(), name, manifest["bytes"] / 1e6, sha[:16]))
PY
}
SPLIT_FLAG=""
[ "$ART" = split ] && SPLIT_FLAG="--split-art"
[ "$MUSIC" = split ] && SPLIT_FLAG="$SPLIT_FLAG --split-music"
"$PYTHON" "$ROOT/tools/android/stage_project.py" "$STAGE" "$ROOT" $SPLIT_FLAG
# The first import can report errors for scripts it has not cached yet; the export below is what must succeed.
"$GODOT" --headless --path "$STAGE" --import > "$STAGE/import.log" 2>&1 || true
ART_PICS=0
if [ "$ART" = split ]; then
	mkdir -p "$(dirname "$PCK")"
	rm -f "$PCK"
	"$GODOT" --headless --path "$STAGE" -s "$ROOT/tools/android/make_art_pack.gd" -- "$PCK" 2>&1 | tee "$STAGE/art_pack.log" | grep -E "ART_PACK|ERROR|not imported" || true
	ART_PICS=$(sed -n 's/^ART_PACK_PICTURES=//p' "$STAGE/art_pack.log")
	if [ ! -s "$PCK" ] || [ "${ART_PICS:-0}" -lt 1 ] || grep -q "were not imported" "$STAGE/art_pack.log"; then
		echo "The art pack failed; see $STAGE/art_pack.log" >&2
		exit 1
	fi
	write_manifest art "$PCK"
fi
if [ "$MUSIC" = split ]; then
	mkdir -p "$(dirname "$MPCK")"
	rm -f "$MPCK"
	"$GODOT" --headless --path "$STAGE" -s "$ROOT/tools/android/make_art_pack.gd" -- "$MPCK" core res://assets/music 2>&1 | tee "$STAGE/music_pack.log" | grep -E "ART_PACK|ERROR|not imported" || true
	MUSIC_TRACKS=$(sed -n 's/^ART_PACK_PICTURES=//p' "$STAGE/music_pack.log")
	if [ ! -s "$MPCK" ] || [ "${MUSIC_TRACKS:-0}" -lt 1 ] || grep -q "were not imported" "$STAGE/music_pack.log"; then
		echo "The music pack failed; see $STAGE/music_pack.log" >&2
		exit 1
	fi
	write_manifest music "$MPCK"
fi
"$GODOT" --headless --path "$STAGE" --export-$APK_MODE "Android" "$OUT" 2>&1 | tee "$STAGE/export.log" | grep -vE "^ADDING:|^\s*$" || true
if [ ! -s "$OUT" ]; then
	echo "APK export failed; see $STAGE/export.log" >&2
	exit 1
fi
# The pictures must be inside (a missing art folder would silently fall back to drawn art); with ART=split only the
# keyword icons are.
PICS=$(unzip -l "$OUT" | grep -cE "assets/art/.*\.(jpg|png|webp)\.import$" || true)
if command -v apksigner > /dev/null; then
	apksigner verify --print-certs "$OUT" | grep -m1 "certificate SHA-256" || true
fi
# A release APK must not be debuggable (Play Protect is warier of debuggable apps). Checked when aapt is around.
AAPT=$(command -v aapt || ls "${ANDROID_HOME:-${ANDROID_SDK_ROOT:-/nonexistent}}"/build-tools/*/aapt 2>/dev/null | tail -1 || true)
if [ "$APK_MODE" = release ] && [ -n "$AAPT" ] && "$AAPT" dump badging "$OUT" 2>/dev/null | grep -q "application-debuggable"; then
	echo "The release APK is marked debuggable" >&2
	exit 1
fi
echo "Built $OUT ($(du -h "$OUT" | cut -f1), $PICS pictures)"
if [ "$PICS" -lt 1 ]; then
	echo "The APK has no art pictures" >&2
	exit 1
fi
if [ "$ART" = split ]; then
	unzip -l "$OUT" > "$STAGE/apk_files.txt"   # (not grep -q on a pipe: with pipefail, unzip's SIGPIPE fails the check)
	if ! grep -q "assets/art_pack.json" "$STAGE/apk_files.txt"; then
		echo "The APK has no art_pack.json" >&2
		exit 1
	fi
	if grep -qE "assets/art/cards/" "$STAGE/apk_files.txt"; then
		echo "Card pictures ended up in the APK although they are in the art pack" >&2
		exit 1
	fi
	echo "Built $PCK ($(du -h "$PCK" | cut -f1), $ART_PICS pictures): publish it beside the APK"
	# Phones download the whole pack again whenever the art changes: Thomas chose sharp pictures at
	# about 290 MB (3.0.1, 2026-12-23) and champion faces of about 75 MB on top (2026-12-25), so the line only catches surprises. Past the line
	# the build goes on, but says so (as a warning on the GitHub run too); see MOBILE_WIDTH in stage_project.py.
	PCK_MB=$(( $(stat -c %s "$PCK") / 1000000 ))
	if [ "$PCK_MB" -ge "${ART_PACK_WARN_MB:-420}" ]; then
		echo "::warning::The phone art pack is $PCK_MB MB (line: ${ART_PACK_WARN_MB:-420} MB). Look at the widths in tools/android/stage_project.py before the next release."
	fi
fi
if [ "$MUSIC" = split ]; then
	unzip -l "$OUT" > "$STAGE/apk_files.txt"
	if ! grep -q "assets/music_pack.json" "$STAGE/apk_files.txt"; then
		echo "The APK has no music_pack.json" >&2
		exit 1
	fi
	if ! grep -qE "assets/assets/music/core/.*\.ogg\.import" "$STAGE/apk_files.txt"; then
		echo "The core music is missing from the APK (the game would be silent without the music pack)" >&2
		exit 1
	fi
	if grep -qE "assets/assets/music/(ai|regions)/" "$STAGE/apk_files.txt"; then
		echo "Music ended up in the APK although it is in the music pack" >&2
		exit 1
	fi
	echo "Built $MPCK ($(du -h "$MPCK" | cut -f1), $MUSIC_TRACKS tracks): publish it beside the APK"
fi
