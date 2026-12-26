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
# Schemes (2026-12-25, src/adventure/lairs.gd): when you play as a boss the plans are yours. Side 0 carries them, with
# "chosen": true: nothing is announced by itself, you pick one with the free action {"type": "scheme", "id"} as your
# first move of a round (announce_own) and may pay "bluff" mana later that round to swap it for another one, which
# starts the hero's answer from nothing. Everything else is the same with the sides changed: `by` is whose plan it is.
# now = {"by", "id", "name", "art", "move", "n", "m" (a giant's Health), "card", "uid" (who is marked), "round" (when it lands),
#   "answer", "need", "got", "from" (the other side's Nexus damage so far when it was announced), "fought", "state": "coming" |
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

# `by` = whose plans: the boss's, or yours while you play as one.
static func on(c, by = FOE) -> bool:
	return c.players.size() > by and c.players[by].has("plans")

static func _owners(c) -> Array:
	return [FOE, HERO].filter(func(by): return on(c, by))

# The plan that is coming, {} when none is.
static func coming(c, by = FOE) -> Dictionary:
	return c.players[by]["plans"]["now"] if on(c, by) else {}

# A plan the other side can still answer (this round), {} otherwise.
static func open(c, by = FOE) -> Dictionary:
	var now = coming(c, by)
	return now if now.get("state", "") == "coming" else {}

static func _by(now: Dictionary) -> int:
	return int(now.get("by", FOE))

static func _note(c, by: int, how: String, extra = {}):
	var e = {"t": "plan", "how": how, "p": by}
	e.merge(extra)
	c.fx.append(e)

# ---------- the round ----------
# The move lands (Combat._start_round, before Round Start abilities).
static func land(c):
	for by in _owners(c):
		_land(c, by)

static func _land(c, by: int):
	var s = c.players[by]["plans"]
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
	_note(c, by, "half" if half else "full", {"id": now["id"], "name": now["name"], "art": now["art"], "move": now["move"], "words": move_words(c, hit)})
	_strike(c, hit)
	if chosen(c, by):
		c._count(by, "schemes_landed", 1)
		c._broadcast(by, "scheme_landed", {})

# A new plan is announced (the end of Combat._start_round, so it reads the board you start your round with).
static func announce(c):
	for by in _owners(c):
		if not c.players[by]["plans"].get("chosen", false):
			_announce(c, by)

static func _announce(c, by: int):
	if c.phase == "over" or c.stand_side != -1:
		return
	var s = c.players[by]["plans"]
	if not s["now"].is_empty() or c.round_num < int(s["due"]):
		return
	for i in range(s["list"].size()):
		var k = (int(s["at"]) + i) % s["list"].size()
		var now = _make(c, by, s["list"][k])
		if now.is_empty():
			continue
		s["at"] = k + 1
		_begin(c, by, now)
		return

static func _begin(c, by: int, now: Dictionary, how = "coming"):
	var s = c.players[by]["plans"]
	s["due"] = c.round_num + int(s.get("every", 3))
	s["now"] = now
	c._log("%s is coming next round: %s" % [now["name"], move_words(c, now)])
	_note(c, by, how, {"id": now["id"], "name": now["name"], "art": now["art"], "move": now["move"], "uid": now.get("uid", -1), "words": move_words(c, now)})

# ---------- your own (Schemes) ----------
static func chosen(c, by = HERO) -> bool:
	return on(c, by) and c.players[by]["plans"].get("chosen", false)

# Why side `by` can't announce the scheme `id` now, or swap the announced one for it ("" = it can).
static func why_not(c, by: int, id: String) -> String:
	if not chosen(c, by):
		return "No schemes in this battle."
	if c.phase != "main" or c.priority != by or not c.stack.is_empty() or not c.choices.is_empty() or c.stand_side != -1:
		return "Wait for your turn."
	var s = c.players[by]["plans"]
	var plan = s["list"].filter(func(x): return x["id"] == id)
	if plan.is_empty():
		return "Not one of your schemes."
	if s["now"].is_empty():
		if c.round_num < int(s["due"]):
			return "Ready again in Round %d." % int(s["due"])
		if int(s.get("acted", -1)) == c.round_num:
			return "Only as your first move of a round."
	else:
		if s["now"]["state"] == "stopped":
			return "The hero stopped it."
		if s["now"]["id"] == id:
			return "It is on its way."
		if s["now"].get("bluffed", false):
			return "One bluff a scheme."
		if c.players[by]["mana"] < int(s.get("bluff", 2)):
			return "A bluff costs %d mana." % int(s.get("bluff", 2))
	return "" if not _make(c, by, plan[0]).is_empty() else "Nothing for it to work on now."

