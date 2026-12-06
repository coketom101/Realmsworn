"""Longer adventures (gameplay overhaul, 2026-12-06): Thomas asked for adventures with many more stops, using the
inspiration game's adventure lengths per difficulty as the yardstick.

Every fixed base adventure gets a new stretch of stops (an "act") in front of its final boss. The act is built from
columns: battle columns (an encounter and, from 2 stars, an elite to choose between), stop columns (two or three of
shop, healer, event, champion item, power, relic, treasure, upgrade, removal, gold), extra mid-bosses (each followed
by a rest column of a healer and one other stop), and a rest column just before the final boss. The stops that used
to lead to the final boss now lead into the act; the act's last column leads to the final boss.

Stops on one walk from start to final boss (TARGETS below), before -> after:
  1 star 9 -> 13, 2 stars 11 -> 15, 3 stars 10 -> 17, 4 stars 11 -> 18, 5 stars 13 -> 20, 6 stars 10 -> 21,
  7 stars 12 -> 23, Nightmares 9-13 -> 26-28 (with two more mid-bosses each).

New stop ids all start with "ext_". The script can be re-run: it first takes out what it added, then builds the act again.
The hidden trail and secret boss of tools/run_extras_batch1.py keep their tuned enemies; only their place moves, so
the trail branches off near the new end of the road.

Run order after content scripts that rewrite the adventure files:
  tools/adventures_batch3.py -> tools/wayfarers_batch1.py -> tools/run_extras_batch1.py -> tools/adventure_length.py

Enemies: new battle stops copy enemies already in that adventure (their decks and inline lists) plus enemy starter
decks of its region, so the theme holds; the enemies thread rolls archetype foes on top at run time (an enemy block
can name "foe"). Nexus follows the neighbouring stops of the same adventure. Names and text are our own.
"""
import copy
import json
import pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
BASE = ROOT / "content/base"
PREFIX = "ext_"
COMBAT = ("encounter", "elite", "boss")

# adventure id -> (stops on a walk after the change, mid-bosses to add, theme key)
TARGETS = {
    "base:adv_ashen_road": (13, 0, "ashen"),
    "base:adv_thornwild_ramble": (13, 0, "thorn"),
    "base:adv_frostmere": (15, 0, "frost"),
    "base:adv_saltspire_shallows": (15, 0, "salt"),
    "base:adv_undercity": (17, 1, "gear"),
    "base:adv_hollowfen_vigil": (17, 1, "fen"),
    "base:adv_rift_below": (18, 1, "rift"),
    "base:adv_starweald_observatory": (18, 1, "star"),
    "base:adv_crown_of_ash": (20, 1, "crown"),
    "base:adv_iron_march": (20, 1, "iron"),
    "base:adv_deep_forge": (21, 2, "forge"),
    "base:adv_blood_pits": (23, 1, "pits"),
    "base:adv_nightmare_hollowfen": (26, 2, "fen_n"),
    "base:adv_nightmare_ashen_road": (26, 2, "ashen_n"),
    "base:adv_nightmare_gauntlet": (27, 2, "gauntlet"),
    "base:adv_nightmare_crown": (28, 2, "crown_n"),
}

# New adventure descriptions where the old one counted bosses or stops that changed.
DESCRIPTIONS = {
    "base:adv_ashen_road": "A first adventure: a starting power, an ally, shops, healers, a mid-boss and the Iron Warden at the end of a long road.",
    "base:adv_frostmere": "Cross the frozen lake to the Rime Matron's hall. A mid-boss, elites on the ice and a boss who calls the cold.",
    "base:adv_undercity": "Below the clock city the Brass Foreman keeps the machines running at any cost. Two minibosses guard the way down.",
    "base:adv_crown_of_ash": "Storm the Ash Tyrant's keep. Three minibosses and a Titanic final boss.",
    "base:adv_nightmare_crown": "The keep at full strength. Enemies have +6 Nexus, +1|+1 on every unit and Whetstones on their recruits; the dark bites from round 6. Five bosses hold the walls.",
    "base:adv_iron_march": "Break the Dominion's march on the border forts. Three war leaders and the Iron Chancellor stand in the way.",
    "base:adv_blood_pits": "Fight your way up the arena ladder of the Crimson Reach. Three pit lords, then the Crimson Champion.",
}

# Mid-boss powers that are not tied to one named boss, plus the elite powers.
MINIBOSS_POWERS = ["base:boss_legion_prefect", "base:boss_pass_warden", "base:boss_ash_ferryman", "base:boss_loom_mother",
                   "base:boss_glass_adept"]
ELITE_POWERS = ["base:elite_shield_wall", "base:elite_bloodthirst", "base:elite_undertow", "base:elite_ember_heart",
                "base:elite_star_ward", "base:elite_deep_roots"]

