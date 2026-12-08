extends RefCounted
# The Adventures page's painted maps (Thomas, 2026-12-08: "this is the design i am after", PoC-style world map).
# Data: assets/maps/world_maps.json (maps -> places with a picture position and the adventure regions or ids shown
# there). Pure: given the adventures a champion can play, it says which place each one sits at, which maps have any,
# and how far the champion has come. Adventures no place lists go to OTHER (the page lists them on a side tile), so a
# new pack's adventure is never lost before its map pin exists.
const FILE = "res://assets/maps/world_maps.json"
const OTHER = "other"

static var _data = null

static func data() -> Dictionary:
	if _data == null:
		_data = {"maps": []}
		var f = FileAccess.open(FILE, FileAccess.READ)
		if f != null:
			var parsed = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				_data = parsed
	return _data

static func maps() -> Array:
	return data().get("maps", [])

static func map_of(map_id) -> Dictionary:
	for m in maps():
		if m["id"] == map_id:
			return m
	return {}

# The place an adventure sits at: {map, place} ids, or {map: "", place: OTHER}.
static func place_of(adv_id, adv: Dictionary) -> Dictionary:
	var region = str(adv.get("region", ""))
	for m in maps():
		for p in m.get("places", []):
			if p.get("adventures", []).has(adv_id):
				return {"map": m["id"], "place": p["id"]}
	for m in maps():
		for p in m.get("places", []):
			if region != "" and p.get("regions", []).has(region):
				return {"map": m["id"], "place": p["id"]}
	return {"map": "", "place": OTHER}

# {place id: [adventure ids in the order given]} for a list of adventure ids (normal and Nightmares together).
static func group(adventures: Dictionary, ids: Array) -> Dictionary:
	var out = {}
	for aid in ids:
		if not adventures.has(aid):
			continue
		var at = place_of(aid, adventures[aid])
		if not out.has(at["place"]):
			out[at["place"]] = []
		out[at["place"]].append(aid)
	return out

# The maps that have at least one of these adventures, in the file's order.
static func maps_with(adventures: Dictionary, ids: Array) -> Array:
	var g = group(adventures, ids)
	var out = []
	for m in maps():
		if m.get("places", []).any(func(p): return g.has(p["id"])):
			out.append(m["id"])
	return out

# The map an adventure is drawn on ("" for OTHER).
static func map_for(adv_id, adv: Dictionary) -> String:
	return place_of(adv_id, adv)["map"]

# [done, total] over a list of adventure ids: done = won at least once (profile adventures.completed).
static func progress(ids: Array, completed: Dictionary) -> Array:
	var done = ids.filter(func(a): return int(completed.get(a, 0)) > 0).size()
	return [done, ids.size()]

static func place(map_id, place_id) -> Dictionary:
	for p in map_of(map_id).get("places", []):
		if p["id"] == place_id:
			return p
	return {}
