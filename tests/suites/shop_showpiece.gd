extends "res://tests/suite.gd"

# Engagement round 29: shops on 3-star roads and harder show a showpiece, an epic-or-better power at a big price
# (RunPressure.SHOWPIECE_*), only for boosted player power; buying it grows the enemy like a power reward.

const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const RunPressure = preload("res://src/adventure/run_pressure.gd")

func _shop(adv_id, power):
	var run = AdventureRun.new(db)
	run.start(adv_id, "base:champ_veyra", 7)
	run.state["power_fantasy"] = power
	run.state["status"] = "shop"
	run.state["offer"] = run._make_shop({"cards": 3})
	return run

func _showpieces(run) -> Array:
	return run.state["offer"]["items"].filter(func(w): return w.get("showpiece", false))

func test_harder_roads_show_a_showpiece():
	var run = _shop("base:adv_undercity", "base:power_story")
	var shown = _showpieces(run)
	check(shown.size() == 1, "a 3-star road shop has one showpiece (%d)" % shown.size())
	if shown.size() == 1:
		var w = shown[0]
		check(w["kind"] == "power", "the showpiece is a power")
		check(AdventureRun.RARITY_RANK.get(run.power_rarity(w["id"]), 0) >= AdventureRun.RARITY_RANK["epic"], "it is epic or better")
		check(int(w["price"]) >= 90, "it costs a lot (%d gold)" % int(w["price"]))
		var others = run.state["offer"]["items"].filter(func(o): return o["kind"] == "power" and not o.get("showpiece", false))
		check(others.all(func(o): return o["id"] != w["id"]), "it is not the shop's other power")
	completed = true

func test_easy_roads_and_balanced_have_none():
	check(_showpieces(_shop("base:adv_frostmere", "base:power_story")).is_empty(), "no showpiece on a 2-star road")
	check(_showpieces(_shop("base:adv_undercity", "base:power_normal")).is_empty(), "no showpiece under Balanced power")
	completed = true

func test_buying_it_grows_the_enemy_like_a_reward():
	var run = _shop("base:adv_undercity", "base:power_story")
	var items = run.state["offer"]["items"]
	var at = -1
	for i in range(items.size()):
		if items[i].get("showpiece", false):
			at = i
	check(at >= 0, "the shop has a showpiece")
	if at >= 0:
		run.state["gold"] = 500
		var before = RunPressure.counted_powers(run)
		check(run.buy(at), "it can be bought")
		check(is_equal_approx(RunPressure.counted_powers(run), before + RunPressure.SHOWPIECE_COUNTS), "the enemy counts it as a power offer")
		check(run.state["powers"].has(items[at]["id"]), "you hold the power")
	completed = true
