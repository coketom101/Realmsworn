extends "res://tests/suite.gd"
# Enemy rules version 4 (feel pass, 2026-12-08, docs/balance/feel_pass_2026-12-08.md): the Nightmare Crown of Ash and
# Nightmare Ashen Road raise their enemies through "enemy_scaling_from" {"4": ...}, which a battle saved under an
# older version never reads, so its replay keeps the numbers it started with.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")

func _battle(adv_id, tuning = -1):
	var run = AdventureRun.new(db)
	run.start(adv_id, "base:champ_veyra", 11)
	for n in run.adventure()["nodes"]:
		if n["type"] == "boss":
			run.state["node"] = n["id"]
			run.state["status"] = "combat"
			run.state["combat"] = {"seed": 5, "history": []}
			if tuning > 0:
				run.state["combat"]["enemy_tuning"] = tuning
			break
	run.state["powers"] = []
	for i in range(9):
		run.state["powers"].append("base:x%d" % i)
	return run

func test_version_4_raises_the_two_easiest_top_nightmares():
	check(AdventureRun.ENEMY_TUNING >= 4, "enemy rules version 4 is in use")
	for adv in ["base:adv_nightmare_crown", "base:adv_nightmare_ashen_road"]:
		var now = _battle(adv)
		var old = _battle(adv, 3)
		check(now.enemy_tuning() == AdventureRun.ENEMY_TUNING and old.enemy_tuning() == 3, adv + ": new battles take the new rules, saved ones keep 3")
		var boss_new = float(now.enemy_scaling()["nexus"]["boss"])
		var boss_old = float(old.enemy_scaling()["nexus"]["boss"])
		check(boss_new > boss_old, "%s: boss Nexus x%.1f (was x%.1f)" % [adv, boss_new, boss_old])
		var s_new = now.enemy_power_mult(now.enemy_power_growth())
		var s_old = old.enemy_power_mult(old.enemy_power_growth())
		check(s_new["unit_stats"] > s_old["unit_stats"], "%s: max-star enemy stats x%.2f (was x%.2f)" % [adv, s_new["unit_stats"], s_old["unit_stats"]])
		# Effect numbers stay under the next rounding step (1.75x turns a printed 2 into 4).
		check(s_new["effects"] < 1.75, "%s: effect numbers x%.2f stay under 1.75" % [adv, s_new["effects"]])
		check(now.enemy_extra_gems(now.enemy_power_growth()) == old.enemy_extra_gems(old.enemy_power_growth()), adv + ": no extra mana gem")
	# Prestige runs keep the numbers their own enemy table was tuned on ("prestige": false).
	var pr_new = _battle("base:adv_nightmare_crown")
	var pr_old = _battle("base:adv_nightmare_crown", 3)
	pr_new.state["prestige"] = 2
	pr_old.state["prestige"] = 2
	check(pr_new.enemy_scaling() == pr_old.enemy_scaling(), "a prestige run of the Crown keeps the version 3 numbers")
	# The other Nightmares are unchanged.
	var g_new = _battle("base:adv_nightmare_gauntlet")
	var g_old = _battle("base:adv_nightmare_gauntlet", 3)
	var g_sc = g_new.enemy_scaling()
	for k in AdventureRun.NIGHTMARE_RAMP:   # version 5 adds the Nightmare growth ramp everywhere (nightmare_opening.gd)
		g_sc.erase(k)
	check(g_sc == g_old.enemy_scaling(), "the Ninefold Gauntlet keeps its numbers")
	completed = true

func test_enemy_scaling_from_applies_in_version_order():
	var run = _battle("base:adv_nightmare_crown")
	var adv = run.adventure()
	adv["enemy_scaling_from"] = {"5": {"nexus": {"boss": 9.0}}, "4": {"nexus": {"boss": 3.0, "elite": 2.0}}}
	var sc = run.enemy_scaling()
	if AdventureRun.ENEMY_TUNING < 5:
		check(is_equal_approx(float(sc["nexus"]["boss"]), 3.0), "a block for a later version waits for it")
	check(is_equal_approx(float(sc["nexus"]["elite"]), 2.0), "the version 4 block applies")
	adv.erase("enemy_scaling_from")
	completed = true
