extends "res://tests/suite.gd"
# UI pass 53 (2026-12-12): the tournament set-up shows its entrants as deck tiles with the champion's picture
# (was a column of plain drop-downs in the middle of the page).
const TournamentScreen = preload("res://src/ui/tournament_screen.gd")

func test_entrant_columns():
	check(TournamentScreen.entrant_columns(1220.0, 8) == 4, "eight decks: four a row on PC")
	check(TournamentScreen.entrant_columns(1220.0, 4) == 4 and TournamentScreen.entrant_columns(1500.0, 6) == 5, "smaller fields share the row")
	check(TournamentScreen.entrant_columns(552.0, 8) == 2, "two a row on an upright phone")
	check(TournamentScreen.entrant_columns(552.0, 1) == 1, "never more columns than entrants")
	completed = true

func test_setup_shows_entrant_tiles():
	var ui = make_ui(53)
	var tt = ui.menus.tournament()
	tt.t = null
	tt.format = "bracket"
	tt.size = 8
	tt.yours = tt.deck_ids()[0]
	ui.menus.battles_tab = "tournament"
	ui.menus.show_battles()
	var grid = ui.screen_root.find_child("TournamentEntrants", true, false)
	check(grid != null and grid.get_child_count() == 8, "a tile for every entrant, yours included (%s)" % (grid.get_child_count() if grid != null else -1))
	check(ui.screen_root.find_child("EntrantYou", true, false) != null and ui.screen_root.find_child("Entrant0", true, false) != null, "your tile and the bots' tiles")
	tt.yours = ""
	completed = true

func test_simulation_sides_show_their_deck():
	var ui = make_ui(54)
	ui.menus.battles_tab = "sim"
	ui.menus.show_battles()
	check(ui.screen_root.find_child("SimSide0", true, false) != null and ui.screen_root.find_child("SimSide1", true, false) != null, "both sides carry a deck picture strip")
	completed = true
