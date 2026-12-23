extends "res://tests/suite.gd"
# Portents (src/adventure/portents.gd): about a third of battle stops roll one rule both sides play under.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const Portents = preload("res://src/adventure/portents.gd")
const ADV = "base:adv_ashen_road"

func _run(seed_value, on = true):
	var run = AdventureRun.new(db)
	run.start(ADV, "base:champ_veyra", seed_value)
	run.set_portents(on)
	return run

func _battles(run) -> Array:
	return run.adventure()["nodes"].filter(func(n): return n["type"] in ["encounter", "elite", "boss"])

func test_off_unless_the_run_has_them():
	var run = _run(5, false)
	for n in run.adventure()["nodes"]:
		check(run.portent_for(n) == "", "a run without portents rolls none")
	completed = true

func test_some_battle_stops_roll_one_and_it_never_changes():
	var battles = 0
	var rolled = 0
	for s in range(1, 9):
		var run = _run(s)
		for n in run.adventure()["nodes"]:
			var p = run.portent_for(n)
			check(p == run.portent_for(n), "the same stop always has the same portent")
			if not n["type"] in ["encounter", "elite", "boss"]:
				check(p == "", "stops that are not battles have none")
				continue
			battles += 1
			if p != "":
				rolled += 1
				check(Portents.is_portent(db, p), "a portent is a portent power")
	var share = float(rolled) / max(1, battles)
	check(share > 0.2 and share < 0.5, "about a third of battle stops roll one (%d of %d)" % [rolled, battles])
	# Stops named one after another roll on their own (hash() gave neighbours the same luck: whole roads of portents).
	var same = 0
	var pairs = 0
	for s in range(1, 9):
		var run = _run(s)
		var list = _battles(run)
		for i in range(1, list.size()):
			pairs += 1
			if (run.portent_for(list[i]) != "") == (run.portent_for(list[i - 1]) != ""):
				same += 1
	var alike = float(same) / max(1, pairs)
	check(alike > 0.4 and alike < 0.7, "neighbouring stops roll apart (alike %d of %d, 55%% by chance)" % [same, pairs])
	var guided = _run(3)
	guided.state["guided"] = {}
	check(_battles(guided).all(func(n): return guided.portent_for(n) == ""), "guided runs have none")
	completed = true

func test_regional_road_rolls_its_own_or_general_ones():
	var adv_id = "base:adv_frostmere"
	var region = Portents.region_of(db.adventures[adv_id])
	var pools = Portents.pools(db)
	check(pools.has(region) and not pools[region].is_empty(), "the road's region has portents of its own (%s)" % region)
	check(pools["any"].size() >= 10, "and there are general ones")
	var seen_local = false
	check(Portents.region_of({"region": "Ashfall Keep"}) == "Iron Dominion", "old homeland names map to their region")
	for s in range(1, 30):
		var run = AdventureRun.new(db)
		run.start(adv_id, "base:champ_veyra", s)
		run.set_portents(true)
		for n in _battles(run):
			var p = run.portent_for(n)
			if p == "":
				continue
			var regions = db.powers[p]["portent"].get("regions", [])
			check(regions.is_empty() or regions.has(region), "a portent fits the road (%s)" % p)
			if not regions.is_empty():
				seen_local = true
	check(seen_local, "regional portents come up on their own road")
	completed = true

func test_both_sides_play_under_it():
	var found = []
	for s in range(1, 60):
		var run = _run(s)
		runner.to_first_battle(run)
		if run.state["status"] != "combat":
			continue
		var p = run.portent_for(run.current_node())
		if p != "":
			found = [run, p]
			break
	check(not found.is_empty(), "a seed whose first battle has a portent")
	if found.is_empty():
		completed = true
		return
	var run = found[0]
	var p = found[1]
	var cfg = run.encounter_config()
	check(cfg["portent"] == p, "the battle names its portent")
	check(cfg["player"]["powers"].has(p) and cfg["enemy"]["powers"].has(p), "you and the enemy both get it")
	check(run.stop_enemy_powers(run.current_node()).any(func(e): return e[0] == p and e[1] == "portent"), "the stop preview lists it as a portent")
	check(not run.state["powers"].has(p), "it is never one of your held powers")
	var g = runner.play_run_battle(run)
	check(g.error == "", "the battle plays out with it")
	completed = true

