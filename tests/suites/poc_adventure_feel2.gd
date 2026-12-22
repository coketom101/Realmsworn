extends "res://tests/suite.gd"
# PoC look and feel, part 6 (2026-12-06): full-screen rewards (big cards, power medallions that turn over), scene
# backdrops for events, healers and traders, the shop's market stall with the deck in its drawer, the champion token
# walking to a stop, and the end-of-run XP bar filling through every level reached.
const RewardFeel = preload("res://src/ui/reward_feel.gd")
const RewardReveal = preload("res://src/ui/reward_reveal.gd")
const SceneBackdrop = preload("res://src/ui/scene_backdrop.gd")
const AdventureFeel = preload("res://src/ui/adventure_feel.gd")
const AdventureScreens = preload("res://src/ui/adventure_screens.gd")

func _newest(ui, name) -> Variant:
	var all = ui.screen_root.find_children(name, "", true, false).filter(func(n): return not n.is_queued_for_deletion())
	return null if all.is_empty() else all[-1]

func _run_ui(seed_value = 316):
	var ui = make_ui(72)
	ui.saves.delete_run(ui.PROFILE)
	ui.start_adventure("base:adv_ashen_road", "base:champ_veyra", seed_value)
	ui.show_run()
	if ui.run.state["status"] == "reward":   # the opening power
		ui.run.choose_reward(0)
		ui.show_run()
	return ui

func _offer(ui, kind, count):
	ui.run.state["status"] = "map"
	ui.run.state["node"] = ui.run.adventure()["nodes"][0]["id"]
	ui.run._grant({"choose": kind, "count": count})
	ui.show_run()

func test_reward_sizes():
	check(RewardFeel.uses_medallion("power") and RewardFeel.uses_medallion("relic"), "powers and relics are medallions")
	check(not RewardFeel.uses_medallion("card") and not RewardFeel.uses_medallion("champion"), "cards and champions are not")
	var base = Vector2(204, 286)
	var g = RewardFeel.grow("card", 3, Vector2(1300, 500), base)
	check(g > 1.0 and g <= RewardFeel.GROW_MAX, "three cards on a roomy page are drawn bigger (%.2f)" % g)
	check(base.y * g <= 500 - 14 + 0.5 and (base.x * 3 * g + RewardFeel.GAP * 2) <= 1300 + 0.5, "and still fit it")
	check(RewardFeel.grow("card", 3, Vector2(5000, 5000), base) == RewardFeel.GROW_MAX, "never past the largest size")
	check(RewardFeel.grow("card", 4, Vector2(600, 300), base) == 1.0, "a tight page never grows them")
	check(RewardFeel.grow("champion", 3, Vector2(5000, 5000), base) == 1.0, "framed kinds keep their size")
	completed = true

func test_card_reward_fills_the_page():
	var ui = _run_ui()
	var a = ui.adventure_ui
	_offer(ui, "card", 3)
	check(ui.run.state["status"] == "reward", "a card reward")
	check(a.reward_grow > 1.0, "the cards are drawn bigger than before on a full page (%.2f)" % a.reward_grow)
	var row = _newest(ui, "RewardRow")
	check(row != null and a._reward_faces.size() == 3, "three cards")
	if a._reward_faces.size() > 0:
		var want = (a.REWARD_CARD * a.reward_scale * a.reward_grow).round()
		check(a._reward_faces[0].custom_minimum_size == want, "each card is %s" % want)
	var title = _newest(ui, "RewardTitle")
	check(title != null and title.text == "CHOOSE A CARD", "a big title says what to do")
	var buttons = _newest(ui, "RewardButtons")
	check(buttons != null and buttons.get_children().any(func(b): return b is Button and b.text == "Skip"), "Skip sits under the choices")
	check(_newest(ui, "RewardAbove") != null and _newest(ui, "RewardBelow") != null, "the choices are centred on the page")
	completed = true

