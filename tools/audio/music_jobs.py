#!/usr/bin/env python3
"""Music briefs for the ElevenLabs music batch (2026-12-07, Thomas: at least three tracks per region, combat music in
the region's own style, and never the same battle music twice in a row).

Every place (9 base regions, 10 Worlds Beyond sets, 3 Astralab packs) gets four instrumental loops:
  map      (75 s) the adventure map, exploring
  battle_a (80 s) normal battles; battles alternate between a and b (MusicLibrary.pick rotates)
  battle_b (80 s) a second battle track with a different lead and tempo
  boss     (90 s) boss and final boss battles in that place
plus core tracks (menu, final bosses, victory/defeat stingers, shop, healer, event).

Writes tools/audio/jobs/music_full.json for tools/audio/elevenlabs_gen.py. All briefs are original: they describe
instruments, moods and tempos only and never name a game, composer, film or franchise.
Usage: python tools/audio/music_jobs.py
"""
import json
from pathlib import Path

OUT = Path(__file__).resolve().parent / "jobs/music_full.json"

# place: (slug, palette shared by all four tracks, map mood, battle A, battle B, boss)
PLACES = {
    # ---- the nine base regions ----
    "Crimson Reach": ("crimson_reach",
        "blood-red arena steppe; war drums, low brass, distorted bowed bass, harsh male choir chants, harmonic minor",
        "slow and brooding, wind over ruined arenas, distant war drums, a lone mournful horn, 70 bpm",
        "brutal gladiator combat, pounding taiko-style war drums and stabbing low brass, 130 bpm",
        "relentless arena chant, driving frame drums and clashing metal percussion, aggressive strings ostinato, 140 bpm",
        "colossal warlord duel, thunderous drums, full brass roars and chanting choir, dark and furious, 120 bpm"),
    "Iron Dominion": ("iron_dominion",
        "stern iron military empire; snare drum marches, low brass, timpani, steel-like anvil hits, D minor",
        "disciplined slow march across fortress roads, soft snare rolls and noble low horns, 76 bpm",
        "military assault, tight snare and timpani, heroic brass calls over marching strings, 128 bpm",
        "siege battle, heavy anvil percussion and churning cellos, stern trumpet fanfares, 136 bpm",
        "iron general's last stand, massive orchestral march, pounding timpani and full brass, 116 bpm"),
    "Frostmere": ("frostmere",
        "frozen north; icy glass harmonica textures, deep male choir, hammered dulcimer, frame drums, cold wind, Dorian mode",
        "lonely snowbound pass, shimmering icy pads, slow solo fiddle, soft breathing wind, 66 bpm",
        "battle on the ice, galloping frame drums, fierce fiddle and low choir, 132 bpm",
        "snowstorm clash, crackling ice percussion, swirling strings and horn calls, 124 bpm",
        "ancient frost giant awakens, booming choir, war horns and crushing drums, glacial and huge, 108 bpm"),
    "Gearhaven": ("gearhaven",
        "clockwork brass city; ticking clock percussion, pizzicato strings, accordion, tuba, music-box chimes, steam hisses",
        "curious inventors' streets, playful ticking rhythm, warm accordion melody, 92 bpm",
        "clockwork skirmish, fast mechanical percussion, brass stabs and racing strings, 140 bpm",
        "runaway engine chase, pumping tuba bass, clanking metal hits and whistling flute, 150 bpm",
        "giant automaton boss, grinding gears, heavy brass, relentless mechanical rhythm, 126 bpm"),
    "Cinderholt": ("cinderholt",
        "volcanic forge-holds; anvil strikes, deep dwarven-style male choir, low brass, rumbling bass drums, Phrygian mode",
        "smouldering forge halls, slow anvil rhythm, low humming choir and crackling embers, 72 bpm",
        "fire battle, hammering anvils and war drums, fiery brass, 134 bpm",
        "lava flood fight, roaring low strings, pounding toms and molten horn calls, 142 bpm",
        "fire titan boss, erupting percussion, huge choir and brass, volcanic and terrifying, 118 bpm"),
    "Hollowfen": ("hollowfen",
        "drowned haunted fen; detuned celesta, bowed saw, hushed whispering choir, slow water drips, low clarinet",
        "misty black water at night, eerie celesta and soft drones, creeping and sad, 64 bpm",
        "ghostly skirmish, skittering col legno strings and muffled drums, 126 bpm",
        "will-o-wisp chase, swirling flutes and spectral choir, uneasy pulse, 132 bpm",
        "drowned witch-queen boss, dissonant choir, pounding low drums and screeching strings, 112 bpm"),
    "Saltspire": ("saltspire",
        "stormy smugglers' coast; concertina, fiddle, bodhran, creaking ship wood, crashing waves, sea shanty minor key",
        "moonlit harbour, gentle swaying concertina and fiddle, waves on stone, 84 bpm",
        "boarding fight, stomping bodhran and fast fiddle reel, 138 bpm",
        "storm battle at sea, thunder drums, rolling cellos and urgent concertina, 128 bpm",
        "sea monster from the deep, enormous low brass, crashing percussion and choir, 110 bpm"),
    "Starweald": ("starweald",
        "celestial mountain monasteries; harp, celesta, soft female choir, singing bowls, shimmering strings, Lydian mode",
        "above the clouds at dusk, serene harp arpeggios and gentle choir, starry and calm, 70 bpm",
        "celestial duel, bright brass, rushing harp and choir, 128 bpm",
        "starlight storm, cascading celesta and driving strings with chimes, 136 bpm",
        "fallen star guardian boss, radiant full orchestra and soaring choir, awe and danger, 112 bpm"),
    "Thornwild": ("thornwild",
        "ancient deep forest; wooden flutes, nyckelharpa-like bowed strings, hand drums, birdsong, warm folk harmony",
        "sunlight through mossy oaks, gentle wooden flute and plucked strings, peaceful, 78 bpm",
        "forest ambush, rattling hand drums, fast flute and fiddle, 132 bpm",
        "thorn beast hunt, stomping drums, wild bowed strings and horns, 140 bpm",
        "elder tree guardian boss, earthy choir, booming drums and swelling strings, primal, 114 bpm"),
    # ---- Worlds Beyond sets ----
    "The Starfall": ("the_starfall",
        "alien world by a crashed sky-ship; analog synth pulses, glassy alien textures, deep orchestral strings, eerie theremin-like lead",
        "strange alien jungle, slow synth pulses and glassy pads, wonder and unease, 72 bpm",
        "alien skirmish, sequenced synth bass and orchestral hits, 130 bpm",
        "laser firefight, arpeggiated synths and pounding drums with strings, 138 bpm",
        "hive mother boss, massive synth bass, choir and brass, otherworldly terror, 116 bpm"),
    "The Moonward Isles": ("the_moonward_isles",
        "moonlit feudal islands; shakuhachi-like bamboo flute, koto-like plucked zither, taiko-style drums, shamisen-like lute",
        "misty pine shrine at night, slow bamboo flute and soft plucked zither, still and beautiful, 66 bpm",
        "swordfight on a rope bridge, fierce taiko drums and fast plucked lute, 136 bpm",
        "storm of blades, driving drums, sharp zither and urgent flute, 144 bpm",
        "warlord of the moon boss, thunderous drum ensemble, deep chanting and flute cries, 118 bpm"),
    "Hikari Academy": ("hikari_academy",
        "magical modern academy; bright synth pop, electric guitar, piano, orchestral strings, sparkling bells, upbeat anime-style energy",
        "cherry trees after school, light piano and soft synth with bells, hopeful, 92 bpm",
        "rooftop magic duel, energetic rock drums, electric guitar and strings, 150 bpm",
        "rival showdown, fast synth arpeggios, slap bass and orchestral stabs, 156 bpm",
        "student council final battle, epic rock orchestra with choir, heroic and intense, 140 bpm"),
    "The Ashfall Frontier": ("the_ashfall_frontier",
        "weird-west frontier under volcanic ash; twangy baritone guitar, harmonica, whistle, banjo, saloon piano, train rhythm",
        "lonely mesa at sundown, slow twangy guitar and distant whistle, dusty, 74 bpm",
        "showdown in the street, galloping drums, tremolo guitar and trumpet, 132 bpm",
        "train heist fight, chugging rhythm, frantic banjo and harmonica, 146 bpm",
        "outlaw king boss, heavy distorted baritone guitar, choir and brass, apocalyptic western, 118 bpm"),
    "The Gaslit Veil": ("the_gaslit_veil",
        "gothic horror city; pipe organ, harpsichord, string quartet, music box, ticking clocks, whispering choir",
        "foggy gaslit streets, slow harpsichord and string quartet, melancholy and creepy, 68 bpm",
        "chase through the graveyard, fast spiccato strings and organ stabs, 132 bpm",
        "seance gone wrong, waltz in a minor key with music box and dissonant strings, 140 bpm",
        "vampire lord boss, grand pipe organ, choir and full orchestra, gothic and terrifying, 112 bpm"),
    "The Gilded Necropolis": ("the_gilded_necropolis",
        "ancient desert tomb kingdom; oud-like lute, ney-like reed flute, frame drums, finger cymbals, low choir, double harmonic scale",
        "sun-baked tomb valley, slow reed flute over drones and soft frame drum, 70 bpm",
        "battle among colossi, driving frame drums and fast lute, 134 bpm",
        "scarab swarm, rattling percussion, snake-like flute runs and strings, 142 bpm",
        "risen pharaoh-king boss, huge choir, war drums and brass, golden and deadly, 114 bpm"),
    "The Drake Clans": ("the_drake_clans",
        "dragon-riding clans of crags and skies; war horns, low brass, bagpipe-like drones, heavy drums, soaring strings",
        "flight over dragon crags, broad horns and sweeping strings, majestic, 76 bpm",
        "clan raid, pounding drums and roaring horns over drones, 132 bpm",
        "sky battle on dragonback, rushing strings and brass, wind gusts, 140 bpm",
        "ancient wyrm boss, earth-shaking drums, dragon-roar brass and choir, 112 bpm"),
    "The Hollow Carnival": ("the_hollow_carnival",
        "sinister travelling carnival; calliope organ, accordion, toy piano, circus snare, out-of-tune brass, music box",
        "empty midway at midnight, slow wobbling calliope waltz, playful but eerie, 84 bpm",
        "big top brawl, fast circus galop with snare and brass, manic, 152 bpm",
        "hall of mirrors, twisted music box and accordion over pulsing bass, 136 bpm",
        "ringmaster boss, grotesque full circus band and choir, frantic and menacing, 128 bpm"),
    "Neon Verge": ("neon_verge",
        "cyberpunk neon megacity; dark synthwave, pulsing analog bass, gated drums, glitch effects, rain ambience",
        "rainy neon rooftops at night, slow pulsing synths and soft rain, lonely, 84 bpm",
        "street fight in the neon market, driving synth bass and punchy drums, 128 bpm",
        "netrunner chase, fast arpeggios, glitch percussion and distorted bass, 140 bpm",
        "corporate overlord boss, heavy industrial synths, huge bass drops and choir pads, 120 bpm"),
    "The Worldspine": ("the_worldspine",
        "titans on a world-spanning mountain spine; deep brass, enormous drums, low choir, stone percussion, wide strings",
        "climbing the titan's spine, slow vast strings and distant low horns, epic scale, 66 bpm",
        "battle on the slopes, heavy stone percussion and brass, 126 bpm",
        "rockslide charge, thundering drums and surging strings, 134 bpm",
        "titan awakens boss, colossal choir, deepest brass and earthquake drums, 104 bpm"),
    "The Hellbreak": ("the_hellbreak",
        "a modern city split open by hell at night; heavy distorted electric guitars, gothic pipe organ, industrial "
        "drums, dark choir pads, rain and neon hum",
        "rain-soaked streets above the cracks at night, slow brooding guitar arpeggios over organ drones, 76 bpm",
        "demon hunt in the streets, fast driving riff rock with industrial drums and stabbing organ, 150 bpm",
        "rooftop duel in a thunderstorm, aggressive syncopated guitar riffs, double-kick drums and choir hits, 160 bpm",
        "demon lord boss, crushing down-tuned guitars, full pipe organ and huge dark choir, menacing and grand, 120 bpm"),
    "The Forgotten One": ("the_forgotten_one",
        "a cosy modern town at dusk, family homes with warm lit windows; acoustic guitar, upright piano, pizzicato "
        "strings, soft brushed drums, glockenspiel and a warm small orchestra",
        "quiet streets at dusk with lights coming on, gentle fingerpicked acoustic guitar and soft piano, homely and warm, 84 bpm",
        "playful family squabble, bouncy pizzicato strings, hand claps and upbeat acoustic strumming, cheeky and bright, 128 bpm",
        "board game night gets heated, driving folk-rock with stomping drums, fiddle runs and piano stabs, 140 bpm",
        "last game of the night showdown, big warm orchestra with pounding timpani, choir and soaring strings, heroic and homely, 118 bpm"),
    "The Void War": ("the_void_war",
        "a war between three alien powers in deep space; huge synth pads, pulsing analogue bass, taiko and industrial "
        "percussion, soaring choir and brass, crystalline bells and wet organic drones",
        "drifting past a burning fleet in the dark, slow vast synth pads, distant brass swells and soft crystal bells, 70 bpm",
        "front-line battle in orbit, driving pulsing synth bass, taiko and snare hits, heroic brass stabs, 132 bpm",
        "boarding action in a crippled warship, fast arpeggiated synths, metallic industrial drums and choir hits, 146 bpm",
        "the hive mind awakens boss, colossal choir, deepest brass, throbbing organic drones and thunderous drums, 112 bpm"),
    # ---- Astralab packs ----
    "Reign of Torment": ("reign_of_torment",
        "cruel tyrant's black iron realm; low choir, organ, distorted cellos, chains and metal percussion, violet darkness",
        "walking through a tyrant's castle, slow organ and low choir, oppressive, 64 bpm",
        "torment battle, aggressive cellos, chain percussion and brass, 132 bpm",
        "dungeon rampage, pounding drums and screeching strings, 140 bpm",
        "tyrant king boss, massive organ, choir and full orchestra, merciless, 110 bpm"),
    "Order of the Eternal Light": ("eternal_light",
        "holy marble cathedrals; bright choir, trumpets, church organ, bells, harp, radiant strings, major key",
        "pilgrim road at dawn, gentle choir and harp with distant bells, hopeful, 72 bpm",
        "crusade battle, triumphant trumpets and marching drums, 128 bpm",
        "radiant charge, bright strings, bells and choir, 136 bpm",
        "holy champion boss, blazing brass, organ and choir, righteous and overwhelming, 112 bpm"),
    "The Final Revelation": ("final_revelation",
        "cosmic apocalypse; vast synth pads, choir, deep orchestra, reversed textures, cosmic hum, Lydian dominant",
        "drifting through a breaking cosmos, slow vast pads and distant choir, awe, 62 bpm",
        "battle at the end of worlds, driving orchestra with synth pulses, 128 bpm",
        "collapsing stars, swirling choir and pounding percussion, 138 bpm",
        "herald of the end boss, colossal choir, organ and orchestra with deep synth, 108 bpm"),
}

