"""Unit subtypes for existing cards (gameplay overhaul Phase 2).

Gives units in every bundled pack one or two subtypes (content/base/subtypes.json plus each pack's subtypes.json),
so star powers, relics, powers and items can say "your Knights" or "for each Construct". Works in place on the
card files by id, like tools/beyond_keywords_retrofit.py:

    python tools/subtype_tagging.py            # tag, write the files, print a report
    python tools/subtype_tagging.py --check    # report only (exit 1 if a tagged card lost its subtypes)

How a card gets its subtypes, first match wins and at most two are kept:
  1. OVERRIDES (card id -> list, [] = leave untagged on purpose)
  2. champion cards and every level form of a playable champion: CHAMPION_SUBTYPE
  3. WORDS: words in the card's id/name (pack-specific words first, then shared ones)
  4. REGION_DEFAULT: a regional card with no match gets its region's people
Cards that already carry subtypes keep them (the tool only adds). Tokens are tagged too (Thistlings, Morsels ...).
Re-run after any batch script that rewrites card files (beyond_batchN, expansion1_batchN, roster_batchN,
tools/astralab_court.py, tools/import_astralab.gd + balance_astralab.py).

New pack subtypes are written to content/packs/<pack>/subtypes.json from PACK_SUBTYPES. Ids are shared by every
pack, but a pack's subtypes only exist while the pack is on: base content must use base subtypes only.
"""
import glob
import json
import os
import re
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
CONTENT = os.path.join(ROOT, "content")

# ---------------------------------------------------------------------------------------------------------------
# New subtypes owned by the bundled packs (the base 27 live in content/base/subtypes.json).
# ---------------------------------------------------------------------------------------------------------------
PACK_SUBTYPES = {
    "beyond": [
        ("alien", "Alien", "Aliens", ["The Starfall"], "Strange travellers who came down with the burning sky-ship."),
        ("drone", "Drone", "Drones", ["The Starfall"], "Hive bodies and sky-ship machines that think as one."),
        ("samurai", "Samurai", "Samurai", ["The Moonward Isles"], "Sworn blades of the Isles: ronin, guards and duellists."),
        ("yokai", "Yokai", "Yokai", ["The Moonward Isles"], "Spirits of the Isles: foxes, ink beasts, lanterns and petals."),
        ("student", "Student", "Students", ["Hikari Academy"], "Pupils, clubs and the council of Hikari Academy."),
        ("mecha", "Mecha", "Mechas", ["Hikari Academy"], "Club-built war machines and their frames."),
        ("outlaw", "Outlaw", "Outlaws", ["The Ashfall Frontier"], "Gunslingers, miners and hard folk of the ash plains."),
        ("lawman", "Lawman", "Lawmen", ["The Ashfall Frontier"], "Deputies, marshals and bounty posters of the frontier."),
        ("phantom", "Phantom", "Phantoms", ["The Gaslit Veil"], "Ghosts, dolls and the things that walk the Veil at night."),
        ("mummy", "Mummy", "Mummies", ["The Gilded Necropolis"], "The wrapped dead of the Necropolis and those who serve them."),
        ("sentinel", "Sentinel", "Sentinels", ["The Gilded Necropolis"], "Statues, sphinxes and colossi that guard the tombs."),
        ("cyborg", "Cyborg", "Cyborgs", ["Neon Verge"], "Street fighters and mercenaries more chrome than flesh."),
        ("netrunner", "Netrunner", "Netrunners", ["Neon Verge"], "Hackers who walk through the city's locked doors."),
        ("synth", "Synth", "Synths", ["Neon Verge"], "Androids, holograms and runaway minds of the megacity."),
        ("titan", "Titan", "Titans", ["The Worldspine"], "Colossal primordial giants whose bodies are the mountains."),
        # The Hollow Carnival (2026-12-07, tools/champions63/carnival_*_extras.py)
        ("performer", "Performer", "Performers", ["The Hollow Carnival"], "Acts of the Hollow Carnival who never stop performing."),
        ("balloon", "Balloon", "Balloons", ["The Hollow Carnival"], "Paper balloons of the carnival. They pop, and what they copy happens again."),
        ("toy", "Toy", "Toys", ["The Hollow Carnival"], "Tin and porcelain wind-up toys from the Mirthmaker's tent."),
    ],
    "astra_torment": [
        ("tormentor", "Tormentor", "Tormentors", ["Reign of Torment"], "Servants of the court of torment and its cruel games."),
    ],
    "astra_elight": [
        ("templar", "Templar", "Templars", ["Order of the Eternal Light"], "Sworn warriors of the Order of the Eternal Light."),
        ("pilgrim", "Pilgrim", "Pilgrims", ["Order of the Eternal Light"], "Barefoot faithful who walk the Order's roads."),
    ],
    "astra_rev": [
        ("herald", "Herald", "Heralds", ["The Final Revelation"], "Prophets and wardens who announce the end."),
        ("voidborn", "Voidborn", "Voidborn", ["The Final Revelation"], "Stars, larvae and things hatched from the void."),
    ],
    "expansion1": [
        ("charge", "Charge", "Charges", ["Gearhaven"], "Ottoline's Armed landmarks: they plant themselves when drawn and go off when their countdown ends."),
        ("keyshard", "Key Shard", "Key Shards", ["Frostmere"], "Halja's five Key Shards: hold all five different ones in hand and you win."),
        ("chronicle", "Chronicle", "Chronicles", ["Starweald"], "Mabyn's Chronicles: landmarks told in three chapters."),
        ("terrain", "Terrain", "Terrains", ["Frostmere"], "Raskol's Terrain landmarks: only one Terrain lies on the whole table; a new one buries the old."),
        ("prelude", "Prelude", "Preludes", ["Cinderholt"], "Wilmot's two-part spells: a Prelude now, its Coda later."),
    ],
}

