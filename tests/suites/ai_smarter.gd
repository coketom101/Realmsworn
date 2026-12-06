extends "res://tests/suite.gd"
# Smarter enemy AI (2026-12-06): full-board replacing, equipment swaps, mill/discard/landmark values, alternative
# win threats, the round's mana plan, lethal from spells plus the attack, and goal look-ahead on normal.
const Goals = preload("res://src/ai/ai_goals.gd")

func unit(id, power, health, cost = 2, extra = {}):
	var c = {"id": id, "name": id, "type": "unit", "cost": cost, "power": power, "health": health, "keywords": [], "abilities": [], "text": ""}
	c.merge(extra, true)
	db.cards[id] = c
	return id

func spell(id, cost, speed, target, effects):
	var c = {"id": id, "name": id, "type": "spell", "cost": cost, "speed": speed, "effects": effects, "text": ""}
	if target != "":
		c["target"] = target
	db.cards[id] = c
	return id

func gear(id, cost, power, health, keywords = []):
	db.cards[id] = {"id": id, "name": id, "type": "equipment", "cost": cost, "power": power, "health": health, "keywords": keywords, "abilities": [], "text": ""}
	return id

func landmark(id, cost, countdown, abilities):
	db.cards[id] = {"id": id, "name": id, "type": "landmark", "cost": cost, "countdown": countdown, "abilities": abilities, "text": ""}
	return id

func cleanup():
	for id in db.cards.keys():
		if str(id).begins_with("aismart:"):
			db.cards.erase(id)

func put(g, p, id):
	return runner.put(g, p, id)

# The enemy (side 1) to act in its main phase with `mana`.
func enemy_turn(g, mana):
	g.priority = 1
	g.players[1]["mana"] = mana
	g.players[1]["spell_mana"] = 0
	g.players[1]["attack_token"] = false
	g.players[0]["attack_token"] = false

func test_full_board_replaces_its_weakest_unit_with_a_clearly_better_card():
	var g = make_game()
	var ai = AIPlayer.new("midrange", "normal")
	var weak = put(g, 1, unit("aismart:weak", 1, 1, 1))
	for i in range(5):
		put(g, 1, unit("aismart:mid%d" % i, 3, 3, 3))
	check(not g.has_room(1), "the enemy board is full")
	enemy_turn(g, 6)
	g.players[1]["hand"] = [unit("aismart:big", 6, 6, 6)]
	var act = ai.choose(g, 1)
	check(act["type"] == "play" and act.get("replace", -1) == weak["uid"], "it replaces the 1|1 with the 6|6: " + str(act))
	check(g.apply(act), "the replace play is legal")
	check(g.find_unit(weak["uid"]) == null and g.players[1]["board"].any(func(u): return u["card"] == "aismart:big"), "the 1|1 is gone, the 6|6 is on the board")
	# A card no better than anything on the board stays in hand.
	var g2 = make_game()
	for i in range(6):
		put(g2, 1, unit("aismart:mid%d" % i, 3, 3, 3))
	enemy_turn(g2, 6)
	g2.players[1]["hand"] = [unit("aismart:small", 2, 2, 2)]
	var act2 = ai.choose(g2, 1)
	check(not (act2["type"] == "play" and act2.has("replace")), "a 2|2 does not replace a 3|3: " + str(act2))
	# Easy and hard know the rule too.
	for level in ["easy", "hard"]:
		var g3 = make_game()
		var w3 = put(g3, 1, unit("aismart:weak", 1, 1, 1))
		for i in range(5):
			put(g3, 1, unit("aismart:mid%d" % i, 3, 3, 3))
		enemy_turn(g3, 6)
		g3.players[1]["hand"] = [unit("aismart:big", 6, 6, 6)]
		var plays = AIPlayer.new("midrange", level)._play_actions(g3, 1)
		check(plays.any(func(a): return a.get("replace", -1) == w3["uid"]), level + " lists the replace play")
	cleanup()
	completed = true

