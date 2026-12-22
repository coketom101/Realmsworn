"""Expeditions (22 Dec 2026, Thomas picked it from the list of six): champions you are not playing go out on missions
and come back later with loot and a story. Rules: src/progression/expeditions.gd, page: src/ui/expeditions_screen.gd.

Writes assets/expeditions/expeditions.json: the numbers, the twelve kinds of mission with their stories, the lines a
champion's playstyle and company add to a story, and the three keepsakes of every place of the world map.

    python tools/expeditions.py            write the file
    python tools/expeditions.py --check    exit 1 when the file differs from this script, or something is missing

A new place on the world map (assets/maps/world_maps.json) needs a KEEPSAKES row here and its three pictures
(tools/art/keepsake_art.py). In the texts {a} is the leader, {b} the companion, {place} the place. Names only, never
"he" or "she": every champion can go on every mission.
"""
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = "assets/expeditions/expeditions.json"

NUMBERS = {
    "offers": 5,             # missions on the board
    "board_hours": 12,       # a new board this often
    "hurry_hours": 3,        # every adventure you finish (won or lost) brings everyone this much nearer
    "slots": [0, 3, 12],     # expeditions out at once: one more at each of these counts of finished expeditions
    "min_champions": 3,      # unlocked champions before the first expedition
    "journal_max": 40,
    "first_trip": {"gemstones": 10},   # a champion's very first expedition
    "relic_percent": {"hard": 0, "good": 12, "great": 40},      # on missions that look for relics
    "keepsake_percent": {"hard": 10, "good": 40, "great": 100},
    "set_reward": {"gemstones": 60, "stardust": 90, "wild_fragments": 8},   # all three keepsakes of a place
    "loot_percent": {"hard": 50, "good": 100, "great": 150},
}

# hours away, loot (units, see "loot" of a kind), XP for each champion, the level a well-suited party has, most champions
LENGTHS = {
    "short": {"name": "Short", "hours": 2, "units": 6, "xp": 120, "level": 4, "size": 1},
    "medium": {"name": "Long", "hours": 6, "units": 14, "xp": 300, "level": 12, "size": 2},
    "long": {"name": "Far", "hours": 12, "units": 24, "xp": 550, "level": 20, "size": 3},
}

# different champions sent out so far -> what that pays once
MILESTONES = [
    [5, {"gemstones": 30}], [10, {"gemstones": 40, "stardust": 60}], [25, {"wild_fragments": 15, "gemstones": 60}],
    [50, {"star_crystals": 2, "gemstones": 80}], [100, {"nova_crystals": 1, "gemstones": 120}],
    [150, {"nova_crystals": 1, "wild_fragments": 30}], [200, {"nova_crystals": 2, "stardust": 200}],
    [287, {"nova_crystals": 3, "gemstones": 300}],
]

