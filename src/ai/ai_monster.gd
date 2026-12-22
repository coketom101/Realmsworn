extends RefCounted
# How the enemy AI treats a wild monster (src/engine/monster.gd): when its hits should go for it instead of the enemy
# Nexus, and what a monster's state is worth to a side. Public information only.
# The last hit is all that counts, so it hunts early to be the one the other side has to race, holds back while its own
# hits would only hand the kill over, and leaves it alone when the Nexus is worth more.
const Monster = preload("res://src/engine/monster.gd")
const PRIZE = 8.0        # what its power is worth for the rest of a battle
const HURT = 4.0         # a monster this side has nearly brought down
const HANDED = 5.0       # a monster left within the other side's reach
const RACE = 1.6         # the Nexus comes first when this many boards' worth of damage would finish it

# The switch that should change now, or null. ai: the AIPlayer script (potential_damage).
static func hunt(ai, c, p: int) -> Variant:
	if not Monster.here(c):
		return null
	var want = _wants(ai, c, p)
	return {"type": "hunt", "player": p, "on": want} if Monster.can_hunt(c, p, want) else null

static func _wants(ai, c, p: int) -> bool:
	var m = c.monster
	var nexus = int(c.players[1 - p]["nexus"])
	var swing = _swing(ai, c, p)
	if swing >= nexus:
		return false   # the battle is won without it
	if swing >= int(m["hp"]):
		return true    # the last hit is right there
	if nexus <= ai.potential_damage(c, p) * RACE:
		return false
	# Softening it up is fine while the other side can't finish what would be left.
	return int(m["hp"]) - swing > ai.potential_damage(c, 1 - p)

# The damage this side's next hits should carry: what its attack gets through now, else what its board could do.
static func _swing(ai, c, p: int) -> int:
	if c.attacking_player != p or c.attacks.is_empty():
		return ai.potential_damage(c, p)
	var out = 0
	for a in c.attacks:
		var u = c.find_unit(a["attacker"])
		if u != null and int(a.get("blocker", -1)) < 0 and not a.get("was_blocked", false):
			out += c.strike_power(u)
	return out

# What the monster adds to a position for side p (AIPlayer.evaluate).
static func value(ai, c, p: int) -> float:
	var m = c.monster
	if m["state"] == "slain":
		return PRIZE if int(m["by"]) == p else -PRIZE
	if m["state"] != "here":
		return 0.0
	var out = HURT * (1.0 - float(m["hp"]) / float(m["max"]))
	if int(m["hp"]) <= ai.potential_damage(c, 1 - p) and not c.players[p]["attack_token"]:
		out -= HANDED
	return out
