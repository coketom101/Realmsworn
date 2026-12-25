extends "res://tests/suite.gd"
# Power dials phase 4 (2026-12-09): Advanced numbers behind each dial and a panel per difficulty tier
# (Thomas: "choose multiplier of health, starting mana, keywords, power, extra" for each difficulty).
const PowerDials = preload("res://src/engine/power_dials.gd")

func test_tiers_cover_every_adventure():
	check(PowerDials.tiers(db).size() == 6, "six difficulty tiers")
	var missing = []
	for id in db.adventures:
		var a = db.adventures[id]
		if a.has("difficulty") and PowerDials.tier_for(db, a) == "":
			missing.append(id)
	check(missing.is_empty(), "every adventure with a difficulty has a tier: " + str(missing))
	check(PowerDials.tier_for(db, {"difficulty": 9, "nightmare": true}) == "nightmare_9_10", "Nightmare 9")
	check(PowerDials.tier_for(db, {"difficulty": 2}) == "stars_1_2", "2 stars")
	check(PowerDials.tier_for(db, {}) == "", "no difficulty, no tier")
	completed = true

func test_tier_panel_numbers_reach_the_battle():
	var st = {"power_preset": PowerDials.DEFAULT_PRESET}
	PowerDials.set_tier_number(st, "nightmare_9_10", "enemy_nexus", 1.5)
	PowerDials.set_tier_number(st, "nightmare_9_10", "enemy_gems", 1)
	PowerDials.set_tier_number(st, "nightmare_9_10", "player_keywords", 1)
	PowerDials.set_tier_number(st, "nightmare_9_10", "gold", 2.0)
	PowerDials.set_tier_number(st, "nightmare_9_10", "player_effects", 1.0)   # the default: not stored
	check(st["power_tiers"]["nightmare_9_10"].size() == 4, "four numbers kept: " + str(st["power_tiers"]))
	var plain = PowerDials.resolve(db, PowerDials.choice(db, st))
	var other = PowerDials.resolve(db, PowerDials.choice(db, st), "stars_1_2")
	var nm = PowerDials.resolve(db, PowerDials.choice(db, st), "nightmare_9_10")
	check(plain == PowerDials.resolve(db, PowerDials.choice(db, {"power_preset": PowerDials.DEFAULT_PRESET})), "no tier: the plain dials")
	check(not other.has("tier"), "another tier's panel is empty")
	check(is_equal_approx(float(nm["enemy"]["nexus"]), 0.8 * 1.5), "enemy Nexus x1.5 on top: %s" % nm["enemy"]["nexus"])
	check(int(nm["enemy"]["start_gems"]) == 1 and float(nm["gold_mult"]) == 2.0, "starting mana and gold")
	check(int(nm["player"]["keyword_rules"]["impact.damage"]) == 2, "keyword boost +1 on top of Power Fantasy's +1")
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	var g = Combat.new(db, 4)
	g.setup({"rules": Combat.RULES, "power_dials": nm, "player": {"cards": filler}, "enemy": {"cards": filler, "nexus": 20}})
	check(g.players[1]["gems"] == 1 and g.players[0]["gems"] == 0, "the enemy starts with a mana gem")
	check(g.players[1]["nexus"] == 24, "enemy Nexus 20 x0.8 x1.5 = 24 (%d)" % g.players[1]["nexus"])
	g.apply({"type": "mulligan", "player": 0, "indices": []})
	g.apply({"type": "mulligan", "player": 1, "indices": []})
	check(g.players[1]["gems"] == 2 and g.players[0]["gems"] == 1, "Round 1: 2 gems against 1")
	completed = true

func test_advanced_numbers_make_a_custom_choice():
	var st = {"power_preset": PowerDials.BALANCED_PRESET}
	var stars = db.power_dials["base:dial_stars"]
	var nums = PowerDials.dial_numbers(db, st, stars)
	var keys = nums.map(func(p): return p[0])
	check(keys.has("effects_star") and keys.has("stats_star_item"), "the star dial's numbers: " + str(keys))
	check(nums[keys.find("effects_star")][1] == 0.6, "it shows the Balanced value 0.6")
	PowerDials.set_number(db, st, "base:dial_stars", "effects_star", 0.8)
	var ch = PowerDials.choice(db, st)
	check(ch["preset"] == PowerDials.CUSTOM and ch["steps"]["base:dial_cards"] == "balanced", "custom, keeping the Balanced steps")
	var fz = PowerDials.resolve(db, ch)
	check(is_equal_approx(float(fz["player"]["by"]["star"]), 0.8), "the battle gets 0.8 for stars")
	check(is_equal_approx(float(fz["player"]["by"]["relic"]), 0.6), "relics keep their step")
	PowerDials.set_number(db, st, "base:dial_enemies", "strength", 1.2)
	check(is_equal_approx(float(PowerDials.resolve(db, PowerDials.choice(db, st))["strength"]), 1.2), "the enemy strength number")
	PowerDials.reset_numbers(st, "base:dial_stars")
	check(is_equal_approx(float(PowerDials.resolve(db, PowerDials.choice(db, st))["player"]["by"]["star"]), 0.6), "reset: back to the step")
	PowerDials.set_preset(st, PowerDials.DEFAULT_PRESET)
	check(not PowerDials.choice(db, st).has("overrides"), "a preset ignores the custom numbers")
	completed = true

func test_settings_page_panels():
	var ui = make_ui(16)
	ui.profile["settings"]["power_preset"] = PowerDials.BALANCED_PRESET
	ui.profile["settings"].erase("power_tiers")   # a save left by an earlier run must not count
	ui.profile["settings"].erase("power_overrides")
	var host: Object = ui
	host.set_meta("power_advanced_open", true)
	host.set_meta("power_tiers_open", true)
	host.set_meta("power_tier", "nightmare_9_10")
	ui.menus.show_settings()
	ui.menus.settings_screen.open_advanced("power")   # (the dials wait under ADVANCED since 2026-12-25)
	var row = ui.screen_root.find_child("Num_dial_stars_effects_star", true, false)
	check(row != null, "a number row for star effects")
	if row != null:
		row.find_child("Plus", true, false).pressed.emit()
	var ch = PowerDials.choice(db, ui.profile["settings"])
	check(ch["preset"] == PowerDials.CUSTOM and is_equal_approx(float(ch["overrides"]["base:dial_stars"]["effects_star"]), 0.65), "plus: 0.65, custom: " + str(ch.get("overrides")))
	var trow = ui.screen_root.find_child("TierNum_enemy_gems", true, false)
	check(trow != null, "the tier panel")
	if trow != null:
		trow.find_child("Plus", true, false).pressed.emit()
	check(int(ui.profile["settings"].get("power_tiers", {}).get("nightmare_9_10", {}).get("enemy_gems", 0)) == 1, "+1 enemy starting mana in Nightmares 9-10: " + str(ui.profile["settings"].get("power_tiers")))
	completed = true
