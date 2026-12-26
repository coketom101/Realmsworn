extends RefCounted
# A finished run told as a story (2026-12-22, Thomas: "your run told as a story, with your best turn, toughest foe and
# final deck"). No UI here, tested in tests/suites/run_story.gd; src/ui/story_page.gd draws it on the run's end page
# (xp_results.gd) and in Battles > Runs.
#
#   moments(state, db) -> the scenes, in the order they happened: [{"k", "tag", "title", "text", "pic", "at"}]
#     always: setting out, the best turn, the toughest foe and how it ended; between them the run's biggest other
#     moments, up to MAX_SCENES.
#   road(state) -> every battle in order with how your Nexus stood after it
#   final_deck(state, db) -> [{"id", "n", "new"}], cheapest first; new = joined on the road
#   epithet(state, db) -> the name the run earned ("the Swift")
#   keep(entry, state, db) -> adds all of it to a run history entry
#
# Where the moments come from:
#   - battles: run_recap.battle_summary (it reads Combat.tale, src/engine/battle_tale.gd)
#   - anything else: the feature calls RunStory.note(state, kind, {words}, picture) when it happens. A new kind of
#     moment is one row in KINDS and that one call; the page needs no change.
# KINDS row: "tag" (small caps over the scene), "title" and "text" with {words} from the note, "weight" (how likely it
# is to make the page: 60+ always shows when there is room, below 30 only fills it), "icon" (stat_icon.gd), "tint".
# picture: "card:<id>", "power:<id>", "relic:<id>", "adventure:<id>", "giant:<id>", "bounty:<id>", "heist:<id>", "region:<name>:<1-4>" or "" (a big icon instead).
const ArtFolder = preload("res://src/content/art_folder.gd")
const RegionArt = preload("res://src/content/region_art.gd")
const RunRecap = preload("res://src/progression/run_recap.gd")
const Battlefield = preload("res://src/engine/battlefield.gd")