# What the scheme `id` would be if it were announced now ({}: nothing for it to work on).
static func preview(c, by: int, id: String) -> Dictionary:
	for plan in c.players[by]["plans"]["list"]:
		if plan["id"] == id:
			return _make(c, by, plan)
	return {}

static func own_options(c, by: int) -> Array:
	return c.players[by]["plans"]["list"].map(func(x): return x["id"]).filter(func(id): return why_not(c, by, id) == "") if chosen(c, by) else []

# The free action {"type": "scheme", "id"}: announces it, or bluffs.
static func announce_own(c, by: int, id: String) -> bool:
	if why_not(c, by, id) != "":
		return false
	var s = c.players[by]["plans"]
	var now = _make(c, by, s["list"].filter(func(x): return x["id"] == id)[0])
	var bluff = not s["now"].is_empty()
	if bluff:
		c.players[by]["mana"] -= int(s.get("bluff", 2))
		s["bluffs"] = int(s.get("bluffs", 0)) + 1
		now["bluffed"] = true
	_begin(c, by, now, "bluff" if bluff else "coming")
	if bluff:
		c._broadcast(by, "scheme_bluffed", {})
	c._broadcast(by, "scheme_announced", {})
	c._broadcast(1 - by, "enemy_schemes", {})
	return true

# Side p played a card, attacked or passed: the moment to announce a scheme is over for this round.
static func acted(c, p: int):
	if chosen(c, p):
		c.players[p]["plans"]["acted"] = c.round_num

# Round End, while Barriers still stand: what can only be told once the round is over.
static func round_end(c):
	if LastStand.due(c) != LastStand.NO_STAND:
		return
	for by in _owners(c):
		var now = open(c, by)
		if now.is_empty():
			continue
		if now["answer"] == "shield" and lost(c, now) == 0:
			_stop(c, by)
		elif now["answer"] == "mark" and not now["fought"] and c.find_unit(now["uid"]) != null:
			_stop(c, by)

static func _ended(s: Dictionary, now: Dictionary, how: String):
	s["last"] = {"id": now["id"], "name": now["name"], "how": how}
	s["ends"].append([now["id"], now["answer"], how])

static func _stop(c, by = FOE):
	var s = c.players[by]["plans"]
	var now = s["now"]
	now["state"] = "stopped"
	_ended(s, now, "stopped")
	s["open_until"] = int(now["round"])
	c._count(1 - by, "plans_stopped", 1)
	c._log("%s is stopped! The boss is Vulnerable" % now["name"])
	_note(c, by, "stopped", {"id": now["id"], "name": now["name"], "art": now["art"]})
	if chosen(c, by):
		c._broadcast(by, "scheme_stopped", {})

# ---------- watching the answer ----------
static func _step(c, by: int, answer: String, n: int):
	var now = open(c, by)
	if now.get("answer", "") != answer or n <= 0:
		return
	now["got"] = min(int(now["need"]), int(now["got"]) + n)
	_note(c, by, "step", {"n": n})
	if int(now["got"]) >= int(now["need"]):
		_stop(c, by)

static func nexus_hit(c, p: int, dealt: int):
	_step(c, p, "nexus", dealt)

static func unit_died(c, p: int, uid: int):
	_step(c, p, "kill", 1)
	var by = 1 - p
	var now = open(c, by)
	if not now.is_empty() and int(now.get("uid", -1)) == uid:   # nobody left to strike: no move, no reward
		_ended(c.players[by]["plans"], now, "gone")
		c.players[by]["plans"]["now"] = {}
		c._log("%s has lost its target" % now["name"])
		_note(c, by, "gone", {"id": now["id"], "name": now["name"], "art": now["art"]})

static func card_played(c, p: int):
	_step(c, 1 - p, "cards", 1)

# A unit attacks or blocks.
static func fights(c, uid: int):
	for by in _owners(c):
		var now = open(c, by)
		if not now.is_empty() and int(now.get("uid", -1)) == uid:
			now["fought"] = true

# After every action (Combat._settle): how many units you have, and whether the marked one is safe.
static func look(c):
	for by in _owners(c):
		_look(c, by)

