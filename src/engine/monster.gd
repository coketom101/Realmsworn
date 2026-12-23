extends RefCounted
# Wild monsters (2026-12-22, Thomas: "three-way battles: a wild monster joins some fights, and whoever lands the last
# hit takes its power"). A monster is a third fighter that belongs to nobody. It announces itself, arrives at the Round
# Start of `arrives` and attacks BOTH sides at every Round Start after that, in a pattern that is known in advance.
#  - Hunting it is a free switch ({"type": "hunt", "player": p, "on": true or false}, whenever nothing is being chosen):
#    every hit of yours meant for the enemy Nexus then lands on the monster first, and what is left over goes on to the
#    Nexus. Both sides can hunt it.
#  - It turns on whoever hurt it most since its last attack: that side takes `rage` more.
#  - It never finishes a fight itself: a Nexus it hits keeps at least 1 health.
#  - In a last stand's final round (last_stand.gd) it holds back: it attacks nobody, and the side that must win now can't
#    waste its hits on it.
#  - Whoever lands the last hit takes its power for the rest of the battle (it works at once) and is paid `gold` for a
#    win.
# Attacks (MOVES): maul = the strongest unit of each side, sweep = every unit for half, slam = each Nexus,
# chill / daze = the strongest unit is Frostbitten / Stunned, gulp = the weakest unit takes double and the monster heals.
# Combat only knows what a battle's config brings, so a saved battle keeps its numbers and one without it is as before:
#   "monster": {"id", "name", "art", "power", "share", "min", "bite", "arrives", "gold", "moves": [move, ...]}
# share: its health as a percent of the enemy Nexus (at least `min`); bite: its hits as a percent of the smaller Nexus.
# combat.monster = that plus {"state": "coming" | "here" | "slain", "hp", "max", "hit", "rage", "turn", "hunters": [b, b],
#   "hurt": [n, n] (since its last attack), "by": who slew it or -1}; {} without one.
# Data and placement: src/adventure/monsters.gd.
const MOVES = {"maul": "Maul", "sweep": "Sweep", "slam": "Slam", "chill": "Cold breath", "daze": "Roar", "gulp": "Gulp"}
const MIN_HIT = 2

static func setup(c, cfg):
	if typeof(cfg) != TYPE_DICTIONARY or typeof(cfg.get("moves")) != TYPE_ARRAY or cfg["moves"].is_empty():
		return
	var m = cfg.duplicate(true)
	m["max"] = max(int(m.get("min", 8)), ceili(c.players[1]["max_nexus"] * float(m.get("share", 35)) / 100.0))
	m["hp"] = m["max"]
	m["hit"] = max(MIN_HIT, roundi(min(c.players[0]["max_nexus"], c.players[1]["max_nexus"]) * float(m.get("bite", 8)) / 100.0))
	m["rage"] = ceili(m["hit"] / 2.0)
	m["state"] = "coming"
	m["turn"] = 0
	m["hunters"] = [false, false]
	m["hurt"] = [0, 0]
	m["by"] = -1
	c.monster = m

static func here(c) -> bool:
	return c.monster.get("state", "") == "here"

static func hunting(c, p: int) -> bool:
	return here(c) and c.monster["hunters"][p]

# A last stand's final round: the monster only watches.
static func watching(c) -> bool:
	return c.stand_side != -1

static func can_hunt(c, p: int, on: bool) -> bool:
	return here(c) and not c.phase in ["mulligan", "over"] and c.choices.is_empty() and c.monster["hunters"][p] != on \
		and not (on and c.stand_side == p)

static func hunt(c, p: int, on: bool) -> bool:
	if not can_hunt(c, p, on):
		return false
	c.monster["hunters"][p] = on
	return true

# The attack it makes next, and whom it is angry with (-1: nobody).
static func next_move(m: Dictionary) -> String:
	return str(m["moves"][int(m["turn"]) % m["moves"].size()])

static func angry_with(m: Dictionary) -> int:
	return -1 if m["hurt"][0] == m["hurt"][1] else (0 if m["hurt"][0] > m["hurt"][1] else 1)

# What its next attack would do to side p.
static func bite(m: Dictionary, p: int) -> int:
	return int(m["hit"]) + (int(m["rage"]) if angry_with(m) == p else 0)

# In words, for side p ("maul" with 3: "Deals 3 to the strongest unit").
static func says(move: String, n: int) -> String:
	match move:
		"maul":
			return "%d to the strongest unit" % n
		"sweep":
			return "%d to every unit" % ceili(n / 2.0)
		"slam":
			return "%d to the Nexus" % n
		"chill":
			return "%d and Frostbite to the strongest unit" % ceili(n / 2.0)
		"daze":
			return "Stuns the strongest unit"
		"gulp":
			return "%d to the weakest unit, then heals" % (n * 2)
	return ""

