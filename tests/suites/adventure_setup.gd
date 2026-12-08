extends "res://tests/suite.gd"
# Adventure setup (Thomas, 2026-12-06): after picking a champion the setup page changes relics, stars and the
# Journey leg without the Champions section; the Journeys tab picks the champion first; a finished run's
# "Start a new adventure" goes to the adventure list and "Play again" to this page.
const Journeys = preload("res://src/progression/journeys.gd")
const ADV = "base:adv_ashen_road"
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

func _inside(n, parent) -> bool:
	var p = n
	while p != null:
		if p == parent:
			return true
		p = p.get_parent()
	return false

func _setup_ui(seed_value):
	var ui = make_ui(seed_value)
	# a fresh profile of its own: these tests equip relics and buy stars, which must not leak into other suites
	ui.saves.save("setup_test", ui.saves.new_profile("setup_test"))
	ui.use_profile("setup_test")
	ui.saves.delete_run(ui.PROFILE)
	ui.menus.chosen_curses = []
	ui.menus.duo_on = false
	return ui

func test_picking_a_champion_opens_the_setup_page():
	var ui = _setup_ui(41)
	ui.menus.show_adventure_champions(ADV)
	ui.menus.open_setup(ADV, "", CHAMP, "")
	check(ui.screen == "adventure_setup" and ui.run == null, "picking a champion opens the setup page, no run yet (%s)" % ui.screen)
	var embark = _named(ui.screen_root, "Embark")
	var footer = _named(ui.screen_root, "SetupFooter")
	var body = _named(ui.screen_root, "SetupBody")
	check(embark != null and footer != null and _inside(embark, footer) and not _inside(embark, body), "EMBARK sits under the page, outside the scroll list")
	for t in ["relics", "stars", "marks", "gameplan"]:
		check(_named(ui.screen_root, "SetupTab_" + t) != null, "a %s tab" % t)
	var pick = _named(ui.screen_root, "ChooseAdventure")
	check(pick != null and _inside(pick, footer), "CHOOSE ADVENTURE sits in the footer beside EMBARK")
	check(_named(ui.screen_root, "RelicSlot0") != null and _named(ui.screen_root, "SignatureSlot") != null, "the relic slots are the champion page's")
	for t in ["stars", "marks", "gameplan"]:
		ui.menus.setup.set_tab(t)
		check(ui.screen == "adventure_setup" and _named(ui.screen_root, "Embark") != null, "the %s tab draws on the setup page" % t)
	completed = true

func test_relics_change_on_the_setup_page_and_the_run_takes_them():
	var ui = _setup_ui(42)
	var rid = ""
	ui.progression.equip_relic(CHAMP, 0, "")
	for id in ui.menus._sorted_relics(ui.menus._relic_ids()):
		if str(ui.db.relics[id].get("champion", "")) == "" and ui.progression.why_cannot_equip(CHAMP, 0, id) == "":
			rid = id
			break
	if rid == "":
		for id in ui.db.relics:
			if str(ui.db.relics[id].get("champion", "")) == "" and ui.db.relics[id].has("rarity") and not ui.menus._relic_ids().has(id):
				ui.profile["relics"][id] = 1
				if ui.progression.why_cannot_equip(CHAMP, 0, id) == "":
					rid = id
					break
				ui.profile["relics"].erase(id)
	check(rid != "", "a relic to equip")
	ui.menus.open_setup(ADV, "", CHAMP, "")
	ui.menus._on_relic_slot(CHAMP, 0)
	check(ui.screen == "adventure_setup" and _named(ui.screen_root, "RelicPicker") != null, "a slot opens the picture picker on the setup page")
	ui.menus._on_relic_set(CHAMP, 0, rid)
	check(ui.screen == "adventure_setup", "equipping keeps the setup page (%s)" % ui.screen)
	check(ui.progression.loadout(CHAMP)[0] == rid, "the relic is in the slot")
	ui.menus.setup.embark()
	check(ui.run != null and ui.run.state.get("adventure", "") == ADV, "EMBARK starts the adventure")
	check(ui.run != null and ui.run.state.get("relics", []).has(ui.progression.ranked_relic(rid)), "with the relic picked there")
	ui.abandon_run()
	ui.progression.equip_relic(CHAMP, 0, "")
	completed = true

