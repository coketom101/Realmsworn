extends "res://tests/suite.gd"
# Keyword moments (2026-12-06, Thomas: "combat animations more enthused on keyword interaction and strong game
# feel"): src/ui/keyword_moments.gd turns keywords doing their job into animation steps and sounds.
const Moments = preload("res://src/ui/keyword_moments.gd")
const BattleFx = preload("res://src/ui/battle_fx.gd")
const Sound = preload("res://src/ui/sound.gd")

func _u(side, kw = [], health = 3, status = []):
	return {"side": side, "card": "x", "health": health, "power": 2, "kw": kw, "status": status}

func _snap(units, nexus = [20, 20], round_num = 1):
	return {"units": units, "nexus": nexus, "round": round_num}

func _plan(before, after, events, full = true):
	var out = []
	Moments.extra(before, after, events, full, out, {"gap": 0.28, "lunge": 0.13, "after_cast": 0.0, "struck": 0.5})
	return out

func _whats(steps):
	return steps.map(func(s): return s["what"])

func test_strike_moments():
	# Barrier soaks the blow (0 damage), Tough takes one less, Quick Attack goes first
	var before = _snap({1: _u(0, ["quick_attack"]), 2: _u(1, ["barrier"]), 3: _u(0), 4: _u(1, ["tough"])})
	var after = _snap({1: _u(0, ["quick_attack"]), 2: _u(1, []), 3: _u(0), 4: _u(1, ["tough"], 2)})
	var steps = _plan(before, after, [{"t": "strike", "src": 1, "dst": 2, "amount": 0, "hp": 3},
		{"t": "strike", "src": 3, "dst": 4, "amount": 1, "hp": 2}])
	var w = _whats(steps)
	check(w.has("barrier") and w.has("tough") and w.has("quick"), "barrier, tough and quick: %s" % [w])
	check(w.count("barrier") == 1, "the lost Barrier is not shown twice (strike and keyword loss)")
	var quick = steps.filter(func(s): return s["what"] == "quick")[0]
	check(is_equal_approx(float(quick["at"]), 0.0), "Quick Attack shows as it charges in")
	var bar = steps.filter(func(s): return s["what"] == "barrier")[0]
	check(is_equal_approx(float(bar["at"]), 0.13), "Barrier bursts when the blow lands")
	completed = true

func test_overwhelm_lifesteal_double_fury_impact():
	var before = _snap({1: _u(0, ["overwhelm", "lifesteal", "fury"]), 2: _u(1, [], 1), 5: _u(0, ["double_attack", "impact"])})
	var after = _snap({1: _u(0, ["overwhelm", "lifesteal", "fury"]), 5: _u(0, ["double_attack", "impact"])}, [20, 12])
	var events = [{"t": "strike", "src": 1, "dst": 2, "amount": 1, "hp": 0},
		{"t": "strike", "src": 5, "nexus": 1, "amount": 2, "nx": 15},
		{"t": "strike", "src": 5, "nexus": 1, "amount": 2, "nx": 12}]
	var steps = _plan(before, after, events)
	var w = _whats(steps)
	for want in ["overwhelm", "lifesteal", "fury", "double", "impact"]:
		check(w.has(want), "%s shows: %s" % [want, w])
	var ls = steps.filter(func(s): return s["what"] == "lifesteal")[0]
	check(ls["side"] == 0 and ls["from_uid"] == 2, "Lifesteal drains from the struck unit to its owner's Nexus")
	var ow = steps.filter(func(s): return s["what"] == "overwhelm")[0]
	check(ow["nexus"] == 1, "Overwhelm punches through to the enemy Nexus")
	check(w.count("double") == 1, "the second blow of Double Attack is marked once")
	# reduced effects keep the flashes and words but drop the motion
	var reduced = _whats(_plan(before, after, events, false))
	check(not reduced.has("overwhelm") and not reduced.has("lifesteal") and not reduced.has("double") and reduced.has("fury"), "reduced: %s" % [reduced])
	completed = true

func test_shields_refusals_and_departures():
	var before = _snap({1: _u(0, ["spellshield"]), 2: _u(1, ["deathless"], 4), 3: _u(0, ["regeneration"], 1),
		4: _u(1, [], 3), 5: _u(0, [], 3), 6: _u(1, ["ephemeral"]), 7: _u(0, ["last_breath"])})
	var after = _snap({1: _u(0, []), 2: _u(1, [], 1), 3: _u(0, ["regeneration"], 5), 4: _u(1, [], 3, ["frostbite"]),
		5: _u(0, [], 3, ["stun"])}, [20, 20], 2)
	var w = _whats(_plan(before, after, []))
	for want in ["spellshield", "deathless", "regen", "frost", "stun", "ephemeral", "soul"]:
		check(w.has(want), "%s shows: %s" % [want, w])
	completed = true

