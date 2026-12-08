extends "res://tests/suite.gd"
# Keyword and card effects that used to change the board with no animation of their own (thread "Animate Volley
# blade damage", second pass): removal, recall, capture, seizing, Invert and transforms fly a bolt from their source
# and say what happened; discards, deck burns and cards shuffled into the enemy deck show at that deck; keywords the
# engine runs itself (Corrupted, Wither, Rivalry, Fickle, Attune, Oathbound, Hallowed) pop when they act.
const BattleFx = preload("res://src/ui/battle_fx.gd")
const Effects = preload("res://src/engine/effects.gd")

func _find(steps, anim, key = "", value = null) -> Variant:
	for s in steps:
		if s["anim"] == anim and (key == "" or s.get(key) == value):
			return s
	return null

func _run(g, effects, source, target) -> Array:
	var before = BattleFx.snapshot(g)
	var start = g.fx.size()
	Effects.run_list(g, effects, {"player": 0, "source": source, "target": target}, 1)
	g._resolve_events()
	return BattleFx.plan(before, BattleFx.snapshot(g), g.fx.slice(start), "full")

func _card(id, extra = {}):
	var c = {"id": id, "name": id, "type": "unit", "cost": 2, "power": 2, "health": 3, "keywords": [], "abilities": [], "text": ""}
	c.merge(extra, true)
	db.cards[id] = c
	return id

func test_removal_says_how_the_unit_left():
	for how in ["recall", "capture", "obliterate", "kill"]:
		var g = make_game()
		var ally = runner.put(g, 0, "base:troll")
		var foe = runner.put(g, 1, "base:troll")
		var foe2 = runner.put(g, 1, "base:troll")
		var steps = _run(g, [{"op": how, "target": "all_enemies"}], ally["uid"], -1)
		var zap = _find(steps, "zap", "uid", foe["uid"])
		check(zap != null and zap["src"] == ally["uid"], how + ": a bolt flies from the unit that did it")
		var death = _find(steps, "death", "uid", foe["uid"])
		check(death != null and death["at"] >= zap["at"] + BattleFx.zap_flight(), how + ": it goes once the bolt lands")
		if how == "kill":
			check(not death.has("how") and _find(steps, "callout") != null, "a kill is a death (DOUBLE KILL)")
		else:
			check(death.get("how", "") == how, how + ": it leaves its own way, not as a death: " + str(death))
			check(_find(steps, "callout") == null, how + ": no kill callout")
		if how == "capture":
			check(death["by"] == ally["uid"], "pulled into its captor")
	completed = true

func test_seize_invert_and_transform_say_so():
	var g = make_game()
	var ally = runner.put(g, 0, "base:troll")
	var foe = runner.put(g, 1, "base:troll")
	var steps = _run(g, [{"op": "steal_unit", "target": "chosen"}], ally["uid"], foe["uid"])
	var t = _find(steps, "tag", "uid", foe["uid"])
	check(t != null and t["text"] == "SEIZED" and _find(steps, "zap", "uid", foe["uid"]) != null, "SEIZED, with a bolt")
	check(_find(steps, "settle")["at"] > t["at"], "hit where it stood, then it crosses over")
	# Invert: Health moving with the swap is no hit
	g = make_game()
	ally = runner.put(g, 0, "base:troll")
	foe = runner.put(g, 1, "base:troll")
	steps = _run(g, [{"op": "swap_stats", "target": "chosen"}], ally["uid"], foe["uid"])
	check(_find(steps, "tag", "uid", foe["uid"])["text"] == "INVERTED", "INVERTED")
	check(_find(steps, "hit", "uid", foe["uid"]) == null, "no damage number for the lost Health")
	# Transform (Petrify...)
	g = make_game()
	ally = runner.put(g, 0, "base:troll")
	foe = runner.put(g, 1, "base:troll")
	steps = _run(g, [{"op": "transform", "target": "chosen", "card": "base:recruit"}], ally["uid"], foe["uid"])
	check(_find(steps, "tag", "uid", foe["uid"])["text"] == "TRANSFORMED" and _find(steps, "hit", "uid", foe["uid"]) == null, "TRANSFORMED, no hit")
	# real damage still shows
	var other = runner.put(g, 1, "base:troll")
	steps = _run(g, [{"op": "damage", "target": "chosen", "amount": 1}], ally["uid"], other["uid"])
	check(_find(steps, "hit", "uid", other["uid"]) != null and _find(steps, "tag") == null, "damage is a hit, not a transform")
	completed = true

