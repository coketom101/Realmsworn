extends RefCounted
# Guest stars (2026-12-10, from the Path of Champions patch-notes research): another champion's star power found
# during a run. No UI here; AdventureRun calls it.
#
#   portable(db)      - the star powers that work for any champion: no self words ("I", "my", "level-up"), no
#                       owner's name, no conditions or cards tied to one champion, generic triggers only, counters
#                       that the star both writes and reads itself, no ops of one champion's own system.
#   fits(run, id)     - a portable star whose keyword and subtype hooks the run's deck can use.
#   offer_slot(run)   - a guest star for the last slot of a normal power offer (GUEST_OFFER_CHANCE percent).
#   place(run)        - turns one event stop of a new run's own map copy into the Wandering Star (GUEST_STOP_CHANCE
#                       percent; runs that share the content's map, "foes": false, are left alone).
#
# A run holds at most GUEST_MAX guest stars (they are strong: most 2-stars give a mana gem). Rolls are hashes of the
# run's seed and the stop, never the run's random stream, so maps and offers of older seeds stay as they were.
const Rng = preload("res://src/engine/rng.gd")

const POOL = "guest_stars"                    # reward pool name ({"choose": "power", "pool": "guest_stars"})
const STOP_EVENT = "base:event_wandering_star"  # the library event a run's event stop may become
const GUEST_MAX = 2
const GUEST_OFFER_CHANCE = 15   # percent of normal power offers whose last slot is a guest star
const GUEST_STOP_CHANCE = 50    # percent of runs (with an event stop) that meet the Wandering Star
const DECK_HOOK = 2             # deck cards a keyword or subtype hook needs before its star is offered

const GENERIC_TRIGGERS = ["game_start", "round_start", "round_end", "ally_summoned", "ally_attacks", "ally_blocks",
	"ally_dies", "ally_kills", "ally_strikes_nexus", "ally_survives_damage", "ally_equipped", "ally_barrier_breaks",
	"ally_countdown_completes", "enemy_dies", "enemy_plays", "enemy_draws", "enemy_frostbitten", "card_played",
	"card_drawn", "card_created", "card_discarded", "spell_cast", "you_heal", "nexus_damaged", "landmark_destroyed",
	"counter_added", "count_raised"]   # counter_added: the "every nth time" meters of tools/star_dynamic, on counters of their own
const OWNER_CONDITIONS = ["champion_on_board", "event_card_is", "holds_regalia", "surged", "played_from_edge", "took_path",
	"bribed", "on_throne"]
# Ops that only mean something inside one champion's own system (or end the game on its terms).
const OWNER_OPS = ["win_game", "din", "gambit", "unveil", "distort", "discord", "amalgam", "masquerade", "harmonize",
	"reprise", "balloon", "duel", "graft", "mark_spot", "bide", "grant_studied", "knot", "season",
	"tumble", "overcharge", "second_throne", "change_throne", "heal_throne", "rewrite", "climb", "herd", "boil_over", "arm_nexus", "nexus_strike"]

static var _cache = {}   # content_key -> sorted portable star ids (plain strings, safe to keep between tests)
static var _set = {}     # the same ids as a set

static func portable(db) -> Array:
	var key = str(db.content_key) + "|" + str(db.powers.size())
	if _cache.has(key):
		return _cache[key]
	var champ_cards = {}
	for cid in db.cards:
		var c = db.cards[cid]
		if c.get("type", "") == "champion" or c.get("champion", false) == true:
			champ_cards[cid] = true
	var out = []
	for id in db.powers:
		if is_portable(db, id, champ_cards):
			out.append(id)
	out.sort()
	_cache = {key: out}
	_set = {}
	for id in out:
		_set[id] = true
	return out

static func is_portable_id(db, id) -> bool:
	portable(db)
	return _set.has(id)

static func is_portable(db, id, champ_cards = null) -> bool:
	var p = db.powers.get(id, {})
	if str(id).contains("^") or p.get("kind", "") != "star_power" or p.has("star_set"):   # (a spare set's stars stay with it)
		return false
	var text = str(p.get("text", ""))
	var self_words = RegEx.create_from_string("(?i)\\b(I|I'm|I've|me|my|myself)\\b|level.?up")
	if self_words.search(text) != null:
		return false
	var owner = db.champions.get(str(p.get("champion", "")), {})
	var first = str(owner.get("name", "")).get_slice(" ", 0)
	if first != "" and text.contains(first):
		return false
	var found = {"bad": false, "writes": {}, "reads": {}}
	for a in p.get("abilities", []):
		if not GENERIC_TRIGGERS.has(str(a.get("trigger", ""))):
			return false
		_walk(a, found, champ_cards)
	if found["bad"]:
		return false
	# Counters must be the star's own: written and read by it, nothing else.
	for c in found["writes"]:
		if not found["reads"].has(c):
			return false
	for c in found["reads"]:
		if not found["writes"].has(c):
			return false
	return true

