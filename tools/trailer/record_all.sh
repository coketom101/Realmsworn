#!/bin/bash
# Records every shot the trailer uses into <clips dir> (default /tmp/trailer_clips), three Godot runs at a time.
#   tools/trailer/record_all.sh [clips dir]
# Then: python tools/trailer/make_trailer.py <clips dir> out.mp4 --logo <dir> --roster <champions.json> (see its header).
# While recording, UITheme.FONT_SIZE_CACHE_LIMIT is raised in the working copy and put back afterwards: trimming the
# font cache when a screen opens shows every letter as a white box for a few frames on the software renderer
# (Xvfb + llvmpipe), and those frames would end up in the trailer.
set -e
cd "$(dirname "$0")/../.."
OUT=${1:-/tmp/trailer_clips}
mkdir -p "$OUT"
SHOTS="fight juice level_up keywords boss world_map_beyond map_progress reward relic_reward shop constellation cosmetics_pets studio_map power_settings"
sed -i 's/^const FONT_SIZE_CACHE_LIMIT = 120$/const FONT_SIZE_CACHE_LIMIT = 1000000   # trailer recording only/' src/ui/ui_theme.gd
trap 'git checkout -- src/ui/ui_theme.gd' EXIT
record() {
	rm -rf "$OUT/$1"
	timeout 900 xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --audio-driver Dummy --fixed-fps 30 \
		-s tools/trailer/record.gd -- "$1" "$OUT/$1" 1920x1080 > "$OUT/$1.log" 2>&1
	echo "$1: $(ls "$OUT/$1" | wc -l) frames, $(grep -c 'SCRIPT ERROR' "$OUT/$1.log" || true) script errors"
}
export -f record
export OUT
echo $SHOTS | tr ' ' '\n' | xargs -P3 -I{} bash -c 'record {}'
