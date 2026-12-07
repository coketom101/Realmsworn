#!/usr/bin/env python3
"""Regional pictures (Thomas, 2026-12-06: "regional only", four per region, one per Journey leg, and reusable by
future adventures): every region gets four wide paintings that follow a journey through it, from setting out (1)
through a trial (2) and the enemy's stronghold (3) to the region's most legendary place (4).

    python tools/art/region_art.py            writes tools/art/art_list/regions.csv (the prompts)
    python tools/art/region_art.py --check    exits 1 when a region in REGIONS lacks its four pictures in art/regions

Files: art/regions/<slug>_<n>.jpg (ArtFolder kind "regions"; slug = RegionArt.slug(region name): lower case, a
leading "the " dropped, other characters "_"). The game finds them with src/content/region_art.gd. Generate with
tools/art/openai_batch.py --csv tools/art/art_list/regions.csv --out /mnt/project-files/art/generated, then shrink
to 1152 wide (tools/art/shrink_art.py --only regions). Landscapes only: no franchise places, names or styles.
"""
import csv
import os
import re
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "art_list", "regions.csv")

STYLE = ("rich painted dark fantasy illustration, digital oil painting in the manner of 19th-century romantic landscape "
         "painting, dramatic atmospheric light, deep shadows, visible brushwork, cinematic, high detail, no text")
ANIME_STYLE = ("anime background art in a polished painterly style, crisp clean lines, soft painted gradients, richly painted "
               "detailed scenery, dramatic rim lighting, deep shadows, glowing magical accents, cinematic, high detail, no text")
NEGATIVE = ("text, letters, words, numbers, watermark, signature, logo, frame, border, panels, split screen, user interface, "
            "people in the foreground, close-up faces")
FRAME = ("wide environment painting for a card game screen, landscape only, at most one tiny distant figure, "
         "the most detail towards the edges and horizon, a calmer darker area in the centre")

# region name -> (the land in a few words, style). The nine base regions follow their screen backgrounds
# (tools/art/art_list/backgrounds.csv); the sets follow their themed looks (tools/art/themed_looks/*.json).
REGIONS = {
    "Crimson Reach": ("a shattered red steppe of sunken fighting arenas, broken pillars and crimson war banners under a blood-red sky", STYLE),
    "Iron Dominion": ("a stern iron-grey military realm of walled fortress cities on crags, long marching roads and rows of steel banners", STYLE),
    "Frostmere": ("a frozen land of jagged lake ice, snowbound mountain passes, ancient stone cairns and rune obelisks under a pale winter sky", STYLE),
    "Gearhaven": ("a clockwork land of brass towers, chimneys, enormous gears, copper pipes and bridges glowing with furnace light", STYLE),
    "Cinderholt": ("a volcanic land of forge-holds carved into mountains, rivers of lava, anvil-shaped rocks and ember-filled smoky skies", STYLE),
    "Hollowfen": ("a drowned misty fen of black water, dead trees, sunken chapels, leaning gravestones and pale green will-o-wisps", STYLE),
    "Saltspire": ("a stormy coast of jagged sea-stacks, smugglers' lighthouses, wrecked ship masts and huge moonlit waves", STYLE),
    "Starweald": ("a high land of white stone monasteries on peaks above the clouds, mirror lakes and skies full of bright constellations", STYLE),
    "Thornwild": ("an ancient deep forest of huge mossy oaks, thorny hedges and hidden hillside villages with round wooden doors", STYLE),
    "The Starfall": ("an alien world around the wreckage of a crashed sky-ship, strange original alien plants and creatures, eerie "
                     "bioluminescent teal and violet glow", STYLE),
    "The Moonward Isles": ("feudal moonlit islands of misty pine forests, curved-roof shrines, paper lanterns, rope bridges and "
                           "spirit lights, cool moonlight with warm lantern accents", STYLE),
    "Hikari Academy": ("a magical modern academy town of school buildings, cherry trees, rooftops and shrines, glowing spirit magic "
                       "in the air, sunset and neon light", ANIME_STYLE),
    "The Ashfall Frontier": ("a weird-west frontier under drifting volcanic ash, mesas, wooden boomtowns, rail lines and canyons, "
                             "ember-orange sky and gunsmoke haze", STYLE),
    "The Gaslit Veil": ("a gothic horror land of fog-bound gaslit Victorian streets, decaying manors, iron gates and graveyards, "
                        "sickly green gaslight and candle glow", STYLE),
    "The Gilded Necropolis": ("an ancient desert tomb-kingdom of an invented culture, sandstone colossi, gold and lapis tombs, "
                              "torchlit burial halls and great dunes", STYLE),
    "Order of the Eternal Light": ("a holy high fantasy realm of white marble cathedrals with gold filigree, pilgrim roads and "
                                   "radiant sunlight beams under a soft blue sky", STYLE),
    "The Final Revelation": ("a cosmic apocalypse realm where the land breaks apart under swirling galaxies and nebulae in magenta, "
                             "violet and gold, celestial gold ornaments in the sky", STYLE),
    "Reign of Torment": ("a cruel tyrant's realm of black iron castles, spiked walls and violet silk banners, cold purple torchlight "
                         "with crimson glints", STYLE),
}
# Second-wave Worlds Beyond sets keep their rows with the rest of each set (tools/worlds2/).
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from worlds2 import build as _worlds2  # noqa: E402
REGIONS.update({s.region: (s.region_art, STYLE) for s in _worlds2.all_sets() if s.region_art})
# New Worlds Beyond sets of the 63 new champions keep their rows with their kits (tools/champions63/*_set_extras.py).
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import champions63  # noqa: E402
for _row in champions63.set_rows("region_pictures"):
    # a row is {region: description} or {region: (description, "anime")} for a set painted in the anime style
    REGIONS.update({_r: ((_d[0], ANIME_STYLE if _d[1] == "anime" else STYLE) if isinstance(_d, tuple) else (_d, STYLE))
                    for _r, _d in _row.items()})