const MAX_SCENES = 7
const MAX_NOTES = 60
const BIG = 50              # the weight from which a moment keeps its place even when its picture is taken
const FIXED = ["start", "best_turn", "toughest", "close_call", "end_won", "end_lost", "end_left"]
const GOLD = "#f0c860"
const KINDS = {
	"start": {"tag": "THE ROAD BEGINS", "title": "{name}", "text": "Set out for {road}{first}.", "icon": "unit", "tint": "#9fb8e8"},
	"best_turn": {"tag": "BEST TURN", "title": "{title}", "text": "Round {round} against {foe}{how}.", "icon": "sword", "tint": GOLD},
	"toughest": {"tag": "TOUGHEST FOE", "title": "{foe}", "text": "{how}", "icon": "shield", "tint": "#ff8a5c"},
	"close_call": {"tag": "CLOSE CALL", "title": "{foe}", "text": "{how}", "icon": "heart", "tint": "#ff8a5c"},
	"end_won": {"tag": "THE ROAD IS WON", "title": "{road}", "text": "{sum} later, {first_name} stood at the end of it.", "icon": "star", "tint": GOLD},
	"end_lost": {"tag": "WHERE IT ENDED", "title": "{foe}", "text": "{how}", "icon": "sword", "tint": "#e07a7a"},
	"end_left": {"tag": "THE ROAD NOT TAKEN", "title": "{road}", "text": "You turned back after {sum}.", "icon": "reroll", "tint": "#8890a8"},
	# noted by the features themselves
	"secret_boss": {"tag": "SECRET BOSS", "title": "{foe}", "text": "You found what the road was hiding, and beat it.", "weight": 78, "icon": "star", "tint": "#c79bff"},
	"dawn": {"tag": "DAWN", "title": "{place}", "text": "{how}", "weight": 76, "icon": "star", "tint": "#ffd98a"},
	"grudge": {"tag": "GRUDGE SETTLED", "title": "{foe}", "text": "It ended an earlier run of yours. Not this one.", "weight": 74, "icon": "sword", "tint": "#ff7a5a"},
	"goal": {"tag": "PERSONAL GOAL", "title": "{name}", "text": "{who} asked for it, you did it, and {gift} was yours.", "weight": 72, "icon": "star", "tint": "#7fe0c4"},
	"echo": {"tag": "ECHO BEATEN", "title": "{foe}", "text": "{how}", "weight": 70, "icon": "unit", "tint": "#74e6f0"},
	"bounty": {"tag": "BOUNTY HUNTED DOWN", "title": "{name}", "text": "{how}", "weight": 80, "icon": "sword", "tint": "#a9e27c"},
	"tracks": {"tag": "FRESH TRACKS", "title": "{name}", "text": "You found a clue about it on this road.", "weight": 40, "icon": "spark", "tint": "#a9e27c"},
	"recruit": {"tag": "AN ENEMY JOINS", "title": "{name}", "text": "Beaten by you, then won over: it left its captain to fight for you.", "weight": 62, "icon": "unit", "tint": "#8fe0a8"},
	"risk": {"tag": "DOUBLE OR NOTHING", "title": "{foe}", "text": "You put your reward on the line, and walked away with two.", "weight": 63, "icon": "coin", "tint": "#ff9a5c"},
	"risk_lost": {"tag": "DOUBLE OR NOTHING", "title": "{foe}", "text": "You put your reward on the line, and walked away with none.", "weight": 52, "icon": "coin", "tint": "#ff8a5c"},
	"last_stand": {"tag": "LAST STAND", "title": "{foe}", "text": "It had you beaten. You had one round left, and won it.", "weight": 72, "icon": "heart", "tint": GOLD},
	"mission": {"tag": "MISSION DONE", "title": "{foe}", "text": "{how}", "weight": 57, "icon": "star", "tint": "#8fd4c0"},
	"rival": {"tag": "RIVAL BEATEN", "title": "{foe}", "text": "{how}", "weight": 68, "icon": "sword", "tint": "#a9c2ff"},
	"revive": {"tag": "BACK FROM DEFEAT", "title": "{foe}", "text": "It beat you once. You got up and went again.", "weight": 66, "icon": "revive", "tint": "#f08ab8"},
	"challenger": {"tag": "THE BOSS YOU CHOSE", "title": "{foe}", "text": "You could have fought {other}. You called this one out instead, all the way from {road}.", "weight": 63, "icon": "sword", "tint": "#ff9a7a"},
	"hunter": {"tag": "THE HUNTER", "title": "{foe}", "text": "{how}", "weight": 64, "icon": "sword", "tint": "#e08a5a"},
	"treasure": {"tag": "TREASURE WON", "title": "{name}", "text": "Yours for good, in the Treasure Vault.", "weight": 58, "icon": "gem", "tint": GOLD},
	"monster": {"tag": "MONSTER SLAIN", "title": "{name}", "text": "It came for both sides. You landed the last hit and took {power}.", "weight": 54, "icon": "sword", "tint": "#9be86a"},
	"golden": {"tag": "GOLDEN FOE", "title": "{foe}", "text": "Caught before it could run off with its gold.", "weight": 56, "icon": "coin", "tint": "#ffd264"},
	"oath_kept": {"tag": "OATH KEPT", "title": "{name}", "text": "Sworn on the road, and kept to the end.", "weight": 52, "icon": "power", "tint": "#d8a8ff"},
	"oath_broken": {"tag": "OATH BROKEN", "title": "{name}", "text": "Sworn on the road, and lost to {foe}.", "weight": 36, "icon": "power", "tint": "#e07a7a"},
	"fusion": {"tag": "FUSED AT THE CAMP", "title": "{name}", "text": "You made one card of {a} and {b}.", "weight": 44, "icon": "card", "tint": "#ffb85a"},
	"trial": {"tag": "TRIAL WON", "title": "{foe}", "text": "You asked for a harder fight and won it anyway.", "weight": 38, "icon": "skill", "tint": "#7fd08a"},
	"power": {"tag": "A GREAT POWER", "title": "{name}", "text": "{text}", "weight": 34, "icon": "power", "tint": "#d8a8ff"},
	"relic": {"tag": "RELIC FOUND", "title": "{name}", "text": "{text}", "weight": 32, "icon": "relic", "tint": "#d8a8ff"},
	"support": {"tag": "AN ALLY JOINS", "title": "{name}", "text": "Joined your deck and stayed for the rest of the road.", "weight": 30, "icon": "unit", "tint": "#7fd08a"},
	"heist_out": {"tag": "OUT WITH THE LOOT", "title": "{name}", "text": "{how} with {n} in the bag, a haul of {value}.", "weight": 76, "icon": "sack", "tint": GOLD},
	"heist_drop": {"tag": "DROPPED IN THE RUSH", "title": "{name}", "text": "{foe} nearly had you. You got away, and it did not.", "weight": 57, "icon": "bell", "tint": "#ee4b45"},
	# read from the battles
	"giant": {"tag": "GIANT FELLED", "title": "{foe}", "text": "You broke {parts} off it before it came down.", "weight": 66, "icon": "shield", "tint": "#ffb85a"},
	"other_win": {"tag": "ANOTHER WAY TO WIN", "title": "{foe}", "text": "{how}", "weight": 48, "icon": "spark", "tint": "#9fb8e8"},
	"guard": {"tag": "GUARD BROKEN", "title": "{foe}", "text": "You broke its guard {times} and left it wide open.", "weight": 42, "icon": "shield", "tint": "#ffb85a"},
	"team_ultimate": {"tag": "TEAM ULTIMATE", "title": "{name}", "text": "{lead} and {with} struck together{more}.", "weight": 36, "icon": "spark", "tint": "#ffd76a"},
	"ultimate": {"tag": "ULTIMATE", "title": "{name}", "text": "Unleashed {times} on this road.", "weight": 31, "icon": "spark", "tint": "#80c8ff"},
	"ground": {"tag": "LIVING GROUND", "title": "{name}", "text": "{foe} fell where the lanes {did}.", "weight": 33, "icon": "spark", "tint": "#7fd8c8"},
	"night": {"tag": "WON IN THE DARK", "title": "{foe}", "text": "{times} on this road you fought by night and won.", "weight": 29, "icon": "moon", "tint": "#a9b8ff"},
	"plans": {"tag": "ONE STEP AHEAD", "title": "{foe}", "text": "You stopped its big move {times}.", "weight": 33, "icon": "bell", "tint": GOLD},
	"tide": {"tag": "THE TIDE TURNED", "title": "{foe}", "text": "It had you badly behind. You turned the tide {times} and won.", "weight": 46, "icon": "heart", "tint": "#5fd6e8"},
	"levels": {"tag": "LEVEL UP", "title": "{name}", "text": "Your champions levelled up {times} along the way.", "weight": 28, "icon": "level", "tint": GOLD},
	"star_card": {"tag": "STAR CARD", "title": "{name}", "text": "Played {times}, more than any other card.", "weight": 26, "icon": "card", "tint": "#a8c4ff"},
	"flawless": {"tag": "UNTOUCHED", "title": "{foe}", "text": "{how}", "weight": 24, "icon": "shield", "tint": "#9fe0ff"},
	"fastest": {"tag": "FASTEST WIN", "title": "{foe}", "text": "Over in {rounds}.", "weight": 18, "icon": "reroll", "tint": "#c0d0f0"},
}