# Wishes: "style:<playstyle>" or "theme:<theme>" (src/content/champion_filters.gd). A mission asks for two of its
# kind's wishes and always likes someone from the place itself.
# loot: units of each currency per unit of the length ("fragments" = the travellers' own, shared out)
KINDS = {
    "scout": {
        "names": ["Scout the passes", "Draw a better map"],
        "wants": ["theme:evasion", "style:tempo", "style:aggro", "theme:swarm"],
        "loot": {"gemstones": 0.7, "stardust": 0.7, "fragments": 0.3},
        "hook": "The old map of {place} ends in a blank corner. Someone has to go and look.",
        "hard": ["{a} found the blank corner and spent a cold night in it. Half a map is still more than none.",
                 "Fog sat on {place} the whole way. {a} drew what could be seen, which was mostly fog."],
        "good": ["{a} walked every path twice and drew them once. The blank corner has a river in it.",
                 "{a} came back with mud to the knee and a map good enough to frame.",
                 "There was a pass nobody had written down. {a} has named it already and will not say what."],
        "great": ["{a} followed a goat over a ridge and found a valley no map has ever shown.",
                  "{a} drew the whole of {place} in three days. The mapmakers have asked for lessons."]},
    "hunt": {
        "names": ["Hunt the night beast", "Follow the big tracks"],
        "wants": ["theme:removal", "style:aggro", "style:control", "theme:growth"],
        "loot": {"gemstones": 1.0, "stardust": 0.5, "fragments": 0.2},
        "hook": "Something large walks around {place} at night, and it has stopped being shy.",
        "hard": ["{a} met the beast. The beast won on points, but it has moved to another valley.",
                 "It was larger than the tracks. {a} is fine. The cloak is not."],
        "good": ["Two nights of waiting, one short fight. {a} says the waiting was worse.",
                 "{a} drove it off before breakfast, and the farmers of {place} insisted on the breakfast.",
                 "The beast turned out to be guarding a hoard. {a} left it a little."],
        "great": ["{a} did not fight it at all. They share a fire now, and it carried the loot home.",
                  "One blow. {a} is trying not to talk about it, and failing."]},
    "ruin": {
        "names": ["Search a fallen hall", "Open the lower doors"],
        "wants": ["theme:engine", "style:combo", "theme:evasion", "style:ramp"],
        "loot": {"stardust": 0.9, "gemstones": 0.5, "fragments": 0.2}, "relic": True,
        "hook": "A wall came down near {place} and there are stairs behind it.",
        "hard": ["The third door closed again behind {a}. Getting out took longer than getting in.",
                 "Somebody had been there first. {a} brought back what they had dropped."],
        "good": ["{a} read the warnings, stepped over the wires, and filled a sack.",
                 "Four rooms of dust, one room of gold. {a} remembers only the last.",
                 "{a} says the statues moved. {a} also says they were very polite."],
        "great": ["{a} opened the last door, the one with no handle. Nobody has asked how.",
                  "Under the hall lay another hall. {a} was the first to stand in it for a thousand years."]},
    "guard": {
        "names": ["Guard the caravan", "See the wagons through"],
        "wants": ["theme:defence", "style:midrange", "style:control", "theme:growth"],
        "loot": {"stardust": 1.4, "gemstones": 0.3, "fragments": 0.2},
        "hook": "Nine wagons must cross {place}, and the last nine did not.",
        "hard": ["Seven of the nine arrived. {a} counts the two every night.",
                 "Bandits came twice. {a} stood both times, and is still finding splinters."],
        "good": ["All nine wagons, all nine drivers. {a} slept for a day.",
                 "The bandits saw who was walking at the front, and went home.",
                 "{a} guarded the wagons and won most of the drivers' coin at dice."],
        "great": ["The bandits asked {a} for work. There are eleven wagons now.",
                  "Not one scratch on one wheel. The merchants of {place} sing about {a}, badly."]},
    "rescue": {
        "names": ["Find the lost", "Bring them home"],
        "wants": ["theme:growth", "theme:defence", "style:midrange", "style:tempo"],
        "loot": {"wild_fragments": 0.4, "gemstones": 0.4, "stardust": 0.4},
        "hook": "Three pilgrims went into {place} and only their dog came out.",
        "hard": ["{a} found two of the three. The third had found an inn.",
                 "They were hard to find and harder to move. {a} carried one of them most of the way."],
        "good": ["The dog led, {a} followed. All three are home and arguing about whose fault it was.",
                 "{a} heard them singing to keep warm, and joined in before knocking.",
                 "Everyone home by dusk. The dog has decided to stay with {a}."],
        "great": ["{a} brought back three pilgrims, and four more nobody had known were missing.",
                  "The lost had founded a small village. {a} is an honorary citizen."]},
    "trade": {
        "names": ["Barter at the far market", "Sell the old silver"],
        "wants": ["style:combo", "style:tempo", "theme:engine", "style:midrange"],
        "loot": {"gemstones": 1.4, "stardust": 0.2, "fragments": 0.2},
        "hook": "The market at {place} opens for one night, and it buys things no one else will.",
        "hard": ["{a} was sold a map to the market while standing in it.",
                 "Prices were bad and the soup was worse. {a} came home with a little and a cough."],
        "good": ["{a} sold a cracked helmet as a rare bowl. The buyer has eaten from it since.",
                 "{a} walked away three times. The third time they ran after.",
                 "One night, forty stalls, no sleep. {a} made a fair profit."],
        "great": ["{a} traded a button up to a ruby in eleven steps, and has written them all down.",
                  "The market of {place} closed early. {a} had bought it."]},
    "study": {
        "names": ["Read the sealed library", "Copy the old songs"],
        "wants": ["theme:spells", "style:control", "theme:engine", "style:combo"],
        "loot": {"stardust": 0.6, "fragments": 0.6}, "xp_percent": 170,
        "hook": "There is a library in {place} that lends its books only to people it likes.",
        "hard": ["The library did not like {a}. It allowed one shelf, and watched.",
                 "{a} read for three days in a language that turned out to be a list of fines."],
        "good": ["{a} finished eleven books and is quoting all of them.",
                 "Somewhere in the ninth volume {a} stopped, went quiet, and began to take notes.",
                 "The librarian let {a} stay past closing. That has happened twice in history."],
        "great": ["The library has given {a} a key. It has never done that.",
                  "{a} found the missing last page folded inside another book, and read it aloud. Things changed."]},
    "tomb": {
        "names": ["Settle a restless tomb", "Sit with the dead"],
        "wants": ["theme:death", "theme:sacrifice", "style:control", "theme:removal"],
        "loot": {"stardust": 0.8, "gemstones": 0.6, "star": 1},
        "hook": "The dead of {place} have started knocking from the inside.",
        "hard": ["{a} asked them to stop. They asked {a} to leave. Both sides gave a little.",
                 "One of them followed {a} halfway home before it lost interest."],
        "good": ["They only wanted the door oiled. {a} did it, and was paid in old silver.",
                 "{a} listened to all of them, one after another, until the knocking stopped.",
                 "{a} read the names aloud. It had been a long time since anyone had."],
        "great": ["The dead of {place} got up, bowed to {a}, and lay down again for good.",
                  "{a} played cards with a king four centuries dead, and won his ring."]},
    "festival": {
        "names": ["Open the harvest feast", "Win the village games"],
        "wants": ["theme:swarm", "theme:growth", "style:aggro", "style:midrange"],
        "loot": {"gemstones": 0.6, "stardust": 0.6, "fragments": 0.4},
        "hook": "{place} holds its games this week, and the home side has asked for help.",
        "hard": ["{a} came ninth. There were nine.",
                 "{a} was beaten in the final by somebody's grandmother."],
        "good": ["{a} took the log race, the pie race and very nearly the horse race.",
                 "{a} danced until the band gave up, and was given the band's hat.",
                 "The feast lasted two days longer than planned. {a} is why."],
        "great": ["{a} won everything, then gave the prizes to the children of {place}.",
                  "They have named next year's games after {a}."]},
    "forge": {
        "names": ["Carry ore to the master", "Work a week at the forge"],
        "wants": ["theme:equipment", "style:ramp", "theme:defence", "style:midrange"],
        "loot": {"stardust": 1.0, "wild_fragments": 0.2, "gemstones": 0.3},
        "hook": "A master smith near {place} needs strong arms, and does not say please.",
        "hard": ["{a} was told, at length, how not to hold a hammer.",
                 "The ore was heavier than promised and the pay was lighter."],
        "good": ["{a} worked the bellows for a week and can still hear them.",
                 "The smith said \"not bad\". Those who know the smith fell silent.",
                 "{a} carried twelve loads up the mountain, and was paid for thirteen."],
        "great": ["The smith put {a}'s mark beside the master's own. That blade will outlive us all.",
                  "{a} fixed the great bellows with a boot and a spoon. The smith wept."]},
    "storm": {
        "names": ["Chase the wild storm", "Catch falling stars"],
        "wants": ["style:ramp", "theme:spells", "theme:growth", "style:combo"],
        "loot": {"stardust": 1.6, "fragments": 0.2},
        "hook": "A storm has hung over {place} for nine days, and it is raining stardust.",
        "hard": ["The storm moved whenever {a} did. It may have been doing it on purpose.",
                 "{a} was struck twice, and swears the second one apologised."],
        "good": ["{a} held out every pot in the village and filled most of them.",
                 "{a} climbed until the thunder was below, and swept the stars up with a broom.",
                 "At dawn the storm came down, drank from a puddle, and left. {a} had been patient."],
        "great": ["{a} rode it. There are witnesses.",
                  "The storm follows {a} about now, at a distance, like a cat."]},
    "lamp": {
        "names": ["Carry a lamp into the dark"],
        "wants": ["theme:defence", "theme:spells", "style:control", "theme:evasion"],
        "loot": {"gemstones": 0.7, "stardust": 0.9}, "dark": True,
        "hook": "The Dark holds {place}. One lamp, carried far enough in, would give the people there something to walk toward.",
        "hard": ["The Dark blew the lamp out four times. {a} lit it five. It was not enough, but someone saw it.",
                 "{a} got as far as the bridge, and stood there with the lamp until morning."],
        "good": ["{a} hung the lamp in the middle of {place}. It is still burning.",
                 "It leaned in close to look at the flame. {a} did not blink first.",
                 "One window lit up, then another. {a} walked home by them."],
        "great": ["By the third street people had come out with lamps of their own. {a} walked at the front.",
                  "{a} told the Dark a joke. It is hard to be afraid of something that has laughed."]},
}

