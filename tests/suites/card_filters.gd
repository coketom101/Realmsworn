extends "res://tests/suite.gd"
# Filters and search on the card lists (2026-12-10, Thomas: "Can we have more filters such as keywords and search"):
# the shared filter bar (src/ui/filter_bar.gd) on the library, the deckbuilder pool, the run viewer and the Codex,
# keyword filters that also find cards granting the keyword, multi-word search, and typing that refreshes only the list.
const CardLibrary = preload("res://src/content/card_library.gd")
const FilterBar = preload("res://src/ui/filter_bar.gd")
const RunViewer = preload("res://src/ui/run_viewer.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")

func _ui(seed_value):
	var ui = make_ui(seed_value)
	ui.saves.save("filter_test", ui.saves.new_profile("filter_test"))
	ui.use_profile("filter_test")
	return ui

# The relic cards on the newest page (old pages wait to be freed outside the scene tree).
func _relic_tiles(ui) -> Array:
	var pages = ui.screen_root.get_children().filter(func(n): return not n.is_queued_for_deletion())
	if pages.is_empty():
		return []
	return pages[-1].find_children("RelicChoice_*", "Button", true, false).filter(func(n): return not n.is_queued_for_deletion())

func _last(ui, name) -> Variant:
	var found = ui.screen_root.find_children(name, "", true, false).filter(func(n): return not n.is_queued_for_deletion())
	return found[-1] if not found.is_empty() else null

func test_keyword_filters_find_printed_and_granted_keywords():
	var lib = CardLibrary.new(db)
	var elusive = lib.filtered({"keywords": ["elusive"]})
	check(elusive.any(func(id): return db.cards[id].get("keywords", []).has("elusive")), "cards that print Elusive")
	var granted = elusive.filter(func(id): return not db.cards[id].get("keywords", []).has("elusive"))
	check(not granted.is_empty(), "and cards that grant it (%d)" % granted.size())
	check(granted.all(func(id): return JSON.stringify(db.cards[id]).contains("elusive")), "only cards whose effects name it")
	var two = lib.filtered({"keywords": ["elusive", "tough"]})
	var tough = lib.filtered({"keywords": ["tough"]})
	check(two.size() >= max(elusive.size(), tough.size()) and two.size() <= elusive.size() + tough.size(), "two keywords show cards with either")
	var printed = lib.filtered({"keyword": "elusive"})
	check(printed.all(func(id): return db.cards[id].get("keywords", []).has("elusive")), "the old single keyword pick stays printed-only")
	var counts = lib.keyword_counts(lib.all_ids())
	check(counts.size() > 10 and counts[0][1] >= counts[-1][1], "keyword counts come most first")
	var el = counts.filter(func(kc): return kc[0] == "elusive")
	check(not el.is_empty() and el[0][1] == elusive.size(), "a keyword's count is the cards its chip shows")
	completed = true

func test_search_needs_every_word_anywhere():
	var lib = CardLibrary.new(db)
	var ids = lib.filtered({"text": "draw"})
	var both = lib.filtered({"text": "draw spell"})
	check(not ids.is_empty() and both.size() <= ids.size(), "more words narrow the list")
	check(both.all(func(id): return lib.search_text(id).contains("draw") and lib.search_text(id).contains("spell")), "every word must appear")
	check(not lib.filtered({"text": "crimson reach"}).is_empty(), "the region name is searched")
	check(lib.filtered({"text": "  "}).size() == lib.all_ids().size(), "blank search shows everything")
	completed = true

func test_filter_bar_counts_and_chips():
	var f = CardLibrary.blank()
	check(FilterBar.active_count(f) == 0 and FilterBar.active_chips(f).is_empty(), "nothing on")
	f["costs"] = [2, 7]
	f["keywords"] = ["elusive"]
	f["text"] = "dragon"
	check(FilterBar.active_count(f) == 3, "the text is not counted as a filter")
	var chips = FilterBar.active_chips(f, {"elusive": "Elusive"})
	check(chips.map(func(c): return c[2]) == ["Cost 2", "Cost 7+", "Elusive"], "chips in section order with readable labels: %s" % str(chips))
	completed = true

func test_library_bar_typing_keeps_the_search_box():
	var ui = _ui(301)
	ui.show_cards()
	var cs = ui.cards_ui
	var box = cs.bar.search_box
	check(box != null and is_instance_valid(box), "the library has a search box")
	var renders = ui.render_count
	box.text = "ashmask"
	cs.bar.type_text("ashmask")
	check(cs.shown_ids.has("base:oren"), "typing filters the cards: %s" % str(cs.shown_ids.slice(0, 4)))
	check(cs.bar.search_box == box and not box.is_queued_for_deletion(), "the search box stays (focus and keyboard kept)")
	check(ui.render_count == renders + 1, "only the results were drawn again")
	cs.bar.type_text("")
	cs.set_keyword("elusive")
	check(not cs.shown_ids.is_empty() and cs.shown_ids.all(func(id): return cs.lib.keywords_of(id).has("elusive")), "a keyword chip filters")
	check(_last(ui, "CardsOn_elusive") != null, "and shows as an on chip with an x")
	cs.bar.toggle("keywords", "elusive")
	check(cs.filters["keywords"].is_empty(), "the x takes it off")
	check(_last(ui, "CardsKeyword_elusive") != null, "the PC column shows keyword chips at once")
	completed = true

