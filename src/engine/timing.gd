extends RefCounted
# Perfect timing (2026-12-22, Thomas): when a fight starts, a ring closes on every blow and a tap as it lands makes
# your units hit harder, or takes some of an enemy's blow away while you defend. A tap can only help: a missed one is
# the blow as it always was.
# Battles stay a seed plus their moves: the results travel with the pass that starts the fight (either side's),
#   {"type": "pass", "player": p, "timing": [2, 0, 1]}: one result per pair of Combat.attacks, in order,
#   0 = nothing, 1 = good, 2 = perfect. A pass without them is a fight without timing (the AI, sims, old battles).
# Combat only knows what a side's config brings, "timing": {"good": [percent, least], "perfect": [percent, least]}
# (assets/heroics/heroics.json "timing"), so a saved battle keeps its numbers; players[p].timing is not there without it.
# The rings themselves are src/ui/timing_ui.gd.
const NONE = 0
const GOOD = 1
const PERFECT = 2

static func setup(pl: Dictionary, side: Dictionary):
	var t = side.get("timing", {})
	if typeof(t) == TYPE_DICTIONARY and t.has("good") and t.has("perfect"):
		pl["timing"] = t.duplicate(true)

# The side whose taps count, -1 when neither has timing.
static func side_of(c) -> int:
	for p in range(2):
		if c.players[p].has("timing"):
			return p
	return -1

# How much a result is worth on a blow of `base` damage: a share of it, at least `least`, never more than the blow
# itself. A guarded blow always lands for at least 1, so what an ally does when it survives damage still happens.
static func worth(numbers: Dictionary, result: int, base: int, guard: bool) -> int:
	if base <= 0 or not result in [GOOD, PERFECT]:
		return 0
	var row = numbers["perfect" if result == PERFECT else "good"]
	return min(base - 1 if guard else base, max(int(row[1]), int(round(base * float(row[0]) / 100.0))))

# The blows of the fight about to start, one entry per pair that will strike:
#   {"i": its place in Combat.attacks, "uid": attacker, "to": blocker uid or -1 for the Nexus, "guard": you defend,
#    "ring": false for a blow no tap can change (a Volley's blade, a guarded blow of 1, a Mask, no Power)}
static func blows(c) -> Array:
	var side = side_of(c)
	var out = []
	if side == -1:
		return out
	var guard = c.attacking_player != side
	for i in range(c.attacks.size()):
		var a = c.attacks[i]
		var att = c.find_unit(a["attacker"])
		var blk = c.find_unit(a["blocker"])
		if att == null:
			continue
		var strikes = blk != null or not a["was_blocked"] or c.has_kw(att, "overwhelm")
		if not strikes or (blk == null and c.strike_power(att) <= 0):
			continue
		out.append({"i": i, "uid": att["uid"], "to": blk["uid"] if blk != null else -1, "guard": guard,
			"ring": can_time(c, att, guard)})
	return out

static func can_time(c, att, guard: bool) -> bool:
	return not att.has("mask_of") and not att.get("volley", false) and c.strike_power(att) > (1 if guard else 0)

# ---------- in a fight (called by Combat._resolve_combat) ----------
# The change to this pair's attacker while it strikes: {"uid", "result", "guard", "side"}, {} for a blow as it is.
static func of_pair(c, hits: Array, i: int, att) -> Dictionary:
	var side = side_of(c)
	if side == -1 or i >= hits.size():
		return {}
	var result = int(hits[i])
	var guard = c.attacking_player != side
	if not result in [GOOD, PERFECT] or not can_time(c, att, guard):
		return {}
	if result == PERFECT:
		c._count(side, "perfect_timings", 1)
	c._log("P%d: %s %s" % [side, "perfect" if result == PERFECT else "good", "guard" if guard else "timing"])
	c.fx.append({"t": "timing", "uid": att["uid"], "result": result, "guard": guard, "p": side})
	return {"uid": att["uid"], "result": result, "guard": guard, "side": side}

# The attacker's striking power with its timing.
static func power(c, timed: Dictionary, base: int) -> int:
	var n = worth(c.players[timed["side"]]["timing"], timed["result"], base, timed["guard"])
	return base - n if timed["guard"] else base + n
