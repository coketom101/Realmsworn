extends "res://tests/suite.gd"
# Save safety for the gameplay overhaul (Phase 0): a run keeps the map it started with, so content updates that
# change an adventure's stops can't break a run in progress, and a battle keeps the rules version it started with,
# so saved battles and match replays rebuild from their moves under the same rules.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const SaveSystem = preload("res://src/save/save_system.gd")

const ADV = "base:adv_ashen_road"

# As a save file does it: JSON, then whole numbers back to ints (SaveSystem._ints).
func _json_round_trip(state):
	return SaveSystem.new()._ints(JSON.parse_string(JSON.stringify(state)))

# Foes and mid-boss pools off, so the run's map starts the same as the content's (a rolled foe or pooled boss makes
# the run's map its own at once).
func _fresh_run():
	var run = AdventureRun.new(db)
	db.adventures[ADV]["foes"] = false
	db.adventures[ADV]["boss_pool"] = false
	run.start(ADV, db.champions.keys()[0], 7)
	db.adventures[ADV].erase("foes")
	db.adventures[ADV].erase("boss_pool")
	return run

func test_run_keeps_its_map():
	var run = _fresh_run()
	check(run.state.has("map_nodes"), "a new run keeps its map")
	check(is_same(run.adventure(), db.adventures[ADV]), "while the content's map is unchanged, the content entry is used")
	var first = run.available_nodes()
	check(not first.is_empty(), "the map has a first stop")
	# A content update replaces the adventure with one whose stops are all renamed.
	var saved = _json_round_trip(run.state)
	var original = db.adventures[ADV]
	var changed = original.duplicate(true)
	for n in changed["nodes"]:
		n["id"] = "new_" + str(n["id"])
		n["next"] = (n.get("next", []) as Array).map(func(x): return "new_" + str(x))
	changed["name"] = "Renamed Road"
	db.adventures[ADV] = changed
	var resumed = AdventureRun.new(db, saved)
	check(resumed.node(str(first[0])) != null, "the resumed run still finds its own stops")
	check(resumed.adventure()["name"] == "Renamed Road", "everything else comes from the content")
	check(is_same(resumed.adventure(), resumed.adventure()), "the merged adventure is built once")
	db.adventures[ADV] = original
	check(is_same(resumed.adventure(), original), "back on the same map, the content entry is shared again")
	completed = true

func test_old_save_freezes_on_load():
	var run = _fresh_run()
	var saved = _json_round_trip(run.state)
	saved.erase("map_nodes")   # a save from before maps were kept
	var resumed = AdventureRun.new(db, saved)
	check(resumed.state.has("map_nodes"), "an old save keeps the map it is loaded with")
	check(resumed.state["map_nodes"].size() == db.adventures[ADV]["nodes"].size(), "with every stop")
	completed = true

func test_generated_runs_unchanged():
	var run = AdventureRun.new(db)
	var gen = db.adventures[ADV].duplicate(true)
	gen["id"] = "test:generated"
	run.start(gen, db.champions.keys()[0], 3)
	check(not run.state.has("map_nodes"), "generated maps are already in the save")
	check(is_same(run.adventure(), run.state["generated"]), "and are used as before")
	completed = true

func test_rules_version():
	check(Combat.RULES >= 1, "there is a rules version")
	var g = make_game()
	check(g.rules == 1, "a battle config without a rules version plays rules 1")
	var c = g.clone()
	check(c.rules == g.rules, "look-ahead copies keep the rules version")
	var g2 = Combat.new(db, 5)
	var cfg = db.encounters[db.encounters.keys()[0]].duplicate(true)
	cfg["rules"] = 999
	g2.setup(cfg)
	check(g2.rules == Combat.RULES, "a rules version from the future is clamped to this build's")
	check(g2.rules_at_least(1), "rules_at_least")
	var run = _fresh_run()
	run.state["combat"] = {"seed": 1, "history": [], "rules": 1}
	# encounter_config needs a battle stop; any battle stop of the map will do.
	for n in run.adventure()["nodes"]:
		if n["type"] in AdventureRun.COMBAT_TYPES:
			run.state["node"] = n["id"]
			break
	check(int(run.encounter_config().get("rules", 0)) == 1, "a run battle passes its frozen rules version on")
	completed = true
