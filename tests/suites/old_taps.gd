extends "res://tests/suite.gd"
# Perfect timing (tapping as a blow lands) was taken out on 25 Dec 2026 (Thomas). Battles are their moves, so one saved
# half way and old replays still count the taps they were played with (src/engine/timing.gd); nothing new has any.
const Timing = preload("res://src/engine/timing.gd")
const SettingsModel = preload("res://src/ui/settings_model.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const NUMBERS = {"good": [10, 1], "perfect": [25, 2]}

# A fight one pass away from starting: `who` attacks with three units of Power 4, 8 and 2; the first is blocked.
func fight(who = 0, with_timing = true):
	var gm = Combat.new(db, 7)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	var cfg = {"rules": Combat.RULES, "player": {"cards": filler}, "enemy": {"cards": filler}}
	if with_timing:
		cfg["player"]["timing"] = NUMBERS
	gm.setup(cfg)
	for p in range(2):
		gm.apply({"type": "mulligan", "player": p, "indices": []})
		gm.players[p]["hand"] = []
		gm.players[p]["attack_token"] = p == who
	var line = []
	for power in [4, 8, 2]:
		var u = gm.summon(who, "base:recruit")
		u["power"] = power
		line.append(u["uid"])
	var wall = gm.summon(1 - who, "base:recruit")
	wall["health"] = 9
	gm.events.clear()
	gm.priority = who
	check(gm.apply({"type": "attack", "player": who, "attackers": line.map(func(uid): return {"attacker": uid})}), "attack")
	while gm.phase != "block":
		gm.apply({"type": "pass", "player": gm.priority})
	check(gm.apply({"type": "block", "player": 1 - who, "blocks": {line[0]: wall["uid"]}}), "block")
	return gm

func test_an_old_battle_plays_as_it_did():
	check(Timing.worth(NUMBERS, 2, 20, false) == 5 and Timing.worth(NUMBERS, 1, 3, false) == 1 and Timing.worth(NUMBERS, 2, 1, true) == 0, "what a tap was worth")
	var gm = fight(0)
	var foe = gm.players[1]["nexus"]
	check(gm.apply({"type": "pass", "player": gm.priority, "timing": [2, 2, 0]}), "the fight")
	check(gm.players[1]["nexus"] == foe - 8 - 2 - 2, "8 with a perfect tap hits for 10, 2 without for 2: %d" % (foe - gm.players[1]["nexus"]))
	check(gm.fx.any(func(e): return e["t"] == "strike" and e["amount"] == 6), "4 hits the blocker for 6")
	var saved = JSON.parse_string(JSON.stringify(gm.history))
	var again = fight(0)
	again.apply(saved[-1])   # numbers come back from a save as floats
	check(again.players[1]["nexus"] == gm.players[1]["nexus"], "the same fight from a save")
	var mine = fight(1)
	var was = mine.players[0]["nexus"]
	check(mine.apply({"type": "pass", "player": mine.priority, "timing": [0, 2, 1]}), "the enemy's fight")
	check(mine.players[0]["nexus"] == was - 6 - 1, "8 became 6 and 2 became 1: %d" % (was - mine.players[0]["nexus"]))
	completed = true

func test_no_new_battle_counts_taps():
	var plain = fight(0, false)
	var foe = plain.players[1]["nexus"]
	plain.apply({"type": "pass", "player": plain.priority, "timing": [2, 2, 2]})
	check(plain.players[1]["nexus"] == foe - 10, "without the numbers a tap is nothing")
	check(not SettingsModel.DEFAULTS.has("perfect_timing") and not SettingsModel.TAB_KEYS["gameplay"].has("perfect_timing"), "no switch for it")
	var ui = make_ui(5)
	var run = AdventureRun.new(ui.db)
	run.start(runner.ADV, "base:champ_veyra", 5)
	for n in run.adventure()["nodes"]:
		if n["type"] == "encounter":
			run.state["node"] = n["id"]
			break
	run.state["status"] = "combat"
	run.state["combat"] = {"seed": 3, "history": []}
	ui.run = run
	ui.start_run_battle()
	check(not run.state["combat"].has("timing") and not ui.game.players.any(func(p): return p.has("timing")), "an adventure battle starts without it")
	completed = true
