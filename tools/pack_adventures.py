"""Pack adventures (gameplay overhaul, 2026-12-06): Thomas's rule is that new content goes into every pack, so each
bundled pack set gets a long adventure of its own, built the same way as the lengthened base adventures
(tools/adventure_length.py): the standard opening (power, a battle, a support champion), columns of battles and stops,
mid-bosses with a rest column after each, a rest column, and the final boss. Every enemy is the pack's own:

  * encounters and elites play an "archetype" list built from one set champion's starter deck (its general cards,
    champion cards and champion spells left out), trimmed so the list stays under the enemy deck line of
    tools/card_curve.py; elites add an elite power;
  * mid-bosses and the final boss are set champions playing that list with their champion card, and a power of their
    own (final bosses: a new boss power written here, with a phase at half Nexus health; no round gates);
  * a hidden trail and a secret boss branch off near the end, like the base adventures.

Writes, and can be re-run (it rewrites only its own files):
  content/packs/<pack>/adventures/pack_adventures.json   the adventures
  content/packs/<pack>/powers/pack_adventures.json       their boss powers

Completion rewards live on the adventure ("rewards": {win, loss}); Progression.apply_run reads them when the economy
has no entry for the adventure (a base economy entry cannot name a pack adventure). Names and text are our own.
"""
import copy
import json
import os
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import adventure_length as AL  # noqa: E402
import card_curve  # noqa: E402

PACKS = ROOT / "content/packs"
BASE = ROOT / "content/base"
DECK_LINE = 1.0          # archetype lists are trimmed to this average ratio (the enemy deck line is 1.045)
LIST_MIN, LIST_MAX = 20, 26
# Cards built for a player's own plan that turn cruel in enemy hands (sims 2026-12-06: Malachar's "your opponent draws,
# then their Nexus burns" cards beat a third of max-star bots on the Thorned Throne's first stops).
ENEMY_SKIP = {"astra_torment:torment_collector", "astra_torment:torment_throne", "astra_torment:torment_toll"}


def load_pack(pack, kind):
    out = []
    for path in card_curve.files(str(PACKS / pack), kind):
        with open(path, encoding="utf-8") as fh:
            out += json.load(fh).get(kind, [])
    return out


def ab(trigger, effects, conditions=None, restriction=None):
    a = {"trigger": trigger, "effects": effects}
    if conditions:
        a["conditions"] = conditions
    if restriction:
        a["restriction"] = restriction
    return a


def perm(target, p, h):
    return {"op": "buff", "target": target, "power": p, "health": h, "duration": "permanent"}


def rnd(target, p, h):
    return {"op": "buff", "target": target, "power": p, "health": h, "duration": "round"}


def kw(target, keyword, duration="permanent"):
    return {"op": "grant_keyword", "target": target, "keyword": keyword, "duration": duration}


def summon(card, count=1):
    return {"op": "summon", "card": card, "count": count} if count > 1 else {"op": "summon", "card": card}


def heal(n):
    return {"op": "heal", "target": "own_nexus", "amount": n}


def power(pid, name, text, abilities, rarity="legendary"):
    return {"id": pid, "name": name, "rarity": rarity, "text": text, "abilities": abilities}


# Final boss powers, one per adventure (id -> power). Mid-bosses use the base miniboss and elite powers.
BOSS_POWERS = {
    "beyond:adv_hikari_festival": power(
        "beyond:boss_council_decree", "Council Decree",
        "Boss power. Round Start: Your weakest ally gets +1|+1. At half health: Summon a Council Vice President and Hall Monitor.",
        [ab("round_start", [perm("weakest_ally", 1, 1)]),
         ab("nexus_half", [summon("beyond:council_vice_president"), summon("beyond:hall_monitor")])]),
    "beyond:adv_moonward_pilgrimage": power(
        "beyond:boss_rain_on_the_blade", "Rain on the Blade",
        "Boss power. Round Start: Deal 1 to the weakest enemy. At half health: Grant all allies Quick Attack and +1|+0.",
        [ab("round_start", [{"op": "damage", "target": "weakest_enemy", "amount": 1}]),
         ab("nexus_half", [kw("all_allies", "quick_attack"), perm("all_allies", 1, 0)])]),
    "beyond:adv_starfall_crash": power(
        "beyond:boss_mothership_hum", "The Mothership Hums",
        "Boss power. Round Start: Summon a Probe Drone. At half health: Summon a Tractor Saucer. Allies get SpellShield.",
        [ab("round_start", [summon("beyond:probe_drone")]),
         ab("nexus_half", [summon("beyond:tractor_saucer"), kw("all_allies", "spellshield")])]),
    "beyond:adv_ashfall_last_train": power(
        "beyond:boss_high_noon", "High Noon",
        "Boss power. Round Start: Deal 1 to the strongest enemy. At half health: Deal 1 to all enemies. Allies get +1|+0.",
        [ab("round_start", [{"op": "damage", "target": "strongest_enemy", "amount": 1}]),
         ab("nexus_half", [{"op": "damage", "target": "all_enemies", "amount": 1}, perm("all_allies", 1, 0)])]),
    "beyond:adv_gaslit_masquerade": power(
        "beyond:boss_last_waltz", "The Last Waltz",
        "Boss power. Round Start: Revive your last dead ally (Ephemeral). At half health: Allies get Lifesteal. Heal 4 Nexus.",
        [ab("round_start", [{"op": "revive", "count": 1, "ephemeral": True}]),
         ab("nexus_half", [kw("all_allies", "lifesteal"), heal(4)])]),
    "beyond:adv_necropolis_descent": power(
        "beyond:boss_tithe_of_sands", "Tithe of the Sands",
        "Boss power. Round Start: Your weakest ally gets +0|+3. At half health: Summon a Great Sphinx. Heal your Nexus 5.",
        [ab("round_start", [perm("weakest_ally", 0, 3)]),
         ab("nexus_half", [summon("beyond:great_sphinx"), heal(5)])]),
    "expansion1:adv_uncharted_marches": power(
        "expansion1:boss_wyrm_stirs", "The Wyrm Stirs",
        "Boss power. Round Start: Frostbite the strongest enemy. At half health: Summon a Rime Prowler. Allies get +1|+1.",
        [ab("round_start", [{"op": "frostbite", "target": "strongest_enemy"}]),
         ab("nexus_half", [summon("expansion1:rime_prowler"), perm("all_allies", 1, 1)])]),
    "astra_elight:adv_dawn_crusade": power(
        "astra_elight:boss_dawn_everlasting", "Dawn Everlasting",
        "Boss power. Round Start: Your weakest ally gets Barrier. At half health: Summon a Choir Angel. Allies get +1|+1.",
        [ab("round_start", [kw("weakest_ally", "barrier")]),
         ab("nexus_half", [summon("astra_elight:choir_angel"), perm("all_allies", 1, 1)])]),
    "astra_torment:adv_thorned_throne": power(
        "astra_torment:boss_crown_of_thorns", "Crown of Thorns",
        "Boss power. Round Start: Deal 1 to the enemy Nexus. At half health: Summon a Torment Colossus. Allies get Fearsome.",
        [ab("round_start", [{"op": "damage", "target": "enemy_nexus", "amount": 1}]),
         ab("nexus_half", [summon("astra_torment:torment_colossus"), kw("all_allies", "fearsome")])]),
    "astra_rev:adv_end_of_days": power(
        "astra_rev:boss_end_of_days", "The End of Days",
        "Boss power. Round Start: Grant your strongest ally +1|+1. At half health: Summon The Last Star and heal your Nexus 6.",
        [ab("round_start", [perm("strongest_ally", 1, 1)]),
         ab("nexus_half", [summon("astra_rev:the_last_star"), heal(6)])]),
}

