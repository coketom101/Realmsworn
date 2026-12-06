extends "res://tests/suite.gd"
# Every champion has its own champion spell in its starting deck (gameplay overhaul, Thomas 2026-12-06; the 67 new
# ones come from tools/champion_spells_batch2.py), every champion spell can be played on a plain board, and casting
# it calls its champion (Combat._champion_spell).

func _game(d):
	var gm = Combat.new(d, 7)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	gm.setup({"player": {"cards": filler}, "enemy": {"cards": filler}})
	gm.apply({"type": "mulligan", "player": 0, "indices": []})
	gm.apply({"type": "mulligan", "player": 1, "indices": []})
	for pl in gm.players:
		pl["hand"] = []
		pl["gems"] = 10
		pl["mana"] = 10
	return gm

func _spells_of(d):
	var out = {}
	for id in d.cards:
		var c = d.cards[id]
		if c.get("champion_spell_of", "") != "":
			if not out.has(c["champion_spell_of"]):
				out[c["champion_spell_of"]] = []
			out[c["champion_spell_of"]].append(id)
	return out

func test_every_champion_has_a_spell_in_its_starting_deck():
	var d = runner.bundled_db()
	var spells = _spells_of(d)
	var missing = []
	for cid in d.champions:
		var ch = d.champions[cid]
		var deck = d.decks.get(ch.get("starter_deck", ""), {}).get("cards", {})
		var mine = spells.get(ch["card"], [])
		if mine.is_empty() or not mine.any(func(s): return deck.has(s)):
			missing.append(cid)
	check(d.champions.size() >= 145, "all bundled champions are loaded")
	check(missing.is_empty(), "every champion's starting deck holds its own champion spell: " + str(missing))
	completed = true

func test_every_champion_spell_plays_and_calls_its_champion():
	var d = runner.bundled_db()
	var spells = _spells_of(d)
	var unplayable = []
	var uncalled = []
	for champ in spells:
		for sid in spells[champ]:
			var gm = _game(d)
			for i in range(2):
				gm.summon(0, "base:recruit")
				gm.summon(1, "base:recruit")
			gm.events.clear()
			# a few cheap cards in hand for spells that discard, knot or reduce costs
			gm.players[0]["hand"] = [sid, "base:spark", "base:recruit", "base:spark"]
			var plays = gm.legal_actions(0).filter(func(a): return a["type"] == "play" and a["index"] == 0)
			if plays.is_empty():
				unplayable.append(sid)
				continue
			if not gm.apply(plays[0]):
				unplayable.append(sid)
				continue
			var guard = 0
			while not gm.stack.is_empty() and guard < 6:
				gm.apply({"type": "pass", "player": gm.priority})
				guard += 1
			var family = {champ: true}
			for f in d.level_forms(d.cards[champ]):
				family[f] = true
			var called = gm.players[0]["deck"].any(func(x): return family.has(d.base_of(x)))
			if not called:
				uncalled.append(sid)
	check(unplayable.is_empty(), "every champion spell has a legal play on a board of two units a side: " + str(unplayable))
	check(uncalled.is_empty(), "casting a champion spell shuffles its champion into the deck: " + str(uncalled))
	completed = true
