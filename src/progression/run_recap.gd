extends RefCounted
# Run recaps (no UI, tested): what happened in each battle of an adventure, the run's highlights ("best plays"),
# the powers you picked, and the compact entry the run history keeps (src/progression/run_history.gd).
# Battles are summed up from the finished Combat (main._on_battle_done -> add_battle) into run.state["recap"],
# which is JSON-safe like the rest of AdventureRun.state. Shown on the results screen (adventure_screens.show_end)
# and in Battles > Runs (src/ui/run_history_screen.gd).
const PairRun = preload("res://src/adventure/pair_run.gd")
const MAX_BATTLES = 80
const MAX_HIGHLIGHTS = 5

# One finished battle, from side `me`'s point of view. node_type: normal, elite, miniboss, boss ("" if unknown).
# power: the name of the power setting the battle was frozen with (power dials: "Balanced", "Power Fantasy", "Custom"; "" = none).
static func battle_summary(game, me, name, node_type = "", power = "") -> Dictionary:
	var mine = game.players[me]
	var foe = game.players[1 - me]
	var k = mine.get("counters", {})
	var plays = {}
	for id in mine.get("plays", {}):
		plays[str(id)] = int(mine["plays"][id])
	var out = {"name": str(name), "type": str(node_type), "won": game.winner == me, "rounds": int(game.round_num),
		"dealt": int(foe.get("nexus_lost", 0)), "taken": int(mine.get("nexus_lost", 0)),
		"best_hit": int(foe.get("biggest_hit", 0)), "cards": int(k.get("cards_played", 0)),
		"spells": int(k.get("spells_cast", 0)), "levelups": int(k.get("champion_levelups", 0)),
		"kills": int(k.get("enemies_died", 0)), "strikes": int(k.get("nexus_strikes", 0)), "plays": plays,
		"power": str(power), "left": max(0, int(mine["nexus"])), "max": int(mine["max_nexus"]),
		"foe_left": max(0, int(foe["nexus"])), "foe_max": int(foe["max_nexus"]), "foe": foe_card(game, 1 - me)}
	if out["won"]:   # how it was won, when not through the Nexus (src/progression/run_story.gd)
		out["how"] = "fled" if game.fled else ("mission" if game.mission.get("state", "") == "won" else ("nexus" if int(foe["nexus"]) <= 0 else ("deck" if foe.get("decked", false) else "rule")))
	if game.field.has("id"):   # a living battlefield (src/engine/battlefield.gd)
		out["ground"] = str(game.field["id"])
	if game.tale != null:   # round by round (src/engine/battle_tale.gd)
		out["low"] = game.tale.low[me]
		out["turn"] = game.tale.best_round(game, me)
		out["hit"] = game.tale.best[me].duplicate()   # its biggest single hit and what dealt it (src/ui/victory_picture.gd)
		out["breaks"] = game.tale.total(me, "breaks")
		out["ults"] = game.tale.total(me, "ultimates")
		out["plans"] = game.tale.total(me, "plans")
		out["tides"] = game.tale.total(me, "tides")
		if not game.tale.teams[me].is_empty():   # Team Ultimates (src/engine/team_ult.gd)
			out["teams"] = game.tale.teams[me].duplicate(true)
		if not game.tale.heroes[me].is_empty():   # what each champion did (src/adventure/pair_run.gd deeds)
			out["heroes"] = game.tale.heroes[me].duplicate(true)
		out["form"] = game.tale.last_form(me)
		if out["ults"] > 0:
			out["ult"] = str(mine.get("ult", {}).get("name", ""))
			out["ult_card"] = str(mine.get("ult", {}).get("card", ""))
	if foe.has("giant"):   # a giant boss (src/engine/giant.gd) stands in the story as its own painting
		out["pic"] = "giant:" + str(foe["giant"]["id"])
		out["parts"] = int(foe["giant"].get("broken", 0))
	return out

# The card that stands for the foe: the champion it played, else the dearest unit it played, else the same from
# everything it still held.
static func foe_card(game, side) -> String:
	var pl = game.players[side]
	var held = pl["deck"] + pl["hand"] + pl["board"].map(func(u): return str(u["card"]))
	for ids in [pl.get("plays", {}).keys(), held]:
		var best = ""
		for raw in ids:
			var id = game.db.base_of(str(raw))
			var c = game.db.cards.get(id, {})
			if str(c.get("type", "")) != "unit":
				continue
			var worth = [1 if c.get("champion", false) else 0, int(c.get("cost", 0)), id]
			if best == "" or worth > [1 if game.db.cards[best].get("champion", false) else 0, int(game.db.cards[best].get("cost", 0)), best]:
				best = id
		if best != "":
			return best
	return ""

