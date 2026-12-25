extends "res://tests/suite.gd"
# Risk it for more (25 Dec 2026): src/adventure/risk_it.gd, its hooks in AdventureRun and src/ui/risk_ui.gd.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const RiskIt = preload("res://src/adventure/risk_it.gd")
const RiskUI = preload("res://src/ui/risk_ui.gd")
const Recruits = preload("res://src/adventure/recruits.gd")
const RunBar = preload("res://src/ui/run_bar.gd")
const FeatureStats = preload("res://src/progression/feature_stats.gd")

const CHAMP = "base:champ_veyra"
const ADV = "base:adv_ashen_road"

# A run in the battle of its first stop of `type` that offers a `choose` ("" = any reward choice).
func _at(type := "encounter", on := true, choose := "", adv := ADV, database = null):
	var run = AdventureRun.new(db if database == null else database)
	run.start(adv, CHAMP, 5)
	run.set_risk(on)
	for n in run.adventure()["nodes"]:
		var c = str(n.get("reward", {}).get("choose", ""))
		if n["type"] == type and not n.has("secret") and not n.get("next", []).is_empty() and (c == choose or (choose == "" and c != "")):
			run.state["node"] = n["id"]
			break
	_fight(run)
	return run

func _fight(run):
	run.state["status"] = "combat"
	run.state["combat"] = {"seed": 1, "history": []}

# Won, so that its reward is open.
func _won(type := "encounter", choose := ""):
	var run = _at(type, true, choose)
	run.finish_combat(0, 20)
	return run

func test_a_won_reward_can_be_risked():
	var run = _won()
	var offer = run.state["offer"]
	check(run.state["status"] == "reward" and offer.get("risk", false) and RiskIt.can(run), "a battle's reward may be put on the line")
	check(RiskIt.can(_won("elite")), "and an elite's")
	var off = _at("encounter", false)
	off.finish_combat(0, 20)
	check(not RiskIt.can(off) and not off.state["offer"].has("risk"), "not when it is off")
	check(off.state["offer"]["options"] == offer["options"] and off.state["rng"] == run.state["rng"], "and the run's rolls are the same with and without it")
	for what in ["guided", "heist", "bounty_hunt"]:
		var other = _at()
		other.state[what] = {"at": ""} if what != "guided" else "x"
		if what == "guided":
			other.finish_combat(0, 20)
			check(not RiskIt.can(other), "never in the guided adventure")
			continue
		var n = other.current_node()
		other.state["status"] = "reward"
		other.state["offer"] = offer.duplicate(true)
		other.state["offer"].erase("risk")
		RiskIt.attach(other, n, n["reward"])
		check(not other.state["offer"].has("risk"), "never in a " + what)
	var boss = _at("boss", true, "")
	if boss.current_node() != null:
		boss.finish_combat(0, 20)
		check(not RiskIt.can(boss), "a boss's reward is safe")
	run.choose_reward(0)
	check(not RiskIt.can(run), "a taken reward is taken")
	check(not RiskIt.take(run), "and cannot be risked any more")
	completed = true

func test_the_foe_that_steps_up():
	var run = _won()
	var first = RiskIt.foe_stop(run)
	check(first == RiskIt.foe_stop(run) and str(first["name"]) != "", "is the same each time you look (%s)" % first["name"])
	check(db.foes.has(str(first["enemy"].get("foe", ""))) and str(first["enemy"]["foe"]) != str(run.current_node()["enemy"].get("foe", "")), "a foe of the road, not the one just beaten")
	check(db.foes[first["enemy"]["foe"]]["stops"].has("elite") and int(db.foes[first["enemy"]["foe"]]["tiers"][0]) <= 2, "and one that elites here can be")
	var rng = run.state["rng"]
	RiskIt.foe_stop(run)
	check(run.state["rng"] == rng, "looking rolls nothing of the run's")
	var seen = {}
	for s in range(1, 25):
		run.state["seed"] = s
		seen[RiskIt.foe_stop(run)["name"]] = true
	check(seen.size() >= 3, "different runs meet different ones (%d)" % seen.size())
	for k in ["mission", "monster", "portent", "battlefield", "trial"]:
		check(str(first["enemy"][k]) == "none", "no %s in it" % k)
	run.set_missions(true)
	run.set_portents(true)
	run.set_living_ground(true)
	run.set_wild_monsters(true)
	run.set_day_night(true)
	RiskIt.take(run)
	var cfg = run.encounter_config()
	for k in ["mission", "battlefield", "monster", "night", "flee_round"]:
		check(not cfg.has(k), "%s stays out of the battle" % k)
	check(cfg["portent"] == "" and cfg["trial"] == "", "and so do Portents and trials")
	completed = true

