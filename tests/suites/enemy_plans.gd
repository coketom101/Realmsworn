extends "res://tests/suite.gd"
# Enemy plans (src/engine/enemy_plans.gd, src/adventure/plans.gd): a boss announces a big move, it lands a round later,
# each answer stops it, half an answer halves it, and a stopped boss is Vulnerable.
const EnemyPlans = preload("res://src/engine/enemy_plans.gd")
const Plans = preload("res://src/adventure/plans.gd")
const AIMission = preload("res://src/ai/ai_mission.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")
const PlanUI = preload("res://src/ui/plan_ui.gd")
const FeatureStats = preload("res://src/progression/feature_stats.gd")

const ASKS = {"nexus": {"percent": 10, "least": 3}, "kill": {"n": 2}, "board": {"n": 4}, "cards": {"n": 2}}

func one(move, answers, extra = {}):
	var p = {"id": "test", "name": "Test Plan", "art": "", "move": move, "answers": answers, "asks": ASKS}
	p.merge(extra)
	return p

# A battle on round 1 (your attack) against a boss whose first plan is announced at the start of round `first`.
func battle(list, first = 3):
	var gm = Combat.new(db, 7)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	gm.setup({"rules": Combat.RULES, "player": {"cards": filler, "nexus": 50}, "enemy": {"cards": filler, "nexus": 60,
		"plans": {"first": first, "every": 3, "vulnerable": 50, "slack": 10, "list": list, "waves": ["base:recruit"], "giant": "base:recruit"}}})
	for p in range(2):
		gm.apply({"type": "mulligan", "player": p, "indices": []})
	return gm

func next_round(gm):
	var r = gm.round_num
	for i in range(40):
		if gm.round_num != r or gm.phase == "over":
			return
		if gm.phase == "block":
			gm.apply({"type": "block", "player": gm.priority, "blocks": {}})
		else:
			gm.apply({"type": "pass", "player": gm.priority})

# Units for both sides, then on to the start of round `n`.
func to_round(gm, n, mine = 0, its = 0):
	for i in range(mine):
		gm.summon(0, "base:recruit")
	for i in range(its):
		gm.summon(1, "base:recruit")
	while gm.round_num < n and gm.phase != "over":
		next_round(gm)

func how(gm):
	return gm.players[1]["plans"]["last"].get("how", "")

func test_a_battle_without_plans():
	var gm = make_game()
	check(not EnemyPlans.on(gm) and EnemyPlans.coming(gm).is_empty() and not EnemyPlans.vulnerable(gm), "nothing is there")
	check(EnemyPlans.raised(gm, 1, 10) == 10 and AIMission.position(gm, 0) == 0.0, "and nothing is changed")
	completed = true

func test_announced_then_lands_in_full():
	var gm = battle([one("storm", ["nexus"], {"percent": 50, "least": 1})])
	to_round(gm, 2, 2)
	check(EnemyPlans.coming(gm).is_empty(), "nothing before its round")
	gm.fx.clear()
	to_round(gm, 3)
	var now = EnemyPlans.coming(gm)
	check(now["id"] == "test" and now["round"] == 4 and now["answer"] == "nexus" and now["need"] == 6, "announced: %s" % [now])
	check(gm.fx.any(func(e): return e["t"] == "plan" and e["how"] == "coming" and e["words"].contains("damage to all your units")), "and shown")
	var health = gm.players[0]["board"].map(func(u): return gm.health_of(u))
	next_round(gm)
	check(how(gm) == "full" and EnemyPlans.coming(gm).is_empty(), "it lands in full")
	check(gm.players[0]["board"].size() < health.size() or gm.health_of(gm.players[0]["board"][0]) < health[0], "and hurts")
	check(not EnemyPlans.vulnerable(gm), "no reward")
	to_round(gm, 6, 2)
	check(EnemyPlans.coming(gm)["round"] == 7, "the next one comes three rounds later")
	completed = true

func test_nexus_damage_stops_it():
	var gm = battle([one("quake", ["nexus"], {"percent": 20, "least": 2})])
	to_round(gm, 3, 1)
	var foe = gm.players[1]
	var before = foe["nexus"]
	gm.damage_nexus(1, 5)
	check(EnemyPlans.coming(gm)["got"] == 5 and EnemyPlans.is_half(gm, EnemyPlans.coming(gm)), "five of six is more than half")
	gm.damage_nexus(1, 1)
	check(how(gm) == "stopped" and foe["nexus"] == before - 6, "six stop it")
	gm.damage_nexus(1, 3)
	check(foe["nexus"] == before - 11, "Vulnerable: 3 become 5 (rounded up)")
	var mine = gm.players[0]["nexus"]
	next_round(gm)
	check(gm.players[0]["nexus"] == mine and EnemyPlans.vulnerable(gm), "nothing lands and it stays Vulnerable that round")
	next_round(gm)
	check(not EnemyPlans.vulnerable(gm) and gm.damage_nexus(1, 3) == 3, "then it is over")
	completed = true

