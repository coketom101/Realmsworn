extends "res://tests/suite.gd"
# Hinako Sorano (tools/champions63/hinako.py, 2026-12-07): five forms, each reached by either of two Trials
# (level_paths that share the next form), healing fully on each rise and keeping every buff and keyword; the
# goddess takes 3 Divine Gifts every Round Start and wins at 3 Worship; Devotions count only while she is on the
# board; Second Wind brings her back in her highest form; units in her runs arrive with a Devotee's Charm
# (champion field unit_items, AdventureRun.roll_unit_item).
const Effects = preload("res://src/engine/effects.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const X = "beyond:"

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

func ctr(gm, name):
	return int(gm.players[0]["counters"].get(name, 0))

func set_ctr(gm, name, n):
	gm.players[0]["counters"][name] = n

func hit(gm, u, n):
	Effects.run_list(gm, [{"op": "damage", "target": "all_allies", "amount": n, "with_keyword": X + "godspark"}],
		{"player": 0, "source": -1})
	gm._settle()

func test_surviving_damage_twice_raises_her_and_heals_her():
	var gm = game(bdb())
	var h = runner.put(gm, 0, X + "hinako")
	Effects.run_list(gm, [{"op": "buff", "target": "all_allies", "power": 2, "health": 0, "duration": "permanent"}],
		{"player": 0, "source": -1})
	hit(gm, h, 2)
	check(h["card"] == X + "hinako" and ctr(gm, "hinako_endure") == 1, "one hit: still form 1, 1 step")
	hit(gm, h, 2)
	check(h["card"] == X + "hinako_2", "second survived hit: Unbraided (%s)" % h["card"])
	check(h["damage"] == 0, "she heals fully when she rises")
	check(gm.power_of(h) == 5 + 2, "the +2|+0 buff is kept (%d)" % gm.power_of(h))
	check(gm.has_kw(h, "quick_attack") and gm.has_kw(h, X + "godspark"), "the new form's keywords")
	check(ctr(gm, "hinako_rises") == 1, "one rise counted")
	check(str(gm.error) == "", "no engine error: " + str(gm.error))
	completed = true

func test_either_trial_works_and_she_climbs_to_the_goddess():
	var gm = game(bdb())
	var h = runner.put(gm, 0, X + "hinako")
	set_ctr(gm, "hinako_guard", 1)          # Trial of the Shield
	gm._settle()
	check(h["card"] == X + "hinako_2", "blocking once works too")
	set_ctr(gm, "hinako_breach", 1)         # Trial of the Gate
	gm._settle()
	check(h["card"] == X + "hinako_3", "a Nexus strike: Lightwoven")
	set_ctr(gm, "hinako_calm", 2)           # Trial of Stillness
	gm._settle()
	check(h["card"] == X + "hinako_4", "two spells: Skyborne")
	set_ctr(gm, "hinako_vigil", 1)          # Trial of the Vigil
	gm._settle()
	check(h["card"] == X + "hinako_5", "a Round End: the Goddess")
	check(ctr(gm, "hinako_rises") == 4, "four rises (%d)" % ctr(gm, "hinako_rises"))
	check(gm.health_of(h) >= 10, "goddess stats")
	completed = true

func test_devotions_count_only_while_she_is_on_the_board():
	var gm = game(bdb())
	check(play(gm, X + "morning_kata"), "Morning Kata with no Hinako")
	check(ctr(gm, "hinako_devotion") == 0, "no Devotion without her")
	var h = runner.put(gm, 0, X + "hinako")
	var p0 = gm.power_of(h)
	check(play(gm, X + "morning_kata"), "Morning Kata with Hinako")
	check(gm.power_of(h) == p0 + 2, "she gets +2|+1")
	check(ctr(gm, "hinako_devotion") == 1, "1 Devotion")
	var other = runner.put(gm, 0, "base:recruit")
	var o0 = gm.power_of(other)
	check(play(gm, X + "prayer_ribbon"), "Prayer Ribbon")
	check(gm.power_of(other) == o0, "a Devotion buffs only her")
	check(ctr(gm, "hinako_devotion") == 2, "2 Devotions")
	completed = true

func test_the_goddess_takes_gifts_and_wins_at_three_worship():
	var gm = game(bdb())
	var h = runner.put(gm, 0, X + "hinako_5")
	var kws = gm.keywords_of(h).size()
	var stats = gm.power_of(h) + gm.health_of(h)
	for i in range(3):
		check(gm.winner == -1, "no winner before Round End %d" % (i + 1))
		runner.end_round(gm)
		gm.players[1]["board"] = []      # the enemy never fights back in this test
	var grew = gm.keywords_of(h).size() - kws + (gm.power_of(h) + gm.health_of(h) - stats)
	check(grew > 0, "Divine Gifts arrived (%d)" % grew)
	check(ctr(gm, "hinako_worship") >= 3, "3 Worship (%d)" % ctr(gm, "hinako_worship"))
	check(gm.winner == 0, "3 Worship wins (winner %d)" % gm.winner)
	check(str(gm.error) == "", "no engine error: " + str(gm.error))
	completed = true

func test_eternal_sky_doubles_worship():
	var gm = game(bdb())
	runner.put(gm, 0, X + "hinako_5")
	set_ctr(gm, "hinako_heaven", 1)
	runner.end_round(gm)
	check(ctr(gm, "hinako_worship") == 2, "2 Worship a Round End with the 6-star (%d)" % ctr(gm, "hinako_worship"))
	runner.end_round(gm)
	check(gm.winner == 0, "wins at the second Round End")
	completed = true

func test_second_wind_brings_her_back_in_her_highest_form():
	var gm = game(bdb())
	set_ctr(gm, "hinako_rises", 3)
	check(play(gm, X + "second_wind"), "Second Wind")
	var found = gm.players[0]["board"].filter(func(u): return u["card"] == X + "hinako_4")
	check(found.size() == 1, "Skyborne returns")
	gm.players[0]["mana"] = 10
	check(play(gm, X + "second_wind"), "Second Wind again")
	check(gm.players[0]["board"].size() == 1, "not while she is on the board")
	completed = true

func test_units_in_her_runs_arrive_with_a_devotee_charm():
	var d = bdb()
	var run = AdventureRun.new(d)
	run.start("base:adv_frostmere", X + "champ_hinako", 5)
	check(run.state.get("champion_id", "") == X + "champ_hinako", "a Hinako run")
	var unit = ""
	for id in d.content_card_ids():
		var c = d.cards[id]
		if c.get("type", "") == "unit" and not c.get("champion", false) and not c.get("token", false):
			unit = id
			break
	check(run.roll_unit_item(unit, "t") == X + "item_devotee_charm", "the unit comes with a Devotee's Charm")
	var other = AdventureRun.new(d)
	other.start("base:adv_frostmere", "base:champ_veyra", 5)
	check(other.roll_unit_item(unit, "t") != X + "item_devotee_charm", "not in other champions' runs")
	completed = true