# How a place is named inside a sentence, where that isn't its name on the map ("The ..." turns into "the ..." by itself).
SAY = {
    "iron_dominion": "the Iron Dominion", "crimson_reach": "the Crimson Reach", "varrow_marches": "the Varrow Marches",
    "neon_verge": "the Neon Verge", "forgotten_one": "the Forgotten One's land", "void_war": "the Void War's front",
    "eternal_light": "the lands of the Order", "reign_of_torment": "the lands of Torment", "final_revelation": "the last lands",
}

# A line from the leader's way of playing (playstyle), put after the outcome.
STYLES = {
    "aggro": ["{a} would like it known that it could have been done faster.", "There was a quiet way in. {a} did not take it.",
              "{a} has already asked what is next."],
    "midrange": ["{a} packed for every weather, and met all of them.", "Nothing about it was easy, says {a}, and nothing about it was hard.",
                 "{a} left {place} a little better than it was."],
    "control": ["{a} had a plan. Then {a} had the other plan.", "{a} waited for the right moment. It took two days to come.",
                "Nobody at {place} saw {a} arrive, and everybody noticed after."],
    "combo": ["It only worked because of the rope, the bell and the goose. {a} will explain.", "{a} drew a diagram of it on the table, in gravy.",
              "Luck, say some. {a} says arithmetic."],
    "tempo": ["{a} was gone before anyone could offer thanks.", "Half of it was timing. {a} says all of it was.",
              "{a} never stopped walking, not even to eat."],
    "ramp": ["It started slowly. With {a} it always does.", "By the last day nobody could have stopped {a}.",
             "{a} came back with twice the baggage and no complaints."],
}

