extends "res://tests/suite.gd"
# Enemy AI round 1 (2026-12-18): Normal judges its attacks on copies of the battle (as Hard does) and keeps its units
# home when no attack is worth it; Normal and Hard respect the other side's open mana (a combat trick may turn a
# trade around); blocks weigh the Nexus damage they stop against what the rest of the attack leaves.

func unit(id, power, health, keywords = []):
	db.cards[id] = {"id": id, "name": id, "type": "unit", "cost": 2, "power": power, "health": health,
		"keywords": keywords, "abilities": [], "text": ""}
	return id

func cleanup():
	for id in db.cards.keys():
		if str(id).begins_with("aijudge:"):
			db.cards.erase(id)

func put(g, p, id):
	return runner.put(g, p, id)

# The enemy (side 1) holds the attack token in its main phase.
func enemy_attacks_next(g):
	g.priority = 1
	g.players[1]["attack_token"] = true
	g.players[0]["attack_token"] = false

func test_normal_judges_its_attack_on_copies():
	var g = make_game()
	put(g, 1, unit("aijudge:a33", 3, 3))
	put(g, 1, unit("aijudge:e22", 2, 2, ["elusive"]))
	put(g, 0, unit("aijudge:w25", 2, 5))
	enemy_attacks_next(g)
	var normal = AIPlayer.new("midrange", "normal")
	var act = normal.choose(g, 1)
	check(normal.lookahead_runs > 0, "Normal plays its attack groups out on copies")
	var best = AIPlayer.new("midrange", "normal")._best_attack(g, 1, AIPlayer.NORMAL_ATTACK_PLANS)
	check(best != null and JSON.stringify(act) == JSON.stringify(best["action"]), "it attacks with the group the copies like best: %s" % str(act))
	check(g.apply(act), "the attack is legal")
	# Easy still attacks by the trade heuristic alone (it never plays copies out for its attack).
	var g2 = make_game()
	put(g2, 1, unit("aijudge:a33", 3, 3))
	put(g2, 0, unit("aijudge:w25", 2, 5))
	enemy_attacks_next(g2)
	var easy = AIPlayer.new("midrange", "easy")
	easy._prepare(g2, 1)
	easy._choose_normal(g2, 1)
	check(easy.lookahead_runs == 0, "Easy attacks by the heuristic, without copies")
	cleanup()
	completed = true

func test_normal_keeps_its_units_home_when_no_attack_pays():
	# A 1|1 against a 4|4 wall and a full enemy Nexus: no attack group leaves a better position than staying home.
	var g = make_game()
	put(g, 1, unit("aijudge:s11", 1, 1))
	put(g, 0, unit("aijudge:w44", 4, 4))
	enemy_attacks_next(g)
	var act = AIPlayer.new("midrange", "normal").choose(g, 1)
	check(act["type"] == "pass", "it passes instead of feeding its 1|1 to the wall: %s" % str(act))
	# An unblockable attack is always worth it.
	var g2 = make_game()
	var e = put(g2, 1, unit("aijudge:e22", 2, 2, ["elusive"]))
	put(g2, 0, unit("aijudge:w44", 4, 4))
	enemy_attacks_next(g2)
	var act2 = AIPlayer.new("midrange", "normal").choose(g2, 1)
	check(act2["type"] == "attack" and act2["attackers"].any(func(x): return x["attacker"] == e["uid"]), "the Elusive unit attacks: %s" % str(act2))
	cleanup()
	completed = true

func test_open_mana_is_read_from_public_things_only():
	var g = make_game()
	var normal = AIPlayer.new("midrange", "normal")
	g.players[0]["mana"] = 0
	g.players[0]["spell_mana"] = 0
	g.players[0]["hand"] = ["base:spark", "base:spark"]
	check(normal.trick_threat(g, 0)["chance"] == 0.0, "no open mana: no trick")
	g.players[0]["mana"] = 3
	g.players[0]["hand"] = []
	check(normal.trick_threat(g, 0)["chance"] == 0.0, "no cards in hand: no trick")
	g.players[0]["hand"] = ["base:spark", "base:spark"]
	var two = normal.trick_threat(g, 0)
	g.players[0]["hand"] = ["base:spark", "base:spark", "base:spark", "base:spark"]
	var four = normal.trick_threat(g, 0)
	check(four["chance"] > two["chance"] and two["chance"] > 0.0, "more cards in hand, more chance of a trick")
	check(four["bonus"] == Vector2i(2, 2), "3 open mana: a +2|+2 trick")
	g.players[0]["hand"] = ["base:recruit", "base:recruit", "base:recruit", "base:recruit"]
	check(normal.trick_threat(g, 0) == four, "which cards they are does not matter (hidden)")
	check(AIPlayer.new("midrange", "easy").trick_threat(g, 0)["chance"] == 0.0, "Easy walks into tricks")
	cleanup()
	completed = true

