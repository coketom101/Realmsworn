extends "res://tests/suite.gd"
# Enemy rules version 5 (10 Dec 2026, docs/balance/nightmare_opening_2026-12-10.md): in a Nightmare the enemy Nexus
# growth from your strength comes in over your first wins (AdventureRun.NIGHTMARE_RAMP), so the first battle, fought
# with the bare starting deck, is no longer a wall that slow decks run out of cards against. Enemy stats, effects
# and gems are untouched, battles saved under older rules keep their numbers, and prestige runs keep theirs.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")

const ADV = "base:adv_nightmare_ashen_road"

func _battle(adv_id, stop, tuning = -1, powers = 15):
	var run = AdventureRun.new(db)
	run.start(adv_id, "base:champ_veyra", 11)
	run.state["node"] = stop
	run.state["status"] = "combat"
	run.state["combat"] = {"seed": 5, "history": []}
	if tuning > 0:
		run.state["combat"]["enemy_tuning"] = tuning
	run.state["powers"] = []
	for i in range(powers):
		run.state["powers"].append("base:x%d" % i)
	return run

func test_growth_comes_in_over_the_first_wins():
	check(AdventureRun.ENEMY_TUNING >= 5, "enemy rules version 5 is in use")
	var ramp = AdventureRun.NIGHTMARE_RAMP
	var run = _battle(ADV, "a1")
	var full = float(run.enemy_scaling()["max"])
	check(full > float(ramp["ramp_start"]), "the normal cap (%d%%) is above the opening one" % int(full))
	check(is_equal_approx(run.enemy_scaling_percent(), float(ramp["ramp_start"])), "first battle: growth capped at %d%%" % int(ramp["ramp_start"]))
	run.state["stats"]["wins"] = 1
	check(is_equal_approx(run.enemy_scaling_percent(), float(ramp["ramp_start"]) + float(ramp["ramp_per_win"])), "one win later the cap is higher")
	run.state["stats"]["wins"] = 20
	check(is_equal_approx(run.enemy_scaling_percent(), min(15.0 * float(run.enemy_scaling()["per_power"]), full)), "after enough wins it grows as before")
	# A weak run (few powers) is below the ramp anyway: nothing changes for it.
	var weak = _battle(ADV, "a1", -1, 2)
	check(is_equal_approx(weak.enemy_scaling_percent(), 2.0 * float(weak.enemy_scaling()["per_power"])), "a run with few powers grows as before")
	completed = true

func test_the_first_battle_is_smaller_but_still_a_nightmare():
	var now = _battle(ADV, "a1")
	var old = _battle(ADV, "a1", 4)
	check(old.enemy_tuning() == 4 and now.enemy_tuning() == AdventureRun.ENEMY_TUNING, "saved battles keep version 4")
	var cfg_now = now.encounter_config()
	var cfg_old = old.encounter_config()
	check(int(cfg_now["enemy"]["nexus"]) < int(cfg_old["enemy"]["nexus"]), "first battle enemy Nexus %d (was %d)" % [int(cfg_now["enemy"]["nexus"]), int(cfg_old["enemy"]["nexus"])])
	check(int(cfg_now["enemy"]["nexus"]) > now.enemy_base_nexus(now.node("a1")), "it still grows with your strength")
	# The ramp changes only the Nexus: stats, gems and powers are as under rules 7 (rules 8 enemy pressure,
	# src/adventure/run_pressure.gd, adds its own stats on top; tests/suites/run_pressure.gd).
	var cfg_7 = _battle(ADV, "a1", 7).encounter_config()
	check(cfg_7["enemy"].get("power_mult", {}) == cfg_old["enemy"].get("power_mult", {}), "enemy stats and effects unchanged")
	check(cfg_now["enemy"].get("gems", 1) == cfg_old["enemy"].get("gems", 1), "enemy mana gems unchanged")
	check(cfg_now["enemy"]["powers"] == cfg_old["enemy"]["powers"], "enemy powers unchanged")
	completed = true

func test_only_nightmares_and_not_prestige():
	var normal = _battle("base:adv_ashen_road", "a1")
	check(not normal.enemy_scaling().has("ramp_start"), "normal adventures have no ramp")
	var pr = _battle(ADV, "a1")
	pr.state["prestige"] = 2
	check(not pr.enemy_scaling().has("ramp_start"), "prestige runs keep their own tuning")
	for id in ["base:adv_nightmare_crown", "base:adv_nightmare_hollowfen", "base:adv_nightmare_gauntlet"]:
		check(_battle(id, "a1").enemy_scaling().has("ramp_start"), id + " ramps too")
	completed = true

func test_an_adventure_can_change_the_ramp():
	var run = _battle(ADV, "a1")
	var adv = run.adventure()
	adv["enemy_scaling_from"] = adv.get("enemy_scaling_from", {}).duplicate(true)
	adv["enemy_scaling_from"]["5"] = {"ramp_start": 100, "ramp_per_win": 10}
	check(is_equal_approx(run.enemy_scaling_percent(), 100.0), "own ramp start")
	adv["enemy_scaling_from"]["5"] = {"ramp_start": 200}
	var sc = run.enemy_scaling()
	check(is_equal_approx(run.enemy_scaling_percent(), min(15.0 * float(sc["per_power"]), float(sc["max"]))), "a ramp at the cap turns it off")
	adv["enemy_scaling_from"].erase("5")
	completed = true

func test_the_crown_opens_on_its_own_nexus():
	# The Crown of Ash's stops already start higher (x2.2 + 6), so its opening battles take no growth at all; that
	# puts them near Nightmare Ashen Road's opening Nexus.
	var crown = _battle("base:adv_nightmare_crown", "a1")
	var base = crown.enemy_base_nexus(crown.node("a1"))
	check(crown.enemy_scaling_percent() == 0.0 and int(crown.encounter_config()["enemy"]["nexus"]) == base, "Crown first battle: %d Nexus, no growth" % base)
	crown.state["stats"]["wins"] = 1
	check(is_equal_approx(crown.enemy_scaling_percent(), 100.0), "one win later it grows again")
	var ashen = _battle(ADV, "a1")
	var ashen_nexus = int(ashen.encounter_config()["enemy"]["nexus"])
	check(abs(ashen_nexus - base) <= 4, "close to Ashen Road's first battle (%d)" % ashen_nexus)
	var old = _battle("base:adv_nightmare_crown", "a1", 4)
	check(int(old.encounter_config()["enemy"]["nexus"]) > base, "a battle saved under rules 4 keeps its grown Nexus")
	completed = true
