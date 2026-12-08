extends "res://tests/suite.gd"
# Quick runs (modes.json base:mode_quick): a six-stop generated road with its own rewards.
const Modes = preload("res://src/adventure/modes.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const SaveSystem = preload("res://src/save/save_system.gd")
const Validator = preload("res://src/content/validator.gd")
const Progression = preload("res://src/progression/progression.gd")
const T0 = 1796342400   # 2026-12-04 00:00 UTC
const MODE = "base:mode_quick"

# Stops on the longest walk from a start stop to the end.
func _longest(adv) -> int:
	var nodes = {}
	for n in adv["nodes"]:
		nodes[n["id"]] = n
	var memo = {}
	var best = 0
	for s in adv["start"]["nodes"]:
		best = max(best, _walk(nodes, s, memo))
	return best

func _walk(nodes, id, memo) -> int:
	if memo.has(id):
		return memo[id]
	var most = 0
	for nx in nodes[id].get("next", []):
		most = max(most, _walk(nodes, nx, memo))
	memo[id] = most + 1
	return most + 1

func test_quick_road_is_six_stops():
	var m = Modes.new(db, SaveSystem.new().new_profile("tquick"))
	check(db.modes.has(MODE), "the Quick Road mode is loaded")
	check(m.why_locked(MODE, T0) == "", "open from the start")
	check(m.order()[0] == MODE, "listed first")
	var v = Validator.new(db)
	for s in range(1, 13):
		var adv = m.build(MODE, T0, s)["adventure"]
		check(_longest(adv) == 6, "six stops on every walk (seed %d: %d)" % [s, _longest(adv)])
		var types = adv["nodes"].map(func(n): return n["type"])
		check(types.count("boss") == 1 and types.has("champion") and types.has("healer"), "one boss, a support champion and a healer")
		check(adv["nodes"].all(func(n): return not n.has("secret") and not n.get("hidden", false)), "no hidden trail")
		check(v.validate("adventures", adv).is_empty(), "the map validates: " + str(v.validate("adventures", adv)))
	completed = true

func test_quick_run_plays_and_pays_its_own_rewards():
	var profile = SaveSystem.new().new_profile("tquickpay")
	var m = Modes.new(db, profile)
	var built = m.build(MODE, T0, 5)
	var run = AdventureRun.new(db)
	run.start(built["adventure"], "base:champ_veyra", built["seed"], {}, [], "random", built["opts"])
	run.state["mode_id"] = MODE
	check(run.state.has("generated") and run.adventure()["rewards"]["win"].has("stardust"), "the run carries the mode's rewards")
	# Walk the road: win every battle, take the first reward, leave other stops.
	var guard = 0
	while run.state["status"] != "won" and guard < 60:
		guard += 1
		match run.state["status"]:
			"map":
				var open = run.available_nodes()
				if open.is_empty():
					break
				run.enter(open[0])
			"combat":
				run.finish_combat(0, int(run.state["nexus"]))
			"reward":
				run.choose_reward(0)
			_:
				run.leave()
	check(run.state["status"] == "won", "the quick road can be finished (%s after %d steps)" % [run.state["status"], guard])
	check(guard <= 20, "and it is short: %d steps" % guard)
	var pr = Progression.new(db, profile)
	var before = pr.currency("stardust")
	var res = pr.apply_run(run.state)
	check(int(res["currencies"].get("stardust", 0)) == 20 and pr.currency("stardust") == before + 20, "a win pays the mode's stardust: " + str(res["currencies"]))
	completed = true
