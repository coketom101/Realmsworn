#!/usr/bin/env python3
"""The pictures of the monster bounties (tools/bounties_batch1.py): ten paintings, ten trophies and six hunting tools.

    python tools/art/bounty_art.py                    writes tools/art/art_list/bounties.csv (the prompts)
    python tools/art/bounty_art.py --cut <generated>  shrinks <generated>/bounties/<monster>.jpg to art/bounties/, cuts
                                                      each monster's four power icons out of its painting (SPOTS), and
                                                      shrinks the trophies and tools (both versions of a tool's card and
                                                      of its kit share the picture)
    python tools/art/bounty_art.py --check            exits 1 when something has no picture or no SPOTS row

Generate (within the $1 the coordinator approved for this feature, existing credit):
    python tools/art/openai_batch.py --csv tools/art/art_list/bounties.csv --out /mnt/project-files/art/generated \
        --quality medium --cap 1.00 --ledger /mnt/project-files/art/openai_run/bounties_ledger.jsonl

The painting is the poster on the bounty board, the face of its map stops, and in battle it stands behind the enemy's half
of the table (as the giants' do), so the head belongs in the upper middle. Our own creatures only: no franchise names,
places or looks, and no names in the prompts.
"""
import csv
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(HERE, "art_list", "bounties.csv")
WIDTH = 1280
ICON = 512

FRAME = ("dark fantasy digital painting for a card game monster hunt, one single huge original beast facing the viewer, its head and "
         "shoulders in the upper middle of a wide picture, body spreading to the left and right edges, strong silhouette against a "
         "lighter background, dramatic rim light, rich painterly detail, moody and menacing, no people, no text, no border, no blood")
THING = ("one single object centred on a dark stone table, dark fantasy digital painting for a card game, warm lantern light from the "
         "left, rich painterly detail, no people, no text, no border")

SCENES = {
    "redmaw": "a gigantic crimson-furred war hound with a heavy bone jaw, torn ears and burning amber eyes, broken banners and spear shafts "
              "caught in its mane, an old battlefield at red dusk with a pack of ghostly hounds behind it",
    "brass_locust": "a colossal clockwork locust of tarnished brass and riveted plates, glowing blue lamp eyes, whirring gear wings, tiny brass "
                    "hatchlings climbing over its back, inside a wrecked mill hall full of cogs and steam",
    "old_grist": "a monstrous armoured boar with a round cracked millstone growing out of its back, granite tusks, flour-white dust all over "
                 "it, a ruined border fort with broken walls, cold morning light",
    "rimeantler": "a towering stag made of clear blue ice with enormous branching antlers hung with icicles, pale glowing eyes, breath freezing "
                  "in the air, a snowy pine valley under northern lights",
    "kilnback": "a gigantic black salamander with glazed ceramic scales and a row of burning kiln openings along its spine, glowing orange "
                "throat, scorched clay hills and drifting embers at night",
    "fogspinner": "an enormous pale spider weaving threads of glowing fog between dead swamp trees, eight milky eyes, dozens of small lost "
                  "lanterns hanging in its web, green-grey marsh mist",
    "anchorjaw": "a titanic deep sea eel rearing out of stormy water, rusted ship anchors and chains lodged between its long teeth, barnacled "
                 "hide, small lamp-like eyes, a moonlit harbour with broken piers",
    "mirror_moth": "a giant moth whose wings are cracked silver mirrors reflecting many different blurred faces, furry white body, black glassy "
                   "eyes, falling silver powder, a violet starlit forest clearing",
    "burrow_queen": "a hill-sized old mole wearing a whole mossy forest as a cloak on its back, huge shovel claws, a pink star-shaped nose and "
                    "tiny wise eyes, a crown of tree roots, farm fences tipping into the hole it came out of, misty green light",
    "sandgullet": "a colossal sand worm bursting out of desert dunes, a round mouth with rings of stone teeth, caravan wheels and tents caught "
                  "on its armoured segments, whirling sand, low copper sun",
}
# monster -> the picture of its trophy
TROPHIES = {
    "redmaw": "a huge curved ivory tusk with a red leather grip and a dark iron band",
    "brass_locust": "a coiled brass mainspring glowing faint blue inside a cracked insect-shaped clockwork casing",
    "old_grist": "a round shield cut from a millstone, with a tusk as its boss",
    "rimeantler": "a crown of branching blue ice antlers that never melts, resting in frost",
    "kilnback": "a glazed black ceramic scale shaped like a small bowl holding one living ember",
    "fogspinner": "a folded shroud woven of glowing pale fog silk, wisps rising from it",
    "anchorjaw": "a long pale fang with a small rusted ship anchor stuck through it on a chain",
    "mirror_moth": "a hand mirror whose glass is a silver moth wing, a faint second face in the reflection",
    "burrow_queen": "a giant mole claw mounted on a mossy root handle, with tiny flowers growing on it",
    "sandgullet": "a ring-shaped stone tooth as big as a wheel, sand running out of it",
}
TOOLS = {
    "flame": "a round clay fire pot with a burning rag fuse and glowing cracks",
    "frost": "a steel jaw trap covered in blue frost crystals with cold mist around it",
    "iron": "an old whaling hook of dark iron on a long wooden shaft, with a coil of thick rope beside it",
    "sound": "a silver hand bell with visible rings of sound trembling in the air around it",
    "venom": "a lump of raw meat on a tin plate, stuffed with violet mushrooms and dripping green poison",
    "light": "a brass lantern with a tiny blazing sun inside, bright golden rays",
}

