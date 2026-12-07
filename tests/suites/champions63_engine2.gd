extends "res://tests/suite.gd"
# Engine words for the 63 new champions, batch 2 (Frostmere + Cinderholt, 2026-12-07): op saga (cast the last spell
# you cast this round again), targets frostbitten_allies / stunned_allies, conditions source_has_status and
# top_card_type.
const Effects = preload("res://src/engine/effects.gd")

func _game(rules = 4):
	var g = Combat.new(db, 7)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	g.setup({"rules": rules, "player": {"cards": filler}, "enemy": {"cards": filler}})
	g.apply({"type": "mulligan", "player": 0, "indices": []})
	g.apply({"type": "mulligan", "player": 1, "indices": []})
	for pl in g.players:
		pl["hand"] = []
		pl["gems"] = 10
		pl["mana"] = 10
	return g

func _resolve(g):
	for i in range(6):
		if g.stack.is_empty():
			return
		g.apply({"type": "pass", "player": g.priority})

func test_saga_sings_the_last_spell_again():
	var g = _game()
	var foe = runner.put(g, 1, "base:recruit")
	foe["health"] = 20
	var p = g.priority
	g.players[p]["hand"] = ["base:bolt"]
	if p == 1:
		foe = runner.put(g, 0, "base:recruit")
		foe["health"] = 20
	check(g.apply({"type": "play", "player": p, "index": 0, "target": foe["uid"]}), "cast Cinder Bolt")
	_resolve(g)
	var after_cast = g.health_of(foe)
	check(after_cast < 20, "the bolt hit (%d)" % after_cast)
	check(g.players[p].has("saga"), "the cast is remembered as the Saga")
	Effects.run_list(g, [{"op": "saga"}], {"player": p, "source": -1})
	check(g.health_of(foe) == after_cast - (20 - after_cast), "the Saga cast it again on the same target (%d)" % g.health_of(foe))
	check(int(g.players[p]["counters"].get("sagas", 0)) == 1, "sagas counted")
	check(not g.players[p].has("saga"), "a Saga is sung once")
	Effects.run_list(g, [{"op": "saga"}], {"player": p, "source": -1})
	check(int(g.players[p]["counters"].get("sagas", 0)) == 1, "nothing to sing the second time")
	check(str(g.error) == "", "no engine errors: %s" % g.error)
	completed = true

func test_saga_is_forgotten_at_round_start():
	var g = _game()
	g.players[0]["saga"] = {"event_card": "base:bolt", "event_target": -1}
	g._start_round()
	check(not g.players[0].has("saga"), "a new round has no Saga yet")
	completed = true

func test_status_targets_and_conditions():
	var g = _game()
	var a = runner.put(g, 0, "base:recruit")
	var b = runner.put(g, 0, "base:recruit")
	runner.put(g, 0, "base:recruit")
	a["frozen"] = true
	b["stunned"] = true
	check(Effects.targets(g, "frostbitten_allies", {"player": 0}) == [a["uid"]], "frostbitten_allies")
	check(Effects.targets(g, "stunned_allies", {"player": 0}) == [b["uid"]], "stunned_allies")
	check(Effects.targets(g, "frostbitten_allies", {"player": 1}).is_empty(), "the other side has none")
	var fb = {"type": "source_has_status", "status": "frostbitten"}
	var st = {"type": "source_has_status", "status": "stunned"}
	check(Effects.condition(g, fb, {"player": 0, "source": a["uid"]}), "a is Frostbitten")
	check(not Effects.condition(g, st, {"player": 0, "source": a["uid"]}), "a is not Stunned")
	check(Effects.condition(g, st, {"player": 0, "source": b["uid"]}), "b is Stunned")
	check(not Effects.condition(g, fb, {"player": 0, "source": -1}), "no source, no status")
	completed = true

func test_top_card_type():
	var g = _game()
	g.players[0]["deck"] = ["base:bolt", "base:recruit"]
	var spell = {"type": "top_card_type", "card_type": "spell"}
	var unit = {"type": "top_card_type", "card_type": "unit"}
	check(Effects.condition(g, spell, {"player": 0}), "top card is a spell")
	check(not Effects.condition(g, unit, {"player": 0}), "and not a unit")
	g.players[0]["deck"] = []
	check(not Effects.condition(g, spell, {"player": 0}), "an empty deck has no top card")
	completed = true
