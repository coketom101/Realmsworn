extends "res://tests/suite.gd"
# One extra per battle (src/adventure/spotlight.gd): Chains, Portents, living ground, missions, monsters and speech
# bubbles never share a battle, and a road brings them one after another.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const Spotlight = preload("res://src/adventure/spotlight.gd")
const DayNight = preload("res://src/adventure/day_night.gd")
const Feel = preload("res://src/ui/adventure_feel.gd")
const Heroics = preload("res://src/engine/heroics.gd")
const ROADS = ["base:adv_ashen_road", "base:adv_crown_of_ash", "base:adv_nightmare_crown"]

func _run(seed_value, adv = ROADS[1], on = true):
	var run = AdventureRun.new(db)
	run.start(adv, "base:champ_veyra", seed_value)
	run.set_portents(true)
	run.set_living_ground(true)
	run.set_missions(true)
	run.set_wild_monsters(true)
	run.set_gilded(true)
	run.set_giants(true)
	run.set_spotlight(on)
	return run

func _battles(run) -> Array:
	return run.adventure()["nodes"].filter(func(n): return n["type"] in ["encounter", "elite", "boss"])

# Everything that battle stop `n` really has, asked from the features themselves.
func _found(run, n) -> Array:
	var out = []
	if Spotlight.chains(run, n):
		out.append("chains")
	if Spotlight.talks(run, n):
		out.append("talk")
	if run.portent_for(n) != "":
		out.append("portent")
	if run.battlefield_for(n) != "":
		out.append("ground")
	if run.monster_for(n) != "":
		out.append("monster")
	if not run.mission_for(n).is_empty():
		out.append("mission")
	if Spotlight.Gilded.is_golden(run, n):
		out.append("golden")
	return out

func test_every_battle_has_one_extra():
	var seen = {}
	for adv in ROADS:
		for s in range(1, 6):
			var run = _run(s, adv)
			for n in _battles(run):
				var got = _found(run, n)
				check(got == [Spotlight.of(run, n)], "%s %s %s has one thing going on: %s" % [adv, s, n["id"], got])
				check(_found(run, n) == got, "and always the same one")
				if n["type"] == "boss":
					check(got == ["talk"], "a boss only talks")
				seen[got[0]] = true
	for kind in ["talk", "chains", "portent", "ground", "monster", "mission"]:
		check(seen.has(kind), "%s still turns up" % kind)
	completed = true

func test_a_road_starts_plain_and_brings_them_one_after_another():
	var first = {}
	for s in range(1, 8):
		for adv in ROADS:
			var run = _run(s, adv)
			var at = DayNight.columns(run.adventure())
			var road = Spotlight.stretches(run)
			var stops = _battles(run).filter(func(n): return road.has(n["id"]) and at.has(n["id"]))
			stops.sort_custom(func(a, b): return at[a["id"]] < at[b["id"]])
			var kinds = []
			var kind_at = {}
			for n in stops:
				var k = road[n["id"]]
				check(kind_at.get(at[n["id"]], k) == k, "stops side by side are on the same stretch")
				kind_at[at[n["id"]]] = k
				if kinds.is_empty() or kinds[-1] != k:
					check(not kinds.has(k), "a stretch comes once")
					kinds.append(k)
			check(kinds[0] == "talk" and kinds.size() >= 2, "it starts plain, then the first extra comes: %s" % [kinds])
			if adv == ROADS[2]:
				check(kinds.size() == 4, "a long road has room for all three: %s" % [kinds])
			first[kinds[1]] = true
			for k in range(kinds.size()):
				var wide = kind_at.values().count(kinds[k])
				check(wide >= Spotlight.MIN_STRETCH, "every stretch has a few battles (%s %d)" % [kinds[k], wide])
			for n in _battles(run):
				if road.get(n["id"], "") == "talk":
					check(run.mission_for(n).is_empty() and run.monster_for(n) == "", "the plain stretch has no missions and no monsters")
	check(first.size() == 3, "which one comes first changes from run to run: %s" % [first.keys()])
	completed = true