NIGHTMARE_SCALING = {"stats_from_powers": {"start": 3.5, "per": 4, "max": 1.1, "stats": 0.9, "effects": 0.45, "gems": 2}}
NIGHTMARE_MUTATORS = {"enemy_powers": ["base:nightmare_vigor", "base:nightmare_dread"], "enemy_nexus": 4}

# One entry per adventure. bosses: mid-bosses in road order, then the final boss: (champion id, name, text).
# secret: (condition, champion id, name, text, secret boss power).
ADVENTURES = [
    {"id": "beyond:adv_hikari_festival", "pack": "beyond", "region": "Hikari Academy", "difficulty": 2, "walk": 15,
     "name": "The Hikari School Festival",
     "description": "Festival week at Hikari Academy, and every club wants to win. Duel your way past the clubs and the Disciplinary Committee to the Student Council's stage.",
     "art": {"motif": "star", "hue": 330}, "unlock": {"adventures_won": 1},
     "bosses": [("beyond:champ_ayame", "Ayame of the Committee", "Mid-boss: the Disciplinary Committee hands out detentions to anyone having fun."),
                ("beyond:champ_reiko", "President Reiko", "Boss: the Student Council president runs the festival, and she means to win it.")],
     "secret": ({"flawless": 1}, "beyond:champ_tokiko", "The Girl Who Lived Today Twice", "Secret boss: she has seen this festival before, and knows how you lose.", "base:secret_glass_choir"),
     "names": {
         "enc": [("Cooking Club", "Their curry is a weapon."), ("Kendo Club", "Bamboo swords, iron will."), ("Mecha Club", "A prototype that should not be running."),
                 ("Occult Club", "They summoned something for the festival."), ("Track Team", "They are already past you."),
                 ("Drama Club", "Everyone plays a part. Yours is the villain."), ("Library Committee", "Shh. Then they hit you."),
                 ("Card Game Club", "They have a deck for this."), ("Band Practice", "Loud enough to knock you down.")],
         "elite": [("The Rival Class", "Elite: the class next door wants the trophy."), ("The Hall Monitors", "Elite: no running in the corridors."),
                   ("The Exchange Students", "Elite: champions of a sister school.")],
         "healer": ["Nurse's Office", "Rooftop Garden", "Tea Ceremony Room"], "shop": ["School Store", "Festival Stalls", "Vending Machines"],
         "item": ["Workshop Class", "Hangar Bay"], "power": ["Shrine Behind the Gym", "Old Cherry Tree"],
         "treasure": ["Lost and Found", "Locker Hoard"], "relic": ["Trophy Cabinet", "Founder's Statue"], "upgrade": ["Training Dojo"],
         "removal": ["Clean-Up Duty"], "gold": ["Ticket Booth"]}},
    {"id": "beyond:adv_moonward_pilgrimage", "pack": "beyond", "region": "The Moonward Isles", "difficulty": 3, "walk": 17,
     "name": "Pilgrimage of the Moonward Isles",
     "description": "Walk the hundred shrines from the fishing villages to the moon temple. Ronin, fox spirits and a master swordsman wait on the way.",
     "art": {"motif": "moon", "hue": 210}, "unlock": {"adventures_won": 2},
     "bosses": [("beyond:champ_tomoe", "Tomoe at the Bridge", "Mid-boss: she has won a hundred duels on this bridge."),
                ("beyond:champ_tsubaki", "Tsubaki of the Foxfire", "Mid-boss: a fox spirit who burns the pilgrims' lanterns."),
                ("beyond:champ_hayato", "Hayato Kirisame", "Boss: the master of the moon temple tests every pilgrim with his own blade.")],
     "secret": ({"wins": 5}, "beyond:champ_kenzo", "The Gardener Who Prunes", "Secret boss: in the temple garden an old man cuts away everything you do not need.", "base:secret_thorn_regent"),
     "names": {
         "enc": [("Fishing Village", "The fishers are armed with harpoons."), ("Bamboo Grove", "Ninja in the swaying stalks."),
                 ("Paper Lantern Road", "The lanterns lead to an ambush."), ("Ronin Camp", "Swords for hire, no lord."),
                 ("Tea House Brawl", "Someone spilled the tea."), ("Mountain Pass", "Monks who guard the way."),
                 ("Festival of Kites", "The kites have blades on their strings."), ("Ink Painters", "What they paint comes to life.")],
         "elite": [("The Ten Ronin", "Elite: ten swords, no master."), ("The Oni Drummers", "Elite: their drums shake the mountain."),
                   ("The Wind Monks", "Elite: they fight like the gale.")],
         "healer": ["Hot Spring", "Moss Garden", "Rest House"], "shop": ["Village Market", "Travelling Merchant", "Temple Stall"],
         "item": ["Swordsmith", "Armour Maker"], "power": ["Moon Shrine", "Fox Shrine"],
         "treasure": ["Sunken Offering", "Bandit Cache"], "relic": ["Ancestor Shrine", "Temple Treasury"], "upgrade": ["Sword Master"],
         "removal": ["Stone Garden"], "gold": ["Pilgrim's Toll"]}},
    {"id": "beyond:adv_starfall_crash", "pack": "beyond", "region": "The Starfall", "difficulty": 4, "walk": 18,
     "name": "The Starfall Crash Site",
     "description": "Something fell from the sky and the hive woke up. Cross the glass crater through drones and brood gardens to the mind at its heart.",
     "art": {"motif": "star", "hue": 160}, "unlock": {"adventures_won": 3},
     "bosses": [("beyond:champ_seskra", "Seskra the Seeder", "Mid-boss: she plants her brood in everything that falls."),
                ("beyond:champ_vrell", "Vrell of the Hive", "Mid-boss: the hive's queen of drones."),
                ("beyond:champ_quorra", "Quorra-Vel", "Boss: the mind at the heart of the crash, and the ship that carries it.")],
     "secret": ({"elites": 2}, "beyond:champ_aunee", "Aunee Ascended", "Secret boss: deep in the wreck something has finished ascending.", "base:secret_hollow_crown"),
     "names": {
         "enc": [("Debris Field", "The wreckage is still moving."), ("Drone Swarm", "Hundreds of small eyes."),
                 ("Spore Pits", "Do not breathe."), ("Glass Dunes", "Things hide under the glass."), ("Gene Vats", "Not everything in the vats is asleep."),
                 ("Listening Post", "They heard you land."), ("Brood Garden", "The gardeners are hungry."), ("Gravity Well", "Everything falls toward them.")],
         "elite": [("The Hive Guard", "Elite: drones bred to fight."), ("The Star Choir", "Elite: they sing in light."),
                   ("The Prime Specimens", "Elite: the hive's finest work.")],
         "healer": ["Medical Pod", "Coolant Pool", "Quiet Crater"], "shop": ["Scavenger Trader", "Salvage Market", "Wreck Merchant"],
         "item": ["Fabricator", "Armour Printer"], "power": ["Star Shard", "Alien Obelisk"],
         "treasure": ["Cargo Pod", "Escape Capsule"], "relic": ["Artifact Vault", "Ship's Core"], "upgrade": ["Gene Lab"],
         "removal": ["Airlock"], "gold": ["Salvage Claim"]}},
    {"id": "beyond:adv_ashfall_last_train", "pack": "beyond", "region": "The Ashfall Frontier", "difficulty": 5, "walk": 20,
     "name": "The Last Train Through Ashfall",
     "description": "The last train west carries the frontier's gold, and every outlaw in Ashfall wants it. Ride it to the end of the line.",
     "art": {"motif": "flame", "hue": 30}, "unlock": {"adventures_won": 3},
     "bosses": [("beyond:champ_grady", "Grady Burke", "Mid-boss: a demolition man who blows the bridges ahead of the train."),
                ("beyond:champ_odessa", "Odessa Wick", "Mid-boss: a snake-oil seller with a sting in every bottle."),
                ("beyond:champ_silas", "Silas Crowe", "Boss: the fastest gun in Ashfall waits at the end of the line.")],
     "secret": ({"gold": 120}, "beyond:champ_jed", "Jed's Mother Lode", "Secret boss: a prospector guards the richest claim in the west.", "base:secret_ember_court"),
     "names": {
         "enc": [("Station Robbers", "They boarded at the water stop."), ("Rattlesnake Gulch", "The snakes are not the worst of it."),
                 ("Dust Storm Riders", "Bandits out of the ash."), ("Mining Camp", "Miners guard their claims with dynamite."),
                 ("Cattle Drive", "A stampede on the tracks."), ("Saloon Brawl", "Chairs, bottles, and one piano."),
                 ("Ghost Town", "Somebody still lives here."), ("Bounty Board", "Your face is on it."), ("Coal Car Fight", "Hot work.")],
         "elite": [("The Bounty Posse", "Elite: hunters who never miss a payday."), ("The Iron Horse Gang", "Elite: they ride the rails."),
                   ("The Prison Wagon", "Elite: the worst outlaws, in chains, for now.")],
         "healer": ["Doctor's Car", "Water Stop", "Campfire Beans"], "shop": ["General Store", "Snake Oil Wagon", "Dining Car"],
         "item": ["Gunsmith", "Saddle Maker"], "power": ["Lucky Horseshoe", "Medicine Wheel"],
         "treasure": ["Strongbox", "Buried Gold"], "relic": ["Sheriff's Office", "Old Mission"], "upgrade": ["Shooting Range"],
         "removal": ["Boot Hill"], "gold": ["Payroll Car"]}},
    {"id": "beyond:adv_gaslit_masquerade", "pack": "beyond", "region": "The Gaslit Veil", "difficulty": 6, "walk": 21,
     "name": "The Gaslit Masquerade",
     "description": "An invitation to a masked ball at Ashgrave House. The guests are not all alive, and the hostess means to keep you for the last dance.",
     "art": {"motif": "mask", "hue": 280}, "unlock": {"adventures_won": 4},
     "bosses": [("beyond:champ_pike", "Dr. Ignatius Pike", "Mid-boss: the house physician stitches his guests back together."),
                ("beyond:champ_linnet", "Linnet Hargreave", "Mid-boss: the doll-maker gives every guest a present."),
                ("beyond:champ_ottilie", "Madame Ottilie", "Mid-boss: the medium calls the house's old guests to the table."),
                ("beyond:champ_morwen", "Morwen Ashgrave", "Boss: the hostess has waited a hundred years for a partner.")],
     "secret": ({"powers": 8}, "beyond:champ_grimwald", "Grimwald's Vigil", "Secret boss: the old gravekeeper never lets the dead leave.", "base:secret_hollow_crown"),
     "names": {
         "enc": [("Fog-Bound Street", "Lamplighters with knives."), ("Carriage Ride", "The coachman has no face."),
                 ("Grand Staircase", "Portraits that follow you."), ("Ballroom Floor", "The dancers do not stop."),
                 ("Servants' Passage", "The servants are hungry."), ("Conservatory", "The plants eat flies, and more."),
                 ("Wine Cellar", "Something has been at the wine."), ("Library Wing", "Books that whisper back."),
                 ("Crypt Door", "The family is home.")],
         "elite": [("The Masked Guests", "Elite: guests who forgot they were dead."), ("The Night Watch", "Elite: the house's own constables."),
                   ("The Crimson Court", "Elite: the hostess's oldest friends."), ("The Witch Finders", "Elite: hunters, here for the wrong guest.")],
         "healer": ["Quiet Parlour", "Chapel", "Kitchen Fire"], "shop": ["Pawnshop", "Curio Seller", "Apothecary"],
         "item": ["Silversmith", "Tailor"], "power": ["Seance Table", "Haunted Mirror"],
         "treasure": ["Hidden Safe", "Jewellery Box"], "relic": ["Family Vault", "Reliquary Chapel"], "upgrade": ["Fencing Master"],
         "removal": ["Fireplace"], "gold": ["Card Table"]}},
    {"id": "beyond:adv_necropolis_descent", "pack": "beyond", "region": "The Gilded Necropolis", "difficulty": 7, "walk": 23,
     "name": "Into the Gilded Necropolis",
     "description": "Below the dunes lies a city of gold tombs. Descend through its halls of scarabs, sphinxes and sleeping queens to the vizier who rules them.",
     "art": {"motif": "sun", "hue": 45}, "unlock": {"adventures_won": 5},
     "bosses": [("beyond:champ_takharu", "Takharu of the Scarabs", "Mid-boss: the scarab priest whose swarm never ends."),
                ("beyond:champ_ourin", "Ourin the Timekeeper", "Mid-boss: he turns the sandglass, and your turn runs out."),
                ("beyond:champ_nefrekka", "Queen Nefrekka", "Mid-boss: a queen who refuses to die."),
                ("beyond:champ_teremun", "Vizier Teremun", "Boss: the vizier taxes every soul that enters the city.")],
     "secret": ({"flawless": 2}, "beyond:champ_hekau", "The Riddle of Hekau", "Secret boss: answer the sphinx's riddle, or join the tomb.", "base:secret_glass_choir"),
     "names": {
         "enc": [("Sand Gate", "Jackal priests at the door."), ("Hall of Scarabs", "The floor is moving."),
                 ("Embalming Room", "The work is not finished."), ("Obelisk Field", "The stones are watching."),
                 ("Tomb Robbers' Camp", "Robbers who stayed too long."), ("Sun Barge", "The rowers never rest."),
                 ("Water Clock Hall", "Time is running out."), ("Sphinx Court", "Answer quickly."), ("Burial Chamber", "Someone is awake.")],
         "elite": [("The Tomb Guard", "Elite: soldiers in gold masks."), ("The Mummified Bulls", "Elite: sacred beasts, unwrapped."),
                   ("The Sand Sorceresses", "Elite: they call the storm."), ("The Falcon Wardens", "Elite: they see from above.")],
         "healer": ["Oasis", "Sacred Pool", "Shaded Courtyard"], "shop": ["Bazaar", "Caravan Trader", "Scribe's Stall"],
         "item": ["Goldsmith", "Amulet Maker"], "power": ["Sun Altar", "Hall of Gods"],
         "treasure": ["Gold Hoard", "Canopic Cache"], "relic": ["Royal Tomb", "Hidden Treasury"], "upgrade": ["Temple School"],
         "removal": ["Sand Pit"], "gold": ["Offering Bowls"]}},
    {"id": "expansion1:adv_uncharted_marches", "pack": "expansion1", "region": "Varrow Marches", "difficulty": 5, "walk": 20,
     "name": "The Uncharted Marches",
     "description": "Beyond the nine regions lie the marches no map has finished. Gamblers, glassmakers and a winter that sings wait on the road to the edge.",
     "art": {"motif": "spiral", "hue": 120}, "unlock": {"adventures_won": 3},
     "bosses": [("expansion1:champ_corisande", "Corisande Pike", "Mid-boss: she bets on every fight, and she cheats."),
                ("expansion1:champ_dorrit", "Dorrit Glasswright", "Mid-boss: every piece of glass she makes is a mirror of you."),
                ("expansion1:champ_wenna", "Wenna Hushfoot", "Boss: the hush of the last winter, and the wyrm that sleeps in it.")],
     "secret": ({"wins": 7}, "expansion1:champ_almer", "Almer of the Turning Wheel", "Secret boss: he turns the seasons, and the wheel turns against you.", "base:secret_old_tide"),
     "names": {
         "enc": [("Border Stones", "Someone moved them."), ("Masked Fair", "Everyone is in costume."), ("Clay Pits", "Golems in the making."),
                 ("Windmill Hill", "The sails cut."), ("Orchard Raid", "Hounds in the apple trees."), ("Riverboat Gamble", "The dice are loaded."),
                 ("Hedge Witches", "Charms for sale, curses for free."), ("Glassworks", "Hot glass and cold hearts.")],
         "elite": [("The Kitted Veterans", "Elite: soldiers who carry everything."), ("The High Rollers", "Elite: they play for your life."),
                   ("The Looking-Glass Lancers", "Elite: knights from the other side of the mirror.")],
         "healer": ["Way Inn", "Herb Garden", "Mill Pond"], "shop": ["Pedlar's Fair", "Border Market", "Wagon Shop"],
         "item": ["Village Smith", "Tinker's Wagon"], "power": ["Standing Stone", "Wishing Tree"],
         "treasure": ["Smuggler's Stash", "Old Cellar"], "relic": ["Border Chapel", "Map-Maker's Hut"], "upgrade": ["Drill Field"],
         "removal": ["River Ford"], "gold": ["Toll House"]}},
    {"id": "astra_elight:adv_dawn_crusade", "pack": "astra_elight", "region": "Order of the Eternal Light", "difficulty": 6, "walk": 21,
     "name": "The Dawn Crusade",
     "description": "The Order of the Eternal Light marches to cleanse the land, and you stand in its way. Break its lines, its saints and the Lightbringer himself.",
     "art": {"motif": "sun", "hue": 50}, "unlock": {"adventures_won": 4},
     "bosses": [("astra_elight:champ_halvard", "Halvard the Hammer", "Mid-boss: the Order's champion, first into every breach."),
                ("astra_elight:champ_mirabel", "Sister Mirabel", "Mid-boss: she heals the Order as fast as you hurt it."),
                ("astra_elight:champ_celestine", "Mother Celestine", "Mid-boss: the abbess of the high cathedral."),
                ("astra_elight:champ_elight_aurelian", "Aurelian the Lightbringer", "Boss: the Order's heart and its brightest flame.")],
     "secret": ({"elites": 3}, "astra_elight:champ_seraphine", "Seraphine Unveiled", "Secret boss: the Order's hidden saint opens her eyes.", "base:secret_hollow_crown"),
     "names": {
         "enc": [("Pilgrim Road", "Pilgrims who carry swords."), ("Village Purge", "The Order is cleansing a village."),
                 ("Shrine of Oils", "Acolytes guard the holy oil."), ("Militia Camp", "Farmers sworn to the Light."),
                 ("Bell Tower", "The bells call the faithful."), ("Almonry Gate", "Charity, at sword point."),
                 ("Chorister Hall", "Their hymn burns."), ("Siege Lines", "Veterans of a hundred sieges.")],
         "elite": [("The Paladins of the Aegis", "Elite: shields that do not break."), ("The Unbroken Line", "Elite: they hold."),
                   ("The Inquisitors", "Elite: they ask one question.")],
         "healer": ["Field Hospice", "Holy Well", "Sanctuary"], "shop": ["Pilgrim Market", "Relic Sellers", "Quartermaster"],
         "item": ["Order Armoury", "Blessed Forge"], "power": ["Shrine of Dawn", "Votive Candles"],
         "treasure": ["Tithe Chest", "Crusader's Spoils"], "relic": ["Reliquary of Saints", "Cathedral Treasury"], "upgrade": ["Training Yard"],
         "removal": ["Penitent's Fire"], "gold": ["Collection Plate"]}},
    {"id": "astra_torment:adv_thorned_throne", "pack": "astra_torment", "region": "Reign of Torment", "difficulty": 8, "walk": 26,
     "nightmare": True, "deck_line": 0.9, "healer_amount": 12,  # Torment cards hit harder than the curve says (sims: 42 of 145 max-star wins at 1.0)
     "name": "Nightmare: The Thorned Throne",
     "description": "Malachar's kingdom of torment, at full strength. Every enemy is stronger, and the king's court bleeds the road from the first gate to the throne.",
     "art": {"motif": "skull", "hue": 340}, "unlock": {"adventures_won": 6},
     # Casimir and Grizelda beat 50 of 145 max-star bots as early mid-bosses (sims 2026-12-06): Brask opens, Grizelda last.
     "bosses": [("astra_torment:champ_brask", "Brask the Warden", "Mid-boss: the king's jailer holds the outer gate."),
                ("astra_torment:champ_ysgarde", "Ysgarde the Headsman", "Mid-boss: the executioner waits at the inner gate."),
                ("astra_torment:champ_grizelda", "Grizelda of the Cauldron", "Mid-boss: the king's witch stirs the pot."),
                ("astra_torment:champ_torment_king", "Malachar, King of Torment", "Boss: the king on the thorned throne.")],
     "secret": ({"powers": 10}, "astra_torment:champ_sorrowyn", "Lady Sorrowyn's Grief", "Secret boss: the queen of tears has outlived every king.", "base:secret_old_tide"),
     "names": {
         "enc": [("Thorn Gate", "Guards crowned in thorns."), ("Weeping Village", "Everyone here is crying."), ("Cell Block", "The torturers are bored."),
                 ("Circus of Chains", "The ringmaster cracks his whip."), ("Crow Field", "The crows remember you."),
                 ("Tear Market", "Grief is sold by the jar."), ("Hound Kennels", "The grief hounds smell you."),
                 ("Coven Hut", "Three witches, one cauldron."), ("Inquisition Hall", "Confess."), ("Executioner's Yard", "Next.")],
         "elite": [("The Torment Punishers", "Elite: the king's own enforcers."), ("The Coven Matrons", "Elite: old witches, older curses."),
                   ("The Vengeful Knights", "Elite: knights who swore revenge on the living."), ("The Hooded Brutes", "Elite: big, quiet and cruel.")],
         "healer": ["Hidden Chapel", "Healer in Hiding", "Abandoned Mill", "Old Cellar"], "shop": ["Black Market", "Traitor's Stall", "Smuggler's Tunnel"],
         "item": ["Rebel Forge", "Stolen Armoury"], "power": ["Shrine of Defiance", "Broken Idol"],
         "treasure": ["Royal Tithe", "Torturer's Hoard"], "relic": ["Tomb of the Old King", "Crown Vault"], "upgrade": ["Rebel Camp"],
         "removal": ["Oubliette"], "gold": ["Tax Wagon"]}},
    {"id": "astra_rev:adv_end_of_days", "pack": "astra_rev", "region": "The Final Revelation", "difficulty": 10, "walk": 28,
     "nightmare": True,
     "name": "Nightmare: The End of Days",
     "description": "The stars are going out one by one. Walk the last road through the ash and the void to Eternus, who waits to end the world.",
     "art": {"motif": "moon", "hue": 260}, "unlock": {"adventures_won": 7},
     "bosses": [("astra_rev:champ_vaeth", "Vaeth of the Void", "Mid-boss: the void monk who unmakes what he touches."),
                ("astra_rev:champ_thessilune", "Thessilune the Upturned", "Mid-boss: she turns the sky upside down."),
                ("astra_rev:champ_azrakel", "Azrakel the Herald", "Mid-boss: the herald of the last day."),
                ("astra_rev:champ_morvath", "Morvath the Patient", "Mid-boss: he has waited since the first star for this."),
                ("astra_rev:champ_rev_eternus", "Eternus", "Boss: the one who was before the stars, and will be after.")],
     "secret": ({"flawless": 3}, "astra_rev:champ_ilyth", "Ilyth, the Last Seed", "Secret boss: the seed of a new world, and its fiercest guard.", "base:secret_ember_court"),
     "names": {
         "enc": [("Ash Plain", "Nothing grows here now."), ("Nebula Nursery", "Larvae of dying stars."), ("Hourglass Ruins", "Sand that runs upward."),
                 ("Void Monastery", "Monks who pray to nothing."), ("Comet Trail", "Hatchlings of fire."), ("Urn Fields", "Every urn holds a world."),
                 ("Pillar Road", "Colossi hold up the sky."), ("Mirror Lake", "Knights in the reflection."), ("Last Light", "The final dawn, guarded."),
                 ("Doomsayers' Camp", "They were right.")],
         "elite": [("The Revelation Crusaders", "Elite: they march for the end."), ("The Ageless Watchers", "Elite: they have seen every ending."),
                   ("The Sky Anchors", "Elite: they hold the falling sky."), ("The Endtimes Titans", "Elite: giants of the last day.")],
         "healer": ["Last Spring", "Star Shelter", "Ember Hearth", "Quiet Void"], "shop": ["End-Times Bazaar", "Wandering Seer", "Ash Trader"],
         "item": ["Starforge", "Void Smith"], "power": ["Falling Star", "Altar of Endings"],
         "treasure": ["Fallen Star Core", "Prophet's Cache"], "relic": ["Vault of Ages", "Temple of the First Star"], "upgrade": ["Seer's Tower"],
         "removal": ["Void Rift"], "gold": ["Ash Offering"]}},
]
# Second-wave Worlds Beyond sets keep their rows with the rest of each set (tools/worlds2/).
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from worlds2 import build as _worlds2  # noqa: E402
ENEMY_SKIP |= {cid for skip in _worlds2.set_field("enemy_skip") for cid in skip}
for _adv in _worlds2.set_field("adventure"):
    BOSS_POWERS[_adv["id"]] = _adv["boss_power"]
    ADVENTURES.append({key: v for key, v in _adv.items() if key != "boss_power"})