# With company: one line about {a} and {b}.
DUOS = [
    "{a} and {b} did not speak for the first day, and have not stopped since.",
    "{b} snores. {a} mentions it often, and fondly.",
    "{a} and {b} have agreed on one version of the story. It has a dragon in it.",
    "{b} saved {a} once and {a} saved {b} twice. They are still counting.",
    "{a} lost a bet to {b} on the road, and has to wear the hat until spring.",
    "{b} cooked. {a} has asked to go alone next time, but was smiling.",
    "{a} taught {b} a song. {b} taught {a} when to stop singing it.",
    "They carried the same pack in turns, {a} by day and {b} by night.",
]

# A traveller from the place itself.
HOME = [
    "It was good to be home, says {a}, and good to leave again.",
    "{a} knew every door in {place}, and which ones to knock on.",
    "An old neighbour at {place} still calls {a} by a name we have promised not to repeat.",
]

FIRST = [
    "It was the first time {a} had gone out for us. It will not be the last.",
    "Nobody had asked {a} before. {a} had been waiting.",
]

# place -> three keepsakes: (key, name, what it is). They fill a shelf on the Keepsakes page.
KEEPSAKES = {
    "frostmere": [("bell", "Ice Bell", "It rings only when it snows."), ("skate", "Lone Skate", "Bone, very old. The other one is still out there."),
                  ("lantern", "Frozen Lantern", "The flame inside is ice, and warm.")],
    "starweald": [("lens", "Cracked Star Lens", "Through the crack you can see one star more."), ("chart", "Folded Sky", "A star chart that is never the same twice."),
                  ("inkwell", "Night Inkwell", "The ink is the colour of eleven o'clock.")],
    "cinderholt": [("hammer", "Thumb Hammer", "Made for very small swords."), ("ember", "Sleeping Ember", "It has been asleep since the first forge."),
                   ("tongs", "Grandmother's Tongs", "She held a dragon's nose with them once.")],
    "ashfall_keep": [("key", "Warden's Key", "It opens a door in the keep. Nobody has found the door."), ("crown", "Burnt Paper Crown", "Someone here once played at kings."),
                     ("raven", "Ash Raven", "Carved from a burnt beam. It faces the keep.")],
    "thornwild": [("acorn", "Stubborn Acorn", "It has refused to grow for forty years."), ("mask", "Bark Mask", "The woods don't recognise you in it."),
                  ("flute", "Thorn Flute", "Birds correct your playing.")],
    "iron_dominion": [("medal", "Medal for Nothing", "Awarded for standing very still."), ("whistle", "Parade Whistle", "Everyone within a mile stands up straight."),
                      ("soldier", "Tin Sergeant", "He has never lost a battle on any table.")],
    "gearhaven": [("mouse", "Clockwork Mouse", "Wind it up and it does your sums."), ("goggles", "Fogged Goggles", "They show yesterday."),
                  ("teapot", "Steam Teapot", "It whistles when someone lies.")],
    "the_rift": [("shard", "Shard of Elsewhere", "It reflects a room you have never been in."), ("shoe", "Falling Shoe", "Let go of it and it falls up."),
                 ("compass", "Doubtful Compass", "It points at you.")],
    "hollowfen": [("candle", "Bog Candle", "It burns under water."), ("spoon", "Witch's Spoon", "Everything tastes of Tuesday."),
                  ("toad", "Polite Toad", "Stuffed, we think.")],
    "crimson_reach": [("rose", "Glass Rose", "The thorns are real."), ("goblet", "Chipped Goblet", "It fills itself, a little, at midnight."),
                      ("fan", "Duellist's Fan", "Three small cuts in the silk, all from one evening.")],
    "saltspire": [("shell", "Gossiping Shell", "Hold it to your ear for news of other people."), ("bottle", "Ship in a Bottle", "The crew waves at noon."),
                  ("coin", "Drowned Coin", "Both sides are tails.")],
    "starfall": [("seed", "Meteor Seed", "It hums when the moon is up."), ("goo", "Friendly Slime", "It has learned to wave."),
                 ("antenna", "Bent Antenna", "It still picks up someone's birthday party.")],
    "moonward_isles": [("tea", "Moon Tea Bowl", "Mended with gold, twice."), ("lamp", "Paper Lantern", "It finds its own way home."),
                       ("fox", "Fox Charm", "It was facing the other way yesterday.")],
    "hikari_academy": [("badge", "Class Badge", "Class 2-B, best at being late."), ("lunch", "Perfect Lunch Box", "It is always almost noon inside."),
                       ("ribbon", "Lucky Ribbon", "Worn at every exam, washed after none.")],
    "ashfall_frontier": [("star", "Bent Tin Star", "It stopped one bullet."), ("harmonica", "Dust Harmonica", "It knows only sad songs."),
                         ("boot", "Boot With a Snake", "The snake has moved out. Probably.")],
    "gaslit_veil": [("doll", "Doll With One Eye", "It winks, or it doesn't."), ("watch", "Midnight Watch", "It has no other hours."),
                    ("glove", "Left Glove", "It taps the table when it is bored.")],
    "gilded_necropolis": [("scarab", "Gold Scarab", "It rolls the smallest sun."), ("cat", "Temple Cat", "It accepts your apology."),
                          ("jar", "Jar of Old Air", "Do not open. It is the last of its kind.")],
    "drake_clans": [("scale", "Shed Scale", "Warm as a hand."), ("horn", "Clan Horn", "Blow it once for help, twice for dinner."),
                    ("egg", "Empty Egg", "It rocks a little at night.")],
    "hollow_carnival": [("ticket", "Ticket for Yesterday", "Admits one, already."), ("nose", "Red Nose", "It squeaks at funerals."),
                        ("balloon", "Last Balloon", "It never comes down, and never leaves.")],
    "neon_verge": [("chip", "Singing Chip", "One pop song, forever."), ("cup", "Noodle Cup", "Still hot. Nobody knows why."),
                   ("shades", "Mirror Shades", "They show who is behind you.")],
    "worldspine": [("pebble", "Titan's Pebble", "It took four to carry it."), ("tooth", "Milk Tooth", "A titan's, from before the mountains."),
                   ("moss", "Walking Moss", "It moves an inch a year, toward you.")],
    "hellbreak": [("dice", "Devil's Dice", "They roll what you deserve."), ("record", "Scorched Record", "Side B is just laughing."),
                  ("horn", "Broken Horn", "Its owner would like it back.")],
    "varrow_marches": [("banner", "Torn Banner", "Both sides claim it."), ("biscuit", "March Biscuit", "It has survived three wars."),
                       ("spur", "Border Spur", "It jingles near lies.")],
    "forgotten_one": [("photo", "Faded Picture", "Everyone in it is smiling. Nobody knows them."), ("sock", "Other Sock", "This is where they go."),
                      ("note", "Note to Self", "\"Remember the...\"")],
    "void_war": [("helmet", "Dented Helmet", "The dent is from inside."), ("tag", "Name Tag", "The name has been scratched out, then in again."),
                 ("cube", "Humming Cube", "It is counting down very slowly.")],
    "eternal_light": [("feather", "Bright Feather", "You can read by it."), ("halo", "Spare Halo", "Slightly bent."),
                      ("psalter", "Pocket Psalter", "Every page is blank, and still you know the words.")],
    "reign_of_torment": [("chain", "Last Link", "Of a chain that did not hold."), ("nail", "Cold Nail", "It hurts to look at for long."),
                         ("mirror", "Kind Mirror", "The only one in the whole keep.")],
    "final_revelation": [("trumpet", "Muted Trumpet", "It is not time yet."), ("hourglass", "Last Hourglass", "The sand waits."),
                         ("seal", "Eighth Seal", "Nobody ever talks about this one.")],
}


