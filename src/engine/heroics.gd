extends RefCounted
# Heroics (2026-12-22, Thomas): two things every battle can have on top of the cards.
#  - Ultimates: a side's champion charges one huge move by playing the way it likes to (attacks for an aggressive
#    champion, spells for a control one ...). At full charge the action {"type": "ultimate", "player": p} lets it go,
#    once a battle, at no cost, at Burst speed.
#  - Chains: the third and the fifth card a side plays in one round each pay a small bonus.
# Data: assets/heroics/heroics.json. A champion's Ultimate is the core of its playstyle and a twist of its region.
# Combat only knows what a side's config brings (so a saved battle keeps the numbers it started with):
#   "ultimate": {name, text, how, need, charge {trigger: points}, effects, card}, "chains": [{at, text, effects}]
# players[p].ult = that dictionary plus {"points", "used"}; players[p].chains the list. Neither is there without them.
# An Ultimate grows during an adventure: each mid-boss you beat offers two upgrades (upgrade_offer, grown;
# AdventureRun state "ult_ups"). Bosses have a guard bar (src/engine/boss_guard.gd) that chains and Ultimates wear down.
const Effects = preload("res://src/engine/effects.gd")
const BossGuard = preload("res://src/engine/boss_guard.gd")
const PATH = "res://assets/heroics/heroics.json"
const SPENT = "mana_spent"   # a charge by the mana a card cost, not one of the engine's triggers

static var _data = {}

static func data() -> Dictionary:
	if _data.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_data = d if typeof(d) == TYPE_DICTIONARY else {"cores": {}, "twists": {}, "chains": []}
	return _data

static func chains() -> Array:
	return data().get("chains", []).duplicate(true)

# The Ultimate of a champion (an entry of db.champions), {} when there is none.
static func ultimate_for(champ: Dictionary) -> Dictionary:
	var d = data()
	var core = d["cores"].get(str(champ.get("playstyle", "")), d["cores"].get("midrange", {}))
	if core.is_empty():
		return {}
	var twist = d["twists"].get(str(champ.get("region", "")), d["twists"].get("", {}))
	var charge = d.get("always", {}).duplicate()
	for k in core["charge"]:
		charge[k] = int(charge.get(k, 0)) + int(core["charge"][k])
	return {"name": "%s %s" % [twist["name"], core["name"]], "text": "%s %s" % [core["text"], twist["text"]], "how": core["how"],
		"need": int(d.get("need", 100)), "charge": charge, "effects": core["effects"].duplicate(true) + twist["effects"].duplicate(true),
		"card": str(champ.get("card", ""))}

# ---------- growing it ----------
const UPGRADE_KEY = "ult:"   # an upgrade's id where offers and pages name it

static func upgrade(id: String) -> Dictionary:
	var all = data().get("upgrades", {})
	for style in all:
		for u in all[style]:
			if u["id"] == id.trim_prefix(UPGRADE_KEY):
				return u
	return {}

static func style_of(champ: Dictionary) -> String:
	var style = str(champ.get("playstyle", ""))
	return style if data()["cores"].has(style) else "midrange"

# Two upgrades to choose from: one of the champion's own playstyle and one any Ultimate can have, picked by `salt` (the
# run's seed), never one it has. Fewer when they run out.
static func upgrade_offer(champ: Dictionary, held: Array, salt: int) -> Array:
	var out = []
	for style in [style_of(champ), "any"]:
		var left = data().get("upgrades", {}).get(style, []).filter(func(u): return not held.has(UPGRADE_KEY + u["id"]))
		if not left.is_empty():
			out.append(UPGRADE_KEY + left[abs(hash("%d:%s:%d" % [salt, style, held.size()])) % left.size()]["id"])
	return out

# The Ultimate `u` with the upgrades a run has gathered.
static func grown(u: Dictionary, held: Array) -> Dictionary:
	if u.is_empty() or held.is_empty():
		return u
	var out = u.duplicate(true)
	out["grown"] = []
	for id in held:
		var g = upgrade(str(id))
		if g.is_empty():
			continue   # (an upgrade that is no longer in the game)
		out["grown"].append(g["name"])
		out["text"] += " " + g["text"]
		out["effects"].append_array(g.get("effects", []).duplicate(true))
		out["need"] = int(round(int(out["need"]) * (100 + int(g.get("need_percent", 0))) / 100.0))
		out["start"] = int(out.get("start", 0)) + int(g.get("start", 0))
		out["uses"] = int(out.get("uses", 1)) + int(g.get("uses", 0))
		out["guard"] = int(out.get("guard", 0)) + int(g.get("guard", 0))
	return out

# How an enemy's fighting style (its AI personality) reads as a champion's playstyle.
const STYLES = {"aggressive": "aggro", "defensive": "control", "control": "control", "combo": "combo", "midrange": "midrange",
	"landmark": "ramp", "equipment": "tempo", "champion": "midrange"}

