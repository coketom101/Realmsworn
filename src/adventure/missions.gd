extends RefCounted
# Battles with a mission (2026-12-22, Thomas: winning isn't always about the enemy Nexus). About one battle or elite
# stop in five asks for something else: hold the line, escort a caravan, stop a ritual or break a gate. Which stop, and
# which mission, is rolled from the run seed, the floor and the stop id, so it never changes during a run and needs
# nothing saved; the map marks the stop and its preview tells the mission before you choose. The numbers per road
# difficulty are in assets/missions/missions.json, the rules in src/engine/mission.gd (battle config "mission").
# A run gets them only when it started with state["missions"] (main.start_adventure, setting "missions", the real game
# or main.missions_live), so tests, tools and sims stay as they were unless they ask (simulate_adventure.gd `missions`).
# Never at bosses, the first battle, secret stops, golden foes, grudge foes, the Hunter, the road rival, in event fights, guided runs or
# adventures with "missions": false. A stop can name its own: enemy "mission" = a kind, "none", or {"kind", and any
# number of the config to change}. A stop with a mission has no portent and no living ground.
const Rng = preload("res://src/engine/rng.gd")
const Mission = preload("res://src/engine/mission.gd")
const Gilded = preload("res://src/adventure/gilded.gd")
const Recruits = preload("res://src/adventure/recruits.gd")
const Foes = preload("res://src/adventure/foes.gd")
const Spotlight = preload("res://src/adventure/spotlight.gd")
const RunStory = preload("res://src/progression/run_story.gd")
const FILE = "res://assets/missions/missions.json"
const TYPES = ["encounter", "elite"]
const NONE = "none"
const WAVE_COST = 3   # reinforcements are small followers: numbers, not strength
const TIERED = ["goal", "rounds", "nexus_percent", "wave_from", "wave_every", "health_percent", "health_min", "big_percent", "big_min", "beast_bonus"]

static var _data = null

static func data() -> Dictionary:
	if _data == null:
		var f = FileAccess.open(FILE, FileAccess.READ)
		var d = JSON.parse_string(f.get_as_text()) if f != null else null
		_data = d if typeof(d) == TYPE_DICTIONARY else {}
	return _data

static func on(run) -> bool:
	return bool(run.state.get("missions", false)) and not run.state.has("guided")

# 0: roads of 1-2 stars, 1: 3-5 stars, 2: 6-7 stars, 3: Nightmares.
static func tier(adv) -> int:
	if adv.get("nightmare", false):
		return 3
	var d = int(adv.get("difficulty", 1))
	return 0 if d <= 2 else 1 if d <= 5 else 2

# The mission of battle stop `n` on this run as its battle config, {} when it has none.
static func for_stop(run, n) -> Dictionary:
	if n == null or not on(run) or not TYPES.has(str(n.get("type", ""))) or typeof(n.get("enemy")) != TYPE_DICTIONARY:
		return {}
	var adv = run.adventure()
	if not adv.get("missions", true):
		return {}
	var enemy = run.foes().playable(n["enemy"])
	var named = n["enemy"].get("mission")
	if typeof(named) == TYPE_DICTIONARY:
		return config(run.db, adv, enemy, str(named.get("kind", "")), named)
	if named != null:
		return config(run.db, adv, enemy, str(named))
	if ["secret", "grudge", "echo", "hunter", "rival"].any(func(k): return n.has(k)) or Gilded.is_golden(run, n):
		return {}
	if ["portent", "battlefield", "giant", "monster"].any(func(k): return str(n["enemy"].get(k, NONE)) != NONE):   # it names a twist of its own
		return {}
	var key = "mission|%d|%d|%s|%s" % [int(run.state.get("seed", 0)), int(run.state.get("floor", 1)), str(run.state.get("adventure", "")), str(n.get("id", ""))]
	var roll = Rng.new(key.md5_text().substr(0, 7).hex_to_int() | 1)   # MD5, not hash(), as in portents.gd
	roll.next_int(7)
	if roll.next_int(100) >= int(data().get("chance", 0)) or Foes.opening_stops(adv, adv.get("nodes", [])).has(str(n.get("id", ""))) or not Spotlight.open_to_guests(run, n):
		return {}
	var kinds = Mission.KINDS.filter(func(k): return fits(run.db, enemy, k))
	return config(run.db, adv, enemy, str(kinds[roll.next_int(kinds.size())]))

# Card ids of the followers in an enemy's deck, a copy each.
static func followers(db, enemy) -> Array:
	var list = enemy.get("cards", db.decks.get(str(enemy.get("deck", "")), {}).get("cards", []))
	var ids = []
	if typeof(list) == TYPE_DICTIONARY:
		for id in list:
			for i in range(int(list[id])):
				ids.append(id)
	else:
		ids = list
	var out = []
	for raw in ids:
		var c = db.cards.get(db.base_of(raw), {})
		if c.get("type", "") == "unit" and not c.get("champion", false) and not c.get("loot", false):
			out.append(str(db.base_of(raw)))
	return out

# A ritual needs units to stop, and reinforcements need followers to send: a deck short of them escorts instead.
static func fits(db, enemy, kind: String) -> bool:
	if kind == "escort":
		return true
	var n = followers(db, enemy).size()
	return n >= int(data().get("need_units", 9)) if kind == "ritual" else n > 0

static func config(db, adv, enemy, kind: String, changes = {}) -> Dictionary:
	var m = data().get("missions", {}).get(kind)
	if typeof(m) != TYPE_DICTIONARY:
		return {}
	var t = tier(adv)
	var out = {"kind": kind, "name": m["name"], "won": m["won"], "lost": m["lost"], "gold": int(data()["gold"][t])}
	for k in TIERED:
		if m.has(k):
			out[k] = int(m[k][t])
	out.merge(changes, true)
	var waves = []
	for id in followers(db, enemy):
		if int(db.cards[id].get("cost", 0)) <= WAVE_COST and not waves.has(id):
			waves.append(id)
	waves.sort()
	out["waves"] = waves
	if kind == "ritual":
		out["beast"] = Recruits.captain(db, enemy)
	var every = int(out.get("wave_every", 0))
	var words = {"goal": out["goal"], "rounds": out.get("rounds", 0), "beast": str(db.cards.get(out.get("beast", ""), {}).get("name", "a beast")),
		"waves": "" if waves.is_empty() or every <= 0 else "Reinforcements join the enemy every round." if every == 1 else "Reinforcements join the enemy every %d rounds." % every}
	out["text"] = str(m["text"]).format(words).strip_edges()
	out["short"] = str(m["short"]).format(words)
	return out

# A mission done pays a little gold on top (main._on_battle_done puts it into state.combat "mission_gold").
static func after_win(run):
	var gold = int(run.state.get("combat", {}).get("mission_gold", 0))
	if gold <= 0:
		return
	run.state["gold"] += gold
	run.state["stats"]["gold_earned"] += gold
	run.state["stats"]["missions"] = int(run.state["stats"].get("missions", 0)) + 1
	RunStory.note(run.state, "mission", {"how": str(data()["missions"].get(str(run.state["combat"].get("mission_kind", "")), {}).get("story", "Won without breaking its Nexus."))})
	run._log("Mission done: %d gold" % gold)
