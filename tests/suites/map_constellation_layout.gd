extends "res://tests/suite.gd"
# Map and constellation layout (2026-12-07, Thomas: "changing the layout of adventure node and star powers fit a
# constellation around the champion art work"): the star chart rings the champion's picture, the map's stops are
# sorted so roads cross as little as possible, and a map that fits its panel sits in the middle.
const StarChart = preload("res://src/ui/star_chart.gd")
const MapLayout = preload("res://src/adventure/map_layout.gd")
const MapPan = preload("res://src/ui/map_pan.gd")
const NodeButton = preload("res://src/ui/node_button.gd")
const AdventureScreens = preload("res://src/ui/adventure_screens.gd")

func _all(n, out):
	out.append(n)
	for c in n.get_children():
		_all(c, out)
	return out

# The screen showing now (old pages wait for queue_free outside the scene tree).
func _page(ui):
	return ui.screen_root.get_child(ui.screen_root.get_child_count() - 1)

func _default_constellation(champ):
	for c in db.constellations.values():
		if c["champion"] == champ and c.get("default", true):
			return c
	return {}

func test_star_chart_rings_the_champion_picture():
	var con = _default_constellation("base:champ_veyra")
	for room in [Vector2(1060, 620), Vector2(1390, 620), StarChart.MIN_SIZE]:
		var plan = StarChart.layout(con["nodes"], room)
		var pts = plan["points"]
		check(pts.size() == con["nodes"].size(), "every star has a place")
		var c = plan["centre"]
		var portrait = plan["portrait"]
		var prev_angle = -INF
		for star in range(1, 7):
			var id = ""
			for n in con["nodes"]:
				if n.get("kind") == "star" and int(n.get("star", 0)) == star:
					id = n["id"]
			var d = pts[id] - c
			var ang = atan2(d.x, -d.y)   # 0 at the top, growing clockwise
			check(ang > prev_angle, "%d stars comes after %d stars going round the picture" % [star, star - 1])
			prev_angle = ang
		for id in pts:
			var p = pts[id]
			check(Rect2(Vector2.ZERO, room).grow(-20).has_point(p), "%s stays inside the chart (%s in %s)" % [id, p, room])
			var off = (p - portrait.get_center()) / (portrait.size / 2.0 + Vector2(StarChart.STAR_R, StarChart.STAR_R))
			check(off.length() > 1.0, "%s does not cover the champion's picture" % id)
			for other in pts:
				if other != id:
					check(p.distance_to(pts[other]) > StarChart.STAR_R * 2.4, "%s and %s keep apart" % [id, other])
		var top = pts["s3"]
		check(plan["above"]["s3"] and not plan["above"]["s1"], "upper stars name themselves above the orb, lower ones below")
		check(portrait.get_center().x == c.x and top.y < portrait.position.y + 20, "the picture sits in the middle of the ring")
	completed = true

func test_star_chart_places_odd_constellations():
	var nodes = []
	for i in range(10):
		nodes.append({"id": "m%d" % i, "kind": "star", "star": i + 1, "requires": ["m%d" % (i - 1)] if i > 0 else []})
	nodes.append({"id": "loose", "kind": "bonus", "requires": []})
	nodes.append({"id": "chain", "kind": "bonus", "requires": ["loose"]})
	var plan = StarChart.layout(nodes, Vector2(1000, 600))
	check(plan["points"].size() == 12, "a big custom constellation places every star")
	check(StarChart.layout([], Vector2(800, 500))["points"].is_empty(), "an empty one places nothing")
	completed = true