def build():
    return {"about": "Expeditions, written by tools/expeditions.py; do not edit by hand.", "numbers": NUMBERS, "lengths": LENGTHS,
            "milestones": MILESTONES, "kinds": KINDS, "say": SAY, "styles": STYLES, "duos": DUOS, "home": HOME, "first": FIRST,
            "keepsakes": {p: [{"key": k, "name": n, "text": t} for k, n, t in rows] for p, rows in KEEPSAKES.items()}}


def problems():
    out = []
    maps = json.load(open(os.path.join(ROOT, "assets/maps/world_maps.json"), encoding="utf-8"))
    places = [p["id"] for m in maps["maps"] for p in m["places"]]
    for p in places:
        if len(KEEPSAKES.get(p, [])) != 3:
            out.append("%s needs three keepsakes" % p)
    for p in KEEPSAKES:
        if p not in places:
            out.append("%s is not a place of the world map" % p)
    names = [n for rows in KEEPSAKES.values() for _, n, _ in rows]
    out += ["two keepsakes are called %s" % n for n in set(names) if names.count(n) > 1]
    lines = [k[x] for k in KINDS.values() for x in ("hard", "good", "great")] + list(STYLES.values()) + [DUOS, HOME, FIRST]
    for t in [t for group in lines for t in group] + [k["hook"] for k in KINDS.values()]:
        if re.search(r"\b(he|she|his|her|him|hers)\b", t) and "king" not in t:
            out.append("names only, no he or she: " + t)
        if len(t) > 130:
            out.append("too long (%d): %s" % (len(t), t))
    return out


def main():
    bad = problems()
    text = json.dumps(build(), indent=1, ensure_ascii=False) + "\n"
    path = os.path.join(ROOT, OUT)
    if "--check" in sys.argv:
        if not os.path.exists(path) or open(path, encoding="utf-8").read() != text:
            bad.append(OUT + " is out of date: run python tools/expeditions.py")
    elif not bad:
        with open(path, "w", encoding="utf-8", newline="\n") as f:
            f.write(text)
        print("wrote", OUT)
    for b in bad:
        print(b)
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
