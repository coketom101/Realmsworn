extends "res://tests/suite.gd"
# The map Hunter (src/adventure/map_hunter.gd, src/ui/hunter_ui.gd): which roads hunt, how your lead moves, being
# caught at a quiet stop, turning on it early, the fight and its rewards, saves, run codes, the setting and the map.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const MapHunter = preload("res://src/adventure/map_hunter.gd")
const Grudges = preload("res://src/adventure/grudges.gd")
const HunterUI = preload("res://src/ui/hunter_ui.gd")
const RunBar = preload("res://src/ui/run_bar.gd")
const RunCode = preload("res://src/adventure/run_code.gd")
const SettingsModel = preload("res://src/ui/settings_model.gd")

const ADV = "base:adv_undercity"        # 3 stars
const EASY = "base:adv_ashen_road"      # 1 star
const NIGHTMARE = "base:adv_nightmare_ashen_road"
const CHAMP = "base:champ_veyra"

func _run(seed_value = 42, adv = ADV, hunt = true):
	var run = AdventureRun.new(db)
	run.start(adv, CHAMP, seed_value)
	run.set_hunter(hunt)
	return run

# Marks the road walked up to a stop from which one of `types` is open next; returns that open stop's id.
func _walk_to(run, types) -> String:
	for i in range(60):
		for id in run.available_nodes():
			if types.has(str(run.node(id)["type"])):
				return str(id)
		var nx = str(run.available_nodes()[0])
		run.state["completed"].append(nx)
		run.state["position"] = nx
	check(false, "the road has a stop of " + str(types))
	return ""

func _take_rewards(run):
	var guard = 0
	while run.state["status"] == "reward" and guard < 12:
		run.choose_reward(0)
		guard += 1

func test_which_roads_hunt():
	check(MapHunter.active(_run().state), "a 3-star road hunts")
	check(MapHunter.active(_run(42, NIGHTMARE).state), "a Nightmare hunts")
	check(str(_run().state["notice"]).contains("on your trail"), "the first map tells you so")
	check(not MapHunter.active(_run(42, EASY).state), "a 1-star road does not")
	check(not _run(42, ADV, false).state.has("hunter"), "switched off, nothing follows")
	var run = _run()
	run.set_hunter(false)
	check(not run.state.has("hunter") and not run.state.has("hunt"), "and it can be taken off a run")
	var guided = _run()
	guided.state["guided"] = "guided"
	MapHunter.cast(guided)
	check(not guided.state.has("hunter"), "guided runs never hunt")
	var ladder = _run()
	ladder.state["mode"] = "ladder"
	MapHunter.cast(ladder)
	check(not ladder.state.has("hunter"), "ladder rungs never hunt")
	completed = true

func test_every_hard_road_gives_a_fair_lead():
	var hunted = 0
	for id in db.adventures:
		var adv = db.adventures[id]
		if not adv.get("nightmare", false) and int(adv.get("difficulty", 1)) < MapHunter.MIN_STARS:
			continue
		if MapHunter.road_length(adv) < MapHunter.MIN_ROAD:
			continue
		hunted += 1
		var lead = MapHunter.start_lead(adv)
		var share = MapHunter.catch_share(adv, lead)
		check(share > 0.0 and share <= MapHunter.CATCH_SHARE, "%s: %d stops of lead catch %d%% of random walks" % [id, lead, int(share * 100)])
	check(hunted >= 10, "most hard roads hunt (%d)" % hunted)
	completed = true

func test_how_the_lead_moves():
	var run = _run()
	var s = run.state
	var start = MapHunter.lead(s)
	check(start >= MapHunter.MIN_LEAD, "it starts some stops behind (%d)" % start)
	check(MapHunter.lead_after(3, 6, {"type": "shop"}) == 2, "a shop costs a stop")
	check(MapHunter.lead_after(3, 6, {"type": "encounter"}) == 3, "a battle keeps the lead")
	check(MapHunter.lead_after(3, 6, {"type": "elite"}) == 4 and MapHunter.lead_after(6, 6, {"type": "boss"}) == 6, "elites and bosses win one back, up to the start")
	var rest = _walk_to(run, ["shop", "healer", "power", "champion", "gold", "event", "item"])
	run.enter(rest)
	check(MapHunter.lead(s) == start - 1 and s["node"] == rest, "entering a quiet stop with room to spare only costs a stop")
	var fight = _run()
	var b = _walk_to(fight, ["encounter"])
	fight.enter(b)
	fight.finish_combat(0, 20)
	check(MapHunter.lead(fight.state) == start, "a battle won keeps it")
	var elite = _run()
	elite.state["hunter"]["lead"] = 2
	elite.enter(_walk_to(elite, ["elite"]))
	elite.finish_combat(0, 20)
	check(MapHunter.lead(elite.state) == 3, "an elite won gains one")
	completed = true

