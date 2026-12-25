extends RefCounted
# Enemy plans (2026-12-25, Thomas: "How would enemy plans work" / "Ok"): every few rounds a boss announces a big move.
# It lands at the start of the NEXT round, so you have one round to answer it, and what stops it is shown:
#  - stopped (its answer is met): nothing lands, and the boss is Vulnerable until the end of the round the move was meant
#    for: its Nexus takes `vulnerable` percent more damage from everything.
#  - half stopped (half of what the answer asks for): it lands at half strength.
#  - ignored: it lands in full. A move never takes your last point of Nexus health.
# A plan reads only what is on the table and how many cards you hold, never which ones.
# Combat only knows what a battle's config brings, so a saved battle keeps its numbers and one without it is as before.
# Side config "plans" (src/adventure/plans.gd): {"first", "every", "vulnerable", "slack", "list": [plan, ...],
#   "waves": [card id, ...], "giant": card id}, a plan {"id", "name", "art", "move", "answers": [...], "percent", "least",
#   "n", "asks": {answer: {"percent", "least", "n"}}}.
# players[FOE].plans = that plus {"at" (whose turn in the list), "due" (round of the next one), "now": {} or the plan
#   that is coming, "last": {"id", "name", "how"} (how the last one ended: "stopped", "half", "full" or "gone"), "ends": [[id, answer, how], ...]
#   (all of them), "open_until": last round it is Vulnerable (-1: never yet)}.
# now = {"id", "name", "art", "move", "n", "m" (a giant's Health), "card", "uid" (who is marked), "round" (when it lands),
#   "answer", "need", "got", "from" (your Nexus damage so far when it was announced), "fought", "state": "coming" |
#   "stopped"}.
const LastStand = preload("res://src/engine/last_stand.gd")
const MOVES = ["storm", "strike", "quake", "giant", "swarm", "charge", "mend", "bind", "frost", "leak"]
const ANSWERS = ["nexus", "kill", "board", "cards", "shield", "mark"]
const ALWAYS = ["cards", "board"]   # tried after a plan's own answers (the mark has only its own)
const HERO = 0
const FOE = 1

static func setup(pl: Dictionary, side: Dictionary):
	var cfg = side.get("plans")
	if typeof(cfg) != TYPE_DICTIONARY or typeof(cfg.get("list")) != TYPE_ARRAY or cfg["list"].is_empty():
		return
	var s = cfg.duplicate(true)
	s["at"] = 0
	s["due"] = int(s.get("first", 2))
	s["now"] = {}
	s["last"] = {}
	s["ends"] = []
	s["open_until"] = -1
	pl["plans"] = s

static func on(c) -> bool:
	return c.players.size() > FOE and c.players[FOE].has("plans")

# The plan that is coming, {} when none is.
static func coming(c) -> Dictionary:
	return c.players[FOE]["plans"]["now"] if on(c) else {}

# A plan you can still answer (this round), {} otherwise.
static func open(c) -> Dictionary:
	var now = coming(c)
	return now if now.get("state", "") == "coming" else {}

static func _note(c, how: String, extra = {}):
	var e = {"t": "plan", "how": how}
	e.merge(extra)
	c.fx.append(e)

# ---------- the round ----------
# The move lands (Combat._start_round, before Round Start abilities).
static func land(c):
	if not on(c):
		return
	var s = c.players[FOE]["plans"]
	var now = s["now"]
	if now.is_empty() or c.round_num < int(now["round"]):
		return
	s["now"] = {}
	if now["state"] == "stopped":
		return
	if c.stand_side != -1:   # a last stand's final round is yours to win
		_ended(s, now, "gone")
		return
	var half = is_half(c, now)
	var hit = halved(now) if half else now
	c._log("%s lands%s" % [now["name"], " at half strength" if half else ""])
	_ended(s, now, "half" if half else "full")
	_note(c, "half" if half else "full", {"id": now["id"], "name": now["name"], "art": now["art"], "move": now["move"], "words": move_words(c, hit)})
	_strike(c, hit)

# A new plan is announced (the end of Combat._start_round, so it reads the board you start your round with).
static func announce(c):
	if not on(c) or c.phase == "over" or c.stand_side != -1:
		return
	var s = c.players[FOE]["plans"]
	if not s["now"].is_empty() or c.round_num < int(s["due"]):
		return
	for i in range(s["list"].size()):
		var k = (int(s["at"]) + i) % s["list"].size()
		var now = _make(c, s, s["list"][k])
		if now.is_empty():
			continue
		s["at"] = k + 1
		s["due"] = c.round_num + int(s.get("every", 3))
		s["now"] = now
		c._log("%s is coming next round: %s" % [now["name"], move_words(c, now)])
		_note(c, "coming", {"id": now["id"], "name": now["name"], "art": now["art"], "move": now["move"], "uid": now.get("uid", -1), "words": move_words(c, now)})
		return

