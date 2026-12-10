"""Region and set icons (Thomas, 2026-12-07: "icons for regions ... for filters and applied to cards for easier
identification"). Every region, Worlds Beyond set and Astralab pack gets one original emblem, drawn here in SVG (no AI
art, no stock art, nothing taken from another game's region symbols) on a shield crest in the region's colour, and
exported as a 64 px transparent square: assets/region_icons/<slug>.png (normal Godot imports, so they ship in every
build including the phone APK). src/ui/region_icon.gd draws them on card badges, filter pickers and deck banners.

The colour of each region lives here too and is written to assets/region_icons/regions.json, which the game reads.

Usage:
    python tools/art/region_icons.py                 writes the PNGs and regions.json (then run godot --import)
    python tools/art/region_icons.py --sheet <png>   also a contact sheet (crests at card and filter sizes)
    python tools/art/region_icons.py --paint-csv tools/art/art_list/region_crests.csv   prompts for the painted crests
    then tools/art/openai_batch.py --csv tools/art/art_list/region_crests.csv ... --quality medium, and
    python tools/art/region_icons.py --cut /mnt/project-files/art/generated/region_crests   (art/region_crests/*.png)
    python tools/art/region_icons.py --check         exits 1 when a region in use has no icon (tests/test_region_icons.py)

A new region or set needs a REGIONS row (colour + glyph). Keep glyphs bold filled shapes: they must read at 16 px.
"""
import argparse
import glob
import json
import os
import pathlib
import subprocess
import sys
import tempfile

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/region_icons"
FONT = ROOT / "assets/fonts/Cinzel.ttf"
RENDER = ROOT / "tools/art/logo/render.js"
SIZE = 64

W = 'fill="#fff"'
S = 'fill="none" stroke="#fff" stroke-linecap="round" stroke-linejoin="round"'


def sw(n):
    return 'stroke-width="%s"' % n


