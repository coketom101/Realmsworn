extends RefCounted
# Portents (2026-12-22, Thomas picked "Omens" from the spice proposal; named Portents because Omen is a keyword).
# A Portent is one battle-wide rule BOTH sides play under: the same power goes into your powers and the enemy's
# (AdventureRun.encounter_config), so "your weakest ally" means each side's own. About a third of battle stops roll
# one, from the run seed, the floor and the stop id, so it never changes during a run and needs nothing saved; the
# map's stop preview shows it before you choose. Portent powers carry "portent": {"regions": [...]} (empty = any
# road) and weight 0 (tools/portents_batch1.py); a road of a region rolls its own portents more often.
# A run gets them only when it started with state["portents"] (main.start_adventure, setting "portents", the real
# game or main.portents_live), so tests, tools and sims stay as they were unless they ask (simulate_adventure.gd
# `portents`). Never in guided runs, event fights or adventures with "portents": false; a stop can name its own
# with enemy "portent" (a power id, or "none"). On a road with one extra per battle (src/adventure/spotlight.gd) every
# battle of the Portents' own stretch has one and no other does.
const Rng = preload("res://src/engine/rng.gd")
const Spotlight = preload("res://src/adventure/spotlight.gd")
const CHANCE = 34          # percent of battle stops that roll a portent
const REGION_SHARE = 60    # percent of those that take a regional portent when the road's region has any
const NONE = "none"

# {db instance id: {"any": [...], region: [...]}}: the map asks for every stop on every redraw.
static var _pools = {}

static func pools(db) -> Dictionary:
	var key = "%d|%d" % [db.get_instance_id(), db.powers.size()]
	if _pools.has(key):
		return _pools[key]
	var out = {"any": []}
	for id in db.powers:
		var p = db.powers[id]
		var pt = p.get("portent")
		if typeof(pt) != TYPE_DICTIONARY or "^" in str(id):
			continue
		var regions = pt.get("regions", [])
		if typeof(regions) != TYPE_ARRAY or regions.is_empty():
			out["any"].append(str(id))
		else:
			for r in regions:
				if not out.has(str(r)):
					out[str(r)] = []
				out[str(r)].append(str(id))
	for k in out:
		out[k].sort()
	_pools = {key: out}   # one db at a time
	return out

# The adventure's region, with old homeland names ("Ashfall Keep", "The Rift") mapped to their region the way the
# screen backgrounds do (assets/backgrounds/backgrounds.json "aliases").
const BACKGROUNDS = "res://assets/backgrounds/backgrounds.json"
static var _aliases = null

static func region_of(adv) -> String:
	var r = str(adv.get("region", ""))
	if _aliases == null:
		_aliases = {}
		var f = FileAccess.open(BACKGROUNDS, FileAccess.READ)
		var data = JSON.parse_string(f.get_as_text()) if f != null else null
		if typeof(data) == TYPE_DICTIONARY and typeof(data.get("aliases")) == TYPE_DICTIONARY:
			_aliases = data["aliases"]
	return str(_aliases.get(r, r))

static func is_portent(db, id) -> bool:
	var p = db.powers.get(str(id))
	return typeof(p) == TYPE_DICTIONARY and typeof(p.get("portent")) == TYPE_DICTIONARY

# The portent of battle stop `n` on this run ("" when none). `fight` is the run's event fight, if any.
static func for_stop(run, n) -> String:
	var state = run.state
	if n == null or not bool(state.get("portents", false)) or state.has("guided"):
		return ""
	if not ["encounter", "elite", "boss"].has(str(n.get("type", ""))):
		return ""
	var adv = run.adventure()
	if not adv.get("portents", true):
		return ""
	var db = run.db
	if n.get("enemy", {}).has("portent"):
		var named = str(n["enemy"]["portent"])
		return named if named != NONE and is_portent(db, named) else ""
	if not run.mission_for(n).is_empty():   # a mission is rule enough (src/adventure/missions.gd)
		return ""
	# MD5, not hash(): stops named "a1", "b1" ... get neighbouring hashes, and those roll alike (whole roads of portents)
	var key = "portent|%d|%d|%s|%s" % [int(state.get("seed", 0)), int(state.get("floor", 1)), str(state.get("adventure", "")), str(n.get("id", ""))]
	var roll = Rng.new(key.md5_text().substr(0, 7).hex_to_int() | 1)
	roll.next_int(7)
	var lucky = roll.next_int(100) < CHANCE
	if not (Spotlight.has(run, n, Spotlight.PORTENT) if Spotlight.on(run) else lucky):
		return ""
	var all = pools(db)
	var local = all.get(region_of(adv), [])
	var pick_from = all["any"]
	if not local.is_empty() and (pick_from.is_empty() or roll.next_int(100) < REGION_SHARE):
		pick_from = local
	if pick_from.is_empty():
		return ""
	return str(pick_from[roll.next_int(pick_from.size())])
