extends "res://tests/suite.gd"
# Living battlefields (src/engine/battlefield.gd, src/adventure/living_ground.gd): three lanes that burn, freeze or
# flood, felt by the units fighting there and by nobody else.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const Battlefield = preload("res://src/engine/battlefield.gd")
const BattlefieldView = preload("res://src/ui/battlefield_view.gd")
const BattleFx = preload("res://src/ui/battle_fx.gd")
const BattleFreeze = preload("res://src/save/battle_freeze.gd")
const BoardHistory = preload("res://src/ui/board_history.gd")
const CMath = preload("res://src/ai/ai_combat_math.gd")
const CombatPreview = preload("res://src/ui/combat_preview.gd")
const LivingGround = preload("res://src/adventure/living_ground.gd")
const RoadRival = preload("res://src/adventure/road_rival.gd")
const RunCode = preload("res://src/adventure/run_code.gd")
const SaveSystem = preload("res://src/save/save_system.gd")
const ADV = "base:adv_ashen_road"

func _run(seed_value, on = true, adv = ADV):
	var run = AdventureRun.new(db)
	run.start(adv, "base:champ_veyra", seed_value)
	run.set_portents(true)
	run.set_living_ground(on)
	return run

func _battles(run) -> Array:
	return run.adventure()["nodes"].filter(func(n): return n["type"] in ["encounter", "elite", "boss"])

# A test battle on ground with these rows; the board starts empty.
func _on(rows: Array, loop = 0):
	var g = make_game()
	Battlefield.setup(g, {"id": "test", "name": "Test", "text": "", "rows": rows, "loop": loop})
	g.field["lanes"] = Battlefield.ground_at(g.field, 1)
	return g

# Player 0 attacks with these [unit, lane] pairs; blocks: attacker uid -> blocker uid. Runs the fight to its end.
func _fight(g, attackers: Array, blocks = {}):
	var list = []
	for a in attackers:
		list.append({"attacker": a[0]["uid"], "lane": a[1]})
	check(g.apply({"type": "attack", "player": 0, "attackers": list}), "the attack is accepted")
	if g.phase == "block":
		check(g.apply({"type": "block", "player": 1, "blocks": blocks}), "the blocks are accepted")
	var guard = 0
	while g.phase == "combat_response" and guard < 4:
		g.apply({"type": "pass", "player": g.priority})
		guard += 1

func test_strikes_on_each_ground():
	check(Battlefield.strike(4, "fire") == 6 and Battlefield.strike(3, "fire") == 5 and Battlefield.strike(1, "fire") == 2, "fire adds half, rounded up")
	check(Battlefield.strike(4, "ice") == 2 and Battlefield.strike(3, "ice") == 2 and Battlefield.strike(1, "ice") == 1, "ice halves, rounded up")
	check(Battlefield.strike(4, "flood") == 4 and Battlefield.strike(4, "") == 4 and Battlefield.strike(0, "fire") == 0, "water and bare ground change no strike, 0 stays 0")
	for kind in ["", "fire", "ice", "flood"]:
		var g = _on([{"": ".", "fire": "f", "ice": "i", "flood": "w"}[kind] + ".."])
		var a = runner.put(g, 0, "base:troll")   # 3|5
		var before = g.players[1]["nexus"]
		_fight(g, [[a, 0]])
		check(before - g.players[1]["nexus"] == {"": 3, "fire": 5, "ice": 2, "flood": 3}[kind], "an open strike of 3 on %s ground" % kind)
	completed = true

