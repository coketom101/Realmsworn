extends "res://tests/suite.gd"
# An adventure with two champions (Thomas, 2026-12-25): the rules (src/adventure/pair_run.gd), how well two go together
# (src/content/pair_synergy.gd), and the pages that show them (src/ui/pair_ui.gd, xp_results.gd, hero_panel.gd).
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const PairRun = preload("res://src/adventure/pair_run.gd")
const PairSynergy = preload("res://src/content/pair_synergy.gd")
const PairUI = preload("res://src/ui/pair_ui.gd")
const Progression = preload("res://src/progression/progression.gd")
const SaveSystem = preload("res://src/save/save_system.gd")
const RunCode = preload("res://src/adventure/run_code.gd")
const XpResults = preload("res://src/ui/xp_results.gd")
const VictoryPicture = preload("res://src/ui/victory_picture.gd")
const Reasons = preload("res://src/adventure/reward_reasons.gd")
const RunRecap = preload("res://src/progression/run_recap.gd")
const Portraits = preload("res://src/ui/drama/portraits.gd")

const ADV = "base:adv_ashen_road"
const A = "base:champ_veyra"
const B = "base:champ_grask"

func _named(node, wanted) -> Variant:
	var hit = null
	for c in node.get_children():
		if c.is_queued_for_deletion():
			continue
		var h = _named(c, wanted)
		if h != null:
			hit = h
	return node if hit == null and str(node.name) == wanted else hit

func _pair(seed_value = 7, adv = ADV):
	var run = AdventureRun.new(db)
	run.start(adv, A, seed_value, {}, [], "", {"second": B, "pair": true})
	return run

func _ui(save):
	var ui = runner.make_studio_ui(save)
	if ui.saves.load_run(ui.PROFILE) != null:
		ui.saves.delete_run(ui.PROFILE)
	ui.profile["adventures"]["won"] = 60
	for id in ["trials", "pairs"]:
		check(ui.feature_open(id), "%s is open after many wins" % id)
	return ui

func test_both_decks_and_nobody_else():
	var run = _pair()
	var want = db.deck_list(db.champions[A]["starter_deck"]) + db.deck_list(db.champions[B]["starter_deck"])
	var got = run.state["deck"].map(func(id): return db.base_of(id))
	want.sort()
	got.sort()
	check(got == want, "both whole starting decks: %d cards for %d" % [got.size(), want.size()])
	check(PairRun.champions(run.state) == [A, B] and PairRun.players(run.state) == [A, B], "the two, the lead first")
	var types = run.adventure()["nodes"].map(func(n): return n["type"])
	check(not types.has("champion"), "no stop offers a support champion")
	var bonds = run.adventure()["nodes"].filter(func(n): return n.get("bond", false))
	check(bonds.all(func(n): return n["reward"]["choose"] == "item" and n["reward"]["target"] == "champion"), "a Sworn Bond offers an item for one of the two")
	check(PairRun.reward(run, {"choose": "champion", "copies": 2})["choose"] == "item", "nor does any other reward bring one")
	check(PairRun.reward(run, {"choose": "card"}) == {"choose": "card"}, "other rewards stay as they are")
	var alone = AdventureRun.new(db)
	alone.start(ADV, A, 7, {}, [], "", {})
	check(not PairRun.on(alone.state) and PairRun.players(alone.state) == [A] and PairRun.champions(alone.state).is_empty(), "one champion is no pair")
	check(alone.adventure()["nodes"].any(func(n): return n["type"] == "champion"), "and still meets support champions")
	var old = AdventureRun.new(db)
	old.start(ADV, A, 7, {}, [], "", {"second": B})
	check(not PairRun.on(old.state) and old.state["deck"].size() < run.state["deck"].size(), "a run from before stays the lighter duo it was")
	completed = true