func test_caught_at_a_quiet_stop():
	var run = _run()
	var s = run.state
	var stop = _walk_to(run, ["shop"])
	var trail = s["completed"].duplicate()
	s["hunter"]["lead"] = 1
	check(MapHunter.catches_at(s, run.node(stop)) and MapHunter.stop_text(s, run.node(stop)).contains("catches you"), "the map warns")
	run.enter(stop)
	check(s["status"] == "combat" and s["node"] == MapHunter.ID, "the Hunter fights you first")
	var cfg = run.encounter_config()
	check(str(cfg["name"]) == "The Hunter", "its own battle: " + str(cfg["name"]))
	var gems = int(cfg["enemy"].get("gems", 1))
	s["hunter"]["early"] = true
	check(gems == int(run.encounter_config()["enemy"].get("gems", 1)) + MapHunter.CAUGHT_GEMS, "it starts with more mana for catching you")
	s["hunter"]["early"] = false
	# the run survives a save in the middle of the chase
	var back = AdventureRun.new(db)
	back.state = JSON.parse_string(JSON.stringify(s))
	check(str(back.encounter_config()["name"]) == "The Hunter", "and loads back into the same fight")
	var gold = int(s["gold"])
	run.finish_combat(0, 12)
	check(s["status"] == "reward" and int(s["gold"]) >= gold + int(MapHunter.CAUGHT_REWARD["gold"]), "beating it pays gold and a power")
	_take_rewards(run)
	check(s["status"] == "shop" and s["node"] == stop, "then the shop opens: %s at %s" % [s["status"], s["node"]])
	check(s["completed"] == trail and not MapHunter.active(s), "the fight is no stop of the road, and the Hunter is gone")
	run.leave()
	check(s["position"] == stop and s["completed"].count(stop) == 1 and not s["completed"].has(MapHunter.ID), "the road goes on from the shop")
	completed = true

func test_turning_on_it():
	var run = _run()
	var s = run.state
	_walk_to(run, ["shop"])
	s["hunter"]["lead"] = MapHunter.REACH + 1
	check(not MapHunter.can_fight(s) and not run.enter(MapHunter.ID) and s["status"] == "map", "too far behind to turn on")
	s["hunter"]["lead"] = MapHunter.REACH
	var at = s["position"]
	check(run.enter(MapHunter.ID) and s["status"] == "combat", "close enough: the fight starts")
	run.finish_combat(0, 12)
	check(s["offer"].get("options", s["offer"].get("choices", [])).size() > 0, "a choice waits: " + str(s["offer"].keys()))
	for id in s["offer"].get("options", s["offer"].get("choices", [])):
		check(run.power_rarity(str(id)) == "legendary", "legendary powers only: " + str(id))
	_take_rewards(run)
	check(s["status"] == "map" and s["position"] == at and s["node"] == "", "and you stand where you stood")
	check(not MapHunter.active(s) and not run.enter(MapHunter.ID), "beaten once, it is gone")
	completed = true

func test_losing_to_it():
	var run = _run()
	var s = run.state
	s["revives"] = 1
	var stop = _walk_to(run, ["shop"])
	s["hunter"]["lead"] = 1
	run.enter(stop)
	run.finish_combat(1, 0)
	check(s["status"] == "defeated", "a revive is offered: " + s["status"])
	run.use_revive()
	check(s["status"] == "combat" and s["node"] == MapHunter.ID, "and the same fight starts again")
	s["revives"] = 0
	run.finish_combat(1, 0)
	check(s["status"] == "lost", "without one the run is lost")
	check(s.get("fell_to", {}).is_empty(), "the Hunter keeps no grudge: it follows you on every hard road as it is")
	completed = true

func test_beside_a_grudge_foe():
	var plain = _run(77).state["hunter"]["stop"]["enemy"]
	var run = _run(77, ADV, false)
	var elite = run.adventure()["nodes"].filter(func(n): return n["type"] == "elite" and not n.has("secret"))[0]
	var g = {"key": "old", "name": "Old Foe", "type": "elite", "enemy": run.foes().playable(elite["enemy"]).duplicate(true),
		"stolen": [], "wins": 9, "beat": [CHAMP], "tier": 1}
	var at = Grudges.place(run, g, "")
	check(at != "", "a grudge foe is on the road")
	run.set_hunter(true)
	check(MapHunter.active(run.state), "and the Hunter behind you")
	var enemy = run.state["hunter"]["stop"]["enemy"]
	check(enemy["nexus"] == plain["nexus"], "it takes nothing from the grudge foe's bigger Nexus: %s, %s" % [enemy["nexus"], plain["nexus"]])
	check(not enemy.has("grudge"), "nor its grudge")
	completed = true

