extends RefCounted
# Champion Ladder (2026-12-10, idea 3 of the patch-notes research): a mode of kind "ladder" with a month of short
# fights. Each rung is a small map (a starting power, one or two battles, a boss) built from the month and the rung
# number, so everyone's rung 12 this month is the same. Each champion may climb it `uses` times a month, win or lose;
# a win moves you up a rung, a loss only counts against your record. Rungs listed in "milestones" pay extra on top of
# the rung's own "rung_rewards" (the reward rides in the rung's map, so Progression.apply_run pays it once). Every
# `ramp.every` rungs the enemies get `ramp.enemy_nexus` more Nexus, every `ramp.difficulty_every` rungs the map draws
# its boss from harder adventures, and from `ramp.hard_from` they play on Hard.
# No UI here; Modes calls it. The month's progress lives in the mode's record: record["ladder"] =
# {"key": month key, "rung": rungs cleared, "uses": {champion: climbs}, "losses": n}; record["ladder_best"] keeps the
# best month (most rungs, then fewest losses).

static func cfg(m) -> Dictionary:
	return {"rungs": int(m.get("rungs", 40)), "uses": int(m.get("uses", 3))}

# This month's ladder (a fresh one when the month changed).
static func state(r, key) -> Dictionary:
	var s = r.get("ladder", {})
	if typeof(s) != TYPE_DICTIONARY or str(s.get("key", "")) != key:
		s = {"key": key, "rung": 0, "uses": {}, "losses": 0}
		r["ladder"] = s
	return s

static func uses_left(m, s, champ) -> int:
	return max(0, cfg(m)["uses"] - int(s.get("uses", {}).get(champ, 0)))

static func done(m, s) -> bool:
	return int(s.get("rung", 0)) >= cfg(m)["rungs"]

# Milestone rungs (numbers, ascending) and the reward of reaching one.
static func milestones(m) -> Array:
	var out = []
	for k in m.get("milestones", {}):
		out.append(int(k))
	out.sort()
	return out

static func next_milestone(m, s) -> int:
	for n in milestones(m):
		if n > int(s.get("rung", 0)):
			return n
	return 0

# What winning rung `index` (0-based) pays: the rung reward, plus a milestone's when index + 1 is one.
static func rewards(m, index) -> Dictionary:
	var win = m.get("rung_rewards", {}).get("win", {}).duplicate(true)
	var extra = m.get("milestones", {}).get(str(index + 1), {})
	for k in extra:
		win[k] = int(win.get(k, 0)) + int(extra[k])
	return {"win": win, "loss": m.get("rung_rewards", {}).get("loss", {}).duplicate(true)}

# The map difficulty of rung `index` (0-based): the mode's own, one higher every `ramp.difficulty_every` rungs (to 5).
static func difficulty(m, index) -> int:
	var every = int(m.get("ramp", {}).get("difficulty_every", 0))
	var d = int(m.get("difficulty", 2)) + (index / every if every > 0 else 0)
	return clamp(d, 1, 5)

# The rules a rung adds: more enemy Nexus every few rungs, Hard enemies near the top.
static func rung_rules(m, index) -> Dictionary:
	var ramp = m.get("ramp", {})
	var steps = index / max(1, int(ramp.get("every", 10)))
	var mut = {}
	if steps > 0 and int(ramp.get("enemy_nexus", 0)) > 0:
		mut["enemy_nexus"] = steps * int(ramp["enemy_nexus"])
	if ramp.has("hard_from") and index + 1 >= int(ramp["hard_from"]):
		mut["ai_level"] = "hard"
	return {"mutators": mut} if not mut.is_empty() else {}

# A run of this mode finished: a win climbs a rung, a loss is counted.
static func record_result(m, s, won):
	if won and not done(m, s):
		s["rung"] = int(s.get("rung", 0)) + 1
	elif not won:
		s["losses"] = int(s.get("losses", 0)) + 1

static func better(a, b) -> bool:
	if b.is_empty():
		return true
	if int(a.get("rung", 0)) != int(b.get("rung", 0)):
		return int(a.get("rung", 0)) > int(b.get("rung", 0))
	return int(a.get("losses", 0)) < int(b.get("losses", 0))

# One line for the modes screen.
static func summary(m, s) -> String:
	var c = cfg(m)
	var line = "Rung %d of %d   -   %d loss%s" % [int(s.get("rung", 0)), c["rungs"], int(s.get("losses", 0)), "" if int(s.get("losses", 0)) == 1 else "es"]
	var nxt = next_milestone(m, s)
	if nxt > 0:
		line += "   -   next reward at rung %d" % nxt
	elif done(m, s):
		line += "   -   top of the ladder!"
	return line
