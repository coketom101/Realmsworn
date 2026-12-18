extends "res://tests/suite.gd"
# C. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.ombat outcome preview
const CombatPreview = preload("res://src/ui/combat_preview.gd")

func test_combat_outcome_preview():
	# attack planning: the enemy is assumed not to block
	var gm = make_game()
	var a = runner.put(gm, 0, "base:recruit")
	gm.priority = 0
	var pv = CombatPreview.predict(gm, 0, {a["uid"]: -1}, {})
	check(pv.get("mode") == "attack" and pv["nexus"][1] == 2 and pv["nexus"][0] == 0, "an attack shows the Nexus damage if unblocked")
	check(gm.phase == "main" and gm.attacks.is_empty() and gm.players[1]["nexus"] == 20, "the preview leaves the battle alone")
	check(CombatPreview.predict(gm, 0, {}, {}).is_empty(), "nothing chosen, nothing shown")
	check(CombatPreview.predict(gm, 1, {a["uid"]: -1}, {}).is_empty(), "only for the side whose move it is")
	# defending: my blocker trades with the attacker
	gm = make_game()
	var foe = runner.put(gm, 1, "base:recruit")
	var mine = runner.put(gm, 0, "base:recruit")
	gm.players[1]["hand"] = []
	gm.priority = 1
	gm.players[1]["attack_token"] = true
	check(gm.apply({"type": "attack", "player": 1, "attackers": [{"attacker": foe["uid"]}]}), "enemy attacks")
	pv = CombatPreview.predict(gm, 0, {}, {foe["uid"]: mine["uid"]})
	check(pv.get("mode") == "block" and pv["units"].get(mine["uid"], {}).get("dies", false) and pv["units"].get(foe["uid"], {}).get("dies", false), "a trade: both die")
	check(pv["nexus"][0] == 0, "blocked: no Nexus damage")
	var open = CombatPreview.predict(gm, 0, {}, {})
	check(open["nexus"][0] == 2 and open["units"].is_empty(), "no blocks: the Nexus takes the hit")
	check(gm.phase == "block" and gm.find_unit(mine["uid"]) != null, "still the real battle")
	# lethal is called out
	gm = make_game()
	var big = runner.put(gm, 0, "base:recruit")
	big["power"] = 30
	gm.priority = 0
	check(CombatPreview.predict(gm, 0, {big["uid"]: -1}, {}).get("lethal", false), "lethal if unblocked")
	# an enemy spell waiting on the stack: what it does if you let it resolve
	gm = make_game()
	var target = runner.put(gm, 0, "base:recruit")
	target["health"] = 5
	gm.players[1]["hand"] = ["base:bolt"]
	gm.players[1]["mana"] = 10
	gm.priority = 1
	check(gm.apply({"type": "play", "player": 1, "index": 0, "target": target["uid"]}), "enemy casts Cinder Bolt")
	check(not gm.stack.is_empty() and gm.priority == 0, "it waits on the stack for your answer")
	pv = CombatPreview.predict(gm, 0, {}, {})
	check(pv.get("mode") == "stack" and pv["units"].get(target["uid"], {}).get("dmg", 0) == 3, "the preview shows the 3 damage coming")
	check(gm.stack.size() == 1 and gm.health_of(target) == 5, "and changes nothing")
	completed = true