# Round End, while Barriers still stand: what can only be told once the round is over.
static func round_end(c):
	var now = open(c)
	if now.is_empty() or LastStand.due(c) != LastStand.NO_STAND:
		return
	if now["answer"] == "shield" and lost(c, now) == 0:
		_stop(c)
	elif now["answer"] == "mark" and not now["fought"] and c.find_unit(now["uid"]) != null:
		_stop(c)

static func _ended(s: Dictionary, now: Dictionary, how: String):
	s["last"] = {"id": now["id"], "name": now["name"], "how": how}
	s["ends"].append([now["id"], now["answer"], how])

static func _stop(c):
	var s = c.players[FOE]["plans"]
	var now = s["now"]
	now["state"] = "stopped"
	_ended(s, now, "stopped")
	s["open_until"] = int(now["round"])
	c._count(HERO, "plans_stopped", 1)
	c._log("%s is stopped! The boss is Vulnerable" % now["name"])
	_note(c, "stopped", {"id": now["id"], "name": now["name"], "art": now["art"]})

# ---------- watching the answer ----------
static func _step(c, answer: String, n: int):
	var now = open(c)
	if now.get("answer", "") != answer or n <= 0:
		return
	now["got"] = min(int(now["need"]), int(now["got"]) + n)
	_note(c, "step", {"n": n})
	if int(now["got"]) >= int(now["need"]):
		_stop(c)

static func nexus_hit(c, p: int, dealt: int):
	if p == FOE:
		_step(c, "nexus", dealt)

static func unit_died(c, p: int, uid: int):
	if p == FOE:
		_step(c, "kill", 1)
		return
	var now = open(c)
	if not now.is_empty() and int(now.get("uid", -1)) == uid:   # nobody left to strike: no move, no reward
		_ended(c.players[FOE]["plans"], now, "gone")
		c.players[FOE]["plans"]["now"] = {}
		c._log("%s has lost its target" % now["name"])
		_note(c, "gone", {"id": now["id"], "name": now["name"], "art": now["art"]})

static func card_played(c, p: int):
	if p == HERO:
		_step(c, "cards", 1)

# A unit attacks or blocks.
static func fights(c, uid: int):
	var now = open(c)
	if not now.is_empty() and int(now.get("uid", -1)) == uid:
		now["fought"] = true

# After every action (Combat._settle): how many units you have, and whether the marked one is safe.
static func look(c):
	var now = open(c)
	if now.is_empty():
		return
	if now["answer"] == "board":
		var n = c.players[HERO]["board"].size()
		if n != int(now["got"]):
			now["got"] = min(n, int(now["need"]))
			if n >= int(now["need"]):
				_stop(c)
	elif now["answer"] == "mark":
		var u = c.find_unit(now["uid"])
		if u == null or u["owner"] != HERO or c.has_kw(u, "barrier"):   # recalled, or behind a Barrier
			_stop(c)

# ---------- the payoff ----------
static func vulnerable(c) -> bool:
	return on(c) and c.round_num <= int(c.players[FOE]["plans"]["open_until"])

# What a hit of `amount` on side p's Nexus is worth.
static func raised(c, p: int, amount: int) -> int:
	if p != FOE or amount <= 0 or not vulnerable(c):
		return amount
	return amount + ceili(amount * int(c.players[FOE]["plans"].get("vulnerable", 0)) / 100.0)

# ---------- how far your answer is ----------
static func lost(c, now: Dictionary) -> int:
	return int(c.players[HERO].get("nexus_lost", 0)) - int(now.get("from", 0))

# Whether it would land at half strength if the round ended now.
static func is_half(c, now: Dictionary) -> bool:
	if not can_half(now):
		return false
	if now["answer"] == "shield":
		return lost(c, now) <= int(now["need"])
	return int(now["got"]) * 2 >= int(now["need"])

# Not every plan has a half: a mark is saved or not, and one stunned unit is not two halves.
static func can_half(now: Dictionary) -> bool:
	return now["answer"] != "mark" and (now["move"] == "frost" or int(now["n"]) > 1) and (now["answer"] == "shield" or int(now["need"]) > 1)

static func halved(now: Dictionary) -> Dictionary:
	var out = now.duplicate()
	out["half"] = true
	out["n"] = ceili(int(now["n"]) / 2.0)
	out["m"] = ceili(int(now.get("m", 0)) / 2.0)
	return out

# ---------- choosing a plan that fits the table ----------
static func _share(row: Dictionary, of: float) -> int:
	return max(int(row.get("least", 1)), ceili(of * float(row.get("percent", 0)) / 100.0))

