extends "res://tests/suite.gd"
# Thomas (2026-12-07): no player power, relic, star or item works only on some rounds ("in round 4", "rounds 3 and
# 5", "from round 5"); tools/uncap_pass.py removes those gates. These check that the old round-only ones work from
# round 1 and every round after.

func _game(powers, seed_value = 7):
	var d = runner.bundled_db()
	var g = Combat.new(d, seed_value)
	var cards = []
	while cards.size() < 30:
		cards.append("base:recruit")
	g.setup({"player": {"cards": cards, "powers": powers}, "enemy": {"cards": cards.duplicate()}})
	g.apply({"type": "mulligan", "player": 0, "indices": []})
	g.apply({"type": "mulligan", "player": 1, "indices": []})
	return g

func _soldiers(g) -> int:
	var n = 0
	for u in g.players[0]["board"]:
		if str(u.get("card", u.get("id", ""))).begins_with("base:legion_soldier"):
			n += 1
	return n

func test_late_bloom_gives_a_gem_every_round():
	var plain = _game([])
	var g = _game(["base:power_late_bloom"])
	check(g.players[0]["gems"] == plain.players[0]["gems"] + 1, "Late Bloom: a mana gem in round 1 (%d vs %d)" % [g.players[0]["gems"], plain.players[0]["gems"]])
	var before = g.players[0]["gems"]
	g._start_round()
	check(g.players[0]["gems"] == min(10, before + 2), "and another every round (%d -> %d)" % [before, g.players[0]["gems"]])
	completed = true

func test_legion_muster_summons_from_round_one():
	var g = _game(["base:power_legion_muster"])
	check(_soldiers(g) == 2, "Legion Muster: 2 Legion Soldiers at the first Round Start (%d)" % _soldiers(g))
	completed = true

func test_apocalypse_scroll_burns_from_round_one():
	var g = _game(["astra_rev:relic_apocalypse_scroll"])
	var foe = g.summon(1, "base:recruit")
	foe["health"] = 9
	g._start_round()
	check(foe["damage"] == 2, "Apocalypse Scroll: 2 to every enemy at Round Start, round 1 on (%d)" % foe["damage"])
	completed = true
