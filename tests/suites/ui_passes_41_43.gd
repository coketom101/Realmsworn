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

func test_draft_deck_curve_counts_the_deck():
	# UI pass 43: the PC draft page shows the deck so far as a mana curve (built here directly: outside the tree
	# the page has no height, so show_draft leaves it out)
	var ui = make_ui(9)
	ui.saves.delete_run(ui.PROFILE)   # test profiles are shared: a run another test left would stop this one
	ui.run = null
	var adv = ui.profile.get("adventures", {})   # the draft opens after one won adventure (profiles differ by test order)
	var won_before = int(adv.get("won", 0))
	adv["won"] = max(1, won_before)
	ui.profile["adventures"] = adv
	ui.start_mode("base:mode_draft", "base:champ_mirela", 9)
	check(ui.run != null, "the draft starts: " + str(ui.message))
	if ui.run == null:
		adv["won"] = won_before
		ui.free()
		completed = true
		return
	for i in range(4):
		ui.run.draft_pick(i % 3)
	var box = VBoxContainer.new()
	ui.adventure_ui._rewards_part()._draft_curve(box)
	var curve = box.find_child("ManaCurve", true, false)
	check(curve != null, "a mana curve")
	if curve != null:
		var n = curve.totals().reduce(func(a, b): return a + b, 0)
		check(n == ui.run.state["deck"].size() and n > 0, "one count a card in the deck (%d of %d)" % [n, ui.run.state["deck"].size()])
	box.free()
	ui.saves.delete_run(ui.PROFILE)
	adv["won"] = won_before
	ui.save_profile()
	ui.free()
	completed = true

func test_roster_tile_fills_the_row():
	# UI pass 46: the roster portraits never shrink below 132 px and grow at most 1.25x
	var ui = make_ui(5)
	var t = ui.menus.roster_tile()
	check(t.x >= 132.0 and t.x <= 165.0 and absf(t.y / t.x - 184.0 / 132.0) < 0.02, "tile %s" % str(t))
	ui.free()
	completed = true