# ---------------------------------------------------------------------------------------------------------------
# Every playable champion's subtypes (main first). The champion card and all its forms get them, and new reward
# and support cards for the champion carry the main one. Star powers that say "your <Subtype> allies" use it.
# ---------------------------------------------------------------------------------------------------------------
CHAMPION_SUBTYPE = {
    # base
    "base:champ_veyra": ["bloodsworn"], "base:champ_orla": ["smith"], "base:champ_kael": ["gladiator"],
    "base:champ_ysolde": ["rimeborn"], "base:champ_tamsin": ["construct", "inventor"], "base:champ_corvin": ["wraith"],
    "base:champ_nerra": ["pirate"], "base:champ_kaito": ["monk"], "base:champ_varek": ["knight"],
    "base:champ_gorm": ["morsel"], "base:champ_sorvane": ["soldier"], "base:champ_specimen_v": ["construct"],
    "base:champ_grask": ["bloodsworn"], "base:champ_velzhar": ["witch"], "base:champ_hessa": ["smith"],
    "base:champ_mirela": ["celestial"], "base:champ_lio": ["mage"], "base:champ_rhoswen": ["rimeborn"],
    "base:champ_tova": ["soldier"], "base:champ_skarn": ["inventor"], "base:champ_oren": ["beast"],
    "base:champ_brisa": ["treant"], "base:champ_idris": ["mage"], "base:champ_sefa": ["elemental"],
    "base:champ_hollis": ["treant"], "base:champ_vesna": ["elemental"], "base:champ_caius": ["mage"],
    "base:champ_tibbet": ["thistling"], "base:champ_rosalind": ["wraith"], "base:champ_hesper": ["deepkin"],
    "base:champ_garrow": ["rimeborn"], "base:champ_ilse": ["monk"], "base:champ_kettu": ["giant"],
    "base:champ_aldous": ["bloodsworn"], "base:champ_mordaunt": ["wraith"], "base:champ_corra": ["pirate"],
    "base:champ_liesl": ["inventor"], "base:champ_maren": ["acolyte"], "base:champ_anselm": ["pirate"],
    "base:champ_oswin": ["deepkin"],
    # packs
    "beyond:brood_gardener": ["alien"], "beyond:petal_spirit": ["yokai"], "beyond:moonstruck_villager": ["beast"], "beyond:crow_swarm": ["beast"],
    "beyond:bat_swarm": ["beast", "phantom"], "beyond:stone_imp": ["sentinel"], "beyond:temple_kitten": ["beast"],
    "beyond:bronze_cat": ["beast", "sentinel"], "beyond:first_year_pawn": ["student"], "beyond:lance_runner": ["student"],
    "beyond:silver_general": ["student"], "beyond:still_water_sentinel": ["samurai"], "beyond:smoke_runner": ["samurai"],
    "beyond:clock_tower_keeper": ["student"], "beyond:night_watchman": ["hunter"], "beyond:consulting_detective": ["hunter"],
    "beyond:pack_alpha": ["beast"], "beyond:bell_ringer": ["acolyte"], "beyond:disc_bearer": ["acolyte"],
    "beyond:hour_watcher": ["acolyte"], "beyond:water_clock_keeper": ["acolyte"], "beyond:grave_robber": [],
    "beyond:dune_matron": ["vermin"], "beyond:tidal_lurker": ["alien"], "beyond:gnarled_stalker": ["beast"],
    "beyond:patchwork_horror": ["phantom", "construct"], "beyond:witch_finder": ["hunter"], "beyond:riddle_novice": ["acolyte"],
    "beyond:novice_exorcist": ["hunter"], "beyond:sealing_apprentice": ["student"], "beyond:lab_assistant": [],
    "beyond:hangar_mechanic": ["mecha", "student"], "beyond:clockwork_cat": ["construct", "beast"],
    "beyond:star_barge_rower": ["mummy"], "beyond:ink_sketch": ["yokai"], "beyond:crane_disciple": ["samurai"],
    "astra_torment:thorn_crowned_guard": ["tormentor", "knight"], "astra_torment:mourning_maid": ["tormentor"],
    "astra_torment:veiled_weeper": ["tormentor"], "astra_torment:tear_collector": ["tormentor"],
    # Expansion 1
    "expansion1:champ_wynn": ["bloodsworn"], "expansion1:champ_twins": ["knight"], "expansion1:champ_orrin": ["mage"],
    "expansion1:champ_severine": ["witch"], "expansion1:champ_nim": ["construct"], "expansion1:champ_sola": ["treant"],
    "expansion1:champ_dagny": ["gladiator"], "expansion1:champ_quenna": ["hunter"], "expansion1:champ_juniper": ["construct"],
    "expansion1:champ_gilda": ["soldier"], "expansion1:champ_peregrine": ["witch"], "expansion1:champ_agathe": ["wraith"],
    "expansion1:champ_dorrit": ["mage"], "expansion1:champ_wenna": ["rimeborn"], "expansion1:champ_corisande": ["knight"],
    "expansion1:champ_tessaly": ["pirate"], "expansion1:champ_sabine": ["celestial"], "expansion1:champ_kesh": ["gladiator"],
    "expansion1:champ_almer": ["treant"], "expansion1:champ_tansy": ["pirate"], "expansion1:champ_seren": ["blade"],
    "expansion1:champ_brannoc": ["smith"], "expansion1:champ_oriel": ["treant"], "expansion1:champ_dain": ["knight"],
    "expansion1:champ_vessa": ["broodling"], "expansion1:champ_hallam": ["knight"], "expansion1:champ_ebba": ["soldier"],
    # Astralab
    "astra_elight:champ_elight_aurelian": ["templar"], "astra_elight:champ_celestine": ["templar"],
    "astra_elight:champ_aldwin": ["knight", "templar"], "astra_elight:champ_mirabel": ["pilgrim"],
    "astra_elight:champ_seraphine": ["celestial"], "astra_elight:champ_halvard": ["templar"],
    "astra_rev:champ_rev_eternus": ["herald"], "astra_rev:champ_ilyth": ["voidborn"], "astra_rev:champ_azrakel": ["herald"],
    "astra_rev:champ_vaeth": ["herald"], "astra_rev:champ_thessilune": ["voidborn"], "astra_rev:champ_morvath": ["voidborn"],
    "astra_torment:champ_torment_king": ["tormentor"], "astra_torment:champ_sorrowyn": ["tormentor"],
    "astra_torment:champ_casimir": ["tormentor"], "astra_torment:champ_ysgarde": ["tormentor", "knight"],
    "astra_torment:champ_grizelda": ["witch"], "astra_torment:champ_brask": ["tormentor"],
    # Worlds Beyond: The Starfall
    "beyond:champ_ixa": ["drone", "alien"], "beyond:champ_quorra": ["alien"], "beyond:champ_nnel": ["alien"],
    "beyond:champ_seskra": ["alien"], "beyond:champ_velorrun": ["alien"], "beyond:champ_oxx": ["alien"],
    "beyond:champ_kessa": ["alien"], "beyond:champ_ulshen": ["alien"], "beyond:champ_vrell": ["drone"],
    "beyond:champ_aunee": ["alien"],
    # The Moonward Isles
    "beyond:champ_hayato": ["samurai"], "beyond:champ_chiyo": ["yokai"], "beyond:champ_kuroha": ["samurai"],
    "beyond:champ_tomoe": ["samurai"], "beyond:champ_sumi": ["yokai"], "beyond:champ_daigo": ["samurai"],
    "beyond:champ_hisoka": ["yokai"], "beyond:champ_tsubaki": ["yokai"], "beyond:champ_hanae": ["samurai"],
    "beyond:champ_kenzo": ["samurai"],
    # Hikari Academy
    "beyond:champ_hoshi": ["student"], "beyond:champ_haru": ["student"], "beyond:champ_kaiden": ["student"],
    "beyond:champ_koharu": ["student"], "beyond:champ_takumi": ["mecha", "student"], "beyond:champ_tokiko": ["student"],
    "beyond:champ_ayame": ["student"], "beyond:champ_kyo": ["student"], "beyond:champ_reiko": ["student"],
    "beyond:champ_rin": ["student"],
    # The Ashfall Frontier
    "beyond:champ_ezra": ["lawman"], "beyond:champ_grady": ["outlaw"], "beyond:champ_jed": ["outlaw"],
    "beyond:champ_mae": ["outlaw"], "beyond:champ_wren": ["beast", "outlaw"], "beyond:champ_odessa": ["beast", "outlaw"],
    "beyond:champ_hosea": ["outlaw"], "beyond:champ_silas": ["outlaw"], "beyond:champ_ada": ["lawman"],
    "beyond:champ_hettie": ["outlaw"],
    # The Gaslit Veil
    "beyond:champ_linnet": ["phantom"], "beyond:champ_thale": ["hunter"], "beyond:champ_edmund": ["beast"],
    "beyond:champ_aisling": ["phantom"], "beyond:champ_lucan": ["hunter"], "beyond:champ_nell": ["beast"],
    "beyond:champ_grimwald": ["sentinel"], "beyond:champ_morwen": ["phantom"], "beyond:champ_ottilie": ["phantom"],
    "beyond:champ_pike": ["construct"],
    # The Gilded Necropolis
    "beyond:champ_mereku": ["mummy"], "beyond:champ_ashenti": ["mummy"], "beyond:champ_nebkhet": ["sentinel"],
    "beyond:champ_saphiri": ["acolyte"], "beyond:champ_hekau": ["sentinel"], "beyond:champ_ourin": ["mummy"],
    "beyond:champ_abaket": ["beast"], "beyond:champ_teremun": ["mummy"], "beyond:champ_nefrekka": ["mummy"],
    "beyond:champ_takharu": ["vermin"],
}
# Second-wave Worlds Beyond sets (tools/worlds2/): their designs hold each champion's subtypes.
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from worlds2 import build as _worlds2  # noqa: E402
CHAMPION_SUBTYPE.update(_worlds2.table("subtypes"))

