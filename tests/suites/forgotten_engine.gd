extends "res://tests/suite.gd"
# The Forgotten One (2026-12-09; tools/champions63/forgotten.py, forgotten_home.py), played through real cards:
# Spots spring on the unit that arrives, Shy units never attack, the Notebook writes down enemy keywords and Antidote
# takes them away, Tamlin snaps into Grimlin, Evelune grows up keeping what she learned, and the Lab Bench move.
const X = "forgotten:"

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

# Player p plays hand[index] (the hand is set to `hand`) and the stack resolves.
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

func test_spot_springs_on_the_next_arrival():
	var gm = game()
	check(gm.spot_positions(1, "next_empty") == [0], "the enemy's next spot is position 0")
	gm.mark_spot(0, 1, 0, X + "wet_floor")
	check(gm.players[1]["spots"].size() == 1, "the mark waits on the empty spot")
	play(gm, ["base:recruit"], 1)
	var u = gm.players[1]["board"][0]
	check(gm.keywords_of(u).has(X + "wet_floor"), "the arriving unit stepped on it: %s" % str(gm.keywords_of(u)))
	check(int(gm.players[0]["counters"].get("spots_sprung", 0)) == 1, "spots_sprung counts for the marker")
	check(gm.players[1]["spots"].is_empty(), "a sprung mark is gone")
	completed = true

func test_spot_on_a_standing_unit_springs_at_once():
	var gm = game()
	play(gm, ["base:recruit"], 1)
	gm.mark_spot(0, 1, 0, X + "bleach")
	check(gm.keywords_of(gm.players[1]["board"][0]).has(X + "bleach"), "marked under a unit: springs now")
	check(not gm.players[1].has("spots") or gm.players[1]["spots"].is_empty(), "nothing left waiting")
	completed = true

func test_kept_spot_stays():
	var gm = game()
	gm.mark_spot(0, 1, 0, X + "polish", true)
	play(gm, ["base:recruit"], 1)
	check(gm.players[1]["spots"].size() == 1, "a kept mark stays after it springs")
	completed = true

func test_juleth_marks_the_enemy_side():
	var gm = game()
	play(gm, [X + "juleth"])
	var marks = gm.players[1].get("spots", []).size()
	check(marks >= 1, "Juleth marked a spot when summoned (%d)" % marks)
	completed = true

func test_shy_never_attacks():
	var gm = game()
	play(gm, [X + "emberlyn"])
	var em = null
	for u in gm.players[0]["board"]:
		if base_card(gm, u) == X + "emberlyn":
			em = u
	check(em != null, "Emberlyn is on the board")
	check(not gm.can_be_attacker(em), "Shy: Emberlyn can't attack")
	var dogs = 0
	for u in gm.players[0]["board"]:
		if u != em and gm.can_be_attacker(u):
			dogs += 1
	check(dogs >= 1, "her dogs can (%d)" % dogs)
	completed = true

func test_notebook_and_antidote():
	var gm = game()
	gm.players[0]["counters"]["notebook_open"] = 1
	play(gm, ["base:recruit"], 1)
	var foe = gm.players[1]["board"][0]
	foe["keywords"].append("elusive")
	gm.study(0, foe)
	check(gm.players[0]["notebook"].has("elusive"), "Elusive written in the Notebook")
	check(int(gm.players[0]["counters"].get("studied", 0)) >= 1, "studied counts")
	play(gm, [X + "lab_assistant"])
	var mine = gm.players[0]["board"][0]
	check(gm.studied_gifts(0, mine).has("elusive"), "the Notebook can hand Elusive to an ally")
	check(not gm.studied_gifts(0, mine).has(X + "insisted"), "harmful keywords are never handed out")
	mine["keywords"].append(X + "antidote")
	gm._antidote_pair(mine, foe)
	check(not gm.keywords_of(foe).has("elusive"), "Antidote took the studied keyword away")
	check(int(gm.players[0]["counters"].get("antidotes", 0)) == 1, "antidotes counts")
	completed = true

func test_tamlin_snaps_into_grimlin():
	var gm = game()
	play(gm, [X + "tamlin"])
	play(gm, ["base:recruit"], 1)
	var tam = gm.players[0]["board"][0]
	check(base_card(gm, tam) == X + "tamlin", "one enemy play: still Tamlin")
	play(gm, ["base:recruit"], 1)
	tam = gm.players[0]["board"][0]
	check(base_card(gm, tam) == X + "grimlin", "two enemy plays: Grimlin (%s)" % base_card(gm, tam))
	check(int(gm.players[0]["counters"].get("tam_snaps", 0)) == 1, "a snap counts toward his level-up")
	completed = true

func test_evelune_grows_up_and_keeps_her_lessons():
	var gm = game()
	var ev = gm.summon(0, X + "evelune")
	ev["keywords"].append("quick_attack")
	gm.transform(ev, X + "evelune_2", true)
	check(base_card(gm, ev) == X + "evelune_2", "she grew up")
	check(gm.keywords_of(ev).has("quick_attack"), "and kept what she learned: %s" % str(gm.keywords_of(ev)))
	var other = gm.summon(0, "base:recruit")
	other["keywords"].append("quick_attack")
	gm.transform(other, X + "evelune_2")
	check(not gm.keywords_of(other).has("quick_attack"), "a plain transform still drops old keywords")
	completed = true

func test_lab_bench_move():
	var gm = game()
	gm.players[0]["notebook"] = ["elusive"]
	play(gm, [X + "professor"])
	play(gm, ["base:recruit"])
	gm.priority = 0
	gm.players[0]["mana"] = 5
	check(gm.can_move(0), "the Professor's Lab Bench can be used")
	var has_move = false
	for a in gm.legal_actions(0):
		if a.get("type", "") == "move":
			has_move = true
	check(has_move, "legal_actions lists the move")
	check(gm.apply({"type": "move", "player": 0}), "move applied")
	var follower = null
	for u in gm.players[0]["board"]:   # the strongest follower (the Professor also brings a Lab Assistant, 2026-12-10)
		if not gm.is_champion(u) and gm.keywords_of(u).has("elusive"):
			follower = u
	check(follower != null, "a follower got a Notebook keyword")
	completed = true
