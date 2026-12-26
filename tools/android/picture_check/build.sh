#!/usr/bin/env bash
# Builds the picture check's APK (x86_64, for an emulator): tools/android/picture_check/build.sh <folder> <out.apk>
set -euo pipefail
GODOT=${GODOT:-godot}
ROOT=$(cd "$(dirname "$0")/../../.." && pwd)
DIR=$1
OUT=$(realpath -m "$2")
mkdir -p "$DIR/src/save" "$(dirname "$OUT")"
cp "$ROOT/src/save/picture_share.gd" "$DIR/src/save/"
cp "$ROOT/tools/android/picture_check/check.gd" "$DIR/"
cat > "$DIR/project.godot" <<'P'
config_version=5
[application]
config/name="Picture check"
run/main_scene="res://main.tscn"
[rendering]
renderer/rendering_method="gl_compatibility"
renderer/rendering_method.mobile="gl_compatibility"
textures/vram_compression/import_etc2_astc=true
P
cat > "$DIR/main.tscn" <<'P'
[gd_scene load_steps=2 format=3]
[ext_resource type="Script" path="res://check.gd" id="1"]
[node name="Check" type="Node"]
script = ExtResource("1")
P
cat > "$DIR/export_presets.cfg" <<'P'
[preset.0]
name="Android"
platform="Android"
runnable=true
export_filter="all_resources"
include_filter=""
exclude_filter=""
export_path=""
[preset.0.options]
gradle_build/use_gradle_build=false
architectures/armeabi-v7a=false
architectures/arm64-v8a=false
architectures/x86=false
architectures/x86_64=true
package/unique_name="com.example.picturecheck"
package/name="Picture check"
P
export GODOT_ANDROID_KEYSTORE_DEBUG_PATH="$ROOT/tools/android/debug.keystore"
export GODOT_ANDROID_KEYSTORE_DEBUG_USER=androiddebugkey GODOT_ANDROID_KEYSTORE_DEBUG_PASSWORD=android
"$GODOT" --headless --path "$DIR" --import || true
"$GODOT" --headless --path "$DIR" --export-debug "Android" "$OUT"
test -s "$OUT"
