extends RefCounted
# Which battle stops are fought on living ground (src/engine/battlefield.gd: lanes that burn, freeze or flood).
# About a quarter of battle stops roll one, from the run seed, the floor and the stop id, so it never changes during a
# run and needs nothing saved; the map and the stop's preview show it. A stop that already has a portent never gets
# one on top (one thing to think about per battle), so turning portents off leaves more living battlefields.
# A run gets them only when it started with state["living_ground"] (main.start_adventure, setting "living_ground", the
# real game or main.ground_live), so tests, tools and sims stay as they were unless they ask (simulate_adventure.gd
# `ground`). Never in guided runs, event fights or adventures with "battlefields": false; a stop can name its own with
# enemy "battlefield" (a battlefield id, or "none").
const Rng = preload("res://src/engine/rng.gd")
const Battlefield = preload("res://src/engine/battlefield.gd")
const Portents = preload("res://src/adventure/portents.gd")
const CHANCE = 38          # percent of the battle stops without a portent (about a quarter of all with portents on)
const REGION_SHARE = 65    # percent of those that take one of the road's own region when it has any
const NONE = "none"

# The battlefield id of battle stop `n` on this run ("" when none).
static func for_stop(run, n) -> String:
	var state = run.state
	if n == null or not bool(state.get("living_ground", false)) or state.has("guided"):
		return ""
	if not ["encounter", "elite", "boss"].has(str(n.get("type", ""))):
		return ""
	var adv = run.adventure()
	if not adv.get("battlefields", true):
		return ""
	if n.get("enemy", {}).has("battlefield"):
		var named = str(n["enemy"]["battlefield"])
		return named if not Battlefield.find(named).is_empty() else ""
	if Portents.for_stop(run, n) != "":
		return ""
	# MD5, not hash(): neighbouring stop names get neighbouring hashes, which roll alike (portents.gd)
	var key = "ground|%d|%d|%s|%s" % [int(state.get("seed", 0)), int(state.get("floor", 1)), str(state.get("adventure", "")), str(n.get("id", ""))]
	var roll = Rng.new(key.md5_text().substr(0, 7).hex_to_int() | 1)
	roll.next_int(7)
	if roll.next_int(100) >= CHANCE:
		return ""
	var region = Portents.region_of(adv)
	var local = Battlefield.all().filter(func(b): return b["regions"].has(region))
	var pick_from = Battlefield.all().filter(func(b): return b["regions"].is_empty())
	if not local.is_empty() and roll.next_int(100) < REGION_SHARE:
		pick_from = local
	return str(pick_from[roll.next_int(pick_from.size())]["id"])
