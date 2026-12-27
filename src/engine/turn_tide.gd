extends RefCounted
# Turn the tide (2026-12-25, Thomas: a comeback goal when you're badly behind). When a round starts and the battle is
# going badly for you, one small goal appears for that round ("Defeat 2 enemy units"). Do it and you draw a card and get
# mana back at once, so the round isn't over yet; miss it and nothing happens.
#  - Badly behind is read from the table alone (behind): how full both Nexuses are and how strong both boards.
#  - A goal is only set if you could do it this round (_need), and never the same kind twice running.
#  - One thing to do at a time: none while a boss's plan is coming or the boss is Vulnerable (enemy_plans.gd), none in a
#    last stand. Battles with a rule of their own have none at all (src/adventure/tides.gd decides).
#  - Only side 0 has it, and the enemy's AI doesn't know: it never plays around your goal.
# Combat only knows what a side's config brings, so a saved battle keeps its numbers and one without it is as before.
# Side config "tide" (assets/heroics/heroics.json): {"from": first round, "every": rounds from one goal to the next at
#   the least, "most": goals a battle, "draw", "mana", "strike_percent", "behind": {see behind()}}.
# players[HERO].tide = that plus {"now": {} or {"kind", "need", "got", "round"}, "next": round of the next goal at the
#   earliest, "set": goals so far, "ends": [[kind, "done" | "missed"], ...]}.
const LastStand = preload("res://src/engine/last_stand.gd")
const EnemyPlans = preload("res://src/engine/enemy_plans.gd")
const KINDS = ["kill", "block", "strike", "cards"]
const HERO = 0
const FOE = 1
const NAME = "TURN THE TIDE"

static func setup(pl: Dictionary, side: Dictionary):
	var cfg = side.get("tide")
	if typeof(cfg) != TYPE_DICTIONARY or cfg.is_empty():
		return
	var s = cfg.duplicate(true)
	s["now"] = {}
	s["next"] = int(s.get("from", 3))
	s["set"] = 0
	s["ends"] = []
	pl["tide"] = s

static func on(c) -> bool:
	return not c.players.is_empty() and c.players[HERO].has("tide")

# The goal of this round, {} when there is none (any more).
static func goal(c) -> Dictionary:
	return c.players[HERO]["tide"]["now"] if on(c) else {}

static func _note(c, how: String, more = {}):
	var e = {"t": "tide", "how": how}
	e.merge(more)
	c.fx.append(e)

# ---------- how the battle stands ----------
static func _full(c, p: int) -> float:
	return 100.0 * c.players[p]["nexus"] / max(1, c.players[p]["max_nexus"])

static func _army(c, p: int) -> int:
	return c.players[p]["board"].reduce(func(sum, u): return sum + c.power_of(u) + c.health_of(u), 0)

# Badly behind: your Nexus is low and theirs isn't, or their board has outgrown yours. Percent of a full Nexus.
#   dire      your Nexus at most this full and theirs fuller, unless your board is twice theirs
#   low, gap  your Nexus at most `low` full, theirs `gap` points fuller, and your board no stronger
#   army      their board at least this many times yours (percent) while your Nexus is at most `hurt` full
static func behind(c) -> bool:
	var b = c.players[HERO]["tide"].get("behind", {})
	var mine = _full(c, HERO)
	var theirs = _full(c, FOE)
	var us = _army(c, HERO)
	var them = _army(c, FOE)
	if mine <= float(b.get("dire", 0)) and theirs > mine and us < 2 * max(1, them):
		return true
	if mine <= float(b.get("low", 0)) and theirs - mine >= float(b.get("gap", 100)) and us <= them:
		return true
	return mine <= float(b.get("hurt", 0)) and theirs > mine and them > 0 and them * 100 >= us * int(b.get("army", 1000))

# ---------- the round ----------
# A goal for the round that has just begun (the end of Combat._start_round, after a boss's plan).
static func round_start(c):
	if not on(c) or c.phase == "over" or c.stand_side != LastStand.NO_STAND:
		return
	var s = c.players[HERO]["tide"]
	if c.round_num < int(s["next"]) or int(s["set"]) >= int(s.get("most", 1)):
		return
	if not EnemyPlans.coming(c).is_empty() or EnemyPlans.vulnerable(c) or not behind(c):
		return
	var last = "" if s["ends"].is_empty() else str(s["ends"].back()[0])
	var fit = KINDS.filter(func(k): return k != last and _need(c, k) > 0)
	if fit.is_empty():
		return
	begin(c, fit[c.rng.next_int(fit.size())])

# Sets one goal (screen scenarios and tests ask for theirs).
static func begin(c, kind: String):
	var s = c.players[HERO]["tide"]
	s["now"] = {"kind": kind, "need": _need(c, kind), "got": 0, "round": c.round_num}
	s["set"] = int(s["set"]) + 1
	s["next"] = c.round_num + int(s.get("every", 3))
	c._log("Turn the tide: %s" % goal_words(s["now"]))
	_note(c, "set", {"words": goal_words(s["now"])})