func test_cards_leaving_and_joining_decks():
	var g = make_game()
	var ally = runner.put(g, 0, "base:troll")
	g.players[1]["hand"] = ["base:recruit", "base:troll"]
	var steps = _run(g, [{"op": "discard", "amount": 1, "side": "enemy"}], ally["uid"], -1)
	var pile = _find(steps, "pile", "how", "discard")
	check(pile != null and pile["side"] == 1 and pile["n"] == 1 and pile["cards"] == ["base:recruit"], "the enemy's discard shows: " + str(pile))
	steps = _run(g, [{"op": "mill", "amount": 5, "side": "enemy"}], ally["uid"], -1)
	pile = _find(steps, "pile", "how", "mill")
	check(pile != null and pile["n"] == 5 and pile["cards"].size() == BattleFx.PILE_SHOWN, "five burned, three shown")
	steps = _run(g, [{"op": "shuffle_into_deck", "card": "base:spark", "side": "enemy", "count": 2}], ally["uid"], -1)
	pile = _find(steps, "pile", "how", "shuffle")
	check(pile != null and pile["side"] == 1 and pile["n"] == 2, "two shuffled into the enemy deck")
	steps = _run(g, [{"op": "shuffle_into_deck", "card": "base:spark"}], ally["uid"], -1)
	pile = _find(steps, "pile", "how", "shuffle")
	check(pile != null and pile["side"] == 0 and pile["n"] == 1, "your own deck shows the card going in too (Thomas, 2026-12-08)")
	check(_find(BattleFx.plan(BattleFx.snapshot(g), BattleFx.snapshot(g), [{"t": "cards", "how": "mill", "p": 1, "card": "base:spark"}], "off"), "pile") == null, "effects off: nothing")
	completed = true

func _fires(steps) -> Array:
	return steps.filter(func(s): return s["anim"] == "kw" and s["what"] == "fire").map(func(s): return s["kw"])

func test_engine_keywords_pop_when_they_act():
	var g = make_game()
	var foe = runner.put(g, 1, "base:troll")
	# Rivalry and Attune act when summoned
	var before = BattleFx.snapshot(g)
	var start = g.fx.size()
	var u = g.summon(0, _card("t:rival", {"keywords": ["rivalry", "attune"]}))
	var fires = _fires(BattleFx.plan(before, BattleFx.snapshot(g), g.fx.slice(start), "full"))
	check(fires.has("rivalry") and fires.has("attune"), "Rivalry and Attune pop: " + str(fires))
	# Corrupted at Round Start
	var c = runner.put(g, 0, _card("t:corrupt", {"keywords": ["corrupted"]}))
	before = BattleFx.snapshot(g)
	start = g.fx.size()
	runner.end_round(g)
	var steps = BattleFx.plan(before, BattleFx.snapshot(g), g.fx.slice(start), "full")
	check(_fires(steps).has("corrupted") and _find(steps, "hit", "uid", c["uid"]) != null, "Corrupted pops as it bites")
	# Hallowed on death
	var h = runner.put(g, 0, _card("t:hallow", {"keywords": ["hallowed"], "health": 1}))
	before = BattleFx.snapshot(g)
	start = g.fx.size()
	h["doomed"] = true
	g._check_deaths()
	check(_fires(BattleFx.plan(before, BattleFx.snapshot(g), g.fx.slice(start), "full")).has("hallowed"), "Hallowed pops as it falls")
	for id in ["t:rival", "t:corrupt", "t:hallow"]:
		db.cards.erase(id)
	completed = true
