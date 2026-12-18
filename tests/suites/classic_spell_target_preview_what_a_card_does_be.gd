extends "res://tests/suite.gd"
# S. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.pell target preview (what a card does before you let go)
const AimLayer = preload("res://src/ui/aim_layer.gd")
const CombatPreview = preload("res://src/ui/combat_preview.gd")

func test_spell_target_preview():
	var gm = make_game()
	var weak = runner.put(gm, 1, "base:recruit")
	var tough = runner.put(gm, 1, "base:recruit")
	tough["health"] = 6
	var mine = runner.put(gm, 0, "base:recruit")
	gm.players[1]["hand"] = []
	runner.give(gm, "base:bolt")
	gm.priority = 0
	var act = {"type": "play", "player": 0, "index": 0, "target": weak["uid"]}
	var pv = CombatPreview.predict_play(gm, 0, act)
	check(pv.get("mode") == "play" and pv["units"].get(weak["uid"], {}).get("dies", false), "Cinder Bolt on a small unit: it dies")
	act["target"] = tough["uid"]
	pv = CombatPreview.predict_play(gm, 0, act)
	var o = pv["units"].get(tough["uid"], {})
	check(o.get("dmg", 0) == 3 and not o.get("dies", true), "on a sturdy one: 3 damage and it lives")
	check(gm.players[0]["hand"] == ["base:bolt"] and gm.stack.is_empty() and tough["damage"] == 0, "the preview changes nothing")
	# an untargeted card: Rallying Cry buffs every ally
	runner.give(gm, "base:warcry")
	pv = CombatPreview.predict_play(gm, 0, {"type": "play", "player": 0, "index": 0})
	check(pv["units"].get(mine["uid"], {}).get("buff", []) == [1, 1], "a buff shows +1|+1 on each ally")
	check(not pv["units"].has(weak["uid"]), "enemies untouched are not marked")
	# a status: Frostbite
	runner.give(gm, "base:chill")
	pv = CombatPreview.predict_play(gm, 0, {"type": "play", "player": 0, "index": 0, "target": weak["uid"]})
	check(pv["units"].get(weak["uid"], {}).get("frost", false), "Frostbite shows Frozen")
	# not playable: nothing
	runner.give(gm, "base:bolt", 0)
	check(CombatPreview.predict_play(gm, 0, {"type": "play", "player": 0, "index": 0, "target": weak["uid"]}).is_empty(), "no mana, no preview")
	# the icons
	check(AimLayer.marks_for({"dmg": 2, "dies": true}).map(func(m): return m[0]) == ["skull"], "death: just the skull")
	check(AimLayer.marks_for({"dmg": 3, "dies": false, "buff": [2, 2], "stun": true}).map(func(m): return m[1]) == ["-3", "+2|+2", "Stunned"], "damage, buff and status stack")
	check(AimLayer.marks_for({"dmg": 0, "dies": false, "gone": true})[0][1] == "Leaves", "recalled or obliterated: Leaves")
	completed = true
