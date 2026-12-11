#!/usr/bin/env python3
"""A painted scene picture for every story event (2026-12-11, Thomas approved painting the story events of
tools/events_batch2.py, which until then borrowed the regional paintings).

    python tools/art/event_scenes.py            writes tools/art/art_list/event_scenes.csv (the prompts)
    python tools/art/event_scenes.py --check    exits 1 when a story event has no SCENES row, no picture in
                                                art/scenes, or a row is left over for an event that is gone

Files: art/scenes/<pack>--story_<key>.jpg (ArtFolder kind "scenes", id = the event id). tools/events_batch2.py
points an event's `art` at its own picture when the file exists (else the regional painting), and
AdventureScreens.scene_file shows it as the event page's backdrop, so keep the subject left of centre: the story
panel covers the right third.

Generate: tools/art/openai_batch.py --csv tools/art/art_list/event_scenes.csv --out /mnt/project-files/art/generated
--quality medium (1536x1024, about $0.035 a picture), then shrink to 960 wide like the other scenes
(python tools/art/event_scenes.py --shrink <generated dir>). A new story event needs a SCENES row and its picture
(tests/test_event_scenes.py). Our own scenes only: no franchise characters, places or looks, no names in prompts.
"""
import csv
import glob
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
OUT = os.path.join(HERE, "art_list", "event_scenes.csv")
WIDTH = 960

sys.path.insert(0, HERE)
import region_art  # noqa: E402

LANDS = {k: v for k, v in region_art.REGIONS.items()}
LANDS.setdefault("The Drake Clans", ("rugged highland clan country of crags, rope bridges, longhouses carved into cliffs "
                                     "and great drakes circling smoky peaks", region_art.STYLE))
WILDS = ("a wild dark fantasy borderland of old roads, hills, forests and ruins", region_art.STYLE)

FRAME = ("painted scene illustration for a story event in a card game, one single scene, wide composition with the "
         "main subject left of centre and a calmer, darker right third, any people seen at small or medium size "
         "and fully clothed")
NEGATIVE = ("text, letters, words, numbers, watermark, signature, logo, frame, border, panels, split screen, "
            "user interface, close-up faces")

