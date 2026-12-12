extends "res://tests/suite.gd"
# UI pass 39 (2026-12-12): on PC the bracket's rounds share the page, every deck shows its champion's picture and
# lines join each match to the next one.

func test_bracket_has_pictures_and_joining_lines():
	var ui = make_ui(5)
	var tt = ui.menus.tournament()
	ui.menus.battles_tab = "tournament"
	tt.format = "bracket"
	tt.size = 8
	tt.games = 1
	tt.yours = "base:starter_brisa"
	tt.t = tt.Tournament.new(ui.db)
	tt.t.start(tt.format, tt.entrants(), {"seed": 12, "games": 1, "best_of": 1})
	tt.t.run_bots()
	ui.menus.show_battles()
	var lines = ui.screen_root.find_child("BracketLines", true, false)
	check(lines != null, "the bracket draws joining lines")
	if lines != null:
		check(lines.rounds.map(func(r): return r.size()) == [4, 2, 1], "four, two and one match a round (%s)" % str(lines.rounds.map(func(r): return r.size())))
	var champ = tt.deck_champion("base:starter_brisa")
	check(champ != "" and ui.db.cards.has(champ), "a starting deck names its champion (%s)" % champ)
	check(tt.deck_champion("no:deck") == "", "an unknown deck has none")
	ui.free()
	completed = true
