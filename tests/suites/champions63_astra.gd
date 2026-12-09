extends "res://tests/suite.gd"
# The 12 new Astralab champions (2026-12-07, tools/champions63/astra_*.py): engine words Shackle (on_damaged carries
# the amount), Reliquary (op pass_equipment), Recur (dies to the top of the deck, comes back when drawn, trigger
# ally_recurs), Last Breath echoes, and each pack keyword doing its job. Every new starting deck plays an AI battle.

const STARTERS = ["astra_torment:starter_vexis", "astra_torment:starter_hollowmaw", "astra_torment:starter_seratha",
	"astra_torment:starter_dreadmaw", "astra_elight:starter_odile", "astra_elight:starter_benedikt",
	"astra_elight:starter_ysmeine", "astra_elight:starter_lumen", "astra_rev:starter_unburdened",
	"astra_rev:starter_null", "astra_rev:starter_orvanne", "astra_rev:starter_kethra"]

var _db = null

func _pdb():
	if _db == null:
		_db = runner.bundled_db()
	return _db

func _game():
	var g = Combat.new(_pdb(), 7)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	g.setup({"rules": Combat.RULES, "player": {"cards": filler}, "enemy": {"cards": filler}})
	g.apply({"type": "mulligan", "player": 0, "indices": []})
	g.apply({"type": "mulligan", "player": 1, "indices": []})
	for pl in g.players:
		pl["hand"] = []
		pl["gems"] = 10
		pl["mana"] = 10
	return g

func _put(g, p, id):
	var u = g.summon(p, id)
	g._resolve_events()
	return u

func _kill(g, u):
	u["doomed"] = true
	g._check_deaths()
	g._resolve_events()

func _play(g, id, target = -1):
	g.players[0]["hand"] = [id]
	g.players[0]["mana"] = 10
	g.priority = 0
	var ok = g.apply({"type": "play", "player": 0, "index": 0, "target": target})
	g._resolve_events()
	return ok

func test_shackle_hurts_its_own_nexus():
	var g = _game()
	var foe = _put(g, 1, "base:recruit")
	foe["health"] = 6
	_put(g, 0, "astra_torment:vexis")
	check(g.has_kw(foe, "astra_torment:shackle"), "Vexis shackles the strongest enemy follower")
	check(g.has_kw(foe, "cant_block"), "a Shackled unit can't block")
	var before = int(g.players[1]["nexus"])
	g.damage_unit(foe, 2, true)
	g._resolve_events()
	check(int(g.players[1]["nexus"]) == before - 2, "its Nexus takes the same damage: %d -> %d" % [before, g.players[1]["nexus"]])
	check(int(g.players[0]["counters"].get("shackled", 0)) >= 1, "counter shackled")
	check(str(g.error) == "", "no engine errors: %s" % g.error)
	completed = true

func test_reliquary_passes_equipment_on():
	var g = _game()
	var squire = _put(g, 0, "astra_elight:abbey_squire")
	var heir = _put(g, 0, "base:recruit")
	check(_play(g, "astra_elight:lightforged_mace", squire["uid"]), "equip the Mace")
	check(str(squire["equip"]) == "astra_elight:lightforged_mace", "the squire carries it")
	var power = int(heir["power"])
	_kill(g, squire)
	check(str(heir["equip"]) == "astra_elight:lightforged_mace", "the Mace passes to the strongest ally: %s" % [heir["equip"]])
	check(not g.players[0]["hand"].has("astra_elight:lightforged_mace"), "it did not stay in hand")
	check(int(heir["power"]) > power, "the heir gains power")
	check(int(g.players[0]["counters"].get("equipment_passed", 0)) == 1, "counter equipment_passed")
	check(str(g.error) == "", "no engine errors: %s" % g.error)
	completed = true

