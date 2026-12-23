extends "res://tests/suite.gd"
# The clean-up pass (2026-12-23): what crowded each other on the battle bar, the map, the run bar and the menus now
# stands in one place or waits for a hover.
const NodeButton = preload("res://src/ui/node_button.gd")
const StarChart = preload("res://src/ui/star_chart.gd")
const SideNav = preload("res://src/ui/side_nav.gd")
const CentreLine = preload("res://src/ui/centre_line.gd")
const AdventureFeel = preload("res://src/ui/adventure_feel.gd")
const DayNight = preload("res://src/adventure/day_night.gd")

func _chip(rest, id, words = ""):
	var b = Button.new()
	b.name = id
	b.text = words
	b.tooltip_text = id + " text"
	rest.add_child(b)
	return b

func _names(rest) -> Array:
	return rest.get_children().filter(func(c): return not c.is_queued_for_deletion()).map(func(c): return str(c.name))

func test_battle_rules_share_a_pill():
	var ui = make_ui(5)
	var rest = HBoxContainer.new()
	for n in ["EffectChip", "NightChip", "IntentChip", "PortentChip", "MoveChip"]:
		_chip(rest, n)
	ui._screen_part()._merge_rules(rest)
	check(_names(rest) == ["RulesPill", "IntentChip", "MoveChip"], "three rules of the battle become one pill, the rest stays: %s" % [_names(rest)])
	var pill = rest.get_node("RulesPill")
	for n in ["EffectChip", "NightChip", "PortentChip"]:
		check(pill.tooltip_text.contains(n + " text"), "%s can still be read" % n)
	check(pill.get_node("Gems").inks.size() == 3, "a gem for each")
	rest.free()
	rest = HBoxContainer.new()
	_chip(rest, "TrialChip")
	_chip(rest, "IntentChip")
	ui._screen_part()._merge_rules(rest)
	check(_names(rest) == ["TrialChip", "IntentChip"], "one rule keeps its own words")
	rest.free()
	completed = true

func test_an_effect_is_named_once():
	var ui = make_ui(5)
	var id = db.powers.keys()[0]
	ui.battle_effect = id
	var title = str(db.powers[id]["name"]).to_upper()
	var rest = HBoxContainer.new()
	_chip(rest, "EffectChip", "ENEMY EFFECT: " + title)
	_chip(rest, "IntentChip", "ROUND END: " + title)
	ui._screen_part()._merge_rules(rest)
	check(_names(rest) == ["IntentChip"], "the warning says it already")
	rest.free()
	rest = HBoxContainer.new()
	_chip(rest, "EffectChip", "ENEMY EFFECT: " + title)
	_chip(rest, "IntentChip", "ROUND END: SOMETHING ELSE")
	ui._screen_part()._merge_rules(rest)
	check(_names(rest).size() == 2, "a warning about another power leaves both")
	rest.free()
	completed = true

func test_a_stop_shows_one_badge():
	var b = NodeButton.new()
	b.setup("battle", "locked", "BATTLE", "The Foe")
	b.map_stop = true
	b.mark = "Bandages"
	b.tier = "epic"
	b.portent = true
	b.tracks = true
	var on = func(show): return ["tracks", "twist", "mark", "tier"].filter(func(k): return show[k])
	check(on.call(b.shows(false)) == ["tracks"], "a stop further on: the one that matters most")
	b.tracks = false
	check(on.call(b.shows(false)) == ["twist"], "then the battle's twist")
	b.portent = false
	check(on.call(b.shows(false)) == ["mark"], "then the enemy effect")
	b.mark = ""
	check(on.call(b.shows(false)) == ["tier"], "then how good the stop is")
	b.portent = true
	b.mark = "Bandages"
	check(on.call(b.shows(true)).size() == 3, "pointing at it shows them all")
	b.state = "open"
	check(on.call(b.shows(false)).size() == 3, "so does a stop you can go to now")
	b.state = "done"
	check(on.call(b.shows(false)).is_empty(), "a stop behind you is only its name")
	b.free()
	completed = true