# The 63 new champions (2026-12-07): their subtypes live with each kit in tools/champions63/.
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import champions63  # noqa: E402

CHAMPION_SUBTYPE.update(champions63.subtype_rows())
for _pack, _rows in champions63.pack_subtypes().items():
    PACK_SUBTYPES.setdefault(_pack, []).extend(r for r in _rows if r[0] not in {x[0] for x in PACK_SUBTYPES.get(_pack, [])})

# Words in a card's id or name -> subtype. Checked in order; the first two different hits are kept.
SHARED_WORDS = [
    (r"thistling|shrew|burrow_scout|seedling_sprite|dew_sprite|hedge_wisp", "thistling"),
    (r"morsel|grub", "morsel"),
    (r"broodling|brood|hive|larva|skitter|swarm|tick|spore", "broodling"),
    (r"drake|wyrm|whelp|dragon|phoenix", "drake"),
    (r"knight|paladin|squire|errant|oathsworn|vanguard|lancer|honor_guard|honour", "knight"),
    (r"soldier|legion|recruit|levy|pikeline|pike_|line_captain|garrison|sergeant|centurion|tribune|marshal|militia|"
     r"footman|shieldwall|shield_brother|drill|quartermaster|banner|drummer|trumpeter|sworn_second|veteran|captain", "soldier"),
    (r"giant|colossus|titan|mammoth|leviathan|ancient|matriarch", "giant"),
    (r"golem|automaton|construct|clockwork|turret|gyro|piston|cannon|ballista|scrapheap|prototype|drone|homunculus|"
     r"brass|gear|scaffold|tapestry", "construct"),
    (r"tinker|inventor|formula|apprentice_fitter|lab_|pattern_|glassblower|lens|fitter|mechanic", "inventor"),
    (r"smith|forge|anvil|hammer|kiln|bellows|slag|tempered|steel|mason", "smith"),
    (r"elemental|flame|cinder|ember|spark|(^|_)ash|furnace|molten|kindling|flicker|torch|pyre", "elemental"),
    (r"wraith|ghost|haunt|spectral|phantom|wisp|revenant|wight|shade|spirit|horror|bone|drowned|undying|mourn|"
     r"grieving|bride|lantern_ghost|echo", "wraith"),
    (r"witch|(^|_)hag|coven|hex|herbwife|charmwife|gloomcaller|omen|crone", "witch"),
    (r"pirate|corsair|privateer|cutthroat|smuggler|deckhand|thief|cutpurse|fence|bilge|gull|brawler|magpie|"
     r"rooftop|alley|netmender|anchor", "pirate"),
    (r"diver|abyss|trench|tide|brine|reef|barnacle|pearl|shellback|swimmer|deep|tidepool|riptide|wave", "deepkin"),
    (r"monk|ascetic|pilgrim|disciple|novice|cloudstep|pocket_sage", "monk"),
    (r"celestial|astral|constellation|starfall|star_|starlit|sky|moon|sun|dawn|orrery|astrologer|comet|nebula", "celestial"),
    (r"treant|oak|root|wood|briar|bramble|grove|thicket|sapling|hedgerow|gnarl|thornback_brute|blight_tender|"
     r"heartwood|spring_warden|scarecrow|orchard|branch|sprout|stonewright", "treant"),
    (r"wolf|hound|_ox|(^|_)ram(_|$)|boar|hog|(^|_)stag(_|$)|elk|bull|(^|_)cat(_|$)|(^|_)crow(_|$)|owl|toad|horse|mustang|colt|cobra|rattler|snake|"
     r"sidewinder|diamondback|bat_|tiger|fox|lamb|(^|_)cur(_|$)|mule|elk|lion|falcon|raven|kitten|jackal|foal|moth|sparrow|"
     r"mammoth|kite", "beast"),
    (r"acolyte|priest|votary|abbot|choir|chorister|cleric|votive|matins|bellrope|almoner|font_keeper|temple", "acolyte"),
    (r"mage|scholar|scribe|sage|seer|adept|sorcer|sibyl|reader|cartographer|bookwyrm|lexicon|runeblade|glyph|"
     r"chronicle|oracle|(^|_)ink(_|$)", "mage"),
    (r"(^|_)rat(_|$)|mite|(^|_)imp(_|$)|leech|fly|vermin|scarab|beetle|rotfly|crawler", "vermin"),
    (r"hunter|ranger|stalker|tracker|archer|bounty|lookout|scout|sharpshooter|trick_shooter|finder", "hunter"),
    (r"gladiator|pit_|arena|berserker|duelist|contender|challenger|feud|raider|warlord|reaver|gore", "gladiator"),
    (r"blood|vein|scab|crimson|marrow|hemo|scarlet|red_", "bloodsworn"),
    (r"rime|frost|hail|glacier|snow|(^|_)ice(_|$)|avalanche|cairn|barrow|hoarfrost|blizzard|shard", "rimeborn"),
]

