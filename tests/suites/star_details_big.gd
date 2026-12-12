extends "res://tests/suite.gd"
# UI pass 41 (2026-12-12): on PC the constellation's star details show the star big, its place over its name, and
# the cards a star brings as small cards.
const CardRefs = preload("res://src/ui/card_refs.gd")

func test_star_details_show_picture_title_and_cards():
	var ui = make_ui(5)
	var found = []
	for cid in ["base:champ_veyra", "base:champ_kael", "base:champ_ysolde", "base:champ_corvin"]:
		if not ui.db.champions.has(cid):
			continue
		var con = ui.menus.prog().active_constellation(cid)
		if not ui.db.constellations.has(con):
			continue
		for n in ui.db.constellations[con]["nodes"]:
			if not CardRefs.cards(ui.db, n).filter(func(x): return ui.db.cards.has(x)).is_empty():
				found = [cid, n["id"]]
				break
		if not found.is_empty():
			break
	check(not found.is_empty(), "some star brings a card")
	if not found.is_empty():
		ui.menus.star_selected[found[0]] = found[1]
		ui.menus.show_constellation(found[0])
		var title = ui.screen_root.find_child("StarTitle", true, false)
		check(title != null and title.text != "", "the star's name as a heading")
		var cards = ui.screen_root.find_child("StarCards", true, false)
		check(cards != null and cards.get_child_count() > 0, "the cards it brings as cards")
	ui.free()
	completed = true

func test_xp_currency_tiles():
	# UI pass 42: the experience page shows what the run paid as tiles (PC), fixed order, nothing for zero
	const XpResults = preload("res://src/ui/xp_results.gd")
	var t = XpResults.currency_tiles({"stardust": 50, "fragments": 22, "gemstones": 0, "embers": 3})
	check(t.map(func(x): return x[2]) == ["Fragments", "Stardust", "Embers"], "order and names (%s)" % str(t))
	check(t[0][1] == 22 and t[0][0] == "shard", "amount and icon")
	completed = true
