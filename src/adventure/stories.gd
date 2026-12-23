extends RefCounted
# Story events (2026-12-10, Thomas: "more events and mid-run choices, so a run has more story moments between
# battles"). No UI here; AdventureRun calls it. Two things:
#
#   story stops   - when a run starts (and on every new floor or chapter) each event stop of the run's own map either
#                   keeps its authored event (KEEP_OWN percent, never for a plain copy of a library event) or becomes a
#                   story stop: "A Story Awaits" on the map, and on arrival it deals one event from the story deck.
#   road moments  - after a normal battle win (ROAD_CHANCE percent, at most ROAD_MAX a floor, never twice in a row) a
#                   short event from the deck's "road" events opens before you return to the map.
#
# The story deck is every library event (content kind "stops", kind "event") except the Wandering Star. An event fits
# a run when its "region" is empty (a wanderer) or is the adventure's region or the region of one of the run's
# champions (the champion and its supports). Event fields read here (CONTENT_SCHEMA.md "Story events"):
#   weight (default 10), road (true: may be a road moment), road_only (only a road moment), after (a run flag the
#   event needs: the next part of a story thread), min_wins (battles won before it is dealt), story (true: dealt only
#   by this deck, never copied into maps by MapGenerator).
# Regional events are dealt twice as often as wanderers, a waiting next part of a thread four times as often. An event
# is dealt once a run. Rolls are hashes of the run's seed, floor, stop and the number of events seen, never the run's
# random stream, so seeds without story events (tests, tools, sims) play exactly as before.
#
# Story events are on when main sets state["stories"] (setting "story_events", the real game only unless a tool or
# test sets main.stories_live, like rule seasons). Guided runs and adventures with "story_events": false never get them.
const Rng = preload("res://src/engine/rng.gd")
const GuestStars = preload("res://src/adventure/guest_stars.gd")

const NAME = "A Story Awaits"
const DESCRIPTION = "Something waits on the road here, different on every journey. You will know what when you arrive."
const KEEP_OWN = 35      # percent of authored (non-library) event stops that keep their own event
const ROAD_CHANCE = 30   # percent of normal battle wins followed by a road moment
const ROAD_MAX = 3       # road moments a floor (or chapter)
const DEFAULT_WEIGHT = 10

static func on(run) -> bool:
	return bool(run.state.get("stories", false)) and not run.state.has("guided") \
		and bool(run.adventure().get("story_events", true))

static func _roll(run, salt) -> Variant:
	var s = run.state
	return Rng.new(hash("story|%s|%d|%d|%s|%s|%d" % [salt, int(s.get("seed", 0)), int(s.get("floor", 1)),
		str(s.get("adventure", "")), str(s.get("node", "")), s.get("stories_seen", []).size()]) & 0x7fffffff | 1)

# Every library event's text, to tell a plain copy of one (pack adventures, generated maps) from an authored event.
static func _library_texts(db) -> Dictionary:
	var out = {}
	for id in db.stops:
		var e = db.stops[id]
		if e.get("kind", "") == "event" and typeof(e.get("event")) == TYPE_DICTIONARY:
			out[str(e["event"].get("text", ""))] = true
	return out

# Marks the event stops of the run's current map that become story stops. Makes the run's own copy of the map.
static func place(run):
	if not on(run):
		return
	var adv = run.adventure()
	var nodes = adv.get("nodes", [])
	var library = _library_texts(run.db)
	var copy = nodes.duplicate(true)
	var changed = false
	for n in copy:
		if str(n.get("type", "")) != "event" or n.get("guest_star", false) or n.get("fixed_event", false) or n.get("story", false):
			continue
		var own = n.get("event", {})
		var plain = typeof(own) != TYPE_DICTIONARY or library.has(str(own.get("text", "")))
		var r = Rng.new(hash("story|keep|%d|%d|%s|%s" % [int(run.state.get("seed", 0)), int(run.state.get("floor", 1)),
			str(run.state.get("adventure", "")), str(n.get("id", ""))]) & 0x7fffffff | 1)
		if not plain and r.next_int(100) < KEEP_OWN:
			continue
		n["story"] = true
		n["name"] = NAME
		n["description"] = DESCRIPTION
		changed = true
	if not changed:
		return
	if run.state.has("generated"):
		var g = run.state["generated"].duplicate(false)
		g["nodes"] = copy
		run.state["generated"] = g
	else:
		run.state["map_nodes"] = copy