# Enemy starter decks by region (weaker copies where they exist).
REGION_DECKS = {
    "Crimson Reach": ["base:foe_starter_kael", "base:foe_starter_grask", "base:foe_starter_veyra", "base:foe_starter_aldous"],
    "Cinderholt": ["base:foe_starter_vesna", "base:starter_hessa", "base:starter_orla"],
    "Frostmere": ["base:foe_starter_ysolde", "base:foe_starter_garrow"],
    "Gearhaven": ["base:foe_starter_tamsin", "base:foe_starter_skarn"],
    "Hollowfen": ["base:foe_starter_mordaunt", "base:foe_starter_gorm", "base:foe_starter_velzhar"],
    "Saltspire": ["base:foe_starter_nerra", "base:foe_starter_anselm", "base:foe_starter_oswin", "base:foe_starter_hesper"],
    "Starweald": ["base:foe_starter_mirela", "base:foe_starter_caius", "base:foe_starter_ilse"],
    "Iron Dominion": ["base:foe_starter_sorvane", "base:foe_starter_tova", "base:foe_starter_varek"],
    "Thornwild": ["base:foe_starter_tibbet", "base:foe_starter_oren"],
}

# Names and text per theme. enc/elite: (name, description); boss: (name, description, deck, personality);
# the other lists are stop names by type.
T = {}
T["ashen"] = {
    "regions": ["Crimson Reach", "Cinderholt"],
    "enc": [("Charcoal Burners", "Woodcutters who burn more than wood."), ("Ash Wolves", "Grey wolves that follow the smoke."),
            ("Toll Bridge", "Someone has claimed the bridge and wants paying."), ("Smoking Barrows", "The old graves are warm."),
            ("Cinder Pilgrims", "They walk the road barefoot and do not like company."), ("Ember Thieves", "Quick hands and quicker knives."),
            ("Scorched Mill", "The miller kept his guards when the grain ran out."), ("Road Wardens", "The road's own wardens, long unpaid."),
            ("Burnt Caravan", "Its guards never stopped guarding."), ("Kiln Dogs", "Hounds bred by the kiln-keepers."),
            ("Soot Ghosts", "Shapes in the smoke that hit back."), ("Last Milestone", "A camp of deserters at the final mile.")],
    "elite": [("The Pyre Captain", "Elite: a captain who keeps his torches lit."), ("Ash-Cloaked Hunters", "Elite: hunters who wear the ash."),
              ("The Coal Baron's Guard", "Elite: hired steel, well fed."), ("The Charred Knight", "Elite: a knight who walked out of a fire.")],
    "boss": [("The Smoke Matron", "Mid-boss: she rules the burning hills from a cart of embers.", "base:foe_starter_vesna", "aggressive"),
             ("The Grey Reeve", "Mid-boss: the road's old lawkeeper, who never forgave a debt.", "base:foe_starter_aldous", "midrange")],
    "healer": ["Roadside Well", "Shepherd's Hut", "Wayfarer's Rest", "Old Bathhouse"],
    "shop": ["Tinker's Wagon", "Crossroads Stall", "Ash Fair"],
    "item": ["Travelling Smith", "Farrier's Forge"], "power": ["Ember Shrine", "Lit Beacon"],
    "treasure": ["Buried Strongbox", "Fallen Wagon"], "relic": ["Wayside Reliquary", "Hermit's Chest"],
    "upgrade": ["Whetstone Mill"], "removal": ["Bonfire"], "gold": ["Toll Coffer"],
}
T["ashen_n"] = dict(T["ashen"], boss=[
    ("The Smoke Matron", "Mid-boss: she rules the burning hills from a cart of embers, and in the nightmare the hills burn back.", "base:foe_starter_vesna", "aggressive"),
    ("The Grey Reeve", "Mid-boss: the road's old lawkeeper, who never forgave a debt.", "base:foe_starter_aldous", "midrange")])