# region -> (colour, SVG body in a 100x100 box, white shapes). Each glyph is its own idea from the region's lore.
REGIONS = {
    # --- the nine base regions ---
    # fighting pits and blood oaths: a blood drop pierced by a short blade
    "Crimson Reach": ("#e0504a",
        '<path d="M50 16 C62 36 74 50 74 64 A24 24 0 0 1 26 64 C26 50 38 36 50 16Z" %s/>'
        '<path d="M50 30 L50 84" stroke="#000" stroke-width="7" stroke-linecap="round" opacity="0.55"/>'
        '<path d="M42 74 L58 74" stroke="#000" stroke-width="6" stroke-linecap="round" opacity="0.55"/>' % W),
    # drilled ranks and banners: a swallowtail standard with three chevrons
    "Iron Dominion": ("#a8b4c8",
        '<rect x="24" y="12" width="7" height="78" rx="3" %s/>'
        '<path d="M31 16 L80 16 L80 66 L56 54 L31 66Z" %s/>'
        '<path d="M42 28 L56 36 L70 28 M42 38 L56 46 L70 38" stroke="#000" stroke-width="5" fill="none" '
        'stroke-linejoin="round" opacity="0.6"/>' % (W, W)),
    # long winters over barrow mounds: a six-armed frost star rising from a mound
    "Frostmere": ("#7fd0ff",
        '<path d="M14 86 Q50 58 86 86Z" %s/>'
        '<g %s %s><path d="M50 12 L50 64 M28 25 L72 51 M28 51 L72 25"/>'
        '<path d="M42 16 L50 24 L58 16 M42 60 L50 52 L58 60"/></g>' % (W, S, sw(7))),
    # workshops and vats: a round flask with a spark inside
    "Gearhaven": ("#f0a040",
        '<path d="M40 12 L60 12 L60 16 L56 16 L56 36 A28 28 0 1 1 44 36 L44 16 L40 16Z" %s/>'
        '<path d="M54 46 L42 66 L52 66 L46 82 L60 60 L50 60 L56 46Z" fill="#000" opacity="0.6"/>' % W),
    # anvils and banked fires: an anvil under a flame
    "Cinderholt": ("#ff7a3a",
        '<path d="M50 10 C60 22 64 30 58 40 C66 36 66 28 64 24 C72 34 70 48 58 52 L42 52 C30 48 30 34 38 26 '
        'C38 34 42 38 46 38 C40 28 44 18 50 10Z" %s/>'
        '<path d="M14 58 L86 58 L86 64 C76 64 70 68 68 74 L72 84 L28 84 L32 74 C30 68 24 64 14 64Z" %s/>' % (W, W)),
    # the Fen buries its dead with a lantern: a hanging lantern with a flame
    "Hollowfen": ("#4fd18b",
        '<path d="M50 8 L50 18" %s %s/>'
        '<path d="M36 22 L64 22 L60 30 L40 30Z" %s/>'
        '<path d="M34 32 L66 32 L62 78 L38 78Z" %s/>'
        '<path d="M50 42 C56 50 58 56 54 64 C52 68 48 68 46 64 C42 56 44 50 50 42Z" fill="#000" opacity="0.6"/>'
        '<path d="M32 82 L68 82 L64 90 L36 90Z" %s/>' % (S, sw(6), W, W, W)),
    # crooked towers and salt winds: a leaning spire over two waves
    "Saltspire": ("#3fb8c8",
        '<path d="M46 8 L58 30 L56 66 L38 66 L40 30Z" %s/>'
        '<rect x="44" y="34" width="7" height="9" rx="1" fill="#000" opacity="0.55"/>'
        '<path d="M12 76 Q22 68 32 76 T52 76 T72 76 T92 76" %s %s/>'
        '<path d="M12 89 Q22 81 32 89 T52 89 T72 89 T92 89" %s %s/>' % (W, S, sw(6), S, sw(6))),
    # a monastery that reads the heavens: an astrolabe ring around a four-point star
    "Starweald": ("#c7a6ff",
        '<circle cx="50" cy="50" r="34" %s %s/>'
        '<path d="M50 22 L56 44 L78 50 L56 56 L50 78 L44 56 L22 50 L44 44Z" %s/>'
        '<circle cx="80" cy="24" r="6" %s/>' % (S, sw(6), W, W)),
    # hedgerows and deep woods: an oak leaf on a thorned stem
    "Thornwild": ("#8bc34a",
        '<path d="M50 10 C62 18 60 26 66 30 C74 32 72 42 66 46 C74 50 72 60 64 62 C64 70 56 72 50 76 '
        'C44 72 36 70 36 62 C28 60 26 50 34 46 C28 42 26 32 34 30 C40 26 38 18 50 10Z" %s/>'
        '<path d="M50 24 L50 92" stroke="#000" stroke-width="4" opacity="0.5"/>'
        '<path d="M50 76 L50 92 M50 82 L42 78 M50 88 L58 84" %s %s/>' % (W, S, sw(5))),
    # --- Expansion 1 regions ---
    # locks, keys and those who open both: a key
    "Gallowmere": ("#d4b04a",
        '<circle cx="34" cy="34" r="20" %s/><circle cx="34" cy="34" r="8" fill="#000" opacity="0.6"/>'
        '<path d="M48 48 L84 84 M68 68 L60 76 M78 78 L70 86" %s %s/>' % (W, S, sw(9))),
    # swordplay taught by reflection: a blade over a mirror line and its pale reflection
    "Veilspire": ("#9fd8ff",
        '<path d="M50 6 L56 18 L56 40 L44 40 L44 18Z" %s/>'
        '<path d="M34 40 L66 40 L66 46 L34 46Z" %s/>'
        '<path d="M14 52 L86 52" %s %s/>'
        '<path d="M44 58 L56 58 L56 80 L50 92 L44 80Z" %s opacity="0.45"/>' % (W, W, S, sw(4), W)),
    # ingots that make or break fortunes: a hammer across a stack of ingots
    "Cinderforge": ("#e8743a",
        '<path d="M18 70 L82 70 L76 88 L24 88Z" %s/>'
        '<path d="M28 52 L72 52 L68 66 L32 66Z" %s/>'
        '<g transform="rotate(-35 50 30)"><rect x="47" y="10" width="7" height="44" rx="3" %s/>'
        '<rect x="34" y="8" width="33" height="14" rx="3" %s/></g>' % (W, W, W, W)),
    # a garden that grows both ways: a sprout above, mirrored roots below
    "Thornhollow": ("#7fbf5a",
        '<path d="M14 50 L86 50" %s %s/>'
        '<path d="M50 46 C50 34 48 26 40 20 C30 14 22 22 22 22 C30 30 38 32 50 30Z" %s/>'
        '<path d="M50 40 C52 28 60 20 74 18 C76 30 66 38 50 40Z" %s/>'
        '<path d="M50 54 L50 84 M50 62 L36 76 M50 66 L66 82 M50 74 L42 88" %s %s/>' % (S, sw(5), W, W, S, sw(5))),
    # border hills and old feuds: two hills, a pennant on the higher
    "Varrow Marches": ("#b89a6a",
        '<path d="M6 86 Q30 40 54 86Z" %s/><path d="M36 86 Q64 30 94 86Z" %s/>'
        '<path d="M64 52 L64 10" %s %s/><path d="M64 12 L86 20 L64 28Z" %s/>' % (W, W, S, sw(5), W)),
    # lantern wetlands full of moths: a moth
    "Mirelight Fens": ("#c8d860",
        '<path d="M50 30 C40 14 18 12 12 24 C8 36 24 48 44 50 C26 54 18 70 28 80 C38 88 48 72 50 60 '
        'C52 72 62 88 72 80 C82 70 74 54 56 50 C76 48 92 36 88 24 C82 12 60 14 50 30Z" %s/>'
        '<path d="M50 28 L50 74" stroke="#000" stroke-width="5" stroke-linecap="round" opacity="0.55"/>'
        '<path d="M48 26 C44 16 38 12 34 12 M52 26 C56 16 62 12 66 12" %s %s/>' % (W, S, sw(3))),
    # knights of a half-forgotten order guarding a forest village: an acorn
    "Oakhallow": ("#a87c48",
        '<path d="M22 40 C22 26 34 20 50 20 C66 20 78 26 78 40Z" %s/>'
        '<path d="M50 20 L50 8" %s %s/>'
        '<path d="M28 44 L72 44 C72 64 62 80 50 90 C38 80 28 64 28 44Z" %s/>'
        '<path d="M28 34 L72 34" stroke="#000" stroke-width="3" opacity="0.5"/>' % (W, S, sw(6), W)),
    # a market town behind a grey wall, raised by a bell: battlements with a bell above
    "Greywall": ("#9aa3ad",
        '<path d="M12 50 L24 50 L24 58 L34 58 L34 50 L46 50 L46 58 L54 58 L54 50 L66 50 L66 58 L76 58 L76 50 '
        'L88 50 L88 90 L12 90Z" %s/>'
        '<path d="M42 76 A8 8 0 0 1 58 76 L58 90 L42 90Z" fill="#000" opacity="0.55"/>'
        '<path d="M38 38 C38 22 42 14 50 14 C58 14 62 22 62 38 L66 42 L34 42Z" %s/>'
        '<circle cx="50" cy="45" r="3.5" %s/>' % (W, W, W)),
    # --- Worlds Beyond sets ---
    # a sky-ship that broke above the world: a comet with three trails and a cracked ring
    "The Starfall": ("#4fe0d0",
        '<circle cx="64" cy="36" r="16" %s/>'
        '<path d="M52 48 L16 84 M46 38 L20 58 M62 54 L42 82" %s %s/>'
        '<path d="M42 20 A26 26 0 0 1 88 30" %s %s stroke-dasharray="14 7"/>' % (W, S, sw(6), S, sw(4))),
    # lantern-lit shrines and dawn duels: a crescent moon over a shrine gate
    "The Moonward Isles": ("#e06080",
        '<path d="M62 8 A20 20 0 1 0 82 32 A15 15 0 1 1 62 8Z" %s/>'
        '<path d="M10 46 Q50 38 90 46 L88 54 Q50 46 12 54Z" %s/>'
        '<rect x="16" y="60" width="68" height="6" %s/>'
        '<rect x="24" y="50" width="8" height="40" %s/><rect x="68" y="50" width="8" height="40" %s/>' % (W, W, W, W, W)),
    # an academy whose old seal-cards should not be opened: an open book with a seal star
    "Hikari Academy": ("#ff8fc8",
        '<path d="M8 36 Q28 28 48 38 L48 86 Q28 76 8 84Z" %s/>'
        '<path d="M92 36 Q72 28 52 38 L52 86 Q72 76 92 84Z" %s/>'
        '<path d="M50 6 L54 18 L66 18 L56 25 L60 37 L50 30 L40 37 L44 25 L34 18 L46 18Z" %s/>' % (W, W, W)),
    # rail towns and wanted posters: a six-point lawman's badge
    "The Ashfall Frontier": ("#e0a050",
        '<path d="M50 10 L60 32 L84 30 L70 50 L84 70 L60 68 L50 90 L40 68 L16 70 L30 50 L16 30 L40 32Z" %s/>'
        '<circle cx="50" cy="10" r="5" %s/><circle cx="84" cy="30" r="5" %s/><circle cx="84" cy="70" r="5" %s/>'
        '<circle cx="50" cy="90" r="5" %s/><circle cx="16" cy="70" r="5" %s/><circle cx="16" cy="30" r="5" %s/>'
        '<circle cx="50" cy="50" r="11" fill="#000" opacity="0.55"/>' % (W, W, W, W, W, W, W)),
    # ballrooms that never close and the dead keep appointments: a three-candle candelabrum
    "The Gaslit Veil": ("#9be070",
        '<path d="M50 8 C55 14 55 18 50 22 C45 18 45 14 50 8Z M26 18 C31 24 31 28 26 32 C21 28 21 24 26 18Z '
        'M74 18 C79 24 79 28 74 32 C69 28 69 24 74 18Z" %s/>'
        '<rect x="46" y="26" width="8" height="22" %s/><rect x="22" y="36" width="8" height="14" %s/>'
        '<rect x="70" y="36" width="8" height="14" %s/>'
        '<path d="M26 50 Q26 64 50 64 Q74 64 74 50" %s %s/>'
        '<path d="M50 48 L50 82 M34 88 L66 88" %s %s/>' % (W, W, W, W, S, sw(6), S, sw(7))),
    # a city of tombs under a burning sun: a stepped tomb with its door
    "The Gilded Necropolis": ("#f0c850",
        '<path d="M38 22 L62 22 L62 36 L72 36 L72 52 L82 52 L82 68 L92 68 L92 86 L8 86 L8 68 L18 68 L18 52 '
        'L28 52 L28 36 L38 36Z" %s/>'
        '<path d="M42 86 L42 70 A8 8 0 0 1 58 70 L58 86Z" fill="#000" opacity="0.6"/>'
        '<circle cx="50" cy="10" r="6" %s/>' % (W, W)),
    # every child gets an egg: a drake egg raked by three claws
    "The Drake Clans": ("#e04a30",
        '<path d="M50 8 C70 8 82 40 82 60 C82 80 68 92 50 92 C32 92 18 80 18 60 C18 40 30 8 50 8Z" %s/>'
        '<path d="M34 34 L46 72 M48 28 L58 70 M62 30 L68 64" stroke="#000" stroke-width="6" stroke-linecap="round" '
        'opacity="0.6"/>' % W),
    # a carnival that arrives with the fog: a striped big top with a pennant
    "The Hollow Carnival": ("#c060e0",
        '<path d="M50 8 L50 22" %s %s/><path d="M50 8 L64 13 L50 18Z" %s/>'
        '<path d="M50 22 L88 62 L88 88 L12 88 L12 62Z" %s/>'
        '<path d="M50 22 L34 62 M50 22 L66 62" stroke="#000" stroke-width="5" opacity="0.55"/>'
        '<path d="M42 88 L42 72 Q50 64 58 72 L58 88Z" fill="#000" opacity="0.6"/>' % (S, sw(4), W, W)),
    # a city split open by hell: a flame bursting up through a cracked street
    "The Hellbreak": ("#a040ff",
        '<path d="M50 6 C58 22 72 30 70 50 C76 44 78 38 78 32 C88 46 86 66 76 76 L24 76 C14 66 12 48 24 36 '
        'C24 44 28 48 32 50 C30 30 42 22 50 6Z" %s/>'
        '<path d="M8 82 L30 80 L38 88 L50 80 L62 90 L72 80 L92 84 L92 94 L8 94Z" %s/>'
        '<path d="M50 34 L44 50 L54 56 L46 72" stroke="#000" stroke-width="6" fill="none" stroke-linecap="round" '
        'stroke-linejoin="round" opacity="0.6"/>' % (W, W)),
    # a world at war in the void: a planet split by a jagged crack, three shards flying off (the three factions)
    "The Void War": ("#5a7cff",
        '<circle cx="46" cy="54" r="32" %s/>'
        '<path d="M30 26 L44 46 L36 56 L52 70 L46 86" stroke="#000" stroke-width="6" fill="none" '
        'stroke-linecap="round" stroke-linejoin="round" opacity="0.6"/>'
        '<path d="M74 8 L90 14 L82 26Z M84 34 L96 40 L86 48Z M68 2 L76 4 L72 12Z" %s/>' % (W, W)),
    # the town the Realms forgot: a lit front window under a house roof
    "The Forgotten One": ("#f2b86a",
        '<path d="M50 8 L92 46 L80 46 L80 90 L20 90 L20 46 L8 46Z" %s/>'
        '<rect x="32" y="48" width="36" height="30" rx="3" fill="#000" opacity="0.6"/>'
        '<path d="M36 52 L48 52 L48 61 L36 61Z M52 52 L64 52 L64 61 L52 61Z M36 65 L48 65 L48 74 L36 74Z '
        'M52 65 L64 65 L64 74 L52 74Z" %s/>' % (W, W)),
    # a megacity of runners and ripperdocs: a chip with traces
    "Neon Verge": ("#30e8ff",
        '<rect x="28" y="28" width="44" height="44" rx="5" %s/>'
        '<rect x="40" y="40" width="20" height="20" rx="2" fill="#000" opacity="0.6"/>'
        '<path d="M38 28 L38 12 M50 28 L50 18 M62 28 L62 12 M38 72 L38 88 M50 72 L50 82 M62 72 L62 88 '
        'M28 38 L12 38 M28 50 L18 50 M28 62 L12 62 M72 38 L88 38 M72 50 L82 50 M72 62 L88 62" %s %s/>'
        % (W, S, sw(5))),
    # mountains that are a sleeping titan: a peak with a closed eye
    "The Worldspine": ("#b0a080",
        '<path d="M4 90 L36 30 L48 50 L62 16 L96 90Z" %s/>'
        '<path d="M38 70 Q52 80 66 70" stroke="#000" stroke-width="5" fill="none" stroke-linecap="round" opacity="0.65"/>'
        '<path d="M42 76 L39 82 M52 79 L52 86 M62 76 L65 82" stroke="#000" stroke-width="4" stroke-linecap="round" '
        'opacity="0.65"/>' % W),
    # --- Thomas's Astralab packs ---
    # every defiance answered: a crown of thorns
    "Reign of Torment": ("#b02838",
        '<path d="M14 80 L14 40 L30 58 L40 22 L50 50 L60 22 L70 58 L86 40 L86 80Z" %s/>'
        '<rect x="14" y="80" width="72" height="9" rx="2" %s/>'
        '<path d="M22 70 L78 70" stroke="#000" stroke-width="4" stroke-dasharray="6 6" opacity="0.55"/>' % (W, W)),
    # every darkness judged and weighed: balanced scales under a radiant point
    "Order of the Eternal Light": ("#ffe08a",
        '<path d="M50 4 L54 14 L64 16 L54 20 L50 30 L46 20 L36 16 L46 14Z" %s/>'
        '<path d="M50 30 L50 84 M34 88 L66 88 M18 38 L82 38" %s %s/>'
        '<path d="M18 40 L8 64 L28 64Z M82 40 L72 64 L92 64Z" %s %s/>'
        '<path d="M6 64 A12 8 0 0 0 30 64Z M70 64 A12 8 0 0 0 94 64Z" %s/>' % (W, S, sw(6), S, sw(3), W)),
    # a silent faith waiting for the final truth: an opened eye with a star for a pupil
    "The Final Revelation": ("#b080ff",
        '<path d="M6 50 Q50 6 94 50 Q50 94 6 50Z" %s/>'
        '<circle cx="50" cy="50" r="20" fill="#000" opacity="0.6"/>'
        '<path d="M50 34 L54 46 L66 50 L54 54 L50 66 L46 54 L34 50 L46 46Z" %s/>' % (W, W)),
}


