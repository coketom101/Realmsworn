extends "res://tests/suite.gd"
# The Forgotten One buffs (2026-12-10, thread "Strengthen The Forgotten One champions"; Thomas: as strong as the
# standard champions or stronger, buffs only): Evander always joins Tad at level 2, Drystan's Old Hand makes a Lesson
# instead of drawing, Jalena's point lands on the enemy Nexus, Jarek's own shields count toward his level-up, and the
# Professor brings a Lab Assistant and fumes the enemy board.
const X = "forgotten:"

var _bundled = null

func bdb():
	if _bundled == null:
		_bundled = runner.bundled_db()
	return _bundled

func game():
	var gm = Combat.new(bdb(), 11)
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

func play(gm, hand, p = 0, index = 0, target = -1):
	gm.players[p]["hand"] = hand.duplicate()
	gm.priority = p
	var ok = gm.apply({"type": "play", "player": p, "index": index, "target": target})
	for i in range(6):
		if gm.stack.is_empty():
			break
		gm.apply({"type": "pass", "player": gm.priority})
	return ok

func base_card(gm, u):
	return gm.db.base_of(gm.db.strip_mods(u["card"]))

func cards_on_board(gm, p):
	return gm.players[p]["board"].map(func(u): return base_card(gm, u))

func test_evander_always_joins_tad():
	var gm = game()
	gm.summon(0, X + "tad_2")
	check(not cards_on_board(gm, 0).has(X + "evander"), "no Evander on the board at the start")
	gm._settle()
	var board = cards_on_board(gm, 0)
	check(board.has(X + "megabuild"), "Evander was summoned, joined Tad and Tad levelled up (%s)" % str(board))
	check(not board.has(X + "evander") and not board.has(X + "tad_2"), "both went into the Megabuild")
	completed = true

func test_old_hand_makes_a_lesson():
	var gm = game()
	gm.summon(0, X + "drystan_3")
	var deck = gm.players[0]["deck"].size()
	play(gm, [X + "lesson_courage"])
	var lessons = gm.players[0]["hand"].filter(func(id): return gm.card(id).get("subtypes", []).has("lesson"))
	check(lessons.size() == 1, "a new Lesson in hand: %s" % str(gm.players[0]["hand"]))
	check(gm.players[0]["deck"].size() == deck, "nothing was drawn from the deck")
	completed = true

func test_jalena_point_hits_the_nexus():
	var gm = game()
	gm.summon(0, X + "jalena")
	gm.players[0]["board"] = gm.players[0]["board"].filter(func(u): return base_card(gm, u) == X + "jalena")
	var foe = gm.summon(1, "base:recruit")
	gm.add_stacks(foe, X + "insisted", 1)
	var nexus = int(gm.players[1]["nexus"])
	play(gm, ["base:bolt"], 0, 0, foe["uid"])
	check(gm.find_unit(foe["uid"]) == null, "the Insisted enemy died")
	check(int(gm.players[1]["nexus"]) == nexus - 2, "her point landed on the enemy Nexus (%d -> %d)" % [nexus, int(gm.players[1]["nexus"])])
	completed = true

func test_jarek_counts_his_own_shields():
	var gm = game()
	gm.summon(0, X + "jarek")
	gm.summon(0, "base:recruit")
	var before = int(gm.players[0]["counters"].get("shields", 0))
	gm._end_round()
	check(int(gm.players[0]["counters"].get("shields", 0)) == before + 1, "his Round Start Barrier counts as a Shield")
	completed = true

func test_professor_brings_an_assistant_and_fumes():
	var gm = game()
	var foe = gm.summon(1, "base:recruit")
	var hp = gm.health_of(foe)
	play(gm, [X + "professor"])
	check(cards_on_board(gm, 0).has(X + "lab_assistant"), "When summoned: a Lab Assistant (%s)" % str(cards_on_board(gm, 0)))
	gm._end_round()
	var after = gm.find_unit(foe["uid"])
	check(after == null or gm.health_of(after) < hp, "Round Start: the enemy took fume damage")
	completed = true

func test_tad_brings_evander_when_he_levels():
	var gm = game()
	var t = gm.summon(0, X + "tad")
	gm._settle()
	gm.players[0]["counters"]["gizmos"] = 4
	gm._settle()
	check(cards_on_board(gm, 0).has(X + "tad_2") or cards_on_board(gm, 0).has(X + "megabuild"), "Tad levelled up")
	gm._settle()   # the next action: the fused Tad levels again
	var board = cards_on_board(gm, 0)
	check(board.has(X + "megabuild"), "Tad levelled, Evander joined him and they formed the Megabuild by the next action (%s)" % str(board))
	completed = true
