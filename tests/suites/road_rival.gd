extends "res://tests/suite.gd"
# The road rival (src/adventure/road_rival.gd, src/ui/rival_ui.gd): which roads have one, never beside the Hunter, the
# stop they race for, what they take whole and what they pick up after you, the duel before the last boss, its prize,
# losing it, the head-to-head record, run codes, the setting and the map.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const RoadRival = preload("res://src/adventure/road_rival.gd")
const RunPressure = preload("res://src/adventure/run_pressure.gd")
const AdventureFeel = preload("res://src/ui/adventure_feel.gd")
const MapHunter = preload("res://src/adventure/map_hunter.gd")
const Grudges = preload("res://src/adventure/grudges.gd")
const RivalUI = preload("res://src/ui/rival_ui.gd")
const RunBar = preload("res://src/ui/run_bar.gd")
const RunCode = preload("res://src/adventure/run_code.gd")
const SaveTransfer = preload("res://src/save/save_transfer.gd")
const SettingsModel = preload("res://src/ui/settings_model.gd")

const ADV = "base:adv_undercity"        # 3 stars
const EASY = "base:adv_ashen_road"      # 1 star
const CHAMP = "base:champ_veyra"
const RIVAL = "base:champ_kael"

func _start(seed_value = 42, adv = ADV):
	var run = AdventureRun.new(db)
	run.start(adv, CHAMP, seed_value)
	return run

# A run with this rival on its road whatever the roll says.
func _race(seed_value = 42, rival = RIVAL):
	var run = _start(seed_value)
	run.state["race"] = true
	RoadRival.begin(run, rival)
	return run

# Does the open stop without playing it: battles are won, rewards take option `pick`, other stops are left.
func _do(run, id, pick = 0):
	check(run.enter(id), "you can go to " + str(id))
	_play_out(run, pick)

func _free_option(run):   # the last option an event lets you take
	for i in range(run.event_options().size() - 1, -1, -1):
		if run.pick_event(i):
			return

func _play_out(run, pick = 0):
	var guard = 0
	while not run.state["status"] in ["map", "won", "lost"] and guard < 40:
		guard += 1
		match run.state["status"]:
			"combat":
				run.finish_combat(0, run.state["nexus"])
			"reward":
				run.choose_reward(pick)
			"event":
				_free_option(run)
			_:
				run.leave()

# Walks until the last boss is next. `pick`: "race" goes where the rival goes, "avoid" goes elsewhere when it can.
func _walk(run, how = "avoid"):
	for i in range(60):
		var open = run.available_nodes()
		if open.any(func(id): return RoadRival.bars(run, run.node(id))):
			return
		if open.is_empty():
			check(false, "stuck: %s at %s %s" % [run.state["status"], run.state["node"], str(run.state.get("offer")).left(300)])
			return
		open = open.filter(func(id): return not run.node(id).has("secret"))   # (a secret trail has a boss of its own)
		var want = RoadRival.eye(run.state)
		var go = open.filter(func(id): return (id == want) == (how == "race"))
		_do(run, go[0] if not go.is_empty() else open[0])
	check(false, "the road ends at a boss")

func test_which_roads_have_one():
	var with = 0
	var both = 0
	var none = 0
	for s in range(1, 41):
		var run = _start(s)
		run.set_chasers(true, true)   # as in runs from before road_extras.gd
		var race = RoadRival.active(run.state)
		with += int(race)
		both += int(race and MapHunter.active(run.state))
		none += int(not race and not MapHunter.active(run.state))
	check(with >= 10 and with <= 30, "about half of the roads have a rival (%d of 40)" % with)
	check(both == 0, "never with the Hunter")
	check(none == 0, "and the Hunter hunts on the others")
	for s in range(1, 11):
		var run = _start(s, EASY)
		run.set_rival(true)
		check(not RoadRival.active(run.state), "a 1-star road has none")
	var run = _start()
	check(RoadRival.fits(run), "a 3-star road can have one")
	run.state["intro_wins"] = 1
	check(not RoadRival.fits(run), "not for a new player")
	run.state.erase("intro_wins")
	run.state["mode"] = "ladder"
	check(not RoadRival.fits(run), "nor on a ladder rung")
	run.state["mode"] = ""
	run.state["guided"] = "x"
	check(not RoadRival.fits(run), "nor in the guided adventure")
	run = _race()
	run.set_rival(false)
	check(not run.state.has("rival") and not run.state.has("race"), "it can be taken off a run")
	completed = true