func test_bonuses_of_both():
	var one = {"max_nexus": 30, "rerolls": 1, "powers": ["a", "b"], "cards": ["x"], "perks": {"shop": 1}, "start_gold": 10}
	var two = {"max_nexus": 25, "rerolls": 3, "powers": ["b", "c"], "cards": ["x"], "perks": {"shop": 2, "heal": 1}, "star_set": {"id": "s", "set": 2}}
	var out = PairRun.join(one, two)
	check(out["max_nexus"] == 30 and out["rerolls"] == 3 and out["start_gold"] == 10, "the better number of the two")
	check(out["powers"] == ["a", "b", "c"], "the star powers of both, a shared one once")
	check(out["cards"] == ["x", "x"] and out["perks"] == {"shop": 3, "heal": 1}, "cards and perks add up")
	check(out["star_set2"] == {"id": "s", "set": 2}, "the second champion's star set comes along")
	check(one["powers"] == ["a", "b"], "nothing given is changed")
	check(PairRun.relics(["r1", "r2"], ["r2", "r3"]) == ["r1", "r2", "r3"], "the relics of both, a shared one once")
	completed = true

func test_the_enemies_answer():
	for adv in [ADV, "base:adv_nightmare_crown"]:
		var two = _pair(7, adv)
		var one = AdventureRun.new(db)
		one.start(adv, A, 7, {}, [], "", {})
		check(PairRun.answer(one) == {"nexus": 0, "power": 0}, "one champion is answered by nothing more")
		check(int(PairRun.answer(two)["nexus"]) > 0, "a second one brings sturdier enemies on %s" % adv)
	for power in PairRun.ANSWER.values():
		check(power.has("normal") and power.has("nightmare"), "both rows the others fall back to are there")
	completed = true

func test_one_of_them_opens_every_battle():
	for seed_value in range(1, 7):
		var run = _pair(seed_value)
		runner.to_first_battle(run)
		var g = Combat.new(db, run.state["combat"]["seed"])
		g.setup(run.encounter_config())
		var kinds = [A, B].map(func(c): return db.champion_kind(str(db.champions[c]["card"])))
		var held = func(): return g.players[0]["hand"].any(func(id): return kinds.has(db.champion_kind(id)))
		check(held.call(), "seed %d: a champion in the opening hand" % seed_value)
		var size = g.players[0]["hand"].size()
		g.apply({"type": "mulligan", "player": 0, "cards": range(size)})
		check(held.call() and g.players[0]["hand"].size() == size, "seed %d: and after swapping every card" % seed_value)
	completed = true

func test_half_the_experience_each():
	check(PairRun.split(1001) == [501, 500] and PairRun.split(0) == [0, 0], "half each, the odd point to the lead")
	var prog = Progression.new(db, SaveSystem.new().new_profile("t"))
	var st = {"status": "won", "adventure": ADV, "champion_id": A, "second_champion": B, "pair": true, "stats": {"wins": 3}, "xp": 400}
	var before = [int(prog.record(A)["xp"]), int(prog.record(B)["xp"])]
	var res = prog.apply_run(st)
	var got = [int(prog.record(A)["xp"]) - before[0], int(prog.record(B)["xp"]) - before[1]]
	check(got[0] + got[1] == int(res["shared_xp"]) and absi(got[0] - got[1]) <= 1, "the run's XP is shared: %s of %d" % [got, res["shared_xp"]])
	check(int(res["xp"]) == got[0] and res["partner"]["champion"] == B and int(res["partner"]["xp"]) == got[1], "and the result says who got what")
	completed = true

func test_what_each_did():
	var card = db.champion_kind(str(db.champions[A]["card"]))
	var mate = db.champion_kind(str(db.champions[B]["card"]))
	var st = {"champion_id": A, "second_champion": B, "pair": true, "recap": {"battles": [
		{"heroes": {card: {"dmg": 5, "kills": 1}, mate: {"dmg": 2}}}, {"heroes": {card: {"dmg": 4, "levels": 1}}}, {}]}}
	var d = PairRun.deeds(db, st)
	check(d[A]["dmg"] == 9 and d[A]["kills"] == 1 and d[A]["levels"] == 1 and d[B]["dmg"] == 2 and d[B]["ults"] == 0, "deeds add up over the battles: %s" % d)
	var run = _pair(3)
	runner.to_first_battle(run)
	var g = runner.play_run_battle(run)
	check(g.phase == "over", "a battle with both plays to its end")
	completed = true