# The events the deck could deal now, with their weights: [[id, weight], ...] in id order.
static func candidates(run, road = false) -> Array:
	var db = run.db
	var regions = run.run_regions()
	var home = str(run.adventure().get("region", ""))
	if home != "" and not regions.has(home):
		regions.append(home)
	var seen = run.state.get("stories_seen", [])
	var flags = run.state.get("flags", [])
	var wins = int(run.state.get("stats", {}).get("wins", 0))
	var ids = db.stops.keys()
	ids.sort()
	var out = []
	for id in ids:
		var e = db.stops[id]
		if e.get("kind", "") != "event" or id == GuestStars.STOP_EVENT or seen.has(id):
			continue
		if road and not e.get("road", false):
			continue
		if not road and e.get("road_only", false):
			continue
		var region = str(e.get("region", ""))
		if region != "" and not regions.has(region):
			continue
		if str(e.get("after", "")) != "" and not flags.has(str(e["after"])):
			continue
		if wins < int(e.get("min_wins", 0)):
			continue
		var w = max(0, int(e.get("weight", DEFAULT_WEIGHT)))
		if region != "":
			w *= 2
		if str(e.get("after", "")) != "":
			w *= 4
		if w > 0:
			out.append([id, w])
	return out

static func _deal(run, road) -> String:
	var list = candidates(run, road)
	var total = 0
	for c in list:
		total += c[1]
	if total <= 0:
		return ""
	var roll = _roll(run, "road" if road else "stop").next_int(total)
	for c in list:
		roll -= c[1]
		if roll < 0:
			return c[0]
	return list[0][0]

static func _open(run, id, road):
	var e = run.db.stops[id]
	var seen = run.state.get("stories_seen", [])
	seen.append(id)
	run.state["stories_seen"] = seen
	run.state["story_now"] = {"id": id, "name": str(e.get("name", "Event")), "description": str(e.get("description", "")),
		"event": e["event"].duplicate(true), "road": road}
	run.state["status"] = "event"

# Arriving at a story stop: deals its event (or, with nothing left in the deck, the stop's own event).
static func arrive(run, n):
	run.state.erase("story_now")
	if not on(run) or typeof(n) != TYPE_DICTIONARY or not n.get("story", false):
		return
	var id = _deal(run, false)
	if id != "":
		_open(run, id, false)

# After a stop is finished: a road moment may follow a normal battle win. Returns true when one opened.
static func after_stop(run, n) -> bool:
	if not on(run) or typeof(n) != TYPE_DICTIONARY or str(n.get("type", "")) != "encounter" or run.state["status"] != "map" or run.state.has("heist"):
		return false
	if typeof(run.state.get("fight")) == TYPE_DICTIONARY:
		return false
	var key = "%d|%s" % [int(run.state.get("floor", 1)), str(n.get("id", ""))]
	var done = run.state.get("road_done", [])
	if done.has(key):
		return false
	done.append(key)
	run.state["road_done"] = done
	var floor_key = str(int(run.state.get("floor", 1)))
	var counts = run.state.get("road_count", {})
	if int(counts.get(floor_key, 0)) >= ROAD_MAX or run.state.get("road_last", false):
		run.state.erase("road_last")
		return false
	if _roll(run, "road_chance").next_int(100) >= ROAD_CHANCE:
		return false
	var id = _deal(run, true)
	if id == "":
		return false
	counts[floor_key] = int(counts.get(floor_key, 0)) + 1
	run.state["road_count"] = counts
	run.state["road_last"] = true
	_open(run, id, true)
	run._log("On the road: " + str(run.state["story_now"]["name"]))
	return true

# The event being shown: {name, description, event} of a dealt story or road moment, else the stop's own.
static func current(run) -> Dictionary:
	if typeof(run.state.get("story_now")) == TYPE_DICTIONARY:
		return run.state["story_now"]
	var n = run.current_node()
	if typeof(n) != TYPE_DICTIONARY:
		return {}
	return {"name": str(n.get("name", "Event")), "description": str(n.get("description", "")), "event": n.get("event", {}), "road": false}