func test_recur_returns_on_the_next_draw():
	var g = _game()
	var u = _put(g, 0, "astra_rev:echo_sentinel")
	_put(g, 0, "astra_rev:orvanne")
	_kill(g, u)
	check(g.players[0]["deck"][0] == "astra_rev:echo_sentinel", "it goes on top of the deck")
	check(g.players[0]["recurring"].has("astra_rev:echo_sentinel"), "marked as recurring")
	var board = g.players[0]["board"].size()
	g.draw_card(0)
	g._resolve_events()
	check(g.players[0]["board"].size() == board + 1, "drawing it summons it")
	check(not g.players[0]["hand"].has("astra_rev:echo_sentinel"), "not into the hand")
	check(int(g.players[0]["counters"].get("recurs", 0)) == 1, "counter recurs")
	var back = g.players[0]["board"][-1]
	var printed = _pdb().cards["astra_rev:echo_sentinel"]
	check(int(back["power"]) == int(printed["power"]) + 1 and int(back["health"]) == int(printed["health"]) + 1, "Orvanne grants a Recurring ally +1|+1 (%d|%d)" % [back["power"], back["health"]])
	# Champions never recur.
	var champ = null
	for v in g.players[0]["board"]:
		if g.db.champion_kind(v["card"]) == g.db.champion_kind("astra_rev:orvanne"):
			champ = v   # one Orvanne in play (rules 5): the one already there
	if champ == null:
		champ = _put(g, 0, "astra_rev:orvanne")
	_kill(g, champ)
	check(g.players[0]["deck"][0] != "astra_rev:orvanne", "a champion does not recur")
	check(str(g.error) == "", "no engine errors: %s" % g.error)
	completed = true

func test_hymn_rising_costs_sing_a_crescendo():
	var g = _game()
	_put(g, 0, "astra_elight:choir_novice")
	check(_play(g, "astra_elight:canticle", g.players[0]["board"][0]["uid"]), "1-cost Hymn")
	check(_play(g, "astra_elight:cantor_of_the_order"), "2-cost Hymn")
	check(int(g.players[0]["counters"].get("verse", 0)) == 2, "two verses: %s" % g.players[0]["counters"].get("verse", 0))
	check(_play(g, "astra_elight:chorister_knight"), "3-cost Hymn")
	check(int(g.players[0]["counters"].get("crescendos", 0)) == 1, "three rising verses sing a Crescendo")
	check(int(g.players[0]["counters"].get("verse", 0)) == 0, "the verses start again")
	check(_play(g, "astra_elight:canticle", g.players[0]["board"][0]["uid"]), "a cheaper Hymn")
	check(int(g.players[0]["counters"].get("verse", 0)) == 1, "a cheaper Hymn starts the song again at one Verse")
	check(_play(g, "astra_elight:canticle", g.players[0]["board"][0]["uid"]), "the same cost again")
	check(int(g.players[0]["counters"].get("verse", 0)) == 2, "the same cost keeps the song going")
	check(str(g.error) == "", "no engine errors: %s" % g.error)
	completed = true

func test_contagion_spreads_at_round_start():
	var g = _game()
	for i in range(3):
		_put(g, 1, "base:recruit")["health"] = 5
	var mid = g.players[1]["board"][1]
	mid["power"] = 4
	_put(g, 0, "astra_torment:seratha")
	check(g.has_kw(mid, "astra_torment:contagion"), "Seratha infects the strongest enemy")
	runner.end_round(g)
	g._resolve_events()
	var infected = 0
	for u in g.players[1]["board"]:
		if g.has_kw(u, "astra_torment:contagion"):
			infected += 1
	check(infected == 3, "it spreads to both neighbours: %d" % infected)
	check(g.health_of(mid) < 5, "and hurts its carrier")
	check(str(g.error) == "", "no engine errors: %s" % g.error)
	completed = true