static func _make(c, s: Dictionary, plan: Dictionary) -> Dictionary:
	var now = {"id": plan["id"], "name": plan["name"], "art": plan.get("art", ""), "move": plan["move"], "n": int(plan.get("n", 1)),
		"round": c.round_num + 1, "got": 0, "need": 1, "fought": false, "from": int(c.players[HERO].get("nexus_lost", 0)), "state": "coming"}
	var mine = c.players[HERO]["board"]
	var its = c.players[FOE]["board"]
	match str(plan["move"]):
		"storm":
			if mine.is_empty():
				return {}
			now["n"] = _share(plan, mine.reduce(func(sum, u): return sum + c.health_of(u), 0) / float(mine.size()))
		"strike":
			var u = _mark(c)
			if u == null:
				return {}
			now["uid"] = u["uid"]
			now["card"] = u["card"]
			now["n"] = _share(plan, c.health_of(u))
		"quake":
			now["n"] = _share(plan, c.players[HERO]["max_nexus"])
		"giant":
			var id = str(s.get("giant", ""))
			if not c.db.cards.has(id) or not c.has_room(FOE):
				return {}
			var top = [0, 0]
			for u in mine:
				top = [max(top[0], c.power_of(u)), max(top[1], c.health_of(u))]
			now["card"] = id
			now["n"] = max(_share(plan, top[0]), c.base_stat(FOE, id, "power"))
			now["m"] = max(_share(plan, top[1]), c.base_stat(FOE, id, "health"))
		"swarm":
			if _followers(c, s).is_empty() or its.size() + c.players[FOE]["landmarks"].size() + int(now["n"]) > c.MAX_BOARD:
				return {}
		"charge":
			# it takes your round to attack as well, so it only comes for a round that is yours
			if its.size() < 2 or not _my_round(c, c.round_num + 1):
				return {}
			now["n"] = _share(plan, its.reduce(func(sum, u): return sum + c.power_of(u), 0) / float(its.size()))
		"mend":
			now["n"] = _share(plan, c.players[FOE]["max_nexus"])
			if c.players[FOE]["max_nexus"] - c.players[FOE]["nexus"] < now["n"]:
				return {}
		"bind", "frost":
			if mine.is_empty():
				return {}
			now["n"] = min(int(now["n"]), mine.size())
	var asks = plan["answers"] + (ALWAYS if plan["move"] != "strike" else [])
	for a in asks:
		var need = _need(c, str(a), plan.get("asks", {}).get(a, {}), int(s.get("slack", 0)))
		if need >= 0:
			now["answer"] = a
			now["need"] = need
			now["got"] = min(mine.size(), need) if a == "board" else 0
			return now
	return {}

# What the answer asks for this round, -1 when you could not give it.
static func _need(c, answer: String, ask: Dictionary, slack: int) -> int:
	var me = c.players[HERO]
	var foe = c.players[FOE]
	var n = int(ask.get("n", 1))
	match answer:
		"nexus":   # only in a round that is yours to attack, with somebody to send
			if not me["attack_token"] or me["board"].is_empty():
				return -1
			return min(_share(ask, foe["max_nexus"]), max(1, foe["nexus"]))
		"kill":
			return -1 if foe["board"].is_empty() or me["board"].is_empty() else min(n, foe["board"].size())
		"board":
			var room = c.MAX_BOARD - me["landmarks"].size()
			var have = me["board"].size()
			n = max(n, have + 1)
			return n if n <= room and n - have <= min(me["hand"].size(), 1 + int(me["mana"]) / 3) else -1
		"cards":
			n = min(n, me["hand"].size(), 1 + int(me["mana"]) / 2)
			return n if n >= 2 else -1
		"shield":   # in the enemy's round, against somebody who can come
			if me["attack_token"] or foe["board"].is_empty():
				return -1
			return max(1, int(me["max_nexus"]) * slack / 100)
		"mark":
			return 1
	return -1

static func _my_round(c, n: int) -> bool:
	return (n - 1 + c.first_attacker) % 2 == HERO

# Who it marks: your champion, else your strongest unit; never one that is safe or leaving anyway.
static func _mark(c) -> Variant:
	var best = null
	for u in c.players[HERO]["board"]:
		if c.has_kw(u, "barrier") or c.has_kw(u, "ephemeral") or u.has("mask_of"):
			continue
		if best == null or _weight(c, u) > _weight(c, best):
			best = u
	return best

static func _weight(c, u) -> int:
	return (10000 if c.is_champion(u) else 0) + c.power_of(u) + c.health_of(u)

# Followers of its deck that suit the round (as a mission's reinforcements).
static func _followers(c, s: Dictionary) -> Array:
	var fit = s.get("waves", []).filter(func(id): return c.db.cards.has(id) and int(c.card(id)["cost"]) <= c.round_num + 1)
	var top = fit.reduce(func(most, id): return max(most, int(c.card(id)["cost"])), 0)
	return fit.filter(func(id): return int(c.card(id)["cost"]) >= top - 1)

