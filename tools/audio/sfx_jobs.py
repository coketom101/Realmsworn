#!/usr/bin/env python3
"""Sound effect briefs for the ElevenLabs batch (2026-12-07, Thomas: AI sound effects "in all areas").

Writes tools/audio/jobs/sfx_full.json for tools/audio/elevenlabs_gen.py:
  core      every named sound in src/ui/sound.gd (NAMES, FALLBACK, KW_NAMES, UI_NAMES, MOMENT_NAMES, EXTRA_NAMES,
            the card-weight landings land_0..3); the most frequent ones get two or three takes (Sound rotates files)
  kw:<id>   every keyword of every bundled pack (assets/sfx/sound_map.json keywords that are not engine clips)
  theme:<r> every region and set's card-play accent
  champ:<c> every champion's arrival sting, in its region's sound
The code-made sounds stay as the fallback: a name with no file still plays its recipe.
All briefs are original and never name a game, studio, film or franchise.
Usage: python tools/audio/sfx_jobs.py
"""
import json, re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = Path(__file__).resolve().parent / "jobs/sfx_full.json"
TAIL = " Clean game sound effect, no music, no voice, no speech."
M = "eleven_text_to_sound_v3"

# name: (seconds, takes, brief)
CORE = {
    # cards and battle
    "click": (0.3, 2, "a soft wooden button click with a tiny brass tick, fantasy menu interface"),
    "draw": (0.5, 3, "a single playing card slid quickly off a deck, crisp paper swish"),
    "play": (0.6, 2, "a card snapped down onto a table with a soft magical shimmer"),
    "summon": (1.0, 2, "a creature summoned from a card, rising magical whoosh ending in a soft thump of arrival"),
    "spell": (1.0, 2, "a spell cast, bright arcane swirl with a sparkling release"),
    "spell_burst": (0.7, 1, "an instant spell, a sharp sudden magical snap and flash"),
    "spell_fast": (0.9, 1, "a quick spell, fast rising magical whoosh with a chime"),
    "spell_slow": (1.6, 1, "a slow powerful spell, deep building arcane hum swelling into a resonant release"),
    "attack": (0.8, 3, "a warrior charges forward to attack, sword swing whoosh with footsteps"),
    "hit": (0.5, 3, "a heavy weapon strike landing on armour, meaty impact with metal clang"),
    "block": (0.6, 2, "a shield blocks a sword blow, solid wooden and metal thud"),
    "nexus": (1.2, 2, "a magical crystal heart struck hard, deep crystalline crack with a low boom"),
    "death": (1.0, 2, "a creature defeated and fading into dust, soft collapse with a dissolving magical sigh"),
    "level_up": (2.5, 1, "a magical power-up, rising crystalline shimmer and choir-like pad blooming into a bright golden chime burst"),
    "victory": (5.0, 1, "short triumphant victory fanfare, bold brass and timpani rising to a bright final chord"),
    "defeat": (4.0, 1, "short defeat sting, slow falling low strings and a sombre horn over a soft drum"),
    "heal": (1.2, 1, "a warm healing spell, soft glowing chimes and a gentle rising shimmer"),
    "reward": (1.5, 1, "a reward revealed, sparkling chime cascade with a warm magical swell"),
    "land_0": (0.6, 1, "a single light playing card set down on a wooden table, soft papery tap, crisp and close"),
    "land_1": (0.8, 1, "a thick card slapped firmly onto a wooden table, solid wooden thump with a short leathery slap"),
    "land_2": (1.4, 1, "a heavy stone slab dropped onto a wooden table, deep thud with a crunch of gravel and a short low rumble"),
    "land_3": (2.5, 1, "a colossal giant stomps the ground, huge deep boom with a rolling rumble and small rocks and grit falling afterwards"),
    # adventure, shop and menus
    "buy": (0.8, 1, "coins dropped onto a merchant's wooden counter, a purchase made"),
    "map_move": (0.7, 2, "a game piece slid across a parchment map, soft leathery footsteps"),
    "coins": (0.9, 2, "a small pile of gold coins jingling into a pouch"),
    "chest": (1.4, 1, "an old wooden treasure chest creaking open with a sparkle of treasure inside"),
    "shop_bell": (1.0, 1, "a little brass shop door bell ringing as the door opens"),
    "door": (1.2, 1, "a heavy wooden door creaking open"),
    "page": (0.6, 2, "a page of an old book turned, crisp parchment rustle"),
    "book": (1.0, 1, "an old leather tome opened, thick cover thump and pages fluttering"),
    "gong": (2.5, 1, "a huge bronze gong struck once, deep ominous shimmer announcing a boss"),
    "equip": (0.8, 1, "a magic item fitted onto armour, metal buckle click and a soft enchantment hum"),
    "dice": (1.0, 1, "two bone dice rolled across a wooden table"),
    "gem": (0.9, 1, "a precious gem set down, bright crystalline clink with sparkle"),
    "chains": (1.0, 1, "heavy iron chains rattling and tightening"),
    "tear": (0.6, 1, "a parchment card torn in half"),
    "cloth": (0.7, 1, "a heavy cloth cover pulled away with a swish"),
    # keyword moments (engine keywords)
    "kw_glass": (1.0, 1, "a glowing magical shield shatters like thin glass, bright crack followed by tinkling shards"),
    "kw_rune": (0.9, 1, "a protective rune flares and absorbs a spell, humming magical ward pulse"),
    "kw_clang": (0.6, 1, "a blow glances off thick armour, hard metallic clang"),
    "kw_boom": (1.2, 1, "an overpowering strike smashes through, heavy boom with debris"),
    "kw_drain": (1.0, 1, "life force drained from a foe, dark sucking whoosh into a warm pulse"),
    "kw_whoosh": (0.5, 1, "a lightning-fast strike, sharp blade whoosh"),
    "kw_roar": (1.2, 1, "a fierce beast roar of fury, short and powerful"),
    "kw_heal": (1.0, 1, "wounds closing with a soft regenerating shimmer"),
    "kw_soul": (1.3, 1, "a spirit escaping a fallen body, ghostly rising wail and shimmer"),
    "kw_frost": (1.2, 1, "ice rapidly freezing over a creature, crackling frost spreading with a sharp icy crunch"),
    "kw_stun": (0.9, 1, "a creature stunned, dizzy ringing impact with a wobbling tone"),
    "kw_pop": (0.5, 1, "a small magical bubble pop with a sparkle"),
    # interface (2.0)
    "hover": (0.2, 1, "a very soft short airy tick, subtle interface hover"),
    "flip": (0.5, 2, "a card flipped over quickly, light paper flick"),
    "round": (1.8, 1, "a new round begins, soft airy swell with a low drum hit"),
    "vs_whoosh": (0.9, 1, "a big cinematic whoosh as two banners sweep across the screen"),
    "vs_impact": (1.6, 1, "a dramatic cinematic impact boom with a metallic ring, two champions face off"),
    "dial": (0.5, 1, "a heavy brass dial turned with a firm click"),
    "rise": (1.2, 1, "a magical rising shimmer, choices appearing"),
    # battle moments (2.0)
    "pass": (0.5, 1, "a soft airy whoosh, passing the turn"),
    "token": (0.8, 1, "a metal war token flipped and slapped down, ready to attack"),
    "clash": (0.9, 2, "two swords clash together hard, ringing steel impact"),
    "buff": (0.9, 1, "a creature grows stronger, rising warm magical swell"),
    "debuff": (0.9, 1, "a creature weakened, falling dark magical drone"),
    "keyword": (0.6, 1, "a magical sigil lights up, short bright chime"),
    "resolve": (0.8, 1, "a spell resolves, sparkling magical release"),
    "explode": (2.5, 1, "a giant magical crystal heart explodes, huge shattering blast with debris"),
    "sweat": (0.6, 1, "a nervous gulp moment, a tiny tense wobble sound"),
    "flex": (1.0, 1, "a mighty power surge, heavy energy swell with a bass thump"),
    "overkill": (1.2, 1, "a brutal finishing blow, heavy crunching impact with a booming tail"),
    "tab": (0.3, 1, "a soft leather tab pressed, quiet click"),
    "back": (0.35, 1, "a soft backwards swish, closing a menu"),
    "confirm": (0.6, 1, "a satisfying confirm, warm wooden click with a bright chime"),
    "toggle": (0.3, 1, "a small brass switch toggled"),
    "open": (0.6, 1, "a menu panel opening, soft airy parchment swish"),
    "pick": (0.4, 1, "a small item picked, light bright tick"),
    "screen": (0.9, 1, "a gentle airy swell as a new screen opens"),
    "card_add": (0.7, 1, "a card added to a deck, paper slide with a soft magical sparkle"),
    "card_remove": (0.8, 1, "a card removed from a deck, paper tear dissolving into dust"),
    # extras
    "deny": (0.4, 1, "a short dull wooden knock, not allowed"),
    "fanfare": (3.0, 1, "short celebratory brass fanfare, a quest completed"),
    "fanfare_soft": (2.0, 1, "a gentle soft fanfare on harp and flute, a small achievement"),
    "star": (1.6, 1, "a star in a constellation lit, bright celestial chime with a sparkling tail"),
    "heal_arrive": (2.0, 1, "arriving at a healer's sanctuary, warm glowing chimes and soft wind"),
    "defeat_drum": (2.0, 1, "a hero falls, a single deep war drum hit with a falling low tone"),
    "curse": (1.5, 1, "a dark curse cast, whispering sinister swirl with a low thud"),
    "xp_tick": (0.15, 1, "a tiny bright tick of experience filling"),
}

