extends "res://tests/suite.gd"
# Keyword sigils (2026-12-08, Thomas: "unique animations for all the keywords" and for card effects when they go off):
# every keyword has its own look in assets/keyword_anims.json (tools/keyword_anims.py), drawn by
# src/ui/keyword_sigils.gd; keyword_moments.gd plans when they show (a keyword firing, units arriving with
# keywords, keywords taken away, a card's own ability going off), battle_fx.gd shows taxed and stolen cards.
const Sigils = preload("res://src/ui/keyword_sigils.gd")
const Moments = preload("res://src/ui/keyword_moments.gd")
const BattleFx = preload("res://src/ui/battle_fx.gd")
const Effects = preload("res://src/engine/effects.gd")

func _u(side, kw = [], card = "x"):
	return {"side": side, "card": card, "health": 3, "power": 2, "max": 3, "kw": kw, "status": []}

func _snap(units, round_num = 1):
	return {"units": units, "nexus": [20, 20], "round": round_num}

func _plan(before, after, events, full = true, out = []):
	Moments.extra(before, after, events, full, out, {"gap": 0.28, "lunge": 0.13, "after_cast": 0.0, "struck": 0.0})
	return out.filter(func(s): return s.get("anim") == "kw")

func test_every_keyword_has_its_own_look():
	var looks = {}
	var missing = []
	for id in db.keywords:
		var r = Sigils.data().get("keywords", {}).get(id, {})
		if r.is_empty():
			missing.append(id)
			continue
		var sig = "%s/%s/%s" % [r["motion"], r["shape"], str(r["col"])]
		check(not looks.has(sig), "%s looks like %s" % [id, looks.get(sig, "")])
		looks[sig] = id
	check(missing.is_empty(), "every base keyword has a look (run python tools/keyword_anims.py): %s" % [missing])
	check(Sigils.data().get("keywords", {}).size() >= 200, "base and pack keywords are all in the file")
	# a keyword the file does not know (made in the studio) still gets a steady look of its own
	var a = Sigils.recipe("custom:made_up")
	check(a == Sigils.recipe("custom:made_up") and a.has("motion") and a.has("shape"), "derived looks are stable")
	check(Sigils.recipe("custom:made_up") != Sigils.recipe("custom:other_one"), "derived looks differ by id")
	check(Sigils.is_bad("vulnerable") and not Sigils.is_bad("barrier"), "harmful keywords are marked")
	completed = true

func test_card_effects_have_looks():
	for op in ["damage", "drain", "heal", "buff", "draw", "summon", "kill", "recall", "tax", "steal_card", "remove_keyword"]:
		check(Sigils.effect_recipe(op).has("motion"), "%s has a look" % op)
	check(Sigils.effect_kind("damage") != Sigils.effect_kind("heal"), "damage and healing look different")
	check(Sigils.effect_recipe("damage") != Sigils.effect_recipe("draw"), "damage and draw look different")
	check(Sigils.effect_kind("no_such_op") == "other" and not Sigils.effect_recipe("no_such_op").is_empty(), "unknown ops fall back")
	completed = true

