extends "res://tests/suite.gd"
# Battles with a mission (src/adventure/missions.gd rolls them, src/engine/mission.gd plays them, src/ai/ai_mission.gd
# is what the AI makes of them).
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const Missions = preload("res://src/adventure/missions.gd")
const Mission = preload("res://src/engine/mission.gd")
const AiMission = preload("res://src/ai/ai_mission.gd")
const RunCode = preload("res://src/adventure/run_code.gd")
const RunStory = preload("res://src/progression/run_story.gd")
const LastStand = preload("res://src/engine/last_stand.gd")
const Heroics = preload("res://src/engine/heroics.gd")
const ADV = "base:adv_ashen_road"

func _run(seed_value, on = true):
	var run = AdventureRun.new(db)
	run.start(ADV, "base:champ_veyra", seed_value)
	run.set_missions(on)
	return run

func _battles(run) -> Array:
	return run.adventure()["nodes"].filter(func(n): return n["type"] in ["encounter", "elite", "boss"])

# A plain board with a mission: both sides hold decks of plain units.
func _game(m: Dictionary, nexus = 30):
	var c = Combat.new(db, 7)
	var deck = []
	for i in range(30):
		deck.append("base:recruit")
	c.setup({"rules": Combat.RULES, "mission": m, "player": {"cards": deck, "nexus": 20}, "enemy": {"cards": deck.duplicate(), "nexus": nexus}})
	for p in [0, 1]:
		c.apply({"type": "mulligan", "player": p, "indices": []})
	return c

func _to_round(c, n: int):
	var guard = 0
	while c.phase != "over" and c.round_num < n and guard < 200:
		guard += 1
		c.apply({"type": "pass", "player": c.priority})

func test_off_unless_the_run_has_them():
	var run = _run(5, false)
	check(_battles(run).all(func(n): return run.mission_for(n).is_empty()), "a run without missions rolls none")
	var c = _game({})
	check(c.mission.is_empty() and Mission.last_round(c) == 0, "a battle without one has none")
	completed = true

func test_some_battles_and_elites_roll_one_and_it_never_changes():
	var battles = 0
	var rolled = {}
	for s in range(1, 25):
		var run = _run(s)
		run.set_portents(true)
		var adv = run.adventure()
		var first = Missions.Foes.opening_stops(adv, adv["nodes"])
		for n in _battles(run):
			var m = run.mission_for(n)
			check(JSON.stringify(m) == JSON.stringify(run.mission_for(n)), "the same stop always has the same mission")
			if n["type"] == "boss" or first.has(n["id"]) or n.has("secret"):
				check(m.is_empty(), "no mission at a boss, a first battle or a secret stop")
				continue
			battles += 1
			if m.is_empty():
				continue
			rolled[m["kind"]] = int(rolled.get(m["kind"], 0)) + 1
			check(run.portent_for(n) == "", "a stop with a mission has no portent")
			check(not "{" in m["short"] and not "{" in m["text"].replace("{big}", ""), "every word is filled in: %s" % m["text"])
	var total = 0
	for k in rolled:
		total += rolled[k]
	var share = float(total) / battles
	check(share > 0.1 and share < 0.32, "about one in five (%d of %d)" % [total, battles])
	check(rolled.size() == 4, "all four missions turn up: %s" % str(rolled))
	var guided = _run(3)
	guided.state["guided"] = {}
	check(_battles(guided).all(func(n): return guided.mission_for(n).is_empty()), "guided runs have none")
	completed = true

func test_a_stop_can_name_its_mission():
	var run = _run(2)
	var nodes = run.adventure()["nodes"].duplicate(true)
	run.state["map_nodes"] = nodes
	var n = _battles(run)[0]
	n["enemy"]["mission"] = "none"
	check(run.mission_for(n).is_empty(), "none")
	n["enemy"]["mission"] = "hold"
	check(run.mission_for(n)["kind"] == "hold", "by kind")
	n["enemy"]["mission"] = {"kind": "gate", "goal": 3}
	var m = run.mission_for(n)
	check(m["kind"] == "gate" and int(m["goal"]) == 3 and m["short"].contains("3"), "with its own numbers")
	n["enemy"]["mission"] = "nonsense"
	check(run.mission_for(n).is_empty(), "an unknown kind is no mission")
	completed = true

