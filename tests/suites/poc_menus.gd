extends "res://tests/suite.gd"
# PoC menus (Thomas, 2026-12-08: "tabs in tabs in tabs"; "this is the design i am after for both pc and phone"):
# the champion page is the one place to edit a champion (left section list, card, Play adventure, Swap), and the
# Adventures page is a painted world map with pins and a side panel with START (src/ui/world_map.gd).
const WorldMaps = preload("res://src/content/world_maps.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")
const CHAMP = "base:champ_veyra"

func _named(root, n) -> Variant:
	var all = root.find_children(n, "", true, false)
	return null if all.is_empty() else all[-1]

func test_every_adventure_has_a_place_on_a_map():
	var ui = runner.make_adventure_ui()
	check(not WorldMaps.maps().is_empty(), "the maps file loads")
	for m in WorldMaps.maps():
		check(ArtFolder.find("maps", m["art"]) != "", "%s has its painted map" % m["id"])
		for p in m["places"]:
			check(float(p["x"]) > 0.0 and float(p["x"]) < 1.0 and float(p["y"]) > 0.0 and float(p["y"]) < 1.0, "%s sits on the picture" % p["id"])
	var lost = []
	for aid in ui.db.adventures:
		var adv = ui.db.adventures[aid]
		if adv.get("generated", false):
			continue
		if WorldMaps.place_of(aid, adv)["place"] == WorldMaps.OTHER:
			lost.append(aid)
	check(lost.is_empty(), "every bundled adventure has a pin (add its region to assets/maps/world_maps.json): %s" % [lost])
	var grouped = WorldMaps.group({"a": {"region": "Frostmere"}, "b": {"region": "Nowhere"}}, ["a", "b"])
	check(grouped.get("frostmere", []) == ["a"] and grouped.get(WorldMaps.OTHER, []) == ["b"], "an unknown region goes under More adventures")
	check(WorldMaps.progress(["a", "b"], {"a": 2}) == [1, 2], "progress counts adventures won at least once")
	ui.free()
	completed = true

func test_adventure_opens_the_world_map():
	var ui = runner.make_adventure_ui()
	ui.saves.delete_run(ui.PROFILE)
	ui.profile["last_champion"] = CHAMP
	ui.menus.show_champion_first()
	var wm = ui.menus.world_map()
	check(ui.screen == "world_map" and wm.champ == CHAMP, "Adventure opens the map on the champion played last (%s)" % ui.screen)
	check(_named(ui.screen_root, "WorldMapView") != null, "the painted map fills the page")
	check(_named(ui.screen_root, "ChampionChip") != null and _named(ui.screen_root, "ChipSwap") != null, "the champion sits at the bottom left with Swap")
	check(_named(ui.screen_root, "ModesTile") != null, "Game modes is a tile on the left")
	var pins = ui.screen_root.find_children("Pin_*", "", true, false)
	check(pins.size() >= 5, "pins for the places this champion can go: %d" % pins.size())
	check(_named(ui.screen_root, "WorldMapPanel") == null, "no side panel until a pin is tapped")
	# the map tabs switch maps
	var tabs = ui.screen_root.find_children("MapTab_*", "", true, false)
	check(tabs.size() >= 2, "Regions and Worlds Beyond (and Astralab) tabs: %d" % tabs.size())
	wm.set_map("beyond_realms")
	check(wm.map_id == "beyond_realms" and _named(ui.screen_root, "Pin_neon_verge") != null, "Worlds Beyond shows its own pins")
	wm.set_map("base_world")
	# a pin opens the side panel; START sets out
	var pin = _named(ui.screen_root, "Pin_iron_dominion")
	check(pin != null, "the first adventure's place has a pin")
	if pin != null:
		pin.pressed.emit()
	check(wm.place_id == "iron_dominion" and _named(ui.screen_root, "WorldMapPanel") != null, "tapping it opens the side panel")
	check(wm.adventure == "base:adv_ashen_road", "with its playable adventure chosen (%s)" % wm.adventure)
	var go = _named(ui.screen_root, "StartAdventure")
	check(go != null and not go.disabled, "START is ready")
	check(_named(ui.screen_root, "PanelPicture") != null, "the panel shows the adventure's picture")
	wm.close_panel()
	check(wm.place_id == "", "X closes it")
	wm.open_place("iron_dominion")
	_named(ui.screen_root, "StartAdventure").pressed.emit()
	check(ui.run != null and ui.run.state["adventure"] == "base:adv_ashen_road" and ui.run.state["champion"] == ui.db.champions[CHAMP]["card"],
		"START sets out with this champion")
	ui.abandon_run()
	ui.free()
	completed = true

