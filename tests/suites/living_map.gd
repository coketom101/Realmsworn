extends "res://tests/suite.gd"
# The living adventure map (src/ui/map_land.gd, map_movers.gd): which land a road runs through, what stands at its stops,
# that nothing blocks the way to read it, and who walks there. The pictures themselves: tests/test_map_land.py.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const Bounties = preload("res://src/progression/bounties.gd")
const MapLand = preload("res://src/ui/map_land.gd")
const MapMovers = preload("res://src/ui/map_movers.gd")
const MapView = preload("res://src/ui/map_view.gd")
const HunterUI = preload("res://src/ui/hunter_ui.gd")
const RivalUI = preload("res://src/ui/rival_ui.gd")
const Monsters = preload("res://src/adventure/monsters.gd")
const SettingsModel = preload("res://src/ui/settings_model.gd")
const EXTENT = Vector2(1000, 420)

# A small road: a start, two ways, a mid-boss and the last boss.
func _road() -> Array:
	return [{"id": "a", "type": "power", "next": ["b", "c"]}, {"id": "b", "type": "encounter", "next": ["d"], "enemy": {}}, {"id": "c", "type": "healer", "next": ["d"]},
		{"id": "d", "type": "boss", "next": ["e"], "enemy": {}}, {"id": "e", "type": "boss", "next": [], "enemy": {}}]

func _spots() -> Dictionary:
	return {"a": Vector2(90, 180), "b": Vector2(300, 100), "c": Vector2(300, 260), "d": Vector2(520, 180), "e": Vector2(760, 180)}

func _ways(nodes, centers) -> Array:
	var out = []
	for n in nodes:
		for x in n["next"]:
			out.append([centers[n["id"]], centers[x]])
	return out

func test_every_road_runs_through_a_land():
	for id in db.adventures:
		var region = str(db.adventures[id].get("region", ""))
		check(MapLand.table().has(MapLand.land_of(region)), "%s (%s) has a land to run through" % [id, region])
	check(MapLand.land_of("Frostmere") == "frostmere", "a region with paintings shows its own")
	check(MapLand.land_of("The Moonward Isles") == "moonward_isles", "... whatever its name begins with")
	check(MapLand.land_of("Greywall") != "", "a small land borrows one")
	var seen = {}
	for key in range(40):
		seen[MapLand.land_of("Nowhere At All", key)] = true
	check(seen.size() >= 4, "uncharted country is another land each run")
	completed = true

func test_places_stand_at_their_stops():
	var things = MapLand.table()["iron_dominion"]["things"]
	var nodes = _road()
	var spots = _spots()
	var plan = MapLand.plan(things, nodes, spots, _ways(nodes, spots), EXTENT, 0, 7)
	var at = {}
	for p in plan:
		if p["stop"] != "":
			at[p["stop"]] = p["kind"]
	check(at.size() == nodes.size(), "every stop has a place")
	check(at["e"] == "fort", "the last boss waits in the fortress")
	check(at["d"] != "fort", "... a mid-boss does not")
	check(at["c"] == "fire", "a healer has a camp fire")
	check(at["a"] in ["home", "gate"], "you set out from a home")
	check(str(plan) == str(MapLand.plan(things, nodes, spots, _ways(nodes, spots), EXTENT, 0, 7)), "a run's land never changes")
	check(str(plan) != str(MapLand.plan(things, nodes, spots, _ways(nodes, spots), EXTENT, 0, 8)), "another run's is another")
	var hidden = MapLand.plan(things, nodes, spots, _ways(nodes, spots), EXTENT, 0, 7, {"e": true})
	check(not hidden.any(func(p): return p["kind"] == "fort"), "the map's fog gives nothing away")
	for i in range(1, plan.size()):
		if plan[i]["at"].y < plan[i - 1]["at"].y:
			check(false, "what is nearer is drawn over what is further")
			break
	completed = true

func test_the_road_stays_clear():
	for slug in ["thornwild", "hollow_carnival", "gearhaven"]:
		for axis in [0, 1]:
			var things = MapLand.table()[slug]["things"]
			var nodes = _road()
			var spots = _spots()
			if axis == 1:
				for id in spots:
					spots[id] = Vector2(spots[id].y, 800.0 - spots[id].x)
			var ways = _ways(nodes, spots)
			var bad = 0
			var about = 0
			for p in MapLand.plan(things, nodes, spots, ways, EXTENT if axis == 0 else Vector2(420, 850), axis, 3):
				if p["stop"] != "":
					continue
				about += 1
				for id in spots:
					if Rect2(spots[id] - Vector2(50, 40), Vector2(100, 110)).has_point(p["at"]):
						bad += 1
				for w in ways:
					for q in MapView.curve(w[0], w[1], axis, 10):
						if q.distance_to(p["at"]) < 14.0:
							bad += 1
			check(about > 8, "%s: the land is not empty (%d things)" % [slug, about])
			check(bad == 0, "%s: nothing stands on a road, a stop or its name (%d)" % [slug, bad])
	completed = true

