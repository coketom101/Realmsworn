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

func test_setup_page_shows_the_starting_deck():
	var ui = make_ui(5)
	var setup = ui.menus.adventure_setup()
	setup.open_champion(CHAMP)
	check(_find(ui.screen_root, "SetupTab_deck") != null, "the setup page has a Deck tab")
	setup.set_tab("deck")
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
	ui.free()
	completed = true

func test_champion_page_deck_tab_uses_the_same_view():
	var ui = make_ui(5)
	ui.menus.champion_tab = "deck"
	ui.menus.show_champions(CHAMP)
	check(_find(ui.screen_root, "StartingDeck") != null, "the champion page's Starting deck tab shows the cards")
	ui.free()
	completed = true