# monster -> power -> (x, y, half): the middle of the icon and half its side, as parts of the painting's width (x),
# height (y) and height (half). Set by looking at the paintings.
SPOTS = {
    "redmaw": {"first": (0.525, 0.5, 0.16), "second": (0.13, 0.46, 0.17), "hide": (0.33, 0.66, 0.2), "rage": (0.525, 0.28, 0.25)},
    "brass_locust": {"first": (0.17, 0.4, 0.17), "second": (0.82, 0.22, 0.2), "hide": (0.53, 0.68, 0.2), "rage": (0.53, 0.28, 0.25)},
    "old_grist": {"first": (0.51, 0.13, 0.17), "second": (0.51, 0.58, 0.24), "hide": (0.76, 0.52, 0.2), "rage": (0.51, 0.34, 0.24)},
    "rimeantler": {"first": (0.72, 0.17, 0.2), "second": (0.77, 0.6, 0.2), "hide": (0.45, 0.7, 0.22), "rage": (0.52, 0.32, 0.24)},
    "kilnback": {"first": (0.53, 0.5, 0.22), "second": (0.27, 0.74, 0.2), "hide": (0.83, 0.42, 0.18), "rage": (0.55, 0.13, 0.17)},
    "fogspinner": {"first": (0.52, 0.45, 0.17), "second": (0.82, 0.4, 0.17), "hide": (0.33, 0.56, 0.2), "rage": (0.52, 0.27, 0.25)},
    "anchorjaw": {"first": (0.6, 0.72, 0.2), "second": (0.54, 0.36, 0.25), "hide": (0.2, 0.44, 0.2), "rage": (0.87, 0.72, 0.2)},
    "mirror_moth": {"first": (0.14, 0.45, 0.2), "second": (0.51, 0.8, 0.19), "hide": (0.84, 0.42, 0.2), "rage": (0.51, 0.25, 0.25)},
    "burrow_queen": {"first": (0.15, 0.62, 0.2), "second": (0.5, 0.84, 0.16), "hide": (0.36, 0.2, 0.18), "rage": (0.52, 0.33, 0.25)},
    "sandgullet": {"first": (0.55, 0.3, 0.27), "second": (0.3, 0.83, 0.17), "hide": (0.8, 0.5, 0.18), "rage": (0.15, 0.34, 0.18)},
}
PARTS = ["first", "second", "hide", "rage"]


def data():
    with open(os.path.join(ROOT, "assets", "bounties", "bounties.json"), encoding="utf-8") as f:
        return json.load(f)


