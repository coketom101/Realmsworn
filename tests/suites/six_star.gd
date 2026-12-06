extends "res://tests/suite.gd"
# Six-star rework (2026-12-04): every champion's 6-star power was reworked to be build-defining
# (tools/six_star_rework.py for base, tools/balance_astralab.py for the Astralab packs). The base champions' stars were
# rebuilt in the overhaul (tools/star_rewrite.py, tests in tests/suites/star_rewrite.gd), so their old tests are gone.
const Effects = preload("res://src/engine/effects.gd")

func put(g, p, id):
	return runner.put(g, p, id)

func give(g, id, mana = 10):
	runner.give(g, id, mana)

func play_on(g, target = -1):
	return runner.play_on(g, target)

func end_round(g):
	runner.end_round(g)

func run_effect(g, effect, extra = {}):
	runner.run_effect(g, effect, extra)

func fight(g, a, b = null, challenge = false):
	runner.fight(g, a, b, challenge)

func bundled_db():
	return runner.bundled_db()
func cast(g, id, target = -1):
	give(g, id)
	g.priority = 0
	var ok = play_on(g, target)
	g.apply({"type": "pass", "player": 1})
	return ok

func make_bundled_game(powers):
	var gm = Combat.new(bundled_db(), 7)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	gm.setup({"player": {"cards": filler, "powers": powers}, "enemy": {"cards": filler}})
	gm.apply({"type": "mulligan", "player": 0, "indices": []})
	gm.apply({"type": "mulligan", "player": 1, "indices": []})
	for pl in gm.players:
		pl["hand"] = []
		pl["gems"] = 10
		pl["mana"] = 10
	return gm

func fire(g, p, trigger, info = {}):
	g._fire_powers(p, trigger, info)
	g._resolve_events()
	g._check_deaths()
	g._settle()

func test_six_star_new_targets_and_event_cost():
	var g = make_game()
	var a = put(g, 1, "base:recruit")
	var b = put(g, 1, "base:brute")
	var c = put(g, 1, "base:colossus")
	a["frozen"] = true
	b["stunned"] = true
	c["keywords"].append("corrupted")
	var ctx = {"player": 0, "source": -1}
	check(Effects.targets(g, "frostbitten_enemies", ctx) == [a["uid"]], "frostbitten_enemies")
	check(Effects.targets(g, "stunned_enemies", ctx) == [b["uid"]], "stunned_enemies")
	check(Effects.targets(g, "attacking_allies", ctx).is_empty(), "no attack: no attacking allies")
	check(Effects.value(g, {"event_cost": true}, {"player": 0, "event_card": "base:colossus"}) == 7, "event_cost reads the card cost")
	check(Effects.value(g, {"event_cost": true}, {"player": 0}) == 0, "event_cost without an event card is 0")
	completed = true

func test_six_star_aurelian_summons():
	var a = make_bundled_game(["astra_elight:star_aurelian_6"])
	run_effect(a, {"op": "summon", "card": "base:recruit"})
	check(a.has_kw(a.players[0]["board"][0], "astra_elight:judgement_keyword"), "Every Blade Judges: allies get Judgement")
	completed = true

func test_six_star_eternus_malachar_scaling():
	var e = make_bundled_game(["astra_rev:star_eternus_6"])
	e.players[0]["hand"] = ["astra_rev:rev_eternus"]
	end_round(e)
	end_round(e)
	var cost = e.card(e.players[0]["hand"].filter(func(id): return CardDB.base_of(id) == "astra_rev:rev_eternus")[0])["cost"]
	check(cost == 100 - 2 - 3, "The Hour Approaches: Awakening 2 then 3 (%d)" % cost)
	var m = make_bundled_game(["astra_torment:star_malachar_6"])
	var mn = m.players[1]["nexus"]
	m.players[1]["counters"]["cards_played_round"] = 3
	m.players[0]["counters"]["enemy_cards_played_round"] = 3
	end_round(m)
	check(m.players[1]["nexus"] == mn - 3, "Reckoning: 1 for each card the opponent played this round")
	completed = true