func test_same_seed_same_rival_and_the_run_rolls_stay():
	var a = _start(7)
	var before = a.rng.state
	a.state["race"] = true
	RoadRival.begin(a)
	var b = _start(7)
	RoadRival.begin(b)
	check(a.rng.state == before, "the run's own rolls are untouched")
	check(a.state["rival"]["champion"] == b.state["rival"]["champion"] and RoadRival.eye(a.state) == RoadRival.eye(b.state), "the seed decides who and where")
	check(not a.run_champions().has(a.state["rival"]["champion"]), "never your own champion")
	var seen = {}
	for s in range(1, 25):
		seen[RoadRival.pick_champion(_start(s))] = true
	check(seen.size() >= 12, "many champions race (%d of 24)" % seen.size())
	completed = true

func test_every_champion_can_race():
	var run = _start()
	var raced = 0
	for id in db.champions:
		if not RoadRival._can_race(db, db.champions[id]):
			continue
		raced += 1
		RoadRival.begin(run, id)
		var e = run.node(RoadRival.ID)["enemy"]
		check(e["cards"].size() >= 15 and e["cards"].all(func(c): return db.cards.has(c)), id + " has a deck")
		check(RoadRival.own_cards(db, id).size() >= 1, id + " has cards to find")
	check(raced >= db.champions.size() - 1, "nearly every champion (%d of %d)" % [raced, db.champions.size()])
	completed = true

func test_they_take_the_stop_you_pass_by():
	var run = _race()
	var rv = run.state["rival"]
	var took = 0
	for i in range(60):
		var open = run.available_nodes()
		if open.any(func(id): return RoadRival.bars(run, run.node(id))):
			break
		var want = RoadRival.eye(run.state)
		var other = open.filter(func(id): return id != want)
		if want != "" and not other.is_empty():
			var had = rv["haul"].size()
			var nexus = rv["nexus"]
			check(run.enter(other[0]), "you go elsewhere")
			took += 1
			check(rv["haul"].size() == had + 1 and rv["nexus"] > nexus, "they take " + want + " whole")
			check(rv["gone"].has(want), "and the map marks it")
			_play_out(run)
			check(rv["haul"].size() == had + 1, "nothing is picked up where they did not race you")
			check(str(run.state.get("notice", "")) != "", "the map tells you")
			check(not run.available_nodes().has(want), "a stop they took is behind you")
		else:
			_do(run, open[0])
	check(took >= 3, "a road has several such choices (%d)" % took)
	completed = true

func test_first_there_leaves_them_the_rest():
	var run = _race()
	var rv = run.state["rival"]
	var left = 0
	for i in range(60):
		var open = run.available_nodes()
		if open.any(func(id): return RoadRival.bars(run, run.node(id))):
			break
		var want = RoadRival.eye(run.state)
		if want == "":
			_do(run, open[0])
			continue
		var had = rv["haul"].size()
		var options = []
		var twin = AdventureRun.new(db)   # the same move without a rival
		twin.state = run.state.duplicate(true)
		twin.state.erase("rival")
		twin.enter(want)
		run.enter(want)
		check(run.state["gold"] == twin.state["gold"] + RoadRival.FIRST_GOLD, "getting there first pays")
		var guard = 0
		while run.state["status"] != "map" and guard < 40:
			guard += 1
			if run.state["status"] == "reward":
				options.append_array(RoadRival.others(run.state["offer"], 0))
				run.choose_reward(0)
			elif run.state["status"] == "combat":
				run.finish_combat(0, run.state["nexus"])
			elif run.state["status"] == "event":
				_free_option(run)
			else:
				if run.state["status"] == "shop":
					options.append_array(RoadRival.unsold(run.state["offer"]))
				run.leave()
		check(rv["haul"].size() <= had + 1, "at most one thing")
		if rv["haul"].size() > had:
			left += 1
			var f = rv["haul"][-1]
			check(options.any(func(o): return str(o["id"]) == str(f["id"])), "it is one you turned down: " + str(f["words"]))
			check(not rv["gone"].has(want), "the stop itself was yours")
	check(left >= 3, "they pick up what you leave (%d)" % left)
	check(rv["nexus"] == 0, "and gain no health from your stops")
	completed = true