# ---------- noting a moment while the run goes on ----------
# `words` fill the KINDS row's {placeholders}; {foe} is filled with the current battle's stop when it is left out.
static func note(state: Dictionary, kind: String, words: Dictionary = {}, pic := "") -> void:
	if not KINDS.has(kind):
		push_warning("RunStory: no KINDS row for " + kind)
		return
	if typeof(state.get("story")) != TYPE_ARRAY:
		state["story"] = []
	var tally = state.get("story_tally", {})   # every moment counts, also one the list drops later (feature_stats.gd)
	tally[kind] = int(tally.get(kind, 0)) + 1
	state["story_tally"] = tally
	state["story"].append({"k": kind, "w": words, "pic": pic, "at": battles(state).size()})
	if state["story"].size() > MAX_NOTES:   # endless runs: the smallest moments go first
		var least = 0
		for i in range(state["story"].size()):
			if weight_of(state["story"][i]["k"]) < weight_of(state["story"][least]["k"]):
				least = i
		state["story"].remove_at(least)

static func weight_of(kind) -> int:
	return int(KINDS.get(str(kind), {}).get("weight", 0))

static func battles(state) -> Array:
	return RunRecap.battles(state)

# ---------- the scenes ----------
static func moments(state: Dictionary, db, status := "") -> Array:
	var st = status if status != "" else str(state.get("status", ""))
	var list = battles(state)
	var ended = _ending(state, db, list, st)
	var main = [_start(state, db)]
	var best = _best_turn(list, db)
	if not best.is_empty():
		main.append(best)
	var tough = _toughest(list, st)
	if not tough.is_empty():
		main.append(tough)
	var extras = _noted(state, list, db) + _from_battles(state, list, db)
	extras.sort_custom(func(a, b): return [-a["weight"], a["at"], a["k"]] < [-b["weight"], b["at"], b["k"]])
	var seen = {}   # each picture once, and one scene of a kind while others wait
	for m in main + ([ended] if not ended.is_empty() else []):
		seen[m["pic"]] = true
	for m in extras:   # a big moment in the same battle as the toughest foe is not lost to it: it shows the land instead
		if m["weight"] >= BIG and seen.has(m["pic"]) and m["k"] != "giant":
			m["pic"] = _land(state, db, int(m["at"]))
	var picked = []
	var room = MAX_SCENES - main.size() - (0 if ended.is_empty() else 1)
	for again in [false, true]:
		for m in extras:
			if picked.size() >= room or picked.has(m) or (m["pic"] != "" and seen.has(m["pic"])):
				continue
			if not again and picked.any(func(x): return x["k"] == m["k"]):
				continue
			if again and m["weight"] < 30:
				continue
			picked.append(m)
			seen[m["pic"]] = true
	var out = main.slice(1) + picked
	out.sort_custom(func(a, b): return [a["at"], FIXED.find(a["k"]) if FIXED.has(a["k"]) else -1, a["k"]] < [b["at"], FIXED.find(b["k"]) if FIXED.has(b["k"]) else -1, b["k"]])
	out.push_front(main[0])
	if not ended.is_empty():
		out.append(ended)
	for m in out:
		m.erase("weight")
	return out