CORE = [
    ("menu_alt", 80, "menu", "Original instrumental alternate main menu theme for a dark fantasy card adventure game. Warm and adventurous, "
     "solo cello melody over harp and soft strings, building to a hopeful horn statement, 84 bpm. Seamless loop, no vocals."),
    ("final_boss_1", 90, "final_boss", "Original instrumental final boss battle music for a dark fantasy card game. Huge orchestra and choir, "
     "relentless timpani and brass, a desperate heroic melody against overwhelming darkness, 120 bpm. Seamless loop, no vocals."),
    ("final_boss_2", 90, "final_boss", "Original instrumental final boss battle music, second version. Driving hybrid orchestra with deep "
     "synth bass, chanting choir and pounding taiko-style drums, ominous and epic, 128 bpm. Seamless loop, no vocals."),
    ("shop", 60, "shop", "Original instrumental merchant shop music for a fantasy adventure game. Cosy tavern feel, lute, "
     "accordion and light hand percussion, friendly and relaxed, 96 bpm. Seamless loop, no vocals."),
    ("healer", 60, "healer", "Original instrumental healer's sanctuary music for a fantasy adventure game. Soft harp, warm pads and "
     "gentle female humming, peaceful and restoring, 60 bpm. Seamless loop, no vocals."),
    ("event", 60, "map", "Original instrumental mysterious encounter music for a fantasy adventure game. Curious plucked strings, "
     "celesta and soft woodwinds, a sense of a secret, 80 bpm. Seamless loop, no vocals."),
    ("victory", 12, "victory", "Original short instrumental victory fanfare for a fantasy card game, bold brass and timpani building "
     "to a bright triumphant final chord, about 10 seconds, ends cleanly."),
    ("defeat", 12, "defeat", "Original short instrumental defeat sting for a fantasy card game, slow falling low strings and a "
     "sombre horn over a soft drum, about 10 seconds, ends on a dark chord."),
]

