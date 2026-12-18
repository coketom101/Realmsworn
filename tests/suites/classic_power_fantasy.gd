extends "res://tests/suite.gd"
# P. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.ower fantasy
const Effects = preload("res://src/engine/effects.gd")
const BattleFx = preload("res://src/ui/battle_fx.gd")
const PowerFantasy = preload("res://src/engine/power_fantasy.gd")
const PF_TEST = {"unit_stats": 2.0, "champion_stats": 3.0, "effects": 2.0, "power_effects": 1.5, "nexus": 2.0,
	"level_up_needed": 0.5, "level_up": {"power": 4, "health": 4, "keywords": ["overwhelm"], "heal": true}}

func test_power_fantasy_levels_load_in_order():
	check(PowerFantasy.ordered(db) == ["base:power_story", "base:power_normal", "base:power_heroic", "base:power_mythic"], "four levels in order: " + str(PowerFantasy.ordered(db)))
	var normal = PowerFantasy.side(db, "base:power_normal", "player")
	check(normal["unit_stats"] == 1.0 and normal["effects"] == 1.0 and normal["level_up"]["power"] == 0, "Normal changes nothing")
	for id in ["base:power_heroic", "base:power_mythic"]:
		var me = PowerFantasy.side(db, id, "player")
		var foe = PowerFantasy.side(db, id, "enemy")
		check(me["champion_stats"] > 1.0 and me["effects"] > 1.0 and me["level_up"]["power"] > 0, id + " empowers your side")
		check(foe["unit_stats"] > 1.0 and foe["unit_stats"] < me["unit_stats"] and foe["nexus"] > 1.0, id + " enemies grow, less than you")
	check(PowerFantasy.side(db, "base:missing", "player")["unit_stats"] == 1.0, "an unknown level plays as printed")
	check(PowerFantasy.side(db, "", "player", {"effects": 99})["effects"] == 10.0, "multipliers are clamped")
	check(PowerFantasy.summary(db, "base:power_normal") == "No changes" and PowerFantasy.summary(db, "base:power_mythic").contains("champions x"), "settings summary")
	check(PowerFantasy.scale(3, 1.5) == 5 and PowerFantasy.scale(-2, 1.5) == -3 and PowerFantasy.scale(0, 3.0) == 0 and PowerFantasy.scale(7, 1.0) == 7, "rounding keeps sign")
	completed = true

func test_power_fantasy_scales_units_and_nexus():
	var g = runner.pf_game(PF_TEST, {"unit_stats": 1.5, "nexus": 1.5})
	check(g.players[0]["nexus"] == 40 and g.players[0]["max_nexus"] == 40 and g.players[1]["nexus"] == 30, "Nexus scaled per side")
	var r = runner.put(g, 0, "base:recruit")         # 2|1
	check(g.power_of(r) == 4 and g.health_of(r) == 2, "your follower x2: %d|%d" % [g.power_of(r), g.health_of(r)])
	var v = runner.put(g, 0, "base:veyra")           # 4|6 champion
	check(g.power_of(v) == 12 and g.health_of(v) == 18, "your champion x3")
	var t = runner.put(g, 1, "base:troll")           # 3|5
	check(g.power_of(t) == 5 and g.health_of(t) == 8, "enemy follower x1.5")
	check(g.shown_stats(0, "base:veyra") == [12, 18] and g.shown_stats(1, "base:recruit") == [3, 2], "hand display matches summons")
	# a hand-modified card scales its changed stats
	var buffed = db.with_mods("base:recruit", 0, 1, 1)
	var b = runner.put(g, 0, buffed)
	check(g.power_of(b) == 6 and g.health_of(b) == 4, "hand buff scaled too")
	# the adventure keeps the unscaled Nexus
	g.players[0]["nexus"] = 25
	check(g.base_nexus(0) == 13, "25 of 40 is 13 of 20 (rounded up)")
	g.players[0]["nexus"] = 1
	check(g.base_nexus(0) == 1, "never 0 while alive")
	var plain = runner.pf_game()
	var pr = runner.put(plain, 0, "base:recruit")
	check(plain.power_of(pr) == 2 and plain.players[0]["nexus"] == 20 and plain.base_nexus(0) == 20, "no level: as printed")
	completed = true

