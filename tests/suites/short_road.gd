extends "res://tests/suite.gd"
# The quick length of an adventure (2026-12-25, src/adventure/short_road.gd, src/ui/length_choice.gd): fewer of the
# adventure's own stops, pay by its length, and what stays with the full length.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const ShortRoad = preload("res://src/adventure/short_road.gd")
const MapHunter = preload("res://src/adventure/map_hunter.gd")
const Structure = preload("res://src/adventure/adventure_structure.gd")
const RunCode = preload("res://src/adventure/run_code.gd")
const Ascent = preload("res://src/adventure/ascent.gd")
const PackManager = preload("res://src/packs/pack_manager.gd")
const ADV = "base:adv_ashen_road"
const LONG = "base:adv_nightmare_crown"
const CHAMP = "base:champ_veyra"

func _quick(adv_id, seed_value, content = null):
	var run = AdventureRun.new(content if content != null else db)
	run.start(adv_id, CHAMP, seed_value, {}, [], "", {"short": true})
	return run

func test_every_adventure_has_a_quick_road_of_its_own_stops():
	var all = CardDB.new()
	all.load_pack("res://content/base")
	PackManager.new("user://test_no_user_packs", "res://content/packs").load_into(all)
	var ids = all.adventures.keys().filter(func(id): return not Structure.opening(all.adventures[id]).is_empty())
	check(ids.size() >= 30, "base and pack adventures: %d" % ids.size())
	for id in ids:
		var adv = all.adventures[id]
		check(ShortRoad.fits(adv), id + " has a quick length")
		if not ShortRoad.fits(adv):
			continue
		var s = ShortRoad.summary(adv)
		var big = adv.get("nightmare", false) or int(adv["difficulty"]) >= ShortRoad.MIDBOSS_STARS
		check(s["stops"] == (8 if big else 7) and s["battles"] == (4 if big else 3), "%s: %s" % [id, str(s)])
		check(s["share"] >= 0.25 and s["share"] <= 0.6 and s["full"] == MapHunter.road_length(adv), "%s pays by its length: %s" % [id, str(s)])
		var own = adv["nodes"].map(func(n): return n["id"])
		for seed_value in [3, 77]:
			var nodes = ShortRoad.nodes(adv, seed_value)
			var by_id = {}
			for n in nodes:
				by_id[n["id"]] = n
			check(by_id.size() == nodes.size() and nodes.all(func(n): return own.has(n["id"]) and not n.has("secret")), id + ": its own stops, each once, none hidden")
			var seen = {adv["start"]["nodes"][0]: true}
			var walk = seen.keys()
			var ends = []
			while not walk.is_empty():
				var n = by_id[walk.pop_back()]
				if n["next"].is_empty():
					ends.append(n["id"])
				for to in n["next"]:
					check(int(by_id[to]["x"]) == int(n["x"]) + 1, "%s: %s leads one step on" % [id, n["id"]])
					if not seen.has(to):
						seen[to] = true
						walk.append(to)
			check(seen.size() == nodes.size() and ends == [ShortRoad.final_boss(adv)["id"]], "%s: every stop can be reached and only the boss ends the road" % id)
			check(MapHunter.road_length({"nodes": nodes, "start": adv["start"]}) == s["stops"], id + ": one walk is as long as the menus say")
	completed = true

func test_quick_run_map_and_numbers():
	var full = AdventureRun.new(db)
	full.start(LONG, CHAMP, 5)
	check(not ShortRoad.on(full.state) and full.adventure()["nodes"].size() == db.adventures[LONG]["nodes"].size(), "the full length stays as it is")
	var run = _quick(LONG, 5)
	var again = _quick(LONG, 5)
	check(JSON.stringify(run.adventure()["nodes"]) == JSON.stringify(again.adventure()["nodes"]), "the same seed gives the same quick road")
	var others = range(6, 12).filter(func(s): return JSON.stringify(ShortRoad.nodes(db.adventures[LONG], s)) != JSON.stringify(ShortRoad.nodes(db.adventures[LONG], 5)))
	check(others.size() >= 4, "other seeds pick other stops: %d of 6" % others.size())
	var adv = run.adventure()
	check(str(adv["name"]).ends_with("(Quick)") and not str(db.adventures[LONG]["name"]).ends_with("(Quick)"), "its name says so: " + str(adv["name"]))
	check(int(adv["xp"]["completion"]) == int(round(int(db.adventures[LONG]["xp"]["completion"]) * ShortRoad.share(run.state))), "finish XP by its length")
	check(ShortRoad.OFF.all(func(k): return adv[k] == false), "no Hunter, rival, giant or nightfall on it")
	run.set_hunter(true)
	run.set_giants(true)
	run.set_rival(true)
	run.set_day_night(true)
	check(not run.state.has("hunter") and not run.state.has("rival") and not run.state.has("night"), "even when they are switched on")
	var boss = ShortRoad.final_boss(adv)
	check(not run.legendary_relic_stop(run.node(boss["id"])) and full.legendary_relic_stop(full.node(boss["id"])), "legendary relics need the full Nightmare")
	# a save keeps the road
	var back = AdventureRun.new(db, JSON.parse_string(JSON.stringify(run.state)))
	check(back.adventure()["name"] == adv["name"] and back.adventure()["nodes"].size() == adv["nodes"].size(), "a saved quick run comes back with its road")
	completed = true

