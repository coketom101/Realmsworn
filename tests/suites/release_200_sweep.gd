extends "res://tests/suite.gd"
# 2.0 release sweep (2026-12-06). Random play found the Play local page 11 px taller than an 800 px screen when a
# two-line message showed above it (its deck list asked for 150 px), and "Paste code" raising an engine error on a
# screen without a clipboard.
const LocalScreen = preload("res://src/ui/local_screen.gd")

func test_play_local_list_gives_way_to_a_message():
	check(LocalScreen.LIST_MIN_H <= LocalScreen.TILE_H, "the deck list asks for one tile row at most, so a message line fits above the page")
	var ui = make_ui(5)
	ui.menus.battles_tab = "local"
	ui.message = "Imported the save. Your old save is kept as a backup in the import_backups folder, and Undo last import puts it back."
	ui.menus.show_battles()
	var col = ui.screen_root.find_child("LocalColumn", true, false)
	check(col != null, "Play local opens under a message")
	var lists = col.find_children("*", "ScrollContainer", true, false) if col != null else []
	check(lists.size() >= 2, "a deck list per side")
	for l in lists:
		check(l.custom_minimum_size.y <= LocalScreen.TILE_H, "a deck list can shrink to one row")
		check(l.size_flags_vertical & Control.SIZE_EXPAND != 0, "and takes the room that is left")
	completed = true

func test_paste_code_without_a_clipboard_says_so():
	var ui = make_ui(5)
	ui.show_menu()
	ui.menus.show_settings()
	ui.menus.settings_screen.set_tab("saves")
	var tab = ui.menus.settings_screen.saves_tab()
	if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		completed = true   # a desktop run: the clipboard itself is not under test
		return
	tab.paste_code()
	check(tab.note_bad and tab.note.contains("clipboard"), "no clipboard: a plain message, no engine error")
	check(tab.pending == null, "nothing is offered for import")
	completed = true

# The VS intro wrote each picture's name 90 px wider than the picture, so two long names side by side overlapped.
func test_vs_intro_names_keep_to_their_own_column():
	var VsIntro = load("res://src/ui/vs_intro.gd")
	var card_w = 132.0
	var gap = 12.0
	check(VsIntro.name_width(1, card_w, gap) > card_w, "a lone picture's name may reach past its picture")
	check(VsIntro.name_width(2, card_w, gap) < card_w + gap, "in a row a name ends before the next picture's name starts")
	completed = true
