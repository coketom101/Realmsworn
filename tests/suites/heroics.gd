extends "res://tests/suite.gd"
# Ultimates and Chains (src/engine/heroics.gd, assets/heroics/heroics.json): charging, letting it go once, the third and
# fifth card of a round, who gets them, how a battle keeps them, the enemy AI.
const Heroics = preload("res://src/engine/heroics.gd")
const Vocab = preload("res://src/content/vocabulary.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")

func ult(style, region = ""):
	return Heroics.ultimate_for({"playstyle": style, "region": region, "card": "base:veyra"})

# A battle on round 1 with both sides ready to act; `mine` and `theirs` are added to the two sides.
func battle(mine = {}, theirs = {}):
	var gm = Combat.new(db, 7)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	var cfg = {"rules": Combat.RULES, "player": {"cards": filler}, "enemy": {"cards": filler}}
	cfg["player"].merge(mine)
	cfg["enemy"].merge(theirs)
	gm.setup(cfg)
	for p in range(2):
		gm.apply({"type": "mulligan", "player": p, "indices": []})
	for pl in gm.players:
		pl["hand"] = []
		pl["gems"] = 10
		pl["mana"] = 10
	gm.priority = 0
	return gm

func test_every_ultimate_is_built_from_known_words():
	var d = Heroics.data()
	check(d["cores"].size() == 6 and d["twists"].size() >= 20, "six playstyles, a twist per region")
	var lists = []
	for part in ["cores", "twists"]:
		for k in d[part]:
			check(str(d[part][k]["name"]) != "" and str(d[part][k]["text"]).ends_with("."), "%s has a name and a text" % k)
			lists.append(d[part][k]["effects"])
	for step in d["chains"]:
		lists.append(step["effects"])
	for list in lists:
		for e in list:
			check(Vocab.OPS.has(e["op"]), "op %s" % e["op"])
			check(not e.has("target") or Vocab.TARGETS.has(e["target"]), "target %s" % e.get("target", ""))
			check(not e.has("keyword") or db.keywords.has("base:" + e["keyword"]) or db.keywords.has(e["keyword"]), "keyword %s" % e.get("keyword", ""))
	for k in d["cores"]:
		for t in d["cores"][k]["charge"]:
			check(t == Heroics.SPENT or Vocab.TRIGGERS.has(t), "charge trigger %s" % t)
	completed = true

func test_every_champion_has_one_that_works():
	var names = {}
	for id in db.champions:
		var u = Heroics.ultimate_for(db.champions[id])
		check(not u.is_empty() and u["card"] != "", "%s has an Ultimate" % id)
		names[u["name"]] = true
	check(names.size() >= 20, "they differ by playstyle and region: %d" % names.size())
	for style in Heroics.data()["cores"]:
		for region in Heroics.data()["twists"]:
			var gm = battle({"ultimate": ult(style, region)})
			for i in range(3):
				runner.put(gm, 0, "base:recruit")
				runner.put(gm, 1, "base:recruit")
			gm.players[0]["ult"]["points"] = 100
			check(gm.apply({"type": "ultimate", "player": 0}) and gm.error == "", "%s / %s goes off" % [style, region])
	completed = true

