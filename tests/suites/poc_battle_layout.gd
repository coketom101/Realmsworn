extends "res://tests/suite.gd"
# The PoC-style battle table (2026-12-06): a gear menu instead of a row of buttons, each name plate against its
# own Nexus, both decks on the right, a table surface without placeholder words and a coloured turn button.
const TouchInput = preload("res://src/ui/touch_input.gd")
const PassRing = preload("res://src/ui/pass_ring.gd")

func _named(n, name) -> Variant:
	if n is CanvasItem and not n.visible:
		return null
	if n.name == name:
		return n
	for c in n.get_children():
		var f = _named(c, name)
		if f != null:
			return f
	return null

func _texts(n, out = []):
	if n is CanvasItem and not n.visible:
		return out
	if n is Label or n is Button:
		out.append(str(n.text))
	for c in n.get_children():
		_texts(c, out)
	return out

func test_gear_menu_holds_the_old_bar_buttons():
	var ui = make_ui(31)
	var texts = _texts(ui.screen_root)
	for old in ["Restart", "Log", "Redo", "Sound", "Muted"]:
		check(not texts.has(old), "no %s button across the top any more" % old)
	var gear = _named(ui.screen_root, "BattleMenuButton")
	check(gear != null and gear.has_meta("back"), "the gear is the screen's Back button")
	check(TouchInput.back_button(ui.screen_root) == gear, "the back gesture finds the gear")
	check(_named(ui.screen_root, "BattleSpeed") != null, "battle speed stays on the bar")
	check(_named(ui.screen_root, "BattleMenu") == null, "the menu starts closed")
	ui.toggle_battle_menu()
	var menu = _named(ui.screen_root, "BattleMenu")
	check(menu != null, "the gear opens the menu")
	var inside = _texts(menu) if menu != null else []
	for want in ["Resume", "Main menu", "Restart", "Battle log", "Enemy pace: ", "Animations: ", "Sound: "]:
		check(inside.any(func(t): return t.begins_with(want)), "the menu has " + want)
	var resume = _named(ui.screen_root, "ResumeButton")
	check(resume != null and TouchInput.back_button(ui.screen_root) == resume, "with the menu open, Back closes it")
	# a setting changed from the menu redraws the table and the menu stays open
	ui.cycle_effects()
	check(_named(ui.screen_root, "BattleMenu") != null, "the menu stays open after changing a setting")
	ui.cycle_effects()
	ui.cycle_effects()
	ui.toggle_battle_menu()
	ui._refresh()
	check(_named(ui.screen_root, "BattleMenu") == null, "Resume closes it")
	# a new battle never starts with the menu open
	ui.toggle_battle_menu()
	ui.start_config(ui.battle_config)
	check(not ui.battle_menu_open and _named(ui.screen_root, "BattleMenu") == null, "a new battle starts with the menu closed")
	ui.free()
	completed = true

func test_each_side_owns_its_corner():
	var ui = make_ui(32)
	var plates = [_named(ui.screen_root, "SidePlate0"), _named(ui.screen_root, "SidePlate1")]
	check(plates[0] != null and plates[1] != null, "both name plates are drawn")
	if plates[0] != null and plates[1] != null:
		var col = plates[0].get_parent()
		var me = ui.ME
		var foe = 1 - me
		var orb_me = ui.nexus_widgets[me]
		var orb_foe = ui.nexus_widgets[foe]
		check(plates[foe].get_index() == orb_foe.get_index() - 1, "the enemy plate sits right above the enemy Nexus")
		check(plates[me].get_index() == orb_me.get_index() + 1, "your plate sits right below your Nexus")
		check(col == orb_me.get_parent(), "plates and Nexus share the left column")
	var piles = ui.deck_piles
	check(piles[0] != null and piles[1] != null, "both decks are shown")
	if piles[0] != null and piles[1] != null:
		var col_of = func(p): return p.get_parent().get_parent()
		var me_col = col_of.call(piles[ui.ME])
		check(me_col == ui.nexus_widgets[ui.ME].get_parent(), "your deck sits in the left column with your Nexus (astralab)")
		check(col_of.call(piles[1 - ui.ME]) != me_col, "the enemy's deck sits in the right column")
	check(not _texts(ui.screen_root).has("YOUR BOARD") and not _texts(ui.screen_root).has("ENEMY BOARD"), "no placeholder words on the table")
	ui.free()
	completed = true

func test_turn_button_colours():
	check(PassRing.tone("ATTACK 2", false) != PassRing.tone("PASS", false), "attack and pass look different")
	check(PassRing.tone("BLOCK 1", true) != PassRing.tone("ATTACK 1", true), "block and attack look different")
	check(PassRing.tone("ENEMY TURN", false) != PassRing.tone("PASS", false), "the enemy's turn has its own colour")
	check(PassRing.tone("KEEP", true) == PassRing.tone("CONTINUE", true), "confirming is always gold")
	var ui = make_ui(33)
	ui._on_confirm_mulligan()
	ui.game.phase = "main"
	ui.game.priority = 1 - ui.ME
	check(ui._primary()[0] == "ENEMY TURN", "the ring says whose turn it is: " + str(ui._primary()[0]))
	ui.free()
	completed = true