# A painting of the adventure's land, else of the champion's ("" when neither has one), another one per stop.
static func _land(state, db, n: int) -> String:
	var made = state["generated"].get("region", "") if typeof(state.get("generated")) == TYPE_DICTIONARY else ""
	for region in [db.adventures.get(str(state.get("adventure", "")), {}).get("region", made), db.champions.get(str(state.get("champion_id", "")), {}).get("region", "")]:
		if RegionArt.has_all(region):
			return "region:%s:%d" % [region, n % RegionArt.COUNT + 1]
	return ""

static func _scene(kind: String, words: Dictionary, pic: String, at: int) -> Dictionary:
	var row = KINDS[kind]
	return {"k": kind, "tag": row["tag"], "title": str(row["title"]).format(words), "text": str(row["text"]).format(words),
		"pic": pic, "at": at, "weight": weight_of(kind)}

static func _start(state, db) -> Dictionary:
	var champ = str(state.get("champion_id", ""))
	var card = _champion_card(state, db)
	var first = ""
	var gained = state.get("powers", []).slice(int(state.get("start_powers", 0)))
	if not gained.is_empty() and db.powers.has(gained[0]):
		first = ", with %s as the first power" % db.powers[gained[0]].get("name", "")
	var name = str(db.champions.get(champ, {}).get("name", db.cards.get(card, {}).get("name", "Your champion")))
	if db.champions.has(state.get("second_champion", "")):
		name = who(state, db)
	return _scene("start", {"name": name, "road": road_name(state, db).replace("The hunt for", "the hunt for"), "first": first}, "card:" + card if card != "" else "", 0)

static func _champion_card(state, db) -> String:
	var champ = str(state.get("champion_id", ""))
	return str(db.champions[champ].get("card", "")) if db.champions.has(champ) else str(state.get("champion", ""))

static func road_name(state, db) -> String:
	if typeof(state.get("generated")) == TYPE_DICTIONARY:
		return str(state["generated"].get("name", "the road"))
	return str(db.adventures.get(str(state.get("adventure", "")), {}).get("name", "the road"))