static func _walk(x, found, champ_cards):
	if typeof(x) == TYPE_ARRAY:
		for v in x:
			_walk(v, found, champ_cards)
		return
	if typeof(x) != TYPE_DICTIONARY:
		return
	var op = str(x.get("op", ""))
	if OWNER_OPS.has(op):
		found["bad"] = true
	if op == "" and OWNER_CONDITIONS.has(str(x.get("type", ""))):
		found["bad"] = true
	if str(x.get("target", "")) == "self":
		found["bad"] = true
	if op == "add_counter":
		found["writes"][str(x.get("counter", ""))] = true
	elif x.has("counter") and typeof(x["counter"]) == TYPE_STRING:
		found["reads"][x["counter"]] = true
	if typeof(x.get("counter_steps")) == TYPE_STRING:
		found["reads"][x["counter_steps"]] = true
	for k in x:
		var v = x[k]
		if typeof(v) == TYPE_STRING and champ_cards != null and champ_cards.has(v):
			found["bad"] = true
		elif typeof(v) == TYPE_ARRAY or typeof(v) == TYPE_DICTIONARY:
			_walk(v, found, champ_cards)

# The keywords and subtypes a star leans on (its conditions and the stacks it adds): each needs DECK_HOOK cards.
static func hooks(db, id) -> Array:
	var out = []
	_hooks(db.powers.get(id, {}).get("abilities", []), out)
	return out

static func _hooks(x, out):
	if typeof(x) == TYPE_ARRAY:
		for v in x:
			_hooks(v, out)
		return
	if typeof(x) != TYPE_DICTIONARY:
		return
	var t = str(x.get("type", ""))
	if t in ["event_unit_has_keyword", "event_unit_has_stacks"] and x.has("keyword"):
		out.append(str(x["keyword"]))
	if t == "event_card_subtype" and x.has("subtype"):
		out.append(str(x["subtype"]).to_lower())
	if str(x.get("op", "")) == "add_stacks" and x.has("keyword"):
		out.append(str(x["keyword"]))
	for k in x:
		if typeof(x[k]) in [TYPE_ARRAY, TYPE_DICTIONARY]:
			_hooks(x[k], out)

static func is_guest(run, id) -> bool:
	var p = run.db.powers.get(id, {})
	return p.get("kind", "") == "star_power" and not run.run_champions().has(str(p.get("champion", ""))) \
		and is_portable_id(run.db, id)

static func held(run) -> int:
	return run.state.get("powers", []).filter(func(id): return is_guest(run, id)).size()

static func fits(run, id, counts = {}) -> bool:
	if not is_guest(run, id) or run.holds_power(id):
		return false
	for h in hooks(run.db, id):
		if not counts.has(h):
			counts[h] = run.deck_tag_count(h)
		if counts[h] < DECK_HOOK:
			return false
	return true

# The guest stars this run may be offered now (none at GUEST_MAX).
static func pool(run) -> Array:
	if not enabled(run) or held(run) >= GUEST_MAX:
		return []
	var counts = {}   # deck tag counts, shared by every star of this pass
	return portable(run.db).filter(func(id): return fits(run, id, counts))

static func enabled(run) -> bool:
	return run.adventure().get("guest_stars", true) and not run.state.has("guided")

static func _roll(run, salt) -> Variant:
	var s = run.state
	return Rng.new(hash("guest|%s|%d|%d|%s|%s|%d" % [salt, int(s.get("seed", 0)), int(s.get("floor", 1)),
		str(s.get("adventure", "")), str(s.get("node", "")), int(s.get("stats", {}).get("powers_gained", 0))]) & 0x7fffffff | 1)

# A guest star for the last slot of a normal power offer, or "".
static func offer_slot(run, taken = []) -> String:
	var r = _roll(run, "offer")
	if r.next_int(100) >= GUEST_OFFER_CHANCE:
		return ""
	var ids = pool(run).filter(func(id): return not taken.has(id))
	if ids.is_empty():
		return ""
	return ids[r.next_int(ids.size())]

# Turns one event stop of a new run's own map into the Wandering Star (when the content has it).
static func place(run):
	if not enabled(run) or not run.db.stops.has(STOP_EVENT):
		return
	var adv = run.adventure()
	var nodes = adv.get("nodes", [])
	# Only maps the run already keeps a copy of (foes cast, generated maps): an adventure with "foes": false shares
	# the content's map, and tests and tools that edit that adventure after the start rely on the sharing.
	if not run.state.has("generated") and is_same(nodes, run.db.adventures[run.state["adventure"]].get("nodes", null)):
		return
	var spots = []
	for i in range(nodes.size()):
		if str(nodes[i].get("type", "")) == "event":
			spots.append(i)
	if spots.is_empty():
		return
	var r = _roll(run, "stop")
	if r.next_int(100) >= GUEST_STOP_CHANCE:
		return
	var at = spots[r.next_int(spots.size())]
	var e = run.db.stops[STOP_EVENT]
	var copy = nodes.duplicate(true)
	copy[at]["name"] = e.get("name", "The Wandering Star")
	copy[at]["description"] = e.get("description", "")
	copy[at]["event"] = e["event"].duplicate(true)
	copy[at]["guest_star"] = true
	if run.state.has("generated"):
		var g = run.state["generated"].duplicate(false)
		g["nodes"] = copy
		run.state["generated"] = g
	else:
		run.state["map_nodes"] = copy