# New Worlds Beyond sets of the 63 new champions keep their rows with their kits (tools/champions63/*_set_extras.py).
import champions63  # noqa: E402
for _skip in champions63.set_rows("enemy_skip"):   # cards a set keeps out of its enemy lists (they need the champion)
    ENEMY_SKIP |= set(_skip)
for _adv in champions63.set_rows("adventures"):
    BOSS_POWERS[_adv["id"]] = _adv["boss_power"]
    ADVENTURES.append({_k: _v for _k, _v in _adv.items() if _k != "boss_power"})


class Lists:
    """Archetype enemy lists from champions' starter decks, under the enemy deck line."""

    def __init__(self):
        self.db = card_curve.Db()
        self.sc = card_curve.Scorer(self.db)
        self.line = DECK_LINE  # make() sets the adventure's own "deck_line" when it has one

    def ratio(self, cid):
        return card_curve.card_ratio(self.db, self.sc, cid)

    def archetype(self, champ_id):
        ch = self.db.champions[champ_id]
        deck = self.db.decks[ch["starter_deck"]]["cards"]
        out = []
        for cid, n in deck.items():
            c = self.db.cards.get(cid)
            if c is None or c.get("champion") or c.get("token") or c.get("champion_spell_of") or cid in self.db.champion_cards:
                continue
            if cid in ENEMY_SKIP:
                continue
            out += [cid] * min(3, int(n))
        # Strongest cards go first until the list fits the size and the line.
        # Below LIST_MIN only while the list is still over the line (strong decks such as Eternus's).
        while len(out) > LIST_MAX or (len(out) > (LIST_MIN if self.check(out) <= card_curve.ENEMY_DECK_MAX else 12)
                                      and self.check(out) > self.line):
            top = max(out, key=lambda c: (self.ratio(c), c))
            out.remove(top)
        if self.check(out) > self.line or len(out) < 12:
            out = self._top_up(champ_id, out)
        out.sort()
        assert len(out) >= 12, "archetype list too small for " + champ_id
        return out

    def _top_up(self, champ_id, out):
        """A deck of only strong cards (Eternus) borrows the weakest cards of its own pack's other starter decks."""
        pack = champ_id.split(":")[0]
        pool = set()
        for ch in self.db.champions.values():
            if ch["id"].split(":")[0] != pack or ch["id"] == champ_id:
                continue
            for cid in self.db.decks.get(ch.get("starter_deck", ""), {}).get("cards", {}):
                c = self.db.cards.get(cid)
                if c and not (c.get("champion") or c.get("token") or c.get("champion_spell_of")
                              or cid in self.db.champion_cards):
                    pool.add(cid)
        for cid in sorted(pool, key=lambda c: (self.ratio(c), c)):
            if len(out) >= LIST_MAX or (self.check(out) <= self.line and len(out) >= 12):
                break
            out += [cid] * min(2, LIST_MAX - len(out))
        return out

    def champion_card(self, champ_id):
        return self.db.champions[champ_id]["card"]

    def check(self, ids):
        return card_curve.deck_ratio(self.db, self.sc, ids)


