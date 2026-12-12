extends "res://tests/suite.gd"
# UI pass 48 (2026-12-12): long words beside a button in an HBox get the row's width (they wrapped one letter a line
# on Settings > Sound and the Tutorial page), and the lessons sit three a row on a wide PC page.

func _labels_have_room(root, where):
	var rows = root.find_children("*", "HBoxContainer", true, false)
	if root is HBoxContainer:
		rows.append(root)
	for row in rows:
		for lab in row.get_children():
			if lab is Label and lab.autowrap_mode != TextServer.AUTOWRAP_OFF and lab.text.length() > 20:
				check(lab.size_flags_horizontal & Control.SIZE_EXPAND != 0 or lab.custom_minimum_size.x > 40, "%s: \"%s\" has room to wrap" % [where, lab.text.left(30)])

func test_wrapped_words_beside_buttons_have_room():
	var ui = make_ui(5)
	ui.menus.show_settings()
	ui.menus.settings_screen.set_tab("sound")
	var credits = ui.screen_root.find_child("SettingsGroup_CREDITS", true, false)
	check(credits != null, "the Credits panel")
	if credits != null:
		_labels_have_room(credits, "Sound > Credits")
	ui.menus.show_tutorials()
	var again = ui.screen_root.find_children("TutorialButtons", "", true, false)
	check(not again.is_empty(), "the Start over row")
	if not again.is_empty():
		_labels_have_room(again[-1], "Tutorial")
	ui.free()
	completed = true

func test_enemy_moves_read_as_words():
	const Main = preload("res://src/ui/main.gd")
	check(Main.enemy_said(["--- Round 2 ---", "P1: passed"]) == "Enemy passed", "a pass reads Enemy passed")
	check(Main.enemy_said(["P1: played Cinder Bolt"]) == "Enemy played Cinder Bolt", "a play reads as a sentence")
	check(Main.enemy_said(["P1: hand full; Spark is lost"]) == "Enemy: hand full; Spark is lost", "other lines keep the colon")
	check(Main.enemy_said(["P0: passed"]) == "You passed", "your own line says You")
	check(Main.enemy_said(["P0: passed"], 0) == "Enemy passed", "the other seat is the enemy when it plays first")
	check(Main.enemy_said(["Frostbite on Grunt"]) == "Enemy: Frostbite on Grunt", "plain lines as before")
	completed = true