static func round_start(c):
	var m = c.monster
	if watching(c):
		m["hunters"][c.stand_side] = false
		return
	if m["state"] == "coming" and c.round_num >= int(m.get("arrives", 2)):
		m["state"] = "here"
		c.fx.append({"t": "monster_come", "name": m["name"], "hp": m["hp"]})
		c._log("%s joins the fight. It belongs to nobody" % m["name"])
	elif m["state"] == "here":
		_attack(c)

static func _attack(c):
	var m = c.monster
	var move = next_move(m)
	var first = (c.round_num - 1 + c.first_attacker) % 2
	c._log("%s attacks both sides: %s" % [m["name"], MOVES.get(move, move)])
	var bites = [bite(m, 0), bite(m, 1)]   # both read before the first one lands
	c.fx.append({"t": "monster_act", "move": move, "angry": angry_with(m), "bites": bites})
	m["turn"] = int(m["turn"]) + 1
	m["hurt"] = [0, 0]
	for p in [first, 1 - first]:
		_attack_side(c, p, move, bites[p])

static func _attack_side(c, p: int, move: String, n: int):
	var board = c.players[p]["board"].filter(func(u): return not u["doomed"] and c.health_of(u) > 0)
	if move == "slam" or board.is_empty():
		var hit = min(n, int(c.players[p]["nexus"]) - 1)   # it never lands the killing blow on a Nexus
		if hit > 0:
			c.fx.append({"t": "monster_bite", "nexus": p, "amount": hit})
			c.damage_nexus(p, hit)
		return
	var strongest = _pick(c, board, true)
	match move:
		"maul":
			_bite_unit(c, strongest, n)
		"sweep":
			for u in board:
				_bite_unit(c, u, ceili(n / 2.0))
		"gulp":
			var dealt = _bite_unit(c, _pick(c, board, false), n * 2)
			c.monster["hp"] = min(int(c.monster["max"]), int(c.monster["hp"]) + dealt)
		"chill":
			if not c.has_kw(strongest, "titanic"):
				strongest["frozen"] = true
			_bite_unit(c, strongest, ceili(n / 2.0))
		"daze":
			c.fx.append({"t": "monster_bite", "uid": strongest["uid"], "amount": 0})
			if not c.has_kw(strongest, "titanic"):
				strongest["stunned"] = true

static func _bite_unit(c, u, n: int) -> int:
	c.fx.append({"t": "monster_bite", "uid": u["uid"], "amount": n})
	return int(c.damage_unit(u, n, true))

static func _pick(c, board: Array, highest: bool):
	var best = board[0]
	for u in board:
		var more = c.power_of(u) > c.power_of(best)
		if (highest and more) or (not highest and c.power_of(u) < c.power_of(best)):
			best = u
	return best

# A hit by side `by` that was meant for the other Nexus, while it hunts. Returns what the monster took of it.
static func take(c, by: int, amount: int) -> int:
	var m = c.monster
	var took = min(max(0, amount), int(m["hp"]))
	if took <= 0:
		return 0
	m["hp"] = int(m["hp"]) - took
	m["hurt"][by] = int(m["hurt"][by]) + took
	c.fx.append({"t": "monster_hit", "p": by, "amount": took, "left": m["hp"], "max": m["max"], "name": m["name"]})
	c._log("P%d: hit %s for %d" % [by, m["name"], took])
	if int(m["hp"]) <= 0:
		_slain(c, by)
	return took

static func _slain(c, by: int):
	var m = c.monster
	m["state"] = "slain"
	m["by"] = by
	m["hunters"] = [false, false]
	var gold = int(m.get("gold", 0))
	if gold > 0:   # paid with the battle's other gold, only for a win (op gain_gold does the same)
		var store = c.players[by]["persist"]["counters"]
		store["gold_won"] = int(store.get("gold_won", 0)) + gold
	c._count(by, "monsters_slain", 1)
	c.fx.append({"t": "monster_slain", "p": by, "name": m["name"], "power": m["power"]})
	c._log("P%d: landed the last hit on %s and took its power" % [by, m["name"]])
	var source = c.db.ability_source(m["power"])
	if source == null:
		return
	c.players[by]["powers"].append(m["power"])
	# It works at once: what it does at a Round Start happens now too.
	var tag = str(m["power"])
	for i in range(source.get("abilities", []).size()):
		if source["abilities"][i]["trigger"] in ["round_start", "game_start"]:
			c.events.append({"ability": source["abilities"][i], "ctx": {"player": by, "source": -1, "power": m["power"]},
				"key": "%s:%d" % [tag, i], "adv_key": "%s:%d" % [tag, i]})