# A boss's Ultimate, by its fighting style and region. Styles that say nothing ("boss", "auto") take one by its name.
static func ultimate_of_enemy(db, enemy: Dictionary, name: String, region: String) -> Dictionary:
	var style = STYLES.get(str(enemy.get("personality", "")), "")
	if style == "":
		var all = data()["cores"].keys()
		all.sort()
		style = all[abs(name.hash()) % all.size()]
	return ultimate_for({"playstyle": style, "region": region, "card": lead_card(db, enemy)})

# The champion a side is led by: the first champion card of its deck, "" without one.
static func lead_card(db, side: Dictionary) -> String:
	var list = side["cards"] if side.has("cards") else (db.deck_list(side["deck"]) if side.has("deck") else [])
	for id in list:
		if db.cards.has(db.base_of(str(id))) and db.cards[db.base_of(str(id))].get("champion", false):
			return db.base_of(str(id))
	return ""

# A deck's Ultimate (battles outside adventures): its champion's own, else a plain one led by its first champion.
static func ultimate_of_deck(db, side: Dictionary) -> Dictionary:
	return ultimate_for(champion_of(db, lead_card(db, side), str(side.get("deck", "-"))))

# The champion whose starting deck or card this is, as an entry of db.champions (just the card when it is nobody's).
static func champion_of(db, card: String, deck: String) -> Dictionary:
	for id in db.champions:
		if db.champions[id].get("starter_deck", "") == deck or (card != "" and db.champions[id].get("card", "") == card):
			return db.champions[id]
	return {"card": card}

# ---------- in a battle (called by Combat) ----------
static func setup(pl: Dictionary, side: Dictionary):
	var u = side.get("ultimate", {})
	if typeof(u) == TYPE_DICTIONARY and not u.is_empty():
		pl["ult"] = u.duplicate(true)
		pl["ult"]["points"] = int(u["need"]) * clampi(int(u.get("start", 0)), 0, 100) / 100
		pl["ult"]["used"] = false
	BossGuard.setup(pl, side)
	if typeof(side.get("chains")) == TYPE_ARRAY and not side["chains"].is_empty():
		pl["chains"] = side["chains"].duplicate(true)

# An event of side p: points towards its Ultimate.
static func charge(c, p: int, what: String, times := 1):
	var u = c.players[p]["ult"]
	if u["used"] or int(u["points"]) >= int(u["need"]) or not u["charge"].has(what):
		return
	u["points"] = min(int(u["need"]), int(u["points"]) + int(u["charge"][what]) * times)
	if int(u["points"]) >= int(u["need"]):
		c.fx.append({"t": "ult_ready", "p": p})
		c._log("P%d: %s is ready" % [p, u["name"]])

static func ready(c, p: int) -> bool:
	var u = c.players[p].get("ult", {})
	return not u.is_empty() and not u["used"] and int(u["points"]) >= int(u["need"])

# `team`: the move two champions make together instead (src/engine/team_ult.gd): {name, text, effects, guard, with, pair}.
static func unleash(c, p: int, team := {}):
	var u = c.players[p]["ult"]
	var move = u if team.is_empty() else team
	u["uses"] = int(u.get("uses", 1)) - 1
	u["used"] = u["uses"] <= 0
	u["points"] = 0
	if u.has("toll"):   # it never burns out, but every use after the first costs Nexus health (small_lands.gd)
		load("res://src/engine/small_lands.gd").ultimate_paid(c, p)
	c._count(p, "ultimates", 1)
	if team.is_empty() and c.tale != null and c.db.champion_kind(str(u.get("card", ""))) != "":
		c.tale.deed(p, c.db.champion_kind(str(u["card"])), "ults", 1)
	c.fx.append({"t": "ultimate", "p": p, "card": str(u.get("card", "")), "name": str(move["name"]), "text": str(move["text"])})
	if not team.is_empty():
		c.fx[-1].merge({"with": team["with"], "pair": team["pair"], "move": team["id"]})
	c._log("P%d: %s" % [p, move["name"]])
	Effects.run_list(c, move["effects"], {"player": p, "source": -1, "team": team.get("pair", [])})
	if c.players[1 - p].has("guard"):
		BossGuard.wear(c, 1 - p, int(c.players[1 - p]["guard"]["ultimate"]) + int(move.get("guard", 0)), "ultimate")
	c._broadcast(p, "ultimate_used", {})

# Side p played a card: its place in this round's chain may pay.
static func chain(c, p: int):
	var n = int(c.players[p]["counters"].get("cards_played_round", 0))
	for step in c.players[p]["chains"]:
		if int(step["at"]) == n:
			c.fx.append({"t": "chain", "p": p, "at": n, "text": str(step["text"])})
			c._log("P%d: chain of %d" % [p, n])
			Effects.run_list(c, step["effects"], {"player": p, "source": -1})
			BossGuard.wear(c, 1 - p, int(step.get("guard", 0)), "chain")