func test_a_recruited_elite_leaves_its_loot():
	var run = _start()
	run.set_recruiting(true)
	run.state["race"] = true
	RoadRival.begin(run, RIVAL)
	var elite = run.adventure()["nodes"].filter(func(n): return str(n["type"]) == "elite" and not n.has("secret") and str(n["reward"].get("choose", "")) == "power")[0]
	run.state["position"] = str(run.adventure()["nodes"].filter(func(n): return n["next"].has(elite["id"]))[0]["id"])
	run.state["rival"]["eye"] = str(elite["id"])
	check(run.enter(elite["id"]), "you get to the elite first")
	run.finish_combat(0, run.state["nexus"])
	var loot = run.state["offer"]["options"].duplicate()
	check(run.recruit_elite(), "its captain joins you")
	_play_out(run)
	var f = run.state["rival"]["haul"].back()
	check(f != null and loot.has(f["id"]), "and your rival takes one of the powers it guarded")
	_walk(run)
	run.enter(run.available_nodes().filter(func(id): return RoadRival.bars(run, run.node(id)))[0])
	run.finish_combat(0, run.state["nexus"])
	check(not run.state["offer"].has("recruit"), "the rival's own followers stay theirs")
	completed = true

func test_going_first_makes_them_weaker():
	var avoid = _race(11)
	_walk(avoid, "avoid")
	var race = _race(11)
	_walk(race, "race")
	check(avoid.node(RoadRival.ID)["enemy"]["nexus"] > race.node(RoadRival.ID)["enemy"]["nexus"], "a rival you race has less Nexus health")
	check(RoadRival.haul_of(avoid.state, ["power", "relic"]).size() <= RoadRival.power_cap(avoid), "powers are capped")
	check(RoadRival.haul_of(avoid.state, ["item"]).size() <= RoadRival.MAX_ITEMS, "items are capped")
	completed = true

func test_the_duel_before_the_boss():
	var run = _race()
	_walk(run)
	var rv = run.state["rival"]
	var boss = run.available_nodes().filter(func(id): return RoadRival.bars(run, run.node(id)))[0]
	var stood = run.state["position"]
	var gold = run.state["gold"]
	run.state["nexus"] = 5
	check(run.enter(boss), "you go for the boss")
	check(run.state["node"] == RoadRival.ID and run.state["status"] == "combat", "and meet your rival first")
	run.state["combat"]["heroics"] = true
	var cfg = run.encounter_config()
	for f in RoadRival.haul_of(run.state, ["power", "relic"]):
		check(cfg["enemy"]["powers"].has(f["id"]), "they fight with " + f["words"])
	for f in RoadRival.haul_of(run.state, ["card"]):
		check(cfg["enemy"]["cards"].count(f["id"]) >= RoadRival.CARD_COPIES, "and shuffle in " + f["words"])
	check(cfg["enemy"]["cards"].has(db.champions[RIVAL]["card"]), "their own champion leads")
	check(cfg["enemy"]["ultimate"].get("card", "") == db.champions[RIVAL]["card"] and not cfg["enemy"].has("guard"), "with their own Ultimate and no boss guard")
	check(cfg["portent"] == "" and cfg["trial"] == "", "no portent or trial on top")
	var game = make_game_from(cfg)
	check(game.players[1]["deck"].size() + game.players[1]["hand"].size() == cfg["enemy"]["cards"].size(), "every card of theirs loads")
	run.finish_combat(0, 5)
	check(run.state["status"] == "reward" and run.state["offer"]["pool"] == RoadRival.POOL, "their powers are the prize")
	check(run.state["gold"] > gold + RoadRival.BASE_GOLD - 1, "and their gold")
	var id = run.state["offer"]["options"][0]
	check(RoadRival.haul_of(run.state, ["power"]).any(func(f): return f["id"] == id), "one they carried")
	run.choose_reward(0)
	check(run.state["powers"].has(id), "is yours")
	check(run.state["status"] == "map" and run.state["position"] == stood and rv["beaten"], "you stand before the boss again")
	check(run.state["nexus"] > 5, "with some Nexus health back")
	check(not RoadRival.active(run.state) and RoadRival.stop_text(run, run.node(boss)) == "", "nobody bars the way now")
	check(run.state["story"].any(func(n): return n["k"] == "rival" and n["w"]["foe"] == rv["name"] and n["w"]["how"] != ""), "the run's story keeps the duel")
	check(run.enter(boss) and run.state["node"] == boss, "the boss is next")
	completed = true