# The round is over: a goal still open is gone.
static func round_end(c):
	if not on(c):
		return
	look(c)
	var s = c.players[HERO]["tide"]
	if not s["now"].is_empty():
		s["ends"].append([s["now"]["kind"], "missed"])
		s["now"] = {}
		_note(c, "missed")

# What the goal would ask for now, 0 when you couldn't do it this round.
static func _need(c, kind: String) -> int:
	var me = c.players[HERO]
	var foe = c.players[FOE]["board"]
	var attack = me["attack_token"]
	match kind:
		"kill":
			return 0 if foe.is_empty() or me["board"].is_empty() else 2 if foe.size() >= 4 and me["board"].size() >= 3 else 1
		"block":   # in their round, with somebody to stand in the way
			if attack or not c.players[FOE]["attack_token"]:
				return 0
			var come = foe.filter(func(u): return c.can_be_attacker(u) and c.power_of(u) > 0)
			var stand = me["board"].filter(func(b): return come.any(func(a): return c.can_block(b, a)))
			return min(2 if come.size() >= 3 else 1, come.size(), stand.size())
		"strike":   # in your round, a share of what your attackers could do
			if not attack:
				return 0
			var force = me["board"].reduce(func(sum, u): return sum + (c.power_of(u) if c.can_be_attacker(u) else 0), 0)
			return 0 if force < 2 else clampi(ceili(force * float(c.players[HERO]["tide"].get("strike_percent", 40)) / 100.0), 2, max(2, c.players[FOE]["nexus"]))
		"cards":
			var n = _playable(c)
			return min(3, n) if n >= 2 else 0
	return 0

# How many cards of your hand this round's mana pays for, the cheapest first.
static func _playable(c) -> int:
	var me = c.players[HERO]
	var mana = int(me["mana"])
	var bank = int(me["spell_mana"])
	var costs = me["hand"].map(func(id): return [c.play_cost(HERO, c.card(id)), c.card(id)["type"] in c.SPELL_MANA_TYPES])
	costs.sort_custom(func(a, b): return a[0] < b[0])
	var n = 0
	for x in costs:
		var from_bank = min(bank, x[0]) if x[1] else 0
		if x[0] - from_bank > mana:
			break
		bank -= from_bank
		mana -= x[0] - from_bank
		n += 1
	return n

# ---------- doing it ----------
static func _step(c, kind: String, n: int):
	var now = goal(c)
	if now.is_empty() or now["kind"] != kind or n <= 0 or int(now["got"]) >= int(now["need"]):
		return
	now["got"] = min(int(now["need"]), int(now["got"]) + n)
	_note(c, "step")

static func nexus_hit(c, p: int, dealt: int):
	if p == FOE:
		_step(c, "strike", dealt)

static func unit_died(c, p: int):
	if p == FOE:
		_step(c, "kill", 1)

static func card_played(c, p: int):
	if p == HERO:
		_step(c, "cards", 1)

static func blocked(c, p: int):
	if p == HERO:
		_step(c, "block", 1)

# After every action (Combat._settle), once what it caused is over: a goal that is done pays.
static func look(c):
	var now = goal(c)
	if now.is_empty() or int(now["got"]) < int(now["need"]) or c.players[HERO]["nexus"] <= 0 or c.players[FOE]["nexus"] <= 0:
		return
	var s = c.players[HERO]["tide"]
	s["now"] = {}
	s["ends"].append([now["kind"], "done"])
	c._count(HERO, "tides_turned", 1)
	c._log("The tide turns: %s" % reward_words(s).to_lower())
	_note(c, "done", {"words": reward_words(s)})
	_pay(c, s)

# Mana that finds no empty gem is kept for spells. It never draws from an empty deck, which would lose the battle.
static func _pay(c, s: Dictionary):
	var me = c.players[HERO]
	var n = int(s.get("mana", 0))
	var back = min(n, max(0, int(me["gems"]) - int(me["mana"])))
	me["mana"] += back
	me["spell_mana"] = max(int(me["spell_mana"]), min(c.MAX_SPELL_MANA, int(me["spell_mana"]) + n - back))
	for i in range(int(s.get("draw", 0))):
		if c.never_dry(HERO) or not me["deck"].is_empty() or (me.has("refill_from") and not me.get("refilled", false)):
			c.draw_card(HERO)

# ---------- in words ----------
static func goal_words(now: Dictionary) -> String:
	var n = int(now["need"])
	match str(now["kind"]):
		"kill":
			return "Defeat %d enemy units" % n if n > 1 else "Defeat an enemy unit"
		"block":
			return "Block %d attackers" % n if n > 1 else "Block an attacker"
		"strike":
			return "Deal %d damage to the enemy Nexus" % n
	return "Play %d cards" % n

static func reward_words(s: Dictionary) -> String:
	return "Draw %d and get %d mana back" % [int(s.get("draw", 0)), int(s.get("mana", 0))]