def pictures():
    """(kind, file name without ending, generated file, size) of everything but the paintings and their icons."""
    d = data()
    out = []
    for m in d["monsters"]:
        out.append(("relics", m["trophy"], "bounties/trophy_%s.jpg" % m["id"]))
    for t in d["tools"]:
        for key, kind in (("card", "cards"), ("card_dud", "cards"), ("kit", "powers"), ("kit_dud", "powers")):
            out.append((kind, t[key], "bounties/tool_%s.jpg" % t["id"]))
    return out


def write_csv():
    d = data()
    with open(OUT, "w", encoding="utf-8", newline="") as f:
        w = csv.writer(f, lineterminator="\n")
        w.writerow(["category", "id", "name", "file", "size", "prompt"])
        for m in d["monsters"]:
            w.writerow(["bounties", m["id"], m["name"], "bounties/%s.jpg" % m["id"], "1536x1024", SCENES[m["id"]] + ". " + FRAME])
        for t in d["tools"]:
            w.writerow(["bounties", "tool_" + t["id"], t["name"], "bounties/tool_%s.jpg" % t["id"], "1024x1024", TOOLS[t["id"]] + ". " + THING])
        for m in d["monsters"]:
            w.writerow(["bounties", "trophy_" + m["id"], m["trophy"], "bounties/trophy_%s.jpg" % m["id"], "1024x1024", TROPHIES[m["id"]] + ". " + THING])
    print("wrote", OUT)


def art(kind, name):
    return os.path.join(ROOT, "art", kind, name.replace(":", "--") + ".jpg")


def cut(src):
    from PIL import Image
    os.makedirs(os.path.join(ROOT, "art", "bounties"), exist_ok=True)
    for m in data()["monsters"]:
        path = os.path.join(src, "bounties", m["id"] + ".jpg")
        if not os.path.exists(path):
            continue
        im = Image.open(path).convert("RGB")
        im.resize((WIDTH, round(im.height * WIDTH / im.width)), Image.LANCZOS).save(art("bounties", m["id"]), quality=85, optimize=True)
        for part, (x, y, half) in SPOTS.get(m["id"], {}).items():
            r = half * im.height
            cx = min(max(x * im.width, r), im.width - r)
            cy = min(max(y * im.height, r), im.height - r)
            icon = im.crop((round(cx - r), round(cy - r), round(cx + r), round(cy + r))).resize((ICON, ICON), Image.LANCZOS)
            icon.save(art("powers", "base:bounty_%s_%s" % (m["id"], part)), quality=85, optimize=True)
        print("cut", m["id"])
    for kind, name, file in pictures():
        path = os.path.join(src, file)
        if os.path.exists(path):
            side = 704 if kind == "cards" else ICON
            Image.open(path).convert("RGB").resize((side, side), Image.LANCZOS).save(art(kind, name), quality=85, optimize=True)


def check():
    bad = []
    for m in data()["monsters"]:
        if m["id"] not in SCENES or m["id"] not in TROPHIES:
            bad.append("%s has no SCENES or TROPHIES row" % m["id"])
        if not os.path.exists(art("bounties", m["id"])):
            bad.append("%s has no painting" % m["id"])
        if sorted(SPOTS.get(m["id"], {})) != sorted(PARTS):
            bad.append("%s needs a SPOTS row for each of %s" % (m["id"], PARTS))
        for part in PARTS:
            if not os.path.exists(art("powers", "base:bounty_%s_%s" % (m["id"], part))):
                bad.append("%s %s has no icon" % (m["id"], part))
    for kind, name, _file in pictures():
        if not os.path.exists(art(kind, name)):
            bad.append("%s has no picture" % name)
    return bad


if __name__ == "__main__":
    if "--check" in sys.argv:
        problems = check()
        print("\n".join(problems) or "bounty pictures ok")
        sys.exit(1 if problems else 0)
    elif "--cut" in sys.argv:
        cut(sys.argv[sys.argv.index("--cut") + 1])
    else:
        write_csv()
