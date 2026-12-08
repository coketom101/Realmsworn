extends "res://tests/suite.gd"
# Bosses that talk (src/content/boss_lines.gd + main._speech_bubble): written lines in a speech bubble when a boss
# battle opens, when the boss's Nexus first falls to half and when the battle ends.
const BossLines = preload("res://src/content/boss_lines.gd")
const ADV = "base:adv_ashen_road"

func test_every_bundled_boss_has_lines():
	var d = BossLines.data()
	check(d.get("stops", {}).size() > 100, "the lines file lists the bundled boss stops (%d)" % d.get("stops", {}).size())
	var missing = []
	for adv in db.adventures.values():
		for n in adv.get("nodes", []):
			if n.get("type", "") == "boss":
				for m in BossLines.MOMENTS:
					if BossLines.pick(str(n.get("name", "")), str(adv.get("region", "")), m, 1) == "":
						missing.append("%s %s" % [n.get("name", ""), m])
	check(missing.is_empty(), "every boss stop has a line for every moment: %s" % str(missing.slice(0, 5)))
	completed = true

func test_lookup_and_fallbacks():
	var own = BossLines.lines("The Ember Sentinel", "", "intro")
	check(own.size() >= 1 and not str(own[0]).contains("{name}"), "a base boss has its own lines")
	var titled = BossLines.lines("The Ember Sentinel, Reborn", "", "defeat")
	check(titled == BossLines.lines("The Ember Sentinel", "", "defeat"), "a title after a comma falls back on the boss's own lines")
	var pooled = BossLines.lines("Marrow the Unwritten", "Frostmere", "intro")
	check(not pooled.is_empty() and pooled.all(func(l): return not str(l).contains("{name}")), "an unknown boss takes its region's pool, its name filled in")
	check(not BossLines.lines("Marrow the Unwritten", "Nowhere At All", "win").is_empty(), "no region: the default lines")
	var a = BossLines.pick("The Rime Matron", "", "intro", 42)
	check(a == BossLines.pick("The Rime Matron", "", "intro", 42), "the same battle always picks the same line")
	completed = true

# A run of the Ashen Road standing just before its first boss, with that battle started.
func _boss_battle(ui) -> String:
	ui.saves.delete_run(ui.PROFILE)
	ui.start_adventure(ADV, "base:starter_veyra", 5)
	var boss = ""
	var before = ""
	for n in ui.run.adventure()["nodes"]:
		if n["type"] != "boss" or boss != "":
			continue
		for m in ui.run.adventure()["nodes"]:
			if (m.get("next", []) as Array).has(n["id"]) and not ui.run.is_hidden(m):
				before = m["id"]
				boss = n["id"]
				break
	if boss == "":
		return ""
	ui.run.state["position"] = before
	ui.run.state["status"] = "map"
	ui.run.state["offer"] = {}
	ui.run.enter(boss)
	ui.start_run_battle()
	return boss

# The bubble on the newest redraw (outside the scene tree old overlays wait to be freed, so take the live one).
func _bubble(ui):
	var found = ui.screen_root.find_children("SpeechBubble*", "", true, false).filter(func(n): return not n.is_queued_for_deletion())
	return found[-1] if not found.is_empty() else null

func test_boss_speaks_at_its_moments():
	var ui = make_ui(81)
	var boss = _boss_battle(ui)
	check(boss != "", "the road has a boss stop")
	if boss == "":
		ui.free()
		completed = true
		return
	check(ui.battle_boss == ui.run.node(boss)["name"], "a boss stop's battle knows its boss")
	if ui.game.phase == "mulligan":
		check(_bubble(ui) == null, "no line during the mulligan")
		ui.game.apply({"type": "mulligan", "player": 0, "indices": []})
		if ui.game.phase == "mulligan":
			ui.game.apply({"type": "mulligan", "player": 1, "indices": []})
	ui._refresh()
	var b = _bubble(ui)
	check(b != null, "the boss speaks when the battle opens")
	if b != null:
		check(BossLines.lines(ui.battle_boss, ui.boss_region, "intro").has(b.text), "with one of its intro lines")
	ui.game.players[1]["half_fired"] = true
	ui._refresh()
	b = _bubble(ui)
	check(b != null and BossLines.lines(ui.battle_boss, ui.boss_region, "phase").has(b.text), "at half health it says its phase line")
	ui.game.phase = "over"
	ui.game.winner = 0
	ui._refresh()
	b = _bubble(ui)
	check(b != null and BossLines.lines(ui.battle_boss, ui.boss_region, "defeat").has(b.text), "beaten, it says its defeat line")
	ui.boss_bubble = {}   # (as if its time on screen had run out)
	var before = ui.screen_root.find_children("SpeechBubble*", "", true, false).size()
	ui._refresh()
	check(ui.boss_bubble.is_empty() and ui.screen_root.find_children("SpeechBubble*", "", true, false).size() <= before, "a line is said once, not again on every redraw")
	ui.saves.delete_run(ui.PROFILE)
	ui.free()
	completed = true

func test_quiet_when_off_or_not_a_boss():
	var ui = make_ui(82)
	if not ui.profile.has("settings"):
		ui.profile["settings"] = {}
	ui.profile["settings"]["speech_bubbles"] = false
	var boss = _boss_battle(ui)
	if boss != "" and ui.game.phase == "mulligan":
		ui.game.apply({"type": "mulligan", "player": 0, "indices": []})
		if ui.game.phase == "mulligan":
			ui.game.apply({"type": "mulligan", "player": 1, "indices": []})
	ui._refresh()
	check(_bubble(ui) == null, "Bosses speak off: no bubble")
	ui.profile["settings"].erase("speech_bubbles")
	ui.saves.delete_run(ui.PROFILE)
	ui.start_adventure(ADV, "base:starter_veyra", 6)
	var plain = ""
	for o in ui.run.available_nodes():
		if ui.run.node(o)["type"] == "encounter":
			plain = o
	if plain != "":
		ui.run.enter(plain)
		ui.start_run_battle()
		check(ui.battle_boss == "", "an ordinary battle has no boss to speak")
	ui.saves.delete_run(ui.PROFILE)
	ui.free()
	completed = true