func test_switched_off_extras_leave_their_place_to_the_others():
	var run = _run(4, ROADS[2])
	run.set_portents(false)
	check(not Spotlight.stretches(run).values().has("portent") and Spotlight.stretches(run).values().has("ground"), "no stretch for what is off")
	run.set_living_ground(false)
	run.set_spotlight(true, false)
	check(Spotlight.stretches(run).values().all(func(k): return k == "talk"), "with everything off every stretch is plain")
	check(_battles(run).any(func(n): return not run.mission_for(n).is_empty() or run.monster_for(n) != ""), "and missions and monsters may still come")
	completed = true

func test_runs_without_it_stay_as_they_were():
	var run = _run(3, ROADS[1], false)
	check(not Spotlight.on(run) and _battles(run).all(func(n): return Spotlight.chains(run, n) and Spotlight.talks(run, n)), "chains and talk everywhere")
	var guided = _run(3)
	guided.state["guided"] = {}
	check(not Spotlight.on(guided), "guided runs never have it")
	completed = true

func test_a_battle_is_set_up_with_its_extra_only():
	var run = _run(2, ROADS[2])
	run.state["status"] = "combat"
	for n in _battles(run):
		var kind = Spotlight.of(run, n)
		run.state["node"] = n["id"]
		run.state["combat"] = {"seed": 1, "history": [], "heroics": true}
		var cfg = run.encounter_config()
		check(cfg["player"].has("ultimate"), "your Ultimate is there in every battle")
		check(cfg["player"].has("chains") == (kind == "chains") and cfg["enemy"].has("chains") == (kind == "chains"), "chains for both sides or for nobody (%s)" % kind)
		check((str(cfg.get("portent", "")) != "") == (kind == "portent"), "the portent (%s)" % kind)
		if n["type"] == "boss":
			var whole = int(Heroics.data()["guard"]["midboss" if run.is_midboss(n) else "boss"])
			check(int(cfg["enemy"]["guard"]["pips"]) < whole and not cfg["enemy"]["guard"].has("alone"), "a boss's guard is shorter without chains to wear it down")
			check(Feel.guard_pips(run, n) == int(cfg["enemy"]["guard"]["pips"]) or run.is_midboss(n) == n.get("next", []).is_empty(), "as its preview says")
	completed = true

# A UI in the battle of a stop whose extra is `kind`.
func _battle(ui, kind) -> bool:
	for s in range(1, 30):
		ui.run = _run(s, ROADS[1])
		for n in _battles(ui.run):
			if n["type"] == "encounter" and Spotlight.of(ui.run, n) == kind:
				ui.run.state["node"] = n["id"]
				ui.run.state["status"] = "combat"
				ui.run.state["combat"] = {"seed": 1, "history": []}
				ui.start_run_battle()
				return true
	return false

func test_champions_speak_only_where_nothing_else_is_going_on():
	var ui = make_ui(5)
	ui.heroics_live = true
	for kind in ["talk", "chains", "portent", "ground"]:
		check(_battle(ui, kind), "a %s battle" % kind)
		check(ui._screen_part().talk_part()._talks_here() == (kind == "talk"), "speech bubbles in a %s battle" % kind)
		check(ui.game.players[0].has("chains") == (kind == "chains"), "chain marks in a %s battle" % kind)
	ui.free()
	completed = true

func test_main_turns_it_on_for_new_runs():
	var ui = make_ui(6)
	ui.saves.delete_run(ui.PROFILE)
	ui.start_adventure(ROADS[0], "base:starter_veyra", 7)
	check(not Spotlight.on(ui.run), "tests and tools ask for it")
	ui.run = null
	ui.saves.delete_run(ui.PROFILE)
	ui.spotlight_live = true
	ui.start_adventure(ROADS[0], "base:starter_veyra", 7)
	check(ui.run != null and Spotlight.on(ui.run) and ui.run.state["spotlight"]["chains"], "the real game has it: " + str(ui.message))
	ui.free()
	completed = true