func test_arrivals_losses_and_abilities_are_planned():
	var before = _snap({1: _u(1, ["vulnerable", "elusive", "barrier"]), 2: _u(0, ["tough"])})
	var after = _snap({1: _u(1, []), 2: _u(0, ["tough"]), 3: _u(0, ["overwhelm", "fearsome", "tough"])})
	var out = [{"anim": "summon", "at": 0.0, "uid": 3, "side": 0, "weight": 1}]
	var events = [{"t": "ability", "uid": 3, "op": "draw", "trigger": "on_summon"},
		{"t": "ability", "uid": 3, "op": "draw", "trigger": "on_summon"},   # the same flare twice: shown once
		{"t": "ability", "uid": 2, "op": "damage", "trigger": "on_attack"},
		{"t": "ability", "uid": 77, "op": "draw", "trigger": "on_summon"}]   # never on the board: nothing
	var steps = _plan(before, after, events, true, out)
	var arrive = steps.filter(func(s): return s["what"] == "arrive")
	check(arrive.size() == 1 and arrive[0]["uid"] == 3 and arrive[0]["kws"].size() == 2, "the new unit's keywords flare as it lands: %s" % [arrive])
	var lost = steps.filter(func(s): return s["what"] == "lost").map(func(s): return s["kw"])
	check(lost.has("vulnerable") and lost.has("elusive") and not lost.has("barrier"), "taken keywords leave, a spent Barrier has its own moment: %s" % [lost])
	var flares = steps.filter(func(s): return s["what"] == "ability")
	check(flares.size() == 2, "one flare per unit and effect: %d" % flares.size())
	var summoned = flares.filter(func(s): return s["uid"] == 3)[0]
	check(float(summoned["at"]) >= float(arrive[0]["at"]) - 0.06, "a When summoned flare waits for the card to land")
	# over a new round, keywords that only lasted the round just end; harmful ones still show leaving
	var next = _plan(before, _snap({1: _u(1, []), 2: _u(0, ["tough"])}, 2), [])
	var gone = next.filter(func(s): return s["what"] == "lost").map(func(s): return s["kw"])
	check(gone == ["vulnerable"], "only the harmful keyword shows wearing off: %s" % [gone])
	# a level-up changes the card: its flip says it, no "lost" steps
	var flip = _plan(_snap({1: _u(0, ["elusive"], "a")}), _snap({1: _u(0, [], "a_2")}), [])
	check(flip.filter(func(s): return s["what"] == "lost").is_empty(), "a new form is not a keyword loss")
	# reduced effects: no arrival flares (the landing says enough), losses and abilities stay
	var reduced = _plan(before, after, events, false, [{"anim": "summon", "at": 0.0, "uid": 3, "side": 0, "weight": 1}])
	check(reduced.filter(func(s): return s["what"] == "arrive").is_empty() and reduced.any(func(s): return s["what"] == "ability"), "reduced effects")
	completed = true

func test_engine_reports_card_abilities():
	var g = make_game()
	var id = runner.kw1_card("sig:drawer", 2, 2, [], {"abilities": [{"trigger": "on_attack", "effects": [{"op": "draw", "amount": 1}]}]})
	var u = runner.put(g, 0, id)
	g.fx.clear()
	g._queue_unit(u, "on_attack", {})
	g._resolve_events()
	var flares = g.fx.filter(func(e): return e.get("t") == "ability")
	check(flares.size() == 1 and flares[0]["uid"] == u["uid"] and flares[0]["op"] == "draw" and flares[0]["trigger"] == "on_attack",
		"a card's own ability is reported with what it does: %s" % [flares])
	db.cards.erase(id)
	completed = true

func test_tax_and_steal_show_cards():
	var g = make_game()
	g.players[1]["hand"] = ["base:recruit", "base:spark", "base:bolt"]
	g.fx.clear()
	Effects.run(g, {"op": "tax", "cards": "hand", "amount": 2}, {"player": 0})
	var taxed = g.fx.filter(func(e): return e.get("t") == "cards" and e.get("how") == "tax")
	check(taxed.size() == 3 and taxed[0]["p"] == 1 and int(taxed[0]["amount"]) == 2, "every taxed card is reported: %s" % [taxed])
	g.fx.clear()
	g.steal_card(0, "hand")
	var stolen = g.fx.filter(func(e): return e.get("t") == "cards" and e.get("how") == "steal")
	check(stolen.size() == 1 and stolen[0]["p"] == 0, "a stolen card is reported for the thief: %s" % [stolen])
	# the plan: a TAXED pile on the enemy's hand (faces hidden) and a STOLEN pile that shows the card you took
	var snap = BattleFx.snapshot(g)
	var events = taxed + stolen
	var piles = BattleFx.plan(snap, snap, events, "full").filter(func(s): return s["anim"] == "pile")
	var tax = piles.filter(func(s): return s["how"] == "tax")
	check(tax.size() == 1 and int(tax[0]["n"]) == 3 and int(tax[0]["amount"]) == 2 and tax[0]["cards"].is_empty(), "the enemy's taxed cards stay hidden: %s" % [tax])
	var steal = piles.filter(func(s): return s["how"] == "steal")
	check(steal.size() == 1 and steal[0]["cards"].size() == 1, "the stolen card is shown: %s" % [steal])
	completed = true