func make_game_from(cfg):
	var c = load("res://src/engine/combat.gd").new(db, 5)
	c.setup(cfg)
	return c

# Boosted power settings (Power Fantasy) give 3-star elites and harder more gems and Power; a duel is no elite.
func test_the_duel_is_no_pressured_elite():
	var run = _race()
	run.state["power_fantasy"] = "base:power_story"
	run.state["start_powers"] = 0
	_walk(run)
	var elite = run.adventure()["nodes"].filter(func(n): return n["type"] == "elite" and not n.has("secret"))[0]
	check(RunPressure.applies(run) and RunPressure.hard_elite(run), "a 3-star road with boosted power")
	check(run.enter(run.available_nodes().filter(func(id): return RoadRival.bars(run, run.node(id)))[0]), "the duel")
	var duel = run.encounter_config()["enemy"]
	check(str(duel.get("ai_floor", "")) == "normal", "the rival plays at least Normal")
	run.state["power_fantasy"] = "base:power_normal"
	check(int(duel.get("gems", 1)) == int(run.encounter_config()["enemy"].get("gems", 1)), "and starts with no more mana than on an unboosted road")
	run.state["power_fantasy"] = "base:power_story"
	check(AdventureFeel.stakes(run, run.current_node())[0][1] == "TOUGHER FIGHT", "so its preview promises no extra mana")
	check(AdventureFeel.stakes(run, elite)[0][1] != "TOUGHER FIGHT", "an elite's does")
	completed = true

func test_no_powers_no_problem():
	var run = _race()
	run.state["rival"]["haul"] = []
	check(RoadRival.reward_for(run)["min_rarity"] == "rare", "a rival without powers pays a rare or better one")
	completed = true

func test_losing_and_the_record():
	var profile = {}
	var run = _race()
	_walk(run)
	var boss = run.available_nodes().filter(func(id): return RoadRival.bars(run, run.node(id)))[0]
	run.enter(boss)
	run.finish_combat(1, 0)
	check(run.state["status"] == "lost", "losing the duel ends the run")
	check(Grudges.candidate(run, run.node(RoadRival.ID)).is_empty() and not run.state.has("fell_to"), "a rival keeps no grudge")
	var r = RoadRival.record(profile, run.state)
	check(not r["won"] and r["lost"] == 1, "the record says so")
	var won = _race(43)
	_walk(won)
	boss = won.available_nodes().filter(func(id): return RoadRival.bars(won, won.node(id)))[0]
	won.enter(boss)
	_play_out(won)
	won.enter(boss)
	won.finish_combat(1, 0)
	r = RoadRival.record(profile, won.state)
	check(r["won"] and r["beat"] == 1 and r["lost"] == 1, "a duel won counts even when the boss wins the run")
	check(RoadRival.record_text(profile, RIVAL).contains("1 won, 1 lost"), "their page shows it")
	check(RoadRival.record({}, _race().state).is_empty(), "no duel, no record")
	check(SaveTransfer.PROFILE_DICTS.has("rivals"), "and it moves with an exported save")
	completed = true

func test_a_revive_fights_them_again():
	var run = _race()
	_walk(run)
	run.state["revives"] = 1
	run.enter(run.available_nodes().filter(func(id): return RoadRival.bars(run, run.node(id)))[0])
	run.finish_combat(1, 0)
	check(run.state["status"] == "defeated", "a revive is left")
	check(run.use_revive() and run.state["node"] == RoadRival.ID, "it retries the duel")
	run.finish_combat(0, 10)
	_play_out(run)
	check(run.state["rival"]["beaten"], "and it can be won")
	completed = true

