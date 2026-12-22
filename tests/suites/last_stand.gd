extends "res://tests/suite.gd"
# The last stand (src/engine/last_stand.gd): once an adventure the blow that would beat you gives you one final round
# instead. What sets it off, what the final round brings, how it ends, who gets one, how a run keeps it, the AI, the look.
const LastStand = preload("res://src/engine/last_stand.gd")
const LastStandUI = preload("res://src/ui/last_stand_ui.gd")
const Heroics = preload("res://src/engine/heroics.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const BattleFx = preload("res://src/ui/battle_fx.gd")
const RunRecap = preload("res://src/progression/run_recap.gd")
const TableMoments = preload("res://src/ui/table_moments.gd")

# A battle in round 1, your move; your side may make a last stand unless `mine` says otherwise.
func battle(mine = {}, theirs = {}):
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	var cfg = {"rules": Combat.RULES, "player": {"cards": filler, "last_stand": Heroics.data()["last_stand"].duplicate()}, "enemy": {"cards": filler}}
	cfg["player"].merge(mine, true)
	cfg["enemy"].merge(theirs, true)
	var gm = Combat.new(db, 7)
	gm.setup(cfg)
	for p in range(2):
		gm.apply({"type": "mulligan", "player": p, "indices": []})
	gm.priority = 0
	return gm

func fell(gm):   # the blow that would end it
	gm.damage_nexus(0, 999)
	gm._check_winner()
	gm._settle()

func pass_round(gm):
	var n = gm.round_num
	for i in range(20):
		if gm.phase == "over" or gm.round_num != n:
			return
		step(gm)

# Nobody does anything: no blocks, no answers.
func step(gm):
	gm.apply({"type": "block", "player": gm.priority, "blocks": []} if gm.phase == "block" else {"type": "pass", "player": gm.priority})

func test_the_fatal_blow_starts_a_final_round():
	var gm = battle({"ultimate": Heroics.ultimate_for({"playstyle": "aggro", "region": "", "card": "base:veyra"})})
	gm.players[0]["hand"] = []
	gm.players[1]["nexus"] = 30
	fell(gm)
	check(gm.phase == "main" and gm.winner == -1, "the battle goes on")
	check(gm.round_num == 2 and gm.stand_side == 0, "the next round starts at once, as the final one")
	check(gm.players[0]["nexus"] == 1, "the Nexus holds at 1")
	check(gm.priority == 0 and gm.players[0]["attack_token"], "you attack first, though it was the enemy's round")
	check(gm.players[0]["mana"] == 10 and gm.players[0]["spell_mana"] == gm.MAX_SPELL_MANA, "all your mana")
	check(gm.can_ultimate(0), "your Ultimate is ready")
	check(gm.players[0]["hand"].size() == 1 + int(Heroics.data()["last_stand"]["draw"]), "the round's card and the stand's own")
	check(gm.players[0]["persist"].get("last_stand", false), "the run will hear of it")
	gm.damage_nexus(0, 50)
	check(gm.players[0]["nexus"] == 1, "nothing breaks the Nexus now")
	pass_round(gm)
	check(gm.phase == "over" and gm.winner == 1, "the round ends without a win: fallen")
	completed = true

func test_power_and_damage_grow():
	var gm = battle()
	gm.players[0]["stand"]["might"] = 2
	var u = gm.summon(0, "base:recruit")
	var foe = gm.summon(1, "base:recruit")
	var was = gm.power_of(u)
	var foe_was = gm.power_of(foe)
	fell(gm)
	var might = 2
	check(might >= 2 and gm.power_of(u) == was * might, "your allies' Power grows: %d from %d" % [gm.power_of(u), was])
	check(gm.power_of(foe) == foe_was, "the enemy's does not")
	gm.players[1]["nexus"] = 20
	var dealt = gm.players[1]["nexus"]
	gm.Effects.run_list(gm, [{"op": "damage", "amount": 3, "target": "enemy_nexus"}], {"player": 0, "source": u["uid"]})
	check(dealt - gm.players[1]["nexus"] == 3 * might, "damage from effects too: %d" % (dealt - gm.players[1]["nexus"]))
	var own = gm.summon(0, "base:recruit")
	own["health"] = 9
	gm.Effects.run_list(gm, [{"op": "damage", "amount": 3, "target": "self"}], {"player": 0, "source": own["uid"]})
	check(gm.health_of(own) == 6, "what your cards do to your own side does not grow")
	gm.players[1]["nexus"] = gm.power_of(u)
	gm.players[1]["board"].clear()
	check(gm.apply({"type": "attack", "player": 0, "attackers": [{"attacker": u["uid"]}]}), "attack: %s" % gm.error)
	pass_round(gm)
	check(gm.phase == "over" and gm.winner == 0, "breaking the enemy's Nexus in the final round wins")
	completed = true

func test_your_champion_comes_back():
	for zone in ["dead", "hand", "deck"]:
		var gm = battle({"lead": ["base:veyra"]})
		gm.players[0]["hand"] = []
		gm.players[0]["dead"] = []
		gm.players[0][zone].append("base:veyra")
		if zone == "deck":
			gm.players[0]["deck"].push_front("base:veyra")   # (the round's draws take other cards)
			gm.players[0]["deck"].pop_back()
		fell(gm)
		var there = gm.players[0]["board"].filter(func(u): return gm.db.champion_kind(u["card"]) == gm.db.champion_kind("base:veyra"))
		check(there.size() == 1, "your champion takes the field from the %s" % zone)
	completed = true

func test_every_way_to_lose_counts():
	var gm = battle()
	gm.players[0]["deck"] = []
	gm.players[0]["hand"] = []
	gm.draw_card(0)
	gm._check_winner()
	gm._settle()
	check(gm.stand_side == 0 and gm.phase == "main", "an empty deck")
	gm = battle()
	gm.declare_winner(1, "a special victory")
	gm._settle()
	check(gm.stand_side == 0 and gm.phase == "main", "an enemy's special victory")
	gm = battle()
	gm.damage_nexus(0, 999)
	gm.damage_nexus(1, 999)
	gm._check_winner()
	gm._settle()
	check(gm.phase == "over" and gm.winner == 0, "both Nexuses at once: yours holds, so you win")
	gm = battle()
	fell(gm)
	gm.declare_winner(1, "a special victory")
	check(gm.phase == "over" and gm.winner == 1, "one stand only: a special victory in the final round ends it")
	completed = true

func test_the_fight_plays_out_first():
	var gm = battle()
	gm.players[0]["attack_token"] = false
	gm.players[1]["attack_token"] = true
	var a = gm.summon(1, "base:recruit")
	var b = gm.summon(1, "base:recruit")
	gm.players[0]["nexus"] = 1
	gm.priority = 1
	check(gm.apply({"type": "attack", "player": 1, "attackers": [{"attacker": a["uid"]}, {"attacker": b["uid"]}]}), "the enemy attacks: %s" % gm.error)
	for i in range(6):
		if gm.stand_side != -1 or gm.phase == "over":
			break
		step(gm)
	check(gm.stand_side == 0 and gm.attacks.is_empty() and gm.phase == "main", "the attack ends, then the final round starts")
	check(gm.round_num == 2, "only one round later")
	completed = true

func test_nothing_changes_without_it():
	var gm = battle({"last_stand": {}})
	fell(gm)
	check(gm.phase == "over" and gm.winner == 1 and gm.stand_side == -1, "a battle without one is lost at once")
	check(not gm.players[0]["persist"].has("last_stand"), "and leaves no mark")
	completed = true

func test_copies_and_replays_keep_it():
	var gm = battle()
	fell(gm)
	var c = gm.clone()
	check(c.stand_side == 0 and LastStand.state(c, 0) == "on", "a copy knows the final round")
	pass_round(c)
	check(c.phase == "over" and gm.phase == "main", "and ends alone")
	# the same moves from the same seed end the same way
	var ends = []
	for turn in range(2):
		var g = battle({"nexus": 2}, {"nexus": 40})
		var ais = [AIPlayer.new("aggressive", "easy"), AIPlayer.new("aggressive", "easy")]
		for i in range(600):
			if g.phase == "over":
				break
			g.apply(ais[g.priority].choose(g, g.priority))
		ends.append([g.winner, g.round_num, g.history.size(), g.players[0]["persist"].get("last_stand", false)])
	check(ends[0] == ends[1], "the same battle twice: %s" % str(ends))
	completed = true

func test_the_ai_goes_for_it():
	var gm = battle()
	var u = gm.summon(0, "base:recruit")
	fell(gm)
	gm.players[1]["board"].clear()
	gm.players[1]["hand"] = []
	gm.players[1]["nexus"] = gm.power_of(u)
	var ai = AIPlayer.new("defensive", "normal")
	for i in range(40):
		if gm.phase == "over":
			break
		check(gm.apply(ai.choose(gm, gm.priority)), "a legal move: %s" % gm.error)
	check(gm.winner == 0, "it attacks and wins")
	completed = true

func new_run():
	var run = AdventureRun.new(db)
	run.start("base:adv_ashen_road", "base:champ_veyra", 5)
	for n in run.adventure()["nodes"]:
		if n.get("type", "") == "encounter":
			run.state["node"] = n["id"]
			break
	run.state["status"] = "combat"
	run.state["combat"] = {"seed": 3, "history": [], "rules": Combat.RULES, "last_stand": true}
	return run

func test_a_run_has_one():
	var run = new_run()
	check(run.can_last_stand(), "a fresh run has one")
	check(not run.encounter_config()["player"].get("last_stand", {}).is_empty(), "the battle gets it")
	run.state["combat"].erase("last_stand")
	check(not run.encounter_config()["player"].has("last_stand"), "a battle saved without it has none")
	run.state["revives"] = 1
	run.state["max_nexus"] = 30
	run.state["nexus"] = 20
	run.finish_combat(1, 1, {"counters": {}, "uses": {}, "last_stand": true})
	check(run.state["status"] == "defeated" and not run.state["last_stand"]["won"], "a fallen stand is a lost battle, and a revive still works")
	check(not run.state.get("story", []).any(func(n): return n["k"] == "last_stand"), "a fallen stand is no scene of its own")
	check(not run.state["persist"].has("last_stand"), "the mark is read once")
	check(run.use_revive() and not run.can_last_stand(), "the retry has none")
	run.finish_combat(0, 9, {"counters": {}, "uses": {}})
	check(not run.state["last_stand"]["won"], "a later win changes nothing about it")
	completed = true

func test_a_won_stand_mends_the_nexus():
	var run = new_run()
	run.state["max_nexus"] = 30
	run.state["nexus"] = 1
	run.finish_combat(0, 1, {"counters": {}, "uses": {}, "last_stand": true})
	check(run.state["last_stand"]["won"] and run.state["nexus"] >= 15, "you go on with at least half your Nexus: %d" % run.state["nexus"])
	check(run.state["story"].any(func(n): return n["k"] == "last_stand"), "the end page's story has the last stand")
	check(int(run.state["stats"].get("flawless", 0)) == 0, "it is not flawless")
	run.state["recap"] = {"battles": [{"name": "A", "won": true, "rounds": 4, "dealt": 20, "best_hit": 5}]}
	check(RunRecap.highlights(run.state).any(func(h): return h["title"] == "LAST STAND"), "the run's story tells it")
	completed = true

func test_the_guided_adventure_has_none():
	var run = new_run()
	run.state["guided"] = {}
	check(not run.can_last_stand(), "no last stand while learning")
	completed = true

func test_the_setting():
	var ui = make_ui(3)
	check(not ui.last_stand_on(), "tests and tools play without it")
	ui.last_stand_live = true
	check(ui.last_stand_on(), "on by default in the real game")
	ui.profile["settings"]["last_stand"] = false
	check(not ui.last_stand_on(), "the switch turns it off")
	ui.free()
	completed = true

func test_what_the_battle_shows():
	var ui = make_ui(3)
	ui.profile["settings"]["effects"] = "full"
	ui.screenshot_setup("last_stand")
	check(ui.game.stand_side == ui.ME, "the scenario is in the final round")
	var chip = ui.screen_root.find_child("LastStandChip", true, false)
	check(chip != null and "x1.5" in chip.text, "a chip names it")
	check(ui.prompt_label.text.begins_with("Last stand"), "the prompt says what is at stake: %s" % ui.prompt_label.text)
	check(ui.danger_edges != null and ui.danger_edges.tint == LastStandUI.EMBER, "the edges burn gold")
	check(ui.music_request()["key"].begins_with("stand:"), "the boss's music plays")
	ui.game.players[ui.ME]["board"].clear()
	ui.game.players[ui.ME]["hand"].clear()
	ui.game.players[ui.ME]["ult"]["used"] = true
	ui.profile["settings"]["auto_pass"] = true
	check(not ui._auto_pass_due(), "Auto pass never ends it for you")
	var before = BattleFx.snapshot(ui.game)
	ui.free()
	var gm = battle()
	before = BattleFx.snapshot(gm)
	var seen = gm.fx.size()
	fell(gm)
	var plan = BattleFx.plan(before, BattleFx.snapshot(gm), gm.fx.slice(seen), "full")
	var names = plan.map(func(s): return s["anim"])
	check(names.has("stand_holds") and names.has("last_stand") and not names.has("round"), "its banner takes the round's place: %s" % str(names))
	pass_round(gm)
	check("last stand fell" in TableMoments.result_of(gm, 0)["line"], "the result says it fell")
	completed = true

# Through the game itself: the battle freezes it, a fallen stand reaches the defeat page, and the retry has none.
func test_a_lost_run_battle_from_start_to_defeat_page():
	var ui = make_ui(3)
	ui.last_stand_live = true
	ui.profile["settings"]["enemy_pace"] = "instant"
	ui.start_adventure("base:adv_ashen_road", "base:champ_veyra", 81)
	var run = ui.run
	for n in run.adventure()["nodes"]:
		if n.get("type", "") == "encounter":
			run.state["node"] = n["id"]
			break
	run.state["status"] = "combat"
	run.state["revives"] = 1
	run.state["combat"] = {"seed": 3, "history": [], "rules": Combat.RULES}
	ui.start_run_battle()
	check(run.state["combat"]["last_stand"] and LastStand.state(ui.game, ui.ME) == "ready", "the battle keeps a last stand")
	for p in range(2):
		ui.game.apply({"type": "mulligan", "player": p, "indices": []})
	fell(ui.game)
	check(ui.game.stand_side == ui.ME, "it begins")
	ui.game.declare_winner(ui.FOE, "the last stand has fallen")
	ui._on_battle_done()
	check(run.state["status"] == "defeated", "the battle is lost: %s" % run.state["status"])
	ui.show_run()
	var told = ui.screen_root.find_children("*", "Label", true, false).any(func(l): return "last stand fell" in l.text)
	check(told, "the defeat page says so")
	run.use_revive()
	ui.start_run_battle()
	check(not run.state["combat"]["last_stand"] and LastStand.state(ui.game, ui.ME) == "", "the retry has none")
	ui.free()
	completed = true
