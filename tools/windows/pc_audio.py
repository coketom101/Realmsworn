"""PC music and sounds as a separate download (2026-12-08, Thomas: "add the music and sound file spared download
from pc"). The Windows zip was about 1 GB and grew with every batch; the phones already download their music apart
(src/content/music_pack.gd, PR 206). The PC build now does the same with its full-quality files:

  * stays in the build: assets/music/core (one track for every moment, so the game is never silent) and every
    sound effect that has no ":" in its name (clicks, attacks, blocks, shop, level-up...: the CC0 files and the
    ElevenLabs takes in assets/sfx/ai that the menus and battles use all the time);
  * goes in realmsworn-<version>-pc-audio.pck beside the zip: every other music folder (the ElevenLabs region music,
    CC0 alternates and regional tracks) and the ElevenLabs keyword, region and champion sounds ("kw:", "theme:",
    "champ:"). Until the pack is in, those sounds use their made-in-code versions (src/ui/sound_map.gd);
  * in neither: the music tracks another track "replaces" (the retired CC0 region tracks): the game never plays
    them (MusicLibrary.retired). Their entries stay in the music lists.

tools/windows/build_windows.sh runs this:
  python tools/windows/pc_audio.py plan <project dir> <work dir>
      writes <work dir>/pack_list.txt (res:// paths for tools/android/make_art_pack.gd list=), excludes.txt (export
      filters for the Windows preset), audio_id.txt, and prints a summary
  python tools/windows/pc_audio.py exclude <export_presets.cfg> <excludes.txt>
      adds the filters to the "Windows Desktop" preset's exclude_filter (the build puts the file back afterwards)
  python tools/windows/pc_audio.py retired <project dir> <out excludes.txt>
      AUDIO=inside (the default since 2026-12-09): export filters for the retired tracks only, so the one zip holds
      every other track and sound
  python tools/windows/pc_audio.py manifest <pack.pck> <work dir> <version> <url base> <out music_pack.json>
      res://music_pack.json for src/content/music_pack.gd: the pack's id, exact SHA-256, size and download address
"""
import glob
import hashlib
import json
import os
import re
import sys

MUSIC = "assets/music"
SFX_AI = "assets/sfx/ai"
KEEP_MUSIC = {"core"}          # music folders that stay in the build
FORMAT = 1                     # raise when the packing rules change (a new id makes PCs fetch the pack again)


def _read(path):
    with open(path, encoding="utf-8") as fh:
        return json.load(fh)


def music_lists(project):
    files = [os.path.join(project, "content", "base", "music.json")]
    files += sorted(glob.glob(os.path.join(project, "content", "base", "music", "*.json")))
    return [f for f in files if os.path.exists(f)]


def retired_files(project):
    """Music files (relative to assets/music) of the tracks another track replaces."""
    tracks = {}
    for f in music_lists(project):
        for t in _read(f).get("music", []):
            tracks[t.get("id")] = t
    gone = set()
    for t in tracks.values():
        gone.update(t.get("replaces", []))
    return sorted({tracks[i]["file"] for i in gone if i in tracks and tracks[i].get("file")})


def packed_sfx(project):
    """The ElevenLabs sounds (relative to assets/sfx) whose names have a ":" (keyword, region, champion sounds),
    minus any file that a plain-named sound uses too."""
    path = os.path.join(project, SFX_AI, "ai_sfx.json")
    if not os.path.exists(path):
        return []
    sounds = _read(path).get("sounds", {})
    named, plain = set(), set()
    for name, files in sounds.items():
        (named if ":" in name else plain).update(files)
    return sorted(f for f in named - plain if os.path.exists(os.path.join(project, "assets", "sfx", f)))


