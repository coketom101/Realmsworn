extends "res://tests/suite.gd"
# UX round 2 (2026-12-18): big numbers read with thousands marks; the battle result hides the ROUND label.
const UITheme = preload("res://src/ui/ui_theme.gd")
const CentreLine = preload("res://src/ui/centre_line.gd")

func test_amount_marks_thousands():
	check(UITheme.amount(0) == "0", "zero")
	check(UITheme.amount(999) == "999", "three digits stay plain")
	check(UITheme.amount(1000) == "1,000", "a thousand")
	check(UITheme.amount(50024) == "50,024", "fifty thousand")
	check(UITheme.amount(1234567) == "1,234,567", "a million")
	check(UITheme.amount(-2500) == "-2,500", "below zero")
	completed = true

func test_result_screen_has_no_round_label():
	var ui = make_ui(72)
	ui.game.phase = "over"
	ui.game.winner = ui.ME
	ui._refresh()
	var line = null
	for n in ui.screen_root.find_children("*", "", true, false):
		if n.get_script() == CentreLine and not n.is_queued_for_deletion():
			line = n
	check(line != null, "the centre line is there")
	check(line == null or line.round_num == 0, "no ROUND label under the result")
	ui.free()
	completed = true

func test_history_row_does_not_repeat_the_names():
	var H = load("res://src/ui/history_screen.gd")
	check(H.same_words("Red Vow (starter) vs Pit Hunt (starter)", "Red Vow (starter)  vs  Pit Hunt (starter)"), "spacing does not matter")
	check(not H.same_words("The Ashen Road", "Red Vow  vs  Pit Hunt"), "a real battle name stays")
	completed = true

func test_card_view_closes_on_the_deckbuilder_tab():
	var ui = make_ui(73)
	ui.show_cards()
	ui.open_card_zoom(ui._card_info("base:kael"))
	check(ui.card_zoom != null, "the card view opens in the card library")
	ui.cards_ui.set_tab("decks")
	check(ui.card_zoom == null, "the deckbuilder tab closes it (same screen, another page)")
	ui.free()
	completed = true

func test_featured_champion_quest_name_is_short():
	var Q = load("res://src/ui/quests_screen.gd")
	check(Q.short_name("Featured Champion: Maren Quillwater") == "Featured: Maren Quillwater", "the featured quest drops the word Champion")
	check(Q.short_name("Monthly Challenge: Pathfinder") == "Pathfinder", "group leads still go")
	completed = true