func test_power_reward_medallions_turn_over():
	var ui = _run_ui()
	var a = ui.adventure_ui
	_offer(ui, "power", 3)
	check(ui.run.state["status"] == "reward", "a power reward")
	var faces = a._reward_faces
	check(faces.size() == 3 and faces.all(func(f): return f is RewardFeel.PowerMedallion), "three medallions")
	if faces.size() == 3:
		var m = faces[0]
		var id = ui.run.state["offer"]["options"][0]
		check(m.title == ui.db.ability_source(id)["name"] and m.body != "", "it carries the power's name and words")
		check(m.find_child("MedallionText", true, false).text == m.body, "and shows the words under the picture")
		check(m.rarity in RewardFeel.RARITY_COLORS, "its ring has a rarity colour")
		# the reveal turns it face down, then over
		var plan = RewardReveal.plan(["common", "rare", "epic"], "full")
		RewardReveal.hold(faces, plan)
		check(m.face_down and not m.find_child("MedallionWords", true, false).visible, "face down: no words")
		check(m.get_node_or_null("RevealBack") == null, "a medallion draws its own back (no card back laid over it)")
		m.set_face_down(false)
		check(not m.face_down and m.find_child("MedallionWords", true, false).visible, "turned over: the words show")
		var before = ui.run.state["powers"].size()
		m.pressed.emit()
		check(ui.run.state["powers"].size() == before, "the first tap only chooses it (PoC: tap, then SELECT)")
		m.pressed.emit()
		check(ui.run.state["powers"].size() == before + 1, "a second tap takes that power")
	_offer(ui, "relic", 3)
	if ui.run.state["status"] == "reward":
		check(a._reward_faces.all(func(f): return f is RewardFeel.PowerMedallion), "relics are medallions too")
	completed = true

func _stop_of(ui, kind) -> Variant:
	for n in ui.run.adventure()["nodes"]:
		if n["type"] == kind:
			return n
	return null

func test_scene_backdrops_and_the_shop_stall():
	var ui = _run_ui()
	var a = ui.adventure_ui
	ui.run.choose_reward(0)
	for kind in ["event", "healer", "trader"]:
		var n = _stop_of(ui, kind)
		if n == null:
			continue
		ui.run.state["node"] = n["id"]
		ui.run.state["status"] = kind
		if kind == "trader":
			ui.run.state["offer"] = ui.run.wayfarers().open_trader(n)
		ui.show_run()
		# (a backdrop is a direct child of the screen root, where the old screen's one may linger by that name)
		var backs = ui.screen_root.get_children().filter(func(c): return c is SceneBackdrop.SceneBackdrop and not c.is_queued_for_deletion())
		var back = null if backs.is_empty() else backs[-1]
		var sid = AdventureScreens.scene_id(n)
		if kind == "trader" and str(ui.run.state["offer"].get("art", "")) != "":
			sid = str(ui.run.state["offer"]["art"])
		check(back != null and back.art_file != "" and back.art_file == a.scene_file(sid, "event" if kind == "event" else "healer"),
			"%s: its scene fills the page behind the story" % kind)
		check(back != null and back.get_index() == 0 and back.mouse_filter == Control.MOUSE_FILTER_IGNORE, "%s: behind everything, never in the way" % kind)
		check(a.drawer_mode and _newest(ui, "RunPanelToggle") != null, "%s: the deck waits behind its button" % kind)
	var r = SceneBackdrop.SceneBackdrop.cover(Vector2(960, 640), Vector2(1400, 800))
	check(is_equal_approx(r.size.x / r.size.y, 1400.0 / 800.0) and r.size.x <= 960 and r.size.y <= 640, "the picture is cut to the page's shape")
	check(SceneBackdrop.SceneBackdrop.cover(Vector2(960, 640), Vector2(1400, 800), 0.1).size.x < r.size.x, "and drifts closer")
	check(SceneBackdrop.add(ui.screen_root, "", [0, 0, 0, 0]) == null, "no picture, no backdrop")
	# the shop: a market stall around the wares, the deck in its drawer, Leave shop still pinned
	ui.run.state["status"] = "shop"
	ui.run.state["gold"] = 999   # (the full suite's shared profile can leave the run poor: removal costs gold)
	ui.run.state["offer"] = ui.run._make_shop({"cards": 4, "powers": 2, "items": 1, "upgrades": 1})
	ui.show_run()
	var counter = _newest(ui, "ShopCounter")
	var market = ui.screen_root.get_children().filter(func(c): return c is SceneBackdrop.SceneBackdrop and not c.is_queued_for_deletion())
	check(counter != null and not market.is_empty() and market[-1].art_file != "", "the wares stand before the painted market")
	check(a.drawer_mode and _newest(ui, "RunPanelToggle") != null, "the shop's deck waits behind its button")
	check(_newest(ui, "LeaveShop") != null and _newest(ui, "LeaveShop").is_visible_in_tree() == _newest(ui, "PageFooter").is_visible_in_tree(), "Leave shop stays in the footer")
	check(a.ware_room(true).x > ui._content_w() - 60, "the wares have the whole width")
	# Thomas: the card removal shows the cards themselves, in their own ember tray
	var tray = _newest(ui, "RemovalTray")
	var cards = tray.find_children("*", "Button", true, false).filter(func(x): return x.has_meta("remove_card")) if tray != null else []
	var kinds = {}
	for id in ui.run.state["deck"]:
		kinds[id] = true
	check(tray != null and cards.size() == kinds.size(), "one card per different card in the deck (%d)" % cards.size())
	var free = cards.filter(func(x): return not x.disabled)
	check(not free.is_empty(), "with gold to spend, cards can be removed")
	if not free.is_empty():
		var c = free[0]
		check(c.find_child("RemoveMark", true, false) != null and c.has_meta("zoom_card"), "each shows REMOVE when pointed at and opens full size")
		var size_before = ui.run.state["deck"].size()
		c.pressed.emit()
		check(ui.run.state["deck"].size() == size_before - 1, "tapping a card removes one copy")
		check(ui.run.state["offer"]["removed"], "and the removal is used up for this shop")
	completed = true