T["thorn"] = {
    "regions": ["Thornwild"],
    "enc": [("Nettle Sprites", "Tiny, rude and full of stings."), ("Badger Barricade", "The badgers have closed the lane."),
            ("Hedge Bandits", "Masked in leaves, armed with sticks."), ("Thistle Patrol", "Small soldiers with very long spears."),
            ("Bee Keepers", "They keep the bees. The bees keep them."), ("Toadstool Ring", "Dancers who will not let you leave.")],
    "elite": [("The Elder Stag", "Elite: the oldest stag in the wood."), ("The Thorn Choir", "Elite: they sing the hedges shut.")],
    "boss": [("The Briar Knight", "Mid-boss: a knight of woven thorns.", "base:foe_starter_tibbet", "midrange")],
    "healer": ["Honey Hollow", "Clover Bank", "Fern Pool"],
    "shop": ["Acorn Market", "Peddler's Stump"],
    "item": ["Woodcarver", "Fletcher's Glade"], "power": ["Fairy Circle", "Wishing Oak"],
    "treasure": ["Squirrel Hoard", "Lost Picnic"], "relic": ["Mossy Shrine", "Root Cellar"],
    "upgrade": ["Grafting Garden"], "removal": ["Compost Heap"], "gold": ["Magpie Nest"],
}
T["frost"] = {
    "regions": ["Frostmere"],
    "enc": [("Ice Fishers", "They fish with spears and do not share the hole."), ("Snow Wolves", "White coats, red mouths."),
            ("Rime Pilgrims", "They walk to the hall to be frozen in honour."), ("Cracking Ice", "Raiders wait where the ice is thin."),
            ("Glacier Hermits", "They have lived alone too long."), ("Frostbitten Rangers", "Scouts who lost their way and their warmth.")],
    "elite": [("The Hailmaker", "Elite: a shaman who throws the storm."), ("Matron's Huskarls", "Elite: the Matron's chosen guard.")],
    "boss": [],
    "healer": ["Sauna Hut", "Fur Trader's Fire", "Warm Spring"],
    "shop": ["Ice Fair", "Sled Merchant"],
    "item": ["Rune Carver", "Bone Smith"], "power": ["Aurora Stone", "Frozen Idol"],
    "treasure": ["Frozen Cache", "Sunken Sled"], "relic": ["Ice Tomb", "Glacier Chapel"],
    "upgrade": ["Frost Forge"], "removal": ["Ice Hole"], "gold": ["Whaler's Chest"],
}
T["salt"] = {
    "regions": ["Saltspire"],
    "enc": [("Net Menders", "They mend nets with hooks still in them."), ("Bilge Crawlers", "Things that live under the docks."),
            ("Rope Bridge Toll", "Pay the toll or swim."), ("Wreckers", "They light false lamps on the rocks."),
            ("Salt Merchants", "They guard their salt like gold."), ("Harbour Watch", "The watch takes bribes, then takes you.")],
    "elite": [("The Pearl Queen's Crew", "Elite: divers who never come up empty-handed."), ("The Brine Twins", "Elite: two captains, one ship.")],
    "boss": [],
    "healer": ["Seafarer's Chapel", "Tide Pool", "Net Loft"],
    "shop": ["Fish Market", "Floating Stall"],
    "item": ["Sailmaker", "Anchor Smith"], "power": ["Drowned Altar", "Lighthouse Lamp"],
    "treasure": ["Tide Chest", "Barnacled Crate"], "relic": ["Sea Shrine", "Captain's Locker"],
    "upgrade": ["Ship's Carpenter"], "removal": ["Overboard"], "gold": ["Customs House"],
}
T["gear"] = {
    "regions": ["Gearhaven"],
    "enc": [("Steam Rats", "Rats with brass teeth."), ("Pipe Fitters", "They fit pipes. And fists."),
            ("Runaway Cart", "The cart is full of angry automatons."), ("Spark Gang", "Kids with lightning in jars."),
            ("Boiler Room", "Hot, loud and guarded."), ("Cog Collectors", "They take the gears out of anything.")],
    "elite": [("The Overseer's Drones", "Elite: drones that never blink."), ("The Riveting Crew", "Elite: they hold everything together.")],
    "boss": [("The Valve Master", "Mid-boss: she holds the pressure of the whole undercity.", "base:foe_starter_tamsin", "combo")],
    "healer": ["Coolant Bath", "Clinic Pipe", "Quiet Gallery"],
    "shop": ["Gear Swap", "Brass Bazaar"],
    "item": ["Tinker's Stall", "Spring Works"], "power": ["Tesla Coil", "Prototype Lab"],
    "treasure": ["Lost Toolbox", "Payroll Cart"], "relic": ["Patent Office", "Inventor's Vault"],
    "upgrade": ["Calibration Bench"], "removal": ["Scrap Furnace"], "gold": ["Copper Mine"],
}
T["fen"] = {
    "regions": ["Hollowfen"],
    "enc": [("Will-o'-Wisps", "Lights that lead you to the water."), ("Bog Bodies", "They rose from the peat."),
            ("Reed Witches", "They weave curses out of reeds."), ("Crow Murder", "A flock that remembers faces."),
            ("Sunken Chapel", "The bells still ring under the water."), ("Mire Hags", "Three sisters and one cauldron."),
            ("Gravediggers' Strike", "The diggers have put down their shovels and taken up knives."), ("Leech Pool", "Do not wade."),
            ("Mourners' March", "A procession that never ends."), ("Black Dog", "A hound that walks the fen at night."),
            ("Fog Lanterns", "Someone carries them. Someone you cannot see."), ("Moss Barrow", "The barrow-wights are restless.")],
    "elite": [("The Hanged Choir", "Elite: they sing from the gallows tree."), ("The Bog King's Court", "Elite: a court of drowned nobles."),
              ("The Marsh Matron", "Elite: mother of everything that crawls."), ("The Weeping Knight", "Elite: he cannot stop, and neither can his blade.")],
    "boss": [("The Peat Cutter", "Mid-boss: he cuts the bog and what lies in it.", "base:foe_starter_gorm", "aggressive"),
             ("The Mist Bride", "Mid-boss: she waits at the altar in the fog.", "base:foe_starter_velzhar", "control")],
    "healer": ["Herbalist's Hut", "Holy Well", "Dry Hummock", "Ferryman's Fire"],
    "shop": ["Witch Market", "Punt Trader", "Bone Fair"],
    "item": ["Bog Iron Forge", "Charm Weaver"], "power": ["Standing Stones", "Moon Pool"],
    "treasure": ["Drowned Purse", "Peat Hoard"], "relic": ["Reliquary of Saints", "Barrow Chest"],
    "upgrade": ["Hermit Alchemist"], "removal": ["Sinking Pool"], "gold": ["Smuggler's Cache"],
}
T["fen_n"] = T["fen"]
T["rift"] = {
    "regions": ["Hollowfen", "Starweald"],
    "enc": [("Bone Sentries", "They stand where they fell."), ("Rift Moths", "Drawn to your light."),
            ("Hollow Knights", "Empty armour that still marches."), ("Lost Souls", "They want what you have: a heartbeat."),
            ("Echoing Hall", "Every step answers back."), ("Grave Robbers", "Even the dead are robbed here.")],
    "elite": [("The King's Gaolers", "Elite: they keep the dead locked in."), ("The Bone Orchestra", "Elite: they play on their own ribs.")],
    "boss": [("The Rift Herald", "Mid-boss: the Hollow King's voice in the dark.", "base:foe_starter_velzhar", "control")],
    "healer": ["Candle Chapel", "Spirit Spring", "Quiet Crypt"],
    "shop": ["Shade Market", "Gravekeeper's Stall"],
    "item": ["Spectral Smith", "Ossuary Forge"], "power": ["Rift Crystal", "Soul Lantern"],
    "treasure": ["Grave Goods", "Lost Pilgrim's Pack"], "relic": ["Knight's Tomb", "Sealed Vault"],
    "upgrade": ["Ghost Whisperer"], "removal": ["Rift Edge"], "gold": ["Tomb Offering"],
}
T["star"] = {
    "regions": ["Starweald"],
    "enc": [("Moon Dancers", "They dance to the turning of the sky."), ("Telescope Guards", "Guards who see you coming."),
            ("Comet Chasers", "Pilgrims who follow falling stars."), ("Mirror Maze", "Which of you is real?"),
            ("Night Archers", "Arrows tipped with starlight."), ("Silent Monks", "They speak with their fists.")],
    "elite": [("The Eclipse Order", "Elite: knights of the hidden sun."), ("The Twin Oracles", "Elite: they finish each other's prophecies.")],
    "boss": [("The Lens Keeper", "Mid-boss: she bends the light to blind the climbers.", "base:foe_starter_mirela", "control")],
    "healer": ["Starlit Pool", "Meditation Garden", "Dew Terrace"],
    "shop": ["Star Map Seller", "Lantern Stall"],
    "item": ["Glass Smith", "Astrolabe Maker"], "power": ["Constellation Altar", "Falling Star"],
    "treasure": ["Meteor Crater", "Pilgrim Offerings"], "relic": ["Sky Vault", "Oracle's Chest"],
    "upgrade": ["Stargazer's Desk"], "removal": ["Black Mirror"], "gold": ["Wishing Well"],
}
T["crown"] = {
    "regions": ["Iron Dominion", "Cinderholt", "Crimson Reach"],
    "enc": [("Moat Lurkers", "Something lives in the moat."), ("Wall Archers", "They shoot from the arrow slits."),
            ("Gate Ram Crew", "They have a ram and they will use it on you."), ("Kitchen Brawlers", "The cooks have cleavers."),
            ("Stable Guard", "The horses are on their side."), ("Chapel Zealots", "They pray loudly and hit harder."),
            ("Dungeon Keepers", "Keys on their belts, chains in their hands."), ("Ash Sappers", "They mine under the walls."),
            ("Barracks Brawl", "The off-duty guard, awake and angry."), ("Treasury Wardens", "They guard the tyrant's gold.")],
    "elite": [("The Tyrant's Hounds", "Elite: the tyrant's own pack."), ("The Iron Chamberlain", "Elite: he runs the keep, and its guard."),
              ("The Ash Knights", "Elite: knights sworn in fire."), ("The Banner Guard", "Elite: they die before the banner falls.")],
    "boss": [("The Castellan", "Mid-boss: keeper of the inner wall.", "base:foe_starter_sorvane", "defensive"),
             ("The Ember Marshal", "Mid-boss: the tyrant's general, burning with loyalty.", "base:foe_starter_tova", "aggressive")],
    "healer": ["Chapel Infirmary", "Courtyard Well", "Servants' Hall", "Tower Hideaway"],
    "shop": ["Quartermaster's Store", "Smuggler's Tunnel", "Servants' Market"],
    "item": ["Royal Smithy", "Armourer's Hall"], "power": ["Throne Shard", "War Room"],
    "treasure": ["Hidden Armoury", "Treasury Vault"], "relic": ["Royal Reliquary", "Crypt of Kings"],
    "upgrade": ["Weapon Master"], "removal": ["Oubliette"], "gold": ["Tax Ledgers"],
}
T["crown_n"] = T["crown"]
T["iron"] = {
    "regions": ["Iron Dominion"],
    "enc": [("Border Scouts", "Riders who see everything."), ("Supply Train", "The march needs food. You need it more."),
            ("Pike Square", "A wall of points."), ("Siege Engineers", "They build and break."),
            ("Fort Garrison", "Bored soldiers, glad of a fight."), ("Deserters' Camp", "They left the march, but kept their swords.")],
    "elite": [("The Iron Cohort", "Elite: the Dominion's best line."), ("The Standard Bearers", "Elite: they carry the march's banners.")],
    "boss": [("The War Engineer", "Mid-boss: master of the siege lines.", "base:foe_starter_tova", "defensive")],
    "healer": ["Field Tent", "Abbey Gate", "Village Square"],
    "shop": ["Camp Follower", "Sutler's Tent"],
    "item": ["Regimental Smith", "Fletcher's Wagon"], "power": ["Old Battle Banner", "War Shrine"],
    "treasure": ["Pay Chest", "Abandoned Armoury"], "relic": ["Fort Chapel", "General's Tent"],
    "upgrade": ["Drill Yard"], "removal": ["Mustering Out"], "gold": ["Plunder Wagon"],
}
T["forge"] = {
    "regions": ["Cinderholt"],
    "enc": [("Bellows Crew", "They keep the fires breathing."), ("Slag Crawlers", "They live in the cooling slag."),
            ("Ore Haulers", "Big arms, bigger hammers."), ("Lava Tubes", "Hot tunnels, hotter tempers."),
            ("Anvil Choir", "Hammers ring in time."), ("Spark Imps", "Born in the forge, hungry for more."),
            ("Mold Makers", "They pour soldiers out of iron.")],
    "elite": [("The Quench Masters", "Elite: they temper steel and soldiers alike."), ("The Furnace Guard", "Elite: armour still glowing."),
              ("The Ember Twins", "Elite: two smiths, one fire.")],
    "boss": [("The Crucible Keeper", "Mid-boss: he guards the great crucible.", "base:foe_starter_vesna", "aggressive"),
             ("The Iron Bride", "Mid-boss: a forged guardian, wed to the forge.", "base:starter_hessa", "defensive")],
    "healer": ["Cooling Spring", "Smiths' Bathhouse", "Steam Vent Rest"],
    "shop": ["Ingot Market", "Ash Bazaar", "Smith's Stall"],
    "item": ["Rune Forge", "Ancestral Anvil"], "power": ["Heart of the Forge", "Fire Altar"],
    "treasure": ["Ore Vein", "Forgotten Vault"], "relic": ["Forge Reliquary", "Hall of Hammers"],
    "upgrade": ["Master Temperer"], "removal": ["Melting Pot"], "gold": ["Gold Seam"],
}
T["pits"] = {
    "regions": ["Crimson Reach"],
    "enc": [("Fresh Meat", "New fighters with something to prove."), ("Chain Fighters", "They fight bound together."),
            ("Beast Pens", "The arena's beasts, let out early."), ("Crowd Favourites", "The crowd loves them. You will not."),
            ("Sand Dancers", "Quick feet, quick blades."), ("Blood Gamblers", "They bet on themselves.")],
    "elite": [("The Twin Blades", "Elite: two fighters who never lose together."), ("The Bone Breakers", "Elite: they break more than bones."),
              ("The Crimson Guard", "Elite: the champion's own guard.")],
    "boss": [("The Beastmaster", "Mid-boss: she sends her beasts first.", "base:foe_starter_grask", "aggressive")],
    "healer": ["Cutman's Corner", "Arena Chapel", "Water Bearers"],
    "shop": ["Weapon Rack", "Black Market Booth"],
    "item": ["Arena Smith", "Trophy Maker"], "power": ["Champion's Shrine", "Blood Fountain"],
    "treasure": ["Prize Purse", "Fallen Champion's Gear"], "relic": ["Hall of Fame", "Trophy Room"],
    "upgrade": ["Trainer's Yard"], "removal": ["Sand Pit"], "gold": ["Betting Window"],
}
T["gauntlet"] = {
    "regions": ["Crimson Reach", "Iron Dominion", "Frostmere", "Gearhaven", "Cinderholt", "Hollowfen", "Saltspire",
                "Starweald", "Thornwild"],
    "enc": [("Thornwild Outriders", "Riders of the hedge banner."), ("Saltspire Boarders", "Pirates under the sea banner."),
            ("Frostmere Shieldline", "Under the ice banner they do not move."), ("Gearhaven Engines", "Machines under the cog banner."),
            ("Cinderholt Smiths", "Hammers under the anvil banner."), ("Hollowfen Mourners", "The dead under the black banner."),
            ("Starweald Seers", "They saw you coming under the star banner."), ("Iron Dominion Pikes", "The march under the iron banner."),
            ("Crimson Reach Duelists", "Blades under the red banner."), ("Banner Thieves", "They steal banners and the hands holding them."),
            ("Herald's Pages", "Young heralds, eager to prove themselves."), ("Masked Pilgrims", "They wear the herald's face.")],
    "elite": [("The Banner Lords", "Elite: nine lords, three of them here."), ("The Herald's Hounds", "Elite: they hunt for the Masked Herald."),
              ("The Unfurled", "Elite: knights wrapped in their own banners."), ("The Ninth Champion", "Elite: the best of the nine.")],
    "boss": [("The Banner Knight", "Mid-boss: she carries all nine banners and fights for each.", "base:foe_starter_garrow", "defensive"),
             ("The Herald's Echo", "Mid-boss: a mask that speaks with the herald's voice.", "base:foe_starter_caius", "combo")],
    "healer": ["Pilgrim's Rest", "Banner Chapel", "Healing Tent", "Quiet Spring"],
    "shop": ["Nine Markets", "Banner Fair", "Pedlar's Road"],
    "item": ["Banner Smith", "Herald's Armoury"], "power": ["Nine Stones", "Herald's Shrine"],
    "treasure": ["Banner Hoard", "Fallen Lord's Chest"], "relic": ["Hall of Banners", "Herald's Vault"],
    "upgrade": ["Weapon Master"], "removal": ["Banner Fire"], "gold": ["Tribute Wagon"],
}