func test_half_an_answer_halves_it():
	var gm = battle([one("quake", ["nexus"], {"percent": 20, "least": 2})])
	to_round(gm, 3, 1)
	gm.damage_nexus(1, 3)
	var mine = gm.players[0]["nexus"]
	next_round(gm)
	check(how(gm) == "half" and gm.players[0]["nexus"] == mine - 5, "10 become 5: %d" % (mine - gm.players[0]["nexus"]))
	check(not EnemyPlans.vulnerable(gm), "no reward for half")
	completed = true

func test_a_quake_never_finishes_you():
	var gm = battle([one("quake", ["nexus"], {"percent": 20, "least": 2})])
	to_round(gm, 3, 1)
	gm.players[0]["nexus"] = 4
	next_round(gm)
	check(gm.phase != "over" and gm.players[0]["nexus"] == 1, "one health is left")
	completed = true

func test_kills_cards_and_units():
	var gm = battle([one("mend", ["kill"], {"percent": 10, "least": 3})])
	gm.damage_nexus(1, 30)
	to_round(gm, 3, 1, 2)
	check(EnemyPlans.coming(gm)["answer"] == "kill" and EnemyPlans.coming(gm)["need"] == 2, "two to defeat")
	for u in gm.players[1]["board"].slice(0, 2):
		u["doomed"] = true
	gm._check_deaths()
	check(how(gm) == "stopped", "both gone")
	gm = battle([one("leak", ["cards"], {"n": 2})], 2)
	to_round(gm, 2)
	check(EnemyPlans.coming(gm)["answer"] == "cards", "cards to play")
	gm.players[0]["mana"] = 10
	for i in range(2):
		gm.priority = 0
		check(gm.apply({"type": "play", "player": 0, "index": gm.players[0]["hand"].find("base:recruit")}), "a card")
	check(how(gm) == "stopped", "two cards")
	gm = battle([one("giant", ["board"], {"percent": 100, "least": 5})])
	to_round(gm, 3, 3)
	check(EnemyPlans.coming(gm)["got"] == 3 and EnemyPlans.coming(gm)["need"] == 4, "three of four")
	next_round(gm)
	var giant = gm.players[1]["board"].back()
	check(how(gm) == "half" and gm.power_of(giant) == 3 and gm.health_of(giant) == 3, "the giant arrives smaller")
	gm = battle([one("giant", ["board"], {"percent": 100, "least": 5})])
	to_round(gm, 3, 3)
	gm.summon(0, "base:recruit")
	gm._settle()
	check(how(gm) == "stopped", "a fourth unit keeps it away")
	completed = true

func test_the_marked_unit():
	var plan = one("strike", ["mark"], {"percent": 100, "least": 2})
	var gm = battle([plan])
	to_round(gm, 3, 2)
	var now = EnemyPlans.coming(gm)
	var u = gm.find_unit(now["uid"])
	check(u != null and now["n"] >= gm.health_of(u), "one of yours is marked")
	next_round(gm)
	check(how(gm) == "stopped", "it stayed out of the fight")
	gm = battle([plan])
	to_round(gm, 3, 2)
	u = gm.find_unit(EnemyPlans.coming(gm)["uid"])
	check(gm.apply({"type": "attack", "player": 0, "attackers": [{"attacker": u["uid"]}]}), "it attacks")
	next_round(gm)
	check(how(gm) == "full" and gm.find_unit(u["uid"]) == null, "and is struck down")
	gm = battle([plan])
	to_round(gm, 3, 2)
	u = gm.find_unit(EnemyPlans.coming(gm)["uid"])
	u["keywords"].append("barrier")
	gm._settle()
	check(how(gm) == "stopped", "a Barrier saves it")
	gm = battle([plan])
	to_round(gm, 3, 1)
	gm.find_unit(EnemyPlans.coming(gm)["uid"])["doomed"] = true
	gm._settle()
	check(how(gm) == "gone" and not EnemyPlans.vulnerable(gm), "dead before the strike: no move and no reward")
	completed = true