# Adds a battle summary to the run (oldest first; very long runs such as Endless keep the newest MAX_BATTLES).
static func add_battle(state, summary) -> void:
	if typeof(state.get("recap")) != TYPE_DICTIONARY:
		state["recap"] = {}
	if typeof(state["recap"].get("battles")) != TYPE_ARRAY:
		state["recap"]["battles"] = []
	var list = state["recap"]["battles"]
	list.append(summary)
	while list.size() > MAX_BATTLES:
		list.pop_front()

static func battles(state) -> Array:
	var r = state.get("recap", {})
	if typeof(r) != TYPE_DICTIONARY or typeof(r.get("battles")) != TYPE_ARRAY:
		return []
	return r["battles"]

# Sums over every recorded battle: damage dealt and taken, cards, spells, level-ups, enemies destroyed, rounds,
# the biggest single hit and the most-played card.
static func totals(state) -> Dictionary:
	var t = {"battles": 0, "won": 0, "dealt": 0, "taken": 0, "cards": 0, "spells": 0, "levelups": 0, "kills": 0,
		"strikes": 0, "rounds": 0, "best_hit": 0, "top_card": "", "top_count": 0}
	var plays = {}
	for b in battles(state):
		t["battles"] += 1
		if b.get("won", false):
			t["won"] += 1
		for key in ["dealt", "taken", "cards", "spells", "levelups", "kills", "strikes", "rounds"]:
			t[key] += int(b.get(key, 0))
		t["best_hit"] = max(t["best_hit"], int(b.get("best_hit", 0)))
		for id in b.get("plays", {}):
			plays[id] = int(plays.get(id, 0)) + int(b["plays"][id])
	var ids = plays.keys()
	ids.sort()   # ties go to the first id, so the same run always names the same card
	for id in ids:
		if plays[id] > t["top_count"]:
			t["top_card"] = id
			t["top_count"] = plays[id]
	return t

# The run's biggest single hit on an enemy Nexus: {"dmg", "from" (a picture, "card:<id>" or "power:<id>"; "" unknown),
# "round", "foe"}, or {} when nothing got through.
static func best_hit(state) -> Dictionary:
	var out = {}
	for b in battles(state):
		var n = int(b.get("best_hit", 0))
		if n > int(out.get("dmg", 0)):
			var h = b.get("hit", {})
			out = {"dmg": n, "from": str(h.get("from", "")), "round": int(h.get("round", 0)), "foe": str(b.get("name", ""))}
	return out

# The form a run's champion reached: the last one it levelled up into, else its first card.
static func champion_form(state, db, card: String) -> String:
	if db == null or not db.cards.has(card):
		return card
	var kind = db.champion_kind(card)
	var list = battles(state)
	for i in range(list.size() - 1, -1, -1):
		var form = str(list[i].get("form", ""))
		if form != "" and db.cards.has(form) and db.champion_kind(form) == kind:
			return form
	return card

# The run's best plays, most impressive first: [{"title", "text"}]. `db` names cards (null: ids are shown).
static func highlights(state, db = null) -> Array:
	var out = []
	var list = battles(state)
	if list.is_empty():
		return out
	var t = totals(state)
	# the biggest single hit on the enemy Nexus
	var hit = null
	for b in list:
		if int(b.get("best_hit", 0)) > 0 and (hit == null or int(b["best_hit"]) > int(hit["best_hit"])):
			hit = b
	if hit != null:
		out.append({"title": "BIGGEST HIT", "text": "%d damage to the Nexus in one blow against %s" % [int(hit["best_hit"]), hit["name"]]})
	# a boss beaten (the last one), with how fast
	var boss = null
	for b in list:
		if b.get("won", false) and str(b.get("type", "")) == "boss":
			boss = b
	if boss != null:
		out.append({"title": "BOSS DOWN", "text": "%s beaten in %d round%s" % [boss["name"], int(boss["rounds"]), "" if int(boss["rounds"]) == 1 else "s"]})
	# the fastest win
	var fast = null
	for b in list:
		if b.get("won", false) and (fast == null or int(b["rounds"]) < int(fast["rounds"])):
			fast = b
	if fast != null and fast != boss:
		out.append({"title": "FASTEST WIN", "text": "%s in %d round%s" % [fast["name"], int(fast["rounds"]), "" if int(fast["rounds"]) == 1 else "s"]})
	# the most damage in one battle
	var big = null
	for b in list:
		if int(b.get("dealt", 0)) > 0 and (big == null or int(b["dealt"]) > int(big["dealt"])):
			big = b
	if big != null and big != hit:
		out.append({"title": "ONSLAUGHT", "text": "%d Nexus damage in one battle against %s" % [int(big["dealt"]), big["name"]]})
	# the card that carried the run
	if t["top_card"] != "" and t["top_count"] >= 2:
		var cname = t["top_card"]
		if db != null and db.cards.has(cname):
			cname = str(db.cards[cname].get("name", cname))
		out.append({"title": "STAR CARD", "text": "%s, played %d times" % [cname, t["top_count"]]})
	if t["levelups"] > 0:
		out.append({"title": "LEVEL UPS", "text": "Your champions levelled up %d time%s" % [t["levelups"], "" if t["levelups"] == 1 else "s"]})
	var stand = state.get("last_stand", {})   # src/engine/last_stand.gd
	if stand.get("won", false):
		out.insert(1 if out.size() > 0 else 0, {"title": "LAST STAND", "text": "Beaten by %s, and won in the final round" % stand.get("name", "a battle")})
	var flawless = int(state.get("stats", {}).get("flawless", 0))
	if flawless > 0:
		out.append({"title": "FLAWLESS", "text": "%d battle%s won without taking Nexus damage" % [flawless, "" if flawless == 1 else "s"]})
	if t["kills"] >= 10:
		out.append({"title": "REAPER", "text": "%d enemy units destroyed" % t["kills"]})
	return out.slice(0, MAX_HIGHLIGHTS)

