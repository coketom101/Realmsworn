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
	m.players[0]["counters"]["enemy_cards_played_round"] = 3
	m._fire_powers(0, "enemy_plays", {})
	m._resolve_events()
	check(m.players[1]["nexus"] == mn - 3, "Reign of Torment: the opponent's third card in a round drains 3")
	m.draw_card(1)
	m._resolve_events()
	check(m.players[1]["nexus"] == mn - 4, "and each of their draws deals 1 to their Nexus")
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
	check(kd.get("base:shellback_hermit", 0) <= 2 and kd.get("base:deep_rains", 0) <= 2 and not kd.has("base:glacier_matriarch"), "Kettu's starter ramps less")
	var idd = db.decks["base:starter_idris"]["cards"]
	check(not idd.has("base:margin_scribbler") and not idd.has("base:blot_out") and idd.get("base:arc_lancer", 0) == 3, "Idris's starter burns fewer pages")
	completed = true
