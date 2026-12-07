extends "res://tests/suite.gd"
# The overhaul's general reward cards (Phase 2: tools/general_cards_base.py, _exp1, _beyond, _astralab; card field
# reward_pool) and the champion support cards (tools/support_cards_*.py; card field support_of) are spread over every
# bundled pack, each prints a rarity (a few base general cards are neutral, no region), and every one of them can be
# played on a plain board and then survives a round of play (Round End and the next Round Start) without breaking
# the game.

func _game(d):
	var gm = Combat.new(d, 11)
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

func _pool_cards(d, field = "reward_pool"):
	var out = []
	for id in d.cards:
		if d.cards[id].get(field, false):
			out.append(id)
	out.sort()
	return out

func _unit_with_subtype(d, sub):
	var ids = d.cards.keys()
	ids.sort()
	for id in ids:
		var c = d.cards[id]
		if c.get("type", "") == "unit" and not c.get("champion", false) and c.get("subtypes", []).has(sub):
			return id
	return "base:recruit"

func test_general_cards_cover_every_pack():
	var d = runner.bundled_db()
	var per_pack = {}
	var bad = []
	for id in _pool_cards(d):
		var c = d.cards[id]
		var pack = str(id).get_slice(":", 0)
		per_pack[pack] = per_pack.get(pack, 0) + 1
		if not c.has("rarity") or c.get("token", false):
			bad.append(id)
	check(per_pack.get("base", 0) >= 85, "base has its general cards: " + str(per_pack))
	check(per_pack.get("expansion1", 0) >= 50, "Expansion 1 has its general cards: " + str(per_pack))
	check(per_pack.get("beyond", 0) >= 105, "Worlds Beyond has its general cards: " + str(per_pack))
	for p in ["astra_torment", "astra_elight", "astra_rev"]:
		check(per_pack.get(p, 0) >= 20, p + " has its general cards: " + str(per_pack))
	check(bad.is_empty(), "every general card prints a rarity and is not a token: " + str(bad))
	completed = true

func test_every_general_card_plays_and_lasts_a_round():
	_plays_all(runner.bundled_db(), "reward_pool", "general")
	completed = true

func test_every_champion_support_card_plays_and_lasts_a_round():
	var d = runner.bundled_db()
	var cards = _pool_cards(d, "support_of")
	check(cards.size() >= 4 * 40, "the champions have their support cards (%d)" % cards.size())
	_plays_all(d, "support_of", "support")
	completed = true

func _plays_all(d, field, what):
	var unplayable = []
	var broken = []
	for id in _pool_cards(d, field):
		var gm = _game(d)
		for i in range(2):
			gm.summon(0, "base:recruit")
			gm.summon(1, "base:recruit")
		var need = str(d.cards[id].get("target_subtype", ""))
		if need != "":
			gm.summon(0, _unit_with_subtype(d, need))
		# cards aimed at an equipped ally (Hellbreak Arms) get one: the plain board has no equipment
		var aims = [str(d.cards[id].get("target", ""))] + Array(d.cards[id].get("targets", [])).map(func(t): return str(t))
		if aims.has("ally_equipped_unit"):
			gm.equip(gm.players[0]["board"][0], "base:iron_edge")
		gm.events.clear()
		gm.players[0]["hand"] = [id, "base:spark", "base:recruit"]
		gm.players[1]["hand"] = ["base:spark", "base:recruit", "base:recruit"]
		var plays = gm.legal_actions(0).filter(func(a): return a["type"] == "play" and a["index"] == 0)
		if plays.is_empty() or not gm.apply(plays[0]):
			unplayable.append(id)
			continue
		# both sides pass until the round turns over (Round End, then Round Start of the next round)
		var round_now = gm.round_num
		var guard = 0
		while gm.winner < 0 and gm.round_num == round_now and guard < 40:
			var p = gm.priority
			var choices = gm.legal_actions(p).filter(func(a): return a["type"] == "choose")
			if not choices.is_empty():
				gm.apply(choices[0])
			elif not gm.apply({"type": "pass", "player": p}):
				# a Volley opens an attack: the blocker confirms no blocks, the attacker goes on
				var other = gm.legal_actions(p).filter(func(a): return a["type"] != "play")
				if not other.is_empty():
					gm.apply(other[0])
			guard += 1
		if guard >= 40 or gm.players[0]["nexus"] <= -100:
			broken.append(id)
	check(unplayable.is_empty(), "every %s card has a legal play on a board of two units a side: %s" % [what, unplayable])
	check(broken.is_empty(), "every %s card lets the round turn over: %s" % [what, broken])