func test_unburden_cards_get_cheaper_in_hand():
	var g = _game()
	g.players[0]["hand"] = ["astra_rev:ash_pilgrim"]
	runner.end_round(g)
	g._resolve_events()
	var found = -1
	for id in g.players[0]["hand"]:
		if _pdb().base_of(id) == "astra_rev:ash_pilgrim":
			found = int(_pdb().cards[id]["cost"]) if _pdb().cards.has(id) else int(_pdb().card(id)["cost"])
	check(found == 1, "Unburden drops the cost by 1 each Round Start: %d" % found)
	check(int(g.players[0]["counters"].get("unburdened", 0)) >= 1, "counter unburdened")
	check(str(g.error) == "", "no engine errors: %s" % g.error)
	completed = true

func test_equivalence_evens_the_sides():
	var g = _game()
	_put(g, 0, "astra_rev:kethra_3")
	for i in range(3):
		_put(g, 1, "base:recruit")
	runner.end_round(g)
	g._resolve_events()
	check(g.players[1]["board"].size() == 1, "the bigger side loses its weakest units: %d left" % g.players[1]["board"].size())
	check(int(g.players[0]["counters"].get("weighed", 0)) == 2, "counter weighed")
	check(str(g.error) == "", "no engine errors: %s" % g.error)
	completed = true

func test_terror_stops_smaller_blockers():
	var g = _game()
	var maw = _put(g, 0, "astra_torment:dreadmaw")
	var small = _put(g, 1, "base:recruit")
	var big = _put(g, 1, "base:recruit")
	big["power"] = 9
	g.players[0]["attack_token"] = true
	g.priority = 0
	check(g.apply({"type": "attack", "player": 0, "attackers": [{"attacker": maw["uid"]}]}), "attack")
	g._resolve_events()
	check(g.has_kw(small, "cant_block"), "a weaker enemy can't block")
	check(not g.has_kw(big, "cant_block"), "a stronger enemy still can")
	check(str(g.error) == "", "no engine errors: %s" % g.error)
	completed = true

func test_beacon_lights_after_its_countdown():
	var g = _game()
	_put(g, 0, "astra_elight:lumen")
	var names = []
	for lm in g.players[0]["landmarks"]:
		names.append(lm["card"])
	check(names.has("astra_elight:unlit_beacon"), "Lumen plays an Unlit Beacon: %s" % [names])
	for i in range(3):
		runner.end_round(g)
		g._resolve_events()
	names = []
	for lm in g.players[0]["landmarks"]:
		names.append(lm["card"])
	check(names.has("astra_elight:lit_beacon"), "the Beacon is lit: %s" % [names])
	check(not names.has("astra_elight:unlit_beacon"), "the unlit one is gone")
	check(str(g.error) == "", "no engine errors: %s" % g.error)
	completed = true

func _deck(id):
	var out = []
	var cards = _pdb().decks[id]["cards"]
	for cid in cards:
		for i in range(int(cards[cid])):
			out.append(cid)
	return out

func test_every_new_starter_plays_a_battle():
	var finished = 0
	for i in range(STARTERS.size()):
		var mine = STARTERS[i]
		var theirs = STARTERS[(i + 5) % STARTERS.size()]
		check(_pdb().decks.has(mine), "deck %s loads" % mine)
		check(_deck(mine).size() == 20, "%s holds 20 cards" % mine)
		var g = Combat.new(_pdb(), 100 + i)
		g.setup({"rules": Combat.RULES, "player": {"cards": _deck(mine)}, "enemy": {"cards": _deck(theirs)}})
		var bots = [AIPlayer.new("midrange"), AIPlayer.new("midrange")]
		var steps = 0
		while g.phase != "over" and g.error == "" and steps < 3000:
			steps += 1
			var p = g.priority
			if g.phase == "mulligan":
				p = 0 if not g.players[0]["mulligan_done"] else 1
			if not g.choices.is_empty():
				p = int(g.choices[0].get("player", p))
			if not g.apply(bots[p].choose(g, p)):
				check(false, "%s: illegal AI action in %s" % [mine, g.phase])
				break
		check(g.error == "", "%s: no engine error (%s)" % [mine, g.error])
		if g.phase == "over":
			finished += 1
	check(finished >= STARTERS.size() - 1, "battles finish: %d of %d" % [finished, STARTERS.size()])
	completed = true
