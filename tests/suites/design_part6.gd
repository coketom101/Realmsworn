extends "res://tests/suite.gd"
# Design overhaul, part 6 (2026-12-26): Quests, pets, cosmetics, the Relic Forge, treasures, Gilded, team moves, the
# Weekly Cache and the sandbox.
const RowParts = preload("res://src/ui/row_parts.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")
const PetScript = preload("res://src/ui/pet.gd")

func test_a_locked_look_shows_how_far_you_are():
	var ui = make_ui(5)
	var cos = ui.cosmetics()
	check(cos.unlock_progress("back_eye") == [0, int(ui.goals.quest(cos.items["back_eye"]["unlock"]["achievement"])["target"])], "how far, of how much")
	check(not cos.unlock_name("back_eye").contains("(") and cos.unlock_name("back_eye").begins_with("Achievement: "), "and what leads to it, without the count")
	var mine = cos.items.keys().filter(func(id): return cos.is_owned(id))[0]
	check(cos.unlock_progress(mine).is_empty(), "nothing to count once it is yours")
	ui.menus.show_cosmetics()
	var b = ui.menus.cosmetics_screen.tiles["back_eye"]
	var bar = b.find_child("Gauge", true, false)
	check(b.disabled and bar != null and bar.show_behind_parent, "its button is a gauge that can't be pressed")
	completed = true

func test_gauge_and_stand():
	var bar = RowParts.gauge(3, 21, "3 of 21 found", Vector2(190, 26))
	check(is_equal_approx(bar.frac, 3.0 / 21.0) and bar.words == "3 of 21 found", "a gauge fills by its share")
	check(RowParts.gauge(9, 3, "", Vector2(10, 10)).frac == 1.0 and RowParts.gauge(1, 0, "", Vector2(10, 10)).frac == 1.0, "and never past its end")
	var pet = PetScript.new("pebble", 108.0)
	var s = RowParts.stand(pet, Vector2(200, 118), UITheme.GOLD)
	check(pet.get_parent() == s and s.custom_minimum_size == Vector2(200, 118), "a pet stands on its pedestal")
	completed = true

func test_pet_page_names_the_pet_with_you():
	var ui = make_ui(5)
	var cos = ui.cosmetics()
	var id = ui.menus.pets_screen.listed("all")[0] if ui.menus.pets_screen != null else cos.in_slot("pet").filter(func(x): return cos.is_owned(x) and str(cos.items[x]["look"].get("kind", "")) != "")[0]
	ui.equip_cosmetic(id)
	ui.menus.show_pets()
	var head = ui.screen_root.find_child("PetHead", true, false)
	check(head != null and head.find_child("WornPet", true, false) != null, "the pet you wear stands at the top")
	check(ui.menus.pets_screen.buttons[id].text == "Wearing" and ui.menus.pets_screen.buttons[id].disabled, "and its own button says so")
	completed = true

func test_treasure_head_is_one_plate():
	var ui = make_ui(5)
	ui.menus.show_treasures()
	var head = ui.screen_root.find_child("TreasureHead", true, false)
	check(head != null and head.find_child("TreasureRegionFilter", true, false) != null and head.find_child("TreasureOwnedOnly", true, false) is CheckButton, "the filters and the switch share it")
	completed = true

func test_gilded_page_shows_the_backs_it_pays():
	var ui = make_ui(5)
	ui.menus.show_gilded()
	var row = ui.screen_root.find_child("GildedSummary", true, false)
	var backs = row.get_children().filter(func(c): return str(c.name).begins_with("GildedBack_"))
	check(backs.size() == 3 and backs[0].find_child("Gauge", true, false) != null, "each back with its pages")
	completed = true