func test_holding_your_nexus():
	var plan = one("charge", ["shield"], {"percent": 50, "least": 2})
	var gm = battle([plan], 2)
	to_round(gm, 2, 0, 2)
	check(EnemyPlans.coming(gm)["answer"] == "shield", "in the enemy's round")
	next_round(gm)
	check(how(gm) == "stopped", "no damage at all")
	gm = battle([plan], 2)
	to_round(gm, 2, 0, 2)
	gm.damage_nexus(0, 20)
	var power = gm.power_of(gm.players[1]["board"][0])
	next_round(gm)
	check(how(gm) == "full" and gm.players[1]["attack_token"] and gm.power_of(gm.players[1]["board"][0]) > power, "it charges in your round")
	completed = true

func test_what_is_not_possible_is_not_asked():
	var gm = battle([one("storm", ["nexus"], {"percent": 50, "least": 1}), one("leak", ["cards"], {"n": 1})], 2)
	to_round(gm, 2)
	check(EnemyPlans.coming(gm)["move"] == "leak", "no storm over an empty table")
	gm = battle([one("quake", ["nexus"], {"percent": 20, "least": 2})], 2)
	to_round(gm, 2, 1)
	check(EnemyPlans.coming(gm)["answer"] == "cards", "no Nexus damage asked for in the enemy's round")
	completed = true

func test_every_move_and_answer_has_words():
	for move in EnemyPlans.MOVES:
		var gm = battle([one(move, ["mark"] if move == "strike" else ["nexus"], {"percent": 50, "least": 2, "n": 2})])
		gm.damage_nexus(1, 40)
		to_round(gm, 3, 2, 2)
		if move == "charge":   # only lands in your round, so it waits for the next one
			next_round(gm)
		var now = EnemyPlans.coming(gm).duplicate()
		check(not now.is_empty(), "%s is announced" % move)
		if now.is_empty():
			continue
		for text in [EnemyPlans.move_words(gm, now), EnemyPlans.answer_words(now)]:
			check(text.length() > 8 and text.length() < 70 and not text.contains("%"), "%s: %s" % [move, text])
		var twin = gm.clone()
		next_round(gm)
		check(gm.error == "" and EnemyPlans.coming(twin) == now, "%s lands, and a copy of the battle keeps its own" % move)
	completed = true

func boss_run():
	var run = AdventureRun.new(db)
	run.start("base:adv_ashen_road", db.champions.keys()[0], 5)
	return run

func test_which_bosses_have_plans():
	var seen = {}
	for id in db.adventures:
		var run = AdventureRun.new(db)
		run.start(id, db.champions.keys()[0], 5)
		for n in run.adventure()["nodes"]:
			var list = Plans.for_stop(run, n)
			if str(n["type"]) != "boss":
				check(list.is_empty(), "only bosses: %s" % n["id"])
				continue
			if list.is_empty():
				continue
			check(list.size() == 3 and list == Plans.for_stop(run, n), "%s %s: three, and always the same" % [id, n["id"]])
			var moves = {}
			for p in list:
				moves[p["move"]] = true
				seen[p["id"]] = true
			check(moves.size() == 3, "three different moves")
			var cfg = Plans.config(run, n, run.foes().playable(n["enemy"]))
			check(cfg["list"].size() == 3 and cfg["first"] in [2, 3], "a battle config")
	check(seen.size() > 25, "most plans are used: %d" % seen.size())
	completed = true

func test_only_when_switched_on():
	var run = boss_run()
	var boss = run.adventure()["nodes"].filter(func(n): return n["type"] == "boss" and not Plans.for_stop(run, n).is_empty())[0]
	run.state["node"] = boss["id"]
	check(not run.encounter_config()["enemy"].has("plans"), "off unless the battle froze them on")
	run.state["combat"] = {"plans": true}
	check(run.encounter_config()["enemy"].has("plans"), "on")
	var enemy = boss["enemy"]
	enemy["plan"] = "none"
	check(Plans.for_stop(run, boss).is_empty(), "a stop can say no")
	enemy["plan"] = "firestorm"
	check(Plans.for_stop(run, boss)[0]["id"] == "firestorm", "or name its first")
	completed = true

func test_the_list():
	for p in Plans.data()["plans"]:
		check(p["move"] in EnemyPlans.MOVES, "%s: a known move" % p["id"])
		check(p["answers"].all(func(a): return a in EnemyPlans.ANSWERS), "%s: known answers" % p["id"])
		check(ArtFolder.find("powers", p["art"]) != "", "%s: a picture" % p["id"])
	completed = true

