extends RefCounted
# Which battle stops a wild monster joins, and which one (2026-12-22, Thomas; the battle rules are in
# src/engine/monster.gd, its look in src/ui/monster_ui.gd, the monsters in assets/monsters/monsters.json, written by
# tools/monsters_batch1.py).
# Rolled from the run seed, the floor and the stop id, so it never changes during a run and needs nothing saved; the
# map and the stop's preview show it. Only battles and elites with no other special rule can have one (one thing to
# think about per battle): never with a portent, living ground, a mission, a grudge foe, a golden foe, a giant, the
# Hunter or the road rival, never at bosses or a road's first battle, in guided runs or event fights. An adventure opts
# out with "monsters": false; a stop can name its own with enemy "monster" (a monster id, or "none").
# A run gets them only when it started with state["wild_monsters"] (main.start_adventure, setting "wild_monsters", the
# real game or main.monsters_live), so tests, tools and sims stay as they were unless they ask (simulate_adventure.gd
# `monsters`).
const PATH = "res://assets/monsters/monsters.json"
const Rng = preload("res://src/engine/rng.gd")
const Portents = preload("res://src/adventure/portents.gd")
const LivingGround = preload("res://src/adventure/living_ground.gd")
const Gilded = preload("res://src/adventure/gilded.gd")
const Foes = preload("res://src/adventure/foes.gd")
const Spotlight = preload("res://src/adventure/spotlight.gd")
const IntroFeatures = preload("res://src/progression/intro_features.gd")
const TYPES = ["encounter", "elite"]
const NONE = "none"
const REGION_SHARE = 70   # percent of the monsters that are one of the road's own, when its region has any
static var chance = -1    # percent of the free stops; -1 = the data's number (sims try others)

static var _data = {}

static func data() -> Dictionary:
	if _data.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_data = d if typeof(d) == TYPE_DICTIONARY else {"numbers": {}, "monsters": []}
	return _data

static func numbers() -> Dictionary:
	return data().get("numbers", {})

static func all() -> Array:
	return data().get("monsters", [])

static func find(id) -> Dictionary:
	for m in all():
		if m["id"] == str(id):
			return m
	return {}

# What a battle's config carries for monster `id` ({} for one that is not there): today's numbers, so a saved battle
# keeps them.
static func config(id) -> Dictionary:
	var m = find(id)
	if m.is_empty():
		return {}
	var out = {"id": m["id"], "name": m["name"], "short": m["short"], "card": m["card"], "power": m["power"], "moves": m["moves"].duplicate()}
	for k in ["share", "min", "bite", "arrives", "gold"]:
		out[k] = int(numbers().get(k, 0))
	return out

# The monster id of battle stop `n` on this run ("" when none).
static func for_stop(run, n) -> String:
	var state = run.state
	if n == null or not bool(state.get("wild_monsters", false)) or state.has("guided") or not TYPES.has(str(n.get("type", ""))):
		return ""
	var adv = run.adventure()
	var enemy = n.get("enemy", {})
	if not adv.get("monsters", true) or typeof(enemy) != TYPE_DICTIONARY:
		return ""
	if enemy.has("monster"):
		var named = find(enemy["monster"])
		return "" if named.is_empty() else str(named["id"])
	if n.has("secret") or n.has("grudge") or n.has("echo") or n.has("hunter") or n.has("rival") or str(enemy.get("giant", NONE)) != NONE:
		return ""
	if not IntroFeatures.open_in(state, "monsters"):   # a new player's first roads stay simple
		return ""
	if not run.mission_for(n).is_empty() or Gilded.is_golden(run, n):
		return ""
	var spot = Spotlight.on(run)   # one extra per battle: there the portent and the ground make way for the monster
	if not Spotlight.open_to_guests(run, n) if spot else (Portents.for_stop(run, n) != "" or LivingGround.for_stop(run, n) != ""):
		return ""
	if spot and (str(enemy.get("portent", NONE)) != NONE or str(enemy.get("battlefield", NONE)) != NONE):   # it names a twist of its own
		return ""
	# MD5, not hash(): neighbouring stop names get neighbouring hashes, which roll alike (portents.gd)
	var key = "monster|%d|%d|%s|%s" % [int(state.get("seed", 0)), int(state.get("floor", 1)), str(state.get("adventure", "")), str(n.get("id", ""))]
	var roll = Rng.new(key.md5_text().substr(0, 7).hex_to_int() | 1)
	roll.next_int(7)
	if roll.next_int(100) >= (chance if chance >= 0 else Spotlight.MONSTERS if spot else int(numbers().get("chance", 0))):
		return ""
	if Foes.opening_stops(adv, adv.get("nodes", [])).has(str(n.get("id", ""))):
		return ""
	var region = Portents.region_of(adv)
	var fits = all().filter(func(m): return run.db.powers.has(m["power"]) and run.db.cards.has(m["card"]))
	var own = fits.filter(func(m): return m["regions"].has(region))
	var from = fits.filter(func(m): return m["regions"].is_empty())
	if not own.is_empty() and roll.next_int(100) < REGION_SHARE:
		from = own
	return "" if from.is_empty() else str(from[roll.next_int(from.size())]["id"])