# event id -> the scene (what is happening, in a sentence or two). Characters are our own, never famous ones.
SCENES = {
    # ---- Crimson Reach
    "base:story_reach_blood_oath": "a tall standing stone on a red steppe streaked with rust-red handprints and carved "
        "oath marks, a lone traveller reaching a hand towards it, war banners stuck in the ground around it",
    "base:story_reach_pit_fighter": "a scarred grey-bearded old arena fighter sitting on a rock by the road, sharpening a "
        "long curved blade on a whetstone, a ruined fighting pit behind him",
    "base:story_reach_red_market": "a crowded night market of stalls hung with blood-red silk and racks of iron weapons "
        "and armour, lanterns, merchants haggling, a fighting ring lit by torches in the background",
    # ---- Iron Dominion
    "base:story_dominion_conscription": "a stern iron checkpoint gate on a muddy road, an armoured officer with a ledger "
        "counting a line of travellers, soldiers with steel banners, a fortress city on a crag beyond",
    "base:story_dominion_war_college": "old generals in grey uniforms arguing around a great sand table covered in "
        "miniature fortresses and armies, inside a vaulted stone hall with tall windows and maps on the walls",
    "base:story_dominion_iron_tithe": "a tax collector in black iron armour and a tall helm standing at a toll bridge "
        "with an open strongbox and a ledger, a cart of turnips waiting on the road",
    # ---- Frostmere
    "base:story_frost_sleeping_giant": "an enormous frost giant asleep half buried in snow, a bulging sack of gold and "
        "plunder tucked under one huge arm, a tiny traveller creeping towards it across the snow",
    "base:story_frost_ice_mirror": "a frozen lake as smooth as a mirror, a lone traveller looking down at a reflection "
        "that stands taller and shines with power, snowy mountains and pale winter light",
    "base:story_frost_hearth_hall": "a great timber longhouse with its doors thrown open on a snowy night, a roaring fire "
        "inside, furs, drinking horns and hunters at long tables, warm orange light spilling onto the snow",
    # ---- Gearhaven
    "base:story_gear_patent_office": "a cluttered brass office piled to the ceiling with blueprints and rolled plans, a "
        "small spectacled clerk behind a huge desk with a stamp, pneumatic tubes and gears in the walls",
    "base:story_gear_runaway_automaton": "a small round brass automaton with big glass lens eyes and a little key in its "
        "back following a traveller down a cobbled street, copper pipes and furnace-lit chimneys behind",
    "base:story_gear_steam_baths": "tiled bath-house pools steaming under copper pipes and brass valves, warm lamplight "
        "through the steam, towels and tools hung on hooks, arched brick ceiling",
    # ---- Cinderholt
    "base:story_cinder_ash_prophet": "a robed prophet with ash-smeared hands kneeling over a bed of glowing cinders, "
        "reading shapes in the sparks, a volcano smoking in the dark sky behind",
    "base:story_cinder_forge_trial": "a vast forge hall carved into a mountain, a huge anvil glowing with white-hot metal, "
        "smiths in leather aprons holding out a heavy hammer, sparks flying, rivers of lava beyond",
    "base:story_cinder_lava_crossing": "a burned bridge over a slow river of glowing lava, a line of dark stepping stones "
        "leading across, a lone traveller poised to jump, smoke and embers in the air",
    # ---- Hollowfen
    "base:story_fen_bog_witch": "a hunched bog witch in a ragged shawl stirring a black iron cauldron on a misty marsh "
        "island, old coins and rain-water in the pot, dead trees and green will-o-wisps around",
    "base:story_fen_will_o_wisps": "small pale green lights bobbing over black marsh water in a line, leading between "
        "dead trees into the mist, a lantern-less path of reeds",
    "base:story_fen_frog_court": "a whimsical court of frogs wearing tiny reed crowns sitting on lily pads and a mossy "
        "log as judges, a very small guilty newt in the dock, misty marsh at dusk",
    # ---- Saltspire
    "base:story_salt_message_bottle": "a glass bottle washed up on a stormy pebble beach with a rolled map inside, a "
        "jagged sea stack rock offshore, moonlight on big waves",
    "base:story_salt_mutiny": "the deck of a sailing ship at dusk, a captain tied to the main mast, an angry crew with "
        "cutlasses and lanterns shouting, rough sea and torn sails",
    "base:story_salt_siren_song": "a pale glowing figure singing on a sea rock in the moonlight, faint drifting ribbons "
        "of light over the water towards the shore, a lonely coastal road",
    # ---- Starweald
    "base:story_weald_falling_star": "a bright falling star streaking low over a dark forest and crashing into a glowing "
        "crater among the trees, shards of light ringing out like music",
    "base:story_weald_moon_well": "an ancient stone well in a moonlit monastery courtyard, silver water glowing inside "
        "it, constellations bright in the sky, a coin falling into the light",
    "base:story_weald_star_cartographer": "an astronomer in star-patterned robes at a brass telescope and a table of star "
        "charts on a mountain terrace at night, the sky full of bright constellations",
    # ---- Thornwild
    "base:story_thorn_wolf_mother": "a huge grey she-wolf standing across a forest path with her cubs behind her, "
        "watchful but calm, giant mossy oaks and shafts of green light",
    "base:story_thorn_green_man": "a tall gentle figure made of moss, bark and branches with leaves for hair, offering a "
        "glowing seed in an open wooden hand, deep ancient forest",
    "base:story_thorn_bramble_maze": "a maze of huge thorny brambles swallowing an old road, a glint of gold at its "
        "heart, twisted thorn walls taller than a person, late afternoon light",
    # ---- wanderers and road events (any region)
    "base:story_wandering_bard": "a travelling bard with a lute and a feathered hat playing by a campfire on a hillside "
        "road at dusk, a pack and a walking stick beside him",
    "base:story_crossroads_shrine": "a crossroads where three paths split, three small stone shrines with different "
        "offerings: a sheaf of cards, a bowl of herbs and a pile of coins, candles and an old signpost",
    "base:story_travelling_tinker": "a tinker's painted cart hung with clanking pots, pans and tools, a cheerful tinker "
        "woman mending something at a little workbench beside it on a country road",
    "base:story_deserter": "a ragged soldier with no banner crouching in roadside reeds, her torn tabard and helmet at her "
        "feet, finger raised to her lips, a column of distant troops on the horizon",
    "base:story_abandoned_camp": "an abandoned camp in a forest clearing: a fire still smouldering, a full cooking pot, "
        "bedrolls and a packed rucksack left behind, overturned stools",
    "base:story_riddle_gate": "a massive stone gate in a cliff with a great carved stone face in its arch, its mouth "
        "open as if speaking, ivy and torches, a narrow road leading to it",
    "base:story_field_hospital": "a field hospital of canvas tents behind a battlefield, wounded travellers on cots, "
        "surgeons with lanterns and bandages, rain-soaked ground",
    "base:story_old_well": "an old moss-covered wishing well in a village square at twilight, coins glinting deep in the "
        "water, a wooden bucket and rope, lanterns",
    "base:story_masked_duellist": "a duellist in a silver mask and a long coat bowing with a rapier in a moonlit ruined "
        "courtyard, fallen leaves, a single torch",
    "base:story_card_sharp": "a grinning card sharp in a striped waistcoat fanning a hand of blank-faced cards across a "
        "barrel top outside a roadside inn, candlelight, coins on the barrel",
    "base:story_pilgrims": "a long line of robed pilgrims with staffs and lanterns walking a mountain road towards a "
        "distant shrine on a peak at dawn",
    "base:story_dark_bargain": "a hooded stranger sitting at a campfire at night, the fire light casting no shadow behind "
        "him, holding out a small glowing box, dark woods around",
    "base:story_torn_map_1": "a torn third of an old parchment map half hidden under a lifted stone at the roadside, "
        "a beetle scurrying away, morning light",
    "base:story_torn_map_2": "a peddler at a market stall holding up a scrap of old map that matches another torn piece "
        "laid on the counter, trinkets and lanterns on the stall",
    "base:story_torn_map_3": "a deep hole dug at the foot of a lone landmark rock, a shovel, the pieces of an old map "
        "laid together, an iron-bound treasure chest just uncovered, golden glow",
    "base:story_stray_1": "a thin clever-eyed stray dog sitting on a dusty road staring at a traveller's pack, "
        "evening light, a milestone",
    "base:story_stray_2": "a happy stray dog with a wagging tail on a forest road, a shiny jewelled trinket held in its "
        "mouth, dappled light",
    "base:story_stray_3": "a pack of lean wild dogs led by a happy stray coming out of a dark forest edge, alert and "
        "protective around a lone traveller, moonlight",
    "base:story_debt_1": "a smiling well-dressed moneylender in a fur collar holding out a heavy purse of coins in a "
        "candlelit counting house, ledgers and scales behind",
    "base:story_debt_2": "a tall collector in a dark coat and wide hat stepping out of the shadows of a narrow alley at "
        "night, a ledger under one arm, a lamp behind him",
    "base:story_debt_3": "a bright merchant guild hall with shelves of goods, crates and banners, guild merchants "
        "welcoming a traveller with open arms, warm daylight",
    "base:story_rival_1": "a young armoured champion blocking a narrow mountain road with a drawn sword, cape blowing, "
        "a confident stance, dramatic clouds",
    "base:story_rival_2": "the same young champion returning, now scarred and battle-worn, in a storm on a broken stone "
        "bridge, sword raised, lightning in the sky",
    "base:story_road_spoils": "a battlefield after the fight, scattered shields, a dropped satchel and a few cards and "
        "coins in the grass, smoke drifting, low sun",
    "base:story_road_wounded_foe": "a wounded enemy soldier slumped against a tree on the edge of a battlefield, a "
        "dropped weapon at their side, looking up, grey light",
    "base:story_road_camp": "a small campfire on a hilltop at night after a battle, a bedroll, a cooking pot and a deck "
        "of cards spread on a cloth, stars above",
    "base:story_road_shortcut": "a steep narrow goat track climbing a sheer cliff face, a goat perched on a ledge, a "
        "long winding road far below",
    "base:story_road_peddler": "a peddler with an enormous pack of goods, blades, blankets and kettles hanging from it, "
        "hurrying along a road towards a smoking battlefield",
    "base:story_road_victory_song": "villagers coming out of a small village singing, carrying bread, a fiddle and "
        "baskets towards a battlefield at sunset",
    "base:story_road_lucky_coin": "a single gold coin lying heads-up in the mud of a battlefield, a broken helmet nearby, "
        "a beam of light on the coin",
    "base:story_road_old_soldier": "an old grey-haired woman soldier sitting on a hilltop with a notebook, a spyglass "
        "and a walking stick, looking down over a battlefield",
    "base:story_road_messenger": "a messenger bird with a small scroll tied to its leg landing on a gloved hand on a "
        "windswept road, clouds and distant hills",
    "base:story_road_broken_wagon": "a merchant's wagon tipped in a muddy ditch with a broken wheel, crates spilling "
        "out, a worried merchant standing beside it, drizzle",
    "base:story_road_trophy": "an enemy leader's fallen banner, a horned helm and a gold ring lying together on a "
        "trampled battlefield, smoke and evening light",
    "base:story_road_rain": "sudden heavy rain over a muddy battlefield, the mouth of a dry cave glowing with a small "
        "fire in a hillside, puddles and grey sky",
    # ---- Astralab packs
    "astra_elight:story_vigil_chapel": "a white stone chapel lit by hundreds of candles that never go out, a lone "
        "armoured knight kneeling in vigil before a radiant altar, golden light",
    "astra_elight:story_road_alms": "pilgrims in white and gold robes handing out bread and blessings beside a roadside "
        "shrine after a battle, warm sunlight beams",
    "astra_rev:story_last_prophecy": "a wild-eyed prophet on a broken pillar pointing at a sky where galaxies swirl and "
        "the land cracks apart, a great countdown of falling stars",
    "astra_rev:story_road_omen": "the sky splitting open over a battlefield, a vast cosmic shape looking down through "
        "the rift in magenta and gold light, a lone figure below",
    "astra_torment:story_thorned_court": "a lavish feast table in a hall of black iron and thorns, sinister courtiers in "
        "violet silk with too-wide smiles, an empty seat of honour, purple torchlight",
    "astra_torment:story_road_chains": "broken iron chains and open shackles lying on the ground of a cruel prison camp "
        "after its guards have fallen, freed prisoners standing up, violet dusk",
    # ---- Worlds Beyond
    "beyond:story_crash_beacon": "an alien escape pod half buried in glassy sand, a beacon on its hull pulsing teal "
        "light, something glowing faintly behind its frosted window",
    "beyond:story_spore_bloom": "clouds of glowing blue spores drifting up from a smoking crater among strange alien "
        "plants, bioluminescent light",
    "beyond:story_tea_ceremony": "an old tea master in plain robes pouring tea on a low wooden platform by a moonlit "
        "island shrine, paper lanterns and misty pines",
    "beyond:story_paper_lanterns": "villagers floating glowing paper lanterns on a dark river at night beneath a curved "
        "wooden bridge, hundreds of warm lights on the water",
    "beyond:story_school_festival": "a lively school festival in a courtyard with food stalls, paper decorations, a "
        "small stage for a talent show, students in blazers and trousers, cherry blossoms and sunset light",
    "beyond:story_love_letter": "a pink envelope sealed with a small heart sticker tucked into an open school locker "
        "in an empty sunset-lit corridor, falling cherry petals outside the window",
    "beyond:story_poker_table": "a smoky frontier saloon with a round poker table, five shadowy strangers with cards, "
        "one empty chair and a pot of gold coins, lamplight",
    "beyond:story_wanted_poster": "a wanted poster nailed to a wooden post in a dusty frontier town, the poster showing "
        "a rough sketched face with no words readable, a lone horse riding away into the ash haze",
    "beyond:story_seance_parlour": "a Victorian parlour lit by a single blue candle, a medium in a veil seated at a round "
        "table with joined hands, faint ghostly wisps rising, heavy drapes",
    "beyond:story_fog_lamp": "a lamplighter with a long pole and a lantern walking a fog-bound gaslit street at night, "
        "cobblestones and iron railings, sickly green glow",
    "beyond:story_weighing_hall": "a silent golden hall of an invented ancient tomb kingdom, a huge pair of golden scales "
        "with a single white feather on one pan and the other pan empty, lapis columns and torchlight",
    "beyond:story_sand_glass": "an enormous ornate hourglass taller than a person half uncovered from a desert dune, "
        "sand still running inside it, gold and lapis frame, a sunset sky",
    "beyond:story_egg_nest": "a nest of large warm scaly drake eggs glowing faintly among rocks on a high crag, no mother "
        "in sight, a dark shape far off in the sky",
    "beyond:story_clan_feast": "drake riders feasting around a whole boar roasting over dragonfire in a cliffside hall, "
        "a great drake curled behind them, tankards raised",
    "beyond:story_fortune_machine": "an old carnival fortune teller machine in a glass booth, a painted wooden puppet "
        "with a cracked porcelain face and a jester cap of patchwork silk, a coin slot glowing, night fairground",
    "beyond:story_ring_toss": "a creepy carnival ring toss booth with bottles and prizes, a grinning barker with too many "
        "teeth holding out three rings, flickering bulbs and fog",
    "beyond:story_black_clinic": "a cramped back-alley surgery in a neon-lit city, a surgeon chair, chrome mechanical "
        "limbs hanging on hooks, a steady-handed surgeon with magnifying goggles, pink and teal neon",
    "beyond:story_data_shard": "a glowing crystal data shard lying on a wet neon-lit street after a fight, rain, "
        "reflections of signs, a dropped cyber-glove",
    "beyond:story_titan_footprint": "a gigantic footprint the size of a lake filled with clear rainwater and old "
        "bones, mountains beyond, a tiny figure at its edge",
    "beyond:story_rockslide": "a rockslide thundering down a mountain path just behind a running traveller, a wooden "
        "cart half buried in boulders, dust clouds",
    # ---- own packs
    "forgotten:story_games_night": "a cosy kitchen table at night with a board game left mid-turn, dice and cards, a "
        "warm teapot, a biscuit tin and an empty chair pulled out, warm lamplight, no people",
    "forgotten:story_road_walk_home": "a quiet suburban street at night under streetlights, two happy dogs on leads "
        "pulling ahead, cold breath, seen from behind",
    "hellbreak:story_pawn_shop": "an all-night pawn shop with a flickering neon sign shaped like a horned skull, a "
        "demon shopkeeper with small horns and reading glasses behind a cluttered counter of strange trinkets",
    "hellbreak:story_road_hellcrack": "fire and red light breathing up through a jagged crack in a city street's asphalt "
        "at night, a loose manhole cover nearby, smoke curling",
    "voidwar:story_derelict_cruiser": "a dead warship drifting in space near a battlefront, its hangar doors open, "
        "blinking lights along its scorched hull, debris around it",
    "voidwar:story_truce_beacon": "a tall beacon on a barren moon with three different faction flags hanging from it, "
        "starships hovering quietly at a distance, a calm hour",
    "voidwar:story_road_falling_wreck": "burning debris streaking down from a battle in the sky above, crashing around "
        "a rocky path, a cargo pod bouncing to a stop",
}