func test_stars_and_variants_change_on_the_setup_page():
	var ui = _setup_ui(43)
	for k in ["wild_fragments", "gemstones"]:
		ui.progression.add_currency(k, 5000)
	for k in ["star_crystals", "nova_crystals", "fragments"]:
		ui.progression.add_currency(ui.progression.currency_key(CHAMP, k), 50)
	ui.menus.adventure_setup().open(ADV, "", CHAMP, "", [], "champions", "stars")
	var cid = ui.progression.active_constellation(CHAMP)
	var open = ""
	for n in ui.db.constellations[cid]["nodes"]:
		if ui.progression.why_cannot_unlock(cid, n["id"]) == "":
			open = n["id"]
			break
	check(_named(ui.screen_root, "Star_s1") != null, "every star is a row with its text")
	if open != "":
		var b = _named(ui.screen_root, "Unlock_" + open)
		check(b != null, "an open star has an Unlock button")
		if b != null:
			b.pressed.emit()
		check(ui.progression.node_unlocked(cid, open) and ui.screen == "adventure_setup", "Unlock buys the star and stays here")
	# the star map opens from here and its Back comes back
	ui.menus.setup.open_constellation()
	check(ui.screen == "constellation", "the star map opens")
	var back = ui.screen_root.find_children("*", "Button", true, false).filter(func(x): return x.has_meta("back"))
	check(not back.is_empty(), "the star map has a Back")
	if not back.is_empty():
		back[-1].pressed.emit()   # the newest screen's (the old one is freed at the end of the frame)
	check(ui.screen == "adventure_setup", "and Back returns to the setup page (%s)" % ui.screen)
	# variants switch here when a champion has more than one
	for champ in ui.db.champions:
		var ids = ui.progression.constellations_for(champ)
		if ids.size() > 1:
			ui.menus.adventure_setup().open(ADV, "", champ, "", [], "champions", "stars")
			var other = ids[1] if ui.progression.active_constellation(champ) == ids[0] else ids[0]
			var vb = _named(ui.screen_root, "Variant_" + other.replace(":", "_"))
			check(vb != null, "variant buttons for " + champ)
			if vb != null:
				vb.pressed.emit()
			check(ui.progression.active_constellation(champ) == other, "a variant button switches the constellation")
			break
	completed = true

func test_journey_legs_from_the_adventure_flow():
	var ui = _setup_ui(44)
	ui.profile["journeys"] = {}
	var legs = Journeys.new(ui.db, ui.progression).legs(CHAMP)
	var first = legs[0]
	check(first["why"] == "" and first["adventure"] != "", "the first leg is open")
	# picking the leg's own adventure counts as the leg
	ui.menus.open_setup(first["adventure"], "", CHAMP, "")
	check(int(ui.menus.setup.plan["journey"]) == 0, "the next leg's adventure counts as that leg")
	check(str(_named(ui.screen_root, "SetupSummary").text).contains("Journey leg 1"), "the footer says so")
	# another adventure: the Journey tab chooses a leg, which takes its adventure
	var other = ""
	for id in ui.menus.adventure_order():
		if id != first["adventure"] and ui.progression.why_adventure_locked(id) == "" and ui.db.adventure_champions(ui.db.adventures[id]).has(CHAMP):
			other = id
			break
	ui.menus.open_setup(other, "", CHAMP, "")
	check(int(ui.menus.setup.plan["journey"]) == -1, "another adventure is not a leg")
	ui.menus.setup.open_picker()
	check(ui.screen == "choose_adventure", "CHOOSE ADVENTURE opens the picture choice (%s)" % ui.screen)
	ui.menus.setup.picker.jump("journey")
	var choose = _named(ui.screen_root, "ChooseLeg0")
	check(choose != null, "its Journey page offers the open leg")
	if choose != null:
		choose.pressed.emit()
	check(ui.menus.setup.plan["adventure"] == first["adventure"] and int(ui.menus.setup.plan["journey"]) == 0, "choosing it switches the adventure")
	check(ui.screen == "choose_adventure", "and stays on the picture choice")
	ui.menus.setup.embark()
	check(ui.run != null and ui.run.state.get("journey", {}).get("leg", -1) == 0, "EMBARK starts the Journey leg")
	ui.abandon_run()
	# champion first: the BY CHAMPION tab of the adventure list
	ui.menus.show_adventures()
	check(_named(ui.screen_root, "JourneysTab") != null, "the adventure list has a By champion tab")
	ui.menus.adventure_setup().show_champion_first()   # the champion grid (Adventure on the home menu opens the one-screen page now)
	check(ui.screen == "journey_champions" and ui.menus.setup.journey_flow != null and ui.menus.setup.journey_flow.get_child_count() > 0, "it lists champions")
	ui.menus.setup.open_champion(CHAMP)
	check(ui.screen == "adventure_setup" and ui.menus.setup.tab == "relics", "a champion opens on its relics (set up the champion first)")
	check(ui.menus.setup.plan["adventure"] == first["adventure"] and int(ui.menus.setup.plan["journey"]) == 0, "with its next Journey leg chosen")
	var next = _named(ui.screen_root, "ChooseAdventure")
	check(next != null and next.text == "CHOOSE ADVENTURE", "the next step is CHOOSE ADVENTURE")
	if next != null:
		next.pressed.emit()
	check(ui.screen == "adventure_setup" and ui.menus.setup.tab == "adventure" and _named(ui.screen_root, "ChooseLeg0") != null, "it opens the Adventure tab in place, with the Journey's legs (%s)" % ui.menus.setup.tab)
	var big = _named(ui.screen_root, "OpenPicturePages")
	check(big != null, "the full-screen picture pages are a button away")
	if big != null:
		big.pressed.emit()
	check(ui.screen == "choose_adventure" and ui.menus.setup.picker.pages[ui.menus.setup.picker.page]["kind"] == "journey", "it opens on the Journey page, where the chosen leg is")
	# or any adventure from the pages
	var at = -1
	for i in range(ui.menus.setup.picker.pages.size()):
		var pg = ui.menus.setup.picker.pages[i]
		if pg["kind"] == "adventures" and pg["ids"].has(other):
			at = i
	check(at > 0, "the other adventure is on a page")
	ui.menus.setup.picker.turn(at - ui.menus.setup.picker.page)
	var pick = _named(ui.screen_root, "ChooseAdv_" + other.replace(":", "_"))
	check(pick != null, "its page shows it as a picture tile")
	if pick != null:
		pick.pressed.emit()
	check(ui.menus.setup.plan["adventure"] == other and int(ui.menus.setup.plan["journey"]) == -1, "choosing one plays it (not as a Journey leg)")
	ui.menus.setup.picker.back()
	check(ui.screen == "adventure_setup", "the picture choice's Back returns to the setup page")
	ui.menus.setup.back()
	check(ui.screen == "journey_champions", "Back returns to the champion list")
	# the Champions section sets out through the same page
	ui.menus.champion_tab = "journey"
	ui.menus.show_champions(CHAMP)
	var go = _named(ui.screen_root, "ChampionAdventure")
	check(go != null and not go.disabled, "the champion page has an Adventure button")
	if go != null:
		go.pressed.emit()
	var wm = ui.menus.world_map()
	check(ui.screen == "world_map" and wm.champ == CHAMP and wm.journey == 0, "it opens the Adventures map on the champion with its next leg chosen (%s)" % ui.screen)
	wm.back()
	check(ui.screen == "champion", "and Back returns to the champion page (%s)" % ui.screen)
	var ready = _named(ui.screen_root, "JourneyGetReady0")
	check(ready != null, "the champion page's Journey legs open the map too")
	if ready != null:
		ready.pressed.emit()
	check(ui.screen == "world_map" and wm.journey == 0 and wm.place_id != "" and _named(ui.screen_root, "StartAdventure") != null, "with that leg chosen and its side panel open")
	wm.start()
	check(ui.run != null and ui.run.state.get("journey", {}).get("leg", -1) == 0, "and START sets out on it")
	ui.abandon_run()
	ui.menus.champion_tab = "gameplan"
	completed = true

