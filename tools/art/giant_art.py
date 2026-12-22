#!/usr/bin/env python3
"""The paintings of the giant bosses (tools/giants_batch1.py) and the icons of their parts, which are cut out of them.

    python tools/art/giant_art.py                    writes tools/art/art_list/giants.csv (the prompts)
    python tools/art/giant_art.py --cut <generated>  shrinks <generated>/giants/<giant>.jpg to art/giants/<giant>.jpg
                                                     and cuts each part's icon to art/powers/base--giant_<giant>_<part>.jpg
    python tools/art/giant_art.py --check            exits 1 when a giant or a part has no picture or no SPOTS row

Generate (Thomas approved painting all twelve, 2026-12-22, $1 cap):
    python tools/art/openai_batch.py --csv tools/art/art_list/giants.csv --out /mnt/project-files/art/generated \
        --quality high --cap 1.00 --ledger /mnt/project-files/art/openai_run/giants_ledger.jsonl

In a battle the painting fills the enemy's half of the table behind its units (src/ui/giant_ui.gd): on a PC and a phone
held sideways that is a wide band of the picture, so the head and all three parts belong in its upper two thirds, side
by side. SPOTS says where each part sits in the painting (its middle, and half the side of its icon, as parts of the
painting's width and height); the battle's aim mark and breaking effects use the same places. Our own creatures only: no
franchise names, places or looks, and no names in the prompts.
"""
import csv
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(HERE, "art_list", "giants.csv")
WIDTH = 1280
ICON = 512

FRAME = ("dark fantasy digital painting for a card game boss fight, one single colossal creature filling the width of the "
         "picture, seen from far below from the waist up, facing the viewer, tiny ruined towers and birds at its waist for "
         "scale, its head and its limbs all in the upper two thirds of the picture spread out wide from the left edge to the "
         "right edge, three clearly separate body features at the left, the centre and the right, strong silhouette against a "
         "lighter sky, dramatic rim light, rich painterly detail, moody and epic, no text, no border, no blood")

# giant -> what the painting shows
SCENES = {
    "karghul": "a four-tusked armoured war beast as tall as a mountain, at the left one enormous curved ram horn bound in "
               "black iron, at the centre its scarred head with glowing red eyes, on its back at the right side a wooden siege "
               "tower held by giant chains, and hanging from its chest huge war drums of hide with red war banners, a red dusk "
               "battlefield of smoke",
    "ninth_wall": "a living fortress golem built from grey castle walls, at the left arm a giant ballista loaded with a tree-sized "
                  "bolt, in the middle of its chest a massive iron gate glowing from within, on its right shoulder a row of lit "
                  "barrack towers with tiny soldiers on the battlements, a helmet-like keep for a head, cold blue-grey storm sky",
    "hrimnar": "a giant made of blue glacier ice and black mountain rock, at the left a raised frozen fist the size of a castle, "
               "a head crowned with a whirling ring of blizzard and ice spikes in the centre, at the right shoulder a thick mantle "
               "of layered shining ice plates, pale northern sky with snow",
    "thunderworks": "an ancient colossal steam machine giant of brass and rusted iron, at the left a gigantic piston arm, in the "
                    "centre a round furnace boiler chest glowing orange under a small lamp-eyed head with smoking chimneys, at the "
                    "right a conveyor belt arm carrying small clockwork machines, sparks and lightning, copper-coloured smog sky",
    "cindermaw": "a volcano that has become a giant with arms, black obsidian plated hide on its left shoulder and arm, in the "
                 "centre a huge open molten jaw full of lava light, on its right shoulder a cluster of vents throwing embers and "
                 "fire, ash clouds lit orange from below",
    "mirefather": "a giant risen from a swamp, made of peat, moss, drowned trees and reeds, at the left a huge hand of twisted "
                  "roots, at the centre a hunched head with one eye that is a glowing green-gold lantern, at the right its bulging "
                  "translucent bog belly with old boats and bones floating inside it, green fog and a dim moon",
    "reef": "a titanic crab-like creature with a living coral reef island on its back, at the left a monstrous crusher claw, in the "
            "centre its small-eyed armoured face under a domed coral shell covered with shipwrecks and sea plants, at the right a "
            "giant curling siphon spraying a waterspout, stormy teal sea and breaking light",
    "oromel": "a serene stone titan with a cracked marble face and a long beard of clouds, at the left one raised hand holding up "
              "the night sky, in the centre his face with star-lit eyes, across his chest and shoulders a mantle woven of "
              "constellations, at the right a torn piece of the sky falling with bright meteors, deep violet and gold starlight",
    "briar": "an enormous ancient tree giant with a wrinkled bark face and a mossy beard, at the left long arms of black thorn "
             "vines, at the centre its old face in thick plates of bark, above and to the right a crown of glowing green seed pods "
             "and blossoms, a misty deep forest valley with sunbeams",
    "colossus": "a buried sandstone colossus with a sleek jackal-shaped stone head of invented design rising out of the desert dunes, "
                "at the left a huge cracked stone fist breaking out of the sand, in the centre its head with one burning golden "
                "eye, at the right a gigantic round bronze shield half sunk in sand, sandstorm and low amber sun",
    "marrowgant": "a towering heap of ancient bones shaped into a giant, at the left an enormous skeletal hand of many bones, in the "
                  "centre a great skull wearing a crown made of nine old gold crowns with pale blue fire in its eye sockets, at the "
                  "right side and below a huge rib cage with ghostly blue hounds caught inside, misty graveyard, cold moonlight",
    "vorthun": "a giant made of living thunderstorm, dark rolling clouds for a body, at the left a huge hand gripping forks of "
               "white lightning, in the centre a head-shaped cloud with one swirling bright storm eye, at the right a billowing "
               "cloak of black rain clouds, small villages far below, electric blue light",
}