def story_events():
    """{event id: entry} for every story event (event field story true) in the base game and bundled packs."""
    out = {}
    for f in sorted(glob.glob(os.path.join(ROOT, "content", "**", "stops", "*.json"), recursive=True)):
        with open(f, encoding="utf-8") as fh:
            data = json.load(fh)
        for kind, entries in data.items():
            if isinstance(entries, list):
                for e in entries:
                    if isinstance(e, dict) and e.get("story"):
                        out[e["id"]] = e
    return out


def file_of(eid):
    return "scenes/%s.jpg" % eid.replace(":", "--")


def picture(eid):
    """The event's own painting in art/, or "" (tools/events_batch2.py reads this)."""
    path = os.path.join(ROOT, "art", file_of(eid))
    return path if os.path.exists(path) else ""


def rows():
    events = story_events()
    out = []
    for eid, scene in SCENES.items():
        e = events.get(eid, {})
        land, style = LANDS.get(e.get("region") or "", WILDS)
        prompt = ", ".join([scene, "set in " + land, FRAME, style])
        out.append({"category": "scenes", "what": "story event scene", "id": eid, "name": e.get("name", eid),
                    "file": file_of(eid), "size": "1536x1024",
                    "shown_as": "story event backdrop (wide, story panel over the right third)",
                    "prompt": prompt, "negative": NEGATIVE, "pack": eid.split(":")[0]})
    return out


def problems():
    events = story_events()
    out = ["no SCENES row: " + e for e in sorted(set(events) - set(SCENES))]
    out += ["SCENES row for an event that is gone: " + e for e in sorted(set(SCENES) - set(events))]
    out += ["no picture: art/" + file_of(e) for e in sorted(events) if e in SCENES and not picture(e)]
    return out


def shrink(src_dir):
    from PIL import Image
    done = 0
    for eid in SCENES:
        src = os.path.join(src_dir, file_of(eid))
        if not os.path.exists(src):
            continue
        im = Image.open(src).convert("RGB")
        im = im.resize((WIDTH, round(im.height * WIDTH / im.width)), Image.LANCZOS)
        im.save(os.path.join(ROOT, "art", file_of(eid)), "JPEG", quality=85, optimize=True, progressive=True)
        done += 1
    print("shrunk %d pictures to %d wide" % (done, WIDTH))


def main(argv):
    if "--check" in argv:
        bad = problems()
        for b in bad:
            print(b)
        print("%d problems" % len(bad))
        return 1 if bad else 0
    if "--shrink" in argv:
        shrink(argv[argv.index("--shrink") + 1])
        return 0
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
