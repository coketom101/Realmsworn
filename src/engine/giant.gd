extends RefCounted
# Giant bosses (2026-12-22, Thomas): a huge boss made of parts. Each part has health of its own and carries one of the
# giant's powers. The other side aims at a part ({"type": "aim", "player": p, "part": i}; -1 is the core, the giant's
# Nexus): it costs nothing and can be changed whenever nothing is being chosen. Every hit meant for the giant's Nexus
# then lands on the part, and what is left over goes on to the core. A part at 0 breaks:
#  - its power is gone for the rest of the battle,
#  - the core loses `tear` percent of the part's health, so breaking parts is never wasted,
#  - the guard bar (src/engine/boss_guard.gd) loses `wear` pips,
#  - the side that broke it is paid `gold` if it wins.
# A part with "plating" takes that much off every hit on the core while it stands (not while the guard is broken).
# With every part broken the giant is TOPPLED: its guard breaks at once.
# Combat only knows what a side's config brings, so a saved battle keeps its numbers:
#   "giant": {"id", "name", "tear", "wear", "gold", "parts": [{"id", "name", "power", "share", "plating"}]}
# share: a part's health as a percent of the giant's Nexus. The parts' powers must also be in the side's "powers".
# players[p].giant = that plus {"aim": -1, "broken": 0} and per part {"hp", "max"}; not there without a giant.
# Data and placement: src/adventure/giants.gd.
const BossGuard = preload("res://src/engine/boss_guard.gd")
const CORE = -1

static func setup(pl: Dictionary, side: Dictionary):
	var g = side.get("giant", {})
	if typeof(g) != TYPE_DICTIONARY or typeof(g.get("parts", null)) != TYPE_ARRAY or g["parts"].is_empty():
		return
	var own = g.duplicate(true)
	own["aim"] = CORE
	own["broken"] = 0
	for part in own["parts"]:
		part["max"] = max(1, ceili(float(pl["max_nexus"]) * float(part.get("share", 20)) / 100.0))
		part["hp"] = part["max"]
	pl["giant"] = own

# The giant that side p faces, {} without one.
static func faced_by(c, p: int) -> Dictionary:
	return c.players[1 - p].get("giant", {})

static func standing(g: Dictionary) -> Array:
	var out = []
	for i in range(g.get("parts", []).size()):
		if int(g["parts"][i]["hp"]) > 0:
			out.append(i)
	return out

static func can_aim(c, p: int, part: int) -> bool:
	var g = faced_by(c, p)
	if g.is_empty() or c.phase in ["mulligan", "over"] or not c.choices.is_empty() or BossGuard.broken(c, p) or part == int(g["aim"]):
		return false
	return part == CORE or standing(g).has(part)

static func aim(c, p: int, part: int) -> bool:
	if not can_aim(c, p, part):
		return false
	faced_by(c, p)["aim"] = part
	return true

# What each hit on the core loses to the plating that still stands.
static func plating(c, p: int) -> int:
	var g = c.players[p].get("giant", {})
	if g.is_empty() or BossGuard.broken(c, p):
		return 0
	var n = 0
	for i in standing(g):
		n += int(g["parts"][i].get("plating", 0))
	return n

# A hit of `amount` on giant p. Returns {"part": what the aimed part took, "core": what goes on to the core,
# "tear": what a part that breaks off takes from the core with it, "broke": it did}.
static func take(c, p: int, amount: int) -> Dictionary:
	var g = c.players[p]["giant"]
	var out = {"part": 0, "core": max(0, amount), "tear": 0, "broke": false}
	var i = int(g["aim"])
	if amount > 0 and i != CORE and int(g["parts"][i]["hp"]) > 0:
		var part = g["parts"][i]
		out["part"] = min(amount, int(part["hp"]))
		out["core"] = amount - out["part"]
		part["hp"] = int(part["hp"]) - out["part"]
		c.fx.append({"t": "part_hit", "p": p, "part": i, "amount": out["part"], "left": part["hp"], "max": part["max"], "name": part["name"]})
		c._log("P%d: %s took %d damage" % [p, part["name"], out["part"]])
		if int(part["hp"]) <= 0:
			out["tear"] = _break(c, p, i)
			out["broke"] = true
	if out["core"] > 0:
		out["core"] = max(0, out["core"] - plating(c, p))
	return out

static func _break(c, p: int, i: int) -> int:
	var g = c.players[p]["giant"]
	var part = g["parts"][i]
	g["aim"] = CORE
	g["broken"] = int(g["broken"]) + 1
	c.players[p]["powers"].erase(part["power"])
	var gold = int(g.get("gold", 0))
	if gold > 0:   # paid with the battle's other gold, only for a win (op gain_gold does the same)
		var store = c.players[1 - p]["persist"]["counters"]
		store["gold_won"] = int(store.get("gold_won", 0)) + gold
	c._count(1 - p, "parts_broken", 1)
	c.fx.append({"t": "part_break", "p": p, "part": i, "name": part["name"]})
	c._log("P%d: %s broken! Its power is gone" % [p, part["name"]])
	if standing(g).is_empty():
		c.fx.append({"t": "giant_topple", "p": p})
		c._log("P%d: %s is toppled" % [p, g["name"]])
	return int(round(float(part["max"]) * float(g.get("tear", 0)) / 100.0))

# After the hit has landed on the core: the guard bar feels every part that broke off, and gives way when none is left.
static func after_break(c, p: int):
	var g = c.players[p]["giant"]
	if c.players[p].has("guard"):
		BossGuard.wear(c, p, int(c.players[p]["guard"]["left"]) if standing(g).is_empty() else int(g.get("wear", 0)), "part")
