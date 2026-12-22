extends SceneTree
# The map Hunter on every road (src/adventure/map_hunter.gd): your lead at the start and how many walks it catches,
# worked out from the map alone (no battles). Run it after changing a map's stops:
# godot --headless --path . -s tools/hunter_walks.gd
# "<adventure> stars S, walk W stops, lead L: random walks caught P%"
const CardDB = preload("res://src/engine/card_db.gd")
const PackManager = preload("res://src/packs/pack_manager.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const MapHunter = preload("res://src/adventure/map_hunter.gd")

func _initialize():
	var db = CardDB.new()
	db.load_pack("res://content/base")
	PackManager.new("user://sim_no_user_packs", "res://content/packs").load_into(db)
	var ids = db.adventures.keys()
	ids.sort()
	for id in ids:
		var run = AdventureRun.new(db)
		run.start(id, db.champions.keys()[0], 1)
		run.set_hunter(true)
		var adv = run.adventure()
		var head = "%s stars %d%s, walk %d stops" % [id, int(adv.get("difficulty", 1)), " Nightmare" if adv.get("nightmare", false) else "", MapHunter.road_length(adv)]
		if not run.state.has("hunter"):
			print(head + ": no Hunter")
			continue
		var lead = MapHunter.lead(run.state)
		print("%s, lead %d: random walks caught %.0f%%" % [head, lead, 100.0 * MapHunter.catch_share(adv, lead)])
	quit()