PACK_WORDS = {
    "beyond": [
        (r"mech|frame|pilot|hangar", "mecha"),
        (r"student|cadet|club|council|prefect|monitor|first_year|track_|transfer|rival|deja|psychic|spoon|"
         r"mind_reader|telekinetic|committee|captain|vanguard|star_forward", "student"),
        (r"drone|probe|tractor|saucer|signal|listening", "drone"),
        (r"(^|_)ark_|alien|(^|_)gene_|xeno|specimen|vat|void|cosmic|graviton|orbiting|starving_maw|grey|starwake|star_acolyte|"
         r"radiant|choir_of_light|spore|seed_spitter|host|brood_gardener|hive", "alien"),
        (r"ronin|samurai|dojo|genin|ambusher|kensei|crane|lance_runner|silver_general|pawn|taiko|drum|night_watch_", "samurai"),
        (r"petal|blossom|fox|nine_tailed|ink|brush|scroll|(^|_)oni(_|$)|kite|lantern_procession|wind_monk|sky_dancer|"
         r"stone_lantern|(^|_)garden|(^|_)pine|seedling|tea_|sweeper|festival", "yokai"),
        (r"deputy|jail|posse|prison|constable|tin_star|sheriff|lawman|marshal", "lawman"),
        (r"gunslinger|shooter|duelist|outlaw|bandit|bounty|powder|tnt|demolition|claim|sluice|boomtown|mine|"
         r"stagecoach|rail|survey|express|iron_horse|trail_boss|barker|tonic|sharpshooter|gunhand|greenhorn", "outlaw"),
        (r"doll|marionette|porcelain|seamstress|spirit|wraith|widow|mourner|keening|wailing|candle|ghost|"
         r"bat_swarm|nightborn|seneschal|patchwork|courtier", "phantom"),
        (r"mummy|mummified|embalm|jackal|tomb|sarcophag|shabti|sand_wraith|tax_collector|night_priest", "mummy"),
        (r"statue|obelisk|colossus|sphinx|guardian|grotesque|gargoyle|stone_imp|bell_tower|cathedral_sentinel|"
         r"quarry", "sentinel"),
    ],
    "astra_torment": [
        (r"torment|torturer|headsman|punisher|inquisitor|collector|harvester|warden|jester|ringmaster|crowd|"
         r"marionette|courtier|spiteful|hooded|axe_", "tormentor"),
        (r"maid|weeper|mourning|tear", "wraith"),
    ],
    "astra_elight": [
        (r"pilgrim|barefoot|beggar|mendicant|almoner|lamp|font", "pilgrim"),
        (r"elight_|templar|order|paladin|aegis|chrism|oil|oathsworn|unbroken|siege_veteran|banner", "templar"),
        (r"angel|choir|chorister", "celestial"),
    ],
    "astra_rev": [
        (r"rev_|herald|prophet|doomsayer|seer|sentinel|warden|watcher|monk|urn|ash_|architect|anchor|mirror", "herald"),
        (r"star|nebula|comet|void|moon|larva|leviathan|wisp|ember|titan|colossus|shepherd", "voidborn"),
    ],
}

# Subtypes tied to a base region are not given to pack cards by word match (a Gaslit "bloodhound" is no Bloodsworn);
# packs use their own subtypes plus the cross-region ones. OVERRIDES may still give them.
REGIONAL_ONLY = {"bloodsworn", "gladiator", "soldier", "rimeborn", "inventor", "smith", "elemental", "wraith", "pirate",
                 "deepkin", "monk", "celestial", "thistling", "treant"}