func test_saved_and_loaded():
	var run = _race()
	_walk(run)
	var back = AdventureRun.new(db, load("res://src/save/save_system.gd").new()._ints(JSON.parse_string(JSON.stringify(run.state))))
	check(back.node(RoadRival.ID)["enemy"]["nexus"] == run.node(RoadRival.ID)["enemy"]["nexus"], "the haul survives a save")
	check(back.enter(back.available_nodes().filter(func(id): return RoadRival.bars(back, back.node(id)))[0]), "and the duel starts from it")
	check(back.encounter_config()["enemy"]["cards"].size() == back.node(RoadRival.ID)["enemy"]["cards"].size(), "with every card")
	completed = true

func test_run_codes_carry_it():
	var setup = RunCode.setup_of(db, {})
	var run = _start()
	run.set_rival(true)
	var with = RunCode.read(db, RunCode.for_run(db, run.state, setup))
	check(with["error"] == "" and with["rival"] and not with["hunter"], "the code says rivals were on: " + str(with["error"]))
	check(not RunCode.read(db, RunCode.for_run(db, _start().state, setup))["rival"], "and when not")
	check(RunCode.lines(db, with, setup).has("Road rivals: on"), "the preview names it")
	completed = true

func test_setting_and_start():
	check(bool(SettingsModel.DEFAULTS["road_rival"]) and SettingsModel.TAB_KEYS["gameplay"].has("road_rival"), "on by default, on the Gameplay tab")
	var ui = make_ui(3)
	check(not ui.rival_on(), "tests and tools get none")
	ui.rival_live = true
	check(ui.rival_on(), "the game does")
	ui.profile["settings"]["road_rival"] = false
	check(not ui.rival_on(), "unless the setting is off")
	ui.profile["settings"]["road_rival"] = true
	ui.saves.delete_run(ui.PROFILE)
	ui.start_mode("base:mode_random", CHAMP, 77)
	check(ui.run != null and ui.run.state.get("race", false), "a new run takes the setting: " + ui.message)
	ui.saves.delete_run(ui.PROFILE)
	ui.free()
	completed = true

func test_the_map_shows_it():
	var ui = make_ui(3)
	ui.run = _race()
	var want = RoadRival.eye(ui.run.state)
	for i in range(12):   # to a stop where there is a choice
		if want != "" and ui.run.available_nodes().size() > 1:
			break
		_do(ui.run, ui.run.available_nodes()[0])
		want = RoadRival.eye(ui.run.state)
	ui.show_run()
	var chip = ui.screen_root.find_child("RivalChip", true, false)
	check(chip != null and chip.text.contains("KAEL"), "a chip names the rival")
	check(ui.screen_root.find_child("RivalToken", true, false) != null, "their portrait stands on the map")
	check(RivalUI.stands_at(ui.run) == want, "at the stop they race you to")
	check(RunBar.steps_of(ui.adventure_ui).any(func(s): return s.get("rival", false)), "the run bar marks it")
	var n = ui.run.node(want)
	check(ui.adventure_ui.node_details(n).contains("racing you here"), "the stop says so")
	var other = ui.run.available_nodes().filter(func(id): return id != want)[0]
	check(ui.adventure_ui.node_details(ui.run.node(other)).contains("Go here and Kael takes"), "and the others say what it costs")
	ui.adventure_ui.open_stop_preview(RoadRival.ID)
	var says = ui.screen_root.find_child("StopRival", true, false)
	check(says != null and says.text.contains("take it whole"), "their page explains the race")
	check(ui.screen_root.find_child("StopGo", true, false) == null, "you can't fight them yet")
	ui.adventure_ui.close_stop_preview()
	_walk(ui.run)
	ui.show_run()
	var boss = ui.run.available_nodes().filter(func(id): return RoadRival.bars(ui.run, ui.run.node(id)) and not ui.run.node(id).has("secret"))[0]
	check(RivalUI.stands_at(ui.run) == boss, "at the end they wait at the boss")
	ui.adventure_ui.open_stop_preview(boss)
	check(ui.screen_root.find_child("StopGo", true, false).text == "DUEL KAEL", "whose page says the duel comes first")
	check(RoadRival.line(ui.run, "intro", 3) != "" and RoadRival.line(ui.run, "win", 3) != "", "they have something to say")
	ui.free()
	completed = true