func test_keyword_abilities_pop():
	var before = _snap({1: _u(0, ["bloom"]), 2: _u(1, ["thorns"])})
	var after = _snap({1: _u(0, ["bloom"]), 2: _u(1, ["thorns"])})
	var events = []
	for i in range(12):
		events.append({"t": "keyword", "uid": 1 + (i % 2), "kw": "bloom" if i % 2 == 0 else "thorns"})
	events.append({"t": "keyword", "uid": 99, "kw": "bloom"})   # a unit that was never on the board: nothing
	var fires = _plan(before, after, events).filter(func(s): return s["what"] == "fire")
	check(fires.size() == 2, "one pop per unit and keyword in a move: %d" % fires.size())
	var many = {}
	for i in range(20):
		many[i] = _u(0, ["bloom"])
	var lots = []
	for i in range(20):
		lots.append({"t": "keyword", "uid": i, "kw": "bloom"})
	var capped = _plan(_snap(many), _snap(many), lots).filter(func(s): return s["what"] == "fire")
	check(capped.size() == Moments.MAX_FIRES, "at most %d pops at once: %d" % [Moments.MAX_FIRES, capped.size()])
	check(float(capped[1]["at"]) > float(capped[0]["at"]), "pops come one after another")
	check(Moments.colour_of("barrier") != Moments.colour_of("lifesteal"), "keywords get their own colours")
	completed = true

func test_engine_reports_keyword_abilities():
	var g = make_game()
	var id = runner.kw1_card("kwm:bloom", 1, 1, ["bloom"], {"stacks": {"bloom": 2}})
	var b = runner.put(g, 0, id)
	g.fx.clear()
	g._end_round()
	var pops = g.fx.filter(func(e): return e.get("t") == "keyword" and e.get("uid") == b["uid"])
	check(pops.size() >= 1 and str(pops[0]["kw"]).ends_with("bloom"), "Bloom going off is reported: %s" % [pops])
	db.cards.erase(id)
	completed = true

func test_real_fight_plans_moments():
	var g = make_game()
	var att = runner.put(g, 0, runner.kw1_card("kwm:att", 4, 4, ["overwhelm"]))
	var blk = runner.put(g, 1, runner.kw1_card("kwm:blk", 1, 3, ["barrier"]))
	var before = BattleFx.snapshot(g)
	var n0 = g.fx.size()
	runner.fight(g, att, blk)
	var steps = BattleFx.plan(before, BattleFx.snapshot(g), g.fx.slice(n0), "full")
	var w = steps.filter(func(s): return s["anim"] == "kw").map(func(s): return s["what"])
	check(w.has("barrier"), "a real Barrier block shows its burst: %s" % [w])
	check(BattleFx.duration(steps) > 0.0, "the plan has a length")
	for id in ["kwm:att", "kwm:blk"]:
		db.cards.erase(id)
	completed = true

func test_keyword_sounds_are_made_in_code():
	for st in Moments.SOUNDS.values():
		check(Sound.KW_NAMES.has(st), "%s is a known keyword sound" % st)
	for name in Sound.KW_NAMES:
		var data = Sound.samples(name)
		var peak = 0.0
		for v in data:
			peak = max(peak, abs(v))
		check(data.size() > 100 and peak > 0.03 and peak <= 1.2, "%s is a real sound within range (peak %.2f)" % [name, peak])
		check(not Sound.all_names().has(name), "%s needs no sound files" % name)
	var many = []
	for i in range(10):
		many.append({"anim": "kw", "what": ["barrier", "tough", "fire", "frost", "stun", "soul", "fury", "regen", "impact", "quick"][i], "at": i * 0.2})
	var times = Moments.sound_times(many)
	check(times.size() == 6, "at most six keyword sounds per move: %d" % times.size())
	check(Moments.sound_times([{"anim": "kw", "what": "fire", "at": 0.3}, {"anim": "kw", "what": "fire", "at": 0.35}]).size() == 1, "no doubled sound")
	completed = true

func test_nexus_cracks_grow_as_it_falls():
	const HudWidgets = preload("res://src/ui/hud_widgets.gd")
	check(HudWidgets.crack_level(20, 20) == 0.0 and HudWidgets.crack_level(16, 20) == 0.0, "no cracks while healthy")
	check(HudWidgets.crack_level(10, 20) > 0.0 and HudWidgets.crack_level(3, 20) > HudWidgets.crack_level(10, 20), "cracks spread as it falls")
	check(HudWidgets.crack_level(1, 20) <= 1.0 and HudWidgets.crack_level(-2, 20) == 1.0, "capped")
	completed = true