# A well-timed tap (timing.gd) works on the blow as the lane made it, for you and while you defend.
func test_perfect_timing_on_living_ground():
	for row in [["f..", 0, 7], ["i..", 0, 4], ["w..", 0, 5], ["f..", 1, 3], ["i..", 1, 1]]:   # ground, whose attack, damage
		var g = _on([row[0]])
		var who = row[1]
		g.players[0]["timing"] = {"good": [10, 1], "perfect": [25, 2]}
		g.players[0]["attack_token"] = who == 0
		g.players[1]["attack_token"] = who == 1
		g.priority = who
		var a = runner.put(g, who, "base:troll")   # 3|5
		var before = g.players[1 - who]["nexus"]
		check(g.apply({"type": "attack", "player": who, "attackers": [{"attacker": a["uid"], "lane": 0}]}), "the attack is accepted")
		if g.phase == "block":
			g.apply({"type": "block", "player": 1 - who, "blocks": {}})
		var guard = 0
		while g.phase == "combat_response" and guard < 4:
			var pass_it = {"type": "pass", "player": g.priority}
			if g.starts_fight(pass_it):
				pass_it["timing"] = [2]
			g.apply(pass_it)
			guard += 1
		check(before - g.players[1 - who]["nexus"] == row[2], "a perfect tap on %s, attacker %d: %d damage, not %d" % [row[0], who, row[2], before - g.players[1 - who]["nexus"]])
		var burns = g.fx.map(func(e): return e["t"])
		if row[0] == "f..":
			check(burns.find("ground_burn") > burns.find("blow_end"), "the fire comes after the blow the rings showed")
	completed = true

func test_fire_hits_both_sides_and_burns_whoever_stands():
	var g = _on(["f.."])
	var a = runner.put(g, 0, "base:frost_colossus")   # 8|8 Tough
	var b = runner.put(g, 1, "base:troll")            # 3|5
	_fight(g, [[a, 0]], {a["uid"]: b["uid"]})
	check(g.find_unit(b["uid"]) == null, "8 half again kills the blocker")
	check(a["damage"] >= 4, "3 strikes as 5, less Tough, and the fire comes on top (took %d)" % a["damage"])
	check(g.fx.any(func(e): return e["t"] == "ground_burn" and e["uid"] == a["uid"]), "the survivor burns")
	check(not g.fx.any(func(e): return e["t"] == "ground_burn" and e["uid"] == b["uid"]), "the dead don't")
	# the fire can kill, and that counts as a death
	var g2 = _on(["f.."])
	var r = runner.put(g2, 0, "base:recruit")   # 2|1
	var stay = runner.put(g2, 0, "base:recruit")
	_fight(g2, [[r, 0]])
	check(g2.find_unit(r["uid"]) == null and g2.players[0]["dead"].has("base:recruit"), "a 1-Health attacker burns up after its strike")
	check(g2.find_unit(stay["uid"]) != null, "a unit in the back row is never touched")
	completed = true

func test_flood_lets_the_rest_through():
	for kind in [".", "w"]:
		var g = _on([kind + ".."])
		var a = runner.put(g, 0, "base:frost_colossus")
		var b = runner.put(g, 1, "base:recruit")   # 1 Health
		var before = g.players[1]["nexus"]
		_fight(g, [[a, 0]], {a["uid"]: b["uid"]})
		check(before - g.players[1]["nexus"] == (7 if kind == "w" else 0), "8 into 1 Health on '%s' ground" % kind)
	# with Overwhelm of its own nothing is counted twice
	var g2 = _on(["w.."])
	var o = runner.put(g2, 0, "base:brute")   # 4|4 Overwhelm
	var c = runner.put(g2, 1, "base:recruit")
	var had = g2.players[1]["nexus"]
	_fight(g2, [[o, 0]], {o["uid"]: c["uid"]})
	check(had - g2.players[1]["nexus"] == 3, "Overwhelm on water spills once")
	completed = true

func test_ice_breaks_and_floods():
	var g = _on(["ii.", "ii.", "ii."])
	var a = runner.put(g, 0, "base:troll")
	check(Battlefield.next_ground(g) == ["ice", "ice", ""], "untouched ice stays")
	_fight(g, [[a, 1]])
	check(Battlefield.next_ground(g) == ["ice", "flood", ""], "a fight breaks the ice of its own lane")
	check(g.fx.any(func(e): return e["t"] == "ground_crack" and e["lane"] == 1), "and the crack is reported")
	g.fx.clear()
	g.round_num += 1
	Battlefield.round_start(g)
	check(g.field["lanes"] == ["ice", "flood", ""], "the lane is under water next round")
	check(g.fx.filter(func(e): return e["t"] == "ground").size() == 1, "only the lane that changed is reported")
	g.round_num += 1
	Battlefield.round_start(g)
	check(g.field["lanes"] == ["ice", "ice", ""], "one round later the pattern has it back")
	completed = true

