extends "res://tests/suite.gd"
# Thomas (2026-12-06): "we do need a way to see a champion starting deck" - the adventure setup page has a Deck tab
# with the starting deck as cards (the champion page's Starting deck tab uses the same view).
const CHAMP = "base:champ_kael"

func _find(node, name) -> Variant:
	if node.name == name:
		return node
	for c in node.get_children():
		var f = _find(c, name)
		if f != null:
			return f
	return null

func test_champion_page_shows_the_starting_deck():
	# the setup page's Deck tab went in the PoC pass (2026-12-08): the champion page is the one place for it
	var ui = make_ui(5)
	ui.menus.champion_tab = "deck"
	ui.menus.show_champions(CHAMP)
	var flow = _find(ui.screen_root, "StartingDeck")
	check(flow != null, "it shows the starting deck")
	var c = ui.db.champions[CHAMP]
	var expected = {}
	for cid in ui.db.deck_list(c["starter_deck"]) + ui.menus.prog().start_bonuses(CHAMP).get("cards", []):
		expected[cid] = true
	if flow != null:
		check(flow.get_child_count() == expected.size(), "every different card once (%d of %d)" % [flow.get_child_count(), expected.size()])
	var head = _find(ui.screen_root, "StartingDeckCount")
	check(head != null and head.text.contains("CARDS"), "with a card count")
	# UI pass 33: the deck's mana curve under the cards, one count a copy
	var curve = _find(ui.screen_root, "ManaCurve")
	var copies = ui.db.deck_list(c["starter_deck"]).size() + ui.menus.prog().start_bonuses(CHAMP).get("cards", []).size()
	check(curve != null and curve.totals().reduce(func(a, b): return a + b, 0) == copies, "the mana curve counts every copy")
	ui.free()
	completed = true

func test_champion_page_deck_tab_uses_the_same_view():
	var ui = make_ui(5)
	ui.menus.champion_tab = "deck"
	ui.menus.show_champions(CHAMP)
	check(_find(ui.screen_root, "StartingDeck") != null, "the champion page's Starting deck tab shows the cards")
	ui.free()
	completed = true

func test_mana_curve_buckets():
	var ManaCurve = load("res://src/ui/mana_curve.gd")
	var m = ManaCurve.new().setup([[0, true], [2, false], [2, true], [9, true], [7, false]])
	check(m.totals() == [1, 0, 2, 0, 0, 0, 0, 2], "costs fall in their buckets, 7 and up together")
	check(m.units[2] == 1 and m.others[2] == 1, "units and other cards are counted apart")
	m.free()
	completed = true
