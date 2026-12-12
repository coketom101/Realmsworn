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