# The best round of the run. Runs under way from before the tale kept rounds fall back to the biggest single hit.
const TYPE_WORTH = {"boss": 1.3, "miniboss": 1.2, "elite": 1.15}
static func _best_turn(list: Array, db) -> Dictionary:
	var at = -1
	var top = 0.0
	for i in range(list.size()):
		var s = float(list[i].get("turn", {}).get("score", 0.0)) * float(TYPE_WORTH.get(str(list[i].get("type", "")), 1.0))
		if s > top:
			top = s
			at = i
	if at < 0:
		var hit = 0
		for i in range(list.size()):
			if int(list[i].get("best_hit", 0)) > hit:
				hit = int(list[i]["best_hit"])
				at = i
		if at < 0:
			return {}
		var b = list[at]
		var m = _scene("best_turn", {"title": "%d damage" % hit, "round": "", "foe": "", "how": ""}, _foe_pic(b), at + 1)
		m["text"] = "In a single blow against %s." % b["name"]
		return m
	var b = list[at]
	var t = b["turn"]
	var title = "%d damage" % int(t["dmg"])
	if int(t["dmg"]) == 0:
		title = _times(int(t["kills"]), "enemy down", "enemies down") if int(t["kills"]) > 0 else "Level up"
	var cards = t.get("cards", []).filter(func(id): return db.cards.has(id))
	var how = ""
	var also = []   # what it did, in a sentence of its own
	if not cards.is_empty():
		var names = cards.slice(0, 2).map(func(id): return str(db.cards[id]["name"]))
		if cards.size() > 2:
			how = ": you played %s and %d more" % [", ".join(PackedStringArray(names)), cards.size() - 2]
		else:
			how = ": you played " + " and ".join(PackedStringArray(names))
	if int(t["dmg"]) > 0 and int(t["kills"]) > 0:
		also.append(_times(int(t["kills"]), "enemy fell", "enemies fell"))
	if int(t.get("ultimates", 0)) > 0:
		also.append("your Ultimate landed")
	if not also.is_empty():
		var said = " and ".join(PackedStringArray(also))
		how += ". " + said[0].to_upper() + said.substr(1)
	# the picture: the form that levelled up in it, else the dearest card played
	var pic = str(t.get("form", ""))
	if pic == "" or not db.cards.has(pic):
		pic = ""
		for id in cards:
			if pic == "" or int(db.cards[id].get("cost", 0)) > int(db.cards[pic].get("cost", 0)):
				pic = id
	return _scene("best_turn", {"title": title, "round": int(t["round"]), "foe": b["name"], "how": how},
		"card:" + pic if pic != "" else _foe_pic(b), at + 1)

# How hard a won battle was: falling to it once, how low the Nexus got, how long it lasted and what kind of stop.
static func hardship(list: Array, i: int) -> float:
	var b = list[i]
	var s = {"boss": 14.0, "miniboss": 9.0, "elite": 7.0}.get(str(b.get("type", "")), 0.0) + 1.5 * int(b.get("rounds", 0))
	if b.has("low") and int(b["low"]) < 0:
		pass   # never touched the Nexus
	elif int(b.get("max", 0)) > 0:
		s += 60.0 * (1.0 - float(lowest(b)) / int(b["max"]))
	else:
		s += 1.5 * int(b.get("taken", 0))
	if beaten_before(list, i):
		s += 100.0
	return s

# The lowest your Nexus stood in a battle.
static func lowest(b) -> int:
	var low = int(b.get("low", -1))
	return low if low >= 0 else int(b.get("left", b.get("max", 0)))

static func beaten_before(list, i) -> bool:
	return i > 0 and not list[i - 1].get("won", false) and str(list[i - 1].get("name", "")) == str(list[i].get("name", ""))

static func _toughest(list: Array, status) -> Dictionary:
	var at = -1
	for i in range(list.size()):
		if list[i].get("won", false) and str(list[i].get("how", "")) != "fled" and (at < 0 or hardship(list, i) > hardship(list, at)):
			at = i
	if at < 0:
		return {}
	var b = list[at]
	var r = _times(int(b.get("rounds", 0)), "round", "rounds")
	var how = "Never touched your Nexus, but held out for %s." % r
	if beaten_before(list, at):
		how = "It beat you once. You went back and won in %s." % r
	elif int(b.get("low", -1)) >= 0 and lowest(b) * 5 <= int(b["max"]):
		how = "Left you on %d health, and fell in Round %d." % [lowest(b), int(b["rounds"])]
	elif int(b.get("taken", 0)) > 0:
		how = "Dealt %d damage to your Nexus and lasted %s." % [int(b["taken"]), r]
	return _scene("close_call" if status == "lost" else "toughest", {"foe": b["name"], "how": how}, _foe_pic(b), at + 1)

static func _ending(state, db, list: Array, status) -> Dictionary:
	var fights = _times(list.filter(func(b): return b.get("won", false)).size(), "battle", "battles")
	var road = road_name(state, db)
	var pic = "adventure:" + str(state.get("adventure", ""))
	if state.has("heist"):   # a job has no picture of its own: the mode's
		pic = "background:" + str(db.modes.get(str(state.get("mode_id", "")), {}).get("art", "heist"))
	var at = list.size() + 1
	if picture(db, pic) == "":   # a generated road has no picture of its own: its land stands in
		pic = _land(state, db, at)
	match status:
		"won":
			var rounds = 0
			var dealt = 0
			for b in list:
				rounds += int(b.get("rounds", 0))
				dealt += int(b.get("dealt", 0))
			var sum = "%s, %s and %d Nexus damage" % [fights, _times(rounds, "round", "rounds"), dealt] if rounds > 0 else "Every battle"
			return _scene("end_won", {"road": road, "sum": sum, "first_name": who(state, db)}, pic, at)
		"lost":
			if list.is_empty() or list[-1].get("won", false):
				return _scene("end_left", {"road": road, "sum": fights}, pic, at)
			var b = list[-1]
			var how = "Stopped you in Round %d." % int(b.get("rounds", 0))
			if int(b.get("foe_left", 0)) > 0:
				how = "Stopped you in Round %d, with %d health left." % [int(b["rounds"]), int(b["foe_left"])]
				if int(b.get("foe_max", 0)) > 0 and int(b["foe_left"]) * 5 <= int(b["foe_max"]):
					how = "So close: it had %d health left in Round %d." % [int(b["foe_left"]), int(b["rounds"])]
			return _scene("end_lost", {"foe": b["name"], "how": how}, _foe_pic(b), at)
	return _scene("end_left", {"road": road, "sum": fights}, pic, at)