REGION_DEFAULT = {
    "Crimson Reach": "bloodsworn", "Iron Dominion": "soldier", "Frostmere": "rimeborn", "Gearhaven": "construct",
    "Cinderholt": "smith", "Hollowfen": "wraith", "Saltspire": "pirate", "Starweald": "monk", "Thornwild": "treant",
}

# Hand-picked tags where the words mislead, or [] for "leave untagged".
OVERRIDES = {
    "base:recruit": [], "base:spark": [], "base:volley_blade": ["blade"], "base:reflection": [],
    "base:duelist": ["gladiator"], "base:skirmisher": ["soldier"], "base:ranger": ["hunter"], "base:horror": ["wraith"],
    "base:brute": ["gladiator"], "base:troll": ["giant"], "base:mourner": ["wraith"], "base:wisp": ["wraith"],
    "base:scribe": ["mage"], "base:smith": ["smith"], "base:acolyte": ["acolyte"], "base:blood_tithe": ["bloodsworn"],
    "base:shardwright": ["smith"], "base:abyss_lurker": ["deepkin"], "base:temple_guard": ["monk"],
    "base:ram_charger": ["beast"], "base:star_novice": ["monk", "celestial"], "base:rime_thrall": ["rimeborn"],
    "base:gear_sprite": ["construct"], "base:lantern_keeper": ["wraith"], "base:fen_revenant": ["wraith"],
    "base:powder_imp": ["vermin"], "base:sky_monk": ["monk"], "base:ash_guard": ["elemental"], "base:marsh_imp": ["vermin"],
    "base:steppe_hound": ["beast"], "base:rift_fragment": ["wraith"], "base:rift_fiend": ["wraith"],
    "base:oathstone_golem": ["construct"], "base:reedback_colossus": ["giant"], "base:tidepool_mimic": ["deepkin"],
    "base:reed_stalker": ["hunter"], "base:hearth_smith": ["smith"], "base:watchful_sentry": ["soldier"],
    "base:echo_scribe": ["mage"], "base:greyhollow_sentinel": ["rimeborn"], "base:junk_rat": ["vermin"],
    "base:rubble_golem": ["construct"], "base:mask_carver": ["beast"], "base:hearth_guard": ["soldier"],
    "base:village_lookout": ["hunter"], "base:margin_scribbler": ["mage"], "base:hush_warden": ["wraith"],
    "base:ashreader": ["mage"], "base:edge_warden": ["blade"], "base:blade_initiate": ["blade"], "base:echo_duelist": ["blade"],
    "base:veil_squire": ["knight"], "base:road_crier": ["soldier"], "base:saga_singer": ["acolyte"],
    "base:heir_of_the_fallen": ["knight"], "base:last_standard": ["soldier"], "base:howling_vanguard": ["beast"],
    "base:hope_torchbearer": ["acolyte"], "base:mirror_dancer": ["celestial"], "base:phantom_lancer": ["wraith"],
    "base:tide_warden": ["deepkin"], "base:grieving_blade": ["wraith", "blade"], "base:vengeful_ironclad": ["knight"],
    "base:smoke_reader": ["mage"], "base:hive_tyrant": ["broodling"], "base:storm_kite": ["deepkin"],
    "base:lamp_warden": ["acolyte"], "base:sunrise_vigil": ["acolyte"], "base:fog_lamb": ["beast"],
    "base:keepsake_peddler": ["pirate"], "base:heap_of_heirlooms": ["construct"], "base:bathhouse_orderly": ["acolyte"],
    "base:dockside_recruiter": ["pirate"], "base:tide_pilot": ["pirate"], "base:salt_cache": [],
    "base:duet_busker": ["wraith"], "base:greyward_pilgrim": ["monk"], "base:duskmarrow_collector": ["bloodsworn"],
    "base:ascetic_pilgrim": ["monk"], "base:mirror_sprite": ["celestial"], "base:mirror_twin": ["celestial"],
    "base:night_owl": ["beast"], "base:moonwell_statue": ["celestial"], "base:herbwife": ["witch"],
    "base:root_warden": ["treant"], "base:warren_matriarch": ["thistling"], "base:old_scarecrow": ["treant"],
    "base:hearthgreen_elder": ["treant"], "base:mire_gaoler": ["wraith"], "base:bog_lantern": ["wraith"],
    "base:gibbet_lantern": ["wraith"], "base:swamp_broodmother": ["broodling"], "base:wisp_caller": ["witch"],
    "base:nightmare_foal": ["wraith", "beast"], "base:mire_lurker": ["deepkin"],
    "base:lantern_warden": ["elemental"], "base:kiln_guard": ["smith"], "base:hammerhand_courier": ["smith"],
    "base:eternal_flamekeeper": ["elemental"], "base:anvilback_guardian": ["smith"], "base:cinderfist_raider": ["elemental"],
    "base:sandpit_veteran": ["gladiator"], "base:last_stand_berserker": ["gladiator", "bloodsworn"],
    "base:grudgeholder": ["gladiator"], "base:gorebull": ["beast"], "base:bloodmad_thrall": ["bloodsworn"],
    "base:pit_cur": ["beast", "gladiator"], "base:rime_totem": ["rimeborn"], "base:cairn_keeper": ["rimeborn"],
    "base:moraine_druid": ["rimeborn"], "base:rime_idol": ["rimeborn"], "base:glacier_ox": ["beast", "rimeborn"],
    "base:frostfang_wolf": ["beast", "rimeborn"], "base:shardhide_mammoth": ["beast", "giant"],
    "base:barrow_giant": ["giant"], "base:glacier_matriarch": ["giant"], "base:rimebound_watcher": ["rimeborn"],
    "base:scarlet_paragon": ["bloodsworn"], "base:arc_lancer": ["construct"], "base:pressure_cannon": ["construct"],
    "base:clockwork_footman": ["construct", "soldier"], "base:formula_student": ["inventor"],
    "base:junkyard_tinkerer": ["inventor"], "base:vat_homunculus": ["construct"], "base:lexicon_automaton": ["construct"],
    "base:gull_thief": ["pirate", "beast"], "base:bilge_rat": ["pirate", "vermin"], "base:harbor_bruiser": ["pirate"],
    "base:tidal_wrangler": ["deepkin"], "base:storm_corsair_captain": ["pirate"], "base:trench_leviathan": ["deepkin", "giant"],
    "base:masked_privateer": ["pirate"], "base:abyssal_diver": ["deepkin"], "base:brine_swimmer": ["deepkin"],
    "base:pearl_diver": ["deepkin"], "base:wavebreaker_corsair": ["pirate"], "base:barnacle_brute": ["deepkin"],
    "base:riptide_smuggler": ["pirate"], "base:deckhand_cutthroat": ["pirate"],
    "base:star_touched_acolyte": ["celestial"], "base:dawnbell_disciple": ["monk"], "base:celestial_cartographer": ["celestial"],
    "base:constellation_seer": ["celestial"], "base:mirrorblade_monk": ["monk"], "base:astral_guardian": ["celestial"],
    "base:starfall_herald": ["celestial"], "base:last_astrologer": ["celestial"], "base:cloudstep_monk": ["monk"],
    "base:bramble_shrew": ["thistling"], "base:dew_sprite": ["thistling"], "base:mossback_toad": ["beast"],
    "base:hedgerow_archer": ["thistling", "hunter"], "base:briar_guardian": ["treant"], "base:greatantler_stag": ["beast"],
    "base:glenwood_guardian": ["treant"], "base:oakheart_ancient": ["treant"], "base:thornback_boar": ["beast"],
    "base:gnarlwood_sentinel": ["treant"], "base:hedge_wisp": ["thistling"],
    "base:sworn_second": ["soldier"], "base:dominion_drummer": ["soldier"], "base:duel_marshal": ["knight"],
    "base:twin_blade_adept": ["blade"], "base:oathkeeper_knight": ["knight"], "base:grand_marshal": ["soldier"],
    "base:siege_ballista": ["construct", "soldier"], "base:honor_guard": ["knight"],
    "base:loot_ashborn_phoenix": ["drake", "elemental"], "base:loot_sanguine_reaver": ["bloodsworn"],
    "base:loot_hoarfrost_tyrant": ["giant", "rimeborn"], "base:loot_marsh_sovereign": ["wraith"],
    "base:loot_orrery_guardian": ["construct", "celestial"], "base:loot_ancient_briarlord": ["treant"],
    "base:spark_whelp": ["drake"], "base:piston_brawler": ["construct"], "base:pikeline_lancer": ["soldier"],
    "base:red_tide_warlord": ["bloodsworn", "gladiator"], "base:shieldbearer": [], "base:cinder_spirit": ["elemental"], "base:molten_charger": ["elemental", "beast"],
    "base:kilnmother": ["smith"], "base:cinder_scholar": ["mage"], "base:furnace_golem": ["construct", "elemental"],
    "base:slag_colossus": ["giant", "elemental"], "base:ashen_votary": ["acolyte"], "base:steelsworn_breaker": ["smith"],
    "base:spectral_hound": ["wraith", "beast"], "base:rot_hound": ["beast"], "base:witherroot_crawler": ["vermin"],
    "base:blight_leech": ["vermin"], "base:marrow_witch": ["witch"], "base:drowned_king": ["wraith"],
    "base:mourning_bride": ["wraith"], "base:fen_haunt": ["wraith"], "base:barrow_wight": ["wraith"],
    "base:cutpurse": ["pirate"], "base:alley_fence": ["pirate"], "base:rooftop_lookout": ["pirate"],
    "base:tavern_brawler": ["gladiator"], "base:undying_squire": ["knight"], "base:mourning_knight": ["knight", "wraith"],
    "base:tinker_apprentice": ["inventor"], "base:banner_squire": ["knight"], "base:apprentice_smith": ["smith"],
    "base:omen_reader": ["witch"], "base:echo_novice": ["monk"], "base:drill_sergeant": ["soldier"],
    "base:thornwild_elk": ["beast"], "base:ink_wraith": ["wraith"], "base:kindling_acolyte": ["acolyte", "elemental"],
    "base:ember_pilgrim": ["elemental"], "base:flicker_moth": ["beast"], "base:masons_apprentice": ["smith"],
    "base:scaffold_crew": ["smith"], "base:cinder_hound": ["beast", "elemental"], "base:lens_adept": ["inventor"],
    "base:glassblower": ["inventor"], "base:burrow_scout": ["thistling"], "base:thicket_elder": ["treant"],
    "base:bellows_hand": ["smith"], "base:slagbreaker": ["smith"], "base:cinder_ram": ["beast", "elemental"],
    "base:seedling_sprite": ["thistling"], "base:blight_tender": ["treant"], "base:heartwood_giant": ["treant", "giant"],
    "base:gate_trumpeter": ["soldier"], "base:chronicle_warden": ["mage"], "base:war_drummer": ["soldier"],
    "base:votive_acolyte": ["acolyte"], "base:ashen_sworn": ["elemental"], "base:rally_captain": ["soldier"],
    "base:starlit_witness": ["celestial"], "base:dawn_choir": ["acolyte"], "base:pocket_sage": ["monk"],
    "base:bookwyrm": ["drake", "mage"], "base:riptide_colossus": ["deepkin", "giant"], "base:charging_boar": ["beast"],
    "base:avalanche_rider": ["rimeborn"], "base:bramble_hog": ["beast"], "base:thornback_brute": ["treant"],
    "base:carrion_crow": ["beast"], "base:bone_picker": ["vermin"], "base:star_chart_sibyl": ["celestial"],
    "base:runeblade_novice": ["mage", "blade"], "base:glyph_knight": ["knight", "mage"], "base:bitter_contender": ["gladiator"],
    "base:feud_hound": ["beast"], "base:sworn_challenger": ["gladiator"], "base:arena_champion": ["gladiator"],
    "base:burrow_tick": ["broodling"], "base:brood_warden": ["broodling"], "base:skittering_matron": ["broodling"],
    "base:oathsworn_page": ["knight"], "base:order_veteran": ["knight"], "base:knight_errant": ["knight"],
    "base:raw_levy": ["soldier"], "base:drill_yard_sergeant": ["soldier"], "base:levy_captain": ["soldier"],
    "base:garrison_commander": ["soldier"], "base:lamp_warden_x": [], "base:cairn_echo": ["wraith"],
    "base:matins_novice": ["acolyte"], "base:bellrope_acolyte": ["acolyte"], "base:shellback_hermit": ["deepkin"],
    "base:barrowback_titan": ["giant"], "base:moor_hound": ["beast"], "base:magpie_fence": ["pirate"],
    "base:pattern_apprentice": ["inventor"], "base:tapestry_golem": ["construct"], "base:spring_warden": ["treant"],
    "base:tidecell_novice": ["deepkin"], "base:drowned_choir": ["deepkin", "wraith"], "base:barnacled_abbot": ["deepkin", "acolyte"],
    "base:frost_colossus": ["giant", "rimeborn"], "base:colossus": ["giant"], "base:forgemaster": ["smith"],
    "base:snowbound_seer": ["rimeborn", "mage"], "base:bone_wisp": ["wraith"], "base:reef_runner": ["pirate"],
    "base:scarred_veteran": ["soldier"], "base:leech": ["bloodsworn"], "base:moth": ["beast"], "base:skirmisher_x": [],
    # packs
    "beyond:brood_gardener": ["alien"], "beyond:petal_spirit": ["yokai"], "beyond:moonstruck_villager": ["beast"], "beyond:crow_swarm": ["beast"],
    "beyond:bat_swarm": ["beast", "phantom"], "beyond:stone_imp": ["sentinel"], "beyond:temple_kitten": ["beast"],
    "beyond:bronze_cat": ["beast", "sentinel"], "beyond:first_year_pawn": ["student"], "beyond:lance_runner": ["student"],
    "beyond:silver_general": ["student"], "beyond:still_water_sentinel": ["samurai"], "beyond:smoke_runner": ["samurai"],
    "beyond:clock_tower_keeper": ["student"], "beyond:night_watchman": ["hunter"], "beyond:consulting_detective": ["hunter"],
    "beyond:pack_alpha": ["beast"], "beyond:bell_ringer": ["acolyte"], "beyond:disc_bearer": ["acolyte"],
    "beyond:hour_watcher": ["acolyte"], "beyond:water_clock_keeper": ["acolyte"], "beyond:grave_robber": [],
    "beyond:dune_matron": ["vermin"], "beyond:tidal_lurker": ["alien"], "beyond:gnarled_stalker": ["beast"],
    "beyond:patchwork_horror": ["phantom", "construct"], "beyond:witch_finder": ["hunter"], "beyond:riddle_novice": ["acolyte"],
    "beyond:novice_exorcist": ["hunter"], "beyond:sealing_apprentice": ["student"], "beyond:lab_assistant": [],
    "beyond:hangar_mechanic": ["mecha", "student"], "beyond:clockwork_cat": ["construct", "beast"],
    "beyond:star_barge_rower": ["mummy"], "beyond:ink_sketch": ["yokai"], "beyond:crane_disciple": ["samurai"],
    "astra_torment:thorn_crowned_guard": ["tormentor", "knight"], "astra_torment:mourning_maid": ["tormentor"],
    "astra_torment:veiled_weeper": ["tormentor"], "astra_torment:tear_collector": ["tormentor"],
    # Expansion 1
    "expansion1:bonecaster_apprentice": ["witch"], "expansion1:high_roller": ["gladiator"],
    "expansion1:twinholt_shieldmaiden": ["knight"], "expansion1:hunt_sworn_ranger": ["hunter"],
    "expansion1:inkblade_duelist": ["blade"], "expansion1:ink_shade": ["wraith"], "expansion1:doorframe_golem": ["construct"],
    "expansion1:tithemarket_bailiff": ["witch"], "expansion1:clay_apprentice": ["construct"], "expansion1:unfired_golem": ["construct"],
    "expansion1:budding_sapling": ["treant"], "expansion1:rootstock_guard": ["treant"], "expansion1:orchard_hound": ["beast"],
    "expansion1:hundred_branch_tree": ["treant"], "expansion1:horn_bearer": ["gladiator"], "expansion1:steppe_outrider": ["gladiator"],
    "expansion1:second_wave_lancer": ["gladiator"], "expansion1:tracker_hound": ["beast", "hunter"],
    "expansion1:bounty_collector": ["hunter"], "expansion1:wind_up_sparrow": ["construct"], "expansion1:gearwork_tinkerer": ["inventor"],
    "expansion1:apprentice_fitter": ["soldier"], "expansion1:kitted_veteran": ["soldier"], "expansion1:bead_stringer": ["witch"],
    "expansion1:lucky_hound": ["beast"], "expansion1:hedge_charmwife": ["witch"], "expansion1:marsh_lantern": ["wraith"],
    "expansion1:bog_mite": ["vermin"], "expansion1:fen_wisp": ["wraith"], "expansion1:wisp_herder": ["wraith"],
    "expansion1:silvered_footman": ["mage"], "expansion1:mirror_polisher": ["mage"], "expansion1:looking_glass_lancer": ["mage"],
    "expansion1:tiptoe_courier": ["rimeborn"], "expansion1:snowfield_decoy": ["rimeborn"], "expansion1:rime_prowler": ["rimeborn", "beast"],
    "expansion1:hoard_sentinel": ["rimeborn"], "expansion1:feint_captain": ["knight"], "expansion1:pike_sergeant": ["soldier"],
    "expansion1:netmender": ["pirate"], "expansion1:anchor_line": ["pirate"], "expansion1:deckhand_twins": ["pirate"],
    "expansion1:courtier_of_smoke": ["celestial"], "expansion1:veiled_duelist": ["celestial", "blade"],
    "expansion1:mask_maker": ["celestial"], "expansion1:warband_drummer": ["gladiator"], "expansion1:pit_brawler": ["gladiator"],
    "expansion1:wheel_sprout": ["treant"], "expansion1:midsummer_reveller": ["treant"], "expansion1:hoarfrost_shepherd": ["treant"],
    "expansion1:spring_sower": ["treant"],
}


