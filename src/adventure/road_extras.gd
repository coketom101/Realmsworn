extends RefCounted
# Who turns up on a road (2026-12-25, Thomas: a rival, a Hunter, a grudge foe and an Echo could all come at once; one or
# two an adventure, so each feels special). Everything that is ready for the road is a card in one small deal:
#   - One comes. A road of LONG_ROAD stops or more (5 stars and up, Nightmares) has a second one SECOND percent of the time.
#   - Two are never of one kind: at most one that travels (the rival, the Hunter) and one that stands at a stop of the
#     map (the grudge foe, the Echo).
#   - Whoever came on your last road stays away on this one, and the longer one has stayed away the likelier it is to
#     come. A feature that has just opened has never come, so it is likely to be next.
# main._deal_extras() asks who is ready (settings, features opened, Grudges.ready, Echoes.ready, the chasers' fits),
# deals and places them. The roll is an MD5 hash of the run seed, never the run's random stream. A shared run code
# carries who travels as its rival and hunter flags; grudge foes and Echoes belong to a profile and stay out of it.
# profile["road_extras"]: {id: roads since it last came, at most MOST_WAIT; missing = never yet}.
const MapHunter = preload("res://src/adventure/map_hunter.gd")
const Rng = preload("res://src/engine/rng.gd")

const KINDS = {"grudge": "stands", "echo": "stands", "rival": "travels", "hunter": "travels"}
const LONG_ROAD = 20         # stops on the shortest walk to the end (MapHunter.road_length)
const SECOND = 50
const MOST_WAIT = 4          # each road of waiting doubles the odds, up to here

# Can a chaser come in this run? Endless floors and world chapters grow longer and harder than the first map.
static func chases(run, fits: bool) -> bool:
	return fits or str(run.state.get("mode", "")) == "endless" or run.state.has("world")

static func waited(profile, id: String) -> int:
	return clampi(int(profile.get("road_extras", {}).get(id, MOST_WAIT)), 0, MOST_WAIT)

# Who comes on this road, out of the ids in `ready` (0 to 2 of them). Nothing is written down: note() does that.
static func deal(run, ready: Array, profile) -> Array:
	var dice = Rng.new(("extras|%d|%s" % [int(run.state.get("seed", 0)), str(run.state.get("adventure", ""))]).md5_text().substr(0, 7).hex_to_int() | 1)
	var two = dice.next_int(100) < SECOND and MapHunter.road_length(run.adventure()) >= LONG_ROAD
	var left = KINDS.keys().filter(func(id): return ready.has(id) and waited(profile, id) > 0)
	var out = []
	while not left.is_empty() and out.size() < (2 if two else 1):
		var bag = []
		for id in left:
			for i in range(1 << waited(profile, id)):
				bag.append(id)
		var id = bag[dice.next_int(bag.size())]
		out.append(id)
		left = left.filter(func(other): return KINDS[other] != KINDS[id])
	return out

# One more road for everybody, none for those who came.
static func note(profile, came: Array) -> void:
	var out = {}
	for id in KINDS:
		out[id] = 0 if came.has(id) else min(MOST_WAIT, waited(profile, id) + 1)
	profile["road_extras"] = out
