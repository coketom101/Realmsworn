extends SceneTree
# Keyword strength sim (overhaul Phase 3, keyword buffs): how much is each keyword worth in real battles?
# Plays bot battles with champion starting decks against the foes of the five normal base adventures. For each
# keyword, every follower in the player's deck gets that keyword (a helpful keyword) or every follower in the
# foe's deck gets it (a harmful one: Vulnerable, Corrupted, Wither ...). Reference rows give every follower
# +1|+0, +0|+1, +1|+1 and +2|+2 instead, so each keyword's win rate change reads as "worth about N stat points
# per follower". A keyword far below what cards pay for it (tools/card_curve.py KEYWORDS) is a buff candidate.
# godot --headless --path . -s tools/keyword_sim.gd -- [battles=N] [champs=N] [only=a,b] [packs] [out=path]
#   [shard=i/n] [power=<level id>] [seed=N] [rules=N]
#   battles: battles per champion per row (default 8)   champs: champions (default 12, spread over the roster)
#   only: just these keyword ids (or parts of ids)        packs: also load the bundled packs and test their keywords
#   shard: run every n-th row (for parallel runs; join the outputs)   power: Power Fantasy level (default normal)
#   rules: Combat rules version (default the current Combat.RULES; 2 = before the keyword buffs)
const CardDB = preload("res://src/engine/card_db.gd")
const Combat = preload("res://src/engine/combat.gd")
const AIPlayer = preload("res://src/ai/ai_player.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")

# Keywords that hurt their holder: they go on the foe's followers.
const HARMFUL = ["vulnerable", "corrupted", "wither", "fickle", "cant_block", "immobile", "ephemeral",
	"beyond:detention", "beyond:cursed", "beyond:venom", "beyond:foxfire", "beyond:infest", "beyond:bounty",
	"astra_torment:puppet"]
# Not tested: markers that do nothing alone, rules owned by one champion's engine, or words on spells.
const SKIP = ["last_breath", "support", "legacy", "hushed", "clamour", "mask", "fleeting", "siege", "masquerade",
	"reflect", "astra_rev:rev_awakening", "astra_rev:endure", "beyond:hive", "beyond:signal", "beyond:kindle",
	"beyond:brew", "beyond:seance", "beyond:salvage", "beyond:tithe", "beyond:embalm", "beyond:rebirth",
	"beyond:crush", "beyond:hunger", "beyond:clone", "beyond:ascended", "beyond:rewind", "beyond:pilot",
	"beyond:duel", "beyond:gift", "astra_torment:puppet", "fickle"]
const REFERENCES = [["+1|+0", 1, 0], ["+0|+1", 0, 1], ["+1|+1", 1, 1], ["+2|+2", 2, 2]]

var db
var foes = []
var power_level = "base:power_normal"
var seed0 = 1000
var rules = Combat.RULES

func _initialize():
	var args = OS.get_cmdline_user_args()
	var battles = 8
	var champ_count = 12
	var only = []
	var out_path = ""
	var shard = [0, 1]
	for a in args:
		if a.begins_with("battles="):
			battles = int(a.substr(8))
		elif a.begins_with("champs="):
			champ_count = int(a.substr(7))
		elif a.begins_with("only="):
			only = Array(a.substr(5).split(","))
		elif a.begins_with("out="):
			out_path = a.substr(4)
		elif a.begins_with("power="):
			power_level = a.substr(6)
		elif a.begins_with("rules="):
			rules = int(a.substr(6))
		elif a.begins_with("seed="):
			seed0 = int(a.substr(5))
		elif a.begins_with("shard="):
			var s = a.substr(6).split("/")
			shard = [int(s[0]) - 1, int(s[1])]
	db = CardDB.new()
	db.load_pack("res://content/base")
	if args.has("packs"):
		for p in ["expansion1", "beyond", "astra_torment", "astra_elight", "astra_rev"]:
			db.load_pack("res://content/packs/" + p)
	_collect_foes(["base:adv_ashen_road", "base:adv_frostmere", "base:adv_undercity", "base:adv_rift_below", "base:adv_crown_of_ash"])
	var roster = db.champions.keys().filter(func(c): return c.begins_with("base:"))
	roster.sort()
	var champs = []
	var step = max(1, roster.size() / max(1, champ_count))
	for i in range(min(champ_count, roster.size())):
		champs.append(roster[(i * step) % roster.size()])
	var rows = [{"id": "baseline", "kind": "base"}]
	for r in REFERENCES:
		rows.append({"id": r[0], "kind": "stats", "p": r[1], "h": r[2]})
	var kws = db.keywords.keys()
	kws.sort()
	for kw in kws:
		if SKIP.has(kw) or (not only.is_empty() and not only.any(func(o): return kw.contains(o))):
			continue
		rows.append({"id": kw, "kind": "harmful" if HARMFUL.has(kw) else "keyword"})
	var mine = []
	for i in range(rows.size()):
		if rows[i]["id"] == "baseline" or i % shard[1] == shard[0]:
			mine.append(rows[i])
	var results = {}
	for row in mine:
		var r = {"wins": 0, "games": 0, "rounds": 0, "nexus": 0, "decked": 0, "errors": []}
		for c in champs:
			_play(c, row, battles, r)
		results[row["id"]] = r
		print("ROW %s|%s|%d|%d|%d|%d|%s" % [row["id"], row["kind"], r["wins"], r["games"], r["rounds"], r["nexus"], str(r["errors"].slice(0, 2))])
		if r["decked"] > 0:
			print("   %s: you ran out of cards in %d of %d battles" % [row["id"], r["decked"], r["games"]])
	var base = results["baseline"]
	var lines = ["# Keyword sim", "", "%d champions x %d battles per row, foes of the five normal base adventures, power %s, rules %d." % [champs.size(), battles, power_level, rules], "",
		"| Row | Kind | Win % | Change | Nexus margin change | Rounds |", "|---|---|---|---|---|---|"]
	for row in mine:
		var r = results[row["id"]]
		var g = max(1, r["games"])
		lines.append("| %s | %s | %.1f | %+.1f | %+.2f | %.2f |" % [row["id"], row["kind"], 100.0 * r["wins"] / g,
			100.0 * (r["wins"] - base["wins"]) / g, (float(r["nexus"]) - base["nexus"]) / g, float(r["rounds"]) / g])
	print("\n".join(PackedStringArray(lines)))
	if out_path != "":
		var f = FileAccess.open(out_path, FileAccess.WRITE)
		f.store_string("\n".join(PackedStringArray(lines)) + "\n")
		f.close()
	quit()