# Names any theme can fall back on once its own names of that type are used up.
GENERIC = {
    "healer": ["Campfire", "Quiet Glade", "Hidden Spring", "Pilgrim Shelter"],
    "shop": ["Wandering Merchant", "Night Market", "Pedlar's Cart"],
    "item": ["Travelling Armourer", "Old Forge"], "power": ["Forgotten Shrine", "Ancient Altar", "Spirit Stone"],
    "treasure": ["Hidden Cellar", "Abandoned Camp"], "relic": ["Sealed Chest", "Old Tomb"],
    "upgrade": ["Training Ground"], "removal": ["Deep Well"], "gold": ["Lost Purse"],
}

# Rotation of stop types in stop columns (two or three per column).
STOP_ROTATION = ["shop", "event", "item", "power", "treasure", "healer", "relic", "upgrade", "event", "removal", "power", "gold"]


def load(path):
    return json.loads(path.read_text(encoding="utf-8"))


def library_events():
    return [s for s in load(BASE / "stops.json")["stops"] if s.get("kind") == "event"]


def columns_for(add, bosses):
    """The kinds of the act's columns: B battle, U stops, BOSS a mid-boss, R rest (healer + one stop).
    The last column is always a rest column, and every mid-boss is followed by one."""
    rest_count = 1 + bosses
    free = add - bosses - rest_count
    segs = [free // (bosses + 1)] * (bosses + 1)
    for i in range(free - sum(segs)):
        segs[i] += 1
    out = []
    for i, n in enumerate(segs):
        out += ["B" if j % 2 == 0 else "U" for j in range(n)]
        out += ["BOSS", "R"] if i < bosses else ["R"]
    return out


def strip(adv):
    """Takes out every ext_ stop, restoring the final boss's old approach and positions (secret stops stay)."""
    ext = [n for n in adv["nodes"] if n["id"].startswith(PREFIX)]
    if not ext:
        return
    width = len({n["x"] for n in ext})
    start_x = min(n["x"] for n in ext)
    ids = {n["id"] for n in ext}
    adv["nodes"] = [n for n in adv["nodes"] if n["id"] not in ids]
    final = final_boss(adv)
    for n in adv["nodes"]:
        if any(x in ids for x in n["next"]):
            n["next"] = list(dict.fromkeys([final["id"] if x in ids else x for x in n["next"]]))
        if n["x"] >= start_x + width:
            n["x"] -= width


def place_secrets(adv):
    """Moves the hidden trail of tools/run_extras_batch1.py so it branches off near the new end of the road, the way
    that script places it (from the stops that lead into the final boss's approach), and puts the secret boss level
    with the final boss. The secret stops themselves (their tuned enemies and rewards) are kept as they are."""
    nodes = adv["nodes"]
    by_id = {n["id"]: n for n in nodes}
    if "hidden_trail" not in by_id:
        return
    final = final_boss(adv)
    for n in nodes:
        n["next"] = [x for x in n["next"] if x != "hidden_trail"]
    preds = [n for n in nodes if final["id"] in n["next"] and "secret" not in n]
    pred_ids = {q["id"] for q in preds}
    by_id["hidden_trail"]["x"] = min(n["x"] for n in preds)
    if "hidden_boss" in by_id:
        by_id["hidden_boss"]["x"] = final["x"]
    for p in nodes:
        if "secret" not in p and any(x in pred_ids for x in p["next"]):
            p["next"].append("hidden_trail")


def final_boss(adv):
    return [n for n in adv["nodes"] if n["type"] == "boss" and not n["next"] and "secret" not in n][0]


def walk_length(adv):
    nodes = {n["id"]: n for n in adv["nodes"]}
    memo = {}

    def depth(nid):
        if nid not in memo:
            nxt = [x for x in nodes[nid]["next"] if x in nodes and "secret" not in nodes[x]]
            memo[nid] = 1 + (max(depth(x) for x in nxt) if nxt else 0)
        return memo[nid]
    return max(depth(s) for s in adv["start"]["nodes"])


class Builder:
    def __init__(self, adv, theme, events):
        self.adv = adv
        self.t = T[theme]
        self.events = [e for e in events if e["name"] not in {n.get("name") for n in adv["nodes"]}]
        self.used_names = {n.get("name") for n in adv["nodes"]}
        self.count = {}
        self.difficulty = int(adv.get("difficulty", 1))
        self.nightmare = "nightmare" in adv["id"]
        battles = [n for n in adv["nodes"] if n["type"] in ("encounter", "elite") and n.get("enemy") and "secret" not in n]
        self.enc_pool = [n["enemy"] for n in battles if n["type"] == "encounter"]
        self.elite_pool = [n["enemy"] for n in battles if n["type"] == "elite"]
        for region in self.t["regions"]:
            for d in REGION_DECKS.get(region, []):
                self.enc_pool.append({"deck": d, "personality": "midrange"})
        # Least-used enemies first (region decks the adventure has not met yet come first), no repeats.
        uses = {}
        for e in [n["enemy"] for n in battles]:
            uses[self._key(e)] = uses.get(self._key(e), 0) + 1
        seen = set()
        pool = []
        for e in self.enc_pool:
            if self._key(e) not in seen:
                seen.add(self._key(e))
                pool.append(e)
        self.enc_pool = sorted(pool, key=lambda e: uses.get(self._key(e), 0))
        self.top_nexus = max([int(e.get("nexus", 8)) for e in [n["enemy"] for n in battles]] or [8])
        mids = [n for n in adv["nodes"] if n["type"] == "boss" and n["next"] and "secret" not in n]
        self.mid_nexus = max([int(n["enemy"].get("nexus", 10)) for n in mids] or [self.top_nexus + 2])
        used_powers = set()
        for n in adv["nodes"]:
            used_powers.update(n.get("enemy", {}).get("powers", []))
        self.elite_powers = [p for p in ELITE_POWERS if p not in used_powers] or list(ELITE_POWERS)
        self.boss_powers = [p for p in MINIBOSS_POWERS if p not in used_powers] or list(MINIBOSS_POWERS)
        used_decks = {n.get("enemy", {}).get("deck") for n in adv["nodes"] if n["type"] == "boss"}
        self.bosses = [b for b in self.t["boss"] if b[2] not in used_decks] + [b for b in self.t["boss"] if b[2] in used_decks]

    @staticmethod
    def _key(enemy):
        return enemy.get("deck") or json.dumps(enemy.get("cards", []))

    def _next(self, kind):
        i = self.count.get(kind, 0)
        self.count[kind] = i + 1
        return i

    def _name(self, kind):
        names = self.t[kind]
        for _ in range(len(names)):
            i = self._next(kind)
            name = names[i % len(names)]
            label = name[0] if isinstance(name, tuple) else name
            if label not in self.used_names:
                self.used_names.add(label)
                return name
        for label in GENERIC.get(kind, []):
            if label not in self.used_names:
                self.used_names.add(label)
                return label
        # Every name used: number the next one.
        name = names[self._next(kind) % len(names)]
        label = name[0] if isinstance(name, tuple) else name
        n = 2
        while "%s %s" % (label, "II" * (n - 1)) in self.used_names:
            n += 1
        label = "%s %s" % (label, "II" * (n - 1))
        self.used_names.add(label)
        return (label, name[1]) if isinstance(name, tuple) else label

    def battle(self, nid, kind, progress):
        """An encounter or elite. progress 0..1 along the act raises Nexus a little in long acts."""
        late = 1 if (progress >= 0.5 and self.difficulty >= 5) else 0
        if kind == "elite":
            name, desc = self._name("elite")
            src = self.elite_pool[self._next("elite_deck") % len(self.elite_pool)] if self.elite_pool else \
                self.enc_pool[self._next("enc_deck") % len(self.enc_pool)]
            enemy = {k: copy.deepcopy(v) for k, v in src.items() if k != "effect"}
            powers = [p for p in enemy.get("powers", []) if not p.startswith("base:boss_")]
            pw = self.elite_powers[self._next("elite_power") % len(self.elite_powers)]
            if pw not in powers:
                powers.append(pw)
            enemy["powers"] = powers
            enemy["nexus"] = self.top_nexus + 1 + late
            i = self._next("elite_reward")
            reward = {"gold": 25, "choose": "relic" if i % 3 == 2 else "power"}
        else:
            name, desc = self._name("enc")
            src = self.enc_pool[self._next("enc_deck") % len(self.enc_pool)]
            enemy = {k: copy.deepcopy(v) for k, v in src.items() if k != "effect"}
            enemy["powers"] = [p for p in enemy.get("powers", []) if not p.startswith("base:boss_") and not p.startswith("base:elite_")]
            enemy["nexus"] = self.top_nexus + late
            i = self._next("enc_reward")
            reward = {"gold": 15 if self.difficulty < 5 else 20, "choose": "item" if i % 4 == 3 else "card"}
        enemy.setdefault("personality", "midrange")
        return {"id": nid, "type": kind, "name": name, "description": desc, "enemy": enemy, "reward": reward}

    def boss(self, nid):
        name, desc, deck, personality = self.bosses[self._next("boss") % len(self.bosses)]
        if name in self.used_names:
            name = name + " Returns"
        self.used_names.add(name)
        power = self.boss_powers[self._next("boss_power") % len(self.boss_powers)]
        nexus = min(int(final_boss(self.adv)["enemy"].get("nexus", 16)) - 2, self.mid_nexus + 1)
        return {"id": nid, "type": "boss", "name": name,
                "description": desc + " Beat it for a champion item and a power.",
                "enemy": {"deck": deck, "nexus": nexus, "powers": [power], "personality": personality},
                "reward": {"gold": 30, "choose": "item", "target": "champion", "then": {"choose": "power"}}}

    def stop(self, nid, kind, late=False):
        heal = int(self.adv.get("healer_amount", 8)) + (4 if late else 2)
        if kind == "event":
            if not self.events:
                kind = "power"
            else:
                e = self.events.pop(0)
                self.used_names.add(e["name"])
                return {"id": nid, "type": "event", "name": e["name"], "description": e["description"], "event": copy.deepcopy(e["event"])}
        name = self._name(kind)
        n = {"id": nid, "type": kind, "name": name}
        if kind == "healer":
            n["heal"] = heal
        elif kind == "shop":
            n["shop"] = {"cards": 4, "powers": 1} if self._next("shop_kind") % 2 == 0 else {"cards": 3, "powers": 2}
        elif kind == "item":
            n["description"] = "Choose an item for one of your champion cards."
            n["reward"] = {"choose": "item", "target": "champion"}
        elif kind == "power":
            n["reward"] = {"choose": "power"}
        elif kind == "upgrade":
            n["description"] = "Upgrade a card in your deck."
        elif kind == "removal":
            n["description"] = "Remove cards you no longer want from your deck."
        elif kind == "gold":
            n["reward"] = {"gold": 35}
        return n

    def stop_kinds(self, lanes):
        out = []
        while len(out) < lanes:
            k = STOP_ROTATION[self._next("rotation") % len(STOP_ROTATION)]
            if k not in out:
                out.append(k)
        return out


def link_columns(layout):
    """Links columns of stops: each stop leads to the stop in the same row of the next column and to one neighbour
    (alternating up and down), so routes cross without every stop leading everywhere. Every stop gets a way in."""
    for ci in range(len(layout) - 1):
        a, c = layout[ci], layout[ci + 1]
        for li, n in enumerate(a):
            if len(c) == 1:
                n["next"] = [c[0]["id"]]
                continue
            j = round(li * (len(c) - 1) / max(1, len(a) - 1)) if len(a) > 1 else len(c) // 2
            n["next"].append(c[j]["id"])
            k = j + (1 if (ci + li) % 2 == 0 else -1)
            if 0 <= k < len(c) and len(a) > 1:
                n["next"].append(c[k]["id"])
            elif len(a) == 1:
                n["next"] = [m["id"] for m in c]
        reached = {x for n in a for x in n["next"]}
        for lj, m in enumerate(c):
            if m["id"] not in reached:
                nearest = min(range(len(a)), key=lambda li: abs(li * (len(c) - 1) / max(1, len(a) - 1) - lj))
                a[nearest]["next"].append(m["id"])


def extend(adv, events):
    add_total, bosses, theme = TARGETS[adv["id"]]
    strip(adv)
    add = add_total - walk_length(adv)
    if add <= 0:
        return 0
    b = Builder(adv, theme, events)
    cols = columns_for(add, bosses)
    final = final_boss(adv)
    x0 = final["x"]
    # Make room: the final boss (and anything level with it) moves right by the act's width.
    for n in adv["nodes"]:
        if n["x"] >= x0:
            n["x"] += len(cols)
    stop_lanes = 3 if b.difficulty >= 5 else 2
    layout = []
    for ci, kind in enumerate(cols):
        x = x0 + ci
        progress = ci / max(1, len(cols) - 1)
        col = []
        if kind == "B":
            bi = sum(1 for k in cols[:ci] if k == "B")
            elite_lane = b.difficulty >= 2 and bi % 2 == 1
            col.append(b.battle("%s%d_0" % (PREFIX, ci), "encounter", progress))
            col.append(b.battle("%s%d_1" % (PREFIX, ci), "elite" if elite_lane else "encounter", progress))
        elif kind == "BOSS":
            col.append(b.boss("%s%d_boss" % (PREFIX, ci)))
        elif kind == "R":
            other = ["shop", "power", "treasure", "event"][b._next("rest") % 4]
            col.append(b.stop("%s%d_0" % (PREFIX, ci), "healer", late=True))
            col.append(b.stop("%s%d_1" % (PREFIX, ci), other))
        else:
            for li, k in enumerate(b.stop_kinds(stop_lanes)):
                col.append(b.stop("%s%d_%d" % (PREFIX, ci, li), k))
        for li, n in enumerate(col):
            n["x"] = x
            n["y"] = 1 if len(col) == 1 else (li * 2 if len(col) == 2 else li)
            n["next"] = []
        layout.append(col)
    link_columns(layout)
    for n in layout[-1]:
        n["next"] = [final["id"]]
    entry = [n["id"] for n in layout[0]]
    for n in adv["nodes"]:
        if final["id"] in n["next"] and "secret" not in n:
            n["next"] = list(dict.fromkeys(sum([entry if x == final["id"] else [x] for x in n["next"]], [])))
    adv["nodes"] += [n for col in layout for n in col]
    if adv["id"] in DESCRIPTIONS:
        adv["description"] = DESCRIPTIONS[adv["id"]]
    return add


def main():
    events = library_events()
    files = [BASE / "adventures.json", BASE / "adventures/adventures_batch3.json"]
    for f in files:
        data = load(f)
        for adv in data["adventures"]:
            if adv["id"] not in TARGETS:
                continue
            before = len(adv["nodes"])
            add = extend(adv, events)
            place_secrets(adv)
            print("%-34s +%2d on the walk -> %2d stops; %d -> %d stops on the map" % (
                adv["id"], add, walk_length(adv), before, len(adv["nodes"])))
        f.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