# The sound world of each region or set: used for its card-play accent and its champions' arrival stings.
SOUND_OF = {
    "crimson reach": "war drums, low brass and a harsh blood-red arena feel",
    "iron dominion": "a snare roll, a military brass call and clanking iron",
    "frostmere": "icy crystalline chimes, cracking ice and cold wind",
    "gearhaven": "ticking clockwork, brass gears whirring and a puff of steam",
    "cinderholt": "a hammer on an anvil, roaring forge fire and embers",
    "hollowfen": "eerie swamp bubbles, ghostly whispers and dripping water",
    "saltspire": "crashing waves, a creaking ship and a sea bell",
    "starweald": "celestial harp shimmer, starlight chimes and a soft choir",
    "thornwild": "rustling leaves, a wooden flute and a creaking old tree",
    "cinderforge": "molten metal pouring and a heavy anvil strike",
    "gallowmere": "a creaking gallows rope and a cold dark toll",
    "greywall": "stone walls, a heavy gate slam and a war horn",
    "mirelight fens": "glowing marsh lights, bubbling bog and soft chimes",
    "oakhallow": "a cosy village, wooden creaks and birdsong",
    "thornhollow": "brambles snapping and a low woodland drum",
    "varrow marches": "galloping horses and a rallying horn",
    "veilspire": "a mystic tower, shimmering veils and a soft choir",
    "the starfall": "alien synth warble, a sci-fi energy hum and a glassy ping",
    "the moonward isles": "a bamboo flute breath, a wooden temple block and a katana unsheathed",
    "hikari academy": "a sparkly anime-style magic chime, a school bell and a bright synth swish",
    "the ashfall frontier": "a revolver hammer click, a twangy guitar note and a whip crack",
    "the gaslit veil": "a gothic organ chord, a music box and a creaking manor door",
    "the gilded necropolis": "desert wind, rattling scarabs and a golden sistrum shake",
    "the drake clans": "a dragon roar, beating leathery wings and a war horn",
    "the hollow carnival": "a wobbly calliope note, a squeaky circus horn and a balloon squeak",
    "neon verge": "a cyberpunk glitch, a neon buzz and a digital synth hit",
    "the titanfall steppe": "earth-shaking footsteps, a rumble and a distant thunder",
    "the worldspine": "huge grinding stone, an earthquake rumble and a titanic horn",
    "the hellbreak": "a distorted electric guitar chug, a shotgun pump and a burst of hellfire",
    "the forgotten one": "a front door opening onto a warm lit hallway, a happy dog bark and a kettle click",
    "the void war": "a deep starship engine thrum, a laser bolt zap and a wet alien chitter",
    "reign of torment": "rattling chains, a cruel dark organ hit and a whip",
    "order of the eternal light": "a radiant choir, church bells and a holy shimmer",
    "the final revelation": "a cosmic hum, a reversed swell and a deep otherworldly boom",
}


