extends "res://tests/suite.gd"
# Design-space champions, batch 1 (2026-12-08; tools/champions63/aurenne, mabyn, hettle, kragmaw, sorrel, halja,
# pascal): Bane kills what it strikes, Ruin N kills the N weakest enemy followers on attack, three Coalesce copies
# merge into a bigger creature, a Chronicle tells three chapters, Halja's Fivefold Key wins with five different Key
# Shards in hand, and Pascal's Reprise discount rule.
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

func play(gm, id, target = -1):
	gm.players[0]["hand"] = [id]
	gm.priority = 0
	var ok = gm.apply({"type": "play", "player": 0, "index": 0, "target": target})
	for i in range(6):
		if gm.stack.is_empty():
			break
		gm.apply({"type": "pass", "player": gm.priority})
	return ok

func fight(gm, attacker_uid, blocks = {}):
	gm.players[0]["attack_token"] = true
	gm.priority = 0
	check(gm.apply({"type": "attack", "player": 0, "attackers": [{"attacker": attacker_uid}]}), "attack declared")
	gm.apply({"type": "block", "player": 1, "blocks": blocks})
	for i in range(8):
		if gm.phase == "main" and gm.attacks.is_empty():
			break
		gm.apply({"type": "pass", "player": gm.priority})

func ctr(gm, name):
	return int(gm.players[0]["counters"].get(name, 0))

func test_bane_kills_the_unit_it_strikes():
	var gm = game()
	var toad = runner.put(gm, 0, X + "toxic_toad")
	var big = runner.put(gm, 1, "base:recruit")
	big["power"] = 0
	big["health"] = 20
	fight(gm, toad["uid"], {str(toad["uid"]): big["uid"]})
	check(gm.find_unit(big["uid"]) == null, "a 20-Health blocker struck by Bane dies")
	check(ctr(gm, "bane_kills") == 1, "bane_kills counts (%d)" % ctr(gm, "bane_kills"))
	completed = true

func test_ruin_kills_the_weakest_enemy_followers():
	var gm = game()
	var k = runner.put(gm, 0, X + "kragmaw_2")
	check(gm.stacks_of(k, X + "ruin") == 2, "the Unmaker prints Ruin 2 (%d)" % gm.stacks_of(k, X + "ruin"))
	var small = runner.put(gm, 1, "base:recruit")
	var mid = runner.put(gm, 1, "base:recruit")
	var strong = runner.put(gm, 1, "base:recruit")
	small["power"] = 1
	mid["power"] = 2
	strong["power"] = 9
	fight(gm, k["uid"])
	check(gm.find_unit(small["uid"]) == null and gm.find_unit(mid["uid"]) == null, "the two weakest died")
	check(gm.find_unit(strong["uid"]) != null, "the strongest is left")
	check(ctr(gm, "ruined") == 2, "ruined counts (%d)" % ctr(gm, "ruined"))
	completed = true

func test_three_moss_sprouts_coalesce_into_a_hulk():
	var gm = game()
	for i in range(3):
		play(gm, X + "moss_sprout")
	var board = gm.players[0]["board"]
	check(board.size() == 1, "three sprouts became one (%d)" % board.size())
	if board.size() == 1:
		check(gm.db.base_of(board[0]["card"]) == X + "moss_hulk", "it is a Moss Hulk (%s)" % board[0]["card"])
		check(gm.power_of(board[0]) >= 5, "the stats added up (%d)" % gm.power_of(board[0]))
	check(ctr(gm, "coalesced") == 1, "coalesced counts")
	completed = true

func test_a_chronicle_tells_three_chapters():
	var gm = game()
	gm.players[0]["deck"] = ["base:recruit", "base:recruit", "base:recruit", "base:recruit"]
	play(gm, X + "tale_of_the_wandering_star")
	# Mabyn rework (2026-12-10): Chapter I summons a Moon Acolyte (it drew 1 before).
	var acolytes = gm.players[0]["board"].filter(func(x): return gm.db.base_of(x["card"]) == X + "moon_acolyte")
	check(acolytes.size() == 1, "Chapter I summons a Moon Acolyte (%d)" % acolytes.size())
	var u = acolytes[0] if not acolytes.is_empty() else runner.put(gm, 0, "base:recruit")
	var before = gm.power_of(u)
	gm._start_round()
	check(gm.power_of(u) == before + 2, "Chapter II grants the strongest ally +2|+2 (%d)" % gm.power_of(u))
	gm._start_round()
	var stars = gm.players[0]["board"].filter(func(x): return gm.db.base_of(x["card"]) == X + "starwatcher")
	check(stars.size() == 1, "the Final Chapter summons a Starwatcher")
	check(ctr(gm, "chronicles") == 1, "chronicles counts (%d)" % ctr(gm, "chronicles"))
	completed = true

func test_five_different_key_shards_win():
	var gm = game()
	gm.players[0]["powers"] = [X + "power_the_fivefold_key"]
	gm.players[0]["hand"] = [X + "shard_of_rime", X + "shard_of_embers", X + "shard_of_stone", X + "shard_of_gales",
		X + "shard_of_rime"]
	gm._fire_powers(0, "round_end", {})
	gm._resolve_events()
	check(gm.winner == -1, "four different shards do not win")
	gm.players[0]["hand"].append(X + "shard_of_night")
	check(Effects.value(gm, {"hand_distinct": "keyshard"}, {"player": 0}) == 5, "five different shards in hand")
	gm.create_in_hand(0, "base:spark")
	gm._resolve_events()
	gm._check_winner()
	check(gm.winner == 0, "creating a card with five shards in hand wins (%d)" % gm.winner)
	completed = true

func test_reprise_discount_counter_makes_copies_cheaper():
	var gm = game()
	gm.players[0]["counters"]["reprise_discount"] = 1
	gm.players[0]["spent_spells"] = [X + "wave_crash"]   # rules 6: Reprise spells such as Shout for More never come back
	Effects.run_list(gm, [{"op": "reprise", "pick": "last"}], {"player": 0, "source": -1})
	check(gm.players[0]["hand"].size() == 1, "a copy came back")
	if gm.players[0]["hand"].size() == 1:
		var id = gm.players[0]["hand"][0]
		check(int(gm.card(id)["cost"]) == 1, "it costs 1 less (%d)" % int(gm.card(id)["cost"]))
	completed = true
