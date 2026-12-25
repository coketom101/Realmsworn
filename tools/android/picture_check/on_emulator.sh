#!/usr/bin/env bash
# On a running emulator: on_emulator.sh <check.apk> <folder for the results>. Fails unless the picture is whole in the
# gallery and the share sheet is open with it.
set -uo pipefail
APK=$1
OUT=$2
PKG=com.example.picturecheck
mkdir -p "$OUT"
adb install -r "$APK" || exit 1
adb logcat -c
# started by name and waited for ("monkey" also sends a random touch, and right after the emulator's start the home
# screen came back over the app: 2026-12-25)
APP=$(adb shell cmd package resolve-activity --brief -c android.intent.category.LAUNCHER $PKG | tail -1 | tr -d '\r')
for i in $(seq 1 30); do   # the home screen first, or it opens on top of the app
	adb shell dumpsys activity activities | grep -i "ResumedActivity" | grep -qi "launcher" && break
	sleep 2
done
adb shell am start -W -n "$APP"
for i in $(seq 1 45); do
	adb logcat -d > "$OUT/logcat.txt"
	grep -q "PICTURE_CHECK done" "$OUT/logcat.txt" && break
	sleep 2
done
if ! grep -q "PICTURE_CHECK done" "$OUT/logcat.txt"; then
	echo "The app never finished. What the phone says about it:"
	grep -E "AndroidRuntime|FATAL|ActivityTaskManager|ActivityManager.*$PKG|DEBUG   :|lowmemorykiller|godot" "$OUT/logcat.txt" | tail -80
fi
sleep 6
adb exec-out screencap -p > "$OUT/screen.png"
adb logcat -d > "$OUT/logcat.txt"
adb shell dumpsys activity activities > "$OUT/activities.txt"
adb shell content query --uri content://media/external/images/media --projection _display_name:relative_path:_size:is_pending > "$OUT/gallery.txt"
adb shell ls -la /sdcard/Pictures/Realmsworn | tee -a "$OUT/gallery.txt"
adb pull /sdcard/Pictures/Realmsworn "$OUT/pictures" || true
grep "PICTURE_CHECK" "$OUT/logcat.txt"
cat "$OUT/gallery.txt"
# what stands on the share sheet, in words: its title or text, a preview of the picture, apps to send it with
adb shell uiautomator dump /sdcard/sheet.xml > /dev/null
adb pull /sdcard/sheet.xml "$OUT/sheet.xml" > /dev/null
echo "On the sheet:"
grep -oE '(text|resource-id|content-desc)="[^"]+"' "$OUT/sheet.xml" | sort | uniq -c | sort -rn | head -60
grep -iE "ResumedActivity" "$OUT/activities.txt" | head -5
bad=0
for want in "save ok=true" "again ok=true" "share ok=true"; do
	grep -q "PICTURE_CHECK $want" "$OUT/logcat.txt" || { echo "::error::missing: $want"; bad=1; }
done
grep -iE "ResumedActivity" "$OUT/activities.txt" | grep -qiE "chooser|resolver|share" || { echo "::error::the share sheet is not open"; bad=1; }
python3 - "$OUT/pictures" <<'P' || bad=1
import pathlib, sys
from PIL import Image
files = sorted(pathlib.Path(sys.argv[1]).rglob("*.jpg"))
assert len(files) == 2, "expected two pictures, found %s" % files
for f in files:
    im = Image.open(f); im.load()
    assert im.size == (1080, 1350), (f, im.size)
    print("whole:", f.name, im.size, f.stat().st_size)
P
exit $bad