static func _look(c, by: int):
	var now = open(c, by)
	if now.is_empty():
		return
	if now["answer"] == "board":
		var n = c.players[1 - by]["board"].size()
		if n != int(now["got"]):
			now["got"] = min(n, int(now["need"]))
			if n >= int(now["need"]):
				_stop(c, by)
	elif now["answer"] == "mark":
		var u = c.find_unit(now["uid"])
		if u == null or u["owner"] != 1 - by or c.has_kw(u, "barrier"):   # recalled, or behind a Barrier
			_stop(c, by)

# ---------- the payoff ----------
static func vulnerable(c, by = FOE) -> bool:
	return on(c, by) and c.round_num <= int(c.players[by]["plans"]["open_until"])

# What a hit of `amount` on side p's Nexus is worth.
static func raised(c, p: int, amount: int) -> int:
	if amount <= 0 or not vulnerable(c, p):
		return amount
	return amount + ceili(amount * int(c.players[p]["plans"].get("vulnerable", 0)) / 100.0)

# ---------- how far your answer is ----------
static func lost(c, now: Dictionary) -> int:
	return int(c.players[1 - _by(now)].get("nexus_lost", 0)) - int(now.get("from", 0))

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

static func _make(c, by: int, plan: Dictionary) -> Dictionary:
	var s = c.players[by]["plans"]
	var foe = 1 - by   # the side it is aimed at
	var now = {"by": by, "id": plan["id"], "name": plan["name"], "art": plan.get("art", ""), "move": plan["move"], "n": int(plan.get("n", 1)),
		"round": c.round_num + 1, "got": 0, "need": 1, "fought": false, "from": int(c.players[foe].get("nexus_lost", 0)), "state": "coming"}
	var mine = c.players[foe]["board"]
	var its = c.players[by]["board"]
	match str(plan["move"]):
		"storm":
			if mine.is_empty():
				return {}
			now["n"] = _share(plan, mine.reduce(func(sum, u): return sum + c.health_of(u), 0) / float(mine.size()))
		"strike":
			var u = _mark(c, foe)
			if u == null:
				return {}
			now["uid"] = u["uid"]
			now["card"] = u["card"]
			now["n"] = _share(plan, c.health_of(u))
		"quake":
			now["n"] = _share(plan, c.players[foe]["max_nexus"])
		"giant":
			var id = str(s.get("giant", ""))
			if not c.db.cards.has(id) or not c.has_room(by):
				return {}
			var top = [0, 0]
			for u in mine:
				top = [max(top[0], c.power_of(u)), max(top[1], c.health_of(u))]
			now["card"] = id
			now["n"] = max(_share(plan, top[0]), c.base_stat(by, id, "power"))
			now["m"] = max(_share(plan, top[1]), c.base_stat(by, id, "health"))
		"swarm":
			if _followers(c, s).is_empty() or its.size() + c.players[by]["landmarks"].size() + int(now["n"]) > c.MAX_BOARD:
				return {}
		"charge":
			# it takes your round to attack as well, so it only comes for a round that is yours
			if its.size() < 2 or not _my_round(c, foe, c.round_num + 1):
				return {}
			now["n"] = _share(plan, its.reduce(func(sum, u): return sum + c.power_of(u), 0) / float(its.size()))
		"mend":
			now["n"] = _share(plan, c.players[by]["max_nexus"])
			if c.players[by]["max_nexus"] - c.players[by]["nexus"] < now["n"]:
				return {}
		"bind", "frost":
			if mine.is_empty():
				return {}
			now["n"] = min(int(now["n"]), mine.size())
	var asks = plan["answers"] + (ALWAYS if plan["move"] != "strike" else [])
	for a in asks:
		var need = _need(c, by, str(a), plan.get("asks", {}).get(a, {}), int(s.get("slack", 0)))
		if need >= 0:
			now["answer"] = a
			now["need"] = need
			now["got"] = min(mine.size(), need) if a == "board" else 0
			return now
	return {}

# What the answer asks for this round, -1 when you could not give it.
static func _need(c, by: int, answer: String, ask: Dictionary, slack: int) -> int:
	var me = c.players[1 - by]     # who answers it
	var foe = c.players[by]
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

static func _my_round(c, p: int, n: int) -> bool:
	return (n - 1 + c.first_attacker) % 2 == p