func test_the_battle_gets_it_with_a_thicker_nexus_and_pays_gold():
	var plain = _run(4, false)
	var run = _run(4)
	for r in [plain, run]:
		r.state["map_nodes"] = r.adventure()["nodes"].duplicate(true)
		r.adventure()["nodes"].filter(func(n): return n["type"] == "encounter")[0]["enemy"]["mission"] = "hold"
	var id = _battles(run)[0]["id"]
	for r in [plain, run]:
		r.state["node"] = id
		r.state["status"] = "combat"
		r.state["combat"] = {"seed": 1, "history": []}
	var a = plain.encounter_config()
	var b = run.encounter_config()
	check(not a.has("mission") and b["mission"]["kind"] == "hold", "only the run with missions gets it")
	check(int(b["enemy"]["nexus"]) > int(a["enemy"]["nexus"]), "the enemy Nexus is thicker (%d, %d)" % [a["enemy"]["nexus"], b["enemy"]["nexus"]])
	var gold = int(run.state["gold"])
	var other = int(plain.state["gold"])
	run.state["combat"]["mission_gold"] = 12
	run.state["combat"]["mission_kind"] = "gate"
	run.finish_combat(0, 15)
	plain.finish_combat(0, 15)
	check(int(run.state["gold"]) - gold == int(plain.state["gold"]) - other + 12, "a mission done pays its gold on top")
	check(int(run.state["stats"]["missions"]) == 1, "and is counted")
	var scene = RunStory.moments(run.state, db).filter(func(m): return m["k"] == "mission")
	check(scene.size() == 1 and scene[0]["text"].contains("gate"), "and gets its scene in the run's story")
	check(Missions.data()["missions"].values().all(func(m): return str(m.get("story", "")) != ""), "each mission has words for it")
	completed = true

func test_hold_the_line():
	var c = _game({"kind": "hold", "goal": 3, "waves": ["base:recruit"], "wave_from": 2, "wave_every": 1})
	check(Mission.last_round(c) == 3, "the last round is known")
	_to_round(c, 2)
	check(c.players[1]["board"].size() == 1, "reinforcements come at Round 2")
	check(c.fx.any(func(e): return e["t"] == "mission" and e["how"] == "wave"), "and are shown")
	_to_round(c, 9)
	check(c.phase == "over" and c.winner == 0 and c.round_num == 3, "won at the end of Round 3 (round %d)" % c.round_num)
	check(c.players[1]["nexus"] == 30, "with the enemy Nexus untouched")
	completed = true

func test_escort_the_caravan():
	var c = _game({"kind": "escort", "goal": 5, "health_percent": 50, "health_min": 4})
	check(c.mission["hp"] == 10, "half of your Nexus")
	c.damage_nexus(0, 4, false)
	check(c.players[0]["nexus"] == 20 and c.mission["hp"] == 6, "a strike hits the caravan")
	c.damage_nexus(0, 2, true)
	check(c.players[0]["nexus"] == 18 and c.mission["hp"] == 6, "a spell still hits your Nexus")
	_to_round(c, 2)
	check(c.mission["count"] == 1, "one step a round")
	c.summon(0, "base:recruit")
	_to_round(c, 3)
	check(c.mission["count"] == 3, "two with more units")
	var lost = c.clone()
	lost.damage_nexus(0, 9, false)
	check(lost.mission["state"] == "lost" and lost.phase != "over", "a fallen caravan loses the mission, not the battle")
	check(c.mission["state"] == "open", "a copy's mission is its own")
	lost.damage_nexus(0, 3, false)
	check(lost.players[0]["nexus"] == 15, "and strikes reach your Nexus again")
	_to_round(lost, 6)
	check(lost.phase != "over", "no win by the road any more")
	_to_round(c, 9)
	check(c.winner == 0 and c.round_num == 3, "the caravan arrives")
	completed = true

