extends "res://tests/suite.gd"
# Champion Ladder (2026-12-10, src/adventure/ladder.gd): a month of 40 short boss fights, three climbs per champion,
# milestone rewards and a ramp up the ladder.
const Modes = preload("res://src/adventure/modes.gd")
const Ladder = preload("res://src/adventure/ladder.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const SaveSystem = preload("res://src/save/save_system.gd")
const Validator = preload("res://src/content/validator.gd")
const DAY = 86400
const T0 = 1796342400   # 2026-12-04 00:00 UTC
const ID = "base:mode_ladder"

func _modes(name):
	var m = Modes.new(db, SaveSystem.new().new_profile(name))
	m.profile["adventures"] = {"won": 1}
	return m

func test_ladder_rungs_are_small_monthly_maps():
	var m = _modes("tladder_maps")
	check(db.modes.has(ID) and Modes.KINDS.has("ladder"), "the ladder mode is loaded")
	check(m.why_locked(ID, T0) == "", "open after one adventure won")
	var built = m.build(ID, T0, 1)
	var adv = built["adventure"]
	check(Validator.new(db).validate("adventures", adv).is_empty(), "rung map validates: " + str(Validator.new(db).validate("adventures", adv)))
	var types = adv["nodes"].map(func(n): return n["type"])
	check(types == ["power", "boss"], "a starting power and one boss: " + str(types))
	check(adv["name"].ends_with("Rung 1"), "named after the rung: " + adv["name"])
	check(adv["ladder"] == {"key": m.period_key(ID, T0), "rung": 0}, "the map knows its month and rung")
	check(int(adv["rewards"]["win"].get("stardust", 0)) == 15, "the rung reward rides in the map")
	check(JSON.stringify(adv) == JSON.stringify(m.build(ID, T0 + 10 * DAY, 9)["adventure"]), "same month and rung, same map")
	Ladder.state(m.record(ID), m.period_key(ID, T0))["rung"] = 1
	var next = m.build(ID, T0, 1)["adventure"]
	check(next["name"].ends_with("Rung 2") and JSON.stringify(next["nodes"]) != JSON.stringify(adv["nodes"]), "the next rung is a new map")
	# The boss stop is a real battle.
	var run = AdventureRun.new(db)
	run.start(adv, "base:champ_veyra", built["seed"], {}, [], "ladder", built["opts"])
	while run.state["status"] != "combat":
		run.enter(run.available_nodes()[0])
		if run.state["status"] == "reward":
			run.choose_reward(-1)
	check(run.current_node()["type"] == "boss" and run.encounter_config().has("enemy"), "the rung's boss fight")
	completed = true

func test_ladder_ramp_and_milestones():
	var mode = db.modes[ID]
	check(Ladder.difficulty(mode, 0) == 1 and Ladder.difficulty(mode, 8) == 2 and Ladder.difficulty(mode, 39) == 5, "harder maps up the ladder")
	check(Ladder.rung_rules(mode, 4).is_empty(), "no extra rules on the first rungs")
	check(Ladder.rung_rules(mode, 5) == {"mutators": {"enemy_nexus": 2}}, "more enemy Nexus every five rungs")
	var top = Ladder.rung_rules(mode, 30)["mutators"]
	check(top.get("ai_level", "") == "hard" and int(top.get("enemy_nexus", 0)) == 12, "Hard enemies from rung 31: " + str(top))
	var r10 = Ladder.rewards(mode, 9)["win"]
	check(int(r10["gemstones"]) == 55 and int(r10["wild_fragments"]) == 5, "rung 10 pays its milestone: " + str(r10))
	check(not Ladder.rewards(mode, 10)["win"].has("wild_fragments"), "rung 11 is a plain rung")
	var adv = _modes("tladder_ramp").build(ID, T0, 1)["adventure"]
	check(not adv.get("mutators", {}).has("ai_level"), "rung 1 enemies are not on Hard")
	completed = true

func test_ladder_climbs_uses_and_record():
	var m = _modes("tladder_climb")
	var key = m.period_key(ID, T0)
	var all = ["base:champ_veyra", "base:champ_orla"]
	for i in range(3):
		m.start_attempt(ID, T0, "base:champ_veyra")
	check(m.champion_offers(ID, T0, all) == ["base:champ_orla"], "a champion climbs three times a month")
	check(m.champion_offers(ID, T0 + 30 * DAY, all).size() == 2, "climbs come back next month")
	var gen = m.build(ID, T0, 1)["adventure"]
	var won = {"mode_id": ID, "status": "won", "generated": gen, "champion_id": "base:champ_orla"}
	var res = m.finish(won)
	var s = m.record(ID)["ladder"]
	check(int(s["rung"]) == 1 and res.get("ladder", {}).get("rung", 0) == 1, "a win climbs a rung")
	m.finish(won)
	check(int(m.record(ID)["ladder"]["rung"]) == 1, "the same rung never counts twice")
	var lost = {"mode_id": ID, "status": "lost", "generated": m.build(ID, T0, 1)["adventure"], "champion_id": "base:champ_orla"}
	m.finish(lost)
	check(int(s["rung"]) == 1 and int(s["losses"]) == 1, "a loss is counted, no rung lost")
	check(m.record(ID)["ladder_best"] == {"key": key, "rung": 1, "losses": 0}, "best month kept: " + str(m.record(ID).get("ladder_best")))
	check(Ladder.summary(db.modes[ID], s).contains("Rung 1 of 40") and Ladder.summary(db.modes[ID], s).contains("rung 10"), "summary line: " + Ladder.summary(db.modes[ID], s))
	# A run from last month changes nothing this month.
	m.build(ID, T0 + 30 * DAY, 1)
	m.finish(won)
	check(int(m.record(ID)["ladder"]["rung"]) == 0, "an old month's run does not climb the new ladder")
	s = Ladder.state(m.record(ID), m.period_key(ID, T0 + 30 * DAY))
	s["rung"] = 40
	check(m.why_locked(ID, T0 + 30 * DAY).contains("top"), "closed at the top of the ladder")
	completed = true

func test_ladder_from_the_screens():
	var ui = runner.make_studio_ui("tladder_ui")
	ui.clock_override = T0
	ui.profile["adventures"]["won"] = 1
	ui.profile["modes"] = {}
	ui.saves.delete_run(ui.PROFILE)
	ui.menus.show_modes()
	var line = ui.screen_root.find_child("LadderLine", true, false)
	check(line != null and line.text.contains("Rung 0 of 40"), "the modes screen shows the climb")
	ui.menus.show_adventure_champions("", ID)
	check(ui.screen == "adventure_champions", "champion choice opens")
	var champ = "base:champ_veyra"
	ui.start_mode(ID, champ, 3)
	check(ui.run != null and ui.run.adventure()["nodes"].size() == 2, "a ladder run started")
	check(int(ui.modes.record(ID)["ladder"]["uses"].get(champ, 0)) == 1, "the climb is counted at the start")
	ui.run.state["status"] = "won"
	ui.end_run()
	check(int(ui.modes.record(ID)["ladder"]["rung"]) == 1, "winning the rung climbs the ladder")
	ui.saves.delete_run(ui.PROFILE)
	ui.clock_override = -1
	ui.free()
	completed = true