func test_quick_nightmares_are_tougher_stop_by_stop():
	var plain = {"nexus": 0, "power": 0}
	var night = _quick(LONG, 5)
	check(ShortRoad.harder(night)["nexus"] > 0 and ShortRoad.harder(night)["power"] > 0, "a quick Nightmare's enemies get more")
	check(ShortRoad.harder(_quick(ADV, 5)) == plain, "a quick normal road's do not")
	var full = AdventureRun.new(db)
	full.start(LONG, CHAMP, 5)
	check(ShortRoad.harder(full) == plain, "nor the full Nightmare's")
	# the same final boss after the same number of wins
	var sizes = []
	for run in [full, night]:
		run.state["node"] = ShortRoad.final_boss(run.adventure())["id"]
		run.state["status"] = "combat"
		run.state["combat"] = {"seed": 5, "history": []}
		var side = run.encounter_config()["enemy"]
		sizes.append(int(side.get("nexus", 0)))
	check(sizes[1] > sizes[0], "its boss has more Nexus: %s" % str(sizes))
	completed = true

func _state(run, won) -> Dictionary:
	run.state["status"] = "won" if won else "lost"
	run.state["stats"]["wins"] = 4
	run.state["xp"] = 100
	return run.state

func test_quick_pay_and_what_needs_the_full_length():
	var ui = runner.make_adventure_ui()
	var prog = ui.progression
	ui.profile["adventures"]["completed"].erase(ADV)
	prog.record(CHAMP)["adventures"].erase(ADV)
	var run = _quick(ADV, 9)
	var share = ShortRoad.share(run.state)
	var paid = prog.apply_run(_state(run, true))
	check(int(ui.profile["adventures"]["completed"].get(ADV, 0)) == 1, "a quick win completes the adventure (unlocks)")
	var h = prog.record(CHAMP)["adventures"][ADV]
	check(int(h.get("quick", 0)) == 1 and int(h.get("won", 0)) == 0 and not h.has("mark"), "kept apart from full wins: " + str(h))
	check(not paid.has("first_win") and not paid.has("reward_slot"), "no first-win reward or reward slot")
	var full = AdventureRun.new(db)
	full.start(ADV, CHAMP, 9)
	var whole = prog.apply_run(_state(full, true))
	check(whole.has("first_win"), "the first full win still pays its reward")
	check(int(paid["currencies"].get("stardust", 0)) > 0 and absi(int(paid["currencies"]["stardust"]) - int(round(int(whole["currencies"]["stardust"]) * share))) <= 1,
		"stardust %s of %s at %.2f" % [paid["currencies"].get("stardust"), whole["currencies"].get("stardust"), share])
	full = AdventureRun.new(db)
	full.start(LONG, CHAMP, 9)
	check(not Ascent.counts(db, _quick(LONG, 9).state) and Ascent.counts(db, full.state), "Ascent levels need the full length")
	completed = true

func test_quick_run_codes():
	var run = _quick(ADV, 1234)
	var code = RunCode.for_run(db, run.state, RunCode.setup_of(db, {}))
	var info = RunCode.read(db, code)
	check(info["error"] == "" and info["short"] and info["id"] == ADV and info["seed"] == 1234, "a quick run's code keeps its length: " + str(info.get("error")))
	check(RunCode.lines(db, info, {}).has("Length: quick"), "and the preview says so")
	var full = AdventureRun.new(db)
	full.start(ADV, CHAMP, 1234)
	var plain = RunCode.for_run(db, full.state, RunCode.setup_of(db, {}))
	check(not RunCode.read(db, plain)["short"] and plain.length() < code.length() + 1, "a full run's code is written as before")
	completed = true

func test_the_choice_on_the_world_map_and_setup_page():
	var ui = runner.make_adventure_ui()
	if ui.saves.load_run(ui.PROFILE) != null:
		ui.saves.delete_run(ui.PROFILE)
	ShortRoad.want(ui.profile, false)
	var setup = ui.menus.adventure_setup()
	setup.open(ADV, "", CHAMP)
	var quick = ui.screen_root.find_child("LengthQuick", true, false)
	check(quick != null and quick.text.contains("7 stops"), "the setup page offers the quick length")
	check(not setup.quick(), "full length by default")
	quick.pressed.emit()
	check(ShortRoad.wanted(ui.profile) and setup.quick() and setup.summary().contains("Quick length"), "a press picks it and it is remembered")
	setup.embark()
	check(ui.run != null and ShortRoad.on(ui.run.state) and ui.run.adventure()["nodes"].size() < 14, "it sets out on the quick road")
	check(int(ui.run.state.get("ascent", 0)) == 0 and str(ui.run.state.get("share_code", "")) != "", "without an Ascent level, with a run code")
	ui.saves.delete_run(ui.PROFILE)
	ShortRoad.want(ui.profile, false)
	completed = true