func test_map_notes_stand_in_one_row():
	var ui = runner.make_adventure_ui()
	ui.saves.delete_run(ui.PROFILE)   # nothing left over from another suite
	ui.run = null
	ui.start_adventure("base:adv_ashen_road", "base:starter_orla", 316)
	ui.run.state["status"] = "map"
	ui.show_run()
	var row = ui.screen_root.find_child("MapNotes", true, false)
	check(row != null and row.get_child_count() > 0, "the map's notes have a row of their own")
	if row != null:
		for c in row.get_children():
			check(c is Button and c.tooltip_text != "" and c.text.length() <= 28, "%s: short words, the rest on hover (%s)" % [c.name, c.text])
	ui.saves.delete_run(ui.PROFILE)
	ui.free()
	completed = true

func test_the_round_pill_makes_room_for_a_fight():
	var line = CentreLine.new()
	line.round_num = 4
	check(line.shows_round(), "between fights it says the round")
	line.lit = true
	check(not line.shows_round(), "a fight has the line to itself")
	line.final = true
	check(line.shows_round(), "a last stand always says so")
	line.free()
	completed = true

func test_tabs_wrap_evenly():
	var list = HFlowContainer.new()
	for i in range(8):
		var b = Button.new()
		b.custom_minimum_size.x = 80
		list.add_child(b)
	SideNav.even_rows(list, 570.0)
	for b in list.get_children():
		check(b.custom_minimum_size.x * 5 > 570.0 and b.custom_minimum_size.x * 4 < 560.0, "eight tabs on two lines are four and four")
	list.free()
	list = HFlowContainer.new()
	for i in range(4):
		var b = Button.new()
		b.custom_minimum_size.x = 80
		list.add_child(b)
	SideNav.even_rows(list, 570.0)
	check(list.get_child(0).custom_minimum_size.x == 80, "tabs that fit one line are left alone")
	list.free()
	completed = true

func test_star_names_keep_clear_of_other_stars():
	var nodes = [{"id": "s6", "kind": "star", "star": 6}, {"id": "legend", "kind": "legend", "requires": ["s6"]}]
	var chart = StarChart.new().setup(nodes, {}, "", "Test", 0)
	for n in nodes:
		var b = NodeButton.new()
		b.setup("star" if n["kind"] == "star" else "bonus", "locked", "6 STARS", "The Drowned Court", 32.0 if n["kind"] == "star" else 24.0)
		chart.add_star(n["id"], b)
	chart._place()
	var six = chart.buttons["s6"]
	var bonus = chart.buttons["legend"]
	six.caption_above = false
	bonus.position = six.position + Vector2(-40, 34) + six.center() - bonus.center()
	chart.points = {"s6": Vector2.ZERO, "legend": Vector2.ZERO}
	var shift = chart._clear_of("s6")
	check(shift > 0.0, "the words move away from the star at their left (%s)" % shift)
	check(shift + chart.orb_point("s6").x - six.words_width() / 2.0 >= chart.orb_point("legend").x + bonus.radius - 1.0 or shift >= six.words_width() / 2.0 - 1.0, "far enough")
	bonus.position.x -= 400
	check(chart._clear_of("s6") == 0.0, "with room they stay in the middle")
	chart.free()
	completed = true

func test_night_gold_is_one_chip():
	var ui = runner.make_adventure_ui()
	ui.saves.delete_run(ui.PROFILE)   # nothing left over from another suite
	ui.run = null
	ui.start_adventure("base:adv_ashen_road", "base:starter_orla", 316)
	var n = null
	for m in ui.run.adventure()["nodes"]:
		if m["type"] == "encounter" and m.get("reward", {}).has("gold"):
			n = m
			break
	check(n != null, "a battle that pays gold")
	if n != null:
		var pays = func(): return AdventureFeel.stakes(ui.run, n).filter(func(x): return "gold" in x[1]).map(func(x): return x[1])
		check(pays.call().size() == 1, "one chip for the gold (%s)" % [pays.call()])
	ui.saves.delete_run(ui.PROFILE)
	ui.free()
	completed = true