def plan(project):
    """{"pack": [res:// paths], "drop": [res:// paths], "excludes": [filters], "keep_music": [...]}"""
    project = os.path.abspath(project)
    music_root = os.path.join(project, MUSIC)
    retired = set(retired_files(project))
    folders = sorted(d for d in os.listdir(music_root) if os.path.isdir(os.path.join(music_root, d)))
    pack, drop, excludes = [], [], []
    for d in folders:
        oggs = sorted(f for f in os.listdir(os.path.join(music_root, d)) if f.endswith(".ogg"))
        if not oggs:
            continue
        for f in oggs:
            rel = "%s/%s" % (d, f)
            if rel in retired:
                drop.append("res://%s/%s" % (MUSIC, rel))
            elif d not in KEEP_MUSIC:
                pack.append("res://%s/%s" % (MUSIC, rel))
        if d not in KEEP_MUSIC:
            excludes.append("%s/%s/*" % (MUSIC, d))
        else:
            excludes += ["%s/%s*" % (MUSIC, r) for r in sorted(retired) if r.startswith(d + "/")]
    sfx = packed_sfx(project)
    pack += ["res://assets/sfx/%s" % f for f in sfx]
    # one filter per name start ("ai/kw_", "ai/champ_", ...), checked below against the sounds that stay
    starts = sorted({re.match(r"(.*?_)", os.path.basename(f)).group(1) if "_" in os.path.basename(f)
                     else os.path.basename(f) for f in sfx})
    staying = sorted(set(f for f in os.listdir(os.path.join(project, SFX_AI)) if f.endswith(".ogg"))
                     - {os.path.basename(f) for f in sfx}) if os.path.isdir(os.path.join(project, SFX_AI)) else []
    for s in starts:
        if any(f.startswith(s) for f in staying):
            excludes += ["%s/%s*" % (SFX_AI, os.path.basename(f)) for f in sfx if os.path.basename(f).startswith(s)]
        else:
            excludes.append("%s/%s*" % (SFX_AI, s))
    return {"pack": pack, "drop": drop, "excludes": excludes,
            "keep_music": sorted(KEEP_MUSIC & set(folders))}


def retired_excludes(project):
    """Export filters that leave out only the retired tracks (and their .import files)."""
    return ["%s/%s*" % (MUSIC, r) for r in sorted(set(retired_files(os.path.abspath(project))))]


def _fnmatch(path, pattern):
    """Godot's String.matchn for export filters: * matches anything (also "/"), ? one character."""
    rx = "".join(".*" if c == "*" else "." if c == "?" else re.escape(c) for c in pattern)
    return re.fullmatch(rx, path, re.IGNORECASE) is not None


def excluded(path, excludes):
    """Whether a project path (no res://) is left out of the export by these filters."""
    return any(_fnmatch(path, p) or _fnmatch(os.path.basename(path), p) for p in excludes)


def check(project, p):
    """Problems with a plan: a packed or dropped file the filters keep, a kept file they drop, no core music."""
    project = os.path.abspath(project)
    out = []
    leaving = {x[len("res://"):] for x in p["pack"] + p["drop"]}
    for root in (MUSIC, "assets/sfx"):
        for folder, _dirs, files in os.walk(os.path.join(project, root)):
            for f in files:
                if not f.endswith(".ogg"):
                    continue
                rel = os.path.relpath(os.path.join(folder, f), project).replace(os.sep, "/")
                gone = excluded(rel, p["excludes"])
                if rel in leaving and not gone:
                    out.append("would still be in the build: " + rel)
                if rel not in leaving and gone:
                    out.append("would be lost (in neither the build nor the pack): " + rel)
    if not p["keep_music"]:
        out.append("no core music stays in the build")
    return out


def audio_id(project, p):
    """A name for this pack: changes when a packed file or the packing rules change, so an update that keeps the
    same music keeps the installed pack."""
    h = hashlib.sha256()
    h.update(("pc-audio/%d" % FORMAT).encode())
    for res in p["pack"]:
        rel = res[len("res://"):]
        h.update(rel.encode() + b"\0")
        with open(os.path.join(project, rel), "rb") as fh:
            h.update(hashlib.sha256(fh.read()).digest())
    return h.hexdigest()