func test_stop_the_ritual():
	var cfg = {"kind": "ritual", "goal": 2, "rounds": 3, "beast": "base:recruit", "beast_bonus": 2}
	var c = _game(cfg)
	for i in range(2):
		var u = c.summon(1, "base:recruit")
		u["damage"] = 99
		c._check_deaths()
	c._check_winner()
	check(c.phase == "over" and c.winner == 0, "two deaths put out both candles")
	c = _game(cfg)
	_to_round(c, 4)
	check(c.mission["state"] == "lost" and c.phase != "over", "too late")
	var beast = c.players[1]["board"][-1]
	check(beast["power"] == int(db.cards["base:recruit"]["power"]) + 2 and c.has_kw(beast, "overwhelm"), "and the beast comes, grown, with Overwhelm")
	c = _game(cfg)
	for i in range(6):
		c.summon(1, "base:recruit")
	_to_round(c, 4)
	check(c.players[1]["board"].size() <= 6 and c.players[1]["board"].any(func(u): return c.has_kw(u, "overwhelm")), "on a full board it takes a place")
	completed = true

func test_break_the_gate():
	var cfg = {"kind": "gate", "goal": 4, "rounds": 3, "big_percent": 20, "big_min": 3, "waves": ["base:recruit"]}
	var c = _game(cfg)
	check(c.mission["big"] == 6 and Mission.words({"text": "a {big} breaks 2", "big": 6}) == "a hit of 6 or more breaks 2", "a big hit is known")
	c.damage_nexus(1, 1)
	c.damage_nexus(1, 2, false)
	check(c.mission["count"] == 2, "spell or strike, each hit is a plank")
	c.damage_nexus(1, 7, false)
	c._check_winner()
	check(c.winner == 0 and c.players[1]["nexus"] == 20, "a big hit breaks two, and the gate is down")
	c = _game(cfg)
	_to_round(c, 4)
	check(c.mission["state"] == "lost" and c.players[1]["board"].size() == 2, "a gate that held lets two units out")
	completed = true

func test_the_ai_reads_the_mission():
	var plain = _game({})
	check(AiMission.position(plain, 0) == 0.0 and AiMission.wall(plain, 0) == 20 and AiMission.candle(plain, 1) == 0.0 \
		and AiMission.planks(plain, 1, 5) == 0.0 and AiMission.bend(plain, 1, {"aggression": 1.0}) == {"aggression": 1.0}, "nothing changes without one")
	var hold = _game({"kind": "hold", "goal": 6})
	hold.round_num = 2
	var early = AiMission.bend(hold, 1, {"aggression": 1.0, "safety": 1.0, "chump": 1.0})["aggression"]
	hold.round_num = 6
	check(AiMission.bend(hold, 1, {"aggression": 1.0, "safety": 1.0, "chump": 1.0})["aggression"] > early and early > 1.0, "the enemy presses harder as time runs out")
	var road = _game({"kind": "escort", "goal": 8, "health_percent": 40, "health_min": 1})
	check(AiMission.wall(road, 0) == 8 and AiMission.wall(road, 1) == 30, "the enemy aims at the caravan")
	var before = AiMission.position(road, 0)
	road.mission["count"] = 4
	check(AiMission.position(road, 0) > before and AiMission.position(road, 1) == -AiMission.position(road, 0), "steps are good for one side, bad for the other")
	var gate = _game({"kind": "gate", "goal": 5, "rounds": 6, "big_min": 5})
	check(AiMission.planks(gate, 1, 9) > AiMission.planks(gate, 1, 1) and AiMission.planks(gate, 1, 1) > 0.0 and AiMission.planks(gate, 0, 9) == 0.0, "planks are worth hits on the gate only")
	check(AiMission.candle(_game({"kind": "ritual", "goal": 5, "rounds": 6}), 1) > 0.0, "an enemy unit is a candle")
	completed = true