# Painted versions (Thomas, 2026-12-07, about $1-2): one OpenAI picture per crest, described from the code-drawn glyph
# above so the two match, for big places only (adventure and Journey picker, region headers). Cards and filters keep
# the code-drawn crests. region -> (rim colour words, the glyph in words).
PAINT = {
    "Crimson Reach": ("blood-red", "a single drop of blood pierced top to bottom by a short straight blade"),
    "Iron Dominion": ("steel-grey", "a tall standard pole with a swallowtail war banner bearing three stacked chevrons"),
    "Frostmere": ("ice-blue", "a six-armed frost star rising above a low snow-covered burial mound"),
    "Gearhaven": ("amber", "a round-bellied glass alchemy flask with a lightning spark inside"),
    "Cinderholt": ("ember-orange", "a blacksmith's anvil with a tall flame burning above it"),
    "Hollowfen": ("marsh-green", "a hanging grave lantern on a short chain with a small flame inside"),
    "Saltspire": ("sea-teal", "a crooked leaning stone tower standing over two rolling waves"),
    "Starweald": ("lavender", "an astrolabe ring around a bright four-pointed star, a small moon at the ring's edge"),
    "Thornwild": ("leaf-green", "a single oak leaf on a short thorned stem"),
    "Gallowmere": ("old-gold", "a single large ornate key with a round bow, set diagonally"),
    "Veilspire": ("pale frost-blue", "an upright short sword above a mirror line, with its faint ghostly reflection below"),
    "Cinderforge": ("forge-orange", "a smith's hammer raised over a stack of metal ingots"),
    "Thornhollow": ("sage-green", "a two-leaf sprout above a level line with mirrored roots growing down below it"),
    "Varrow Marches": ("tan bronze", "two rolling hills with a small pennant flag planted on the higher one"),
    "Mirelight Fens": ("yellow-green", "a single moth with broad rounded wings, seen from above"),
    "Oakhallow": ("oak-brown", "a single acorn with its cap and stalk"),
    "Greywall": ("stone-grey", "a crenellated town wall with an arched gate and a bell above it"),
    "The Starfall": ("glowing teal", "a falling comet with three straight trails and a broken dashed ring around it"),
    "The Moonward Isles": ("rose-pink", "a crescent moon above a simple wooden shrine gate with two posts and a curved lintel"),
    "Hikari Academy": ("sakura-pink", "an open book with a five-pointed star seal floating above its pages"),
    "The Ashfall Frontier": ("brass", "a six-pointed lawman's star badge with ball tips"),
    "The Gaslit Veil": ("gaslight-green", "a three-branched candelabrum with three small flames"),
    "The Gilded Necropolis": ("gold", "a stepped stone tomb with a dark arched doorway and a small sun above it"),
    "The Drake Clans": ("fire-red", "a large dragon egg raked by three diagonal claw marks"),
    "The Hollow Carnival": ("violet", "a striped circus big-top tent with a small pennant on its peak"),
    "The Hellbreak": ("violet hellfire", "a flame bursting up through a cracked city street"),
    "The Forgotten One": ("warm amber", "a house roof over a single warmly lit front window"),
    "The Void War": ("cobalt blue", "a round planet split by a jagged crack with three small shards flying off it"),
    "Neon Verge": ("electric cyan", "a square microchip with circuit traces running out from all four sides"),
    "The Worldspine": ("weathered stone", "a jagged mountain peak with a closed sleeping eye carved into its face"),
    "Reign of Torment": ("dark crimson", "a crown of sharp thorn spikes on a heavy band"),
    "Order of the Eternal Light": ("pale gold", "balanced scales of judgement beneath a small radiant star"),
    "The Final Revelation": ("violet-gold", "a wide-open eye whose pupil is a four-pointed star"),
}
PAINT_STYLE = ("a painted heraldic crest emblem, object only: a shield with a flat top and a pointed base, a polished %s "
               "metal rim, a deep midnight-blue enamel field, and on it in raised ivory relief %s. Centred, front view, "
               "the whole shield in frame with a small margin, on a plain very dark background. Rich painted dark "
               "fantasy game icon, soft rim light, subtle glow in the rim colour, crisp bold silhouette that reads at a "
               "small size, high detail, no text, no letters")