func _collect_foes(adventures):
	for adv_id in adventures:
		var run = AdventureRun.new(db)
		run.start(adv_id, "base:champ_veyra", 1)
		for n in run.adventure()["nodes"]:
			if n["type"] in ["encounter", "elite", "boss"] and n.has("enemy"):
				run.state["node"] = n["id"]
				foes.append(run.encounter_config()["enemy"])

# A copy of a follower card with the row's change, registered under a new id.
func _variant(id, row) -> String:
	var c = db.cards.get(id)
	if c == null or c.get("type", "") != "unit" or c.get("champion", false) or row["kind"] == "base":
		return id
	var vid = "sim:%s__%s" % [row["id"].replace(":", "_").replace("|", "_").replace("+", "p"), id.replace(":", "_")]
	if not db.cards.has(vid):
		var v = c.duplicate(true)
		v["id"] = vid
		if row["kind"] == "stats":
			v["power"] = int(v.get("power", 0)) + row["p"]
			v["health"] = int(v.get("health", 1)) + row["h"]
		else:
			var kw = row["id"]
			var list = v.get("keywords", []).duplicate()
			if not list.has(kw):
				list.append(kw)
			v["keywords"] = list
		db.cards[vid] = v
	return vid

func _cards(list, row):
	return list.map(func(id): return _variant(id, row))

func _play(champ, row, battles, res):
	var deck = db.deck_list(db.champions[champ]["starter_deck"])
	for i in range(battles):
		var foe = foes[(i * 7 + champ.length()) % foes.size()].duplicate(true)
		var fdeck = foe["cards"].duplicate() if foe.has("cards") else db.deck_list(foe["deck"])
		var pdeck = deck
		if row["kind"] == "harmful":
			foe["cards"] = _cards(fdeck, row)
			foe.erase("deck")
		elif row["kind"] != "base":
			pdeck = _cards(deck, row)
		var g = Combat.new(db, seed0 + i * 31)
		g.setup({"rules": rules, "power_fantasy": power_level, "player": {"cards": pdeck, "nexus": 20}, "enemy": foe})
		var bots = [AIPlayer.new("midrange"), AIPlayer.new(foe.get("personality", "midrange"), foe.get("ai_level", "normal"))]
		var steps = 0
		while g.phase != "over" and g.error == "" and steps < 3000:
			steps += 1
			var p = g.priority
			if g.phase == "mulligan":
				p = 0 if not g.players[0]["mulligan_done"] else 1
			if not g.apply(bots[p].choose(g, p)):
				break
		res["games"] += 1
		if g.error != "":
			res["errors"].append(g.error)
		elif g.phase != "over":
			res["errors"].append("stalled")
		if g.phase == "over" and g.winner == 0:
			res["wins"] += 1
		res["rounds"] += g.round_num
		res["nexus"] += g.players[0]["nexus"] - g.players[1]["nexus"]
		if g.players[0].get("decked", false):
			res["decked"] += 1
