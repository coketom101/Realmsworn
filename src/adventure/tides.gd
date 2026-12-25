extends RefCounted
# Which adventure battles can bring a comeback goal (src/engine/turn_tide.gd, "Turn the tide"). A battle has one extra
# at most (src/adventure/spotlight.gd), so it only comes where nothing else is going on: plain battles, elites, bosses
# (between their plans) and the guests of a road. A mission, a wild monster, a golden foe, a Portent, living ground,
# Chains or a giant's parts are enough to think about.
# Only in battles that froze it on (run.state.combat "tide", main.start_run_battle, setting "turn_tide"; sims `tide`).
const Heroics = preload("res://src/engine/heroics.gd")
const Spotlight = preload("res://src/adventure/spotlight.gd")
const Giants = preload("res://src/adventure/giants.gd")
const Gilded = preload("res://src/adventure/gilded.gd")

static func on(run) -> bool:
	return bool(run.state.get("combat", {}).get("tide", false)) and not run.state.has("guided")

# May the battle at stop `n` bring one? `fight`: the battle is an event's, not the stop's own. Asked by the map as well,
# so it doesn't look at whether they are switched on.
static func fits(run, n, fight := false) -> bool:
	if n == null or run.state.has("guided"):
		return false
	if not fight and typeof(n.get("enemy")) == TYPE_DICTIONARY and not Giants.of_enemy(n["enemy"]).is_empty():
		return false
	if Spotlight.on(run) or fight:
		return Spotlight.of(run, n, fight) == Spotlight.TALK
	return run.mission_for(n).is_empty() and run.monster_for(n) == "" and run.portent_for(n) == "" and run.battlefield_for(n) == "" and not Gilded.is_golden(run, n)

# Your side's battle config "tide": today's numbers, so a saved battle keeps them.
static func config() -> Dictionary:
	return Heroics.data().get("tide", {}).duplicate(true)
