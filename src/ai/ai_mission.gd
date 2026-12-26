extends RefCounted
# What a battle's mission (src/engine/mission.gd) means to the AI, for both sides and every level. Public information
# only. Everything is 0 (or the plain Nexus) in a battle without an open mission, so other battles play as before.
#   hold    time is on side 0's side: the enemy presses harder every round, side 0 guards itself.
#   escort  the enemy's strikes meet the caravan first: it is what gets attacked and what blocks protect.
#   ritual  every enemy unit is also a candle: worth more to kill, worth more to keep.
#   gate    every hit on the enemy Nexus is a plank, however small: attack wide, and block even small attackers.
# A boss's plan (src/engine/enemy_plans.gd) is read the same way: what stopping it is worth, and a Vulnerable Nexus is
# that much thinner. A comeback goal (src/engine/turn_tide.gd) counts for side 0 only: the enemy doesn't play around it.
const Mission = preload("res://src/engine/mission.gd")
const EnemyPlans = preload("res://src/engine/enemy_plans.gd")
const TurnTide = preload("res://src/engine/turn_tide.gd")
const WAGON_HEALTH = 0.35   # a point of the caravan's health
const WAGON_LEAD = 2.0      # ending the round with more units

# How much a mission done to the fraction x is worth: the last steps count most.
static func _far(x: float) -> float:
	return 14.0 * x + 10.0 * x * x

# What stands between a side's attackers and the end of the battle: the caravan while it shields, else the Nexus.
static func wall(c, side: int) -> int:
	if Mission.shields(c, side):
		return int(c.mission["hp"])
	var nexus = int(c.players[side]["nexus"])
	if EnemyPlans.vulnerable(c, side):
		nexus = ceili(nexus * 100.0 / (100 + int(c.players[side]["plans"].get("vulnerable", 0))))
	return nexus

# The mission's part of a position, from side p's view.
static func position(c, p: int) -> float:
	if not Mission.open(c):
		var plan = _plan_position(c, 1 - p) - _plan_position(c, p)
		return plan + _tide_position(c) if p == EnemyPlans.HERO else plan
	var v = _far(Mission.progress(c))
	if c.mission["kind"] == "escort":
		v += WAGON_HEALTH * int(c.mission["hp"])
		v += WAGON_LEAD if c.players[Mission.HERO]["board"].size() > c.players[Mission.FOE]["board"].size() else 0.0
	return v if p == Mission.HERO else -v

# One more candle or plank (`n` of them).
static func _step(c, n: int) -> float:
	var goal = float(c.mission["goal"])
	var now = float(c.mission["count"])
	return _far(min(goal, now + n) / goal) - _far(now / goal)

# What the death of a unit of side `owner` is worth on top of the unit itself.
static func candle(c, owner: int) -> float:
	if owner != Mission.FOE:
		return _plan_step(c, owner, "kill", 1)
	return _step(c, 1) if Mission.open(c, "ritual") else _plan_step(c, owner, "kill", 1) + _tide_step(c, "kill", 1)

# What a hit of `damage` on side `side`'s Nexus is worth on top of the damage.
static func planks(c, side: int, damage: int) -> float:
	if damage <= 0:
		return 0.0
	if side != Mission.FOE:
		return _plan_step(c, side, "nexus", damage)
	if not Mission.open(c, "gate"):
		return _plan_step(c, side, "nexus", damage) + _tide_step(c, "strike", damage)
	return _step(c, 2 if damage >= int(c.mission["big"]) else 1)

# The weights of side p's personality, bent by the mission.
static func bend(c, p: int, w: Dictionary) -> Dictionary:
	if not Mission.open(c):
		return w
	var hero = p == Mission.HERO
	match str(c.mission["kind"]):
		"hold":
			var late = clamp(float(c.round_num) / float(c.mission["goal"]), 0.0, 1.0)   # 1 in the last round
			if hero:
				_times(w, {"safety": 1.0 + 0.4 * late, "chump": 1.0 + 0.5 * late})
			else:
				_times(w, {"aggression": 1.0 + 0.8 * late * late, "safety": 1.0 - 0.3 * late, "chump": 1.0 - 0.3 * late})
		"escort":
			if not hero:
				_times(w, {"aggression": 1.15})
		"gate":
			if hero:
				_times(w, {"aggression": 1.1})
			else:
				_times(w, {"chump": 1.3})
	return w