static func _noted(state, list, db) -> Array:
	var out = []
	var notes = state.get("story", [])
	if typeof(notes) != TYPE_ARRAY:
		return out
	for n in notes:
		if typeof(n) != TYPE_DICTIONARY or not KINDS.has(str(n.get("k", ""))):
			continue
		var words = n.get("w", {}).duplicate()
		var at = int(n.get("at", 0))
		var b = list[at - 1] if at > 0 and at <= list.size() else {}
		if not words.has("foe"):
			words["foe"] = str(b.get("name", "a foe"))
		var pic = str(n.get("pic", ""))
		out.append(_scene(str(n["k"]), words, pic if pic != "" else _foe_pic(b), at))
	return out

static func _from_battles(state, list: Array, db) -> Array:
	var out = []
	var duos = 0
	var duo = {}
	var duo_at = 0
	var ults = 0
	var ult = {}
	var ult_at = 0
	var levels = 0
	var form = ""
	var form_at = 0
	var flawless = 0
	var clean = -1
	var fast = -1
	var ground = -1
	var night = -1
	var nights = 0
	for i in range(list.size()):
		var b = list[i]
		var won = b.get("won", false)
		if won and str(b.get("how", "")) in ["deck", "rule"]:
			out.append(_scene("other_win", {"foe": b["name"], "how": "It ran out of cards before you ran out of patience." if b["how"] == "deck" else
				"Beaten with its Nexus still at %d." % int(b.get("foe_left", 0))}, _foe_pic(b), i + 1))
		if won and str(b.get("pic", "")).begins_with("giant:"):
			out.append(_scene("giant", {"foe": b["name"], "parts": _times(int(b.get("parts", 0)), "part", "parts")}, _foe_pic(b), i + 1))
		elif won and int(b.get("tides", 0)) > 0:
			out.append(_scene("tide", {"foe": b["name"], "times": _count_word(int(b["tides"]))}, _foe_pic(b), i + 1))
		elif won and int(b.get("plans", 0)) > 1:
			out.append(_scene("plans", {"foe": b["name"], "times": _count_word(int(b["plans"]))}, _foe_pic(b), i + 1))
		elif won and int(b.get("breaks", 0)) > 0:
			out.append(_scene("guard", {"foe": b["name"], "times": _count_word(int(b["breaks"]))}, _foe_pic(b), i + 1))
		if won and str(b.get("ground", "")) != "" and (ground < 0 or hardship(list, i) > hardship(list, ground)):
			ground = i
		if won and b.get("night", false):
			nights += 1
			if night < 0 or hardship(list, i) > hardship(list, night):
				night = i
		if not b.get("teams", []).is_empty():
			duos += b["teams"].size()
			duo = b["teams"][-1]
			duo_at = i + 1
		if int(b.get("ults", 0)) > 0:
			ults += int(b["ults"])
			ult = b
			ult_at = i + 1
		if int(b.get("levelups", 0)) > 0:
			levels += int(b["levelups"])
			if str(b.get("form", "")) != "" and db.cards.has(b["form"]):
				form = b["form"]
				form_at = i + 1
		if won and b.has("low") and int(b["low"]) < 0 and str(b.get("how", "")) != "fled":
			flawless += 1
			if clean < 0 or hardship(list, i) > hardship(list, clean):
				clean = i
		if won and str(b.get("how", "")) != "fled" and (fast < 0 or int(b["rounds"]) < int(list[fast]["rounds"])):
			fast = i
	if not duo.is_empty():   # two champions together (src/engine/team_ult.gd)
		var two = [duo["lead"], duo["with"]].map(func(id): return str(db.cards.get(id, {}).get("name", "A champion")).get_slice(",", 0))
		out.append(_scene("team_ultimate", {"name": duo["name"], "lead": two[0], "with": two[1], "more": "" if duos == 1 else ", one of %d such moves on this road" % duos},
			"card:" + duo["with"] if db.cards.has(duo["with"]) else "", duo_at))
	if ults > 0:
		var card = str(ult.get("ult_card", ""))
		out.append(_scene("ultimate", {"name": str(ult.get("ult", "Ultimate")), "times": _count_word(ults)}, "card:" + card if db.cards.has(card) else "", ult_at))
	if ground >= 0:   # the hardest battle won on a living battlefield (src/engine/battlefield.gd)
		var place = Battlefield.find(str(list[ground]["ground"]))
		var did = Battlefield.kinds_of(place.get("rows", [])).map(func(kind): return {"fire": "burned", "ice": "froze", "flood": "flooded"}[kind])
		if not did.is_empty():
			out.append(_scene("ground", {"name": place["name"], "foe": list[ground]["name"], "did": did[0] if did.size() == 1 else ", ".join(PackedStringArray(did.slice(0, -1))) + " and " + did[-1]},
				_foe_pic(list[ground]), ground + 1))
	if night >= 0:   # the hardest battle won at night (src/adventure/day_night.gd)
		out.append(_scene("night", {"foe": list[night]["name"], "times": _count_word(nights)}, _foe_pic(list[night]), night + 1))
	if form != "":
		out.append(_scene("levels", {"name": db.cards[form]["name"], "times": _count_word(levels)}, "card:" + form, form_at))
	var top = RunRecap.totals(state)
	if db.cards.has(top["top_card"]) and int(top["top_count"]) >= 3:
		out.append(_scene("star_card", {"name": db.cards[top["top_card"]]["name"], "times": _count_word(int(top["top_count"]))}, "card:" + top["top_card"], 1))
	if clean >= 0:
		var how = "Beaten without a scratch on your Nexus."
		if flawless > 1:
			how = "One of %d battles won without a scratch on your Nexus." % flawless
		out.append(_scene("flawless", {"foe": list[clean]["name"], "how": how}, _foe_pic(list[clean]), clean + 1))
	if fast >= 0 and list.size() > 2:
		out.append(_scene("fastest", {"foe": list[fast]["name"], "rounds": _times(int(list[fast]["rounds"]), "round", "rounds")}, _foe_pic(list[fast]), fast + 1))
	return out