func test_its_battle_is_harder_and_shorter():
	var run = _won()
	var plain = _at()
	var before = plain.encounter_config()
	run.state["nexus"] = 17
	check(RiskIt.take(run), "the reward is on the line")
	check(run.state["status"] == "combat" and run.state["node"] == RiskIt.ID and run.current_node().has("risk"), "and its battle is on")
	var cfg = run.encounter_config()
	check(cfg["player"]["nexus"] == 17, "you fight with the Nexus health you have")
	var game = Combat.new(db, 3)
	game.setup(cfg)
	if game.phase == "mulligan":
		game.apply({"type": "mulligan", "swap": []})
	check(int(game.players[0]["gems"]) >= RiskIt.GEMS and int(game.players[1]["gems"]) >= RiskIt.GEMS, "both sides start with more mana (%d, %d)" % [game.players[0]["gems"], game.players[1]["gems"]])
	check(int(cfg["enemy"]["nexus"]) > int(before["enemy"]["nexus"]), "its Nexus is bigger than the first foe's")
	check(not run.can_last_stand(), "no last stand is spent on it")
	var stop = run.current_node()
	check(int(RiskIt.harder(run, stop)["nexus"]) > 0 and int(RiskIt.harder(run, stop)["power"]) > 0, "it is tougher than an elite here")
	check(RiskIt.harder(run, plain.current_node()) == {"nexus": 0, "power": 0}, "and no other battle changes")
	completed = true

func test_a_risk_won_doubles_the_reward():
	for type in ["encounter", "elite"]:
		var run = _won(type)
		var at = run.state["node"]
		var offer = run.state["offer"].duplicate(true)
		var paid = int(offer.get("gold_won", 0))
		RiskIt.take(run)
		var gold = int(run.state["gold"])
		run.finish_combat(0, 12)
		check(run.state["status"] == "reward" and run.state["node"] == at, "%s: back at the reward" % type)
		check(run.state["offer"]["options"] == offer["options"] and int(run.state["offer"]["doubled"]) == 1, "the same choice opens again")
		check(int(run.state["gold"]) >= gold + paid and int(run.state["offer"].get("gold_won", 0)) >= paid, "with the first win's gold once more")
		check(not RiskIt.can(run), "it cannot be risked twice")
		run.choose_reward(0)
		var more = run.state["offer"]
		check(run.state["status"] == "reward" and more["kind"] == offer["kind"] and int(more.get("doubled", 0)) == 2, "then a second one of its kind")
		check(more["options"].size() == offer["options"].size() and not more["options"].any(func(o): return offer["options"].has(o)), "with other things to choose from")
		check(not RiskIt.can(run), "which is safe too")
		run.choose_reward(0)
		while run.state["status"] == "reward":   # (an elite may offer an Oath after it)
			run.choose_reward(-1)
		check(run.state["completed"].has(at) and run.state["position"] == at and run.state["status"] == "map", "and the stop is done")
		check(not run.state["risk"].has("fight") and not run.state["risk"].has("stop") and not run.state["risk"].has("pay"), "nothing of it is left")
		check(int(FeatureStats.of_run(run.state)["risks_won"]) == 1, "it counts for the goals")
	completed = true