func test_every_portent_plays_out():
	var ids = Portents.pools(db).values().reduce(func(a, l): return a + l, [])
	check(ids.size() >= 30, "thirty portents (%d)" % ids.size())
	var seen = {}
	for id in ids:
		if seen.has(id):
			continue
		seen[id] = true
		var p = db.powers[id]
		check(int(p.get("weight", 1)) == 0 and not p.get("universal", false), "%s is never offered" % id)
		check(str(p.get("text", "")).begins_with("Portent. "), "%s says it is a portent" % id)
		var cfg = db.encounters["base:enc_pit"].duplicate(true)
		cfg["player"]["powers"] = cfg["player"].get("powers", []) + [id]
		cfg["enemy"]["powers"] = cfg["enemy"].get("powers", []) + [id]
		var g = Combat.new(db, 3)
		g.setup(cfg)
		var bots = [AIPlayer.new("midrange"), AIPlayer.new("aggressive")]
		var steps = 0
		while g.phase != "over" and g.error == "" and steps < 2000:
			steps += 1
			var pl = g.priority
			if g.phase == "mulligan":
				pl = 0 if not g.players[0]["mulligan_done"] else 1
			if not g.apply(bots[pl].choose(g, pl)):
				break
		check(g.error == "" and g.phase == "over", "a battle under %s plays out: %s" % [id, g.error])
	completed = true

func test_map_badge_preview_and_battle_chip():
	var ui = make_ui(71)
	ui.portents_live = true
	ui.profile["settings"].erase("portents")   # the default: on
	ui.saves.delete_run(ui.PROFILE)
	var id = ""
	for s in range(300, 380):
		ui.start_adventure(ADV, "base:starter_veyra", s)
		check(ui.run.state.get("portents", false), "a new run takes the Portents setting")
		for o in ui.run.available_nodes():
			ui.run.enter(o)
			if ui.run.state["status"] == "reward":
				ui.run.choose_reward(0)
			break
		for o in ui.run.available_nodes():
			if ui.run.node(o)["type"] in ["encounter", "elite"] and ui.run.portent_for(ui.run.node(o)) != "":
				id = o
		if id != "":
			break
		ui.saves.delete_run(ui.PROFILE)
	check(id != "", "a run with a portent stop on the road")
	if id != "":
		ui.show_run()
		var a = ui.adventure_ui
		check(ui.screen_root.find_children("*", "", true, false).any(func(c): return c.get("portent") == true), "the map marks the stop")
		a.open_stop_preview(id)
		check(a.stop_preview != null and a.stop_preview.find_child("PortentCaption", true, false) != null, "the stop preview names the portent")
		a.close_stop_preview()
		ui.profile["settings"]["stop_preview"] = false
		a._on_stop(id)
		check(ui.run.state["status"] == "combat", "into the battle")
		ui._refresh()
		check(ui.battle_portent == ui.run.portent_for(ui.run.node(id)), "the battle knows its portent")
		check(runner.battle_rule(ui, "PortentChip", str(ui.db.powers[ui.battle_portent]["name"])), "the battle bar shows the portent")
	ui.saves.delete_run(ui.PROFILE)
	ui.profile["settings"]["portents"] = false
	ui.start_adventure(ADV, "base:starter_veyra", 301)
	check(not ui.run.state.get("portents", false), "with the setting off a new run has none")
	ui.saves.delete_run(ui.PROFILE)
	# start_adventure saves the profile, which later suites share: leave the settings as they were
	ui.profile["settings"].erase("portents")
	ui.profile["settings"].erase("stop_preview")
	ui.saves.save(ui.PROFILE, ui.profile)
	ui.free()
	completed = true