func test_attacks_and_blocks_respect_open_mana():
	# A 3|3 attacking into a 2|3 blocker wins the fight, unless a trick turns the blocker into a 4|5.
	var g = make_game()
	var att = put(g, 1, unit("aijudge:a33", 3, 3))
	put(g, 0, unit("aijudge:b23", 2, 3))
	enemy_attacks_next(g)
	var hard = AIPlayer.new("midrange", "hard")
	hard._prepare(g, 1)
	var group = [{"attacker": att["uid"]}]
	var closed = hard._attack_value(g, 1, group)
	g.players[0]["mana"] = 3
	g.players[0]["hand"] = ["base:spark", "base:spark", "base:spark", "base:spark"]
	var open = hard._attack_value(g, 1, group)
	check(open < closed, "the same attack is worth less into open mana and a full hand (%.2f < %.2f)" % [open, closed])
	# Blocks: a 3|3 blocking a 2|3 kills it and lives, unless the attacker's trick makes it a 4|5.
	var g2 = make_game()
	var a2 = put(g2, 1, unit("aijudge:b23", 2, 3))
	var b2 = put(g2, 0, unit("aijudge:a33", 3, 3))
	g2.priority = 1
	g2.players[1]["attack_token"] = true
	check(g2.apply({"type": "attack", "player": 1, "attackers": [{"attacker": a2["uid"]}]}), "the enemy attacks")
	var normal = AIPlayer.new("midrange", "normal")
	normal._prepare(g2, 0)
	check(int(normal._block_plan(g2, 0, "smart").get(a2["uid"], -1)) == b2["uid"], "with no open mana it takes the winning block")
	cleanup()
	completed = true

func test_blocks_weigh_what_the_rest_of_the_attack_leaves():
	# Two 8|8 attackers at 20 Nexus: unblocked they leave 4. A chump block with a 2|3 keeps the Nexus at 12, which is
	# worth far more than 8 points off a full Nexus, so it blocks (it let both through before).
	var g = make_game()
	var big1 = put(g, 1, unit("aijudge:g88", 8, 8))
	var big2 = put(g, 1, unit("aijudge:g88", 8, 8))
	var small = put(g, 0, unit("aijudge:b23", 2, 3))
	g.priority = 1
	g.players[1]["attack_token"] = true
	check(g.apply({"type": "attack", "player": 1, "attackers": [{"attacker": big1["uid"]}, {"attacker": big2["uid"]}]}), "two big attackers")
	for level in ["easy", "normal"]:
		var ai = AIPlayer.new("midrange", level)
		ai._prepare(g, 0)
		var plan = ai._block_plan(g, 0, "smart")
		check(plan.values().has(small["uid"]), "%s chump-blocks one of them: %s" % [level, str(plan)])
	# One 8|8 alone at 20 Nexus leaves 12: the 2|3 is not thrown away.
	var g2 = make_game()
	var lone = put(g2, 1, unit("aijudge:g88", 8, 8))
	var keep = put(g2, 0, unit("aijudge:b23", 2, 3))
	g2.priority = 1
	g2.players[1]["attack_token"] = true
	check(g2.apply({"type": "attack", "player": 1, "attackers": [{"attacker": lone["uid"]}]}), "one big attacker")
	var ai2 = AIPlayer.new("midrange", "normal")
	ai2._prepare(g2, 0)
	check(not ai2._block_plan(g2, 0, "smart").values().has(keep["uid"]), "one 8|8 at 20 Nexus: no chump block")
	cleanup()
	completed = true

# Thomas keeps the power fantasy: an enemy raised to Normal/Hard by a floor (enemy pressure, power dial) above the
# player's own Easy plays classic (the AI before round 1); a chosen Normal or Hard plays the newer AI.
func test_floor_raised_enemies_play_classic():
	var ui = make_ui(3)
	ui.game = null
	ui.profile["settings"]["ai_difficulty"] = "easy"
	var raised = ui.enemy_ai({"ai_floor": "normal"})
	check(raised.difficulty == "normal" and raised.classic, "Easy raised to Normal by a floor plays classic")
	check(not ui.enemy_ai({}).classic, "plain Easy is Easy")
	check(not ui.enemy_ai({"ai_level": "hard"}).classic, "a battle's own level is not a raise")
	ui.profile["settings"]["ai_difficulty"] = "normal"
	check(not ui.enemy_ai({"ai_floor": "normal"}).classic, "a chosen Normal plays the newer AI")
	var hard = ui.enemy_ai({"ai_floor": "hard"})
	check(hard.difficulty == "hard" and hard.classic, "Normal raised to Hard plays classic Hard")
	# classic Normal attacks by the heuristic (no copies) and reads no trick in open mana
	var g = make_game()
	put(g, 1, unit("aijudge:a33", 3, 3))
	put(g, 0, unit("aijudge:w25", 2, 5))
	enemy_attacks_next(g)
	var bot = AIPlayer.new("midrange", "normal")
	bot.classic = true
	bot._prepare(g, 1)
	bot._choose_normal(g, 1)
	check(bot.lookahead_runs == 0, "classic Normal attacks without copies")
	g.players[0]["mana"] = 3
	g.players[0]["hand"] = ["base:spark", "base:spark"]
	check(bot.trick_threat(g, 0)["chance"] == 0.0, "classic reads no trick")
	cleanup()
	completed = true