static func _times(w: Dictionary, by: Dictionary):
	for k in by:
		w[k] = float(w[k]) * by[k]

# ---------- a boss's plan ----------
const PAYOFF = 4.0       # the boss Vulnerable for a round
const MOST = 22.0

# What the coming move would cost the side it is aimed at if it lands in full, with the payoff for stopping it.
static func _plan_worth(c, now: Dictionary) -> float:
	var n = float(now["n"])
	var by = int(now.get("by", EnemyPlans.FOE))
	var mine = c.players[1 - by]["board"]
	var v = 0.0
	match str(now["move"]):
		"storm":
			for u in mine:
				v += 0.6 * min(n, c.health_of(u)) + (0.4 * c.power_of(u) if n >= c.health_of(u) else 0.0)
		"strike":
			var u = c.find_unit(now["uid"])
			v = 0.0 if u == null else 0.6 * (c.power_of(u) + c.health_of(u)) + (4.0 if c.is_champion(u) else 0.0)
		"quake":
			v = 0.5 * n
		"giant":
			v = 0.6 * (n + float(now["m"]))
		"swarm":
			v = 4.0 * n
		"charge":
			v = 1.5 * n * c.players[by]["board"].size()
		"mend":
			v = 0.3 * n
		"bind":
			v = 4.0 * n
		"frost":
			v = 1.5 * mine.size()
		"leak":
			v = 1.5 * n
	return min(MOST, v + PAYOFF)

# Playing as the boss: the scheme to announce as the first move of a round, or to swap the announced one for once the
# hero is about to stop it ("" = none). Free, so any that would do something is worth it.
const SEEN_THROUGH = 0.5   # bluff when this much of the answer is there
static func scheme(c, p: int) -> String:
	var ids = EnemyPlans.own_options(c, p)
	if ids.is_empty():
		return ""
	var s = c.players[p]["plans"]
	var now = s["now"]
	if not now.is_empty() and (float(now["got"]) < SEEN_THROUGH * float(now["need"]) or c.players[p]["attack_token"]):
		return ""
	var best = ""
	var top = 0.0
	for id in ids:
		var v = _plan_worth(c, EnemyPlans._make(c, p, s["list"].filter(func(x): return x["id"] == id)[0]))
		if v > top:
			top = v
			best = id
	return best

# How much of that the answer has bought so far.
static func _plan_position(c, by: int) -> float:
	var now = EnemyPlans.coming(c, by)
	if now.is_empty():
		return PAYOFF if EnemyPlans.vulnerable(c, by) else 0.0
	var share = 0.0
	if now["state"] == "stopped":
		share = 1.0
	elif now["answer"] == "mark":
		share = 0.0 if now["fought"] else 0.7
	elif now["answer"] == "shield":
		share = 0.7 if EnemyPlans.lost(c, now) == 0 else 0.35 if EnemyPlans.is_half(c, now) else 0.0
	else:
		share = 0.5 * float(now["got"]) / float(now["need"])
	return share * _plan_worth(c, now)

# What `n` more steps of the answer are worth.
static func _plan_step(c, by: int, answer: String, n: int) -> float:
	var now = EnemyPlans.open(c, by)
	if now.get("answer", "") != answer:
		return 0.0
	var need = float(now["need"])
	var got = float(now["got"])
	return _plan_worth(c, now) * (1.0 - 0.5 * got / need if got + n >= need else 0.5 * n / need)

# ---------- your comeback goal ----------
const TIDE = 7.0         # a card and the mana to play it

# Done goals pay in cards and mana, which a position counts by itself; an open one is worth how far it is.
static func _tide_position(c) -> float:
	var now = TurnTide.goal(c)
	return 0.0 if now.is_empty() else 0.5 * TIDE * int(now["got"]) / float(now["need"])

# The enemy asks what its units and its Nexus are worth to lose here too, but only when side 0 is to move.
static func _tide_step(c, kind: String, n: int) -> float:
	var now = TurnTide.goal(c)
	if now.is_empty() or now["kind"] != kind or c.priority != TurnTide.HERO:
		return 0.0
	var left = int(now["need"]) - int(now["got"])
	return TIDE if n >= left else 0.5 * TIDE * n / float(now["need"])