def slug(s):
    return re.sub(r"[^a-z0-9]+", "_", s.lower()).strip("_")


def content(kind):
    rows = []
    for f in sorted((ROOT / "content").rglob("*.json")):
        rel = f.relative_to(ROOT / "content").parts
        if rel[0] not in ("base", "packs"):
            continue
        inner = rel[1:] if rel[0] == "base" else rel[2:]
        if not (inner == (kind + ".json",) or (len(inner) == 2 and inner[0] == kind)):
            continue
        data = json.loads(f.read_text(encoding="utf-8"))
        rows += [r for r in data.get(kind, []) if isinstance(r, dict) and r.get("id")]
    return rows


FAMILY_WORDS = {
    "glass": "a bright glassy magical chime", "choir": "a short holy choir swell", "pluck": "a plucked string with nature magic",
    "dark": "a dark ghostly swirl", "chime": "a sparkling chime", "growl": "a beastly growl", "bell": "a ringing bell tone",
    "metal": "a metallic armour ring", "whoosh": "a fast wind whoosh", "drum": "a rallying drum hit", "crackle": "a crackling fire burst",
    "synth": "a sci-fi energy zap", "bubble": "a bubbling poison gurgle", "blade": "a sharp blade swipe", "coin": "jingling gold coins",
    "wood": "a ticking wooden clock tock", "ice": "a crackle of frost", "thunder": "a heavy thunder impact", "drip": "a deep water splash",
    "drain": "a draining life-force whoosh",
}