func test_patterns():
	var g = _on(["f..", ".i.", "..w"], 1)
	var seen = []
	for n in range(1, 7):
		seen.append(Battlefield.ground_at(g.field, n).find("ice"))
	check(seen == [-1, 1, -1, 1, -1, 1], "after the last row it goes on from `loop`")
	for b in Battlefield.all():
		check(b["rows"].all(func(r): return str(r).length() == 3), "%s has three lanes in every row" % b["id"])
		check(not Battlefield.kinds(b["id"]).is_empty(), "%s does something" % b["id"])
		check(b["name"] != "" and b["text"] != "", "%s has a name and words" % b["id"])
	completed = true

func test_lanes_hold_two_and_fight_left_to_right():
	var e = Battlefield.line_up([{"attacker": 1, "lane": 2}, {"attacker": 2, "lane": 0}, {"attacker": 3, "lane": 0}, {"attacker": 4, "lane": 0}, {"attacker": 5}, {"attacker": 6, "lane": 9}])
	check(e.map(func(x): return x["attacker"]) == [2, 3, 4, 5, 1, 6], "left to right, the third one in a lane moves on (%s)" % str(e))
	check(e.map(func(x): return x["lane"]) == [0, 0, 1, 1, 2, 2], "two to a lane")
	# lanes read back from a saved game are floats
	var g = _on(["..f"])
	var a = runner.put(g, 0, "base:troll")
	var before = g.players[1]["nexus"]
	_fight(g, [[a, 2.0]])
	check(before - g.players[1]["nexus"] == 5, "a lane from JSON works the same")
	completed = true

func test_plain_battles_are_unchanged():
	var g = make_game()
	check(g.field.is_empty(), "no battlefield, no field")
	var a = runner.put(g, 0, "base:troll")
	check(g.apply({"type": "attack", "player": 0, "attackers": [{"attacker": a["uid"], "lane": 2}]}), "a lane in the action is ignored")
	check(not g.attacks[0].has("lane"), "and leaves nothing behind")
	check(g.ground_of(a) == "", "no ground under anyone")
	completed = true

func test_a_whole_battle_replays_the_same():
	var cfg = db.encounters["base:enc_pit"].duplicate(true)
	cfg["battlefield"] = Battlefield.config("broken_elements")
	cfg["rules"] = Combat.RULES
	var saved = func(v): return SaveSystem.new()._ints(JSON.parse_string(JSON.stringify(v)))   # as a save file gives it back
	for s in [3, 8]:
		var g = Combat.new(db, s)
		g.setup(cfg)
		var bots = [AIPlayer.new("midrange"), AIPlayer.new("aggressive")]
		var steps = 0
		var lanes_used = {}
		while g.phase != "over" and steps < 1500 and g.error == "":
			steps += 1
			var p = g.priority
			if g.phase == "mulligan":
				p = 0 if not g.players[0]["mulligan_done"] else 1
			var action = bots[p].choose(g, p)
			for e in action.get("attackers", []):
				lanes_used[int(e.get("lane", -1))] = true
			if not g.apply(action):
				check(false, "illegal AI action %s" % str(action))
				break
		check(g.phase == "over", "seed %d ends" % s)
		check(not lanes_used.has(-1) and not lanes_used.is_empty(), "the AI chooses a lane for every attacker (%s)" % str(lanes_used.keys()))
		var again = Combat.new(db, s)
		again.setup(saved.call(cfg))
		for action in saved.call(g.history):
			if not again.apply(action):
				check(false, "move %d is refused: %s" % [again.history.size(), str(action)])
				break
		check(again.phase == "over" and again.winner == g.winner and again.round_num == g.round_num and again.players[0]["nexus"] == g.players[0]["nexus"],
			"seed %d: the saved moves give the same battle" % s)
		check(g.clone().field == g.field, "a copy keeps the ground")
	completed = true