func test_equipment_is_swapped_only_for_a_clearly_better_piece():
	var g = make_game()
	var ai = AIPlayer.new("midrange", "normal")
	var u = put(g, 1, unit("aismart:bearer", 2, 3, 2))
	g.equip(u, gear("aismart:stick", 1, 1, 0))
	enemy_turn(g, 5)
	g.players[1]["hand"] = [gear("aismart:greatblade", 3, 4, 2, ["overwhelm"])]
	var act = ai.choose(g, 1)
	check(act["type"] == "play" and act.get("target", -1) == u["uid"], "it swaps the stick for the great blade: " + str(act))
	check(g.apply(act), "the swap is legal")
	check(u["equip"] == "aismart:greatblade" and g.players[1]["hand"].has("aismart:stick"), "the old piece went back to hand")
	# A piece no better than the one it wears is kept in hand.
	var g2 = make_game()
	var u2 = put(g2, 1, unit("aismart:bearer", 2, 3, 2))
	g2.equip(u2, gear("aismart:greatblade", 3, 4, 2, ["overwhelm"]))
	enemy_turn(g2, 5)
	g2.players[1]["hand"] = [gear("aismart:stick", 1, 1, 0)]
	check(ai._score_equipment(g2, g2.card("aismart:stick"), u2) < 0.0, "a worse piece is never swapped in")
	cleanup()
	completed = true

func test_mill_discard_and_landmarks_are_valued_by_what_they_do():
	var g = make_game()
	var ai = AIPlayer.new("midrange", "normal")
	ai._prepare(g, 1)
	var mill = {"op": "mill", "side": "enemy", "amount": 3}
	var far = ai._score_effect(g, 1, mill, -1)
	g.players[0]["deck"] = g.players[0]["deck"].slice(0, 5)
	var near = ai._score_effect(g, 1, mill, -1)
	check(near > far + 2.0, "milling a deck that will run dry is worth much more (%.1f vs %.1f)" % [near, far])
	# A deck-out plan on its own board (a card that reads the enemy deck) doubles it.
	var g2 = make_game()
	put(g2, 1, unit("aismart:archivist", 1, 3, 3, {"abilities": [{"trigger": "round_end",
		"conditions": [{"type": "compare", "left": {"count": "enemy_deck"}, "op": "<=", "right": 0}], "effects": [{"op": "win_game"}]}]}))
	ai._prepare(g2, 1)
	check(ai._plan_reads(g2, 1, "enemy_deck"), "it sees its deck-out plan")
	check(ai._score_effect(g2, 1, mill, -1) >= 2.0 * far - 0.01, "mill counts double with a deck-out plan")
	# Discarding from a full hand costs less than from a small one.
	var g3 = make_game()
	ai._prepare(g3, 1)
	var discard = {"op": "discard", "amount": 1}
	g3.players[1]["hand"] = ["base:recruit", "base:recruit"]
	var small = ai._score_effect(g3, 1, discard, -1)
	g3.players[1]["hand"] = []
	for i in range(9):
		g3.players[1]["hand"].append("base:recruit")
	var full = ai._score_effect(g3, 1, discard, -1)
	check(full > small, "a discard from a full hand costs less (%.1f vs %.1f)" % [full, small])
	# A countdown landmark that pays a lot is worth more than one that pays little, and more when it is close.
	var g4 = make_game()
	ai._prepare(g4, 1)
	var rich = landmark("aismart:vault", 3, 2, [{"trigger": "on_countdown", "effects": [{"op": "draw", "amount": 3}, {"op": "damage", "target": "enemy_nexus", "amount": 5}]}])
	var poor = landmark("aismart:shed", 3, 2, [{"trigger": "on_countdown", "effects": [{"op": "heal", "target": "own_nexus", "amount": 1}]}])
	check(ai._landmark_worth(g4, 1, rich, 2) > ai._landmark_worth(g4, 1, poor, 2) + 1.0, "a big payoff is worth more")
	check(ai._landmark_worth(g4, 1, rich, 1) > ai._landmark_worth(g4, 1, rich, 3), "a payoff one round away is worth more")
	cleanup()
	completed = true

func test_removal_goes_after_a_win_condition():
	var g = make_game()
	var ai = AIPlayer.new("midrange", "normal")
	# The player's unit wins at 3 kills; it has 2. A bigger plain unit stands beside it.
	var threat = put(g, 0, unit("aismart:duelist", 2, 2, 3, {"abilities": [{"trigger": "round_end",
		"conditions": [{"type": "counter_at_least", "counter": "aismart_kills", "value": 3}], "effects": [{"op": "win_game"}]}]}))
	var brute = put(g, 0, unit("aismart:brute", 4, 4, 4))
	g.players[0]["counters"]["aismart_kills"] = 2
	ai._prepare(g, 1)
	check(ai._value(g, threat) > ai._value(g, brute), "the near-winning 2|2 is worth more than a plain 4|4")
	enemy_turn(g, 3)
	g.players[1]["hand"] = [spell("aismart:slay", 3, "slow", "enemy_unit", [{"op": "kill", "target": "chosen"}])]
	var act = ai.choose(g, 1)
	check(act["type"] == "play" and act.get("target", -1) == threat["uid"], "it kills the win condition: " + str(act))
	check(Goals.win_threat(g, 0, "aismart:brute") == 0.0, "a plain unit is no threat")
	cleanup()
	completed = true