# Keywords whose sound should say what they do, not just their sound family (Hellbreak, 2026-12-07).
KW_WORDS = {
    "hellbreak:hellforged": "a hammer ringing on white-hot steel with a hiss of hellfire",
    "hellbreak:flourish": "a quick blade twirl whoosh ending in a bright sparkle",
    "hellbreak:pinned": "a throwing knife thudding into wood with an electric crackle",
    "hellbreak:homing": "a spinning blade whirring away and snapping back into a hand",
    "hellbreak:foretold": "a single clock tick and a soft glassy chime",
    "hellbreak:sharpshot": "a suppressed rifle shot and a shell casing tinkling on concrete",
    "hellbreak:hotblood": "a heartbeat thump into a roaring flame",
    "hellbreak:debt": "gold coins clinking into a heavy iron vault",
    "hellbreak:infused": "a syringe plunger and a thick bubbling liquid",
    "hellbreak:quarry": "a hunting horn note and an arrow thunk",
    "hellbreak:bewitched": "a sultry red-smoke whoosh and fluttering moth wings",
    "hellbreak:carriage": "a heavy train coupling clank and a hiss of brakes",
    "voidwar:heat": "a furnace vent roaring and metal plates ticking hot",
    "voidwar:locked_on": "a targeting computer beeping faster into a solid lock tone",
    "voidwar:linked": "two heavy cable couplings clamping together with an electric hum",
    "voidwar:airspeed": "a jet engine spooling up and a fast flyby whoosh",
    "voidwar:weighted": "a deep gravity thrum pressing down and metal groaning",
    "voidwar:sunblade": "a radiant blade of light igniting with a bright chime",
    "voidwar:riftstep": "a tear in space ripping open and snapping shut",
    "voidwar:refract": "a beam of light splitting through crystal with three bright pings",
    "voidwar:ward": "a golden barrier seal humming and cracking",
    "voidwar:recorded": "a clock mechanism winding backwards with a soft echo",
    "voidwar:gorge": "a wet snapping bite and a hungry growl",
    "voidwar:spores": "a pod bursting into a hiss of drifting spores",
    "voidwar:carapace": "a chitin shell plate cracking off with a crunch",
    "voidwar:assimilated": "a slimy tendril latching on and a low psychic hum",
    "voidwar:reactive": "alien scales rippling and hardening with a click",
    "forgotten:shy": "a quick nervous gulp and a soft shuffle backwards",
    "forgotten:devoted": "a warm heartbeat thump with a gentle sparkle",
    "forgotten:insisted": "a firm finger tapping a table three times",
    "forgotten:underlay": "a soft rug being unrolled across a wooden floor",
    "forgotten:thick_pile": "a deep plush carpet squish under a heavy boot",
    "forgotten:doormat": "boots being wiped hard on a bristly doormat",
    "forgotten:hearth_rug": "a cosy crackling fireplace and a soft cushion flump",
    "forgotten:wet_floor": "a squeaky trainer slipping on a wet tiled floor",
    "forgotten:bleach": "a spray bottle squirt and a sharp fizzing hiss",
    "forgotten:polish": "a cloth squeaking as it buffs a shiny surface",
    "forgotten:dust_sheet": "a big cloth sheet flapping down over furniture",
    "forgotten:tidy_away": "toys swept into a box and the lid snapping shut",
    "forgotten:antidote": "a little glass vial uncorked and a calming bubbly fizz",
    "forgotten:lab_bench": "glass test tubes clinking and a bunsen burner whoomph",
}

