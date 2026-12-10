extends "res://tests/suite.gd"
# Design-space champions, batch 2 (2026-12-08; tools/champions63/hilde, orsolya, merrit, dace, raskol, aurick, ondine,
# wilmot, ivo), played through real cards: Crew frees a siege engine, Partners join, Kindred wake, Edgeplay pays only
# from an edge, a Terrain buries the old one, Harmonize, Amalgam, Bide and Surge with Spill over.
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

# Plays hand[index] (the hand is set to `hand`) and lets the stack resolve.
func play(gm, hand, index = 0, target = -1):
	gm.players[0]["hand"] = hand.duplicate()
	gm.priority = 0
	var ok = gm.apply({"type": "play", "player": 0, "index": index, "target": target})
	for i in range(6):
		if gm.stack.is_empty():
			break
		gm.apply({"type": "pass", "player": gm.priority})
	return ok

func names(gm, p = 0):
	var out = []
	for u in gm.players[p]["board"]:
		out.append(gm.db.base_of(gm.db.strip_mods(u["card"])))
	return out

func test_crew_frees_a_siege_engine():
	var gm = game()
	check(play(gm, [X + "battering_ram"]), "engine played")
	var ram = gm.players[0]["board"][0]
	check(ram["keywords"].has("immobile"), "unmanned: Immobile")
	play(gm, [X + "deck_crewman"])
	check(not ram["keywords"].has("immobile"), "crewed: can fight (%s)" % str(ram["keywords"]))
	check(int(gm.players[0]["counters"].get("crewed", 0)) >= 1, "crewed counts")
	completed = true

func test_partners_join():
	var gm = game()
	play(gm, [X + "anvil_twin"])
	play(gm, [X + "hammer_twin"])
	check(names(gm) == [X + "anvil_twin"], "the pair became one: %s" % str(names(gm)))
	check(gm.power_of(gm.players[0]["board"][0]) == 2 + 3, "with both Powers")
	check(int(gm.players[0]["counters"].get("fused", 0)) == 1, "fused counts")
	completed = true

func test_kindred_wake():
	var gm = game()
	play(gm, [X + "dozing_fawn"])
	play(gm, [X + "dozing_fawn"])
	check(names(gm) == [X + "waking_stag"], "two fawns woke as a stag: %s" % str(names(gm)))
	completed = true

func test_edgeplay_only_from_an_edge():
	var gm = game()
	gm.players[0]["deck"] = ["base:recruit", "base:recruit", "base:recruit"]
	play(gm, ["base:recruit", X + "pit_dealer", "base:recruit"], 1)
	check(gm.players[0]["hand"].size() == 2, "middle: no draw")
	play(gm, [X + "pit_dealer", "base:recruit", "base:recruit"], 0)
	check(gm.players[0]["hand"].size() == 3, "edge: drew 1 (%d)" % gm.players[0]["hand"].size())
	completed = true

func test_terrain_buries_the_old():
	var gm = game()
	play(gm, [X + "frozen_tundra"])
	play(gm, [X + "glacier_field"])
	check(gm.players[0]["landmarks"].size() == 1, "one Terrain left")
	completed = true

func test_harmonize_amalgam_bide():
	var gm = game()
	play(gm, [X + "call_and_answer"])
	check(names(gm) == [X + "shanty_crew"], "two Tenors harmonized into a Shanty Crew: %s" % str(names(gm)))
	var g2 = game()
	# rules 6: Amalgam 3 takes what is there (tests/suites/design_space_fixes.gd has the older rule)
	g2.players[0]["dead"] = [X + "vat_rat", X + "acid_spitter"]
	play(g2, [X + "into_the_vat"])
	check(names(g2) == [X + "vat_amalgam"], "Amalgam 3 with 2 dead: the two became one")
	var pw = func(id): return int(g2.card(X + id).get("power", 0))
	check(g2.power_of(g2.players[0]["board"][0]) == pw.call("vat_amalgam") + pw.call("vat_rat") + pw.call("acid_spitter"), "with all their Power")
	check(g2.players[0]["dead"].is_empty(), "the graveyard is used up")
	var g3 = game()
	play(g3, [X + "wait_for_it"])
	g3._start_round()
	check(names(g3).is_empty(), "the Golem waits")
	g3._start_round()
	check(names(g3) == [X + "slumbering_golem"], "then wakes for free")
	completed = true

func test_surge_and_spill_over():
	var gm = game()
	gm.players[0]["deck"] = ["base:recruit"]
	gm.players[0]["mana"] = 6
	play(gm, [X + "boiler_knight"])
	check(gm.players[0]["mana"] == 0, "Surge paid 2 more (%d left)" % gm.players[0]["mana"])
	check(names(gm).size() == 2 and gm.players[0]["deck"].size() == 1, "the Surge spilled a copy of the recruit; the deck keeps it")
	var g2 = game()
	g2.players[0]["deck"] = ["base:recruit"]
	g2.players[0]["mana"] = 4
	play(g2, [X + "boiler_knight"])
	check(names(g2).size() == 1 and g2.players[0]["deck"].size() == 1, "no mana for Surge: no spill")
	completed = true
