extends "res://tests/suite.gd"
# The 63 new champions, batch 3 (tools/champions63/b4-b7, 2026-12-07): the kits do what their cards say. Storm spells
# repeat once per other spell this round, the Rite of Unmaking wins when its Countdown ends, Bramble keeps his feeding
# for the adventure, Redline stuns at the next Round Start, and Ambrel wins at 12 different cards.
const Effects = preload("res://src/engine/effects.gd")

var _bundled = null

func bdb():
	if _bundled == null:
		_bundled = runner.bundled_db()
	return _bundled

func game(d):
	var gm = Combat.new(d, 7)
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

func test_storm_repeats_once_per_other_spell():
	var gm = game(bdb())
	var foe = runner.put(gm, 1, "base:recruit")
	foe["health"] = 30
	check(play(gm, "expansion1:static_charge", foe["uid"]), "cast the first Static Charge")
	check(gm.health_of(foe) == 29, "the first spell this round deals 1 (%d)" % gm.health_of(foe))
	gm.players[0]["mana"] = 10
	check(play(gm, "expansion1:static_charge", foe["uid"]), "cast the second")
	check(gm.health_of(foe) == 27, "the second spell storms once: 2 more (%d)" % gm.health_of(foe))
	gm.players[0]["counters"]["spells_cast_round"] = 9
	gm.players[0]["mana"] = 10
	check(play(gm, "expansion1:static_charge", foe["uid"]), "cast a third")
	check(gm.health_of(foe) == 23, "Storm stops at 3 repeats: 4 more (%d)" % gm.health_of(foe))
	check(str(gm.error) == "", "no engine errors: %s" % gm.error)
	completed = true

func test_rite_of_unmaking_wins_when_it_completes():
	var gm = game(bdb())
	var l = gm.place_landmark(0, "expansion1:rite_of_unmaking")
	check(l != null and l["countdown"] == 12, "the Rite starts at Countdown 12")
	Effects.run_list(gm, [{"op": "advance_countdown", "target": "all_ally_landmarks", "amount": 11}],
		{"player": 0, "source": -1})
	gm._resolve_events()
	check(gm.winner == -1, "one step left, nobody has won")
	Effects.run_list(gm, [{"op": "advance_countdown", "target": "all_ally_landmarks", "amount": 1}],
		{"player": 0, "source": -1})
	gm._resolve_events()
	check(gm.winner == 0, "the completed Rite wins the game (winner %d)" % gm.winner)
	completed = true

func test_bramble_keeps_his_feeding_for_the_adventure():
	var gm = game(bdb())
	gm.players[0]["persist"]["counters"]["bramble_growth"] = 3
	check(play(gm, "expansion1:fen"), "play Fen")
	gm._resolve_events()
	var bramble = null
	for u in gm.players[0]["board"]:
		if u["card"] == "expansion1:bramble":
			bramble = u
	check(bramble != null, "Fen summoned Bramble")
	if bramble != null:
		check(gm.power_of(bramble) == 5 and gm.health_of(bramble) == 5,
			"Bramble came in with the 3 feedings of the adventure (%d|%d)" % [gm.power_of(bramble), gm.health_of(bramble)])
		gm.players[0]["mana"] = 10
		check(play(gm, "expansion1:honeycomb"), "feed him twice")
		check(gm.power_of(bramble) == 7, "he grew now (%d)" % gm.power_of(bramble))
	check(int(gm.players[0]["persist"]["counters"]["bramble_growth"]) == 5, "and the adventure remembers 5")
	completed = true

func test_redline_stuns_next_round_unless_it_killed():
	var gm = game(bdb())
	var a = runner.put(gm, 0, "base:recruit")
	var b = runner.put(gm, 0, "base:recruit")
	check(play(gm, "expansion1:overclock_lever", a["uid"]), "Overclock an ally")
	check(gm.power_of(a) == 4, "its Power doubled this round (%d)" % gm.power_of(a))
	check(gm.has_kw(a, "expansion1:redline"), "it has Redline")
	Effects.run_list(gm, [{"op": "grant_keyword", "target": "chosen", "keyword": "expansion1:redline",
		"duration": "permanent"}], {"player": 0, "source": -1, "target": b["uid"]})
	gm._queue_unit(b, "on_kill", {})
	gm._resolve_events()
	check(not gm.has_kw(b, "expansion1:redline"), "a kill ends Redline")
	gm._start_round()
	gm._resolve_events()
	check(a["stunned"] and not gm.has_kw(a, "expansion1:redline"), "the next Round Start stuns it and Redline ends")
	check(not b["stunned"], "the one that killed is not Stunned")
	completed = true

func test_ambrel_wins_at_twelve_different_cards():
	var gm = game(bdb())
	var am = runner.put(gm, 0, "expansion1:ambrel_2")
	gm.players[0]["counters"]["different_cards"] = 11
	check(play(gm, "base:recruit"), "play an eleventh... twelfth different card")
	gm._resolve_events()
	check(gm.winner == 0, "Ambrel's collection is complete (winner %d)" % gm.winner)
	completed = true