func test_a_risk_lost_costs_the_reward_and_not_the_run():
	var run = _won()
	var at = run.state["node"]
	var paid = int(run.state["offer"].get("gold_won", 0))
	run.state["nexus"] = 19
	run.state["revives"] = 1
	var powers = run.state["powers"].duplicate()
	var deck = run.state["deck"].duplicate()
	RiskIt.take(run)
	var gold = int(run.state["gold"])
	run.finish_combat(1, 0)
	check(run.state["status"] == "map" and run.state["position"] == at and run.state["completed"].has(at), "the road goes on from that stop")
	check(run.state["powers"] == powers and run.state["deck"] == deck, "without the reward")
	check(int(run.state["gold"]) == gold - paid, "and without its gold")
	check(int(run.state["nexus"]) == 10 and RiskIt.after_loss(1) == 1, "the Nexus drops to half, never to nothing")
	check(int(run.state["revives"]) == 1 and not run.state.has("fell_to"), "no revive is used and no grudge is born")
	check(str(run.state.get("notice", "")).contains("won the risk"), "the map says what happened")
	check(not run.available_nodes().is_empty(), "with stops to go to")
	var draw = _won()
	RiskIt.take(draw)
	draw.finish_combat(2, 0)
	check(draw.state["status"] == "map", "a draw is a lost risk")
	completed = true

func test_what_else_the_stop_gives_is_still_yours():
	for winner in [0, 1]:
		var run = _won()
		run.state["offer"]["then"] = {"choose": "power", "count": 2}
		RiskIt.take(run)
		run.finish_combat(winner, 9)
		if winner == 0:
			run.choose_reward(0)
			run.choose_reward(0)
		check(run.state["status"] == "reward" and run.state["offer"]["kind"] == "power" and not run.state["offer"].has("doubled"), "the stop's other reward follows (%s)" % ("won" if winner == 0 else "lost"))
	completed = true

func test_how_many_a_road():
	var run = _won()
	var most = RiskIt.limit(run)
	check(most >= 1 and most <= 3 and RiskIt.left(run) == most, "a road has a few (%d)" % most)
	for i in range(most):
		check(RiskIt.take(run), "risk %d" % (i + 1))
		run.finish_combat(1, 0)
		run.state["position"] = ""
		run.state["node"] = _at().state["node"]
		_fight(run)
		run.finish_combat(0, 20)
	check(RiskIt.left(run) == 0 and not RiskIt.can(run), "then no more")
	run.state["floor"] = 2
	check(RiskIt.left(run) == most, "a new floor brings new ones")
	var long = _at("encounter", true, "", "base:adv_nightmare_ashen_road")
	check(RiskIt.limit(long) == 3, "a long road has three")
	completed = true

func test_an_elites_captain_is_settled_first():
	var run = _at("elite")
	run.set_recruiting(true)
	run.finish_combat(0, 20)
	check(not Recruits.offered(run).is_empty() and not RiskIt.can(run), "first loot or loyalty")
	run.leave_recruit()
	check(RiskIt.can(run), "then the loot can be risked")
	completed = true

func test_a_game_closed_in_the_middle_of_it_goes_on():
	var run = _won()
	RiskIt.take(run)
	var back = AdventureRun.new(db, JSON.parse_string(JSON.stringify(run.state)))
	check(back.current_node() != null and back.current_node()["name"] == run.current_node()["name"] and RiskIt.fighting(back), "the battle is still that one")
	check(back.encounter_config()["enemy"]["nexus"] == run.encounter_config()["enemy"]["nexus"], "with the same enemy")
	back.finish_combat(0, 15)
	back = AdventureRun.new(db, JSON.parse_string(JSON.stringify(back.state)))
	back.choose_reward(0)
	check(int(back.state["offer"]["doubled"]) == 2 and back.choose_reward(0), "and the doubled reward is paid after another restart")
	completed = true

func test_items_and_upgrades_double_too():
	for kind in ["item", "champion", "relic", "power", "upgrade"]:
		var run = _at()
		var n = run.current_node().duplicate(true)
		run.finish_combat(0, 20)
		run._grant({"choose": kind, "count": 3})
		if run.state["status"] != "reward":
			continue
		RiskIt.attach(run, n, {"choose": kind})
		var was = run.state["offer"].duplicate(true)
		check(RiskIt.take(run), "%s at stake" % kind)
		run.finish_combat(0, 20)
		check(run.state["offer"]["options"] == was["options"] and run.choose_reward(0), "%s: taken once" % kind)
		check(run.state["offer"].get("kind", "") == kind and int(run.state["offer"]["doubled"]) == 2 and run.choose_reward(0), "%s: taken twice" % kind)
	completed = true