func test_journey_tile_and_swap():
	var ui = runner.make_adventure_ui()
	ui.saves.delete_run(ui.PROFILE)
	ui.profile["journeys"] = {}
	var wm = ui.menus.world_map()
	wm.open(CHAMP)
	var tile = _named(ui.screen_root, "JourneyTile")
	check(tile != null and not tile.disabled, "the Journey tile offers the next leg")
	if tile != null:
		tile.pressed.emit()
	check(wm.journey == 0 and wm.place_id != "" and _named(ui.screen_root, "StartAdventure") != null, "it chooses that leg and opens its place's panel")
	# more options: the old page, Back returns here
	wm.more_options()
	check(ui.screen == "adventure_setup" and ui.menus.setup.tab == "options" and int(ui.menus.setup.plan["journey"]) == 0, "More options opens duo and testing on the same choice")
	ui.menus.setup.back()
	check(ui.screen == "world_map", "and Back returns to the map")
	# Swap: the roster picks, then the map comes back on the new champion
	var other = ""
	for id in ui.db.champions:
		if id != CHAMP and ui.progression.why_locked(id) == "":
			other = id
			break
	wm.swap_champion()
	check(ui.screen == "champions" and ui.menus.roster_pick != null, "Swap opens the roster to pick")
	ui.menus.pick_champion(other)
	check(ui.screen == "world_map" and wm.champ == other, "picking one comes back to the map with it")
	# the champion chip opens the champion page; its Back returns to the map
	wm.open_champion_page()
	check(ui.screen == "champion" and ui.menus.selected_champion == other, "the chip opens the champion page (%s)" % ui.screen)
	ui.menus.champion_back.call()
	check(ui.screen == "world_map", "whose Back returns to the map")
	ui.free()
	completed = true

func test_champion_page_sections():
	var ui = runner.make_adventure_ui()
	ui.menus.champion_back = null
	ui.menus.show_champions(CHAMP)
	check(ui.screen == "champion", "a champion opens its own page")
	for key in ["gameplan", "constellation", "rewards", "deck", "relics", "marks", "looks"]:
		check(_named(ui.screen_root, "ChampionSection_" + key) != null, "the left list has %s" % key)
	check(_named(ui.screen_root, "ChampionCard") != null and _named(ui.screen_root, "ChampionAdventure") != null, "the card with Play adventure on the right")
	check(_named(ui.screen_root, "SwapChampion") != null, "Swap champion under the list")
	for key in ["rewards", "deck", "relics", "marks", "looks"]:
		ui.menus._on_champion_tab(CHAMP, key)
		check(ui.menus.champion_tab == key and _named(ui.screen_root, "ChampionTabBody") != null, "%s opens in place" % key)
	ui.menus._on_champion_tab(CHAMP, "relics")
	check(_named(ui.screen_root, "SignatureSlot") != null, "Relics holds the signature relic slot")
	check(_named(ui.screen_root, "TreasureSlot") != null, "and the treasure carried into adventures")
	ui.menus._on_champion_tab(CHAMP, "constellation")
	check(ui.screen == "constellation", "Constellation opens full screen (%s)" % ui.screen)
	_named(ui.screen_root, "ChampionPortrait")
	ui.menus.show_champions(CHAMP)
	_named(ui.screen_root, "ChampionAdventure").pressed.emit()
	check(ui.screen == "world_map" and ui.menus.world_map().champ == CHAMP, "Play adventure opens the map on this champion")
	ui.menus.world_map().back()
	check(ui.screen == "champion", "and Back comes back to the page")
	ui.menus.champion_tab = "gameplan"
	ui.free()
	completed = true