# giant -> part -> (x, y, half): the middle of the part and half the side of its icon, as parts of the painting's
# width (x), height (y) and height (half). Set by looking at the paintings.
SPOTS = {
    "karghul": {"ram": (0.17, 0.28, 0.26), "tower": (0.73, 0.20, 0.22), "drums": (0.50, 0.62, 0.22)},
    "ninth_wall": {"ballista": (0.17, 0.20, 0.24), "gate": (0.51, 0.47, 0.25), "barracks": (0.78, 0.26, 0.20)},
    "hrimnar": {"fist": (0.16, 0.25, 0.25), "crown": (0.49, 0.14, 0.22), "mantle": (0.78, 0.42, 0.24)},
    "thunderworks": {"piston": (0.20, 0.28, 0.28), "boiler": (0.51, 0.38, 0.20), "line": (0.84, 0.33, 0.22)},
    "cindermaw": {"embers": (0.29, 0.22, 0.20), "jaw": (0.51, 0.24, 0.20), "hide": (0.73, 0.36, 0.26)},
    "mirefather": {"hand": (0.22, 0.50, 0.30), "lantern": (0.49, 0.20, 0.18), "belly": (0.80, 0.50, 0.26)},
    "reef": {"claw": (0.16, 0.35, 0.28), "shell": (0.48, 0.22, 0.26), "siphon": (0.87, 0.22, 0.24)},
    "oromel": {"hand": (0.14, 0.22, 0.24), "mantle": (0.60, 0.56, 0.26), "sky": (0.85, 0.22, 0.22)},
    "briar": {"arms": (0.14, 0.32, 0.26), "bark": (0.50, 0.30, 0.26), "seeds": (0.86, 0.17, 0.18)},
    "colossus": {"fist": (0.14, 0.42, 0.24), "eye": (0.48, 0.22, 0.18), "shield": (0.88, 0.55, 0.26)},
    "marrowgant": {"hand": (0.20, 0.30, 0.28), "skull": (0.50, 0.20, 0.22), "cage": (0.78, 0.60, 0.28)},
    "vorthun": {"hand": (0.17, 0.42, 0.28), "eye": (0.50, 0.20, 0.22), "cloak": (0.78, 0.40, 0.28)},
}


def data():
    with open(os.path.join(ROOT, "assets", "giants", "giants.json"), encoding="utf-8") as f:
        return json.load(f)["giants"]


def write_csv():
    with open(OUT, "w", encoding="utf-8", newline="") as f:
        w = csv.writer(f, lineterminator="\n")
        w.writerow(["category", "id", "name", "file", "size", "prompt"])
        for g in data():
            w.writerow(["giants", g["id"], g["name"], "giants/%s.jpg" % g["id"], "1536x1024", SCENES[g["id"]] + ". " + FRAME])
    print("wrote", OUT)


def cut(src):
    from PIL import Image
    for g in data():
        path = os.path.join(src, "giants", g["id"] + ".jpg")
        if not os.path.exists(path):
            continue
        im = Image.open(path).convert("RGB")
        out = os.path.join(ROOT, "art", "giants", g["id"] + ".jpg")
        os.makedirs(os.path.dirname(out), exist_ok=True)
        im.resize((WIDTH, round(im.height * WIDTH / im.width)), Image.LANCZOS).save(out, quality=85, optimize=True)
        for part in g["parts"]:
            x, y, half = SPOTS[g["id"]][part["id"]]
            r = half * im.height
            cx = min(max(x * im.width, r), im.width - r)
            cy = min(max(y * im.height, r), im.height - r)
            icon = im.crop((round(cx - r), round(cy - r), round(cx + r), round(cy + r))).resize((ICON, ICON), Image.LANCZOS)
            icon.save(os.path.join(ROOT, "art", "powers", part["power"].replace(":", "--") + ".jpg"), quality=85, optimize=True)
        print("cut", g["id"])


def check():
    bad = []
    for g in data():
        if g["id"] not in SCENES:
            bad.append("%s has no SCENES row" % g["id"])
        if not os.path.exists(os.path.join(ROOT, "art", "giants", g["id"] + ".jpg")):
            bad.append("%s has no painting" % g["id"])
        for part in g["parts"]:
            if part["id"] not in SPOTS.get(g["id"], {}):
                bad.append("%s %s has no SPOTS row" % (g["id"], part["id"]))
            if not os.path.exists(os.path.join(ROOT, "art", "powers", part["power"].replace(":", "--") + ".jpg")):
                bad.append("%s has no picture" % part["power"])
    return bad


if __name__ == "__main__":
    if "--check" in sys.argv:
        problems = check()
        print("\n".join(problems) or "giant pictures ok")
        sys.exit(1 if problems else 0)
    elif "--cut" in sys.argv:
        cut(sys.argv[sys.argv.index("--cut") + 1])
    else:
        write_csv()