func test_the_ai_reads_it():
	var gm = battle([one("quake", ["nexus"], {"percent": 20, "least": 2})])
	to_round(gm, 3, 1, 1)
	var before = AIMission.position(gm, 0)
	check(AIMission.planks(gm, 1, 6) > AIMission.planks(gm, 1, 2) and AIMission.planks(gm, 1, 2) > 0.0, "damage is worth more now")
	gm.damage_nexus(1, 6)
	check(AIMission.position(gm, 0) > before and AIMission.position(gm, 1) == -AIMission.position(gm, 0), "stopped is better, for you")
	check(AIMission.wall(gm, 1) == ceili(gm.players[1]["nexus"] / 1.5), "a Vulnerable Nexus is thinner")
	for i in range(60):
		if gm.phase == "over" or gm.round_num > 8:
			break
		check(gm.apply(AIPlayer.new().choose(gm, gm.priority)), "a legal move")
	completed = true

# ---------- on the screen ----------
func test_the_strip_says_it_all():
	var ui = make_ui(3)
	for shot in [["boss_plan", "NEXT ROUND: FIRESTORM", "coming"], ["boss_plan_half", "NEXT ROUND: FIRESTORM", "coming"], ["boss_plan_mark", "NEXT ROUND: MARKED PREY", "coming"], ["boss_plan_stopped", "BOSS VULNERABLE", "stopped"]]:
		ui.screenshot_setup(shot[0])
		var strip = ui.plan_widget
		check(is_instance_valid(strip) and strip.title == shot[1] and strip.state == shot[2], "%s: %s" % [shot[0], strip.title if is_instance_valid(strip) else "no strip"])
		if not is_instance_valid(strip):
			continue
		check(strip.half == (shot[0] == "boss_plan_half"), "half way there it says so")
		check(strip.tooltip_text.contains("Vulnerable") and strip.has_meta("tap_tip"), "a tap tells the whole plan")
		for w in [640.0, 480.0, 236.0]:   # what stops it is on the strip at every width
			strip.size = Vector2(w, 40)
			var beside = strip._ask_w() > 0.0
			check(beside or strip._wide(strip.ask, 500, strip._small()) <= w - strip._left() - 10.0 or w < 300.0, "%s at %d" % [shot[0], w])
		check(ui.unit_widgets.values().any(func(w): return w.get_parent() != null and w.get_parent().get_node_or_null("PlanMark") != null) == (shot[0] == "boss_plan_mark"), "only a hunted unit is marked")
	completed = true

func test_its_moments():
	var out = PlanUI.steps([{"t": "plan", "how": "coming", "name": "Firestorm", "words": "4 damage", "move": "storm"}, {"t": "zap"}, {"t": "plan", "how": "full", "name": "Firestorm", "words": "4 damage", "move": "storm"}], [{"anim": "hit", "at": 1.0}], true)
	check(out.map(func(s): return s["anim"]) == ["hit", "plan_coming", "plan_full"], "a step for each")
	check(out[1]["at"] > 1.0 and out[2]["at"] == 0.0, "announced after the rest, landing before it")
	completed = true

func test_the_setting_and_the_count():
	var ui = make_ui(9)
	ui.profile["settings"]["enemy_plans"] = true
	check(not ui.plans_on(), "tests and tools play without plans")
	ui.plans_live = true
	check(ui.plans_on(), "on")
	ui.profile["settings"]["enemy_plans"] = false
	check(not ui.plans_on(), "the setting turns them off")
	ui.profile["settings"]["enemy_plans"] = true
	ui.run = boss_run()
	var boss = ui.run.adventure()["nodes"].filter(func(n): return n["type"] == "boss" and not Plans.for_stop(ui.run, n).is_empty())[0]
	ui.run.state["node"] = boss["id"]
	ui.run.state["status"] = "combat"
	ui.run.state["combat"] = {"seed": 3, "history": []}
	ui.start_run_battle()
	check(ui.run.state["combat"]["plans"] and ui.game.players[1].has("plans"), "a boss battle freezes them on")
	ui.plans_live = false
	check(ui.run.encounter_config()["enemy"].has("plans"), "and keeps them")
	ui.plans_live = null
	ui.saves.delete_run(ui.PROFILE)
	var gm = battle([one("storm", ["nexus"], {"percent": 50, "least": 1})])
	to_round(gm, 3, 1)
	gm.damage_nexus(1, 30)
	var told = {"plans": gm.tale.total(0, "plans")}
	check(told["plans"] == 1, "a stopped plan is counted")
	var state = {}
	FeatureStats.add_battle(state, told)
	check(FeatureStats.of_run(state)["plans_stopped"] == 1, "for the quests")
	completed = true