PAINT_NEGATIVE = "text, letters, words, numbers, watermark, signature, logo, people, faces, frame, border, multiple shields"


def paint_rows():
    rows = []
    for n in REGIONS:
        rim, glyph = PAINT[n]
        rows.append({"category": "region_crests", "what": "painted region crest", "id": slug(n), "name": n,
                     "file": "region_crests/%s.jpg" % slug(n), "size": "1024x1024",
                     "shown_as": "region crest in big places (adventure picker, region headers)",
                     "prompt": PAINT_STYLE % (rim, glyph), "negative": PAINT_NEGATIVE, "pack": "base"})
    return rows


def write_paint_csv(path):
    import csv
    rows = paint_rows()
    with open(path, "w", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0]))
        w.writeheader()
        w.writerows(rows)


def slug(region):
    """Same as RegionArt.slug: lower case, a leading "the " dropped, other characters folded to single "_"."""
    s = str(region).strip().lower()
    if s.startswith("the "):
        s = s[4:]
    out, gap = "", False
    for ch in s:
        if ch.isascii() and ch.isalnum():
            if gap and out:
                out += "_"
            out += ch
            gap = False
        else:
            gap = True
    return out


PAINTED_DIR = ROOT / "art/region_crests"
PAINTED_SIZE = 192


