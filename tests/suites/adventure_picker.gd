extends "res://tests/suite.gd"
# The paged adventure choice (src/ui/adventure_picker.gd, Thomas 2026-12-06): the Journey's legs with their regional
# paintings, then every adventure as picture tiles; page maths, choosing, swipes and the regional pictures.
const AdventurePicker = preload("res://src/ui/adventure_picker.gd")
const RegionArt = preload("res://src/content/region_art.gd")
const Journeys = preload("res://src/progression/journeys.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")
const CHAMP = "base:champ_veyra"

func _named(n, name) -> Variant:
	if n.is_queued_for_deletion():
		return null   # an old screen, freed at the end of the frame
	if n.name == name:
		return n
	for c in n.get_children():
		var f = _named(c, name)
		if f != null:
			return f
	return null

func _picker_ui(seed_value):
	var ui = make_ui(seed_value)
	ui.saves.save("picker_test", ui.saves.new_profile("picker_test"))
	ui.use_profile("picker_test")
	ui.saves.delete_run(ui.PROFILE)
	ui.menus.chosen_curses = []
	ui.menus.duo_on = false
	return ui

func test_page_maths():
	check(AdventurePicker.grid_for(Vector2(1600, 540)) == Vector2i(4, 2), "a phone-wide page holds 4 x 2 (%s)" % str(AdventurePicker.grid_for(Vector2(1600, 540))))
	check(AdventurePicker.grid_for(Vector2(1120, 460)) == Vector2i(3, 2), "the 1280 layout holds 3 x 2")
	check(AdventurePicker.grid_for(Vector2(200, 100)) == Vector2i(1, 1), "never less than one tile")
	check(AdventurePicker.grid_for(Vector2(9000, 9000)) == Vector2i(AdventurePicker.COLS_MAX, AdventurePicker.ROWS_MAX), "never more than the caps")
	var pages = AdventurePicker.plan_pages(true, ["a", "b", "c", "d", "e"], ["n1", "n2"], 2)
	check(pages.size() == 5, "Journey + 3 adventure pages + 1 Nightmare page (%d)" % pages.size())
	check(pages[0]["kind"] == "journey" and pages[3]["ids"] == ["e"] and pages[4]["nightmare"], "in that order")
	check(AdventurePicker.first_page(pages, "journey") == 0 and AdventurePicker.first_page(pages, "adventures") == 1 and AdventurePicker.first_page(pages, "nightmares") == 4, "jumps land on each part's first page")
	check(AdventurePicker.first_page(AdventurePicker.plan_pages(false, ["a"], [], 6), "journey") == -1, "no Journey page without legs")
	completed = true

func test_every_adventure_and_leg_is_on_a_page():
	var ui = _picker_ui(51)
	ui.menus.adventure_setup().open_champion(CHAMP)
	ui.menus.setup.open_picker()
	var p = ui.menus.setup.picker
	check(ui.screen == "choose_adventure", "the picture choice is open (%s)" % ui.screen)
	var shown = []
	for pg in p.pages:
		if pg["kind"] == "adventures":
			shown += pg["ids"]
	var want = p.adventure_ids(CHAMP)
	check(shown == want[0] + want[1], "every adventure the champion can take is on a page, easiest first")
	check(p.pages[p.page]["kind"] == "journey", "it opens where the chosen leg is")
	var legs = Journeys.new(ui.db, ui.progression).legs(CHAMP)
	for leg in legs:
		check(_named(ui.screen_root, "ChooseLeg%d" % leg["index"]) != null, "leg %d is a tile" % leg["index"])
	check(_named(ui.screen_root, "Embark") != null and _named(ui.screen_root, "PickerPrev").disabled, "EMBARK in the footer, no page before the first")
	# turning pages: arrows, swipes and the chips
	p.turn(1)
	check(p.page == 1 and _named(ui.screen_root, "AdventureGrid") != null, "the next page is a grid of adventures")
	p.turn(-5)
	check(p.page == 0, "turning stops at the first page")
	p.jump("nightmares")
	check(p.pages[p.page].get("nightmare", false) or want[1].is_empty(), "the Nightmares chip jumps to the Nightmares")
	p.turn(99)
	check(p.page == p.pages.size() - 1 and _named(ui.screen_root, "PickerNext").disabled, "turning stops at the last page")
	# a locked adventure can't be chosen
	var locked = ""
	for aid in want[0]:
		if ui.progression.why_adventure_locked(aid) != "":
			locked = aid
			break
	if locked != "":
		var before = ui.menus.setup.plan["adventure"]
		p.choose_adventure(locked)
		check(ui.menus.setup.plan["adventure"] == before and ui.screen == "choose_adventure", "a locked adventure stays unchosen")
	completed = true

func test_backdrop_follows_the_choice():
	var ui = _picker_ui(52)
	ui.menus.adventure_setup().open_champion(CHAMP)
	ui.menus.setup.open_picker()
	var p = ui.menus.setup.picker
	var leg = Journeys.new(ui.db, ui.progression).leg(CHAMP, 0)
	check(p.backdrop_picture() == p.leg_picture(CHAMP, leg) and ui.backdrop_picture == p.backdrop_picture(), "the chosen leg's picture is the backdrop")
	check(p.leg_picture(CHAMP, leg) == RegionArt.find(ui.db.champions[CHAMP]["region"], 1), "a leg shows its region's painting for that leg")
	var aid = p.adventure_ids(CHAMP)[0][1]
	p.choose_adventure(aid)
	check(ui.backdrop_picture == ArtFolder.find("adventures", aid), "an adventure's picture once one is chosen")
	p.back()
	check(ui.backdrop_picture == "" and ui.screen == "adventure_setup", "Back drops it")
	completed = true

func test_region_pictures():
	check(RegionArt.slug("The Moonward Isles") == "moonward_isles" and RegionArt.slug("Order of the Eternal Light") == "order_of_the_eternal_light", "region slugs")
	check(RegionArt.slug("Crimson Reach") == "crimson_reach" and RegionArt.slug("") == "", "plain names too")
	# every region with three or more bundled champions has its four pictures
	var counts = {}
	for c in db.champions.values():
		var r = str(c.get("region", ""))
		counts[r] = int(counts.get(r, 0)) + 1
	for r in counts:
		if r != "" and counts[r] >= 3:
			check(RegionArt.has_all(r), "%s has its four pictures" % r)
	check(RegionArt.find("Frostmere", 5) == RegionArt.find("Frostmere", 1), "numbers past four wrap round (any adventure may ask for more)")
	check(RegionArt.find("Nowhere Land", 1) == "", "an unknown region has none")
	completed = true