func test_the_ai_reads_the_ground():
	var g = _on(["fi."])
	var strong = runner.put(g, 0, "base:frost_colossus")
	var bot = AIPlayer.new("aggressive")
	var plan = bot._on_ground(g, 0, [{"attacker": strong["uid"], "challenge": -1}])
	check(plan[0]["lane"] == 0, "a big attacker takes the fire (lane %d)" % plan[0]["lane"])
	var frail = runner.put(g, 0, "base:recruit")
	runner.put(g, 1, "base:troll")
	plan = bot._on_ground(g, 0, [{"attacker": frail["uid"], "challenge": -1}])
	check(plan[0]["lane"] != 0, "a 1-Health attacker keeps out of it")
	var wall = g.players[1]["board"][0]
	var hot = CMath.duel(g, strong, wall, Vector2i.ZERO, Vector2i.ZERO, false, "fire")
	var cold = CMath.duel(g, strong, wall, Vector2i.ZERO, Vector2i.ZERO, false, "ice")
	check(hot["blk_dies"] and not cold["blk_dies"], "8 kills a 3|5 in the fire and not on the ice")
	check(CMath.duel(g, strong, wall, Vector2i.ZERO, Vector2i.ZERO, false, "flood")["nexus"] > 0, "on water the rest reaches the Nexus")
	completed = true

# ---------- the adventure ----------
func test_about_a_quarter_of_battle_stops():
	var battles = 0
	var rolled = 0
	for s in range(1, 13):
		var run = _run(s)
		var off = _run(s, false)
		for n in run.adventure()["nodes"]:
			var id = run.battlefield_for(n)
			check(off.battlefield_for(n) == "", "a run without them rolls none")
			if not n["type"] in ["encounter", "elite", "boss"]:
				check(id == "", "only battles have living ground")
				continue
			battles += 1
			if id != "":
				rolled += 1
				check(id == run.battlefield_for(n), "the same stop always rolls the same")
				check(run.portent_for(n) == "", "never together with a portent")
				check(n["type"] != "boss", "the bosses of a 1-star road keep plain ground")
	var share = float(rolled) / max(1, battles)
	check(share > 0.15 and share < 0.38, "about a quarter (%d of %d)" % [rolled, battles])
	var bosses = 0
	for s in range(1, 13):
		var hard = _run(s, true, "base:adv_crown_of_ash")
		bosses += _battles(hard).filter(func(n): return n["type"] == "boss" and hard.battlefield_for(n) != "").size()
	check(bosses > 0, "harder roads have bosses on living ground (%d)" % bosses)
	var guided = _run(3)
	for s in range(1, 13):
		var raced = _run(s, true, "base:adv_crown_of_ash")
		RoadRival.begin(raced, "base:champ_veyra")
		check(raced.battlefield_for(raced.node(RoadRival.ID)) == "", "the duel with your rival is on plain ground")
	guided.state["guided"] = {}
	check(_battles(guided).all(func(n): return guided.battlefield_for(n) == ""), "guided runs have none")
	completed = true

func test_regions_and_named_ground():
	var regions = {}
	for b in Battlefield.all():
		for r in b["regions"]:
			regions[r] = true
	var local = 0
	var total = 0
	for s in range(1, 25):
		var run = _run(s, true, "base:adv_frostmere")
		for n in _battles(run):
			var id = run.battlefield_for(n)
			if id == "":
				continue
			var where = Battlefield.find(id)["regions"]
			check(where.is_empty() or where.has("Frostmere"), "%s belongs on a Frostmere road" % id)
			total += 1
			local += 0 if where.is_empty() else 1
	check(local * 2 > total, "most are Frostmere's own (%d of %d)" % [local, total])
	var run = _run(2)
	var n = _battles(run)[0].duplicate(true)
	n["enemy"]["battlefield"] = "thin_ice"
	check(run.battlefield_for(n) == "thin_ice", "a stop can name its own")
	n["enemy"]["giant"] = "any"
	check(run.battlefield_for(n) == "", "a giant boss is battlefield enough")
	n["enemy"].erase("giant")
	n["enemy"]["battlefield"] = "none"
	check(run.battlefield_for(n) == "", "or have none")
	completed = true

func test_battle_config_and_save():
	for s in range(1, 60):
		var run = _run(s)
		run.enter(run.available_nodes()[0]["id"] if typeof(run.available_nodes()[0]) == TYPE_DICTIONARY else run.available_nodes()[0])
		if run.state["status"] == "reward":
			run.choose_reward(0)
		var open = run.available_nodes().filter(func(o): return run.battlefield_for(run.node(o)) != "")
		if open.is_empty():
			continue
		run.enter(open[0])
		var id = run.battlefield_for(run.node(open[0]))
		var cfg = run.encounter_config()
		check(cfg.get("battlefield", {}).get("id", "") == id, "the battle gets the stop's ground")
		var g = Combat.new(db, 5)
		g.setup(JSON.parse_string(JSON.stringify(cfg)))
		check(g.field["lanes"] == Battlefield.ground_at(g.field, 1), "and starts on its first row, also from a save")
		completed = true
		return
	check(false, "some first battle has living ground")
	completed = true

