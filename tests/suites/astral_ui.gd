extends "res://tests/suite.gd"
# Realmsworn 2.0, the astralab look (2026-12-06): easing curves, the VS intro plan, the home card fan,
# the Deckbuilder's numbers and the restyled pages building without errors.
const Motion = preload("res://src/ui/astral_motion.gd")
const VsIntro = preload("res://src/ui/vs_intro.gd")

func test_bezier_curves():
	check(Motion.curve_at(0.0, Motion.SLIDE_IN) == 0.0 and Motion.curve_at(1.0, Motion.SLIDE_IN) == 1.0, "ends stay put")
	check(abs(Motion.curve_at(0.5, [0.0, 0.0, 1.0, 1.0]) - 0.5) < 0.02, "a straight curve is linear")
	check(Motion.curve_at(0.3, Motion.SLIDE_IN) > 0.6, "slide-in is mostly there early")
	check(Motion.curve_at(0.3, Motion.SLIDE_OUT) < 0.15, "slide-out starts slow")
	var top = 0.0
	for i in range(1, 20):
		top = max(top, Motion.curve_at(i / 20.0, Motion.OVERSHOOT))
	check(top > 1.02, "the overshoot curve passes the end (%.3f)" % top)
	completed = true

func test_vs_intro_plan():
	var ui = make_ui(91)
	var p = VsIntro.plan(ui.db, {"names": ["Player 1", "Bot"], "decks": ["base:starter_oren", "base:starter_brisa"]}, 1)
	check(p.size() == 2 and p[0]["name"] == "Player 1" and p[1]["name"] == "Bot", "two sides with their names")
	check(p[0]["champions"].has("base:oren") and not p[0]["regions"].is_empty(), "champions and regions from the deck")
	check(p[0]["picture"] != "" and p[1]["picture"] != "", "each half has a picture")
	check(p[1]["first"] and not p[0]["first"], "GOES FIRST follows the first attacker")
	var v = VsIntro.new()
	v.size = Vector2(1920, 1080)
	v.setup(ui, {"names": ["Player 1", "Bot"], "decks": ["base:starter_oren", "base:starter_brisa"]}, 0)
	check(v.halves.size() == 2 and v.diamond != null and v.first_pill != null, "halves, VS diamond and GOES FIRST")
	check(v.first_pill.get_parent() == v.halves[0], "GOES FIRST sits on the first side's half")
	v.free()
	ui.free()
	completed = true

func test_adventure_battle_intro():
	var ui = make_ui(93)
	ui.saves.delete_run(ui.PROFILE)
	ui.start_adventure("base:adv_ashen_road", "base:starter_veyra", 42)
	ui.run.enter("boon0")
	ui.run.choose_reward(0)
	ui.run.enter("a1")
	ui.intro = {}
	ui.start_run_battle()
	# tests run outside the tree, so the intro is planned but never shown; start_run_battle sets it before _refresh
	var cfg = ui.run.encounter_config()
	var info = ui._run_intro(cfg)
	check(info.has("sides") and info["sides"].size() == 2, "an adventure battle plans a VS intro with two sides")
	var p = VsIntro.plan(ui.db, info, 0)
	check(p[0]["champions"].has(ui.db.base_of(str(ui.run.state["champion"]))), "your side shows your champion")
	check(p[1]["name"] == ui.battle_name and p[1]["champions"].size() >= 1, "the enemy side shows the stop and its biggest cards")
	check(p[0]["picture"] != "" and p[1]["picture"] != "", "both halves have a picture")
	ui.saves.delete_run(ui.PROFILE)   # the test profiles are shared: never leave a run for later tests
	ui.free()
	completed = true

func test_home_champion_and_play():
	var ui = make_ui(92)
	ui.saves.delete_run(ui.PROFILE)
	ui.menus.show_menu()
	var hero = ui.screen_root.find_child("HomePicture", true, false)
	check(hero != null and hero.figure != null and hero.figure.art_file != "", "a champion stands on the home screen")
	var champ = ui.menus.home_champion(null)
	check(ui.db.champions.has(champ) and hero.figure.art_file == ui.db.art_file(ui.menus.home_form(champ)), "the one it chose: %s" % champ)
	check(ui.screen_root.find_child("HomeChampion", true, false) is Button, "its plate opens its page")
	check(ui.screen_root.find_child("HomeTilePlay", true, false) is Button, "with the big PLAY button")
	# 3.3: the day's champion with the longest name wrote it past the window's edge
	var words = ui.screen_root.find_child("HomeChampionWords", true, false)
	check(words.get_child(1).autowrap_mode != TextServer.AUTOWRAP_OFF, "a long name wraps inside its plate")
	ui.free()
	completed = true

func test_deckbuilder_numbers():
	var ui = runner.make_studio_ui("astral_decks")
	ui.show_cards()
	ui.cards_ui.set_tab("decks")
	var d = ui.cards_ui.decks
	d.copy_deck("base:starter_oren")
	var counts = d.type_counts()
	var total = 0
	for n in counts:
		total += n
	check(total == d.rules.size(), "the type counts add up to the deck (%d of %d)" % [total, d.rules.size()])
	check(counts[0] >= 1, "the champion is counted")
	d.close_editor()
	ui.free()
	completed = true

func test_interface_sounds_made_in_code():
	var Sound = load("res://src/ui/sound.gd")
	for name in Sound.UI_NAMES:
		var data = Sound.samples(name)
		var peak = 0.0
		for v in data:
			peak = max(peak, abs(v))
		check(data.size() > 100 and peak > 0.03 and peak <= 1.2, "%s is a real sound within range (peak %.2f)" % [name, peak])
		check(not Sound.all_names().has(name), "%s needs no sound files" % name)
	var snd = Sound.new()
	check(snd.stream_for("hover") != null and snd.stream_for("vs_impact") != null, "interface sounds have streams")
	snd.free()
	var Juice = load("res://src/ui/battle_juice.gd")
	var times = Juice.sound_times([{"anim": "round", "at": 0.0}, {"anim": "draw", "at": 0.1}])
	check(times == [[0.0, "round"], [0.1, "flip"]], "the round title swells and drawn cards flip: %s" % [times])
	completed = true
