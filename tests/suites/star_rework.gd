extends "res://tests/suite.gd"
# Star power rework (2026-12-04): every main star of every champion carries a star power
# (tools/star_powers_rework.py for base and Expansion 1, tools/balance_astralab.py for the Astralab packs).
const Effects = preload("res://src/engine/effects.gd")

func bundled_db():
	return runner.bundled_db()

func _default_constellation(d, champ_id) -> Variant:
	for c in d.constellations.values():
		if c.get("champion", "") == champ_id and c.get("default", true):
			return c
	return null

func test_every_star_has_a_power():
	var d = bundled_db()
	var champs = 0
	for champ in d.champions.values():
		var con = _default_constellation(d, champ["id"])
		if con == null:
			continue
		champs += 1
		var stars = {}
		for n in con["nodes"]:
			if n.get("kind", "") == "star":
				stars[int(n["star"])] = n
		for s in range(1, 7):
			var powers = stars.get(s, {}).get("effect", {}).get("powers", [])
			var own = powers.filter(func(id): return d.powers.has(id) and d.powers[id].get("kind", "") == "star_power" and d.powers[id].get("champion", "") == champ["id"])
			check(own.size() == 1, "%s: star %d has its own star power" % [champ["id"], s])
			for id in own:
				check(str(d.powers[id].get("text", "")) != "" and not d.powers[id].get("abilities", []).is_empty(), "%s has text and abilities" % id)
		# The 3-star either replaces the 1-star or (uniqueness rewrite, tools/star_unique_<pack>.py) stands beside it.
		check(stars.get(3, {}).get("replaces", "s1") == "s1", "%s: the 3-star power replaces the 1-star one or stands alone" % champ["id"])
	check(champs >= 60, "every champion checked (%d)" % champs)
	completed = true

func _game(d, powers, deck = [], seed_value = 7):
	var g = Combat.new(d, seed_value)
	var cards = deck.duplicate()
	while cards.size() < 30:
		cards.append("base:recruit")
	g.setup({"player": {"cards": cards, "powers": powers}, "enemy": {"cards": cards.duplicate()}})
	g.apply({"type": "mulligan", "player": 0, "indices": []})
	g.apply({"type": "mulligan", "player": 1, "indices": []})
	return g

func test_two_star_gives_a_mana_gem():
	var d = bundled_db()
	var g = _game(d, ["base:star_veyra_2"])
	check(g.players[0]["gems"] == 2 and g.players[1]["gems"] == 1, "Round 1: 2 mana gems with the 2-star power (%d)" % g.players[0]["gems"])
	var x = _game(d, ["expansion1:star_wynn_2", "astra_torment:star_malachar_2"])
	check(x.players[0]["gems"] == 3, "two gem powers stack (%d)" % x.players[0]["gems"])
	completed = true

func test_head_starts_count_toward_level_ups():
	var d = bundled_db()
	# Veyra's and Varek's 1-stars carry the bigger head start since their 3-stars became powers of their own (2026-12-07).
	var g = _game(d, ["base:star_veyra_1", "base:star_varek_1", "expansion1:star_dain_1"])
	var c = g.players[0]["counters"]
	check(int(c.get("allies_survived_damage", 0)) == 2, "Veyra: 2 survivals counted")
	check(int(c.get("pride", 0)) == 2, "Varek: 2 Pride")
	check(int(c.get("rivals_defeated", 0)) == 2, "Dain: 2 Rivals counted")
	completed = true

func test_four_star_rules():
	# The base champions' 4-stars were rebuilt in the overhaul (tools/star_rewrite.py).
	var d = bundled_db()
	# Kettu: playing a unit that costs 6 or more gains a mana gem.
	var g = _game(d, ["base:star_kettu_4"])
	for pl in g.players:
		pl["gems"] = 8
		pl["mana"] = 10
	g.players[0]["hand"] = ["base:barrowback_titan"]
	g.priority = 0
	check(g.apply({"type": "play", "player": 0, "index": 0}), "Titan played")
	g.apply({"type": "pass", "player": 1})
	g._settle()
	check(g.players[0]["gems"] == 9, "Kettu's 4-star: a 9-cost unit gains a mana gem (%d)" % g.players[0]["gems"])
	# Liesl: cards you create cost 1 less (Caius's 4-star now makes created spells 2 cheaper).
	var h = _game(d, ["base:star_liesl_4"])
	h.players[0]["hand"] = []
	Effects.run(h, {"op": "create", "card": "base:barrowback_titan"}, {"player": 0, "source": -1})
	h._resolve_events()
	var made = h.players[0]["hand"].filter(func(id): return d.base_of(id) == "base:barrowback_titan")
	check(made.size() == 1 and h.card(made[0])["cost"] == d.cards["base:barrowback_titan"]["cost"] - 1, "Liesl's 4-star: a created card costs 1 less")
	completed = true

func _bot_game(d, champ, seed_value):
	var g = Combat.new(d, seed_value)
	var powers = []
	var con = _default_constellation(d, champ["id"])
	for n in con["nodes"]:
		if n.get("kind", "") == "star" and int(n["star"]) != 1:
			powers.append_array(n.get("effect", {}).get("powers", []))
	g.setup({"player": {"cards": d.deck_list(champ["starter_deck"]), "powers": powers},
		"enemy": {"cards": d.deck_list("base:starter_orla")}})
	var bots = [AIPlayer.new("auto"), AIPlayer.new("midrange")]
	var steps = 0
	while g.phase != "over" and steps < 3000 and g.error == "":
		steps += 1
		var p = g.priority
		if g.phase == "mulligan":
			p = 0 if not g.players[0]["mulligan_done"] else 1
		if not g.choices.is_empty():
			p = int(g.choices[0].get("player", p))
		if not g.apply(bots[p].choose(g, p)):
			check(false, "%s: illegal AI action in %s" % [champ["id"], g.phase])
			break
	return g

func test_every_champion_plays_with_all_stars():
	var d = bundled_db()
	var finished = 0
	var total = 0
	for champ in d.champions.values():
		if _default_constellation(d, champ["id"]) == null or not d.decks.has(champ.get("starter_deck", "")):
			continue
		total += 1
		var g = _bot_game(d, champ, 5)
		check(g.error == "", "%s: no engine error (%s)" % [champ["id"], g.error])
		if g.phase == "over":
			finished += 1
	check(finished >= total - 2, "bot games with every star finish (%d of %d)" % [finished, total])
	completed = true