static func _foe_pic(b) -> String:
	if str(b.get("pic", "")) != "":
		return str(b["pic"])
	return "card:" + str(b["foe"]) if str(b.get("foe", "")) != "" else ""

# The file of a scene's picture ("" = none).
static func picture(db, pic: String) -> String:
	var kind = pic.get_slice(":", 0)
	var id = pic.substr(kind.length() + 1)
	match kind:
		"":
			return ""
		"card":
			return str(db.art_file(id)) if db.cards.has(id) else ""
		"region":
			return RegionArt.find(id.get_slice(":", 0), int(id.get_slice(":", 1)))
		"power", "relic", "adventure", "item", "background", "giant", "heist":
			return ArtFolder.find(kind + "s", id)
		"bounty":
			return ArtFolder.find("bounties", id)
	return ArtFolder.find(kind, id)

# ---------- the road and the deck ----------
# [{"name", "type", "won", "left", "low"}] with left and low as shares (0-1) of the full Nexus; -1 when not recorded.
static func road(list: Array) -> Array:
	return list.map(func(b):
		var full = float(b.get("max", 0))
		return {"name": str(b.get("name", "")), "type": str(b.get("type", "")), "won": bool(b.get("won", false)), "rounds": int(b.get("rounds", 0)),
			"left": clampf(int(b.get("left", 0)) / full, 0.0, 1.0) if full > 0.0 else -1.0,
			"low": clampf(lowest(b) / full, 0.0, 1.0) if full > 0.0 else -1.0})

static func final_deck(state, db) -> Array:
	var began = {}
	if db.decks.has(str(state.get("deck_id", ""))):
		for id in db.deck_list(str(state["deck_id"])):
			began[db.base_of(id)] = true
	var n = {}
	for id in state.get("deck", []):
		if db.cards.has(id):
			n[id] = int(n.get(id, 0)) + 1
	var ids = n.keys()
	ids.sort_custom(func(a, b): return [int(db.cards[a].get("cost", 0)), str(db.cards[a]["name"]), a] < [int(db.cards[b].get("cost", 0)), str(db.cards[b]["name"]), b])
	return ids.map(func(id): return {"id": id, "n": n[id], "new": not began.has(db.base_of(id)) or db.cards[id].get("fused", "") != ""})