func test_charge_and_once_a_battle():
	var gm = battle({"ultimate": ult("midrange", "Iron Dominion")})
	var start = gm.players[0]["ult"]["points"]
	check(start > 0 and start < 20, "Round 1 gave a little: %d" % start)
	check(not gm.can_ultimate(0) and not gm.apply({"type": "ultimate", "player": 0}), "not before it is full")
	gm.players[0]["hand"] = ["base:recruit"]
	gm.apply({"type": "play", "player": 0, "index": 0, "target": -1})
	check(gm.players[0]["ult"]["points"] == start + 8, "summoning an ally charges a midrange champion")
	gm.players[0]["ult"]["points"] = 99
	runner.put(gm, 0, "base:recruit")
	Heroics.charge(gm, 0, "ally_summoned")
	check(gm.players[0]["ult"]["points"] == 100, "it stops at full")
	check(gm.fx.any(func(e): return e["t"] == "ult_ready"), "and the screen is told")
	gm.priority = 0
	check(gm.legal_actions(0).any(func(a): return a["type"] == "ultimate"), "legal_actions lists it")
	var u = gm.players[0]["board"][0]
	var was = gm.power_of(u)
	var mana = gm.players[0]["mana"]
	check(gm.apply({"type": "ultimate", "player": 0}), "it goes off")
	check(gm.power_of(u) == was + 2 and gm.has_kw(u, "barrier"), "the playstyle's core and the region's twist both land")
	check(gm.players[0]["mana"] == mana and gm.priority == 0, "it costs nothing and keeps your turn")
	check(gm.fx.any(func(e): return e["t"] == "ultimate" and e["card"] == "base:veyra"), "with its own moment")
	Heroics.charge(gm, 0, "ally_summoned", 50)
	check(not gm.can_ultimate(0), "once a battle")
	completed = true

func test_spent_mana_charges_ramp():
	var gm = battle({"ultimate": ult("ramp")})
	var before = gm.players[0]["ult"]["points"]
	gm._pay(0, gm.card("base:recruit"))
	check(gm.players[0]["ult"]["points"] == before + 2 * gm.play_cost(0, gm.card("base:recruit")), "2 points a mana")
	completed = true

func test_chains_pay_on_the_third_and_fifth_card():
	var gm = battle({"chains": Heroics.chains()})
	gm.players[0]["mana"] = 5
	var drawn = gm.players[0]["deck"].size()
	for i in range(5):
		if i == 2:
			check(gm.players[0]["deck"].size() == drawn, "nothing for two cards")
		gm.players[0]["hand"] = ["base:recruit"]
		gm.priority = 0
		check(gm.apply({"type": "play", "player": 0, "index": 0, "target": -1}), "card %d" % (i + 1))
	check(gm.players[0]["deck"].size() == drawn - 1, "the third card drew one")
	var chain = gm.fx.filter(func(e): return e["t"] == "chain")
	check(chain.any(func(e): return e["at"] == 5), "the fifth paid too")
	check(gm.power_of(gm.players[0]["board"][0]) == gm.card("base:recruit")["power"] + 1, "allies stand taller this round")
	completed = true

func test_battles_without_them_are_as_before():
	var gm = battle()
	check(not gm.players[0].has("ult") and not gm.players[0].has("chains"), "nothing added")
	check(not gm.can_ultimate(0) and not gm.apply({"type": "ultimate", "player": 0}), "no action")
	completed = true

func test_copies_keep_the_charge_apart():
	var gm = battle({"ultimate": ult("aggro")})
	var copy = gm.clone()
	copy.players[0]["ult"]["points"] = 77
	check(gm.players[0]["ult"]["points"] != 77, "a look-ahead copy has its own bar")
	completed = true

func test_the_ai_uses_it_when_it_does_something():
	for level in ["easy", "normal", "hard"]:
		var gm = battle({}, {"ultimate": ult("control", "Hollowfen")})
		gm.priority = 1
		gm.players[1]["ult"]["points"] = 100
		var ai = AIPlayer.new("control", level)
		var a = ai.choose(gm, 1)
		check(a["type"] != "ultimate", "%s: kept while the board is empty" % level)
		for i in range(3):
			runner.put(gm, 0, "base:pyre_colossus" if db.cards.has("base:pyre_colossus") else "base:recruit")
		for i in range(6):   # the easy AI lets a turn slip now and then
			gm.round_num += 1
			a = ai.choose(gm, 1)
			if a["type"] == "ultimate":
				break
		check(a["type"] == "ultimate", "%s: used on a full enemy board, got %s" % [level, str(a)])
	completed = true

