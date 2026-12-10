extends "res://tests/suite.gd"
# Region crests (Thomas, 2026-12-07: icons for regions in filters and on cards): src/ui/region_icon.gd draws the
# code crests from assets/region_icons (cards, filters, portraits, deck banners) and the painted crests from
# art/region_crests (adventure picker tiles, Codex region pages, library region headers).
const RegionIcon = preload("res://src/ui/region_icon.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const ArtTile = preload("res://src/ui/art_tile.gd")

func _named(n, name) -> Variant:
	if n.is_queued_for_deletion():
		return null
	if n.name == name:
		return n
	for c in n.get_children():
		var f = _named(c, name)
		if f != null:
			return f
	return null

func _ui(seed_value):
	var ui = make_ui(seed_value)
	ui.saves.save("crest_test", ui.saves.new_profile("crest_test"))
	ui.use_profile("crest_test")
	return ui

func test_every_champion_region_has_both_crests():
	var ui = _ui(71)
	var regions = {}
	for id in ui.db.champions:
		var r = str(ui.db.champions[id].get("region", "")).strip_edges()
		if r != "":
			regions[r] = true
	check(regions.size() >= 20, "the bundled packs bring many regions (%d)" % regions.size())
	for r in regions:
		check(RegionIcon.texture(r) is Texture2D, "%s has a code crest" % r)
		check(RegionIcon.painted(r) != "", "%s has a painted crest" % r)
	check(RegionIcon.colour("Frostmere") == Color("#7fd0ff"), "base regions keep their old colours")
	check(CardWidget.region_colour("The Gaslit Veil") == RegionIcon.colour("The Gaslit Veil"), "cards use the same colours")
	completed = true

func test_unknown_region_falls_back_to_the_letter_badge():
	check(RegionIcon.texture("Nowhere In Particular") == null, "no crest for a made-up region")
	check(RegionIcon.texture("") == null and RegionIcon.painted("") == "", "nor for no region")
	var c1 = RegionIcon.colour("Nowhere In Particular")
	check(c1 == RegionIcon.colour("nowhere in particular"), "the made-up colour is stable and ignores case")
	var canvas = RegionIcon.make("Nowhere In Particular", 24)
	check(canvas.region == "Nowhere In Particular" and canvas.tooltip_text == "Nowhere In Particular", "a crest node names its region")
	canvas.free()
	check(RegionIcon.slug_of("The Moonward Isles") == "moonward_isles", "slugs come from regions.json")
	completed = true

func test_card_info_carries_the_region_for_the_badge():
	var ui = _ui(72)
	var info = ui._card_info("base:kael")
	check(str(info.get("region", "")) == "Crimson Reach", "a champion card's region comes from its champion entry")
	completed = true

func test_roster_region_filter_shows_crests():
	var ui = _ui(73)
	ui.menus.show_champions()
	var pick = _named(ui.screen_root, "RegionFilter")
	check(pick is OptionButton, "the roster has a region picker")
	if pick is OptionButton:
		check(pick.get_item_icon(0) == null, "All regions has no crest")
		var with_icon = 0
		for i in range(1, pick.item_count):
			if pick.get_item_icon(i) != null:
				with_icon += 1
		check(pick.item_count > 2 and with_icon == pick.item_count - 1, "every region entry has its crest (%d of %d)" % [with_icon, pick.item_count - 1])
	completed = true

func test_library_region_chips_and_headers():
	var ui = _ui(74)
	ui.show_cards()
	var chips = 0
	var stack = [ui.screen_root]
	while not stack.is_empty():
		var n = stack.pop_back()
		if n is Button and n.icon != null and RegionIcon.has_icon(n.tooltip_text):
			chips += 1
		stack.append_array(n.get_children())
	check(chips >= 9, "region chips wear their crests (%d)" % chips)
	ui.cards_ui.group_by = "region"
	ui.cards_ui.filters["kinds"] = ["champion"]
	ui.show_cards()
	var crest = _named(ui.screen_root, "RegionIcon")
	check(crest != null and crest.use_painted, "grouping by region puts a painted crest on each header")
	completed = true

func test_deckbuilder_region_chips_filter_the_pool():
	var ui = _ui(75)
	ui.show_cards()
	ui.cards_ui.set_tab("decks")
	var d = ui.cards_ui.decks
	d.copy_deck("base:starter_veyra")
	d.refresh()
	var regions = d.pool_regions()
	check(regions.has("Crimson Reach") and regions.size() >= 2, "the pool spans regions (%s)" % str(regions.slice(0, 4)))
	d.bar.toggle_open()   # the crest chips live in the pool's FILTERS drawer (src/ui/filter_bar.gd)
	var crest_chip = _named(ui.screen_root, "PoolRegion_" + RegionIcon.slug_of("Crimson Reach"))
	check(crest_chip is Button and crest_chip.icon != null, "the deckbuilder shows crest chips")
	var all = d.pool_filtered().size()
	d.toggle("regions", "Crimson Reach")
	var only = d.pool_filtered()
	var lib = load("res://src/content/card_library.gd").new(ui.db)
	check(only.size() > 0 and only.size() < all, "a crest chip narrows the pool (%d of %d)" % [only.size(), all])
	check(only.all(func(id): return lib.region_of(id) == "Crimson Reach"), "to that region's cards")
	d.toggle("regions", "Crimson Reach")
	check(d.pool_filtered().size() == all, "tapping it again clears it")
	completed = true

func test_adventure_tiles_and_codex_show_painted_crests():
	var ui = _ui(76)
	ui.saves.delete_run(ui.PROFILE)
	ui.menus.adventure_setup().open_champion("base:champ_veyra")
	ui.menus.setup.open_picker()
	var leg = _named(ui.screen_root, "ChooseLeg0")
	check(leg is ArtTile and leg.crest == "Crimson Reach", "Journey legs carry the champion's region crest")
	ui.menus.setup.picker.jump("adventures")
	var any_crest = false
	var stack = [ui.screen_root]
	while not stack.is_empty():
		var n = stack.pop_back()
		if n is ArtTile and str(n.name).begins_with("ChooseAdv_") and n.crest != "":
			any_crest = RegionIcon.painted_texture(n.crest) != null
		stack.append_array(n.get_children())
	check(any_crest, "adventure tiles show their region's painted crest")
	ui.menus.show_codex()
	var cs = ui.menus.codex_screen
	cs.set_kind("regions")
	cs.open("regions", "The Gaslit Veil")
	var pic = _named(ui.screen_root, "CodexPicture")
	check(pic != null and pic.get("use_painted") == true, "a Codex region page shows the painted crest")
	completed = true

func test_portraits_carry_the_region():
	var ui = _ui(77)
	ui.saves.delete_run(ui.PROFILE)
	ui.menus.adventure_setup().open_champion("base:champ_veyra", "home", "champion")
	var p = _named(ui.screen_root, "SetupPick_base_champ_veyra")
	check(p != null and p.region == "Crimson Reach", "champion portraits know their region (crest top right)")
	completed = true