# ---------- the name the run earned ----------
const MANY = ["the Secret-Finder", "the Avenger", "the Reaper", "the Spellweaver", "the Collector"]   # said of two as "the Reapers"
static func epithet(state, db, status := "") -> String:
	var name = _epithet(state, db, status)
	return name + "s" if MANY.has(name) and db.champions.has(state.get("second_champion", "")) else name

static func _epithet(state, _db, status) -> String:
	var won = (status if status != "" else str(state.get("status", ""))) == "won"
	var list = battles(state)
	var t = RunRecap.totals(state)
	var st = state.get("stats", {})
	var notes = state.get("story", [])
	var had = func(kind): return typeof(notes) == TYPE_ARRAY and notes.any(func(n): return n.get("k", "") == kind)
	var wins = int(t["won"])
	if won and wins >= 3 and int(t["taken"]) == 0:
		return "the Untouched"
	if won and int(st.get("revives_used", 0)) > 0:
		return "the Twice-Risen"
	if won and had.call("last_stand"):
		return "the Unbroken"
	if had.call("secret_boss"):
		return "the Secret-Finder"
	if had.call("grudge"):
		return "the Avenger"
	if had.call("hunter"):
		return "the Hunter's Bane"
	if won and list.any(func(b): return b.get("won", false) and int(b.get("low", -1)) in [1, 2, 3]):
		return "the Hard to Kill"
	if wins >= 4 and int(st.get("flawless", 0)) * 2 >= wins:
		return "the Steadfast"
	if wins >= 3 and int(t["rounds"]) <= 5 * int(t["battles"]):
		return "the Swift"
	if wins >= 3 and int(t["kills"]) >= 10 * int(t["battles"]):
		return "the Reaper"
	if wins >= 3 and int(t["spells"]) * 2 >= int(t["cards"]) and int(t["spells"]) > 0:
		return "the Spellweaver"
	if state.get("deck", []).size() >= 40:
		return "the Collector"
	if won:
		return "the Victorious"
	return "the Far-Travelled" if wins >= 8 else ("the Unbowed" if wins >= 3 else "the Fallen")

# Who walked the road: "Veyra", or "Veyra & Grask" when two champions went together.
static func who(state, db) -> String:
	var names = [str(db.champions.get(str(state.get("champion_id", "")), {}).get("name", "your champion"))]
	if db.champions.has(state.get("second_champion", "")):
		names.append(str(db.champions[state["second_champion"]]["name"]))
	return " & ".join(PackedStringArray(names.map(func(n): return first_name(n))))

# "Veyra, the Red Vow" -> "Veyra"; "Old Kettu", other short names and pairs stay whole; a title keeps the name after it
# ("Marshal Ottavia", not "Marshal").
const WHOLE = ["Old", "The", "Iron", "Specimen"]
const TITLES = ["Broodmother", "Brother", "Captain", "Curator", "Domina", "Dr.", "Empress", "Ensign", "Kilnmother", "Lady", "Madame", "Marshal", "Master",
	"Mother", "Professor", "Queen", "Ringmaster", "Saint", "Ser", "Sergeant", "Sir", "Sister", "Skald", "Smelter", "Treasurer", "Vizier", "Warden", "Warlord"]
static func first_name(name: String) -> String:
	var n = name.get_slice(",", 0).get_slice(" the ", 0).strip_edges()
	var first = n.get_slice(" ", 0)
	if WHOLE.has(first) or (n.get_slice_count(" ") == 3 and n.contains(" and ")):
		return n
	return first + " " + n.get_slice(" ", 1) if TITLES.has(first) and n.contains(" ") else first

# The run history's copy (Battles > Runs draws the same story from it).
static func keep(entry: Dictionary, state: Dictionary, db) -> Dictionary:
	var st = str(entry.get("status", ""))
	entry["story"] = moments(state, db, st)
	entry["deck"] = final_deck(state, db)
	entry["epithet"] = epithet(state, db, st)
	return entry

# ---------- words ----------
static func _times(n: int, one: String, many: String) -> String:
	return "%d %s" % [n, one if n == 1 else many]

static func _count_word(n: int) -> String:
	return "once" if n == 1 else ("twice" if n == 2 else "%d times" % n)
