extends "res://tests/suite.gd"
# Enemy rules version 3 (Phase 3 balance pass, 2026-12-06, docs/balance/balance_pass_2026-12-06.md): outside the
# Nightmares the enemy Nexus grows faster with your strength (ENEMY_SCALING), the Nightmares keep version 2's Nexus
# growth (NIGHTMARE_SCALING) and a gentler top threat (NIGHTMARE_THREAT), and battles that started under version 2
# keep version 2's numbers.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")

func _run(adv_id, seed_value = 11):
	var run = AdventureRun.new(db)
	run.start(adv_id, "base:champ_veyra", seed_value)
	return run

func _battle_at(run, kind, tuning = -1) -> Variant:
	for n in run.adventure()["nodes"]:
		if n["type"] == kind:
			run.state["node"] = n["id"]
			run.state["status"] = "combat"
			run.state["combat"] = {"seed": 5, "history": []}
			if tuning > 0:
				run.state["combat"]["enemy_tuning"] = tuning
			return n
	return null

func _powers(run, count):
	run.state["powers"] = []
	for i in range(count):
		run.state["powers"].append("base:x%d" % i)

func test_new_battles_use_version_3():
	var run = _run("base:adv_ashen_road")
	_battle_at(run, "encounter")
	check(run.enemy_tuning() == AdventureRun.ENEMY_TUNING and AdventureRun.ENEMY_TUNING >= 3, "a new battle uses enemy rules version 3 or later")
	check(run.state["combat"]["enemy_tuning"] == AdventureRun.ENEMY_TUNING, "and is marked with it")
	_powers(run, 5)
	check(is_equal_approx(run.enemy_scaling_percent(), 5.0 * AdventureRun.ENEMY_SCALING["per_power"]), "normal adventure: Nexus grows %d%% per power" % AdventureRun.ENEMY_SCALING["per_power"])
	check(AdventureRun.ENEMY_SCALING["per_power"] > AdventureRun.ENEMY_SCALING_V2["per_power"], "faster than version 2")
	check(AdventureRun.ENEMY_SCALING["max"] <= 200, "inside the range the validator and studio allow")
	completed = true

func test_nightmares_keep_version_2_nexus_growth_and_a_gentler_top_threat():
	var nm = _run("base:adv_nightmare_ashen_road")
	_battle_at(nm, "encounter")
	_powers(nm, 5)
	check(is_equal_approx(nm.enemy_scaling_percent(), 5.0 * AdventureRun.NIGHTMARE_SCALING["per_power"]), "Nightmare Nexus growth as in version 2")
	_powers(nm, 9)   # a max-star champion starts a run holding about 9 powers (star and level powers)
	var x = nm.enemy_power_growth()
	var mult = nm.enemy_power_mult(x)
	check(mult["unit_stats"] < 2.0 and mult["unit_stats"] > 1.5, "max-star Nightmare enemies: stats x%.2f (was x2.5)" % mult["unit_stats"])
	check(nm.enemy_extra_gems(x) == 2, "and 2 extra gems (was 3)")
	var plain = _run("base:adv_ashen_road")
	_battle_at(plain, "encounter")
	_powers(plain, 8)
	_powers(nm, 8)
	check(nm.enemy_power_growth() > plain.enemy_power_growth(), "Nightmare threat still grows further than a normal adventure's")
	completed = true

func test_a_battle_started_under_version_2_keeps_its_numbers():
	var nm = _run("base:adv_nightmare_ashen_road")
	_battle_at(nm, "encounter", 2)
	check(nm.enemy_tuning() == 2, "the saved mark wins")
	_powers(nm, 9)
	var x = nm.enemy_power_growth()
	check(is_equal_approx(x, AdventureRun.NIGHTMARE_THREAT_V2["max"]), "version 2 Nightmare threat")
	check(is_equal_approx(nm.enemy_power_mult(x)["unit_stats"], 1.0 + AdventureRun.NIGHTMARE_THREAT_V2["stats"] * x), "version 2 stats")
	var plain = _run("base:adv_ashen_road")
	var n = _battle_at(plain, "encounter", 2)
	_powers(plain, 5)
	check(is_equal_approx(plain.enemy_scaling_percent(), 5.0 * AdventureRun.ENEMY_SCALING_V2["per_power"]), "version 2 Nexus growth")
	check(plain.enemy_base_nexus(n) == int(round(float(n["enemy"].get("nexus", 20)) * AdventureRun.NEXUS_MULT["encounter"])) + int(plain.run_mutators().get("enemy_nexus", 0)), "version 2 keeps the stop multiplier")
	completed = true