# ---------- on screen ----------
func _ui():
	var ui = runner.make_adventure_ui()
	if ui.saves.load_run(ui.PROFILE) != null:
		ui.saves.delete_run(ui.PROFILE)
	return ui

func test_the_button_the_page_and_the_battle():
	var ui = _ui()
	check(not ui.risk_on(), "off outside the real game")
	ui.risk_live = true
	check(ui.risk_on(), "on in the real game")
	ui.start_adventure(ADV, CHAMP, 42)
	check(RiskIt.on(ui.run.state), "a new run asks for it")
	ui.profile["settings"]["risk_battles"] = false
	check(not ui.risk_on(), "the setting turns it off")
	ui.profile["settings"].erase("risk_battles")
	ui.run = _at("encounter", true, "", ADV, ui.db)
	ui.run.finish_combat(0, 20)
	ui.run.state["nexus"] = 20
	ui.show_run()
	var b = ui.screen_root.find_child("RiskIt", true, false)
	check(b != null, "the reward page has the button")
	b.pressed.emit()
	var page = ui.screen_root
	check(page.find_child("FoeSide", true, false) != null and page.find_child("StakeSide", true, false) != null, "it opens the page with both sides")
	check(not page.find_children("EnemyPower*", "", true, false).is_empty(), "the foe's powers are named before you say yes")
	check(ui.run.state["status"] == "reward", "nothing is at stake yet")
	page.find_child("RiskKeep", true, false).pressed.emit()
	check(ui.screen_root.find_child("RewardSelect", true, false) != null and ui.run.state["status"] == "reward" and RiskIt.can(ui.run), "KEEP MY REWARD goes back to it")
	ui.adventure_ui.risking = true
	ui.show_run()
	ui.screen_root.find_children("RiskFight", "", true, false)[-1].pressed.emit()   # (the page before it goes a frame later)
	check(ui.screen == "combat" and RiskIt.fighting(ui.run) and ui.run.state["combat"].get("last_stand", false) == false, "FIGHT FOR IT starts the battle")
	if ui.game.phase == "mulligan":
		ui._on_confirm_mulligan()
	check(ui.screen_root.find_child("RiskChip", true, false) != null or ui.screen_root.find_child("RulesPill", true, false) != null, "the battle says what is at stake")
	ui.game.winner = 1 - ui.ME
	ui.game.phase = "over"
	ui._refresh()
	check(ui.result_banner != null and ui.result_banner.line == RiskUI.result_line(false), "a lost one says the adventure goes on")
	check(ui._primary()[0] == "CONTINUE", "and so does its button")
	ui._on_battle_done()
	check(ui.run.state["status"] == "map" and int(ui.run.state["nexus"]) == 10, "and it does")
	ui.saves.delete_run(ui.PROFILE)
	ui.free()
	completed = true

func test_the_doubled_reward_says_so():
	var ui = _ui()
	ui.run = _at("encounter", true, "", ADV, ui.db)
	ui.run.finish_combat(0, 20)
	RiskIt.take(ui.run)
	check(RunBar.steps_of(ui.adventure_ui).any(func(s): return s["here"]), "the run bar still knows where you stand")
	ui.run.finish_combat(0, 20)
	ui.show_run()
	check(ui.screen_root.find_child("RewardTitle", true, false).text.begins_with("DOUBLED: 1 OF 2"), "the first of two")
	check(ui.screen_root.find_child("RiskIt", true, false) == null, "with no second risk")
	ui.saves.delete_run(ui.PROFILE)
	ui.free()
	completed = true

func test_the_words():
	var run = _won()
	var offer = run.state["offer"]
	offer["gold_won"] = 12
	run.state["gold"] = 40
	run.state["nexus"] = 21
	check(RiskUI.win_lines(offer).any(func(l): return l.contains("12 gold")) and RiskUI.lose_lines(run, offer).any(func(l): return l.contains("from 21 to 11")), "the page names the gold and the Nexus health at stake")
	for o in offer["options"]:
		var p = RiskUI.prize(db, offer["kind"], o)
		check(p[0] != "" and p[1] != "", "every choice at stake has a name and a picture")
	completed = true