# The powers the run picked up, in the order they came: [{"id", "name", "rarity", "text"}].
static func powers_picked(state, db) -> Array:
	var out = []
	for id in state.get("powers", []):
		var pw = db.powers.get(id, {}) if db != null else {}
		out.append({"id": str(id), "name": str(pw.get("name", id)), "rarity": str(pw.get("rarity", "")), "text": str(pw.get("text", ""))})
	return out

# The power settings the run's battles were played on, in the order first used (power dials; [] before the dials).
static func power_names(state) -> Array:
	var out = []
	for b in battles(state):
		var n = str(b.get("power", ""))
		if n != "" and not out.has(n):
			out.append(n)
	return out

# The compact entry the run history keeps. status: the run's status ("won", "lost") or "abandoned".
static func history_entry(state, db, time, status = "") -> Dictionary:
	var st = status if status != "" else str(state.get("status", ""))
	var adv_name = ""
	if typeof(state.get("generated")) == TYPE_DICTIONARY:
		adv_name = str(state["generated"].get("name", ""))
	elif db != null and db.adventures.has(state.get("adventure", "")):
		adv_name = str(db.adventures[state["adventure"]].get("name", "")) + (" (Quick)" if state.has("short") else "")
	var road = state["generated"] if typeof(state.get("generated")) == TYPE_DICTIONARY else (db.adventures.get(str(state.get("adventure", "")), {}) if db != null else {})
	var champ = str(state.get("champion_id", ""))
	var champ_name = champ
	var champ_card = str(state.get("champion", ""))
	if db != null and db.champions.has(champ):
		champ_name = str(db.champions[champ].get("name", champ))
		champ_card = str(db.champions[champ].get("card", champ_card))
	var compact = []
	for b in battles(state):
		compact.append({"name": b.get("name", ""), "type": b.get("type", ""), "won": b.get("won", false), "rounds": int(b.get("rounds", 0)),
			"dealt": int(b.get("dealt", 0)), "taken": int(b.get("taken", 0)), "left": int(b.get("left", 0)), "max": int(b.get("max", 0)), "low": int(b.get("low", -1))})
	var relics = []
	for r in state.get("relics", []) + state.get("relics_found", []):
		if r != "" and not relics.has(r):
			relics.append(r)
	return {"time": int(time), "status": st, "adventure": str(state.get("adventure", "")), "adventure_name": adv_name,
		"champion": champ, "champion_name": champ_name, "champion_card": champ_card,
		"partner": str(state.get("second_champion", "")) if db != null and db.champions.has(state.get("second_champion", "")) else "", "mode": str(state.get("mode", "")),
		"heat": int(state.get("heat", 0)), "floor": int(state.get("floor", 0)), "nexus": int(state.get("nexus", 0)),
		"max_nexus": int(state.get("max_nexus", 0)), "stats": state.get("stats", {}).duplicate(true), "totals": totals(state),
		"highlights": highlights(state, db), "powers": powers_picked(state, db), "relics": relics, "battles": compact,
		"power": power_names(state), "best_hit": best_hit(state), "form": champion_form(state, db, champ_card),
		"partner_form": champion_form(state, db, str(db.champions[state["second_champion"]]["card"])) if PairRun.on(state) and db != null and db.champions.has(state.get("second_champion", "")) else "",
		"difficulty": int(road.get("difficulty", 0)), "nightmare": bool(road.get("nightmare", false)),
		"ascent": int(state.get("ascent", 0)), "prestige": int(state.get("prestige", 0)),
		"xp": int(state.get("result", {}).get("xp", state.get("xp", 0))), "code": str(state.get("share_code", "")),
		"seconds": int(state.get("play_ms", 0)) / 1000}
