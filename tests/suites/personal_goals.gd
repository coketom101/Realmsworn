extends "res://tests/suite.gd"
# Personal goals (src/adventure/personal_goals.gd): what a battle counts (goal_watch.gd), what is offered and when, how a
# goal is reached, the gift in later battles, what the first time pays, the pages.
const Goals = preload("res://src/adventure/personal_goals.gd")
const GoalUI = preload("res://src/ui/goal_ui.gd")
const GoalWatch = preload("res://src/engine/goal_watch.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const RunStory = preload("res://src/progression/run_story.gd")
const FeatureStats = preload("res://src/progression/feature_stats.gd")
const VEYRA = "base:champ_veyra"
const ROAD = "base:adv_ashen_road"

func battle(goal):
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	var gm = Combat.new(db, 7)
	gm.setup({"rules": Combat.RULES, "player": {"cards": filler, "goal": goal}, "enemy": {"cards": filler}})
	for p in range(2):
		gm.apply({"type": "mulligan", "player": p, "indices": []})
	return gm

func road(champ = VEYRA, seed_value = 5):
	var run = AdventureRun.new(db)
	run.start(ROAD, champ, seed_value)
	return run

# A won battle at the first battle stop, with `have` of what the goal counts.
func won(run, have := {}, stop_type := "encounter", rounds := 6):
	var stop = run.adventure()["nodes"].filter(func(n): return n.get("type", "") == stop_type)[0]["id"]
	run.state["node"] = stop
	run.state["status"] = "combat"
	run.state["combat"] = {"seed": 1, "history": []}
	var gm = battle(Goals.watch(db, run.state["champion_id"]))
	for k in have:
		gm.aim.set(k, have[k])
	gm.round_num = rounds
	gm.winner = 0
	return gm

func give(run, id, n):
	Goals.take(run, {"id": id, "n": n, "text": "x", "gift": "base:gift_veyra"})

func test_a_battle_counts_what_the_goals_ask_for():
	var gm = battle({"counter": "allies_summoned", "clan": "", "champion": "base:veyra"})
	check(gm.aim != null and gm.aim.deed == 0, "nothing counted before the first move")
	gm._count(0, "allies_summoned", 2)
	gm._count(1, "allies_summoned", 5)
	gm._count(0, "enemies_died", 3)
	check(gm.aim.deed == 2, "your side's counter, and only that one")
	check(gm.clone().aim == null, "a look-ahead copy counts nothing")
	check(battle({"counter": "", "clan": "", "champion": "base:veyra"}).aim.power == 0, "no champion on the board yet")
	var u = gm.summon(0, "base:veyra")
	u["power"] = 9
	gm._settle()
	check(gm.aim.power >= 9, "the champion's highest Power")
	completed = true

func test_a_clan_counts_as_it_is_summoned_and_as_it_stands():
	var clan = ""
	var card = ""
	for id in db.cards:
		if db.cards[id].get("type", "") == "unit" and not db.cards[id].get("subtypes", []).is_empty() and not db.cards[id].get("champion", false):
			card = id
			clan = str(db.cards[id]["subtypes"][0])
			break
	var gm = battle({"counter": "", "clan": clan, "champion": "base:veyra"})
	for i in range(3):
		gm.summon(0, card)
	gm.summon(1, card)
	gm._settle()
	check(gm.aim.clans == 3 and gm.aim.board == 3, "three of the clan summoned and standing (%d, %d)" % [gm.aim.clans, gm.aim.board])
	gm.players[0]["board"].pop_back()
	gm.summon(0, card)
	gm._settle()
	check(gm.aim.clans == 4 and gm.aim.board == 3, "the board keeps its best")
	completed = true

func test_every_champion_has_two_goals_and_a_gift():
	var texts = {}
	for champ in db.champions:
		var e = Goals.entry(champ)
		check(db.powers.has(e["gift"]) and str(db.powers[e["gift"]].get("champion", champ)) == champ, champ + " gives its own gift")
		check(str(e["quote"]) != "" and not texts.has(e["quote"]), champ + " says something of its own")
		texts[e["quote"]] = true
		for stars in [1, 6]:
			var all = Goals.goals_for(db, champ, 1, stars, 9)
			check(all.any(func(o): return not Goals.is_feat(o["id"])), "%s has a steady goal with %d stars" % [champ, stars])
			check(all.any(func(o): return Goals.is_feat(o["id"])), "%s has a feat with %d stars" % [champ, stars])
			for one in all:
				check(not str(one["text"]).contains("{") and str(one["text"]).length() <= 70, "%s: %s" % [champ, one["text"]])
				check(db.ability_source(one["gift"]) != null, "%s: a gift that exists" % champ)
	completed = true

func test_offers_come_once_from_the_seed():
	var run = road()
	var two = Goals.offers(run)
	check(two.size() == 2 and not Goals.is_feat(two[0]["id"]) and Goals.is_feat(two[1]["id"]), "a steady goal and a feat")
	check(Goals.offers(road()) == two, "the same run offers the same goals")
	check(Goals.can_offer(run), "on the first page of the road")
	var rng = run.rng.state
	Goals.offers(run)
	check(run.rng.state == rng, "the run's own dice are untouched")
	Goals.take(run, {})
	check(not Goals.can_offer(run) and not Goals.active(run.state), "saying no is an answer")
	run = road()
	run.state["completed"] = ["boon0"]
	check(not Goals.can_offer(run), "not once you are under way")
	run = road()
	run.state["guided"] = "x"
	check(not Goals.can_offer(run), "not in the guided adventure")
	completed = true

func test_short_roads_ask_for_less():
	var long = Goals.goals_for(db, VEYRA, 1, 3, 12).filter(func(o): return o["id"] == "deed")[0]["n"]
	var short = Goals.goals_for(db, VEYRA, 1, 3, 4).filter(func(o): return o["id"] == "deed")[0]["n"]
	check(short < long, "%d on four battles, %d on twelve" % [short, long])
	var grown = [false, true].map(func(calm): return Goals.goals_for(db, VEYRA, 1, 6, 9, calm).filter(func(o): return o["id"] == "feat_power")[0]["n"])
	check(grown[1] < grown[0], "a champion need not grow as big below Power Fantasy (%s)" % str(grown))
	check(Goals.goals_for(db, VEYRA, 1, 3, 2).is_empty(), "two battles are too few for a goal")
	var map = {"start": {"nodes": ["a"]}, "nodes": [{"id": "a", "type": "encounter", "next": ["b", "c"]}, {"id": "b", "type": "elite", "next": ["d"]},
		{"id": "c", "type": "shop", "next": ["d"]}, {"id": "d", "type": "boss", "next": []}]}
	check(Goals.fights_on(map) == 2, "the walk with the fewest battles counts")
	completed = true

func test_a_steady_goal_adds_up_over_won_battles():
	var run = road()
	give(run, "deed", 10)
	check(Goals.after_win(run, won(run, {"deed": 6})).is_empty(), "six of ten")
	check(run.state["goal"]["have"] == 6 and Goals.powers(run.state).is_empty(), "kept for the next battle, no gift yet")
	var gm = won(run, {"deed": 9})
	gm.winner = 1
	check(Goals.after_win(run, gm).is_empty() and run.state["goal"]["have"] == 6, "a lost battle adds nothing")
	var reached = Goals.after_win(run, won(run, {"deed": 4}))
	check(reached.get("done", false), "reached")
	check(run.season_powers().has("base:gift_veyra"), "the gift works from now on")
	check(not run.state["powers"].has("base:gift_veyra"), "and is no power you hold")
	check(Goals.after_win(run, won(run, {"deed": 50})).is_empty(), "only once")
	check(not run.encounter_config()["player"].has("goal"), "nothing is counted after that")
	completed = true

func test_a_feat_starts_again_in_every_battle():
	var run = road()
	give(run, "feat_power", 12)
	check(Goals.after_win(run, won(run, {"power": 8})).is_empty(), "8 of 12 Power")
	check(Goals.after_win(run, won(run, {"power": 9})).is_empty() and run.state["goal"]["best"] == 9, "9 after 8 is not 17")
	check(not Goals.after_win(run, won(run, {"power": 12})).is_empty(), "12 is")
	run = road()
	give(run, "feat_swift", 5)
	check(Goals.after_win(run, won(run, {}, "encounter", 3)).is_empty(), "a normal foe doesn't count for the quick win")
	check(Goals.after_win(run, won(run, {}, "elite", 6)).is_empty(), "nor does a slow win")
	check(not Goals.after_win(run, won(run, {}, "elite", 5)).is_empty(), "an elite by Round 5 does")
	completed = true

func test_the_gift_of_a_feat_is_the_stronger_one():
	var e = Goals.entry(VEYRA)
	var one = db.ability_source(Goals.gift_of(db, e, "deed"))
	var two = db.ability_source(Goals.gift_of(db, e, "feat_power"))
	check(two["name"] == one["name"] + " II" and two["text"] != one["text"], "%s / %s" % [one["text"], two["text"]])
	completed = true

func test_gifts_are_never_offered():
	var run = road()
	for r in ["common", "rare", "epic", "legendary"]:
		for id in run._power_pool(r) if run.has_method("_power_pool") else []:
			check(not db.powers[id].get("gift", false), id)
	for id in db.powers:
		if db.powers[id].get("gift", false):
			check(int(db.powers[id].get("weight", 1)) == 0, id + " has no weight")
	completed = true

func test_the_first_time_pays():
	var run = road()
	give(run, "deed", 3)
	var profile = {}
	check(Goals.settle(profile, run.state).is_empty(), "not reached, nothing paid")
	run.state["goal"]["done"] = true
	check(Goals.settle(profile, run.state) == Goals.FIRST, "the first time")
	check(Goals.settle(profile, run.state).is_empty(), "and only then")
	check(Goals.reached(profile, VEYRA) == ["deed"], "written down for the champion")
	give(run, "feat_power", 3)
	run.state["goal"]["done"] = true
	check(not Goals.settle(profile, run.state).is_empty(), "another goal of hers pays again")
	completed = true

func ui_on_a_road(ui, seed_value = 91):
	ui.saves.delete_run(ui.PROFILE)
	ui.run = null
	ui.personal_goals_live = true
	ui.start_adventure(ROAD, VEYRA, seed_value)
	return ui

func panel(ui) -> Variant:
	var p = ui.screen_root.get_node_or_null(GoalUI.PANEL)
	return p if p != null and p.visible and not p.is_queued_for_deletion() else null

func test_the_choice_on_the_first_page():
	var ui = ui_on_a_road(make_ui(3))
	var p = panel(ui)
	check(p != null and p.has_meta("modal"), "the goals are offered over the map")
	var take = p.find_child("GoalTake", true, false)
	check(take.disabled, "nothing picked yet")
	p.find_child("Goal1", true, false).pressed.emit()
	check(not take.disabled, "a tap on a goal picks it")
	take.pressed.emit()
	check(Goals.active(ui.run.state) and Goals.is_feat(ui.run.state["goal"]["id"]), "and TAKE takes it")
	check(panel(ui) == null, "the page is free again")
	check(ui.screen_root.find_child("GoalNote", true, false) != null, "the map shows how far it is")
	ui.show_run()
	check(panel(ui) == null, "asked only once")
	ui_on_a_road(ui)
	panel(ui).find_child("GoalSkip", true, false).pressed.emit()
	check(not Goals.active(ui.run.state) and panel(ui) == null, "or none of them")
	ui.profile["settings"]["personal_goals"] = false
	ui_on_a_road(ui)
	check(panel(ui) == null, "off in the settings: no goals")
	ui.free()
	completed = true

func test_a_goal_reached_in_battle_shows_its_gift():
	var ui = ui_on_a_road(make_ui(3))
	Goals.take(ui.run, Goals.offers(ui.run)[0])
	var goal = ui.run.state["goal"]
	goal["have"] = int(goal["n"]) - 1
	var stop = ui.run.adventure()["nodes"].filter(func(n): return n["type"] == "encounter")[0]["id"]
	ui.run.state["node"] = stop
	ui.run.state["status"] = "combat"
	ui.run.state["combat"] = {"seed": 4, "history": []}
	ui.start_run_battle()
	check(ui.game.aim != null, "the battle counts")
	ui._refresh()
	check(ui.screen_root.find_child("GoalChip", true, false) != null, "and says so")
	ui.game.aim.deed = 2
	ui.game.aim.clans = 2
	ui.game.winner = 0
	ui.game.phase = "over"
	ui._on_battle_done()
	check(ui.run.state["goal"]["done"], "reached")
	var p = panel(ui)
	check(p != null and p.find_child("GiftName", true, false).text == db.powers[goal["gift"]]["name"], "the gift is shown")
	p.find_child("GoalOk", true, false).pressed.emit()
	ui.show_run()
	check(panel(ui) == null, "once")
	check(int(ui.run.state["story_tally"]["goal"]) == 1 and FeatureStats.of_run(ui.run.state)["goals_reached"] == 1, "in the run's story, and counted for quests")
	check(RunStory.picture(db, "power:" + str(goal["gift"])) != "", "with a picture")
	var before = int(ui.profile["currencies"].get("stardust", 0))
	ui.run.state["status"] = "won"
	ui._apply_run_result()
	check(ui.run.state["result"].has("goal") and int(ui.profile["currencies"].get("stardust", 0)) >= before + int(Goals.FIRST["stardust"]), "the first time pays at the end of the road")
	ui.saves.delete_run(ui.PROFILE)
	ui.free()
	completed = true

# On the hardest Nightmares the enemies have more Nexus while you play with a gift, and only then.
func test_the_hardest_nightmares_answer_a_gift():
	var run = AdventureRun.new(db)
	run.start("base:adv_nightmare_crown", VEYRA, 5)
	run.state["power_dials"] = {"stars": "balanced"}
	Goals.take(run, Goals.offers(run)[0])
	var stop = run.adventure()["nodes"].filter(func(n): return n["type"] == "encounter")[0]["id"]
	run.state["node"] = stop
	var before = int(run.encounter_config()["enemy"]["nexus"])
	check(Goals.harder(run) == 0, "nothing before the goal is reached")
	run.state["goal"]["done"] = true
	check(Goals.harder(run) == int(Goals.ANSWER["balanced"]["nightmare_top"]), "the answer")
	check(int(run.encounter_config()["enemy"]["nexus"]) > before, "more Nexus")
	completed = true