func test_who_gets_them_in_an_adventure():
	var run = AdventureRun.new(db)
	run.start(runner.ADV, "base:champ_veyra", 5)
	run.state["status"] = "combat"
	var boss = ""
	var fight = ""
	for n in run.adventure()["nodes"]:
		if n["type"] == "boss":
			boss = n["id"]
		elif n["type"] == "encounter" and fight == "":
			fight = n["id"]
	for id in [fight, boss]:
		run.state["node"] = id
		run.state["combat"] = {"seed": 1, "history": []}
		var plain = run.encounter_config()
		check(not plain["player"].has("ultimate") and not plain["enemy"].has("chains"), "a battle that did not freeze them on has none")
		run.state["combat"] = {"seed": 1, "history": [], "heroics": true}
		var cfg = run.encounter_config()
		check(cfg["player"]["ultimate"]["card"] == "base:veyra" and cfg["player"]["chains"].size() == 2, "you have both")
		check(cfg["enemy"].has("chains") and cfg["enemy"].has("ultimate") == (id == boss), "every enemy chains, bosses have an Ultimate (%s)" % id)
	completed = true

func test_a_run_battle_freezes_the_setting():
	var ui = make_ui(3)
	var run = AdventureRun.new(ui.db)
	run.start(runner.ADV, "base:champ_veyra", 5)
	for n in run.adventure()["nodes"]:
		if n["type"] == "encounter":
			run.state["node"] = n["id"]
			break
	run.state["status"] = "combat"
	for want in [true, false]:
		run.state["combat"] = {"seed": 3, "history": []}
		ui.run = run
		ui.heroics_live = want
		ui.start_run_battle()
		check(run.state["combat"]["heroics"] == want and ui.game.players[0].has("ult") == want, "frozen %s" % want)
	ui.heroics_live = true
	run.state["combat"] = {"seed": 3, "history": [{"type": "pass", "player": 0}]}
	ui.start_run_battle()
	check(not run.state["combat"]["heroics"], "a battle saved part-way before them stays without")
	ui.heroics_live = null
	ui.saves.delete_run(ui.PROFILE)
	completed = true

func test_a_charged_enemy_ultimate_is_announced():
	var Intent = load("res://src/ui/enemy_intent.gd")
	var gm = battle({}, {"ultimate": ult("control")})
	check(not Intent.summary(gm, 1).has("ultimate"), "nothing to warn about while it charges")
	gm.players[1]["ult"]["points"] = gm.players[1]["ult"]["need"]
	var s = Intent.summary(gm, 1)
	check(Intent.chip_text(s).begins_with("ENEMY ULTIMATE"), "the battle bar warns: " + Intent.chip_text(s))
	check(Intent.describe(s).contains(gm.players[1]["ult"]["text"]), "and says what it does")
	completed = true

func test_the_animation_plan_makes_room_for_it():
	var UltimateUI = load("res://src/ui/ultimate_ui.gd")
	var plan = [{"anim": "hit", "at": 0.1}]
	var fx = [{"t": "ultimate", "p": 0, "card": "base:veyra", "name": "Crimson Muster", "text": "x"}]
	var out = UltimateUI.steps(fx, plan, true)
	check(out[0]["anim"] == "ultimate" and is_equal_approx(out[1]["at"], 0.1 + UltimateUI.LEAD), "what it does lands after the cut-in")
	check(UltimateUI.steps([], plan, true).size() == 1, "other moves are left alone")
	completed = true

func test_the_battle_screen_shows_and_uses_it():
	var ui = make_ui(33)
	ui._on_confirm_mulligan()
	Heroics.setup(ui.game.players[0], {"ultimate": ult("midrange"), "chains": Heroics.chains()})
	ui.game.priority = 0
	ui._refresh()
	check(ui.ult_widgets[0] != null and ui.screen_root.find_child("Ultimate0", true, false) != null, "your Ultimate has its button")
	ui.game.players[0]["ult"]["points"] = 100
	ui._screen_part().use_ultimate()
	check(ui.game.players[0]["ult"]["used"], "pressing it lets it go")
	ui.free()
	completed = true

