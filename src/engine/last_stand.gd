extends RefCounted
# Last stand (2026-12-22, Thomas): once an adventure, the blow that would lose you a battle doesn't. Your Nexus holds at
# 1, the round is cut short and one final round begins in which your whole side is powered up: you attack first with all
# your mana, your Ultimate is ready, your champion and your strongest fallen allies are back on the board, your allies'
# Power and all your damage count double and nothing can break your Nexus. Win before that round ends, or fall.
# Combat only knows what a side's config brings, "last_stand": {numbers} (so a saved battle keeps them); without it
# nothing here runs. Numbers: assets/heroics/heroics.json "last_stand". Who gets one: AdventureRun.can_last_stand.
#   players[p].stand = the numbers plus "state":
#     "ready"  nothing has happened yet
#     "due"    the fatal blow has landed: the Nexus holds, what is going on (a fight, the spells waiting) plays out,
#              then the next round starts at once as the final one
#     "on"     the final round; Combat.stand_side is p
#   players[p].persist.last_stand = true from the fatal blow on (AdventureRun.finish_combat reads it).
# Every way to lose counts: a Nexus at 0, an empty deck, an enemy's special victory. A blow that breaks both Nexuses
# is a win: yours holds.
const NO_STAND = -1
const NAME = "LAST STAND"

static func setup(pl: Dictionary, side: Dictionary):
	var s = side.get("last_stand", {})
	if typeof(s) == TYPE_DICTIONARY and not s.is_empty():
		pl["stand"] = s.duplicate(true)
		pl["stand"]["state"] = "ready"

static func state(c, p: int) -> String:
	return str(c.players[p].get("stand", {}).get("state", ""))

# The side whose final round comes next, NO_STAND when none does.
static func due(c) -> int:
	for p in range(2):
		if state(c, p) == "due":
			return p
	return NO_STAND

# Nothing takes health off this side's Nexus any more.
static func unbreakable(c, p: int) -> bool:
	return state(c, p) in ["due", "on"]

# Side p would lose now. True when a last stand holds it up.
static func saves(c, p: int) -> bool:
	var now = state(c, p)
	if now == "":
		return false
	var pl = c.players[p]
	pl["nexus"] = max(1, int(pl["nexus"]))
	pl["decked"] = false
	if now == "ready":
		pl["stand"]["state"] = "due"
		pl["persist"]["last_stand"] = true
		c.fx.append({"t": "last_stand", "p": p, "how": "due"})
		c._log("P%d: the Nexus holds at 1 - a last stand!" % p)
	return true

# The final round begins (Combat._start_round, once the round is set up and its card drawn).
static func begin(c, p: int):
	var pl = c.players[p]
	var s = pl["stand"]
	s["state"] = "on"
	s["foe_nexus"] = int(c.players[1 - p]["nexus"])   # what it had to break (run recap, sims)
	c.stand_side = p
	pl["gems"] = c.MAX_GEMS
	pl["mana"] = c.MAX_GEMS
	pl["spell_mana"] = c.MAX_SPELL_MANA
	c.fx.append({"t": "last_stand", "p": p, "how": "on"})
	c._log("P%d: LAST STAND - win this round or fall" % p)
	var u = pl.get("ult", {})
	if not u.is_empty():
		u["uses"] = max(1, int(u.get("uses", 1)))
		u["used"] = false
		if int(u["points"]) < int(u["need"]):
			u["points"] = int(u["need"])
			c.fx.append({"t": "ult_ready", "p": p})
	if s.get("champion", false):
		_champion_returns(c, p)
	_fallen_return(c, p, int(s.get("fallen", 0)))
	for i in range(int(s.get("draw", 0))):
		c.draw_card(p)

# Your champion (and a duo's partner) takes the field: from the fallen, else from hand, else from the deck. Without a
# "lead" (battles outside adventures) the last fallen champion.
static func _champion_returns(c, p: int):
	var pl = c.players[p]
	var kinds = pl.get("lead", []).duplicate()
	if kinds.is_empty():
		for id in pl["dead"]:
			if c.card(id).get("champion", false):
				kinds = [c.db.champion_kind(id)]
	for kind in kinds:
		for zone in ["dead", "hand", "deck"]:
			var at = -1
			for i in range(pl[zone].size()):
				var id = str(pl[zone][i])
				if c.card(id).get("type", "") == "unit" and c.card(id).get("champion", false) and c.db.champion_kind(id) == kind:
					at = i   # (the last fallen: its highest form)
			if at == -1:
				continue
			if c.has_room(p) and not c._kind_in_play(p, pl[zone][at]):
				var id = pl[zone][at]
				if c.summon(p, id) != null:
					pl[zone].remove_at(at)
			break

# The strongest fallen followers rise again.
static func _fallen_return(c, p: int, count: int):
	var pl = c.players[p]
	for i in range(count):
		var best = -1
		var most = -1
		for j in range(pl["dead"].size()):
			var info = c.card(pl["dead"][j])
			if info.get("champion", false) or info.get("type", "") != "unit":
				continue
			var worth = int(info.get("power", 0)) + int(info.get("health", 0))
			if worth >= most:
				most = worth
				best = j
		if best == -1 or not c.has_room(p):
			return
		var id = pl["dead"][best]
		pl["dead"].remove_at(best)
		c.summon(p, id)

# How many times over side p's Power and damage count (1 outside its final round).
static func might(c, p: int) -> int:
	return max(1, int(c.players[p]["stand"].get("might", 2))) if c.stand_side == p else 1
