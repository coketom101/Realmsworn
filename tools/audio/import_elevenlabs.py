#!/usr/bin/env python3
"""Bring the ElevenLabs sounds and music (tools/audio/elevenlabs_gen.py) into the game.

Music: every job in tools/audio/jobs/music_full.json (plus the test batch's main theme) whose mp3 exists is loudness
matched to -16 LUFS like the CC0 music, encoded as Ogg Vorbis quality 0 (stereo 44.1 kHz) into assets/music/ai/, and
listed in content/base/music/ai_music.json: a place's map, battle_a/battle_b and boss tracks play there (region_slots
map, battle, boss; battles take turns), and its map track "replaces" the CC0 region tracks of that place (they never
play and phones leave them out). Run tools/music/loop_points.py after this for the start/loop_end points.

Sound effects: every job in tools/audio/jobs/sfx_full.json whose mp3 exists is peak matched (-1 dBFS), made mono and
encoded as Ogg Vorbis quality 2 into assets/sfx/ai/, and listed in assets/sfx/ai/ai_sfx.json (sound name -> files,
several takes rotate). Sound.files_for plays them before the CC0 files and the made-in-code sounds (settings
"sound_style" classic skips them).

Then run `godot --headless --path . --import` for the .import files.
Usage: python tools/audio/import_elevenlabs.py [--raw DIR]
"""
import json, re, subprocess, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
JOBS = Path(__file__).resolve().parent / "jobs"
RAW = Path(sys.argv[sys.argv.index("--raw") + 1]) if "--raw" in sys.argv else Path("/mnt/project-files/audio/elevenlabs/raw")
MUSIC_OUT = ROOT / "assets/music/ai"
SFX_OUT = ROOT / "assets/sfx/ai"
FRAGMENT = ROOT / "content/base/music/ai_music.json"
AUTHOR = "Made for Realmsworn with ElevenLabs"
LICENSE = "ElevenLabs"  # made on a paid plan (commercial use allowed for a free game; tools/validate_content.py)
SOURCE = "https://elevenlabs.io"

# Smaller lands that borrow a bigger one's music (Expansion 1 homelands; the titans' second land; the old base
# adventures' lands, matching their paintings in assets/backgrounds/backgrounds.json "aliases").
ALIASES = {
    "Cinderholt": ["Cinderforge"], "Hollowfen": ["Gallowmere", "Mirelight Fens", "The Rift"],
    "Iron Dominion": ["Greywall", "Ashfall Keep"],
    "Thornwild": ["Oakhallow", "Thornhollow"], "Crimson Reach": ["Varrow Marches"], "Starweald": ["Veilspire"],
    "The Worldspine": ["The Titanfall Steppe"],
}
# Mood words the first CC0 tracks carried beside their region (no adventure or champion is in these lands). They
# don't keep an old track playing once its real regions have new music (2026-12-09: the CC0 Frost, Haunted, Coast,
# War and Desert tracks still took turns with the new map music there).
MOOD_TAGS = {"frost", "haunted", "coast", "depths", "desert", "war"}
USES = {"map": "map", "battle_a": "battle", "battle_b": "battle", "boss": "boss"}
TITLES = {"map": "Exploring", "battle_a": "Battle I", "battle_b": "Battle II", "boss": "Boss"}
CORE_NAMES = {"main_theme": "Main Theme", "menu_alt": "Main Theme (Journey)", "final_boss_1": "Final Boss I",
              "final_boss_2": "Final Boss II", "shop": "Merchant", "healer": "Sanctuary", "event": "A Secret on the Road",
              "victory": "Victory", "defeat": "Defeat"}


def run(*cmd):
    return subprocess.run(cmd, capture_output=True, text=True, check=True)


def encode_music(src, dst):
    run("ffmpeg", "-v", "error", "-y", "-i", str(src), "-af", "loudnorm=I=-16:TP=-1.5:LRA=11", "-ar", "44100", "-ac", "2",
        "-c:a", "libvorbis", "-q:a", "0", str(dst))


def encode_sfx(src, dst, seconds=0.0):
    log = subprocess.run(["ffmpeg", "-hide_banner", "-i", str(src), "-af", "volumedetect", "-f", "null", "-"],
                         capture_output=True, text=True).stderr
    m = re.search(r"max_volume: (-?[\d.]+) dB", log)
    gain = -1.0 - float(m.group(1)) if m else 0.0
    af = f"volume={gain:.2f}dB"
    if 0 < seconds < 0.5:  # the API makes 0.5 s at least: trim very short sounds (hover, xp_tick) with a fade
        af += f",atrim=0:{seconds},afade=t=out:st={seconds * 0.6:.3f}:d={seconds * 0.4:.3f}"
    run("ffmpeg", "-v", "error", "-y", "-i", str(src), "-af", af, "-ar", "44100", "-ac", "1",
        "-c:a", "libvorbis", "-q:a", "2", str(dst))