func test_modes_and_duos_go_through_the_setup_page():
	var ui = _setup_ui(45)
	ui.menus.open_setup("", "base:mode_random", CHAMP, "")
	check(ui.screen == "adventure_setup" and _named(ui.screen_root, "SetupTab_adventure") == null, "a mode's setup has no Adventure tab")
	ui.menus.setup.embark()
	check(ui.run != null and ui.run.state.get("mode_id", "") == "base:mode_random", "EMBARK starts the mode")
	ui.abandon_run()
	ui.menus.duo_on = true
	var pair = ui.db.adventure_champions(ui.db.adventures[ADV]).filter(func(c): return ui.progression.is_unlocked(c))
	check(pair.size() >= 2, "two unlocked champions for a duo")
	ui.menus.show_adventure_champions(ADV, "", pair[0])
	ui.menus.open_setup(ADV, "", pair[0], pair[1])
	check(_named(ui.screen_root, "SetupPartner") != null, "the partner shows on the setup page")
	check(ui.menus.setup.why_not_embark() == "", "the duo can set out: " + ui.menus.setup.why_not_embark())
	ui.menus.setup.embark()
	check(ui.run != null and ui.run.state.get("second_champion", "") == pair[1], "the duo starts with the partner")
	ui.abandon_run()
	ui.menus.duo_on = false
	completed = true

func test_a_finished_run_starts_a_new_adventure_or_plays_again():
	var ui = _setup_ui(46)
	ui.start_adventure(ADV, CHAMP, 46)
	ui.run.state["status"] = "won"
	ui.run.state["combat"] = {}
	ui.show_run()
	var back = _named(ui.screen_root, "EndRunBack")
	check(back != null and back.text.contains("ADVENTURES"), "the title-bar Back goes to the adventures")
	check(_named(ui.screen_root, "EndRunMenu") != null, "Main menu is still there")
	var again = _named(ui.screen_root, "EndRunPlayAgain")
	check(again != null, "Play again")
	if again != null:
		again.pressed.emit()
	check(ui.run == null and ui.screen == "adventure_setup", "Play again ends the run and opens the setup page (%s)" % ui.screen)
	check(ui.menus.setup.plan["adventure"] == ADV and ui.menus.setup.plan["champion"] == CHAMP, "for the same adventure and champion")
	ui.start_adventure(ADV, CHAMP, 47)
	ui.run.state["status"] = "lost"
	ui.run.state["combat"] = {}
	ui.show_run()
	var fresh = _named(ui.screen_root, "EndRunAdventures")
	check(fresh != null and fresh.text == "Start a new adventure", "Start a new adventure")
	if fresh != null:
		fresh.pressed.emit()
	check(ui.run == null and ui.screen == "world_map" and ui.saves.load_run(ui.PROFILE) == null, "goes to the Adventures map, not the main menu (%s)" % ui.screen)
	completed = true