def _files():
    out = []
    for pack_dir in [os.path.join(CONTENT, "base")] + sorted(glob.glob(os.path.join(CONTENT, "packs", "*"))):
        main = os.path.join(pack_dir, "cards.json")
        if os.path.exists(main):
            out.append(main)
        out += sorted(glob.glob(os.path.join(pack_dir, "cards", "*.json")))
    return out


def _pack(card_id):
    return card_id.split(":", 1)[0]


def _load_champions():
    out = {}
    for path in [os.path.join(CONTENT, "base", "champions.json")] + sorted(glob.glob(os.path.join(CONTENT, "base", "champions", "*.json"))) \
            + sorted(glob.glob(os.path.join(CONTENT, "packs", "*", "champions.json"))) \
            + sorted(glob.glob(os.path.join(CONTENT, "packs", "*", "champions", "*.json"))):
        for ch in json.load(open(path)).get("champions", []):
            out[ch["id"]] = ch
    return out


def known_subtypes():
    ids = {s["id"] for s in json.load(open(os.path.join(CONTENT, "base", "subtypes.json")))["subtypes"]}
    for pack, rows in PACK_SUBTYPES.items():
        ids |= {r[0] for r in rows}
    for path in glob.glob(os.path.join(CONTENT, "packs", "*", "subtypes.json")):
        ids |= {s["id"] for s in json.load(open(path))["subtypes"]}
    return ids