def add_excludes(presets_path, excludes, preset="Windows Desktop"):
    with open(presets_path, encoding="utf-8") as fh:
        text = fh.read()
    blocks = re.split(r"(?m)^(?=\[preset\.\d+\]\s*$)", text)
    done = False
    for i, block in enumerate(blocks):
        if not re.search(r'(?m)^name="%s"\s*$' % re.escape(preset), block):
            continue
        def add(m):
            old = m.group(1)
            return 'exclude_filter="%s"' % (old + (", " if old else "") + ", ".join(excludes))
        blocks[i], n = re.subn(r'(?m)^exclude_filter="(.*)"$', add, block, count=1)
        done = n == 1
    if not done:
        sys.exit("pc_audio.py: no %s preset with an exclude_filter in %s" % (preset, presets_path))
    with open(presets_path, "w", encoding="utf-8", newline="\n") as fh:
        fh.write("".join(blocks))


def manifest(pck, audio, version, url_base):
    with open(pck, "rb") as fh:
        sha = hashlib.sha256(fh.read()).hexdigest()
    name = os.path.basename(pck)
    return {"music_id": audio, "sha256": sha, "bytes": os.path.getsize(pck), "file": name, "version": version,
            "url": "%s/v%s/%s" % (url_base.rstrip("/"), version, name),
            # PC words and rules in the game: the pack also holds sounds, and a PC fetches a newer pack by itself
            "sounds": True, "auto_update": True}


def _size(project, paths):
    return sum(os.path.getsize(os.path.join(project, x[len("res://"):])) for x in paths)


def main(argv):
    if len(argv) >= 3 and argv[0] == "plan":
        project, work = os.path.abspath(argv[1]), argv[2]
        os.makedirs(work, exist_ok=True)
        p = plan(project)
        problems = check(project, p)
        if problems:
            sys.exit("pc_audio.py:\n  " + "\n  ".join(problems[:20]))
        with open(os.path.join(work, "pack_list.txt"), "w", newline="\n") as fh:
            fh.write("\n".join(p["pack"]) + "\n")
        with open(os.path.join(work, "excludes.txt"), "w", newline="\n") as fh:
            fh.write("\n".join(p["excludes"]) + "\n")
        with open(os.path.join(work, "audio_id.txt"), "w", newline="\n") as fh:
            fh.write(audio_id(project, p) + "\n")
        music = [x for x in p["pack"] if x.startswith("res://" + MUSIC)]
        print("PC audio pack: %d music tracks (%.1f MB) and %d sounds (%.1f MB); %d retired tracks left out (%.1f MB)"
              % (len(music), _size(project, music) / 1e6, len(p["pack"]) - len(music),
                 _size(project, [x for x in p["pack"] if x not in music]) / 1e6, len(p["drop"]),
                 _size(project, p["drop"]) / 1e6))
        return 0
    if len(argv) == 3 and argv[0] == "retired":
        ex = retired_excludes(argv[1])
        with open(argv[2], "w", newline="\n") as fh:
            fh.write("\n".join(ex) + "\n")
        print("PC audio: every track and sound inside the build; %d retired tracks left out (%.1f MB)"
              % (len(ex), _size(os.path.abspath(argv[1]), ["res://%s/%s" % (MUSIC, r) for r in retired_files(os.path.abspath(argv[1]))]) / 1e6))
        return 0
    if len(argv) == 3 and argv[0] == "exclude":
        with open(argv[2]) as fh:
            add_excludes(argv[1], [l.strip() for l in fh if l.strip()])
        return 0
    if len(argv) == 6 and argv[0] == "manifest":
        pck, work, version, base, out = argv[1:]
        with open(os.path.join(work, "audio_id.txt")) as fh:
            m = manifest(pck, fh.read().strip(), version, base)
        with open(out, "w", newline="\n") as fh:
            json.dump(m, fh, indent="\t")
            fh.write("\n")
        print("PC audio pack: %s (%.1f MB, sha256 %s)" % (m["file"], m["bytes"] / 1e6, m["sha256"][:16]))
        return 0
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
