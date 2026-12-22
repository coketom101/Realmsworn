extends RefCounted
# What a battle's mission (src/engine/mission.gd) means to the AI, for both sides and every level. Public information
# only. Everything is 0 (or the plain Nexus) in a battle without an open mission, so other battles play as before.
#   hold    time is on side 0's side: the enemy presses harder every round, side 0 guards itself.
#   escort  the enemy's strikes meet the caravan first: it is what gets attacked and what blocks protect.
#   ritual  every enemy unit is also a candle: worth more to kill, worth more to keep.
#   gate    every hit on the enemy Nexus is a plank, however small: attack wide, and block even small attackers.
const Mission = preload("res://src/engine/mission.gd")
const WAGON_HEALTH = 0.35   # a point of the caravan's health
const WAGON_LEAD = 2.0      # ending the round with more units

# How much a mission done to the fraction x is worth: the last steps count most.
static func _far(x: float) -> float:
	return 14.0 * x + 10.0 * x * x

# What stands between a side's attackers and the end of the battle: the caravan while it shields, else the Nexus.
static func wall(c, side: int) -> int:
	return int(c.mission["hp"]) if Mission.shields(c, side) else int(c.players[side]["nexus"])

# The mission's part of a position, from side p's view.
static func position(c, p: int) -> float:
	if not Mission.open(c):
		return 0.0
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
	return _step(c, 1) if owner == Mission.FOE and Mission.open(c, "ritual") else 0.0

# What a hit of `damage` on side `side`'s Nexus is worth on top of the damage.
static func planks(c, side: int, damage: int) -> float:
	if side != Mission.FOE or damage <= 0 or not Mission.open(c, "gate"):
		return 0.0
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
