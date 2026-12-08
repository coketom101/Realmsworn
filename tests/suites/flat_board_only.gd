extends "res://tests/suite.gd"
# The 3D battle board is gone (Thomas, 2026-12-08: "performance is king"): the flat 2D board is the only board, and
# a save that picked one of the 3D looks opens on it.

const SettingsModel = preload("res://src/ui/settings_model.gd")

func test_old_board_choice_is_dropped():
	for old in ["table_3d", "tilted", "tilted_lit", "lit", "flat"]:
		var s = SettingsModel.migrate({"board_style": old, "painted_fx": "light"})
		check(not s.has("board_style"), "a save with board_style %s loses it" % old)
		check(s.get("painted_fx") == "light", "and keeps its other settings")
	check(not SettingsModel.DEFAULTS.has("board_style") and not SettingsModel.CHOICES.has("board_style"), "no board choice in the settings")
	for tab in SettingsModel.TAB_KEYS:
		check(not SettingsModel.TAB_KEYS[tab].has("board_style"), "and none on the %s tab" % tab)
	completed = true

func test_no_3d_board_scripts_ship():
	for name in ["board3d", "board_depth"]:
		var path = "res://" + "src/ui/" + name + ".gd"
		check(not FileAccess.file_exists(path), "%s is gone" % path)
	completed = true