# A 1-Power attacker into a full enemy Nexus is not worth a chump block; as a plank of the gate it is.
func test_the_enemy_chumps_to_save_the_gate():
	var plans = []
	for m in [{}, {"kind": "gate", "goal": 5, "rounds": 6, "big_min": 5}]:
		var c = _game(m)
		if not m.is_empty():
			c.mission["count"] = 3
		c.players[1]["board"].clear()
		c.summon(1, "base:recruit")
		var a = c.summon(0, "base:recruit")
		a["health"] += 5
		a["power"] += 1
		c.players[0]["attack_token"] = true
		c.priority = 0
		c.phase = "main"
		check(c.apply({"type": "attack", "player": 0, "attackers": [{"attacker": a["uid"]}]}), "attacks")
		plans.append(_blocks(c))
	check(plans[0].is_empty(), "no chump block for a small hit")
	check(plans[1].size() == 1, "but a plank is worth one")
	completed = true

func _blocks(c) -> Dictionary:
	var ai = AIPlayer.new("midrange", "easy")
	ai._prepare(c, 1)
	return ai._block_plan(c, 1, "smart")

func test_whole_battles_play_and_replay():
	for kind in Mission.KINDS:
		var run = _run(9)
		run.state["map_nodes"] = run.adventure()["nodes"].duplicate(true)
		var n = _battles(run)[0]
		n["enemy"]["mission"] = kind
		run.state["node"] = n["id"]
		run.state["status"] = "combat"
		run.state["combat"] = {"seed": 5, "history": []}
		var cfg = run.encounter_config()
		var c = Combat.new(db, 5)
		c.setup(cfg)
		var ais = [AIPlayer.new("midrange", "easy"), AIPlayer.new("midrange", "easy")]
		var guard = 0
		while c.phase != "over" and guard < 900:
			guard += 1
			var who = c.priority if c.choices.is_empty() else c.choices[0]["player"]
			if c.phase == "mulligan":
				who = 0 if not c.players[0]["mulligan_done"] else 1
			if not c.apply(ais[who].choose(c, who)):
				c.apply({"type": "pass", "player": who})
		check(c.phase == "over", "%s: the battle ends" % kind)
		var again = Combat.new(db, 5)
		again.setup(JSON.parse_string(JSON.stringify(cfg)))
		for a in c.history:
			again.apply(a)
		check(again.winner == c.winner and again.round_num == c.round_num and int(again.mission["count"]) == int(c.mission["count"]), "%s: and replays from its save" % kind)
	completed = true

func test_run_codes_carry_missions():
	var fields = {"kind": "adventure", "id": ADV, "champion": "base:champ_veyra", "seed": 11, "content": db.content_key, "missions": true}
	check(RunCode.read(db, RunCode.make(db, fields))["missions"], "on")
	fields["missions"] = false
	check(not RunCode.read(db, RunCode.make(db, fields))["missions"], "or off")
	completed = true

func test_the_setting():
	var ui = make_ui(3)
	check(not ui.missions_on(), "off outside the real game")
	ui.missions_live = true
	check(ui.missions_on(), "on in the real game")
	ui.profile["settings"]["missions"] = false
	check(not ui.missions_on(), "the setting turns it off")
	completed = true