# Champions whose sting should be about their play, not their story (The Forgotten One, 2026-12-09).
CHAMP_WORDS = {
    "forgotten:emberlyn": "a gentle heroine who calls her two loyal little dachshunds to her side",
    "forgotten:tamlin": "a kind young man who snaps into a furious goblin-like rage form",
    "forgotten:tad": "a small inventor who builds bottle rockets, box tanks and wind-up robots",
    "forgotten:jalena": "a glamorous woman with designer handbags who always gets her way",
    "forgotten:jarek": "a carpet fitter who rolls out rugs to shield his family",
    "forgotten:juleth": "a house-proud mother who mops, sprays and polishes every enemy spot",
    "forgotten:professor": "a mad-scientist professor with bubbling test tubes and a notebook",
    "forgotten:drystan": "a teacher holding up a torch to light the way for his young pupil",
}


def jobs():
    out = []
    for name, (secs, takes, brief) in CORE.items():
        for t in range(1, takes + 1):
            out.append({"id": f"{name}_{t}" if takes > 1 else name, "kind": "sfx", "sound": name, "seconds": secs,
                        "model": M, "prompt": brief[0].upper() + brief[1:] + "." + TAIL, "note": f"core {name}"})
    smap = json.loads((ROOT / "assets/sfx/sound_map.json").read_text())
    kws = {k["id"]: k for k in content("keywords")}
    for kid, r in sorted(smap["keywords"].items()):
        if "clip" in r:
            continue
        kw = kws.get(kid, {})
        name = kw.get("name", kid.split(":")[-1].replace("_", " ").title())
        out.append({"id": "kw_" + slug(kid), "kind": "sfx", "sound": "kw:" + kid, "seconds": 1.0, "model": M,
                    "prompt": f"Short fantasy card game ability sound for a power called {name}: {KW_WORDS.get(kid) or FAMILY_WORDS.get(r['v'], 'a magical chime')}, "
                              f"punchy and distinct, under one second.{TAIL}", "note": f"keyword {kid}"})
    for theme in sorted(smap["themes"]):
        desc = SOUND_OF.get(theme, "a short magical accent")
        out.append({"id": "theme_" + slug(theme), "kind": "sfx", "sound": "theme:" + theme, "seconds": 0.8, "model": M,
                    "prompt": f"Very short accent as a card from {theme} is played: {desc}. Under one second.{TAIL}",
                    "note": f"region accent {theme}"})
    champs = {c["card"]: c for c in content("champions") if c.get("card")}
    for card, r in sorted(smap["champions"].items()):
        c = champs.get(card, {})
        name = c.get("name", card.split(":")[-1].replace("_", " ").title())
        desc = re.split(r"(?<=[.!?])\s", c.get("description", "").strip())[0][:160]
        style = SOUND_OF.get(r.get("theme", ""), "a magical shimmer")
        desc = CHAMP_WORDS.get(card, desc)
        about = f" Character: {desc}" if desc else ""
        out.append({"id": "champ_" + slug(card), "kind": "sfx", "sound": "champ:" + card, "seconds": 2.0, "model": M,
                    "prompt": f"Signature arrival sting for a fantasy card game champion named {name}.{about} Sound palette: {style}. "
                              f"A rising whoosh into a bold signature hit, two seconds.{TAIL}", "note": f"champion {card}"})
    return out


if __name__ == "__main__":
    j = jobs()
    OUT.write_text(json.dumps({"jobs": j}, indent=1) + "\n")
    secs = sum(x["seconds"] for x in j)
    by = {}
    for x in j:
        k = x["sound"].split(":")[0] if ":" in x["sound"] else "core"
        by[k] = by.get(k, 0) + 1
    print(f"{len(j)} sounds {by}, {secs:.0f} s, about {round(secs * 11.4):,} credits")