func test_round_plan_spends_the_mana_well():
	# 5 mana: a 5-cost 5|5 alone, or a 2-cost 3|3 and a 3-cost 4|4 together (more on the board).
	var g = make_game()
	var ai = AIPlayer.new("midrange", "normal")
	enemy_turn(g, 5)
	g.players[1]["hand"] = [unit("aismart:five", 5, 5, 5), unit("aismart:two", 3, 3, 2), unit("aismart:three", 4, 4, 3)]
	var act = ai.choose(g, 1)
	check(act["type"] == "play" and act["index"] != 0, "it plays toward 2 + 3 rather than the lone 5-drop: " + str(act))
	# Easy keeps the simple one-card choice.
	var easy = AIPlayer.new("midrange", "easy")
	easy._prepare(g, 1)
	var plays = []
	for a in easy._play_actions(g, 1):
		plays.append({"action": a, "score": 1.0})
	easy._add_plan(g, 1, plays, "score")
	check(plays.all(func(e): return not e.has("rest")), "easy does not plan the round")
	cleanup()
	completed = true

func test_lethal_from_spells_and_the_attack():
	# Enemy Nexus 6: two 3-damage spells finish it, though neither does alone.
	var g = make_game()
	var ai = AIPlayer.new("midrange", "normal")
	enemy_turn(g, 4)
	g.players[0]["nexus"] = 6
	var bolt = spell("aismart:bolt", 2, "fast", "", [{"op": "damage", "target": "enemy_nexus", "amount": 3}])
	put(g, 1, unit("aismart:mid", 3, 3, 3))
	put(g, 0, unit("aismart:mid", 3, 3, 3))
	g.players[1]["hand"] = [unit("aismart:big", 5, 5, 4), bolt, bolt]
	var act = ai.choose(g, 1)
	check(act["type"] == "play" and act["index"] != 0, "it goes for the two-spell lethal over the 5|5: " + str(act))
	var guard = 0
	while g.phase != "over" and guard < 20:
		guard += 1
		var p = g.priority
		var a = ai.choose(g, p) if p == 1 else {"type": "pass", "player": 0}
		if not g.apply(a):
			break
	check(g.phase == "over" and g.winner == 1, "the enemy wins this round")
	cleanup()
	completed = true

func test_goal_lookahead_values_level_ups_and_win_progress():
	var g = make_game()
	var ai = AIPlayer.new("midrange", "normal")
	ai._prepare(g, 1)
	var before = ai._goal_value(g, 1)
	g.players[1]["counters"]["champion_levelups"] = 1
	check(ai._goal_value(g, 1) > before, "a level-up counts as progress")
	check(not ai._has_goals(make_game(), 1), "no goals on an empty board")
	cleanup()
	completed = true

func test_smarter_ai_plays_whole_games_legally():
	# Every level, several starter decks, both seats: no illegal action and no engine error.
	var champs = db.champions.keys().filter(func(id): return str(id).begins_with("base:"))
	champs.sort()
	for i in range(3):
		var level = ["easy", "normal", "hard"][i]
		var g = Combat.new(db, 300 + i)
		g.setup({"player": {"deck": db.champions[champs[i * 5]]["starter_deck"], "nexus": 20},
			"enemy": {"deck": db.champions[champs[i * 5 + 2]]["starter_deck"], "nexus": 20}})
		var bots = [AIPlayer.new("midrange", "normal"), AIPlayer.new("auto", level)]
		var steps = 0
		var bad = false
		while g.phase != "over" and g.error == "" and steps < 1500:
			steps += 1
			var p = g.priority
			if g.phase == "mulligan":
				p = 0 if not g.players[0]["mulligan_done"] else 1
			if not g.apply(bots[p].choose(g, p)):
				bad = true
				break
		check(not bad and g.error == "", level + ": the game ran without an illegal action or error " + g.error)
	completed = true
