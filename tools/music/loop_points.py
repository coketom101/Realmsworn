"""Loop points for the music (2026-12-06): where each track really starts and ends.

Many tracks have a second or more of silence at the start or the end (one had 7.6 s at its end), so a looping track
went quiet and then started again with a jump; Thomas heard the music "cut off". This finds the silences with
ffmpeg and writes, per track:
  "start":    seconds of silence at the beginning (the first play and every loop skip them, unless the track has
              a loop_offset)
  "loop_end": where the sound ends, when the end is silent (the music player crossfades back before this point)
MusicPlayer (src/ui/music_player.gd) does the looping itself with a short crossfade, so tracks whose ends do not
join up no longer jump.

Usage: python tools/music/loop_points.py      (updates content/base/music.json and content/base/music/*.json)
Needs ffmpeg.
"""
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
NOISE = "-50dB"     # quieter than this counts as silence
MIN_GAP = 0.1       # shortest silence (seconds) worth skipping


def _duration(path):
    out = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(path)],
                         capture_output=True, text=True, check=True).stdout
    return float(out.strip())


def points(path):
    """{"start": s} and/or {"loop_end": e} for one .ogg (empty when neither end is silent)."""
    length = _duration(path)
    log = subprocess.run(["ffmpeg", "-hide_banner", "-i", str(path), "-af", "silencedetect=noise=%s:d=%s" % (NOISE, MIN_GAP),
                          "-f", "null", "-"], capture_output=True, text=True).stderr
    starts = [float(x) for x in re.findall(r"silence_start: (-?[\d.]+)", log)]
    ends = [float(x) for x in re.findall(r"silence_end: ([\d.]+)", log)]
    out = {}
    # silence running from the very beginning
    if starts and starts[0] <= 0.02 and ends:
        if ends[0] < length - 1.0:
            out["start"] = round(ends[0], 2)
    # silence running to the very end (its start has no matching end, or ends at the file's end)
    if starts:
        last = starts[-1]
        if len(ends) < len(starts) or ends[-1] >= length - 0.05:
            if last > out.get("start", 0.0) + 5.0:
                out["loop_end"] = round(last + 0.05, 2)
    return out


def update(doc_path, folder):
    doc = json.loads(doc_path.read_text(encoding="utf-8"))
    changed = 0
    for m in doc["music"]:
        if m.get("loop", True) is False:
            continue   # stingers play once and end on their own
        p = points(folder / m["file"])
        before = (m.get("start"), m.get("loop_end"))
        m.pop("start", None)
        m.pop("loop_end", None)
        m.update(p)
        if (m.get("start"), m.get("loop_end")) != before:
            changed += 1
            print("%-48s %s" % (m["file"], p))
    doc_path.write_text(json.dumps(doc, indent=2, ensure_ascii=False) + "\n", encoding="utf-8", newline="\n")
    return changed


if __name__ == "__main__":
    folder = ROOT / "assets/music"
    files = [ROOT / "content/base/music.json"] + sorted((ROOT / "content/base/music").glob("*.json"))
    n = sum(update(f, folder) for f in files)
    print("%d tracks changed" % n)
    sys.exit(0)