def champion_forms(cards, champions):
    """card id -> subtypes for every playable champion's card and its level forms."""
    out = {}
    for cid, ch in champions.items():
        subs = CHAMPION_SUBTYPE.get(cid)
        if not subs:
            continue
        todo = [ch["card"]]
        while todo:
            card_id = todo.pop()
            if card_id in out or card_id not in cards:
                continue
            out[card_id] = list(subs)
            c = cards[card_id]
            if c.get("level_up", {}).get("into"):
                todo.append(c["level_up"]["into"])
            for p in c.get("level_paths", []):
                if p.get("into"):
                    todo.append(p["into"])
    return out


def pick(card, forms):
    cid = card["id"]
    if cid in OVERRIDES:
        return list(OVERRIDES[cid])
    if cid in forms:
        return forms[cid]
    if card.get("champion"):
        return []
    key = (cid.split(":", 1)[1] + " " + card.get("name", "").lower().replace(" ", "_").replace("'", ""))
    out = []
    for pattern, sub in PACK_WORDS.get(_pack(cid), []) + SHARED_WORDS:
        if sub in REGIONAL_ONLY and _pack(cid) not in ("base", "expansion1"):
            continue
        if re.search(pattern, key) and sub not in out:
            out.append(sub)
        if len(out) == 2:
            break
    if not out and card.get("region") in REGION_DEFAULT and _pack(cid) in ("base", "expansion1"):
        out = [REGION_DEFAULT[card["region"]]]
    return out