func test_six_star_expansion1():
	var d = bundled_db()
	var g = _bundled(d, ["expansion1:star_tansy_6"])
	g.summon(0, "expansion1:tansy_2")
	g.events.clear()
	g.players[1]["deck"].push_front("base:colossus")
	g.players[1]["deck"].push_front("base:colossus")   # the enemy draws one at Round Start, Tansy filches the next
	end_round(g)
	var stolen = g.players[0]["hand"].filter(func(id): return CardDB.base_of(id) == "base:colossus")
	var total = 0
	for id in stolen:
		total += g.card(id)["cost"]
	# Both steal triggers resolve after both steals, so the reductions land on the newest card (see KNOWN_ISSUES).
	check(stolen.size() == 2 and total == 14 - 6, "Grand Larceny: levelled Tansy filches from the deck too, and each steal takes 2 off (%d)" % total)
	var s = _bundled(d, ["expansion1:star_seren_6"])
	var list = []
	for i in range(2):
		list.append({"attacker": put(s, 0, "base:recruit")["uid"]})
	s.players[0]["attack_token"] = true
	s.apply({"type": "attack", "player": 0, "attackers": list})
	check(s.players[0]["board"].filter(func(u): return u["card"] == "base:volley_blade").size() == 2, "Storm of Edges: one blade per attacker")
	var o = _bundled(d, ["expansion1:star_oriel_6"])
	var ally = put(o, 0, "base:recruit")
	var foe = put(o, 1, "base:colossus")
	end_round(o)
	end_round(o)
	check(o.stacks_of(ally, "bloom") == 3 and o.stacks_of(foe, "wither") == 3, "The Long Season: stacks compound (%d, %d)" % [o.stacks_of(ally, "bloom"), o.stacks_of(foe, "wither")])
	var v = _bundled(d, ["expansion1:star_vessa_6"])
	run_effect(v, {"op": "summon", "card": "base:broodling"})
	var b = v.players[0]["board"][0]
	check(v.stacks_of(b, "brood") == 1 and v.power_of(b) == 2, "Endless Hive: Broodlings get Brood 1 and +1|+0")
	run_effect(v, {"op": "kill", "target": "chosen"}, {"target": b["uid"]})
	check(v.players[0]["board"].size() == 1 and v.players[0]["board"][0]["card"] == "base:broodling", "a dying Broodling hatches another")
	var dn = _bundled(d, ["expansion1:star_dain_6"])
	dn.players[0]["counters"]["rivals_defeated"] = 6
	end_round(dn)
	check(dn.phase == "over" and dn.winner == 0, "Blood Feud: 6 Rivals defeated win")
	var h = _bundled(d, ["expansion1:star_hallam_6"])
	var hr = put(h, 0, "base:recruit")
	end_round(h)
	check(h.has_kw(hr, "oathbound"), "Oath Eternal: allies get Oathbound")
	var e = _bundled(d, ["expansion1:star_ebba_6"])
	e.players[0]["deck"] = ["base:colossus", "base:recruit"]
	var dead = put(e, 0, "base:brute")
	run_effect(e, {"op": "kill", "target": "chosen"}, {"target": dead["uid"]})
	check(e.players[0]["board"].size() == 1 and e.players[0]["board"][0]["card"] == "base:recruit", "The Line Holds: a 4-cost death recruits a cheaper unit")
	var br = _bundled(d, ["expansion1:star_brannoc_6"])
	var bu = put(br, 0, "base:recruit")
	br._broadcast(0, "ally_strikes_nexus", {"event_unit": bu["uid"]})
	br._broadcast(0, "ally_strikes_nexus", {"event_unit": bu["uid"]})
	br._resolve_events()
	check(br.stacks_of(bu, "sunder") == 1, "Wildfire: the first Nexus strike each round arms all allies with Sunder")
	completed = true

func _bundled(d, powers):
	var gm = Combat.new(d, 7)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	gm.setup({"player": {"cards": filler, "powers": powers}, "enemy": {"cards": filler}})
	gm.apply({"type": "mulligan", "player": 0, "indices": []})
	gm.apply({"type": "mulligan", "player": 1, "indices": []})
	for pl in gm.players:
		pl["hand"] = []
		pl["gems"] = 10
		pl["mana"] = 10
	return gm

func test_kettu_idris_ai_tuning():
	# Smarter-AI tuning: Kettu levels at 9 gems (not 8) into a 7|7; the starter decks ramp and burn less.
	var g = make_game([])
	var k = put(g, 0, "base:kettu")
	g.players[0]["gems"] = 7
	end_round(g)
	check(g.players[0]["gems"] == 8 and g.find_unit(k["uid"])["card"] == "base:kettu", "Kettu does not level at 8 gems")
	end_round(g)
	check(g.find_unit(k["uid"])["card"] == "base:kettu_2", "Kettu levels at 9 gems")
	check(g.power_of(g.find_unit(k["uid"])) == 8, "levelled Kettu is an 8|8")
	var kd = db.decks["base:starter_kettu"]["cards"]
	check(kd.get("base:shellback_hermit", 0) == 2 and kd.get("base:deep_rains", 0) == 2 and not kd.has("base:glacier_matriarch"), "Kettu's starter ramps less")
	var idd = db.decks["base:starter_idris"]["cards"]
	check(not idd.has("base:margin_scribbler") and not idd.has("base:blot_out") and idd.get("base:arc_lancer", 0) == 3, "Idris's starter burns fewer pages")
	completed = true