# Who it marks: your champion, else your strongest unit; never one that is safe or leaving anyway.
static func _mark(c, p: int) -> Variant:
	var best = null
	for u in c.players[p]["board"]:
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
	var by = _by(now)
	var foe = 1 - by
	match str(now["move"]):
		"storm":
			for u in c.players[foe]["board"].duplicate():
				_hurt(c, by, u, n)
		"strike":
			var u = c.find_unit(now["uid"])
			if u != null and u["owner"] == foe:
				_hurt(c, by, u, n)
		"quake":
			var hit = min(n, c.players[foe]["nexus"] - 1)
			if hit > 0:
				c.fx.append({"t": "zap", "p": by, "src": -1, "nexus": foe, "amount": hit})
				c.damage_nexus(foe, hit, true, by)
		"giant":
			var u = c.summon(by, now["card"])
			if u != null:
				u["power"] = n
				u["health"] = int(now["m"])
		"swarm":
			var fit = _followers(c, c.players[by]["plans"])
			for i in range(n):
				if not fit.is_empty() and c.has_room(by):
					c.summon(by, fit[c.rng.next_int(fit.size())])
		"charge":
			for u in c.players[by]["board"]:
				u["power_temp"] += n
				u["health_temp"] += n
				c.fx.append({"t": "lift", "p": by, "src": -1, "dst": u["uid"], "op": "buff", "card": ""})
			c.players[by]["attack_token"] = true
		"mend":
			c.heal_nexus(by, n)
		"bind", "frost":
			var all = _strongest(c, foe)
			for u in all.slice(0, n if now["move"] == "bind" else (1 if now.get("half", false) else all.size())):
				if not c.has_kw(u, "titanic"):
					u["stunned" if now["move"] == "bind" else "frozen"] = true
					c.fx.append({"t": "zap", "p": by, "src": -1, "dst": u["uid"], "amount": 0, "kind": "stun" if now["move"] == "bind" else "frost"})
		"leak":
			c.players[foe]["mana"] = max(0, c.players[foe]["mana"] - n)

static func _hurt(c, by: int, u, n: int):
	c.fx.append({"t": "zap", "p": by, "src": -1, "dst": u["uid"], "amount": n, "kind": "hurt"})
	c.damage_unit(u, n, true)

# ---------- in words (the battle's strip and details, the log) ----------
static func _name(c, now: Dictionary) -> String:
	return str(c.card(now["card"])["name"]) if c.db.cards.has(str(now.get("card", ""))) else "your unit"

static func move_words(c, now: Dictionary) -> String:
	var n = int(now["n"])
	if _by(now) == HERO:
		return _own_words(c, now, n)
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

# Your own scheme, told from your side of the table.
static func _own_words(c, now: Dictionary, n: int) -> String:
	match str(now["move"]):
		"storm":
			return "%d damage to all enemy units" % n
		"strike":
			return "%d damage to %s" % [n, _name(c, now)]
		"quake":
			return "%d damage to the enemy Nexus" % n
		"giant":
			return "Summon %s with %d|%d" % [_name(c, now), n, int(now["m"])]
		"swarm":
			return "Summon %d followers" % n if n > 1 else "Summon a follower"
		"charge":
			return "Your units get +%d|+%d and you attack in the hero's round" % [n, n]
		"mend":
			return "Heal your Nexus %d" % n
		"bind":
			return "Stun the %d strongest enemy units" % n if n > 1 else "Stun the strongest enemy unit"
		"frost":
			return "Frostbite the strongest enemy unit" if now.get("half", false) else "Frostbite all enemy units"
	return "The hero has %d less mana" % n

# What each move is, without numbers (the page of a boss you can play, src/ui/lair_ui.gd).
const KINDS = {"storm": "Damage to all enemy units", "strike": "Heavy damage to their best unit", "quake": "Damage to the enemy Nexus", "giant": "A giant bigger than anything they have",
	"swarm": "Followers from your deck", "charge": "Your units grow and attack in the hero's round", "mend": "Heals your Nexus", "bind": "Stuns their strongest units",
	"frost": "Frostbites all enemy units", "leak": "The hero has less mana"}

static func _hero_answer(now: Dictionary, n: int) -> String:
	match str(now["answer"]):
		"nexus":
			return "Deal %d damage to your Nexus" % n
		"kill":
			return "Defeat %d of your units" % n if n > 1 else "Defeat one of your units"
		"board":
			return "Have %d units" % n
		"cards":
			return "Play %d cards" % n
		"shield":
			return "Take no Nexus damage"
	return "Give it Barrier, or keep it out of the fight"

static func answer_words(now: Dictionary) -> String:
	var n = int(now["need"])
	if _by(now) == HERO:
		return _hero_answer(now, n)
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