def save_like(path, data):
    """Writes JSON in the file's own style (indent, ASCII escapes, final newline) so diffs stay small."""
    raw = open(path, encoding="utf-8").read()
    second = raw.split("\n")[1] if "\n" in raw else ""
    indent = len(second) - len(second.lstrip(" ")) or 1
    text = json.dumps(data, indent=indent, ensure_ascii="\\u" in raw)
    with open(path, "w", encoding="utf-8") as fh:
        fh.write(text + ("\n" if raw.endswith("\n") else ""))


def write_pack_subtypes():
    for pack, rows in PACK_SUBTYPES.items():
        path = os.path.join(CONTENT, "packs", pack, "subtypes.json")
        data = json.load(open(path)) if os.path.exists(path) else {"schema_version": 1, "subtypes": []}
        have = {s["id"] for s in data["subtypes"]}
        for sid, name, plural, regions, text in rows:
            if sid not in have:
                data["subtypes"].append({"id": sid, "name": name, "plural": plural, "regions": regions, "text": text})
        with open(path, "w") as fh:
            json.dump(data, fh, indent=2, ensure_ascii=False)
            fh.write("\n")


def run(write=True):
    files = _files()
    loaded = {path: json.load(open(path)) for path in files}
    cards = {c["id"]: c for data in loaded.values() for c in data["cards"]}
    forms = champion_forms(cards, _load_champions())
    known = known_subtypes()
    added = 0
    for path, data in loaded.items():
        changed = False
        for c in data["cards"]:
            if c["type"] != "unit":
                continue
            if c.get("subtypes") and c["id"] not in OVERRIDES and c["id"] not in forms:
                continue   # a card that prints its own subtypes keeps them
            want = pick(c, forms)
            for s in want:
                assert s in known, "unknown subtype %s on %s" % (s, c["id"])
                if _pack(c["id"]) == "base":
                    assert s not in {r[0] for rows in PACK_SUBTYPES.values() for r in rows}, "pack subtype on base card " + c["id"]
            have = list(c.get("subtypes", []))
            new = have + [s for s in want if s not in have]
            if new and new != have:
                c["subtypes"] = new
                changed = True
                added += 1
        if changed and write:
            save_like(path, data)
    return cards, added


def report(cards):
    units = [c for c in cards.values() if c["type"] == "unit" and not c.get("champion") and not c.get("token")]
    tagged = [c for c in units if c.get("subtypes")]
    print("collectible units: %d, with a subtype: %d (%.0f%%)" % (len(units), len(tagged), 100.0 * len(tagged) / max(1, len(units))))
    counts = {}
    for c in cards.values():
        for s in c.get("subtypes", []):
            counts[s] = counts.get(s, 0) + 1
    for s in sorted(counts, key=lambda k: -counts[k]):
        print("  %-11s %d" % (s, counts[s]))
    return units, tagged


if __name__ == "__main__":
    check = "--check" in sys.argv
    if not check:
        write_pack_subtypes()
    cards, added = run(write=not check)
    units, tagged = report(cards)
    if "--untagged" in sys.argv:
        for c in units:
            if not c.get("subtypes"):
                print("untagged", c["id"], c.get("region", ""))
    if check and added:
        print("%d cards are missing subtypes: run python tools/subtype_tagging.py" % added)
        sys.exit(1)