func test_token_walk():
	var spot = AdventureFeel.token_spot(Vector2(100, 200), Vector2(64, 80), Vector2(80, 80))
	check(spot == Vector2(68, 200 - 80 - 9.6), "the token stands just above its stop")
	check(AdventureFeel.walk_time(Vector2(10, 10), Vector2(10, 11)) == 0.0, "no walk when it is already there")
	var t = AdventureFeel.walk_time(Vector2.ZERO, Vector2(300, 0))
	check(t >= 0.35 and t <= 0.8, "a walk takes a moment (%.2f s)" % t)
	check(AdventureFeel.walk_time(Vector2.ZERO, Vector2(5000, 0)) == 0.8, "long roads are not slow")
	var mid = AdventureFeel.walk_point(Vector2.ZERO, Vector2(300, 0), 0.5)
	check(is_equal_approx(mid.x, 150.0) and mid.y < 0.0, "it hops a little on the way")
	check(AdventureFeel.walk_point(Vector2.ZERO, Vector2(300, 0), 1.0).is_equal_approx(Vector2(300, 0)), "and lands on the stop")
	# outside the scene tree (tests) a stop opens at once
	var ui = _run_ui()
	var a = ui.adventure_ui
	ui.run.choose_reward(0)
	ui.show_run()
	check(a.map_token != null and not a.map_centers.is_empty(), "the map keeps its token and stop places")
	var open = ui.run.available_nodes()
	if not open.is_empty():
		check(not a._walk_token_to(open[0]), "no walk outside the scene tree")
		a._on_node(open[0])
		check(ui.run.state["status"] != "map" and not a.token_walking, "the stop opens at once")
	completed = true

func test_xp_bar_fills_through_levels():
	var totals = [0, 100, 250, 450, 700]
	var s = RewardFeel.xp_segments(20, 80, totals)
	check(s.size() == 1 and s[0]["level"] == 1 and is_equal_approx(s[0]["from"], 0.2) and is_equal_approx(s[0]["to"], 0.8) and not s[0]["up"], "no level-up: one segment")
	s = RewardFeel.xp_segments(50, 300, totals)
	check(s.size() == 3 and s[0]["up"] and s[1]["up"] and not s[2]["up"], "two level-ups: it fills twice, then on")
	check(is_equal_approx(s[0]["from"], 0.5) and s[1]["from"] == 0.0 and s[2]["level"] == 3 and is_equal_approx(s[2]["to"], 0.25), "each part starts where the last ended")
	s = RewardFeel.xp_segments(650, 9999, totals)
	check(s[-1]["level"] == 5 and s[-1]["to"] == 1.0, "reaching the top level ends on a full bar")
	check(RewardFeel.xp_segments(0, 10, []).is_empty(), "no levels, no segments")
	check(RewardFeel.XpFill.segment_time(1) == 1.1 and RewardFeel.XpFill.segment_time(20) == 0.35, "many levels fill quicker")
	var bar = RewardFeel.XpFill.new()
	var label = Label.new()
	bar.count_label = label
	bar.setup(RewardFeel.xp_segments(50, 300, totals), 250, false)
	check(bar.level == 3 and is_equal_approx(bar.value, 250.0) and label.text == "+250 XP", "without animation it shows the end at once")
	bar.free()
	label.free()
	# on the results screen
	var ui = _run_ui(317)
	ui.run.state["status"] = "won"
	ui.run.state["xp"] = 900
	ui.show_run()
	var xp = _newest(ui, "XpBar")
	check(xp is RewardFeel.XpFill, "the results screen has the filling XP bar")
	var champ = ui.run.state.get("champion_id", "")
	# past the last level (saved test profiles get there) the bar fills Mastery ranks instead (UI pass 47)
	var ranks = ui.progression.mastery_progress(champ)[1] > 0
	var shown = ui.progression.mastery(champ) if ranks else ui.progression.level(champ)
	check(xp != null and champ != "" and xp.level + xp.badge_offset == shown, "it ends on the level or rank reached")
	var ups = ui.run.state["result"].get("mastery" if ranks else "levels", [])
	check(xp != null and ups.size() == xp.segments.filter(func(g): return g["up"]).size(), "one LEVEL UP for each level gained")
	completed = true