func test_the_picture_of_a_win_shows_both():
	var run = _pair()
	run.state["status"] = "won"
	var entry = RunRecap.history_entry(run.state, db, 0)
	var f = VictoryPicture.facts(entry, db)
	check(f["name"] == "Veyra & Grask" and f["art"] != "" and f["art2"] != "" and f["art"] != f["art2"], "both names and both pictures: %s" % f["name"])
	var alone = AdventureRun.new(db)
	alone.start(ADV, A, 7, {}, [], "", {})
	alone.state["status"] = "won"
	f = VictoryPicture.facts(RunRecap.history_entry(alone.state, db, 0), db)
	check(f["name"] == "Veyra" and f["art2"] == "", "one champion has the picture alone")
	completed = true

func test_the_reward_helper_knows_both():
	var run = _pair()
	run.state["powers"] = ["base:star_veyra_1", "base:star_grask_1"]
	var ctx = Reasons.context(run)
	check(ctx["champions"].size() == 2 and ctx["champions"].all(func(c): return c["lead"]), "both are yours, none a support champion")
	check(Reasons._stars_of(db, B).has("base:star_grask_1") and not Reasons._stars_of(db, B).has("base:star_veyra_1"), "each star has its owner")
	var size = db.deck_list(db.champions[A]["starter_deck"]).size() + db.deck_list(db.champions[B]["starter_deck"]).size()
	check(Reasons.context(run, true)["n"] == size, "a relic is judged by both starting decks")
	check(str(Reasons.of(run, "card", db.champions[B]["support_cards"][0]).get("text", "")) != "", "a card of the second champion gets its reason")
	completed = true

func test_who_a_card_suits():
	var run = _pair()
	var own = PairRun.owners(db, run.state)
	check(own[str(db.champions[A]["card"])] == A and own[str(db.champions[B]["card"])] == B, "each champion's card is its own")
	check(PairRun.owners(db, {"champion_id": A}).is_empty() and PairRun.suits(db, {"champion_id": A}, "base:veyra").is_empty(), "nobody shares a run alone")
	var hit = {}
	for id in db.cards:
		if str(db.cards[id].get("support_of", "")) in [A, B]:
			hit[id] = PairRun.suits(db, run.state, id).has(db.cards[id]["support_of"])
	check(hit.size() >= 4 and not hit.values().has(false), "a champion's own support cards suit it (%d)" % hit.size())
	for cid in [A, B]:
		for id in db.champions[cid].get("reward_cards", []) + db.champions[cid]["support_cards"]:
			check(PairRun.suits(db, run.state, id).has(cid), "%s is made for %s" % [id, cid])
	completed = true

func test_a_code_brings_both():
	var ui = _ui("paircode")
	ui.start_adventure(ADV, A, 11, B)
	var code = str(ui.run.state.get("share_code", ""))
	check(code != "", "a pair's run has a code")
	var back = RunCode.read(db, code)
	check(back.get("pair", false) and back.get("second", "") == B, "and it remembers both champions: %s" % str(back))
	completed = true

func test_how_well_two_go_together():
	var r = PairSynergy.rate(db, A, B)
	check(r["score"] >= 0.0 and r["score"] <= 10.0 and r["tier"] == PairSynergy.tier(r["score"]), "a score from 0 to 10 and its letter")
	check(not r["reasons"].is_empty() and r["reasons"].all(func(x): return str(x["text"]) != ""), "and says why")
	check(is_equal_approx(r["score"], PairSynergy.rate(db, B, A)["score"]), "whichever is picked first")
	check(PairSynergy.rate(db, A, A).is_empty() and PairSynergy.rate(db, A, "base:nobody").is_empty(), "never with itself or nobody")
	var ids = db.champions.keys().filter(func(c): return c.begins_with("base:") and c != A)
	var top = PairSynergy.best(db, A, ids, func(_c): return "", 5)
	var scores = ids.map(func(c): return PairSynergy.rate(db, A, c)["score"])
	var mine = top.map(func(row): return row[1]["score"])
	check(top.size() == 5 and is_equal_approx(mine[0], scores.max()) and mine[0] >= mine[4], "the best partners come first: %s" % str(top.map(func(row): return row[0])))
	scores.sort()
	check(scores[0] < 4.0 and scores[-1] >= 5.5, "and the letters tell partners apart (%.1f to %.1f)" % [scores[0], scores[-1]])
	check(PairSynergy.both(db, [A, B]) == "Veyra & Grask", "their names together")
	completed = true