func test_power_fantasy_scales_effects_and_star_powers():
	var g = runner.pf_game(PF_TEST, {"effects": 1.5})
	var t = runner.put(g, 1, "base:troll")
	t["health"] = 20
	var before = g.health_of(t)
	runner.give(g, "base:bolt")                       # Deal 3 to a unit
	runner.play_on(g, t["uid"])
	g.apply({"type": "pass", "player": 1})
	var tough = 1 if g.has_kw(t, "tough") else 0
	check(g.health_of(t) == before - 6 + tough, "your spell damage x2: %d -> %d" % [before, g.health_of(t)])
	check(g.effect_amount(0, 3, {"power": "base:anything"}) == 9, "star powers and relics x2 x1.5")
	check(g.effect_amount(1, 3) == 5 and g.effect_amount(1, 0) == 0, "enemy effects x1.5")
	# buffs scale; draws do not
	var r = runner.put(g, 0, "base:recruit")
	Effects.run(g, {"op": "buff", "target": "self", "power": 2, "health": 1, "duration": "permanent"}, {"player": 0, "source": r["uid"]})
	check(g.power_of(r) == 8 and g.health_of(r) == 4, "buff +2|+1 became +4|+2")
	var hand = g.players[0]["hand"].size()
	Effects.run(g, {"op": "draw", "amount": 2}, {"player": 0, "source": -1})
	check(g.players[0]["hand"].size() == hand + 2, "draw is not scaled")
	completed = true

func test_power_fantasy_level_up_payoff():
	var g = runner.pf_game(PF_TEST)
	var v = runner.put(g, 0, "base:veyra")            # 9|15, levels at 3 survived damage -> 2 with level_up_needed 0.5
	check(g.level_progress(0, "base:veyra")["needed"] == 2, "level up in half the time")
	v["damage"] = 5
	g.players[0]["counters"]["allies_survived_damage"] = 2
	g.fx = []
	g._settle()
	check(v["card"] == "base:veyra_2", "levelled up")
	# veyra_2 is 5|7: 15|21 at x3, +4|+4 payoff, healed
	check(g.power_of(v) == 19 and g.health_of(v) == 25 and v["damage"] == 0, "level-up payoff: %d|%d" % [g.power_of(v), g.health_of(v)])
	check(g.has_kw(v, "overwhelm") and g.has_kw(v, "lifesteal"), "payoff keyword plus the form's own")
	var lv = g.fx.filter(func(e): return e.get("t") == "level_up")
	check(lv.size() == 1 and lv[0]["uid"] == v["uid"], "level-up fx for the animation")
	# without a level: printed stats only
	var plain = runner.pf_game()
	var pv = runner.put(plain, 0, "base:veyra")
	plain.players[0]["counters"]["allies_survived_damage"] = 3
	plain._settle()
	check(plain.power_of(pv) == 5 and plain.health_of(pv) == 7 and not plain.has_kw(pv, "overwhelm"), "Normal level-up as printed")
	# the clone keeps the levels (AI look-ahead)
	check(g.clone().pf(0)["champion_stats"] == 3.0, "clone keeps Power Fantasy")
	completed = true

func test_power_fantasy_in_adventures_and_fx():
	var run = runner.new_run()
	run.enter("a1")
	run.state["power_fantasy"] = "base:power_heroic"
	check(run.encounter_config()["power_fantasy"] == "base:power_heroic", "run level reaches the battle")
	run.state["combat"]["power_fantasy"] = "base:power_mythic"
	check(run.encounter_config()["power_fantasy"] == "base:power_mythic", "a started battle keeps its own level")
	var g = Combat.new(db, 3)
	g.setup({"power_fantasy": "base:power_mythic", "player": {"cards": ["base:recruit"]}, "enemy": {"cards": ["base:recruit"]}})
	check(g.log_lines.any(func(l): return l.contains("Power Fantasy: Mythic")), "battle log names the level")
	# battle animations: big and huge numbers, level-up flourish
	check(BattleFx.hit_size(3) == "normal" and BattleFx.hit_size(BattleFx.BIG_HIT) == "big" and BattleFx.hit_size(12) == "huge", "number sizes")
	var before = {"units": {5: {"side": 0, "card": "base:veyra", "health": 20, "slot": 0}}, "nexus": [20, 40], "round": 1}
	var after = {"units": {5: {"side": 0, "card": "base:veyra_2", "health": 9, "slot": 0}}, "nexus": [20, 28], "round": 1}
	var steps = BattleFx.plan(before, after, [{"t": "level_up", "uid": 5, "p": 0, "card": "base:veyra_2"}], "full")
	var hit = steps.filter(func(s): return s["anim"] == "hit")
	var nx = steps.filter(func(s): return s["anim"] == "nexus_hit")
	var lv = steps.filter(func(s): return s["anim"] == "level_up")
	check(hit.size() == 1 and hit[0]["size"] == "huge", "11 damage is a huge number")
	check(nx.size() == 1 and nx[0]["size"] == "huge" and nx[0]["amount"] == 12, "Nexus hit size")
	check(lv.size() == 1 and lv[0]["uid"] == 5 and lv[0]["big"], "level-up flourish planned")
	check(BattleFx.plan(before, after, [{"t": "level_up", "uid": 99}], "full").filter(func(s): return s["anim"] == "level_up").is_empty(), "no flourish for a unit that is gone")
	check(BattleFx.plan(before, after, [{"t": "level_up", "uid": 5}], "off").is_empty(), "effects off: nothing")
	completed = true