# Bigger units gain most from living ground, so a new champion's enemies there are softer until its powers count.
func test_new_champions_meet_softer_enemies():
	var run = _run(4)
	var n = _battles(run)[0]
	n["enemy"]["battlefield"] = "wildfire"
	run.state["powers"] = []
	run.state.erase("start_powers")
	check(LivingGround.ease(run, n) == LivingGround.EASE, "all of it with no powers yet")
	run.state["node"] = n["id"]
	run.state["status"] = "combat"
	var soft = run.encounter_config()["enemy"]
	n["enemy"]["battlefield"] = "none"
	check(LivingGround.ease(run, n) == {"nexus": 0, "power": 0}, "nothing on plain ground")
	var plain = run.encounter_config()["enemy"]
	check(soft["nexus"] < plain["nexus"], "a smaller Nexus (%d, plain %d)" % [soft["nexus"], plain["nexus"]])
	check(float(soft.get("power_mult", {}).get("unit_stats", 1.0)) < float(plain.get("power_mult", {}).get("unit_stats", 1.0)), "and smaller units")
	n["enemy"]["battlefield"] = "wildfire"
	run.state["start_powers"] = 12
	run.state["powers"] = range(12).map(func(i): return "x%d" % i)
	check(LivingGround.ease(run, n) == {"nexus": 0, "power": 0}, "none left for a strong champion")
	completed = true

func test_run_codes_carry_it():
	var taken = 0
	for key in RunCode.FLAGS:
		check(taken & int(RunCode.FLAGS[key]) == 0, key + " has a bit of its own")
		taken |= int(RunCode.FLAGS[key])
	var run = _run(7)
	run.state["share_code"] = {}
	check(RunCode.FLAGS.has("living_ground"), "run codes know the setting")
	var bits = RunCode.FLAGS.values()
	var seen = {}
	for b in bits:
		seen[b] = true
	check(seen.size() == bits.size(), "every flag has a bit of its own")
	completed = true

func test_setting_and_main():
	var ui = make_ui(3)
	ui.ground_live = true
	check(ui.ground_on(), "on by default in the real game")
	ui.profile["settings"]["living_ground"] = false
	check(not ui.ground_on(), "the setting turns it off")
	ui.profile["settings"].erase("living_ground")
	ui.ground_live = null
	check(not ui.ground_on(), "tests and tools have none unless they ask")
	completed = true

# ---------- the board ----------
func _table(seed_value, rows):
	var ui = make_ui(seed_value)
	var g = ui.game
	g.phase = "main"
	g.priority = 0
	g.stack.clear()
	g.players[0]["attack_token"] = true
	for p in [0, 1]:
		g.players[p]["board"].clear()
	Battlefield.setup(g, {"id": "test", "name": "Test", "text": "Words.", "rows": rows, "loop": 0})
	return ui

