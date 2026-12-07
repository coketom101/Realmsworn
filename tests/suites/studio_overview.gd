extends "res://tests/suite.gd"
# Realmsworn 2.0 batch 6: the studio's CONTENT tab in astralab's workshop layout (panels of regions, packs,
# subtypes, your pack, keywords and effect words; a detail panel that fills in on a pick).
const StudioOverview = preload("res://src/ui/studio_overview.gd")
const Vocab = preload("res://src/content/vocabulary.gd")

func _find(node, name) -> Variant:
	if node.is_queued_for_deletion():
		return null   # a page redrawn by show() waits to be freed
	if node.name == name:
		return node
	for c in node.get_children():
		var f = _find(c, name)
		if f != null:
			return f
	return null

func test_overview_data_counts_what_the_game_holds():
	var d = StudioOverview.data(db, {}, {"cards": {"custom:a": {}, "custom:b": {}}})
	check(d["keywords"].size() == db.keywords.size(), "every keyword is listed")
	check(d["subtypes"].size() == db.subtypes.size(), "every subtype is listed")
	check(d["words"].size() == Vocab.OPS.size(), "every effect word is listed")
	var ow = d["keywords"].filter(func(k): return k["id"] == "overwhelm")
	check(ow.size() == 1 and ow[0]["cards"] > 0 and ow[0]["pack"] == "base", "a keyword knows its pack and how many cards print it")
	check(d["packs"][0]["id"] == "base" and d["packs"][0]["total"] > 0, "the game's own content comes first among packs")
	check(d["regions"].size() > 0 and d["regions"].all(func(r): return r["champions"] > 0), "regions come from the champions")
	check(d["yours"]["cards"] == 2 and d["your_total"] == 2, "your pack's entries are counted per kind")
	var damage = d["words"].filter(func(w): return w["id"] == "damage")
	check(damage.size() == 1 and damage[0]["uses"] > 0, "effect words count their uses in abilities")
	check(d["words"][0]["uses"] >= d["words"][-1]["uses"], "the most used words come first")
	check(StudioOverview.initials("The Moonward Isles") == "MI" and StudioOverview.initials("Realmsworn") == "RE", "pack initials skip 'The'")
	check(StudioOverview.plain_template("Deal {amount} to {target}") == "Deal <amount> to <target>", "templates read without braces")
	completed = true

func test_menu_opens_the_content_tab_and_picks_fill_the_detail():
	var ui = make_ui(11)
	ui.open_studio()
	var st = ui.studio
	check(st.kind == "overview", "the first visit from the menu opens the CONTENT tab")
	check(_find(ui.screen_root, "StudioOverview") != null, "the overview page is shown")
	for n in ["OverRegions", "OverPacks", "OverSubtypes", "OverYours", "OverKeywords", "OverWords", "OverDetail"]:
		check(_find(ui.screen_root, n) != null, "panel %s is shown" % n)
	check(_find(ui.screen_root, "OverHint") != null, "the detail panel starts with a hint")
	check(_find(ui.screen_root, "Tab_overview") != null and _find(ui.screen_root, "Tab_cards") != null, "Content is a tab beside the editors")
	st.overview.pick("keyword", "overwhelm")
	var title = _find(ui.screen_root, "OverTitle")
	check(title != null and title.text == str(db.keywords["overwhelm"]["name"]), "picking a keyword shows it in the detail panel")
	check(_find(ui.screen_root, "OverOpen") != null, "a keyword can be opened in its editor")
	st.overview.pick("word", "damage")
	title = _find(ui.screen_root, "OverTitle")
	check(title != null and title.text == "Damage", "picking an effect word shows it")
	st.overview.open_keyword("overwhelm")
	check(st.kind == "keywords" and st.selected == "overwhelm", "Open in editor goes to the Keywords tab with it selected")
	st.on_new()
	check(st.selected != "" and st.model.is_custom("keywords", st.selected), "the editors still work after the overview")
	st.select_kind("overview")
	st.on_duplicate()
	st.on_delete()
	st.on_new()
	check(st.kind == "overview", "entry buttons do nothing on the CONTENT tab")
	var yours = _find(ui.screen_root, "Yours_keywords")
	check(yours != null and yours.text.ends_with("1"), "your pack panel counts the new keyword")
	ui.show_menu()
	ui.open_studio()
	check(ui.studio.kind == "overview", "the studio reopens where you left it")
	st.select_kind("cards")
	ui.show_menu()
	ui.open_studio()
	check(ui.studio.kind == "cards", "a later visit keeps the tab you were on")
	completed = true

func test_new_keyword_tile_starts_a_keyword():
	var ui = make_ui(12)
	ui.open_studio()
	var add = _find(ui.screen_root, "OverNewKeyword")
	check(add != null, "the keyword panel starts with a + tile")
	ui.studio.overview.new_keyword()
	check(ui.studio.kind == "keywords" and ui.studio.model.is_custom("keywords", ui.studio.selected), "+ makes a new keyword in the editor")
	completed = true
