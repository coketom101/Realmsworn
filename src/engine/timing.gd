extends RefCounted
# Taps in old battles. From 3.0 to 3.1 you could tap as a blow landed ("perfect timing"): your units hit harder, an
# enemy's blow was softened. Thomas had it taken out (25 Dec 2026), so no new battle has it. A battle is its seed plus
# its moves, so one saved half way and the replays in the match history still need the taps they were played with:
#   {"type": "pass", "player": p, "timing": [2, 0, 1]}: one result per pair of Combat.attacks, in order,
#   0 = nothing, 1 = good, 2 = perfect; it only counts when that side's config has the numbers,
#   "timing": {"good": [percent, least], "perfect": [percent, least]}.
const GOOD = 1
const PERFECT = 2

static func setup(pl: Dictionary, side: Dictionary):
	var t = side.get("timing", {})
	if typeof(t) == TYPE_DICTIONARY and t.has("good") and t.has("perfect"):
		pl["timing"] = t.duplicate(true)

# How much a result is worth on a blow of `base` damage: a share of it, at least `least`, never more than the blow
# itself. A guarded blow always lands for at least 1.
static func worth(numbers: Dictionary, result: int, base: int, guard: bool) -> int:
	if base <= 0:
		return 0
	var row = numbers["perfect" if result == PERFECT else "good"]
	return min(base - 1 if guard else base, max(int(row[1]), int(round(base * float(row[0]) / 100.0))))

# The change to pair i's attacker while it strikes: {"uid", "result", "guard", "side"}, {} for a blow as it is.
static func of_pair(c, hits: Array, i: int, att) -> Dictionary:
	var side = 0 if c.players[0].has("timing") else 1 if c.players[1].has("timing") else -1
	if side == -1 or i >= hits.size():
		return {}
	var result = int(hits[i])
	var guard = c.attacking_player != side
	if not result in [GOOD, PERFECT] or att.has("mask_of") or att.get("volley", false) or c.strike_power(att) <= (1 if guard else 0):
		return {}
	return {"uid": att["uid"], "result": result, "guard": guard, "side": side}

# The attacker's striking power with its timing.
static func power(c, timed: Dictionary, base: int) -> int:
	var n = worth(c.players[timed["side"]]["timing"], timed["result"], base, timed["guard"])
	return base - n if timed["guard"] else base + n
