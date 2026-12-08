extends "res://tests/suite.gd"
# New mechanics batch 1 (design-space champions, 2026-12-08): the Regalia (Combat.regalia, op regalia, condition
# holds_regalia: the holder draws 1 more at Round Start, striking the holder's Nexus takes it), op ripen (stacks,
# countdowns and champion level counters go up), op coalesce (three copies of a follower merge into one), op reprise
# (a spell cast this battle returns as a Fleeting copy; players.spent_spells), values countdown and hand_distinct.
const Effects = preload("res://src/engine/effects.gd")

func game():
	var gm = Combat.new(db, 7)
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

func run(gm, list, p = 0, source = -1):
	Effects.run_list(gm, list, {"player": p, "source": source})
	gm._check_deaths()

func test_regalia_draws_and_changes_hands():
	var gm = game()
	check(gm.regalia == -1, "nobody holds the crown at first")
	run(gm, [{"op": "regalia"}])
	check(gm.regalia == 0, "claimed")
	check(Effects.condition(gm, {"type": "holds_regalia"}, {"player": 0}), "holds_regalia (own)")
	check(Effects.condition(gm, {"type": "holds_regalia", "side": "enemy"}, {"player": 1}), "holds_regalia (enemy side)")
	var before = gm.players[0]["hand"].size()
	var foe_before = gm.players[1]["hand"].size()
	gm._start_round()
	check(gm.players[0]["hand"].size() == before + 2, "the holder draws 2 (%d)" % gm.players[0]["hand"].size())
	check(gm.players[1]["hand"].size() == foe_before + 1, "the other side draws 1")
	check(int(gm.players[0]["counters"].get("regalia_rounds", 0)) == 1, "regalia_rounds counts")
	# the enemy strikes the holder's Nexus and takes the crown
	var gm2 = game()
	run(gm2, [{"op": "regalia"}])
	var a = runner.put(gm2, 1, "base:recruit")
	gm2.players[0]["attack_token"] = false
	gm2.players[1]["attack_token"] = true
	gm2.priority = 1
	check(gm2.apply({"type": "attack", "player": 1, "attackers": [{"attacker": a["uid"]}]}), "enemy attacks")
	gm2.apply({"type": "block", "player": 0, "blocks": {}})
	for i in range(6):
		if gm2.phase == "main" and gm2.attacks.is_empty():
			break
		gm2.apply({"type": "pass", "player": gm2.priority})
	check(gm2.regalia == 1, "striking the holder's Nexus takes the Regalia (%d)" % gm2.regalia)
	check(int(gm2.players[1]["counters"].get("regalia_claims", 0)) == 1, "regalia_claims counts for the taker")
	var cl = gm2.clone()
	check(cl.regalia == 1, "the crown is copied with the battle")
	completed = true

func test_ripen_grows_stacks_countdowns_and_level_counters():
	var gm = game()
	var u = runner.put(gm, 0, "base:recruit")
	gm.add_stacks(u, "wither", 0)
	u["stacks"]["bloom"] = 2
	var l = gm.place_landmark(0, "base:pyre")
	gm.events.clear()
	run(gm, [{"op": "ripen"}])
	check(gm.stacks_of(u, "bloom") == 3, "a stacking keyword gets 1 more (%d)" % gm.stacks_of(u, "bloom"))
	check(l["countdown"] == 1, "the countdown advances (%d)" % l["countdown"])
	check(int(gm.players[0]["counters"].get("ripens", 0)) == 1, "ripens counts")
	completed = true

func test_coalesce_merges_three_copies():
	var gm = game()
	var a = runner.put(gm, 0, "base:recruit")
	var b = runner.put(gm, 0, "base:recruit")
	run(gm, [{"op": "coalesce", "target": "self"}], 0, b["uid"])
	check(gm.players[0]["board"].size() == 2, "two copies are not enough")
	var c3 = runner.put(gm, 0, "base:recruit")
	run(gm, [{"op": "coalesce", "target": "self"}], 0, c3["uid"])
	check(gm.players[0]["board"].size() == 1, "three copies merge into one (%d)" % gm.players[0]["board"].size())
	check(gm.find_unit(c3["uid"]) != null and gm.power_of(c3) == 6 and gm.health_of(c3) == 3, "the stats add up (%d|%d)" % [gm.power_of(c3), gm.health_of(c3)])
	check(int(gm.players[0]["counters"].get("coalesced", 0)) == 1, "coalesced counts")
	completed = true

func test_reprise_returns_a_spent_spell():
	var gm = game()
	var foe = runner.put(gm, 1, "base:recruit")
	foe["health"] = 5
	gm.players[0]["hand"] = ["base:spark"]
	gm.priority = 0
	check(gm.apply({"type": "play", "player": 0, "index": 0, "target": foe["uid"]}), "cast Spark")
	check(gm.players[0].get("spent_spells", []) == ["base:spark"], "the cast is remembered")
	run(gm, [{"op": "reprise", "amount": 1}])
	check(gm.players[0]["hand"].size() == 1 and gm.db.is_fleeting(gm.players[0]["hand"][0]), "a Fleeting copy comes back")
	check(gm.card(gm.players[0]["hand"][0])["cost"] == 0, "it costs 1 less")
	check(gm.players[0]["spent_spells"].is_empty(), "each cast is Reprised once")
	run(gm, [{"op": "reprise"}])
	check(gm.players[0]["hand"].size() == 1, "nothing left to Reprise")
	completed = true

func test_countdown_and_hand_distinct_values():
	var gm = game()
	var l = gm.place_landmark(0, "base:pyre")
	check(Effects.value(gm, {"countdown": "self"}, {"player": 0, "source": l["uid"]}) == 2, "countdown of the source landmark")
	check(Effects.value(gm, {"countdown": "self"}, {"player": 0, "source": -1}) == -1, "no landmark: -1")
	gm.players[0]["hand"] = ["base:recruit", "base:recruit", "base:spark"]
	var sub = ""
	for s in gm.card("base:recruit").get("subtypes", []):
		sub = s
	if sub != "":
		check(Effects.value(gm, {"hand_distinct": sub}, {"player": 0}) == 1, "copies of one card count once")
	completed = true
