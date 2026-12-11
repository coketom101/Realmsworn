extends "res://tests/suite.gd"
# Odran Rimeborn, the Spirit-Walker (tools/champions63/odran.py, 2026-12-07): Call a Spirit offers 3 of the 4 Spirit
# Calls (conjure tokens: true), a Call swaps Odran's Spirit and gives its buff, 3 Bond Unleashes the Spirit's beast
# once, three different Spirits level him, and his last form keeps every Spirit.
const Effects = preload("res://src/engine/effects.gd")
const X = "expansion1:"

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

func has(gm, u, kw):
	return gm.has_kw(u, X + kw)

func ctr(gm, name):
	return int(gm.players[0]["counters"].get(name, 0))

func test_call_a_spirit_offers_three_spirit_calls():
	var gm = game(bdb())
	Effects.run_list(gm, [{"op": "conjure", "subtype": "spirit_call", "tokens": true}], {"player": 0, "source": -1})
	check(gm.choices.size() == 1, "Call a Spirit asks a choice")
	var opts = gm.choices[0]["options"] if gm.choices.size() > 0 else []
	check(opts.size() == 3, "three Calls offered (%s)" % [opts])
	for o in opts:
		check(str(o).begins_with(X + "call_"), "only Spirit Calls are offered: " + str(o))
	check(gm.apply({"type": "choose", "player": 0, "index": 0}), "pick one")
	check(gm.players[0]["hand"].size() == 1 and gm.players[0]["hand"][0] == opts[0], "the Call is in hand")
	# a plain subtype Conjure without tokens: true finds none (the Calls are tokens)
	var gm2 = game(bdb())
	Effects.run_list(gm2, [{"op": "conjure", "subtype": "spirit_call"}], {"player": 0, "source": -1})
	check(gm2.choices.is_empty() and gm2.players[0]["hand"].is_empty(), "tokens stay out without tokens: true")
	check(str(gm.error) == "" and str(gm2.error) == "", "no engine errors: %s %s" % [gm.error, gm2.error])
	completed = true

func test_a_call_swaps_the_spirit_and_buffs_odran():
	var gm = game(bdb())
	var od = runner.put(gm, 0, X + "odran")
	var ally = runner.put(gm, 0, "base:recruit")
	var p0 = gm.power_of(od)
	check(play(gm, X + "call_boar"), "cast Call of the Boar")
	check(has(gm, od, "boar_spirit"), "Odran takes the Boar Spirit")
	check(gm.power_of(od) == p0 + 2 and gm.has_kw(od, "overwhelm"), "+2|+0 and Overwhelm")
	check(not has(gm, ally, "boar_spirit"), "other allies don't take the Spirit")
	check(play(gm, X + "call_elk"), "cast Call of the Elk")
	check(has(gm, od, "elk_spirit") and not has(gm, od, "boar_spirit"), "the Elk replaces the Boar")
	check(gm.has_kw(od, "regeneration"), "Elk gives Regeneration")
	var foe = runner.put(gm, 1, "base:recruit")
	check(play(gm, X + "call_owl"), "cast Call of the Owl")
	check(foe.get("stunned", false), "Owl Stuns the strongest enemy")
	check(ctr(gm, "odran_kinship") == 3, "three different Spirits taken (%d)" % ctr(gm, "odran_kinship"))
	check(str(gm.error) == "", "no engine errors: %s" % gm.error)
	completed = true

func test_third_call_unleashes_the_beast_once():
	var gm = game(bdb())
	runner.put(gm, 0, X + "odran")
	for i in range(2):
		play(gm, X + "call_wolf")
	var n0 = gm.players[0]["board"].size()
	check(play(gm, X + "call_wolf"), "third Call of the Wolf")
	var wolves = gm.players[0]["board"].filter(func(u): return gm.db.base_of(u["card"]) == X + "greyfang")
	check(wolves.size() == 1, "Greyfang is Unleashed (%d)" % wolves.size())
	check(ctr(gm, "odran_unleashed") == 1, "one Spirit Unleashed")
	play(gm, X + "call_wolf")
	wolves = gm.players[0]["board"].filter(func(u): return gm.db.base_of(u["card"]) == X + "greyfang")
	check(wolves.size() == 1, "a fourth Call does not Unleash again")
	check(ctr(gm, "odran_kinship") == 1, "the same Spirit counts once toward the level-up")
	check(n0 >= 1, "Odran stayed")
	check(str(gm.error) == "", "no engine errors: %s" % gm.error)
	completed = true

func test_level_ups_and_the_last_form_keeps_every_spirit():
	var gm = game(bdb())
	var od = runner.put(gm, 0, X + "odran")
	for s in ["boar", "wolf", "elk"]:
		play(gm, X + "call_" + s)
	gm._resolve_events()
	check(gm.db.base_of(od["card"]) == X + "odran_2", "three different Spirits level Odran (%s)" % od["card"])
	for i in range(2):
		play(gm, X + "call_boar")
	gm._resolve_events()
	check(gm.db.base_of(od["card"]) == X + "odran_3", "Unleashing a Spirit levels him again (%s)" % od["card"])
	play(gm, X + "call_owl")
	play(gm, X + "call_wolf")
	for s in ["boar", "wolf", "owl"]:
		check(has(gm, od, s + "_spirit"), "the Host keeps the " + s.capitalize() + " Spirit")
	check(str(gm.error) == "", "no engine errors: %s" % gm.error)
	completed = true

func test_odran_kit_is_complete():
	var d = bdb()
	var ch = d.champions.get(X + "champ_odran", {})
	check(not ch.is_empty(), "Odran is a champion")
	check(d.cards.has(ch.get("card", "")) and d.cards[ch.get("card", "")].get("region", "") == "Frostmere", "in Frostmere")
	var supports = d.cards.keys().filter(func(id): return str(d.cards[id].get("support_of", "")) == X + "champ_odran" and not d.cards[id].get("own_big_unit", false))
	check(supports.size() == 8, "eight support cards (%d)" % supports.size())
	completed = true

func test_pack_of_spirits_buffs_every_ally_everywhere():
	var d = bdb()
	var gm = Combat.new(d, 7)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	gm.setup({"rules": Combat.RULES, "player": {"cards": filler, "powers": [X + "star_odran_5"]}, "enemy": {"cards": filler}})
	gm.apply({"type": "mulligan", "player": 0, "indices": []})
	gm.apply({"type": "mulligan", "player": 1, "indices": []})
	for pl in gm.players:
		pl["hand"] = []
		pl["gems"] = 10
		pl["mana"] = 10
	var od = runner.put(gm, 0, X + "odran")
	var ally = runner.put(gm, 0, "base:recruit")
	var od_p = gm.power_of(od)
	var ally_p = gm.power_of(ally)
	var base_p = gm.shown_stats(0, "base:recruit")[0]
	check(play(gm, X + "call_boar"), "cast Call of the Boar")
	check(gm.power_of(od) == od_p + 4, "Odran gets the Boar buff twice (%d -> %d)" % [od_p, gm.power_of(od)])
	check(gm.power_of(ally) == ally_p + 2 and gm.has_kw(ally, "overwhelm"), "the ally gets +2|+0 and Overwhelm")
	check(gm.shown_stats(0, "base:recruit")[0] == base_p + 2, "a Recruit in hand or deck shows +2 Power (Everywhere)")
	var later = runner.put(gm, 0, "base:recruit")
	check(gm.has_kw(later, "overwhelm"), "a Recruit summoned later has Overwhelm")
	check(str(gm.error) == "", "no engine errors: %s" % gm.error)
	completed = true