func test_constellation_screen_selects_then_unlocks():
	var ui = make_ui(81)
	ui.saves.save("star_chart", ui.saves.new_profile("star_chart"))   # a fresh profile: nothing unlocked yet
	ui.use_profile("star_chart")
	ui.saves.delete_run(ui.PROFILE)
	var champ = "base:champ_veyra"
	var con = ui.progression.active_constellation(champ)
	ui.progression.add_currency(ui.progression.currency_key(champ, "fragments"), 500)
	ui.menus.show_constellation(champ)
	var stars = {}
	var chart = null
	for n in _all(_page(ui), []):
		if n is NodeButton:
			stars[n.name] = n
		if n is StarChart:
			chart = n
	check(chart != null and stars.size() == 11, "the chart holds all eleven stars: %d" % stars.size())
	var sel = stars.keys().filter(func(k): return stars[k].selected).map(func(k): return str(k))
	check(sel == ["Star_s1"] and ui.menus.star_selected[champ] == "s1", "it opens on the next star you can take: %s" % [sel])
	var unlock = _page(ui).find_child("UnlockStar", true, false)
	check(unlock != null and not unlock.disabled, "the details panel offers to unlock it")
	ui.menus._on_star(champ, con, "s1")   # pressing the shown star again unlocks it
	check(ui.progression.node_unlocked(con, "s1"), "pressing the shown star again unlocks it")
	ui.menus._on_star(champ, con, "s3")   # a star you cannot take yet: shown, not unlocked
	check(not ui.progression.node_unlocked(con, "s3") and ui.menus.star_selected[champ] == "s3", "pressing another star only shows it")
	unlock = _page(ui).find_child("UnlockStar", true, false)
	check(unlock != null and unlock.disabled, "and its unlock button waits for the stars before it")
	ui.menus._on_star(champ, con, "s2")
	_page(ui).find_child("UnlockStar", true, false).pressed.emit()
	check(ui.progression.node_unlocked(con, "s2"), "the Unlock button unlocks the shown star")
	completed = true

func test_map_layout_crosses_less_and_keeps_columns():
	var adv = db.adventures["base:adv_ashen_road"]
	var nodes = adv["nodes"].filter(func(n): return not n.has("secret"))
	var spots = MapLayout.arrange(nodes, adv)
	var old_lanes = {}
	for n in nodes:
		old_lanes[n["id"]] = float(n.get("y", 0))
		check(int(spots[n["id"]].x) == int(n["x"]), "%s stays in its column" % n["id"])
	check(MapLayout.crossings(nodes, _lane_only(spots)) <= MapLayout.crossings(nodes, old_lanes), "roads cross no more than before")
	# every column is centred on the road's middle line, one lane apart
	var cols = {}
	for id in spots:
		var x = int(spots[id].x)
		if not cols.has(x):
			cols[x] = []
		cols[x].append(spots[id].y)
	for x in cols:
		var sum = 0.0
		for y in cols[x]:
			sum += y
		check(is_zero_approx(sum), "column %d is centred" % x)
	var trader = spots["wf_trader"]
	check(abs(trader.y) <= 1.0, "the trader sits beside the road, not far under it (lane %s)" % trader.y)
	var hand = {"id": "custom:my_map", "nodes": []}
	var placed = MapLayout.arrange([{"id": "a", "x": 0, "y": 3, "next": []}, {"id": "b", "x": 1, "y": 5, "next": []}], hand)
	check(placed["a"] == Vector2(0, -1) and placed["b"] == Vector2(1, 1), "a hand-placed studio map keeps its rows")
	completed = true

func _lane_only(spots):
	var out = {}
	for id in spots:
		out[id] = spots[id].y
	return out

func test_map_stops_never_overlap():
	for aid in ["base:adv_ashen_road", "base:adv_nightmare_crown"]:
		var adv = db.adventures[aid]
		for dir in ["across", "up"]:
			var centers = AdventureScreens.map_centers_for(adv["nodes"], adv, dir)
			var ids = centers.keys()
			var close = 0
			for i in range(ids.size()):
				for j in range(i + 1, ids.size()):
					var d = (centers[ids[i]] - centers[ids[j]]).abs()
					if d.x < AdventureScreens.NODE_SIZE.x and d.y < AdventureScreens.NODE_SIZE.y:
						close += 1
				check(centers[ids[i]].x > 0 and centers[ids[i]].y > 0, "stops sit inside the map")
			check(close == 0, "%s (%s): no two stops overlap (%d)" % [aid, dir, close])
	completed = true

func test_small_map_sits_in_the_middle():
	var pan = MapPan.new()
	pan.view_override = Vector2(1000, 600)
	var content = Control.new()
	pan.set_content(content, Vector2(400, 200))
	pan.zoom = 1.0
	pan._place()
	check(pan.lead() == Vector2(300, 200) and content.position == Vector2(300, 200), "a map smaller than its panel is centred: %s" % content.position)
	content = Control.new()
	pan.set_content(content, Vector2(1600, 300))
	pan._place()
	check(pan.lead() == Vector2(0, 150), "only the axis with room to spare is centred")
	var before = (Vector2(500, 300) - pan.offset - pan.lead()) / pan.zoom
	pan.zoom_at(Vector2(500, 300), 1.2)
	check(((Vector2(500, 300) - pan.offset - pan.lead()) / pan.zoom).distance_to(before) < 0.5 or pan.lead().y == 0.0, "zooming keeps the point under the pointer")
	pan.free()
	completed = true
