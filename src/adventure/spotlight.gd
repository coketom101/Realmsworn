extends RefCounted
# One extra per battle (2026-12-25, Thomas: battles had too much going on at once). Chains, Portents and living ground
# used to be able to turn up in the same battle as speech bubbles, all along a road. Now a road is divided into
# stretches of battles, and each stretch has one extra in the spotlight:
#  - The first stretch is plain: champions talk (speech bubbles) and nothing else is going on.
#  - Then Chains, Portents and living ground take a stretch each, in an order rolled from the run seed. A short road
#    has room for fewer of them (MIN_STRETCH battle stops each), so the next road brings the others.
#  - Bosses, giants, grudge foes, Echoes, the rival and the Hunter are plain ground too: they talk, and that is enough.
#  - A mission, a wild monster or a golden foe can still take over a single battle after the first stretch. That battle
#    then has nothing else.
# Ultimates, last stands and what the enemy itself brings (its effects, the night, a trial) are not extras.
# A run has it only when main turned it on (AdventureRun.set_spotlight, the real game or main.spotlight_live), so runs
# from before, tests, tools and sims stay as they were unless they ask (simulate_adventure.gd `spotlight`).
# state["spotlight"] = {"chains": Ultimates and Chains are switched on}. Everything else is worked out from the seed.
const Rng = preload("res://src/engine/rng.gd")
const DayNight = preload("res://src/adventure/day_night.gd")
const Gilded = preload("res://src/adventure/gilded.gd")

const TALK = "talk"
const CHAINS = "chains"
const PORTENT = "portent"
const GROUND = "ground"
const MIN_STRETCH = 2       # battle stops (columns of the map) each stretch has at least
const BATTLES = ["encounter", "elite"]
const GUESTS = ["secret", "grudge", "echo", "hunter", "rival", "risk"]
# Percent of the battles after the first stretch that a wild monster joins. (Monsters.numbers "chance" is of the few
# stops that the other extras used to leave free.)
static var MONSTERS = 20

static var _kept = {"key": "", "stretches": {}}   # the map asks for every stop on every redraw

static func on(run) -> bool:
	return typeof(run.state.get("spotlight")) == TYPE_DICTIONARY and not run.state.has("guided")

# The extras this road can have, in the order it brings them.
static func order(run) -> Array:
	var state = run.state
	var adv = run.adventure()
	var kinds = []
	if state["spotlight"].get("chains", true):
		kinds.append(CHAINS)
	if state.get("portents", false) and adv.get("portents", true):
		kinds.append(PORTENT)
	if state.get("living_ground", false) and adv.get("battlefields", true):
		kinds.append(GROUND)
	# MD5, not hash(): neighbouring seeds get neighbouring hashes, which roll alike (portents.gd)
	var roll = Rng.new(_key(run).md5_text().substr(0, 7).hex_to_int() | 1)
	roll.next_int(7)
	var out = []
	while not kinds.is_empty():
		out.append(kinds.pop_at(roll.next_int(kinds.size())))
	return out

static func _key(run) -> String:
	return "spotlight|%d|%d|%s" % [int(run.state.get("seed", 0)), int(run.state.get("floor", 1)), str(run.state.get("adventure", ""))]

# {battle stop id: the extra of its stretch} for this road (without bosses and guests, which have none).
static func stretches(run) -> Dictionary:
	var nodes = run.adventure().get("nodes", [])
	var state = run.state
	var key = "%s|%d|%s|%s|%s|%d" % [_key(run), nodes.size(), str(state["spotlight"]), str(state.get("portents")), str(state.get("living_ground")), run.db.get_instance_id()]
	if _kept["key"] == key:
		return _kept["stretches"]
	var at = DayNight.columns(run.adventure())
	var columns = []
	for n in nodes:
		var c = int(at.get(str(n["id"]), -1))
		if BATTLES.has(str(n.get("type", ""))) and c >= 0 and not columns.has(c):
			columns.append(c)
	columns.sort()
	var parts = [TALK] + order(run)
	parts = parts.slice(0, max(1, columns.size() / MIN_STRETCH))
	var out = {}
	for n in nodes:
		var i = columns.find(int(at.get(str(n["id"]), -1)))
		if BATTLES.has(str(n.get("type", ""))) and i >= 0:
			out[str(n["id"])] = parts[i * parts.size() / columns.size()]
	_kept = {"key": key, "stretches": out}
	return out

# What the stretch of road around battle stop `n` is about. Its battle has it unless something took it over (`of`).
static func stretch(run, n) -> String:
	if not BATTLES.has(str(n.get("type", ""))) or GUESTS.any(func(k): return n.has(k)):
		return TALK
	return stretches(run).get(str(n.get("id", "")), TALK)

# May a mission or a monster take over this battle? Not on the first stretch, and only on a road's own stops.
static func open_to_guests(run, n) -> bool:
	return not on(run) or stretch(run, n) != TALK or stretches(run).values().all(func(s): return s == TALK)

# Does the extra `kind` have battle stop `n`? (Portents and LivingGround ask it before they roll which one it is.)
static func has(run, n, kind: String) -> bool:
	return stretch(run, n) == kind and run.mission_for(n).is_empty() and run.monster_for(n) == "" and not Gilded.is_golden(run, n)

# The one extra of a battle stop: TALK, CHAINS, PORTENT, GROUND, "mission", "monster" or "golden". `fight`: the battle
# is an event's, not the stop's own.
static func of(run, n, fight := false) -> String:
	if n == null or fight:
		return TALK
	if not run.mission_for(n).is_empty():
		return "mission"
	if run.monster_for(n) != "":
		return "monster"
	if Gilded.is_golden(run, n):
		return "golden"
	if run.portent_for(n) != "":
		return PORTENT
	if run.battlefield_for(n) != "":
		return GROUND
	return CHAINS if stretch(run, n) == CHAINS else TALK

# Do both sides chain their cards in this battle?
static func chains(run, n, fight := false) -> bool:
	return not on(run) or of(run, n, fight) == CHAINS

# Do champions and bosses speak in this battle?
static func talks(run, n, fight := false) -> bool:
	return not on(run) or of(run, n, fight) == TALK
