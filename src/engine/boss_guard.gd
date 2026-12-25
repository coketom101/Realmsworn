extends RefCounted
# Break the boss (2026-12-22, Thomas): in battles with Heroics on, a boss stands behind a guard bar. The other side
# wears it down: the paying steps of a chain, every big hit on the boss's Nexus and an Ultimate each take pips off it.
# At 0 the boss is BROKEN until the round ends: it can't play cards, use a move or its Ultimate, or attack (it still
# blocks), and the side that broke it may attack again. The next round its guard is back, `more` pips longer.
# Numbers: assets/heroics/heroics.json "guard" (and "guard" on the chain steps). Combat only knows what a side's config
# brings, "guard": {"pips", "hit_percent", "hit_min", "ultimate", "more"}, so a saved battle keeps its numbers.
# players[p].guard = {"max", "left", "hit", "ultimate", "more", "breaks", "broken_round"}; not there without a guard.

# `chained`: the other side can chain cards. Without that way to wear it down the guard is shorter ("alone").
static func config(numbers: Dictionary, final_boss: bool, chained := true) -> Dictionary:
	if numbers.is_empty():
		return {}
	var out = numbers.duplicate()
	out["pips"] = int((numbers if chained else numbers.get("alone", numbers)).get("boss" if final_boss else "midboss", 0))
	out.erase("boss")
	out.erase("midboss")
	out.erase("alone")
	return out if out["pips"] > 0 else {}

static func setup(pl: Dictionary, side: Dictionary):
	var g = side.get("guard", {})
	if typeof(g) != TYPE_DICTIONARY or int(g.get("pips", 0)) <= 0:
		return
	var hit = ceili(float(pl["max_nexus"]) * float(g.get("hit_percent", 8)) / 100.0)
	pl["guard"] = {"max": int(g["pips"]), "left": int(g["pips"]), "hit": max(int(g.get("hit_min", 1)), hit),
		"ultimate": int(g.get("ultimate", 0)), "more": int(g.get("more", 0)), "breaks": 0, "broken_round": -1}

static func broken(c, p: int) -> bool:
	return c.players[p].has("guard") and int(c.players[p]["guard"]["broken_round"]) == c.round_num

# Side p's guard loses `pips`. why: "chain", "hit" or "ultimate" (the animation and the battle's history name it).
static func wear(c, p: int, pips: int, why: String):
	if pips <= 0 or not c.players[p].has("guard") or broken(c, p) or c.players[p]["nexus"] <= 0:
		return
	var g = c.players[p]["guard"]
	var off = min(pips, int(g["left"]))
	g["left"] = int(g["left"]) - off
	c.fx.append({"t": "guard", "p": p, "off": off, "left": g["left"], "max": g["max"], "why": why})
	if int(g["left"]) > 0:
		return
	g["broken_round"] = c.round_num
	g["breaks"] = int(g["breaks"]) + 1
	c.players[p]["attack_token"] = false
	c.players[1 - p]["attack_token"] = true
	c._count(1 - p, "guard_breaks", 1)
	c.fx.append({"t": "guard_break", "p": p})
	c._log("P%d: guard broken! No plays or attacks until the round ends" % p)
	c._broadcast(1 - p, "guard_broken", {})

# A hit on side p's Nexus: a big one takes a pip.
static func on_hit(c, p: int, dealt: int):
	if dealt >= int(c.players[p]["guard"]["hit"]):
		wear(c, p, 1, "hit")

# A new round: a broken boss is back on its feet behind a longer guard.
static func round_start(c, p: int):
	var g = c.players[p]["guard"]
	if int(g["left"]) > 0:
		return
	g["max"] = int(g["max"]) + int(g["more"])
	g["left"] = g["max"]
	c.fx.append({"t": "guard_back", "p": p, "max": g["max"]})
