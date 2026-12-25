extends "res://tests/suite.gd"
# One-screen adventure setup (Thomas, 2026-12-08): Adventure on the home menu opens the setup page on the champion
# played last; its tabs choose the champion, the adventure, the champion's own looks (card back, board, Nexus, pet)
# and run options in place. Looks per champion live in src/progression/cosmetics.gd (champion_choice/equip_for).
# Also the slow-page fixes found in the same sweep (Treasure Vault, Journey legs, Marks).
const Cosmetics = preload("res://src/progression/cosmetics.gd")
const Journeys = preload("res://src/progression/journeys.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const ADV = "base:adv_ashen_road"
const CHAMP = "base:champ_veyra"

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
	ui.saves.save("one_screen_test", ui.saves.new_profile("one_screen_test"))
	ui.use_profile("one_screen_test")
	ui.saves.delete_run(ui.PROFILE)
	ui.menus.chosen_curses = []
	ui.menus.duo_on = false
	return ui

func _another_unlocked(ui, not_this) -> String:
	var ids = ui.db.champions.keys()
	ids.sort()
	for c in ids:
		if c != not_this and ui.progression.why_locked(c) == "":
			return c
	return ""

func test_adventure_opens_one_screen_on_the_last_champion():
	var ui = _ui(61)
	ui.profile["last_champion"] = CHAMP
	ui.menus.adventure_setup().open_home()
	var setup = ui.menus.setup
	check(ui.screen == "adventure_setup" and setup.tab == "champion", "Adventure opens the one-screen page on its Champion tab (%s, %s)" % [ui.screen, setup.tab])
	check(setup.champion() == CHAMP, "on the champion played last")
	for t in ["champion", "adventure", "relics", "options"]:
		check(_named(ui.screen_root, "SetupTab_" + t) != null, "a %s tab" % t)
	check(_named(ui.screen_root, "SetupChampions") != null and setup.pick_flow != null and setup.pick_flow.get_child_count() > 0, "the Champion tab lists champions")
	check(_named(ui.screen_root, "SetupPick_" + CHAMP.replace(":", "_")) != null, "with the chosen one among them")
	setup.back()
	check(ui.screen == "menu", "Back goes to the home menu (%s)" % ui.screen)
	# a fresh profile with no last champion opens on one it can play
	ui.profile.erase("last_champion")
	ui.menus.selected_champion = ""
	ui.menus.adventure_setup().open_home()
	check(ui.screen == "adventure_setup" and ui.progression.why_locked(ui.menus.setup.champion()) == "", "a fresh profile opens on a champion it can play")
	completed = true

func test_picking_champion_and_adventure_in_place_then_embark():
	var ui = _ui(62)
	ui.profile["last_champion"] = CHAMP
	ui.menus.adventure_setup().open_home()
	var setup = ui.menus.setup
	var other = _another_unlocked(ui, CHAMP)
	check(other != "", "another champion to pick")
	var pick = _named(ui.screen_root, "SetupPick_" + other.replace(":", "_"))
	check(pick != null, "its portrait is on the Champion tab")
	if pick != null:
		pick.pressed.emit()
	check(ui.screen == "adventure_setup" and setup.champion() == other, "tapping it makes it the champion on the same page")
	var next = Journeys.new(ui.db, ui.progression).legs(other).filter(func(l): return not l["done"] and l["why"] == "")
	if not next.is_empty():
		check(setup.plan["adventure"] == next[0]["adventure"] and int(setup.plan["journey"]) == int(next[0]["index"]), "with its next Journey leg chosen")
	setup.set_tab("adventure")
	check(setup.tab == "adventure" and _named(ui.screen_root, "SetupAdventures") != null, "the Adventure tab lists the adventures in place")
	var aid = ""
	for id in ui.menus.adventure_order():
		var a = ui.db.adventures[id]
		if not a.get("generated", false) and not a.get("nightmare", false) and ui.db.adventure_champions(a).has(other) and ui.progression.why_adventure_locked(id) == "" and id != str(setup.plan["adventure"]):
			aid = id
			break
	check(aid != "", "an open adventure for it")
	var tile = _named(ui.screen_root, "ChooseAdv_" + aid.replace(":", "_"))
	check(tile != null, "as a picture tile")
	if tile != null:
		tile.pressed.emit()
	check(ui.screen == "adventure_setup" and setup.tab == "adventure" and setup.plan["adventure"] == aid, "tapping it chooses it and stays on the page")
	# picking another champion keeps a chosen adventure it may take
	if ui.db.adventure_champions(ui.db.adventures[aid]).has(CHAMP):
		setup.pick_champion(CHAMP)
		check(setup.champion() == CHAMP and setup.plan["adventure"] == aid, "a newly picked champion keeps the chosen adventure it may take")
	check(setup.why_not_embark() == "", "ready to set out: " + setup.why_not_embark())
	setup.embark()
	check(ui.run != null and ui.run.state.get("adventure", "") == aid, "EMBARK starts that adventure")
	check(str(ui.profile.get("last_champion", "")) == setup.champion(), "and remembers the champion for next time")
	ui.abandon_run()
	completed = true

func test_locked_champion_is_not_picked():
	var ui = _ui(63)
	ui.profile["last_champion"] = CHAMP
	ui.menus.adventure_setup().open_home()
	var locked = ""
	for c in ui.db.champions:
		if ui.progression.why_locked(c) != "":
			locked = c
			break
	if locked != "":
		ui.menus.setup.pick_champion(locked)
		check(ui.menus.setup.champion() == CHAMP and ui.message != "", "a locked champion stays unpicked, with why")
	completed = true

func test_looks_per_champion_rules():
	var profile = {}
	var cos = Cosmetics.new(profile, null)
	var backs = cos.in_slot("card_back")
	var owned = backs.filter(func(x): return cos.is_owned(x))
	var locked = backs.filter(func(x): return not cos.is_owned(x))
	check(not owned.is_empty() and not locked.is_empty(), "card backs both owned and locked")
	var usual = cos.equipped("card_back")
	check(cos.champion_choice(CHAMP, "card_back") == "", "no champion look to start with")
	check(not cos.equip_for(CHAMP, locked[0]), "a locked look can't be a champion's own")
	check(cos.equip_for(CHAMP, owned[0]), "an owned look can")
	check(cos.champion_choice(CHAMP, "card_back") == owned[0], "the champion's choice is kept")
	check(cos.equipped("card_back") == usual, "outside that champion's runs the usual look stays")
	cos.champion = CHAMP
	check(cos.equipped("card_back") == owned[0] and cos.look("card_back") == cos.items[owned[0]]["look"], "in its runs the champion's own look shows")
	cos.champion = "base:champ_other"
	check(cos.equipped("card_back") == usual, "another champion keeps the usual look")
	cos.clear_for(CHAMP, "card_back")
	cos.champion = CHAMP
	check(cos.equipped("card_back") == usual and not profile["cosmetics"]["champions"].has(CHAMP), "Usual puts it back")
	# a choice that is no longer owned falls back to the usual look
	profile["cosmetics"]["champions"][CHAMP] = {"card_back": locked[0]}
	check(cos.equipped("card_back") == usual, "a look no longer owned falls back")
	completed = true

func test_looks_tab_and_runs_use_the_champions_own_looks():
	var ui = _ui(64)
	# looks live on the champion page's Looks section since the PoC pass (2026-12-08)
	ui.menus.champion_tab = "looks"
	ui.menus.show_champions(CHAMP)
	for slot in Cosmetics.SLOTS:
		check(_named(ui.screen_root, "Looks_" + slot) != null and _named(ui.screen_root, "LookUsual_" + slot) != null, "a %s row with Usual" % slot)
	var cos = ui.cosmetics()
	var own = ""
	for id in cos.in_slot("card_back"):
		if cos.is_owned(id) and id != cos.usual("card_back"):
			own = id
	if own == "":   # only the default is owned on a fresh profile: earn an achievement back for the test
		for id in cos.in_slot("card_back"):
			var q = str(cos.items[id].get("unlock", {}).get("achievement", ""))
			if not cos.is_owned(id) and q != "" and ui.goals.has_quest(q):
				own = id
				ui.goals.goals()["achievements"].append(q)
				break
	check(own != "" and ui.cosmetics().is_owned(own), "a second card back is owned")
	ui.menus.show_champions(CHAMP)
	var b = _named(ui.screen_root, "Look_" + own.replace(":", "_"))
	check(b != null and not b.disabled, "the look is a tile in the Looks section")
	if b != null:
		b.pressed.emit()
	check(ui.cosmetics().champion_choice(CHAMP, "card_back") == own, "tapping it gives the champion that card back")
	check(ui.cosmetics().usual("card_back") != own, "the usual card back is unchanged")
	var u = _named(ui.screen_root, "LookUsual_card_back")
	check(u != null, "a Usual tile")
	ui.menus.adventure_setup().open(ADV, "", CHAMP, "", [], "champions")
	ui.menus.setup.embark()
	check(ui.run != null, "the run starts")
	if ui.run != null:
		ui.show_run()
		check(ui.cosmetics().champion == CHAMP and CardWidget.back_style == ui.cosmetics().items[own]["look"], "the run shows the champion's own card back")
		ui.abandon_run()
	ui.show_menu()
	check(CardWidget.back_style == ui.cosmetics().look("card_back") and ui.cosmetics().champion == "", "back on the menu the usual card back shows")
	ui.cosmetics().clear_for(CHAMP, "card_back")
	completed = true

func test_champion_pet_joins_its_run():
	var ui = _ui(65)
	var cos = ui.cosmetics()
	var pet = ""
	for id in cos.in_slot("pet"):
		if str(cos.items[id].get("look", {}).get("kind", "")) != "" and str(cos.items[id].get("look", {}).get("perk", "")) != "" and ui.db.powers.has(cos.items[id]["look"]["perk"]):
			pet = id
			break
	check(pet != "", "a pet with a perk")
	cos.profile["cosmetics"]["adopted"].append(pet)
	cos.items[pet]["unlock"] = {"treats": 1}
	check(cos.equip_for(CHAMP, pet), "the champion takes its own pet")
	var with_pet = ui.pet_bonus({}, CHAMP)
	check(with_pet.get("pet", "") == cos.items[pet]["look"]["kind"], "its run brings that pet")
	var other = _another_unlocked(ui, CHAMP)
	var usual = Pets_kind(cos.usual("pet"), cos)
	check(str(ui.pet_bonus({}, other).get("pet", "")) == usual, "another champion brings the usual pet (or none)")
	cos.clear_for(CHAMP, "pet")
	completed = true

func Pets_kind(id, cos) -> String:
	return str(cos.items.get(id, {}).get("look", {}).get("kind", ""))

func test_options_tab_curses_and_partner():
	var ui = _ui(66)
	ui.menus.adventure_setup().open(ADV, "", CHAMP, "", [], "champions", "options")
	var setup = ui.menus.setup
	if not ui.db.curses.is_empty():
		var cid = ""
		for id in ui.db.curses:
			if _named(ui.screen_root, "SetupCurse_" + id.replace(":", "_")) != null and not _named(ui.screen_root, "SetupCurse_" + id.replace(":", "_")).disabled:
				cid = id
				break
		check(cid != "", "an open curse chip")
		setup.toggle_curse(cid)
		check(setup.plan["curses"].has(cid), "tapping a curse adds it to the run")
		setup.toggle_curse(cid)
		check(not setup.plan["curses"].has(cid), "tapping again takes it off")
	var partner = ""
	for c in ui.db.adventure_champions(ui.db.adventures[ADV]):
		if c != CHAMP and ui.progression.why_locked(c) == "":
			partner = c
			break
	var go = _named(ui.screen_root, "SetupChoosePartner")
	check(go != null, "a second champion is chosen from here")
	go.pressed.emit()
	check(ui.screen == "partner", "on a page of its own (src/ui/pair_ui.gd)")
	ui.menus.pair_ui().choose(partner)
	setup = ui.menus.setup
	check(setup.plan["second"] == partner and setup.why_not_embark() == "", "the chosen one is back on this page")
	setup.embark()
	check(ui.run != null and ui.run.state.get("second_champion", "") == partner, "the run starts with the two of them")
	ui.abandon_run()
	completed = true

func test_slow_page_fixes():
	var ui = _ui(67)
	var t = Time.get_ticks_msec()
	ui.menus.show_treasures()
	check(Time.get_ticks_msec() - t < 3000, "the Treasure Vault opens in well under 3 s (took %d ms; was 16 s)" % (Time.get_ticks_msec() - t))
	# Journey legs give the same adventures as before (any_champion adventures included)
	var j = Journeys.new(ui.db, ui.progression)
	for c in [CHAMP, _another_unlocked(ui, CHAMP)]:
		for leg in j.legs(c):
			if leg["adventure"] != "":
				check(ui.db.adventure_champions(ui.db.adventures[leg["adventure"]]).has(c), "%s's leg %d is an adventure it may take" % [c, leg["index"]])
	completed = true
