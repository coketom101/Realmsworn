#!/usr/bin/env python3
"""The paintings of the stronghold (src/progression/stronghold.gd): the keep in three states that lie exactly over each
other (ruin, rebuilt, grand; the page shows each room's part of the picture in the state that room has reached) and a
picture of each room from the inside.

    python tools/art/stronghold_art.py                      writes tools/art/art_list/stronghold.csv (the prompts)
    python tools/art/stronghold_art.py --states <generated> repaints <generated>/stronghold/grand.jpg as "rebuilt" and "ruin"
                                                            (OpenAI image edits, needs OPENAI_API_KEY)
    python tools/art/stronghold_art.py --cut <generated>    shrinks them all to art/stronghold/<id>.jpg
    python tools/art/stronghold_art.py --check              exits 1 when a picture is missing

Generate first (Thomas approved the art of this batch, 2026-12-22):
    python tools/art/openai_batch.py --csv tools/art/art_list/stronghold.csv --out /mnt/project-files/art/generated \\
        --quality medium --cap 0.60 --ledger /mnt/project-files/art/openai_run/stronghold_ledger.jsonl
Our own land only: no franchise places, names or styles in the prompts.
"""
import base64
import csv
import json
import os
import sys
import urllib.request
import uuid

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, HERE)
import generate_art  # noqa: E402
import region_art  # noqa: E402

OUT = os.path.join(HERE, "art_list", "stronghold.csv")
WIDTH = 1536
ROOM_WIDTH = 960
STATES = ["ruin", "rebuilt", "grand"]
ROOMS = {
    "forge": "inside a great dwarf-high stone smithy at night, a roaring furnace, three anvils, racks of finished blades and "
             "shields, chains and hoists, sparks in the air, warm orange light",
    "library": "inside a tall round castle library at night, spiral shelves of old books rising into the dark, a long reading "
               "table with maps and candles, a brass star globe, blue moonlight through a high window and warm candlelight",
    "war_room": "inside a castle war room at night, a huge round table carved as a map of the lands with small painted markers "
                "and lanterns on it, a few plain dark blue cloth hangings without any emblem or animal on the stone walls, a tall window with a beacon fire burning outside",
}
KEEP = ("one single castle on a broad mountain shelf seen from high up at an angle, late dusk, with exactly three big separate "
        "buildings around an open courtyard: on the LEFT a wide stone smithy with two tall smoking chimneys and glowing "
        "furnace doors, in the MIDDLE at the back a great round library tower with a dome and tall lit windows, on the RIGHT a "
        "long war hall with banners and a watchtower with a burning beacon; a big gate and a bridge at the bottom, warm lights "
        "in every window, mountains and a sea of clouds behind, magnificent, in full repair")
EDIT = {
    "rebuilt": "Repaint this exact picture with the same camera, the same layout and every building in exactly the same place and size, "
               "but modest and half repaired: wooden scaffolding on the walls, patched roofs, plain timber instead of ornaments, only a "
               "few small warm windows, thin smoke, one small beacon flame, no banners or only plain ones. Same dusk sky, same mountains.",
    "ruin": "Repaint this exact picture with the same camera, the same layout and every building in exactly the same place and size, "
            "but as an abandoned ruin: roofs fallen in, broken walls and chimneys, the dome cracked open, the watchtower broken off, "
            "ivy and snow in the courtyard, no lights at all, no smoke, no banners, cold blue dusk. Same sky, same mountains.",
}


FRAME = ("wide painted scene for a dark fantasy card game screen, rich oil painting look, deep blues and warm gold light, no people, "
         "no writing anywhere")


def rows():
    out = [["grand", KEEP]]
    return out + [[k, v] for k, v in ROOMS.items()]


def write():
    with open(OUT, "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f, lineterminator="\n")
        w.writerow(["category", "id", "name", "file", "size", "prompt", "negative"])
        for k, text in rows():
            w.writerow(["stronghold", k, k, "stronghold/%s.jpg" % k, "1536x1024", text + ", " + FRAME, region_art.NEGATIVE])
    print("wrote", os.path.relpath(OUT, ROOT))


def _edit(src, prompt, dest):
    mark = uuid.uuid4().hex
    body = b""
    for k, v in {"model": generate_art.OPENAI_MODEL, "prompt": prompt, "size": "1536x1024", "quality": "medium", "output_format": "jpeg"}.items():
        body += ("--%s\r\nContent-Disposition: form-data; name=\"%s\"\r\n\r\n%s\r\n" % (mark, k, v)).encode()
    with open(src, "rb") as f:
        body += ("--%s\r\nContent-Disposition: form-data; name=\"image\"; filename=\"keep.jpg\"\r\nContent-Type: image/jpeg\r\n\r\n"
                 % mark).encode() + f.read() + ("\r\n--%s--\r\n" % mark).encode()
    req = urllib.request.Request("https://api.openai.com/v1/images/edits", data=body, headers={
        "Authorization": "Bearer " + os.environ["OPENAI_API_KEY"], "Content-Type": "multipart/form-data; boundary=" + mark})
    with urllib.request.urlopen(req, timeout=300) as r:
        got = json.loads(r.read())
    with open(dest, "wb") as f:
        f.write(base64.b64decode(got["data"][0]["b64_json"]))
    print(os.path.basename(dest), json.dumps(got.get("usage", {})))


def states(folder):
    base = os.path.join(folder, "stronghold")
    for k in ["rebuilt", "ruin"]:
        dest = os.path.join(base, k + ".jpg")
        if not os.path.exists(dest):   # each step repaints the one before it, so the walls stay where they are
            _edit(os.path.join(base, "grand.jpg"), EDIT[k], dest)


def cut(folder):
    from PIL import Image
    os.makedirs(os.path.join(ROOT, "art", "stronghold"), exist_ok=True)
    for k in STATES + list(ROOMS):
        im = Image.open(os.path.join(folder, "stronghold", k + ".jpg")).convert("RGB")
        w = WIDTH if k in STATES else ROOM_WIDTH
        im.resize((w, round(im.height * w / im.width)), Image.LANCZOS).save(
            os.path.join(ROOT, "art", "stronghold", k + ".jpg"), quality=86, optimize=True, progressive=True)


def problems():
    return ["no picture: art/stronghold/%s.jpg" % k for k in STATES + list(ROOMS)
            if not os.path.exists(os.path.join(ROOT, "art", "stronghold", k + ".jpg"))]


if __name__ == "__main__":
    a = sys.argv[1:]
    if "--check" in a:
        bad = problems()
        print("\n".join(bad) or "stronghold pictures ok")
        sys.exit(1 if bad else 0)
    if "--states" in a:
        states(a[a.index("--states") + 1])
    elif "--cut" in a:
        cut(a[a.index("--cut") + 1])
    else:
        write()