func test_the_map_the_preview_and_the_battle_show_it():
	var ui = make_ui(72)
	ui.missions_live = true
	ui.saves.delete_run(ui.PROFILE)
	var id = ""
	for s in range(300, 380):
		ui.start_adventure(ADV, "base:starter_veyra", s)
		check(ui.run.state.get("missions", false), "a new run takes the setting")
		for o in ui.run.available_nodes():
			ui.run.enter(o)
			if ui.run.state["status"] == "reward":
				ui.run.choose_reward(0)
			break
		for o in ui.run.available_nodes():
			if ui.run.node(o)["type"] in ["encounter", "elite"]:
				id = o
		if id != "":
			break
		ui.saves.delete_run(ui.PROFILE)
	check(id != "", "a battle ahead")
	if id != "":
		ui.run.node(id)["enemy"]["mission"] = "escort"
		ui.show_run()
		var a = ui.adventure_ui
		check(ui.screen_root.find_children("*", "", true, false).any(func(c): return c.get("mission") is Color), "the map flags the stop")
		a.open_stop_preview(id)
		check(a.stop_preview != null and a.stop_preview.find_child("MissionSection", true, false) != null, "the stop preview explains the mission")
		a.close_stop_preview()
		ui.profile["settings"]["stop_preview"] = false
		a._on_stop(id)
		check(ui.game != null and ui.game.mission.get("kind") == "escort", "the battle carries it")
		ui._refresh()
		check(is_instance_valid(ui.mission_widget), "and shows its strip")
		check(ui._run_intro(ui.run.encounter_config()).get("mission", {}).get("name", "") == ui.game.mission["name"], "the entrance names it")
	ui.saves.delete_run(ui.PROFILE)
	ui.profile["settings"].erase("stop_preview")
	ui.saves.save(ui.PROFILE, ui.profile)
	ui.free()
	completed = true

func test_its_moments_play_in_order():
	var MissionUI = load("res://src/ui/mission_ui.gd")
	var e = {"t": "mission", "kind": "gate", "how": "step", "count": 6, "goal": 7, "n": 1, "hp": 0, "max_hp": 0}
	var won = e.duplicate()
	won.merge({"how": "won", "count": 7}, true)
	var plan = MissionUI.steps([e, won], [{"anim": "nexus_hit", "side": 1, "at": 1.0}], true)
	var mine = plan.filter(func(s): return s["anim"].begins_with("mission_"))
	check(mine.size() == 2 and mine[0]["anim"] == "mission_step" and mine[1]["anim"] == "mission_won", "a step, then the win")
	check(mine[0]["at"] >= 1.0 and mine[1]["at"] >= mine[0]["at"], "the plank breaks when the blow lands, the banner comes after")
	completed = true

func test_one_twist_a_battle():
	var both = 0
	var grounds = 0
	for s in range(1, 25):
		var run = _run(s)
		run.set_living_ground(true)
		for n in _battles(run):
			grounds += 1 if run.battlefield_for(n) != "" else 0
			both += 1 if run.battlefield_for(n) != "" and not run.mission_for(n).is_empty() else 0
	check(grounds > 0 and both == 0, "living ground never lies under a mission (%d, %d)" % [grounds, both])
	completed = true

# A last stand (last_stand.gd) cuts the round it saves you in short: that round doesn't count, the final one does.
func test_missions_and_the_last_stand():
	var stand = Heroics.data()["last_stand"].duplicate()
	for goal in [2, 3]:
		var c = _game({"kind": "hold", "goal": goal})
		LastStand.setup(c.players[0], {"last_stand": stand})
		_to_round(c, 2)
		c.damage_nexus(0, 999)
		c._check_winner()
		c._settle()
		check(c.phase != "over" and c.stand_side == 0 and c.mission["count"] == 1, "the round cut short is not held")
		check(Mission.last_round(c) == goal + 1, "so the line has to be held a round longer")
		_to_round(c, 9)
		check(c.phase == "over" and c.round_num == 3 and c.winner == (0 if goal == 2 else 1), "the final round holds the line only when it was the last one to hold")
	var c = _game({"kind": "gate", "goal": 2, "rounds": 1, "big_percent": 100})
	LastStand.setup(c.players[0], {"last_stand": stand})
	c.damage_nexus(0, 999)
	c._check_winner()
	c._settle()
	check(c.stand_side == 0 and Mission.open(c, "gate"), "the gate can still fall in the final round")
	c.damage_nexus(1, 1)
	c.damage_nexus(1, 1)
	c._check_winner()
	check(c.phase == "over" and c.winner == 0, "and wins the battle then")
	completed = true