def cut_painted(src_dir):
    """Painted crests (1024 px JPEGs on a dark backdrop) -> art/region_crests/<slug>.png: the backdrop cut away (flood
    fill from the edges over a slightly closed bright mask, so a dark rim with gaps still holds), cropped square and
    shrunk to PAINTED_SIZE."""
    from PIL import Image, ImageDraw, ImageFilter
    PAINTED_DIR.mkdir(parents=True, exist_ok=True)
    made = 0
    for n in REGIONS:
        src = pathlib.Path(src_dir) / (slug(n) + ".jpg")
        if not src.exists():
            continue
        im = Image.open(src).convert("RGB").resize((320, 320), Image.LANCZOS)
        bright = im.convert("L").point(lambda v: 255 if v > 34 else 0).filter(ImageFilter.MaxFilter(7))
        for xy in [(0, 0), (319, 0), (0, 319), (319, 319), (160, 0), (160, 319), (0, 160), (319, 160)]:
            if bright.getpixel(xy) == 0:
                ImageDraw.floodfill(bright, xy, 128)
        alpha = bright.point(lambda v: 0 if v == 128 else 255).filter(ImageFilter.MinFilter(5))
        alpha = alpha.filter(ImageFilter.GaussianBlur(1.2))
        im.putalpha(alpha)
        im = im.crop(alpha.getbbox())
        w, h = im.size
        side = max(w, h)
        sq = Image.new("RGBA", (side, side), (0, 0, 0, 0))
        sq.paste(im, ((side - w) // 2, (side - h) // 2))
        sq.resize((PAINTED_SIZE, PAINTED_SIZE), Image.LANCZOS).save(PAINTED_DIR / (slug(n) + ".png"), optimize=True)
        made += 1
    return made


def regions_in_use():
    """Every region a bundled champion names (the regions players filter by)."""
    used = set()
    for f in glob.glob(str(ROOT / "content/**/*.json"), recursive=True):
        if "/champions" not in f:
            continue
        try:
            data = json.load(open(f, encoding="utf-8"))
        except Exception:
            continue
        for c in data.get("champions", []) if isinstance(data, dict) else []:
            r = c.get("region")
            if isinstance(r, str) and r.strip():
                used.add(r.strip())
    return used


def missing():
    out = []
    for r in sorted(regions_in_use()):
        if r not in REGIONS:
            out.append("%s: no REGIONS row" % r)
        elif not (OUT / (slug(r) + ".png")).exists():
            out.append("%s: no assets/region_icons/%s.png" % (r, slug(r)))
        elif not (PAINTED_DIR / (slug(r) + ".png")).exists():
            out.append("%s: no painted crest art/region_crests/%s.png" % (r, slug(r)))
    return out


def icon_svg(name, size=SIZE):
    r = size * 27.5 / 64.0
    return ('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d">%s</svg>'
            % (size, size, crest(name, size / 2.0, size / 2.0 - r * 0.06, r)))


def crest_path(cx, cy, r):
    """The crest: a shield, flat top, pointed bottom (2.12 r tall, 1.84 r wide)."""
    top, side, bottom = cy - r, r * 0.92, cy + r * 1.12
    return ("M%.1f %.1f L%.1f %.1f L%.1f %.1f Q%.1f %.1f %.1f %.1f Q%.1f %.1f %.1f %.1f Z"
            % (cx - side, top, cx + side, top, cx + side, cy + r * 0.15,
               cx + side, cy + r * 0.8, cx, bottom, cx - side, cy + r * 0.8, cx - side, cy + r * 0.15))


def crest(name, cx, cy, r):
    col, body = REGIONS[name]
    g = r * 0.74
    return ('<path d="%s" fill="#0b1030" stroke="none"/>'
            '<path d="%s" fill="%s" fill-opacity="0.22" stroke="%s" stroke-width="%.1f"/>'
            '<g transform="translate(%.1f %.1f) scale(%.4f)"><g style="filter:none">%s</g></g>'
            % (crest_path(cx, cy, r), crest_path(cx, cy, r), col, col, max(1.2, r * 0.12),
               cx - g, cy - g * 0.92, 2 * g / 100.0, body.replace("#fff", "#f6ecd0")))


def sheet_svg():
    names = list(REGIONS)
    cols, cw, ch = 6, 230, 250
    rows = (len(names) + cols - 1) // cols
    w, h = cols * cw + 40, rows * ch + 110
    parts = ['<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d">' % (w, h),
             '<style>@font-face{font-family:Cinzel;src:url("file://%s")}text{font-family:Cinzel,serif;fill:#f0dca8}'
             '</style>' % FONT,
             '<rect width="100%" height="100%" fill="#0a0e1e"/>',
             '<text x="%d" y="50" font-size="30" text-anchor="middle" font-weight="700">REALMSWORN REGION ICONS</text>'
             % (w // 2),
             '<text x="%d" y="80" font-size="15" text-anchor="middle" fill-opacity="0.7">big crest, then the card '
             'badge size (16 px) and filter chip size (24 px)</text>' % (w // 2)]
    for i, n in enumerate(names):
        x = 20 + (i % cols) * cw + cw / 2
        y = 110 + (i // cols) * ch
        parts.append('<rect x="%.0f" y="%.0f" width="%d" height="%d" rx="10" fill="#141a33"/>'
                     % (x - cw / 2 + 6, y, cw - 12, ch - 12))
        parts.append(crest(n, x, y + 78, 56))
        parts.append(crest(n, x - 26, y + 176, 9))
        parts.append(crest(n, x + 20, y + 176, 13))
        label = n.upper()
        fs = 15 if len(label) < 20 else 12
        parts.append('<text x="%.0f" y="%.0f" font-size="%d" text-anchor="middle">%s</text>'
                     % (x, y + 222, fs, label))
    parts.append("</svg>")
    return "".join(parts)


def render(jobs):
    with tempfile.TemporaryDirectory() as tmp:
        spec = []
        for i, (svg, png, transparent) in enumerate(jobs):
            p = pathlib.Path(tmp) / ("j%d.svg" % i)
            p.write_text(svg, encoding="utf-8")
            spec.append({"svg": str(p), "png": str(png), "transparent": transparent})
        jl = pathlib.Path(tmp) / "jobs.json"
        jl.write_text(json.dumps(spec))
        subprocess.run(["node", str(RENDER), str(jl)], check=True)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--sheet")
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--cut", help="folder of generated painted crests (<slug>.jpg) to cut out into art/region_crests")
    ap.add_argument("--paint-csv", help="write the painted crests' prompts (tools/art/art_list/region_crests.csv)")
    a = ap.parse_args()
    if a.paint_csv:
        write_paint_csv(a.paint_csv)
        print("%d painted crest prompts -> %s" % (len(REGIONS), a.paint_csv))
        return
    if a.cut:
        print("%d painted crests -> art/region_crests" % cut_painted(a.cut))
        return
    if a.check:
        m = missing()
        for line in m:
            print(line)
        sys.exit(1 if m else 0)
    OUT.mkdir(parents=True, exist_ok=True)
    jobs = [(icon_svg(n), OUT / (slug(n) + ".png"), True) for n in REGIONS]
    if a.sheet:
        jobs.append((sheet_svg(), pathlib.Path(a.sheet).resolve(), False))
    render(jobs)
    index = {"schema_version": 1, "regions": {n: {"icon": slug(n), "colour": col} for n, (col, body) in REGIONS.items()}}
    (OUT / "regions.json").write_text(json.dumps(index, indent=1) + "\n", encoding="utf-8")
    print("%d region icons -> %s" % (len(REGIONS), OUT.relative_to(ROOT)))
    for line in missing():
        print("MISSING", line)


if __name__ == "__main__":
    main()