def nexus_for(d, nightmare):
    enc = min(12, 5 + d) if not nightmare else min(12, 4 + d // 2 + 3)
    final = min(20, 10 + int(1.5 * d)) if not nightmare else 20
    return enc, final


class PackBuilder(AL.Builder):
    """Reuses the stop builder of tools/adventure_length.py with the adventure's own names."""

    def __init__(self, spec, events, lists):
        self.adv = {"nodes": [], "difficulty": spec["difficulty"], "healer_amount": 8, "id": spec["id"]}
        self.t = dict(spec["names"])
        for k, v in AL.GENERIC.items():
            self.t.setdefault(k, v)
        self.events = list(events)
        self.used_names = set()
        self.count = {}
        self.difficulty = spec["difficulty"]
        self.nightmare = spec.get("nightmare", False)
        self.lists = lists
        boss_champs = {b[0] for b in spec["bosses"]} | {spec["secret"][1]}
        region_champs = sorted(c for c, ch in lists.db.champions.items()
                               if c.startswith(spec["pack"] + ":") and (ch.get("region") == spec["region"] or spec["pack"] != "beyond"))
        foes = [c for c in region_champs if c not in boss_champs]
        if len(foes) < 3:
            # Small packs (Astralab: six champions, five of them bosses): battles rotate through the mid-bosses'
            # lists too, so the road is not one deck from start to end.
            final_champ = spec["bosses"][-1][0]
            foes = sorted(set(foes) | {c for c in region_champs if c != final_champ})
        self.foes = foes
        self.enc_nexus, self.final_nexus = nexus_for(spec["difficulty"], self.nightmare)
        self.elite_powers = list(AL.ELITE_POWERS)
        self.boss_powers = list(AL.MINIBOSS_POWERS)

    def enemy_list(self, kind):
        champ = self.foes[self._next("foe") % len(self.foes)]
        return champ, self.lists.archetype(champ)

    def battle(self, nid, kind, progress, first=False):
        late = 1 if progress >= 0.5 else 0
        _, cards = self.enemy_list(kind)
        if kind == "elite":
            name, desc = self._name("elite")
            enemy = {"cards": cards, "nexus": self.enc_nexus + 1 + late, "personality": "midrange",
                     "powers": [self.elite_powers[self._next("elite_power") % len(self.elite_powers)]]}
            reward = {"gold": 25, "choose": "relic" if self._next("elite_reward") % 3 == 2 else "power"}
        else:
            name, desc = self._name("enc")
            nexus = self.enc_nexus - (3 if first else 0) + late
            enemy = {"cards": cards, "nexus": max(6, nexus), "personality": "midrange", "powers": []}
            reward = {"gold": 10 if first else (15 if self.difficulty < 5 else 20),
                      "choose": "item" if self._next("enc_reward") % 4 == 3 else "card"}
        return {"id": nid, "type": kind, "name": name, "description": desc, "enemy": enemy, "reward": reward}

    def pack_boss(self, nid, boss, final, power_id):
        champ, name, desc = boss
        cards = self.lists.archetype(champ) + [self.lists.champion_card(champ)] * 2
        cards.sort()
        mid_i = self._next("mid")
        if final:
            nexus = self.final_nexus
            reward = {"gold": 60, "choose": "relic"}
            powers = [power_id]
        else:
            nexus = min(self.final_nexus - 2, self.enc_nexus + 3 + mid_i)
            reward = {"gold": 30, "choose": "item", "target": "champion", "then": {"choose": "power"}}
            powers = [self.boss_powers[mid_i % len(self.boss_powers)]]
            desc = desc + " Beat it for a champion item and a power."
        return {"id": nid, "type": "boss", "name": name, "description": desc,
                "enemy": {"cards": cards, "nexus": nexus, "powers": powers, "personality": "boss"}, "reward": reward}


def template_adventure():
    with open(BASE / "adventures.json", encoding="utf-8") as fh:
        return {a["id"]: a for a in json.load(fh)["adventures"]}["base:adv_frostmere"]


def traders():
    with open(BASE / "stops.json", encoding="utf-8") as fh:
        return [s for s in json.load(fh)["stops"] if s.get("kind") == "trader"]


def set_cards(lists, spec):
    """General cards of the set (from its champions' starter decks), offered as rewards next to the base pool."""
    out = []
    for c, ch in sorted(lists.db.champions.items()):
        if not c.startswith(spec["pack"] + ":") or (spec["pack"] == "beyond" and ch.get("region") != spec["region"]):
            continue
        for cid in lists.db.decks[ch["starter_deck"]]["cards"]:
            card = lists.db.cards.get(cid)
            if cid.startswith(spec["pack"] + ":") and card and not card.get("champion") and not card.get("token") \
                    and not card.get("champion_spell_of") and cid not in lists.db.champion_cards and cid not in out:
                out.append(cid)
    return out


def build(spec, lists, events, trader):
    b = PackBuilder(spec, events, lists)
    d = spec["difficulty"]
    mids = len(spec["bosses"]) - 1
    layout = []
    layout.append([{"id": "boon0", "type": "power", "name": "Starting Boon",
                    "description": "Every journey starts with a gift: choose one of three powers.", "reward": {"choose": "power"}}])
    layout.append([b.battle("a1", "encounter", 0, first=True), b.battle("a2", "encounter", 0, first=True)])
    layout.append([{"id": "ally0", "type": "champion", "name": "Sworn Ally",
                    "description": "A champion joins you after your first battle. Their two support cards arrive with an item each.",
                    "reward": {"choose": "champion", "support_items": 1}}])
    cols = AL.columns_for(spec["walk"] - 4, mids)
    stop_lanes = 3 if d >= 5 else 2
    boss_i = 0
    used_trader = False
    for ci, kind in enumerate(cols):
        progress = ci / max(1, len(cols) - 1)
        col = []
        if kind == "B":
            bi = sum(1 for k in cols[:ci] if k == "B")
            col.append(b.battle("p%d_0" % ci, "encounter", progress))
            col.append(b.battle("p%d_1" % ci, "elite" if bi % 2 == 1 else "encounter", progress))
        elif kind == "BOSS":
            col.append(b.pack_boss("p%d_boss" % ci, spec["bosses"][boss_i], False, None))
            boss_i += 1
        elif kind == "R":
            other = ["shop", "power", "treasure", "event"][b._next("rest") % 4]
            col.append(b.stop("p%d_0" % ci, "healer", late=True))
            col.append(b.stop("p%d_1" % ci, other))
        else:
            kinds = b.stop_kinds(stop_lanes)
            if not used_trader and ci >= 2:
                kinds[-1] = "trader"
                used_trader = True
            for li, k in enumerate(kinds):
                if k == "trader":
                    col.append({"id": "wf_trader", "type": "trader", "name": trader["name"], "trader": trader["id"],
                                "description": trader["description"]})
                else:
                    col.append(b.stop("p%d_%d" % (ci, li), k))
        layout.append(col)
    layout.append([b.pack_boss("final", spec["bosses"][-1], True, BOSS_POWERS[spec["id"]]["id"])])
    for x, col in enumerate(layout):
        for li, n in enumerate(col):
            n["x"] = x
            n["y"] = 1 if len(col) == 1 else (li * 2 if len(col) == 2 else li)
            n["next"] = []
    AL.link_columns(layout)
    nodes = [n for col in layout for n in col]
    # Every route has a champion item stop and a mid-boss; check the first.
    assert any(n["type"] == "item" for n in nodes), spec["id"] + " has no champion item stop"
    add_secret(spec, nodes, lists, b)
    return nodes, b


def add_secret(spec, nodes, lists, b):
    """A hidden trail off the stops before the final approach, and a secret boss beside the final boss."""
    cond, champ, name, desc, pw = spec["secret"]
    final = [n for n in nodes if n["id"] == "final"][0]
    preds = [n for n in nodes if "final" in n["next"]]
    low = max(n["y"] for n in nodes) + 1
    elites = [n for n in nodes if n["type"] == "elite"]
    guard = copy.deepcopy(elites[-1]["enemy"])
    guard["nexus"] = int(guard["nexus"]) + 2
    guard["powers"] = guard.get("powers", []) + ["base:secret_trail_warden"]
    trail = {"id": "hidden_trail", "type": "elite", "name": "Hidden Trail", "x": min(n["x"] for n in preds), "y": low,
             "next": ["hidden_boss"], "secret": dict(cond), "enemy": guard,
             "reward": {"gold": 40, "choose": "power", "min_rarity": "epic"},
             "description": "A hidden path: it appeared because you met its condition. Its guard is tough; the boss behind it is tougher."}
    cards = sorted(lists.archetype(champ) + [lists.champion_card(champ)] * 2)
    boss = {"id": "hidden_boss", "type": "boss", "name": name, "x": final["x"], "y": low, "next": [],
            "secret": dict(cond, visited=["hidden_trail"]), "secret_boss": True,
            "enemy": {"cards": cards, "nexus": int(final["enemy"]["nexus"]) + 2, "powers": [pw], "personality": "boss"},
            "reward": {"gold": 110, "choose": "relic", "min_rarity": "epic", "then": {"choose": "power", "min_rarity": "legendary"}},
            "description": desc + " Beat it for an epic relic and a legendary power."}
    pred_ids = {p["id"] for p in preds}
    for p in nodes:
        if any(x in pred_ids for x in p["next"]):
            p["next"].append("hidden_trail")
    nodes += [trail, boss]


def rewards_for(d, nightmare):
    win = {"fragments": 15 + 5 * d, "gemstones": 15 * d + 15, "stardust": 25 * d + 25, "star_crystals": 2 if d >= 7 else 1}
    if nightmare:
        win["nova_crystals"] = 1
    return {"win": win, "loss": {"fragments": 2 + d // 2, "gemstones": 3 * d}}


def make(spec, lists, template, events, trader):
    lists.line = spec.get("deck_line", DECK_LINE)
    nodes, b = build(spec, lists, events, trader)
    d = spec["difficulty"]
    nightmare = spec.get("nightmare", False)
    adv = {"id": spec["id"], "name": spec["name"], "difficulty": d, "region": spec["region"], "description": spec["description"]}
    if nightmare:
        adv["nightmare"] = True
    adv["any_champion"] = True
    adv["champions"] = list(template["champions"])
    adv["start"] = {"nexus": 20, "gold": 0, "nodes": ["boon0"]}
    adv["healer_amount"] = spec.get("healer_amount", 8)
    # Run-time foes (PR 139, enemies thread) roll only from the adventure's own region, then its pack.
    adv["foes"] = "region"
    adv["prices"] = dict(template["prices"])
    adv["power_weights"] = dict(template["power_weights"])
    pools = copy.deepcopy(template["pools"])
    pools["cards"] = set_cards(lists, spec) + pools.get("cards", [])
    adv["pools"] = pools
    adv["unlock"] = spec["unlock"]
    if nightmare:
        adv["mutators"] = copy.deepcopy(NIGHTMARE_MUTATORS)
        adv["enemy_scaling"] = copy.deepcopy(NIGHTMARE_SCALING)
    adv["xp"] = {"per_win": 30 + 10 * d, "completion": 200 + 100 * d + (150 if nightmare else 0)}
    adv["rewards"] = rewards_for(d, nightmare)
    adv["art"] = spec["art"]
    adv["nodes"] = nodes
    return adv


def write(path, kind, entries):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps({"schema_version": 1, kind: entries}, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


def main():
    lists = Lists()
    template = template_adventure()
    events = AL.library_events()
    trs = traders()
    by_pack = {}
    for i, spec in enumerate(ADVENTURES):
        adv = make(spec, lists, template, events, trs[(i * 3 + 1) % len(trs)])
        by_pack.setdefault(spec["pack"], {"adventures": [], "powers": []})
        by_pack[spec["pack"]]["adventures"].append(adv)
        by_pack[spec["pack"]]["powers"].append(BOSS_POWERS[spec["id"]])
        worst = max(lists.check(n["enemy"]["cards"]) for n in adv["nodes"] if "cards" in n.get("enemy", {}))
        print("%-38s %2d stars, %2d stops on a walk, %2d on the map, worst enemy list %.3f" % (
            spec["id"], spec["difficulty"], AL.walk_length(adv), len(adv["nodes"]), worst))
    for pack, data in by_pack.items():
        write(PACKS / pack / "adventures" / "pack_adventures.json", "adventures", data["adventures"])
        write(PACKS / pack / "powers" / "pack_adventures.json", "powers", data["powers"])


def place_art(generated="/mnt/project-files/art/generated/backgrounds"):
    """--art: the painted pictures (tools/art/art_list/pack_adventures.csv, made with tools/art/openai_batch.py) go in
    as map tile art/adventures/<pack>--<adv>.jpg (1152x896) and screen background art/backgrounds/<pack>_<adv>.jpg
    (1536x1024), with a backgrounds.json entry naming the adventure (and the region for Worlds Beyond sets)."""
    from PIL import Image
    manifest_path = ROOT / "assets" / "backgrounds" / "backgrounds.json"
    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    for spec in ADVENTURES:
        pack, short = spec["id"].split(":")
        src = pathlib.Path(generated) / ("%s--%s.jpg" % (pack, short))
        if not src.exists():
            print("no picture yet:", src)
            continue
        im = Image.open(src).convert("RGB")
        im.resize((1536, 1024), Image.LANCZOS).save(ROOT / "art" / "backgrounds" / ("%s_%s.jpg" % (pack, short[4:])),
                                                    quality=82, optimize=True)
        w, h = im.size
        cw = int(h * 1152 / 896)
        tile = im.crop(((w - cw) // 2, 0, (w - cw) // 2 + cw, h)).resize((1152, 896), Image.LANCZOS)
        tile.save(ROOT / "art" / "adventures" / ("%s--%s.jpg" % (pack, short)), quality=82, optimize=True)
        bid = "%s_%s" % (pack, short[4:])
        entry = {"id": bid, "title": spec["name"], "artist": "Made for this game (OpenAI image model)", "year": "2026",
                 "license": "Original", "source_url": "", "prompt_csv": "tools/art/art_list/pack_adventures.csv",
                 "adventures": [spec["id"]]}
        if pack in ("beyond", "hellbreak", "forgotten", "voidwar"):
            entry["regions"] = [spec["region"]]
        manifest["backgrounds"] = [b for b in manifest["backgrounds"] if b["id"] != bid] + [entry]
    manifest_path.write_text(json.dumps(manifest, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


if __name__ == "__main__":
    if "--art" in sys.argv:
        place_art()
    else:
        main()