# Thomas (2026-12-22): raise the enemies, never lower the player. The answer only counts where you have the two.
func test_enemies_answer_with_more_health_and_power():
	var run = AdventureRun.new(db)
	run.start(runner.ADV, "base:champ_veyra", 5)
	run.state["status"] = "combat"
	for n in run.adventure()["nodes"]:
		if n["type"] == "encounter":
			run.state["node"] = n["id"]
			break
	var kept = AdventureRun.HEROICS_ANSWER
	for setting in ["boosted", "balanced"]:
		for road in kept[setting]:
			check(kept[setting][road]["nexus"] >= 0 and kept[setting][road]["power"] >= 0, "enemies only ever gain (%s, %s)" % [setting, road])
	AdventureRun.HEROICS_ANSWER = {"boosted": {"normal": {"nexus": 100, "power": 40}, "nightmare": {"nexus": 0, "power": 0}},
		"balanced": {"normal": {"nexus": 50, "power": 20}, "nightmare": {"nexus": 0, "power": 0}}}
	run.state["combat"] = {"seed": 1, "history": []}
	run.state["powers"] = []
	var fresh = run.encounter_config()
	run.state["combat"]["heroics"] = true
	check(run.encounter_config()["enemy"]["nexus"] == fresh["enemy"]["nexus"], "a new champion with no powers yet meets the same enemies as before")
	for i in range(9):
		run.state["powers"].append("base:power_champions_call")
	var on = run.encounter_config()
	run.state["combat"] = {"seed": 1, "history": []}
	var plain = run.encounter_config()
	run.state["combat"] = {"seed": 1, "history": [], "heroics": true, "power_fantasy": "base:power_story"}
	run.state["start_powers"] = 9
	check(run.heroics_answer() == {"nexus": 100, "power": 40}, "Power Fantasy has an answer of its own: %s" % str(run.heroics_answer()))
	var hard = AdventureRun.new(db)
	for road in [["base:adv_nightmare_ashen_road", 7], ["base:adv_nightmare_crown", 3]]:
		hard.start(road[0], "base:champ_veyra", 5)
		hard.state["combat"] = {"seed": 1, "history": [], "heroics": true}
		hard.state["powers"] = run.state["powers"].duplicate()
		AdventureRun.HEROICS_ANSWER["balanced"] = {"normal": {"nexus": 1, "power": 1}, "nightmare": {"nexus": 0, "power": 7}, "nightmare_top": {"nexus": 0, "power": 3}}
		check(hard.heroics_answer()["power"] == road[1], "Nightmares 9-10 have a row of their own (%s: %s)" % [road[0], str(hard.heroics_answer())])
	for road in [["base:adv_ashen_road", 5], ["base:adv_frostmere", 5], ["base:adv_undercity", 1], ["base:adv_nightmare_ashen_road", 7]]:
		hard.start(road[0], "base:champ_veyra", 5)
		hard.state["combat"] = {"seed": 1, "history": [], "heroics": true}
		hard.state["powers"] = run.state["powers"].duplicate()
		AdventureRun.HEROICS_ANSWER["balanced"] = {"easy": {"nexus": 0, "power": 5}, "normal": {"nexus": 1, "power": 1}, "nightmare": {"nexus": 0, "power": 7}}
		check(hard.heroics_answer()["power"] == road[1], "so do roads of 1 and 2 stars (%s: %s)" % [road[0], str(hard.heroics_answer())])
	AdventureRun.HEROICS_ANSWER = kept
	check(absi(int(on["enemy"]["nexus"]) - int(round(int(plain["enemy"]["nexus"]) * 1.5))) <= 1, "half again the enemy's Nexus: %s -> %s" % [plain["enemy"]["nexus"], on["enemy"]["nexus"]])
	check(is_equal_approx(on["enemy"]["power_mult"]["unit_stats"], plain["enemy"].get("power_mult", {}).get("unit_stats", 1.0) * 1.2), "and stronger units")
	check(on["player"]["nexus"] == plain["player"]["nexus"], "your side is untouched")
	completed = true