func test_far_country_moves_slower_than_the_road():
	var size = Vector2(2910, 330)
	var from = MapLand.far_place(size, 1600.0, 300.0, 0.0, 900.0)
	var to = MapLand.far_place(size, 1600.0, 300.0, 1.0, 900.0)
	check(from[0] <= 0.0 and to[0] <= from[0], "it moves the way the road does")
	check(from[0] - to[0] <= 900.0 * MapLand.DRIFT + 0.01, "... but slower")
	for page in [[1600.0, 300.0, 900.0], [2600.0, 80.0, 0.0], [600.0, 260.0, 4000.0]]:
		for moved in [0.0, 0.5, 1.0]:
			var p = MapLand.far_place(size, page[0], page[1], moved, page[2])
			check(p[0] <= 0.01 and p[0] + size.x * p[1] >= page[0] - 0.01, "it covers a page %d wide from side to side" % page[0])
	completed = true

func test_who_walks_on_the_map():
	var run = AdventureRun.new(db)
	run.start("base:adv_undercity", "base:champ_veyra", 5)
	var nodes = _road()
	nodes[1]["grudge"] = {"name": "Old Foe"}
	nodes[3]["by_day"] = {"enemy": {}}
	var who = MapMovers.haunts(run, nodes, _spots())
	check(who.map(func(w): return w["kind"]) == ["brute", "shade"], "a foe with a grudge and a night foe pace at their stops")
	check(MapMovers.haunts(run, nodes, _spots(), {"b": true}).size() == 1, "nobody is seen in the fog")
	run.state["completed"] = ["b"]
	check(MapMovers.haunts(run, nodes, _spots()).size() == 1, "a beaten foe is gone")
	nodes[4]["enemy"] = {"bounty": Bounties.data()["monsters"][0]["id"]}
	check(MapMovers.haunts(run, nodes, _spots()).any(func(w): return w["stop"] == "e" and w["kind"] == "beast"), "a hunted monster prowls at its lair")
	run.state["wild_monsters"] = true
	nodes[4]["type"] = "elite"   # they never join a boss
	nodes[4]["enemy"] = {"monster": Monsters.all()[0]["id"]}
	check(MapMovers.haunts(run, nodes, _spots()).any(func(w): return w["stop"] == "e" and w["kind"] == "beast"), "a wild monster prowls where it joins the battle")
	var span = 0.0
	for i in range(101):
		var w = MapMovers.waiting(i / 100.0)
		span = maxf(span, absf(w[0]))
		if absf(w[0]) > 1.001:
			check(false, "it stays on its beat")
			break
	check(span > 0.99, "it walks all of its beat")
	check(MapMovers.waiting(0.2)[2] == -1.0 and MapMovers.waiting(0.6)[2] == 1.0, "it looks where it goes")
	var road = MapView.curve(Vector2.ZERO, Vector2(200, 80), 0, 14)
	check(MapMovers.along(road, 0.0) == Vector2.ZERO and MapMovers.along(road, 1.0).distance_to(Vector2(200, 80)) < 0.1, "a walk starts and ends at its stops")
	completed = true

func test_hunter_and_rival_have_bodies():
	var h = HunterUI.Token.new().setup(true)
	h.embody()
	check(h.figure != null and h.figure.kind == "hunter" and h.figure.mouse_filter == Control.MOUSE_FILTER_IGNORE, "the Hunter walks, and its token still takes the tap")
	h.free()
	for side in [-1, 1]:
		var r = RivalUI.Token.new().setup("")
		r.embody(side)
		check(r.figure.look == -side and r.portrait.position.y < 0.0, "the rival looks at the stop, their portrait over their head")
		r.free()
	completed = true

func test_the_plain_map_is_still_there():
	check(SettingsModel.value({}, "living_map") == true, "the living map is on by default")
	check("living_map" in SettingsModel.TAB_KEYS["display"], "... and Reset on the Display tab knows it")
	var ui = make_ui(3)
	ui.saves.delete_run(ui.PROFILE)   # the test profile is shared: an earlier suite may have left a run in it
	ui.start_adventure("base:adv_ashen_road", "base:champ_veyra", 3)
	check(ui.screen_root.find_child("MapPan", true, false) != null, "the map opens")
	check(ui.screen_root.find_child("MapLand", true, false) == null, "without a page to draw on (or its pictures) it stays plain")
	ui.free()
	completed = true