def old_region_tracks():
    """CC0 tracks that only serve regions (no pool slots), from every base music file except ours."""
    out = []
    for f in [ROOT / "content/base/music.json"] + sorted((ROOT / "content/base/music").glob("*.json")):
        if f == FRAGMENT:
            continue
        for t in json.loads(f.read_text()).get("music", []):
            if t.get("regions") and not t.get("slots"):
                out.append(t)
    return out


def music():
    jobs = json.loads((JOBS / "music_full.json").read_text())["jobs"]
    jobs.insert(0, {"id": "main_theme", "slot": "menu"})
    MUSIC_OUT.mkdir(parents=True, exist_ok=True)
    olds = old_region_tracks()
    rows, done = [], set()
    for j in jobs:
        src = RAW / f"music_{j['id']}.mp3"
        if not src.exists():
            continue
        dst = MUSIC_OUT / f"{j['id']}.ogg"
        if not dst.exists() or dst.stat().st_mtime < src.stat().st_mtime:
            encode_music(src, dst)
        row = {"id": f"base:music_ai_{j['id']}", "author": AUTHOR, "license": LICENSE, "source_url": SOURCE,
               "file": f"ai/{j['id']}.ogg"}
        if "place" in j:
            place, use = j["place"], j["use"]
            row["name"] = f"{place}: {TITLES[use]}"
            row["regions"] = [place] + ALIASES.get(place, [])
            row["region_slots"] = [USES[use]]
            done.add((place, USES[use]))
        else:
            row["name"] = CORE_NAMES.get(j["id"], j["id"].replace("_", " ").title())
            row["slots"] = [j["slot"]]
            if j["slot"] in ("victory", "defeat"):
                row["loop"] = False
        rows.append(row)
    # a place's map track replaces the old CC0 tracks whose every region now has new music for that use
    covered = {}
    for place, use in done:
        for r in [place] + ALIASES.get(place, []):
            covered.setdefault(r.lower(), set()).add(use)
    for row in rows:
        if row.get("region_slots") != ["map"]:
            continue
        lands = [r.lower() for r in row["regions"]]   # the place and the lands that borrow its music
        rep = []
        for t in olds:
            regions = [r.lower() for r in t["regions"] if r.lower() not in MOOD_TAGS]
            uses = t.get("region_slots", ["map"])
            if any(r in lands for r in regions) and all(all(u in covered.get(r, ()) for u in uses) for r in regions):
                rep.append(t["id"])
        if rep:
            row["replaces"] = sorted(rep)
    # keep loop points a previous loop_points.py run wrote
    if FRAGMENT.exists():
        prev = {t["id"]: t for t in json.loads(FRAGMENT.read_text()).get("music", [])}
        for row in rows:
            for k in ("start", "loop_end"):
                if k in prev.get(row["id"], {}):
                    row[k] = prev[row["id"]][k]
    FRAGMENT.write_text(json.dumps({"schema_version": 1, "music": rows}, indent=1) + "\n")
    print(f"music: {len(rows)} tracks, {sum(len(r.get('replaces', [])) for r in rows)} CC0 region tracks replaced")


def sfx():
    jobs = json.loads((JOBS / "sfx_full.json").read_text())["jobs"]
    SFX_OUT.mkdir(parents=True, exist_ok=True)
    sounds = {}
    for j in jobs:
        src = RAW / f"sfx_{j['id']}.mp3"
        if not src.exists():
            continue
        dst = SFX_OUT / f"{j['id']}.ogg"
        if not dst.exists() or dst.stat().st_mtime < src.stat().st_mtime:
            encode_sfx(src, dst, float(j.get("seconds", 0)))
        sounds.setdefault(j["sound"], []).append(f"ai/{j['id']}.ogg")
    (SFX_OUT / "ai_sfx.json").write_text(json.dumps({
        "version": 1, "note": "ElevenLabs sound effects made for Realmsworn (tools/audio/import_elevenlabs.py). "
                              "Sound name -> files (takes rotate). Names without files keep their CC0 or made-in-code sound.",
        "sounds": dict(sorted(sounds.items()))}, indent=1) + "\n")
    print(f"sfx: {len(sounds)} sounds, {sum(len(v) for v in sounds.values())} files")


if __name__ == "__main__":
    if "--sfx-only" not in sys.argv:
        music()
    if "--music-only" not in sys.argv:
        sfx()