LEN = {"map": 75, "battle_a": 80, "battle_b": 80, "boss": 90}
WHAT = {"map": "exploring the adventure map", "battle_a": "battle", "battle_b": "battle", "boss": "boss battle"}


def brief(place, palette, kind, mood):
    return (f"Original instrumental {WHAT[kind]} music for a dark fantasy card adventure game, in the land of {place.lower()}: "
            f"{palette}. {mood[0].upper() + mood[1:]}. Strong memorable motif, polished game soundtrack mix. "
            f"Seamless loop, no vocals, no lyrics.")


def jobs():
    out = []
    for place, (slug, palette, *moods) in PLACES.items():
        for kind, mood in zip(["map", "battle_a", "battle_b", "boss"], moods):
            out.append({"id": f"{slug}_{kind}", "kind": "music", "seconds": LEN[kind], "mode": "loop",
                        "model": "music_v1", "place": place, "use": kind, "prompt": brief(place, palette, kind, mood),
                        "note": f"{place} {kind}"})
    for tid, secs, slot, prompt in CORE:
        out.append({"id": tid, "kind": "music", "seconds": secs, "mode": "track" if slot in ("victory", "defeat") else "loop",
                    "model": "music_v1", "slot": slot, "prompt": prompt, "note": f"core {slot}"})
    return out


if __name__ == "__main__":
    j = jobs()
    OUT.write_text(json.dumps({"jobs": j}, indent=1) + "\n")
    secs = sum(x["seconds"] for x in j)
    print(f"{len(j)} tracks, {secs} s, about {round(secs * 13.62):,} credits")