# One picture per Journey leg, in order (journeys.json default legs: The Call, The Proving, The Reckoning, The Legend).
LEGS = [
    "the edge of {land}: a lonely road leaving a small outpost at first light and winding into the distance, "
    "a hopeful dawn, the start of a long journey",
    "deep inside {land}: a perilous trial on the road, a narrow pass or broken bridge among old ruins and signs of past "
    "battles, dramatic overcast light",
    "the enemy's stronghold in {land} at dusk: a looming fortress or lair under a gathering storm, ominous light, "
    "the road leading straight to its gate",
    "the most legendary place in {land}: an ancient seat of power on a summit at night, a radiant beam of light breaking "
    "through the clouds, triumphant and epic in scale",
]


def slug(region):
    s = region.strip().lower()
    if s.startswith("the "):
        s = s[4:]
    return re.sub(r"[^a-z0-9]+", "_", s).strip("_")


def rows():
    out = []
    for region, (land, style) in REGIONS.items():
        for n, leg in enumerate(LEGS, start=1):
            rid = "%s_%d" % (slug(region), n)
            out.append({"category": "regions", "what": "region picture", "id": rid, "name": "%s %d" % (region, n),
                        "file": "regions/%s.jpg" % rid, "size": "1536x1024",
                        "shown_as": "Journey leg tile and adventure picture (wide, cropped to fit)",
                        "prompt": ", ".join([leg.format(land=land), FRAME, style]), "negative": NEGATIVE, "pack": "base"})
    return out


def missing():
    return [r["id"] for r in rows() if not os.path.exists(os.path.join(ROOT, "art", r["file"]))]


def main(argv):
    if "--check" in argv:
        gone = missing()
        print("%d regional pictures missing%s" % (len(gone), (": " + ", ".join(gone)) if gone else ""))
        return 1 if gone else 0
    rs = rows()
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    with open(OUT, "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=list(rs[0].keys()))
        w.writeheader()
        w.writerows(rs)
    print("wrote %d rows to %s" % (len(rs), OUT))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