static func _strongest(c, p: int) -> Array:
	var out = c.players[p]["board"].duplicate()
	out.sort_custom(func(a, b):
		var x = c.power_of(a) + c.health_of(a)
		var y = c.power_of(b) + c.health_of(b)
		return x > y if x != y else a["uid"] < b["uid"])
	return out

# ---------- the moves ----------
static func _strike(c, now: Dictionary):
	var n = int(now["n"])
	match str(now["move"]):
		"storm":
			for u in c.players[HERO]["board"].duplicate():
				_hurt(c, u, n)
		"strike":
			var u = c.find_unit(now["uid"])
			if u != null and u["owner"] == HERO:
				_hurt(c, u, n)
		"quake":
			var hit = min(n, c.players[HERO]["nexus"] - 1)
			if hit > 0:
				c.fx.append({"t": "zap", "p": FOE, "src": -1, "nexus": HERO, "amount": hit})
				c.damage_nexus(HERO, hit, true, FOE)
		"giant":
			var u = c.summon(FOE, now["card"])
			if u != null:
				u["power"] = n
				u["health"] = int(now["m"])
		"swarm":
			var fit = _followers(c, c.players[FOE]["plans"])
			for i in range(n):
				if not fit.is_empty() and c.has_room(FOE):
					c.summon(FOE, fit[c.rng.next_int(fit.size())])
		"charge":
			for u in c.players[FOE]["board"]:
				u["power_temp"] += n
				u["health_temp"] += n
				c.fx.append({"t": "lift", "p": FOE, "src": -1, "dst": u["uid"], "op": "buff", "card": ""})
			c.players[FOE]["attack_token"] = true
		"mend":
			c.heal_nexus(FOE, n)
		"bind", "frost":
			var all = _strongest(c, HERO)
			for u in all.slice(0, n if now["move"] == "bind" else (1 if now.get("half", false) else all.size())):
				if not c.has_kw(u, "titanic"):
					u["stunned" if now["move"] == "bind" else "frozen"] = true
					c.fx.append({"t": "zap", "p": FOE, "src": -1, "dst": u["uid"], "amount": 0, "kind": "stun" if now["move"] == "bind" else "frost"})
		"leak":
			c.players[HERO]["mana"] = max(0, c.players[HERO]["mana"] - n)

static func _hurt(c, u, n: int):
	c.fx.append({"t": "zap", "p": FOE, "src": -1, "dst": u["uid"], "amount": n, "kind": "hurt"})
	c.damage_unit(u, n, true)

# ---------- in words (the battle's strip and details, the log) ----------
static func _name(c, now: Dictionary) -> String:
	return str(c.card(now["card"])["name"]) if c.db.cards.has(str(now.get("card", ""))) else "your unit"

static func move_words(c, now: Dictionary) -> String:
	var n = int(now["n"])
	match str(now["move"]):
		"storm":
			return "%d damage to all your units" % n
		"strike":
			return "%d damage to %s" % [n, _name(c, now)]
		"quake":
			return "%d damage to your Nexus" % n
		"giant":
			return "Summons %s with %d|%d" % [_name(c, now), n, int(now["m"])]
		"swarm":
			return "Summons %d followers" % n if n > 1 else "Summons a follower"
		"charge":
			return "Its units get +%d|+%d and attack in your round" % [n, n]
		"mend":
			return "Its Nexus heals %d" % n
		"bind":
			return "Stuns your %d strongest units" % n if n > 1 else "Stuns your strongest unit"
		"frost":
			return "Frostbites your strongest unit" if now.get("half", false) else "Frostbites all your units"
	return "You have %d less mana" % n

static func answer_words(now: Dictionary) -> String:
	var n = int(now["need"])
	match str(now["answer"]):
		"nexus":
			return "Deal %d damage to its Nexus" % n
		"kill":
			return "Defeat %d of its units" % n if n > 1 else "Defeat one of its units"
		"board":
			return "Have %d units on your side" % n
		"cards":
			return "Play %d cards" % n
		"shield":
			return "Take no Nexus damage"
	return "Give it Barrier, or keep it out of the fight"   # (the move names it, and its card is marked)

# What half an answer brings, "" when this plan has no half.
static func half_words(c, now: Dictionary) -> String:
	if not can_half(now):
		return ""
	var what = move_words(c, halved(now))
	if now["answer"] == "shield":
		return "Lose %d or less: %s" % [int(now["need"]), what]
	return "%d of %d: %s" % [ceili(int(now["need"]) / 2.0), int(now["need"]), what]
