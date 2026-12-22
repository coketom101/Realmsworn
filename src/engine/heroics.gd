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
const Effects = preload("res://src/engine/effects.gd")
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
	var card = lead_card(db, side)
	for id in db.champions:
		if db.champions[id].get("starter_deck", "") == side.get("deck", "-") or (card != "" and db.champions[id].get("card", "") == card):
			return ultimate_for(db.champions[id])
	return ultimate_for({"card": card})

# ---------- in a battle (called by Combat) ----------
static func setup(pl: Dictionary, side: Dictionary):
	var u = side.get("ultimate", {})
	if typeof(u) == TYPE_DICTIONARY and not u.is_empty():
		pl["ult"] = u.duplicate(true)
		pl["ult"]["points"] = 0
		pl["ult"]["used"] = false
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

static func unleash(c, p: int):
	var u = c.players[p]["ult"]
	u["used"] = true
	c._count(p, "ultimates", 1)
	c.fx.append({"t": "ultimate", "p": p, "card": str(u.get("card", "")), "name": str(u["name"]), "text": str(u["text"])})
	c._log("P%d: %s" % [p, u["name"]])
	Effects.run_list(c, u["effects"], {"player": p, "source": -1})

# Side p played a card: its place in this round's chain may pay.
static func chain(c, p: int):
	var n = int(c.players[p]["counters"].get("cards_played_round", 0))
	for step in c.players[p]["chains"]:
		if int(step["at"]) == n:
			c.fx.append({"t": "chain", "p": p, "at": n, "text": str(step["text"])})
			c._log("P%d: chain of %d" % [p, n])
			Effects.run_list(c, step["effects"], {"player": p, "source": -1})
