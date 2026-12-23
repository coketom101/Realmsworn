extends "res://tests/suite.gd"
# Wild monsters (2026-12-22): the battle rules (src/engine/monster.gd), the enemy AI's hunt (src/ai/ai_monster.gd),
# which stops have one (src/adventure/monsters.gd) and the screens (src/ui/monster_ui.gd).
const AIMonster = preload("res://src/ai/ai_monster.gd")
const Monster = preload("res://src/engine/monster.gd")
const Monsters = preload("res://src/adventure/monsters.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const Portents = preload("res://src/adventure/portents.gd")
const LivingGround = preload("res://src/adventure/living_ground.gd")
const MonsterUI = preload("res://src/ui/monster_ui.gd")
const BattleFx = preload("res://src/ui/battle_fx.gd")
const BoardHistory = preload("res://src/ui/board_history.gd")
const UndoGuard = preload("res://src/ui/undo_guard.gd")
const RunStory = preload("res://src/progression/run_story.gd")
const Foes = preload("res://src/adventure/foes.gd")

# A battle with 20-health Nexuses in round 1 and a monster on its way.
func beast_game(changes = {}, seed_value = 7):
	var g = Combat.new(db, seed_value)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	var cfg = Monsters.config("golem")
	cfg.merge(changes, true)
	g.setup({"rules": Combat.RULES, "player": {"cards": filler, "nexus": 40}, "enemy": {"cards": filler, "nexus": 40}, "monster": cfg})
	for p in range(2):
		g.apply({"type": "mulligan", "player": p, "indices": []})
		g.players[p]["hand"] = []
	return g

func next_round(g):
	var n = g.round_num
	var guard = 0
	while g.round_num == n and g.phase != "over" and guard < 20:
		guard += 1
		g.apply({"type": "pass", "player": g.priority})
	for pl in g.players:
		pl["hand"] = []

func kinds(g) -> Array:
	return g.fx.map(func(e): return str(e["t"]))

func test_it_arrives_and_bites_both():
	var g = beast_game()
	check(g.monster["state"] == "coming" and not Monster.here(g), "announced before it comes")
	check(int(g.monster["max"]) == 14 and int(g.monster["hit"]) == 3 and int(g.monster["rage"]) == 2, "its numbers follow the Nexuses: %s" % str(g.monster))
	check(not g.apply({"type": "hunt", "player": 0, "on": true}), "nothing to hunt yet")
	next_round(g)
	check(Monster.here(g) and kinds(g).has("monster_come"), "it joins at Round 2")
	check(g.players[0]["nexus"] == 40 and g.players[1]["nexus"] == 40, "and only looks around at first")
	next_round(g)
	check(g.players[0]["nexus"] == 37 and g.players[1]["nexus"] == 37, "Slam: both Nexuses: %d %d" % [g.players[0]["nexus"], g.players[1]["nexus"]])
	check(Monster.next_move(g.monster) == "maul", "the next attack is known")
	var a = runner.put(g, 0, "base:recruit")
	a["health"] = 9
	next_round(g)
	check(int(a["damage"]) == 3 and g.players[1]["nexus"] == 34, "Maul: your strongest unit, and a Nexus with nobody in front of it")
	completed = true

func test_every_move():
	for move in Monster.MOVES:
		var g = beast_game({"moves": [move]})
		next_round(g)
		var big = runner.put(g, 0, "base:recruit")
		big["power"] = 6
		big["health"] = 12
		var small = runner.put(g, 0, "base:recruit")
		small["power"] = 1
		small["health"] = 12
		var nexus = g.players[0]["nexus"]
		g.monster["hp"] = 4
		g.fx.clear()
		next_round(g)
		var got = [int(big["damage"]), int(small["damage"]), nexus - g.players[0]["nexus"]]
		var want = {"maul": [3, 0, 0], "sweep": [2, 2, 0], "slam": [0, 0, 3], "chill": [2, 0, 0], "daze": [0, 0, 0], "gulp": [0, 6, 0]}[move]
		check(got == want, "%s: %s" % [move, str(got)])
		check(big["frozen"] == (move == "chill") and big["stunned"] == (move == "daze"), move + ": the status")
		check(int(g.monster["hp"]) == (10 if move == "gulp" else 4), move + ": it heals what it swallowed")
		check(Monster.says(move, 3) != "", move + " has words")
	completed = true

func test_hunting_takes_the_hits():
	var g = beast_game()
	next_round(g)
	g.players[0]["attack_token"] = true
	g.priority = 0
	var a = runner.put(g, 0, "base:recruit")
	a["power"] = 5
	check(g.apply({"type": "hunt", "player": 0, "on": true}) and Monster.hunting(g, 0), "hunting is a free action")
	check(not g.apply({"type": "hunt", "player": 0, "on": true}), "once is enough")
	check(g.priority == 0, "and it keeps your turn")
	check(not g.legal_actions(0).any(func(x): return x["type"] == "hunt"), "never listed: auto pass and random walkers read that list")
	runner.fight(g, a)
	check(int(g.monster["hp"]) == 9 and g.players[1]["nexus"] == 40, "the strike lands on the monster: %d" % int(g.monster["hp"]))
	check(g.monster["hurt"] == [5, 0] and Monster.angry_with(g.monster) == 0, "and it knows who did it")
	check(Monster.bite(g.monster, 0) == 5 and Monster.bite(g.monster, 1) == 3, "you take the angrier hit")
	next_round(g)
	check(g.players[0]["nexus"] == 35 and g.players[1]["nexus"] == 37, "Slam with a grudge: %d %d" % [g.players[0]["nexus"], g.players[1]["nexus"]])
	check(Monster.angry_with(g.monster) == -1, "then it calms down")
	completed = true

func test_last_hit_takes_the_power():
	var g = beast_game()
	next_round(g)
	g.apply({"type": "hunt", "player": 1, "on": true})
	g.apply({"type": "hunt", "player": 0, "on": true})
	g.damage_nexus(0, 10, true, 1)
	check(g.players[0]["nexus"] == 40 and int(g.monster["hp"]) == 4, "the enemy can hunt it too")
	var ally = runner.put(g, 0, "base:recruit")
	var power = int(ally["power"])
	var dealt = g.damage_nexus(1, 7, true, 0)
	g._resolve_events()
	check(dealt == 7 and g.players[1]["nexus"] == 37, "what is left over goes on to the Nexus")
	check(g.monster["state"] == "slain" and int(g.monster["by"]) == 0, "you landed the last hit")
	check(g.players[0]["powers"].has("base:monster_golem") and not g.players[1]["powers"].has("base:monster_golem"), "its power is yours")
	check(int(ally["power"]) == power + 1, "and works at once")
	check(int(g.players[0]["persist"]["counters"].get("gold_won", 0)) == 15 and int(g.players[0]["counters"].get("monsters_slain", 0)) == 1, "paid for a win")
	check(g.damage_nexus(1, 3, true, 0) == 3 and g.players[1]["nexus"] == 34, "hits land on the Nexus again")
	next_round(g)
	check(int(ally["power"]) == power + 2 and not kinds(g).has("monster_act"), "the power stays, the monster doesn't")
	completed = true

func test_own_hits_never_hunt():
	var g = beast_game()
	next_round(g)
	g.apply({"type": "hunt", "player": 0, "on": true})
	g.damage_nexus(0, 4)
	g.damage_nexus(1, 4)
	check(g.players[0]["nexus"] == 36 and g.players[1]["nexus"] == 36 and int(g.monster["hp"]) == 14, "damage nobody aimed at it goes where it was going")
	completed = true

func test_it_never_ends_a_battle():
	var g = beast_game({"moves": ["slam"]})
	next_round(g)
	g.players[0]["nexus"] = 2
	g.players[1]["nexus"] = 1
	next_round(g)
	check(g.players[0]["nexus"] == 1 and g.players[1]["nexus"] == 1 and g.phase != "over", "both hang on at 1")
	completed = true

func test_copies_and_replays():
	var g = beast_game()
	next_round(g)
	g.apply({"type": "hunt", "player": 0, "on": true})
	var c = g.clone()
	c.damage_nexus(1, 99, true, 0)
	check(int(g.monster["hp"]) == 14 and Monster.here(g), "a look-ahead never touches the real monster")
	var plain = make_game()
	check(plain.monster.is_empty() and plain.damage_nexus(1, 2, true, 0) == 2, "a battle without one is as before")
	var again = beast_game()
	for act in g.history.filter(func(h): return h["type"] != "mulligan"):
		check(again.apply(act), "replays: %s" % str(act))
	check(again.monster == g.monster, "the same battle again")
	completed = true

func test_the_enemy_hunts():
	var g = beast_game()
	next_round(g)
	var ai = AIPlayer.new("midrange", "normal")
	g.priority = 1
	var u = runner.put(g, 1, "base:recruit")
	u["power"] = 6
	var act = ai.choose(g, 1)
	check(act["type"] == "hunt" and act["on"], "it goes for the monster: %s" % str(act))
	g.apply(act)
	check(ai.choose(g, 1)["type"] != "hunt", "then it plays on")
	g.players[0]["nexus"] = 5
	act = ai.choose(g, 1)
	check(act["type"] == "hunt" and not act["on"], "a Nexus this low comes first: %s" % str(act))
	g.players[0]["nexus"] = 40
	var mine = runner.put(g, 0, "base:recruit")
	mine["power"] = 20
	var second = runner.put(g, 0, "base:recruit")
	second["power"] = 20
	g.players[1]["attack_token"] = false
	check(AIMonster.value(AIPlayer, g, 1) < 0.0, "a monster within your reach worries it")
	act = ai.choose(g, 1)
	check(act["type"] == "hunt" and not act["on"], "it doesn't soften it up for you: %s" % str(act))
	completed = true

func test_whole_battles():
	# Every monster in a whole battle between two AIs: no error, and most of them fall to somebody.
	var slain = 0
	for i in range(Monsters.all().size()):
		var id = str(Monsters.all()[i]["id"])
		var g = Combat.new(db, 40 + i)
		g.setup({"rules": Combat.RULES, "player": {"deck": "base:deck_ysolde" if db.decks.has("base:deck_ysolde") else db.decks.keys()[0], "nexus": 30},
			"enemy": {"deck": db.decks.keys()[1], "nexus": 30}, "monster": Monsters.config(id)})
		var ais = [AIPlayer.new("midrange", "easy"), AIPlayer.new("midrange", "easy")]
		var guard = 0
		while g.phase != "over" and guard < 600:
			guard += 1
			var p = g.priority
			if g.phase == "mulligan":
				p = 0 if not g.players[0]["mulligan_done"] else 1
			elif not g.choices.is_empty():
				p = g.choices[0]["player"]
			if not g.apply(ais[p].choose(g, p)):
				g.apply({"type": "pass", "player": p})
		check(g.error == "", "%s: %s" % [id, g.error])
		if g.monster["state"] == "slain":
			slain += 1
	check(slain >= 4, "monsters get slain: %d of %d" % [slain, Monsters.all().size()])
	completed = true

func _run(seed_value, on = true, adv = "base:adv_ashen_road"):
	var run = AdventureRun.new(db)
	run.start(adv, "base:champ_veyra", seed_value)
	run.set_portents(true)
	run.set_living_ground(true)
	run.set_wild_monsters(on)
	return run

func test_which_stops():
	var battles = 0
	var found = 0
	var seen = {}
	for s in range(1, 41):
		var run = _run(s)
		var adv = run.adventure()
		for n in adv["nodes"].filter(func(x): return x["type"] in ["encounter", "elite", "boss"]):
			battles += 1
			var id = run.monster_for(n)
			check(id == run.monster_for(n), "the roll is the same every time")
			if id == "":
				continue
			found += 1
			seen[id] = true
			check(n["type"] != "boss" and Portents.for_stop(run, n) == "" and LivingGround.for_stop(run, n) == "", "only where nothing else is going on")
			check(not Foes.opening_stops(adv, adv["nodes"]).has(n["id"]), "never the first battle")
	var share = 100.0 * found / battles
	var missions = 0
	for s in range(1, 21):
		var run = _run(s)
		run.state["missions"] = true
		for n in run.adventure()["nodes"].filter(func(x): return x["type"] in ["encounter", "elite"]):
			if not run.mission_for(n).is_empty():
				missions += 1
				check(run.monster_for(n) == "", "a battle with a mission has none")
	check(missions > 5, "there were missions to look at: %d" % missions)
	check(share > 7.0 and share < 20.0, "about one battle stop in eight: %.1f%% of %d" % [share, battles])
	check(seen.size() >= 4, "different ones: %s" % str(seen.keys()))
	var off = _run(3, false)
	check(off.adventure()["nodes"].all(func(n): return off.monster_for(n) == ""), "a run without them has none")
	completed = true

func test_named_and_forbidden():
	var run = _run(5)
	var n = {"id": "x", "type": "encounter", "enemy": {"monster": "kraken"}}
	check(run.monster_for(n) == "kraken", "a stop can name its own")
	run.state["missions"] = true
	for i in range(12):
		check(run.mission_for({"id": "m%d" % i, "type": "encounter", "enemy": {"monster": "kraken", "cards": {"base:recruit": 30}}}).is_empty(), "and then has no mission")
	run.state.erase("missions")
	n["enemy"]["monster"] = "none"
	check(run.monster_for(n) == "", "or refuse one")
	n["enemy"]["monster"] = "nobody"
	check(run.monster_for(n) == "", "an unknown name is none")
	Monsters.chance = 100
	var plain = 0
	for i in range(12):
		var stop = {"id": "s%d" % i, "type": "encounter", "enemy": {"portent": "none", "battlefield": "none"}}
		if run.monster_for(stop) != "":
			plain += 1
		for mark in [["grudge", {}], ["hunter", true], ["rival", true], ["secret", {}]]:
			var other = stop.duplicate(true)
			other[mark[0]] = mark[1]
			check(run.monster_for(other) == "", "%s stops have none" % mark[0])
		var boss = stop.duplicate(true)
		boss["type"] = "boss"
		check(run.monster_for(boss) == "", "bosses have none")
	check(plain == 12, "every free stop rolls one at 100 percent: %d" % plain)
	run.state["intro_wins"] = 0
	check(run.monster_for({"id": "s1", "type": "encounter", "enemy": {"portent": "none", "battlefield": "none"}}) == "", "a new player's first roads stay simple")
	Monsters.chance = -1
	completed = true

func test_regions_powers_and_cards():
	var words = {}
	for m in Monsters.all():
		var here = str(m["card"]).begins_with("base:")   # the tests load the base game only: other packs' cards are checked in tests/test_monsters.py
		check(db.powers.has(m["power"]) and (not here or db.cards.has(m["card"])), "%s has its power and its picture" % m["id"])
		var pw = db.powers[m["power"]]
		check(int(pw.get("weight", 1)) == 0 and not pw.get("universal", false), "never offered: " + str(pw["id"]))
		check(m["moves"].all(func(k): return Monster.MOVES.has(k)) and m["moves"].size() >= 2, "it varies its attacks: " + str(m["id"]))
		check(not words.has(pw["text"]), "a power of its own: " + str(pw["text"]))
		words[pw["text"]] = true
	for region in ["Crimson Reach", "Iron Dominion", "Frostmere", "Gearhaven", "Cinderholt", "Hollowfen", "Saltspire", "Starweald", "Thornwild"]:
		check(Monsters.all().any(func(m): return m["regions"].has(region)), region + " has a monster of its own")
	check(Monsters.config("kraken")["moves"] == ["daze", "slam"] and Monsters.config("nobody").is_empty(), "a battle carries its numbers")
	completed = true

func test_battle_config():
	var run = _run(5)
	var nodes = run.adventure()["nodes"].duplicate(true)
	for n in nodes:
		if n["type"] == "encounter":
			n["enemy"]["monster"] = "golem"
	run.state["map_nodes"] = nodes
	var stop = nodes.filter(func(n): return n["type"] == "encounter")[0]
	run.state["node"] = stop["id"]
	run.state["status"] = "combat"
	var cfg = run.encounter_config()
	check(cfg.get("monster", {}).get("id", "") == "golem" and int(cfg["monster"]["share"]) == int(Monsters.numbers()["share"]), "the battle brings it: %s" % str(cfg.get("monster")))
	run.set_wild_monsters(false)
	check(not run.encounter_config().has("monster"), "or not")
	completed = true

# ---------- the screens ----------
# A battle on screen with a monster between the two sides.
func _table(state = "here"):
	var ui = make_ui(5)
	var g = ui.game
	g.phase = "main"
	g.priority = 0
	g.stack.clear()
	Monster.setup(g, Monsters.config("golem"))
	g.monster["state"] = state
	return ui

func test_setting_and_main():
	var ui = make_ui(3)
	ui.monsters_live = true
	check(ui.monsters_on(), "on by default in the real game")
	ui.profile["settings"]["wild_monsters"] = false
	check(not ui.monsters_on(), "the setting turns it off")
	ui.profile["settings"].erase("wild_monsters")
	ui.monsters_live = null
	check(not ui.monsters_on(), "tests and tools have none unless they ask")
	completed = true

func test_a_press_hunts():
	var ui = _table()
	ui.profile.erase("monster_hunted")
	ui._refresh()
	var plate = ui.monster_widget
	check(is_instance_valid(plate) and plate.state == "here", "the monster stands on the table")
	check(MonsterUI.hint(ui) != "", "the prompt explains it once")
	MonsterUI.Kit.press(ui)
	check(ui.game.monster["hunters"] == [true, false], "a press starts your hunt")
	check(MonsterUI.hint(ui) == "", "and the prompt is done")
	check(ui.monster_widget != plate and "You are hunting it" in ui.monster_widget.tooltip_text, "the table shows it")
	MonsterUI.Kit.press(ui)
	check(ui.game.monster["hunters"] == [false, false], "another press stops it")
	ui.watching = true
	MonsterUI.Kit.press(ui)
	check(ui.game.monster["hunters"] == [false, false], "a replay can't be changed")
	completed = true

func test_no_press_before_it_comes_and_no_plate_without_one():
	var ui = _table("coming")
	ui._refresh()
	check(is_instance_valid(ui.monster_widget), "it is announced")
	MonsterUI.Kit.press(ui)
	check(ui.game.monster["hunters"] == [false, false], "but can't be hunted yet")
	ui.game.monster = {}
	ui._refresh()
	check(ui.monster_widget == null and MonsterUI.lane_room(ui) == 0.0, "a plain battle has none of it")
	completed = true

func test_it_leaves_the_table_after_its_fall():
	var ui = _table()
	ui._refresh()
	check(MonsterUI.lane_room(ui) > 0.0, "the fights keep clear of it")
	ui.game.monster["state"] = "slain"
	ui.game.monster["by"] = 0
	ui._refresh()
	check(is_instance_valid(ui.monster_widget), "the redraw that shows it fall still has it")
	ui._refresh()
	check(ui.monster_widget == null, "the next one doesn't")
	var row = HBoxContainer.new()
	var chip = ui._screen_part()._monster_chip(row)
	check(chip.text.begins_with("YOU TOOK: "), "the bar says who has its power")
	row.free()
	completed = true

func test_the_preview_counts_what_it_loses():
	var ui = _table()
	var g = ui.game
	for p in [0, 1]:
		g.players[p]["board"].clear()
	g.players[0]["attack_token"] = true
	var u = runner.put(g, 0, "base:troll")
	g.monster["hunters"][0] = true
	g.monster["hp"] = 50
	ui.attack_group = {u["uid"]: -1}
	ui._refresh()
	check(int(ui.preview.get("monster", 0)) == g.power_of(u) and int(ui.preview["nexus"][1]) == 0, "an open attack hits the monster, not the Nexus: %s" % str(ui.preview))
	check(ui.monster_widget.loses == g.power_of(u), "and its health bar shows it")
	completed = true

# The animations: blows at the monster fly to it, its own leave after it rears up, its fall comes last.
func test_the_moments():
	var before = {"units": {4: {"card": "base:troll", "health": 5, "power": 3, "side": 0}}, "nexus": [20, 20], "round": 2}
	var after = {"units": {4: {"card": "base:troll", "health": 3, "power": 3, "side": 0}}, "nexus": [20, 18], "round": 3}
	var act = [{"t": "monster_act", "move": "maul", "angry": 0, "bites": [2, 1]}, {"t": "monster_bite", "uid": 4, "amount": 2}, {"t": "monster_bite", "nexus": 1, "amount": 2}]
	var plan = BattleFx.plan(before, after, act, "full")
	var bolts = plan.filter(func(s): return s["anim"] == "zap" and s.has("monster"))
	var rush = plan.filter(func(s): return s["anim"] == "monster_act")
	check(rush.size() == 1 and bolts.size() == 2 and float(bolts[0]["at"]) > float(rush[0]["at"]), "it rears up, then bites each side")
	var hit = plan.filter(func(s): return s["anim"] == "hit" and s["uid"] == 4)
	check(hit.size() == 1 and float(hit[0]["at"]) >= float(bolts[0]["at"]) + float(bolts[0]["flight"]) - 0.01, "the wound shows when the bolt lands")
	check(BattleFx.plan(before, after, act, "reduced").all(func(s): return s["anim"] != "zap"), "no bolts with reduced effects")
	var fall = [{"t": "monster_hit", "p": 0, "amount": 3, "left": 0, "max": 9, "name": "Number Nine"}, {"t": "monster_slain", "p": 0, "name": "Number Nine", "power": "base:monster_golem"},
		{"t": "strike", "src": 4, "nexus": 1, "amount": 0, "nx": 20}]
	plan = BattleFx.plan(before, before, fall, "full")
	var lunge = plan.filter(func(s): return s["anim"] == "lunge")
	check(lunge.size() == 1 and lunge[0].get("at_monster", false), "the strike goes for the monster")
	var hits = plan.filter(func(s): return s["anim"] == "monster_hit")
	var ends = plan.filter(func(s): return s["anim"] == "monster_slain")
	check(hits.size() == 1 and ends.size() == 1 and float(ends[0]["at"]) > float(hits[0]["at"]) and float(hits[0]["at"]) > float(lunge[0]["at"]), "blow, wound, fall")
	check(BattleFx.plan(before, before, [{"t": "monster_come", "name": "Number Nine", "hp": 9}], "full").any(func(s): return s["anim"] == "monster_come"), "its arrival is shown")
	completed = true

func test_history_story_and_take_back():
	var ev = [{"t": "monster_come", "name": "Number Nine", "hp": 9}, {"t": "monster_act", "move": "slam", "angry": -1, "bites": [2, 2]}, {"t": "monster_bite", "nexus": 0, "amount": 2},
		{"t": "monster_hit", "p": 0, "amount": 9, "left": 0, "max": 9, "name": "Number Nine"}, {"t": "monster_slain", "p": 0, "name": "Number Nine", "power": "base:monster_golem"}]
	var lines = BoardHistory.entries(db, {}, {"round": 3, "units": {}, "nexus": [18, 20]}, ev).map(func(e): return e["text"])
	for word in ["joined the fight", "slam", "your Nexus for 2", "took 9", "took its power"]:
		check(lines.any(func(l): return word in l), "the battle's history says '%s': %s" % [word, str(lines)])
	check(RunStory.KINDS.has("monster"), "a slain monster is a scene of the run's story")
	var ui = _table()
	var g = ui.game
	var move = g.history.size()
	g.apply({"type": "hunt", "player": 0, "on": true})
	g.apply({"type": "hunt", "player": 0, "on": false})
	check(g.history.size() == move + 2, "each switch is a move of its own, so a saved battle replays it")
	completed = true

func test_the_stops_preview():
	var ui = make_ui(6)
	for m in Monsters.all():
		if not db.cards.has(m["card"]):
			continue
		var v = MonsterUI.section(ui, m["id"])
		check(m["name"].to_upper() in v.find_child("MonsterCaption", true, false).text, "%s introduces itself" % m["id"])
		v.free()
	completed = true

# The final round of a last stand (last_stand.gd): the monster holds back, and hits meant for the enemy are not lost on it.
func test_it_holds_back_in_a_last_stand():
	var g = beast_game({"moves": ["maul"]})
	g.players[0]["stand"] = {"state": "ready", "might": 1.5}
	next_round(g)
	var u = runner.put(g, 0, "base:recruit")
	u["health"] = 9
	check(g.apply({"type": "hunt", "player": 0, "on": true}), "you hunt it")
	g.damage_nexus(0, 999)
	g._check_winner()
	g._settle()
	check(g.stand_side == 0 and g.phase == "main", "the final round")
	check(int(u["damage"]) == 0 and int(g.monster["turn"]) == 0, "the monster attacks nobody")
	check(not Monster.hunting(g, 0) and not g.apply({"type": "hunt", "player": 0, "on": true}), "your hits go for the enemy now")
	var hp = int(g.monster["hp"])
	var was = g.players[1]["nexus"]
	g.damage_nexus(1, 5, true, 0)
	check(int(g.monster["hp"]) == hp and g.players[1]["nexus"] < was, "the enemy Nexus takes them")
	completed = true