func test_the_partner_page():
	var ui = _ui("pairpage")
	var got = []
	var page = ui.menus.pair_ui()
	page.open(A, "", ADV, func(id): got.append(id), func(): got.append("back"))
	check(ui.screen == "partner" and _named(ui.screen_root, "TravelAlone") != null, "the page offers travelling alone")
	check(PairUI.partner_of(ui, A, ADV) == "", "nobody goes along until you say so")
	page.pick(B)
	var go = _named(ui.screen_root, "TravelTogether")
	check(go != null and not go.disabled, "with a partner picked they can go")
	if go != null:
		go.pressed.emit()
	check(got == [B], "and the page hands the partner on: %s" % str(got))
	PairUI.remember(ui, A, B)
	check(PairUI.partner_of(ui, A, ADV) == B and PairUI.partner_of(ui, B, ADV) == "", "a partner is kept for the champion it was chosen with")
	PairUI.remember(ui, A, "")
	check(PairUI.partner_of(ui, A, ADV) == "", "until you go alone again")
	completed = true

func test_a_run_and_its_last_page():
	var ui = _ui("pairrun")
	ui.start_adventure(ADV, A, 42, B)
	check(PairRun.on(ui.run.state) and ui.missing_content(ui.run.state).is_empty(), "a run with a second champion is a pair's run")
	var por = _named(ui.screen_root, "RunChampionPortrait")
	check(por != null and por.mate_file != "" and por.mate_level >= 1, "both stand on the run bar")
	ui.run.enter("boon0")
	ui.run.choose_reward(0)
	ui.run.enter("a1")
	ui.show_run()
	ui._on_confirm_mulligan()
	var hero = ui.hero_widgets[ui.ME]
	check(is_instance_valid(hero.mate) and hero.mate.art_file != hero.art_file and hero.half == 0 and hero.mate.half == 1, "both look out of your panel in battle")
	check(ui.hero_widgets[ui.FOE].mate == null, "the enemy's holds one")
	Portraits.play([], ui.hero_widgets, [0.0, 0.0])
	ui.run.finish_combat(0, 15)
	ui.run.state["status"] = "won"
	ui.run.state["xp"] = 900
	ui.run.state["result"] = {}
	ui.show_run()
	check(ui.screen_root.find_child("XpResults", true, false) != null, "the run ends on the results page")
	for i in range(2):
		check(_named(ui.screen_root, "XpHero%d" % i) != null and _named(ui.screen_root, "XpLevel%d" % i) != null, "champion %d has a card with its level" % i)
	check(_named(ui.screen_root, "XpShared") != null and _named(ui.screen_root, "XpTotal") == null, "the experience is shown as shared")
	check(_named(ui.screen_root, "StoryEpithet").text.begins_with("Veyra & Grask"), "both earned the name")
	var again = ui.play_again_plan()
	check(again["champion"] == A and again["second"] == B, "Play again takes both")
	var sum = 0
	for p in XpResults.parts(ui.run, ui.run.adventure()):
		sum += int(p[1])
	check(sum == int(ui.run.state["result"]["shared_xp"]), "what paid it adds up to the shared XP")
	completed = true

func test_a_pairs_win_counts_as_a_goal():
	var Stats = preload("res://src/progression/feature_stats.gd")
	check(Stats.of_run({"status": "won", "pair": true})["pair_wins"] == 1, "a won adventure with two champions counts")
	check(Stats.of_run({"status": "lost", "pair": true})["pair_wins"] == 0 and Stats.of_run({"status": "won", "second_champion": "base:champ_grask"})["pair_wins"] == 0, "a lost one or a light duo doesn't")
	completed = true