func test_phone_library_folds_filters_into_a_drawer():
	var ui = _ui(302)
	ui.profile["settings"]["ui_layout"] = "phone"
	ui.apply_settings()
	ui.show_cards()
	var cs = ui.cards_ui
	check(UITheme.phone_pages and _last(ui, "CardsToggle") != null, "phones get a FILTERS button")
	check(_last(ui, "CardsDrawer") == null and _last(ui, "CardsKeyword_elusive") == null, "the drawer starts closed")
	cs.bar.toggle_open()
	check(_last(ui, "CardsDrawer") != null and _last(ui, "CardsKeyword_tough") != null, "it opens with keyword icons")
	var kw = _last(ui, "CardsKeyword_tough")
	check(kw is Button and kw.icon != null, "keyword chips wear their icons")
	ui.profile["settings"]["ui_layout"] = "pc"
	ui.apply_settings()
	completed = true

func test_deckbuilder_pool_filters_by_keyword_and_rarity():
	var ui = _ui(303)
	ui.show_cards()
	ui.cards_ui.set_tab("decks")
	var d = ui.cards_ui.decks
	d.copy_deck("base:starter_veyra")
	d.refresh()
	var all = d.pool_filtered().size()
	d.bar.toggle("keywords", "overwhelm")
	var ow = d.pool_filtered()
	check(ow.size() > 0 and ow.size() < all, "a keyword narrows the pool (%d of %d)" % [ow.size(), all])
	check(ow.all(func(id): return d.lib().keywords_of(id).has("overwhelm")), "to cards with it")
	d.bar.toggle("rarities", "epic")
	check(d.pool_filtered().all(func(id): return d.lib().rarity_of(id) == "epic"), "rarity chips work too")
	d.bar.clear()
	check(d.pool_filtered().size() == all, "Clear all")
	completed = true

func test_run_viewer_filters_deck_powers_and_items():
	var list = [{"id": "a", "name": "Ember Crown", "text": "Grant allies Elusive.", "rarity": "epic", "kind": "relic"},
		{"id": "b", "name": "Quiet Step", "text": "Draw 1.", "rarity": "common", "kind": "power"}]
	check(RunViewer.filter_entries(db, list, {"text": "ember"}).size() == 1, "search by name")
	check(RunViewer.filter_entries(db, list, {"text": "draw quiet"}).size() == 1, "words anywhere")
	check(RunViewer.filter_entries(db, list, {"rarities": ["common"]})[0]["id"] == "b", "rarity")
	check(RunViewer.filter_entries(db, list, {"kinds": ["relic"]})[0]["id"] == "a", "relics or powers")
	var ui = runner.make_adventure_ui()
	ui.saves.delete_run(ui.PROFILE)
	var adv = ui.db.adventures.keys()[0]
	ui.menus.adventure_setup().open(adv, "", ui.db.champions.keys()[0])
	ui.menus.adventure_setup().embark()
	var viewer = ui.open_run_viewer("deck")
	check(viewer != null and viewer.bars.has("deck"), "the deck tab has a filter bar")
	var all = viewer.shown.size()
	viewer.bars["deck"].toggle("kinds", "spell")
	check(viewer.shown.size() < all and viewer.shown.all(func(id): return ui.db.cards[id]["type"] == "spell"), "type chips filter your deck")
	viewer.bars["deck"].clear()
	viewer.bars["deck"].type_text("zzzz no such card")
	check(viewer.shown.is_empty(), "the search finds nothing for nonsense")
	viewer.show_tab("powers")
	check(viewer.bars.has("powers"), "powers and relics have their own bar")
	viewer.close()
	ui.free()
	completed = true

func test_codex_keyword_filter():
	var ui = _ui(304)
	ui.menus.show_codex()
	var cs = ui.menus.codex_screen
	cs.set_kind("relics")
	var all = cs.shown.size()
	cs.bar.toggle("keywords", "elusive")
	check(not cs.shown.is_empty(), "relics that name Elusive")
	check(cs.shown.all(func(id): return cs.codex.entry_keywords("relics", id).has("elusive")), "only those")
	check(cs.codex.filtered("relics", cs.filters).size() < cs.codex.count("relics"), "fewer than every relic (%d shown of %d)" % [cs.shown.size(), all])
	cs.bar.toggle_open()
	check(_last(ui, "CodexKeyword_elusive") != null, "the drawer lists keywords with icons")
	completed = true

func test_relic_picker_search_and_rarity():
	var ui = make_ui(305)
	var champ = "base:champ_veyra"
	var relics = ui.db.relics.keys().filter(func(r): return not str(r).contains("+") and ui.db.relics[r].get("universal", false)).slice(0, 30)
	for rid in relics:
		ui.progression.grant_relic(rid)
	ui.progression.add_xp(champ, 6000)
	ui.menus.champion_tab = "relics"
	ui.menus.show_champions(champ)
	ui.menus._on_relic_slot(champ, 0)
	var choices = ui.menus.relic_choices(champ, 0)
	check(choices.size() > ui.menus.RELIC_FILTER_FROM, "a picker with many relics (%d)" % choices.size())
	var bar = ui.menus.relic_bar
	check(bar != null and _last(ui, "RelicSearch") != null, "it has a search box")
	var name = str(ui.db.relics[choices[3]]["name"])
	bar.type_text(name)
	var tiles = _relic_tiles(ui)
	check(tiles.size() >= 1 and tiles.size() < choices.size(), "typing a name narrows the cards (%d of %d)" % [tiles.size(), choices.size()])
	check(_last(ui, "RelicChoice_" + choices[3].replace(":", "_")) != null, "to the one named")
	bar.type_text("")
	var rarity = str(ui.db.relics[choices[0]].get("rarity", "common"))
	bar.toggle("rarities", rarity)
	var picked = ui.menus.relic_entries(ui.menus.relic_choices(champ, 0)).filter(func(e): return e["rarity"] == rarity)
	tiles = _relic_tiles(ui)
	check(tiles.size() == picked.size(), "a rarity chip shows only that rarity (%d)" % tiles.size())
	bar.clear()
	ui.menus._on_relic_slot(champ, 0)
	completed = true
