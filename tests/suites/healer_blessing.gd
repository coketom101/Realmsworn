extends "res://tests/suite.gd"
# Healer blessing (engagement round 23, 2026-12-13): runs reached the final boss holding about 85 gold with nothing
# left to buy, and the stop before most final bosses is a healer. A healer also sells one blessing: more max Nexus
# health for gold (AdventureRun.buy_blessing).
const AdventureRun = preload("res://src/adventure/adventure_run.gd")

func _healer_run() -> Variant:
	var run = AdventureRun.new(db)
	run.start("base:adv_undercity", "base:champ_veyra", 11)
	for n in run.adventure()["nodes"]:
		if n["type"] == "healer":
			run.state["node"] = n["id"]
			run.state["status"] = "healer"
			return run
	return null

func test_a_healer_sells_one_blessing_for_gold():
	var run = _healer_run()
	check(run != null, "Undercity has a healer")
	var price = run.blessing_price()
	check(price == 40 + 10 * int(run.adventure().get("difficulty", 1)), "the price follows the road's stars (%d)" % price)
	run.state["gold"] = price - 1
	check(not run.can_bless() and not run.buy_blessing(), "not without the gold")
	run.state["gold"] = price + 5
	var top = int(run.state["max_nexus"])
	var hp = int(run.state["nexus"])
	check(run.buy_blessing(), "bought")
	check(int(run.state["max_nexus"]) == top + AdventureRun.BLESSING_MAX and int(run.state["nexus"]) == hp + AdventureRun.BLESSING_MAX, "more max Nexus, healed at once")
	check(int(run.state["gold"]) == 5, "the gold is paid")
	run.state["gold"] = price * 3
	check(not run.can_bless(), "once per healer")
	check(run.use_healer() and run.state["status"] != "healer", "resting still moves on")
	completed = true

func test_guided_runs_have_no_blessing():
	var run = _healer_run()
	run.state["guided"] = true
	run.state["gold"] = 999
	check(not run.can_bless(), "the guided adventure keeps its healer plain")
	completed = true

func test_the_healer_page_shows_the_blessing():
	var ui = make_ui(3)
	var run = _healer_run()
	run.state["gold"] = run.blessing_price()
	ui.run = run
	ui.show_run()
	var b = ui.screen_root.find_child("HealBlessing", true, false)
	check(b != null and not b.disabled, "a blessing button on the healer page")
	completed = true