func test_same_seed_same_hunter():
	var a = _run(7).state["hunter"]
	var b = _run(7).state["hunter"]
	check(JSON.stringify(a) == JSON.stringify(b), "the run seed decides the Hunter")
	var foe = MapHunter.pick_foe(_run(7), db.adventures[ADV])
	check(str(db.foes[foe].get("archetype", "")) == MapHunter.ARCHETYPE, "it is one of the hunters: " + foe)
	completed = true

func test_run_codes_carry_the_hunter():
	var setup = RunCode.setup_of(db, {})
	var with = RunCode.read(db, RunCode.for_run(db, _run().state, setup))
	var without = RunCode.for_run(db, _run(42, ADV, false).state, setup)
	check(with["error"] == "" and with["hunter"], "a hunted run says so in its code: " + str(with["error"]))
	check(not RunCode.read(db, without)["hunter"], "one without does not")
	check(RunCode.lines(db, with, setup).has("The Hunter: on"), "and the preview names it")
	completed = true

func test_setting_and_start():
	check(bool(SettingsModel.DEFAULTS["map_hunter"]) and SettingsModel.TAB_KEYS["gameplay"].has("map_hunter"), "on by default, on the Gameplay tab")
	var ui = make_ui(3)
	check(not ui.hunt_on(), "tests and tools get no Hunter")
	ui.hunt_live = true
	check(ui.hunt_on(), "the game does")
	ui.profile["settings"]["map_hunter"] = false
	check(not ui.hunt_on(), "unless the setting is off")
	ui.profile["settings"]["map_hunter"] = true
	ui.saves.delete_run(ui.PROFILE)   # (another suite may have left one in progress)
	ui.profile["adventures"]["won"] = 9
	ui.profile.erase("road_extras")
	ui.start_mode("base:mode_starfall", CHAMP, 77)   # (five stars)
	check(ui.run != null and ui.run.state.get("hunt", false), "a new run takes the setting: " + ui.message)
	ui.saves.delete_run(ui.PROFILE)
	ui.free()
	completed = true

func test_the_map_shows_it():
	var ui = make_ui(3)
	ui.run = _run()
	var s = ui.run.state
	_walk_to(ui.run, ["shop"])
	s["hunter"]["lead"] = MapHunter.REACH + 1
	ui.show_run()
	var token = ui.screen_root.find_child("HunterToken", true, false)
	var chip = ui.screen_root.find_child("HunterChip", true, false)
	check(token != null and chip != null and chip.text == "HUNTER 3 STOPS BEHIND", "its token and chip: " + (chip.text if chip != null else "none"))
	var at = HunterUI.trail_stop(s, 3)
	check(at == str(s["completed"][s["completed"].size() - 4]), "it stands on your trail, three stops back")
	check(HunterUI.trail_stop(s, 99) == "" and HunterUI.trail_stop(s, 1, "next") == str(s["completed"][-1]), "or before the road's start")
	check(RunBar.steps_of(ui.adventure_ui).filter(func(x): return x.get("hunter", false)).size() == 1, "the run bar marks it")
	ui.adventure_ui._on_stop(MapHunter.ID)
	var preview = ui.adventure_ui.stop_preview
	check(preview != null and preview.find_child("StopGo", true, false) == null, "too far: its preview has no go button")
	ui.adventure_ui.close_stop_preview()
	s["hunter"]["lead"] = 1
	ui.show_run()
	chip = ui.screen_root.find_children("HunterChip", "", true, false).filter(func(x): return not x.is_queued_for_deletion() and x.text != chip.text)
	chip = chip[0] if not chip.is_empty() else token
	check(chip.text == "HUNTER RIGHT BEHIND YOU", "the chip warns: " + chip.text)
	var shop = ui.run.available_nodes().filter(func(id): return ui.run.node(id)["type"] == "shop")[0]
	check(ui.adventure_ui.node_details(ui.run.node(shop)).contains("catches you"), "the shop's details say what waits there")
	ui.adventure_ui.open_stop_preview(MapHunter.ID)
	var go = ui.adventure_ui.stop_preview.find_child("StopGo", true, false)
	check(go != null and go.text == "TURN AND FIGHT", "close: you can turn on it")
	go.pressed.emit()
	check(s["status"] == "combat" and s["node"] == MapHunter.ID and ui.screen == "combat", "and the battle opens")
	ui.free()
	completed = true
