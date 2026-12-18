extends "res://tests/suite.gd"
# K. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.eyword icons
const ArtFolder = preload("res://src/content/art_folder.gd")

func test_keyword_icons_for_every_keyword():
	ArtFolder.roots_override = []
	ArtFolder.reset()
	var missing = []
	for kw in db.keywords:
		if not ":" in str(kw) and ArtFolder.keyword_icon(kw) == "":
			missing.append(kw)
	check(missing.is_empty(), "every base keyword has an icon in art/keywords: missing " + str(missing))
	check(ArtFolder.keyword_icon("no_such_keyword") == "", "an unknown keyword has none")
	var ui = make_ui(5)
	ui._on_confirm_mulligan()
	var box = ui._keyword_box(db.keywords["regeneration"])
	check(box.find_child("KeywordIcon", true, false) != null, "the hover keyword box shows the icon")
	box.free()
	ui.free()
	completed = true
