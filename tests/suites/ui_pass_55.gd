extends "res://tests/suite.gd"
# UI pass 55 (2026-12-12, from the game feel and engagement threads' reviews): a battle stop's preview says what is
# at stake (risk, then what a win pays), the champion's level line shows Mastery past the last level, and a tap on a
# card you can't afford says what it costs and what you have (the plate over it already says NOT ENOUGH MANA).
const AdventureFeel = preload("res://src/ui/adventure_feel.gd")
const RefuseFx = preload("res://src/ui/refuse_fx.gd")

func test_stakes_read_before_you_pick():
	var elite = {"type": "elite", "reward": {"gold": 25, "choose": "power", "min_rarity": "rare"}, "next": []}
	var st = AdventureFeel.stakes(null, elite)
	check(st.size() == 3 and st[0][1] == "TOUGHER FIGHT", "an elite warns first (%s)" % [st])
	check(st[1][1] == "25 gold" and st[2][1] == "Power (rare+)", "then what a win pays")
	var plain = AdventureFeel.stakes(null, {"type": "encounter", "reward": {"choose": "card", "then": {"choose": "relic"}}})
	check(plain.size() == 2 and plain[0][1] == "Card" and plain[1][1] == "Relic", "a plain battle shows only its rewards, the whole chain")
	check(AdventureFeel.stakes(null, {"type": "boss"})[0][1] == "BOSS FIGHT", "a boss says so")
	completed = true

func test_short_of_mana_prompt():
	var ui = make_ui(55)
	ui._on_confirm_mulligan()
	var g = ui.game
	g.players[0]["hand"] = ["base:troll"]
	g.players[0]["mana"] = 2
	g.players[0]["spell_mana"] = 0
	var p = RefuseFx.prompt(g, 0, 0)
	check(p.contains("costs") and p.ends_with("You have 2."), "says the cost and what you have (%s)" % p)
	check(not p.to_lower().contains("not enough mana"), "without repeating the plate")
	ui.free()
	completed = true

func test_mastery_on_the_level_line():
	var ui = make_ui(56)
	var champ = "base:champ_veyra"
	var rec = ui.progression.record(champ)
	var keep = rec.duplicate(true)
	rec["xp"] = int(ui.progression.total_xp_for_level(champ, ui.progression.max_level(champ)))
	rec["mastery_xp"] = 300
	ui.menus.show_champions(champ)
	var bar = ui.screen_root.find_child("XpBar", true, false)
	check(bar != null and int(bar.value) == 300 and ui.screen_root.find_child("ChampionMastery", true, false) != null, "the bar fills toward the next Mastery rank")
	for k in keep:
		rec[k] = keep[k]
	rec.erase("mastery_xp") if not keep.has("mastery_xp") else null
	ui.save_profile()
	completed = true
