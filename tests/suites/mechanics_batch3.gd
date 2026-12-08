extends "res://tests/suite.gd"
# New mechanics batch 3 (design-space champions, 2026-12-08), played through real cards: Signature Move (action
# "move", Ilyo), Snares set face down and sprung by the enemy (Brea; hidden from the AI's look-ahead), Unweave cancels
# the newest enemy spell on the stack (Cyrene), Veiled units come in face down and unveil at Round End (Maelis).
const Effects = preload("res://src/engine/effects.gd")
const X = "expansion1:"

var _bundled = null

func bdb():
	if _bundled == null:
		_bundled = runner.bundled_db()
	return _bundled

func game():
	var gm = Combat.new(bdb(), 7)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	gm.setup({"rules": Combat.RULES, "player": {"cards": filler}, "enemy": {"cards": filler}})
	gm.apply({"type": "mulligan", "player": 0, "indices": []})
	gm.apply({"type": "mulligan", "player": 1, "indices": []})
	for pl in gm.players:
		pl["hand"] = []
		pl["gems"] = 10
		pl["mana"] = 10
	return gm

func play(gm, p, id, target = -1):
	gm.players[p]["hand"] = [id]
	gm.priority = p
	return gm.apply({"type": "play", "player": p, "index": 0, "target": target})

func test_signature_move_once_a_round():
	var gm = game()
	play(gm, 0, X + "ilyo")
	gm.priority = 0
	var foe = runner.put(gm, 1, "base:recruit")
	var hp = gm.health_of(foe)
	check(gm.can_move(0), "Ilyo on board: the move is ready")
	check(gm.legal_actions(0).any(func(a): return a["type"] == "move"), "legal_actions lists it")
	var mana = gm.players[0]["mana"]
	check(gm.apply({"type": "move", "player": 0}), "move used")
	check(gm.players[0]["mana"] == mana - 1, "it cost 1 mana")
	check(gm.find_unit(foe["uid"]) == null or gm.health_of(foe) < hp, "Palm Strike hit the strongest enemy")
	check(not gm.can_move(0), "only once a round")
	check(int(gm.players[0]["counters"].get("moves", 0)) == 1, "moves counts")
	Effects.run_list(gm, [{"op": "extra_moves", "amount": 1}], {"player": 0, "source": -1})
	check(gm.can_move(0), "extra_moves gives another use this round")
	var g2 = game()
	check(not g2.can_move(0), "no move without the champion")
	completed = true

func test_snare_springs_on_the_enemy():
	var gm = game()
	check(play(gm, 0, X + "leech_pit"), "snare set")
	check(gm.players[0]["snares"].size() == 1 and gm.stack.is_empty(), "face down, not on the stack")
	check(gm.priority == 0, "setting a Snare keeps priority")
	play(gm, 1, X + "fog_lookout")
	gm._resolve_events()
	gm._check_deaths()
	check(gm.players[1]["board"].is_empty(), "the Leech Pit killed the unit the enemy played")
	check(gm.players[0]["snares"].is_empty(), "and is used up")
	check(int(gm.players[0]["counters"].get("snares_sprung", 0)) == 1, "sprung counts")
	# the AI's look-ahead copies never hold the other side's Snares
	var g2 = game()
	play(g2, 0, X + "bramble_snare")
	var ai = AIPlayer.new("midrange", "hard")
	g2.priority = 1
	var s = ai._simulate(g2, 1, {"type": "pass", "player": 1})
	check(s == null or s.players[0]["snares"].is_empty(), "look-ahead cannot see the player's Snares")
	check(g2.players[0]["snares"].size() == 1, "the real battle keeps them")
	completed = true

func test_unweave_cancels_the_newest_enemy_spell():
	var gm = game()
	var mine = runner.put(gm, 0, "base:recruit")
	# the enemy casts a slow damage spell; we answer with Snip the Thread
	var slow = ""
	for id in ["base:bolt", "base:spark"]:
		if gm.db.cards.has(id) and gm.card(id)["type"] == "spell" and gm.card(id).get("speed", "") in ["slow", "fast"]:
			slow = id
			break
	check(slow != "", "a test spell exists")
	gm.players[1]["hand"] = [slow]
	gm.priority = 1
	var c = gm.card(slow)
	var t = mine["uid"] if gm.needs_target(c) else -1
	check(gm.apply({"type": "play", "player": 1, "index": 0, "target": t}), "enemy spell on the stack")
	check(gm.stack.size() == 1, "waiting")
	gm.players[0]["hand"] = [X + "snip_the_thread"]
	gm.priority = 0
	check(gm.apply({"type": "play", "player": 0, "index": 0}), "Snip cast")
	check(gm.stack.is_empty(), "the enemy spell is gone")
	check(int(gm.players[0]["counters"].get("unwoven", 0)) == 1, "unwoven counts")
	completed = true

func test_veiled_comes_in_face_down_and_unveils():
	var gm = game()
	play(gm, 0, X + "masked_admiral")
	var u = gm.players[0]["board"][0]
	check(u["card"] == X + "veiled_figure" and u.get("veiled_card", "") == X + "masked_admiral", "face down")
	check(gm.power_of(u) == int(gm.card(X + "veiled_figure")["power"]), "the enemy sees the Veiled Figure's stats")
	gm.players[0]["mana"] = 4
	gm._end_round()
	var after = gm.find_unit(u["uid"])
	check(after != null and after["card"] == X + "masked_admiral", "unveiled at Round End with 4 spare mana")
	check(int(gm.players[0]["counters"].get("unveils", 0)) == 1, "unveils counts")
	var g2 = game()
	play(g2, 0, X + "masked_admiral")
	g2.players[0]["mana"] = 1
	g2._end_round()
	check(g2.players[0]["board"][0]["card"] == X + "veiled_figure", "not enough mana: stays veiled")
	completed = true