func test_you_choose_the_lane():
	var ui = _table(5, ["fiw"])
	var g = ui.game
	var units = []
	for i in range(4):
		units.append(runner.put(g, 0, "base:troll"))
	ui._refresh()
	var board = ui._board_part()
	board.drop_unit_on(units[0]["uid"], true, -1, -1, 0)
	check(ui.attack_lanes.get(units[0]["uid"]) == 0, "dropped on the fire it attacks there")
	board.drop_unit_on(units[1]["uid"], true, -1, -1, 0)
	board.drop_unit_on(units[2]["uid"], true, -1, -1, 0)
	check(ui.attack_lanes[units[2]["uid"]] == 0 and ui.attack_lanes[units[1]["uid"]] != 0, "a full lane makes room: the last one moves over")
	check("full" in ui.message, "and it says so")
	board.drop_unit_on(units[2]["uid"], true, -1, -1, 2)
	check(ui.attack_lanes[units[2]["uid"]] == 2, "an attacker can be dragged to another lane")
	ui._on_unit(units[3]["uid"], 0)
	check(ui.attack_lanes.has(units[3]["uid"]), "a tapped attacker stands somewhere")
	ui.selected_unit = units[3]["uid"]
	check(board.tap_lane(1) and ui.attack_lanes[units[3]["uid"]] == 1, "tapping a lane moves the picked attacker there")
	var list = board.attack_entries()
	var order = list.map(func(e): return e["lane"])
	var sorted_order = order.duplicate()
	sorted_order.sort()
	check(list.size() == 4 and order == sorted_order and order[-1] == 2, "the attack carries its lanes, left to right (%s)" % str(list))
	var seen = CombatPreview.predict(g, 0, ui.attack_group, {}, list)
	check(seen["units"][units[0]["uid"]]["dmg"] == 1, "the forecast shows the burn")
	board.drop_unit_on(units[0]["uid"], false, -1, -1)
	check(not ui.attack_lanes.has(units[0]["uid"]), "sent home it leaves its lane")
	ui._on_attack()
	var sent = g.history.filter(func(h): return h["type"] == "attack" and h["player"] == 0)
	check(sent.size() == 1, "the attack goes out")
	if not sent.is_empty():
		check(sent[0]["attackers"].map(func(e): return [e["attacker"], e["lane"]]) == list.filter(func(e): return e["attacker"] != units[0]["uid"]).map(func(e): return [e["attacker"], e["lane"]]),
			"in the lanes you chose (%s)" % str(sent[0]["attackers"]))
	completed = true

func test_the_table_shows_it():
	var ui = _table(6, ["fiw", "..."])
	var g = ui.game
	var a = runner.put(g, 0, "base:troll")
	runner.put(g, 1, "base:troll")
	ui._refresh()
	check(ui.screen_root.find_child("BattlefieldGround", true, false) != null, "the ground is on the table")
	check(ui.screen_root.find_child("BattlefieldChip", true, false) != null or ui.screen_root.find_child("InfoChips", true, false) != null, "the bar names it")
	check(ui.screen_root.find_child("LaneColumn2", true, false) != null, "three lanes to point at")
	ui._board_part().drop_unit_on(a["uid"], true, -1, -1, 0)
	ui._refresh()
	var w = ui.unit_widgets[a["uid"]]
	check(int(w.info["power"]) == 5, "in the fire a 3-Power card shows 5 (shows %s)" % str(w.info["power"]))
	check("Burning" in BattlefieldView.detail(g, 0) and "bare ground" in BattlefieldView.detail(g, 0), "a lane says what it is and what comes next")
	check("ice" in BattlefieldView.detail(g, 1), "and that a fight breaks the ice")
	completed = true

func test_select_all_places_well():
	var ui = _table(7, ["fi."])
	var g = ui.game
	var big = runner.put(g, 0, "base:frost_colossus")
	ui._refresh()
	ui._on_select_all()
	check(ui.attack_lanes.get(big["uid"], -1) == 0, "Attack with all sends the big one into the fire")
	ui._on_clear()
	check(ui.attack_lanes.is_empty(), "Clear empties the lanes")
	completed = true

func test_preview_section_and_history():
	var v = BattlefieldView.section("broken_elements")
	check(v.find_child("GroundCaption", true, false) != null and v.find_child("GroundForecast", true, false).rows.size() == 5, "the stop's preview shows the first rounds")
	v.free()
	var ev = [{"t": "ground", "lane": 0, "kind": "fire", "was": ""}, {"t": "ground_crack", "lane": 1}]
	var lines = BoardHistory.entries(db, {}, {"round": 2, "units": {}, "nexus": [20, 20]}, ev)
	check(lines.any(func(e): return "Left lane" in e["text"]) and lines.any(func(e): return "ice" in e["text"]), "the battle's history tells it")
	var steps = BattlefieldView.steps(ev + [{"t": "ground_burn", "uid": 4, "lane": 0}], [{"anim": "hit", "at": 0.4, "uid": 4}], true)
	var burn = steps.filter(func(s): return s["anim"] == "ground_burn")
	check(steps.size() == 4 and burn.size() == 1 and float(burn[0]["at"]) > 0.4, "the burn comes after the blows")
	check(steps.all(func(s): return s["anim"] == "hit" or BattlefieldView.sound_of(s) != ""), "each has a sound")
	completed = true
