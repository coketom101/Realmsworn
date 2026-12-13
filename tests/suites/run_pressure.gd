extends "res://tests/suite.gd"
# Enemy pressure (enemy rules 8, 2026-12-12, src/adventure/run_pressure.gd): elites and bosses play at least Normal AI
# (bosses Hard once your run has outgrown the threat curve), encounters after the road's first wins too; enemy units
# hit harder (Power only) by stop type; past the threat curve's top the enemy keeps growing.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const RunPressure = preload("res://src/adventure/run_pressure.gd")

func _run(adv_id = "base:adv_undercity", seed_value = 11):
	var run = AdventureRun.new(db)
	run.start(adv_id, "base:champ_veyra", seed_value)
	run.state["power_fantasy"] = "base:power_story"   # the classic Power Fantasy level (the game sets its dials)
	return run

func _enter(run, n, tuning = -1):
	run.state["node"] = n["id"]
	run.state["status"] = "combat"
	run.state["combat"] = {"seed": 5, "history": []}
	if tuning > 0:
		run.state["combat"]["enemy_tuning"] = tuning

func _first(run, kind) -> Variant:
	for n in run.adventure()["nodes"]:
		if n["type"] == kind and not n.has("secret") and not n.get("enemy", {}).has("ai_level"):
			return n
	return null

func test_elites_and_bosses_play_at_least_normal():
	check(AdventureRun.ENEMY_TUNING >= RunPressure.PRESSURE_TUNING, "enemy rules 8 is in use")
	var run = _run()
	for kind in ["elite", "boss"]:
		var n = _first(run, kind)
		check(n != null, "Undercity has a %s" % kind)
		_enter(run, n)
		var cfg = run.encounter_config()
		check(str(cfg["enemy"].get("ai_floor", "")) in ["normal", "hard"], "%s: AI floor %s" % [kind, str(cfg["enemy"].get("ai_floor", ""))])
	var enc = _first(run, "encounter")
	_enter(run, enc)
	check(not run.encounter_config()["enemy"].has("ai_floor"), "the road's first encounters keep the player's AI level")
	run.state["stats"]["wins"] = RunPressure.ENCOUNTER_AFTER
	check(str(run.encounter_config()["enemy"].get("ai_floor", "")) == "hard", "later encounters on a 3-star road play Hard (round 19)")
	check(RunPressure.ENCOUNTER_HARD_FROM == 2, "from 2-star roads on")
	run.state["start_powers"] = 18
	check(RunPressure.overflow(run) >= RunPressure.ENCOUNTER_HARD_BELOW, "started with 18 powers: past the threat top")
	check(str(run.encounter_config()["enemy"].get("ai_floor", "")) == "normal", "past the threat top they play Normal (overflow grows them)")
	completed = true

func test_saved_battles_keep_their_old_rules():
	var run = _run()
	var boss = _first(run, "boss")
	_enter(run, boss, 7)
	var cfg = run.encounter_config()
	check(not cfg["enemy"].has("ai_floor"), "a battle saved under rules 7 has no AI floor")
	check(float(cfg["enemy"].get("power_mult", {}).get("unit_power", 1.0)) == 1.0, "and no Power bias")
	completed = true

func test_the_floor_only_raises_the_level():
	check(RunPressure.level_with_floor("easy", {"ai_floor": "normal"}) == "normal", "easy rises to the floor")
	check(RunPressure.level_with_floor("hard", {"ai_floor": "normal"}) == "hard", "a harder setting stays")
	check(RunPressure.level_with_floor("easy", {"ai_floor": "hard", "ai_level": "easy"}) == "easy", "an enemy's own level wins")
	check(RunPressure.level_with_floor("easy", {}) == "easy", "no floor, no change")
	completed = true

func test_enemy_units_hit_harder_but_last_no_longer():
	var run = _run()
	var boss = _first(run, "boss")
	_enter(run, boss)
	var cfg = run.encounter_config()
	check(absf(float(cfg["enemy"]["power_mult"]["unit_power"]) - RunPressure.BIAS["boss"] * RunPressure.OVER["boss_bias"]) < 0.001, "a boss's Power bias")
	var g = Combat.new(db, 3)
	g.setup({"player": {"cards": ["base:brute"]}, "enemy": {"cards": ["base:brute"], "power_mult": {"unit_power": 1.5}}})
	check(g.base_stat(1, "base:brute", "power") == 6 and g.base_stat(1, "base:brute", "health") == 4, "enemy 4|4 becomes 6|4 (%d|%d)" % [g.base_stat(1, "base:brute", "power"), g.base_stat(1, "base:brute", "health")])
	check(g.base_stat(0, "base:brute", "power") == 4, "your side is untouched")
	var c = g.clone()
	check(c.base_stat(1, "base:brute", "power") == 6, "AI look-ahead copies keep it")
	completed = true

func test_runs_past_the_threat_top_keep_growing():
	var run = _run()
	var boss = _first(run, "boss")
	_enter(run, boss)
	var before = run.encounter_config()["enemy"]
	check(RunPressure.overflow(run) == 0.0, "a fresh run is under the threat top")
	run.state["start_powers"] = 18
	var x = RunPressure.overflow(run)
	check(x > 0.0 and x <= float(RunPressure.OVER["max"]), "started with 18 powers: past the top (%.2f)" % x)
	var after = run.encounter_config()["enemy"]
	check(int(after["nexus"]) > int(before["nexus"]), "the enemy Nexus keeps growing (%d -> %d)" % [before["nexus"], after["nexus"]])
	check(float(after["power_mult"]["unit_stats"]) > float(before.get("power_mult", {}).get("unit_stats", 1.0)), "and its stats")
	check(RunPressure.ai_floor(run, "boss") == "hard", "the boss plays Hard")
	completed = true

func test_plain_fights_come_out_faster_after_the_first_wins():
	var run = _run()
	var enc = _first(run, "encounter")
	_enter(run, enc)
	var early = int(run.encounter_config()["enemy"].get("gems", 1))
	run.state["stats"]["wins"] = RunPressure.ENCOUNTER_AFTER
	var later = int(run.encounter_config()["enemy"].get("gems", 1))
	check(later == early + RunPressure.ENCOUNTER_GEMS + int(RunPressure.ROAD_ENCOUNTER["gems"]), "an encounter after the first wins starts with more mana gems, one more on a 3-star road (%d -> %d)" % [early, later])
	var boss = _first(run, "boss")
	_enter(run, boss)
	check(RunPressure.encounter_gems(run, "boss", 0.0) == RunPressure.BOSS_GEMS + RunPressure.TWO_STAR_BOSS_GEMS, "a 3-star road's boss under the threat top gets its own extra gem, and the 2-star road's one (round 24)")
	check(RunPressure.encounter_gems(run, "boss", 1.0) == 0, "a boss past the threat top gets none (Hard AI and overflow instead)")
	var first = _run("base:adv_ashen_road")
	_enter(first, _first(first, "boss"))
	check(RunPressure.encounter_gems(first, "boss", 0.0) == 0, "the 1-star road's boss gets none (a new player's first road)")
	var two = _run("base:adv_frostmere")
	check(RunPressure.encounter_gems(two, "boss", 0.0) == RunPressure.BOSS_GEMS + RunPressure.TWO_STAR_BOSS_GEMS, "2-star road bosses get one more (round 17)")
	check(RunPressure.encounter_gems(two, "boss", 1.0) == 0, "but none past the threat top")
	check(RunPressure.encounter_gems(two, "elite", 0.0) == RunPressure.TWO_STAR_ELITE_GEMS, "2-star road elites get one more gem (round 20)")
	check(RunPressure.encounter_gems(first, "elite", 0.0) == 0, "1-star road elites get none")
	var two_elite = _first(two, "elite")
	_enter(two, two_elite)
	var pm = two.encounter_config()["enemy"].get("power_mult", {})
	check(is_equal_approx(float(pm.get("unit_power", 1.0)), RunPressure.TWO_STAR_ELITE_BIAS), "without the extra Power bias (%s)" % str(pm))
	var nm = _run("base:adv_nightmare_ashen_road")
	nm.state["stats"]["wins"] = 20
	check(not RunPressure.ramping(nm) and RunPressure.encounter_gems(nm, "boss", 1.0) == RunPressure.NIGHTMARE_BOSS_GEMS + RunPressure.LEAD_NIGHTMARE_BOSS_GEMS, "Nightmare bosses get more once the ramp is over (rounds 18 and 24)")
	check(RunPressure.encounter_gems(run, "encounter", 1.0) == RunPressure.ENCOUNTER_GEMS + 1, "one more past the threat top")
	completed = true

func test_a_power_offer_counts_when_skipped():
	var run = _run()
	run.state["node"] = _first(run, "encounter")["id"]
	run.state["status"] = "reward"
	run.state["offer"] = {"kind": "power", "options": [], "pool": ""}
	run.choose_reward(-1)
	check(int(run.state["stats"].get("power_offers", 0)) == 1, "a skipped power offer still counts")
	completed = true

func test_balanced_is_left_alone():
	var run = _run()
	var boss = _first(run, "boss")
	_enter(run, boss)
	check(RunPressure.applies(run), "Power Fantasy (classic level): pressure on")
	run.state["power_dials"] = {"preset": "base:preset_balanced", "steps": {"base:dial_champions": "balanced"}}
	check(not RunPressure.applies(run), "Balanced dials: off")
	check(not run.encounter_config()["enemy"].has("ai_floor"), "no AI floor under Balanced")
	run.state["power_dials"] = {"preset": "base:preset_power_fantasy", "steps": {"base:dial_champions": "power_fantasy"}}
	check(RunPressure.applies(run), "Power Fantasy dials: on")
	run.state.erase("power_dials")
	run.state["power_fantasy"] = "base:power_normal"
	check(not RunPressure.applies(run), "classic Normal level: off")
	completed = true

func test_rewards_taken_never_grow_the_pressure():
	var run = _run()
	run.state["start_powers"] = 9
	var x = RunPressure.overflow(run)
	var many = run.state["powers"].duplicate()
	for id in db.powers:
		if many.size() >= 30:
			break
		if not str(id).contains("^") and db.powers[id].get("universal", false) and not many.has(id):
			many.append(id)
	run.state["powers"] = many
	check(is_equal_approx(RunPressure.overflow(run), x), "taking powers leaves the overflow as it was (%.2f)" % x)
	run.state["stats"]["power_offers"] = 4
	check(RunPressure.overflow(run) > x, "power offers met move it on, taken or not (%.2f)" % RunPressure.overflow(run))
	check(is_equal_approx(run.enemy_scaling_percent(), min(float(run.enemy_scaling()["max"]), float(run.enemy_scaling()["per_power"]) * 13.0)), "and so does the enemy's Nexus growth (9 + 4 powers)")
	var old = _run()
	old.state.erase("start_powers")
	old.state["powers"] = many
	check(RunPressure.overflow(old) > 0.0, "a run saved before start_powers counts the powers it holds")
	completed = true

func test_prestige_and_guided_runs_are_left_alone():
	var run = _run()
	run.state["guided"] = true
	check(not RunPressure.applies(run), "guided runs keep their lessons as written")
	completed = true

func test_a_revive_retry_gets_a_second_wind():
	var run = _run()
	var boss = _first(run, "boss")
	_enter(run, boss)
	var first = run.encounter_config()["enemy"]
	check(first.has("ai_floor") and float(first.get("power_mult", {}).get("unit_power", 1.0)) > 1.0, "the first try is pressured")
	run.state["status"] = "defeated"
	run.state["revives"] = 1
	run.state["nexus"] = 3
	check(run.use_revive(), "a revive retries the boss")
	check(RunPressure.second_wind(run), "the retry has a second wind")
	var retry = run.encounter_config()["enemy"]
	check(not retry.has("ai_floor"), "no AI floor on the retry")
	check(float(retry.get("power_mult", {}).get("unit_power", 1.0)) == 1.0, "no Power bias on the retry")
	check(int(run.state["nexus"]) >= int(ceil(float(run.state["max_nexus"]) * RunPressure.SECOND_WIND_NEXUS)), "the retry starts from at least half the Nexus")
	var elite = _first(run, "elite")
	_enter(run, elite)
	check(not RunPressure.second_wind(run), "the next stop is pressured again")
	check(run.encounter_config()["enemy"].has("ai_floor"), "with its AI floor")
	completed = true

func test_nightmare_bosses_hit_harder():
	var run = _run("base:adv_nightmare_ashen_road")
	var boss = _first(run, "boss")
	_enter(run, boss)
	var bias = float(run.encounter_config()["enemy"].get("power_mult", {}).get("unit_power", 1.0))
	var want = float(RunPressure.BIAS["boss"]) * float(RunPressure.NIGHTMARE_OVER["boss_bias"])
	check(is_equal_approx(bias, want), "a Nightmare boss hits harder than a normal road's (%.2f, want %.2f)" % [bias, want])
	var normal = _run()
	_enter(normal, _first(normal, "boss"))
	check(is_equal_approx(float(normal.encounter_config()["enemy"]["power_mult"]["unit_power"]), float(RunPressure.BIAS["boss"]) * float(RunPressure.OVER["boss_bias"])), "a normal road's boss keeps its own bias")
	completed = true

func test_plain_fights_on_harder_roads_start_with_another_gem():
	var first = _run("base:adv_ashen_road")
	check(float(first.adventure().get("difficulty", 1)) < RunPressure.ROAD_ENCOUNTER["from"], "the 1-star road is below the line")
	check(RunPressure.first_road(first), "the 1-star road is a first road")
	_enter(first, _first(first, "encounter"))
	var early = first.encounter_config()["enemy"]
	first.state["stats"]["wins"] = RunPressure.ENCOUNTER_AFTER + 3
	var later = first.encounter_config()["enemy"]
	check(int(later.get("gems", 1)) == int(early.get("gems", 1)), "a first road's later encounters get no extra gems (%d -> %d)" % [int(early.get("gems", 1)), int(later.get("gems", 1))])
	check(not later.has("ai_floor"), "and keep the player's AI level")
	check(float(later.get("power_mult", {}).get("unit_power", 1.0)) > 1.0, "but still hit a little harder")
	var boss = _first(first, "boss")
	_enter(first, boss)
	check(str(first.encounter_config()["enemy"].get("ai_floor", "")) == "normal", "a first road's boss still plays at least Normal")
	var mid = _run()
	check(not RunPressure.first_road(mid), "a 3-star road is not")
	completed = true

# Engagement round 11 (route choices): elites on 3-star roads and harder start with more gems and hit harder, and
# their power offer counts half toward the enemy's growth; 1- and 2-star roads and Nightmares keep elites as they were.
func test_elites_on_harder_roads_bite_and_pay_their_spoils():
	var run = _run()
	var elite = _first(run, "elite")
	_enter(run, elite)
	var e = run.encounter_config()["enemy"]
	var enc = _first(run, "encounter")
	check(RunPressure.hard_elite(run), "a 3-star road's elites are hard elites")
	check(RunPressure.lead_road(run) and is_equal_approx(float(e["power_mult"]["unit_power"]), RunPressure.ELITE_BIAS * RunPressure.LEAD_BIAS), "elite Power bias %.2f (round 24 adds LEAD_BIAS on 3-star roads)" % float(e["power_mult"]["unit_power"]))
	check(int(e.get("gems", 1)) >= 1 + RunPressure.ELITE_GEMS + RunPressure.LEAD_ELITE_GEMS, "elite starts with more gems (%d)" % int(e.get("gems", 1)))
	run.state["status"] = "reward"
	run.state["offer"] = {"kind": "power", "options": [], "pool": ""}
	run.choose_reward(-1)
	check(is_equal_approx(float(run.state["stats"]["power_offers"]), RunPressure.ELITE_SPOILS_COUNT), "an elite's power offer counts half (%s)" % str(run.state["stats"]["power_offers"]))
	run.state["node"] = enc["id"]
	run.state["status"] = "reward"
	run.state["offer"] = {"kind": "power", "options": [], "pool": ""}
	run.choose_reward(-1)
	check(is_equal_approx(float(run.state["stats"]["power_offers"]), RunPressure.ELITE_SPOILS_COUNT + 1.0), "any other power offer counts whole")
	var easy = _run("base:adv_frostmere")
	check(not RunPressure.hard_elite(easy), "a 2-star road's elites are not hard elites")
	_enter(easy, _first(easy, "elite"))
	check(not easy.encounter_config()["enemy"].has("power_mult"), "a 2-star elite trades its Power bias for an extra gem (round 20)")
	var nm = _run("base:adv_nightmare_ashen_road")
	check(not RunPressure.hard_elite(nm) and RunPressure.elite_offer_count(nm) == 1.0, "Nightmare elites and their offers as before")
	completed = true

# Round 21 (enemy rules 11): a battle trial's enemy starts with one more gem and a little more Power.
func test_battle_trials_bite():
	var run = _run("base:adv_frostmere")
	var enc = _first(run, "encounter")
	run.state["stats"]["wins"] = RunPressure.ENCOUNTER_AFTER
	_enter(run, enc)
	var plain = run.encounter_config()["enemy"]
	run.state["trial"] = {"node": str(enc["id"]), "power": "base:fx_ambushers", "gold": 30}
	check(run.trial_taken(enc) and RunPressure.trial_bites(run), "the trial is taken and bites")
	var tried = run.encounter_config()["enemy"]
	check(int(tried.get("gems", 1)) == int(plain.get("gems", 1)) + int(RunPressure.TRIAL["gems"]), "one more gem (%s -> %s)" % [str(plain.get("gems", 1)), str(tried.get("gems", 1))])
	var p0 = float(plain.get("power_mult", {}).get("unit_power", 1.0))
	var p1 = float(tried.get("power_mult", {}).get("unit_power", 1.0))
	check(is_equal_approx(p1, p0 * float(RunPressure.TRIAL["bias"])), "and more Power (%.2f -> %.2f)" % [p0, p1])
	run.state["combat"]["enemy_tuning"] = 10
	check(not RunPressure.trial_bites(run), "a battle saved under enemy rules 10 keeps its old trial")
	completed = true

# Enemy rules 12 (engagement round 24): supports and card items you take no longer grow the enemy Nexus; wins do.
func test_taking_rewards_never_grows_the_enemy():
	var run = _run("base:adv_frostmere")
	check(run.state.has("start_items") and run.state.has("start_supports"), "the run keeps what it started with")
	var before = run.enemy_scaling_percent()
	run.state["supports"].append("base:champ_veyra")
	var card = str(run.state["deck"][0])
	run.state["deck"].append(card + "@base:item_whetstone")
	run.state["deck"].append(card + "@base:item_whetstone")
	check(is_equal_approx(run.enemy_scaling_percent(), before), "a support and two items change nothing (%.1f)" % before)
	run.state["stats"]["wins"] = 3
	var grown = run.enemy_scaling_percent()
	check(grown > before, "three wins grow the enemy (%.1f -> %.1f)" % [before, grown])
	var enc = _first(run, "encounter")
	_enter(run, enc, 11)
	check(RunPressure.held_percent(run, run.enemy_scaling()) < 0.0, "a battle saved under enemy rules 11 counts what is held")
	completed = true

# Enemy rules 13 (engagement round 25): Nightmare enemies hit harder once the opening ramp is over.
func test_nightmare_enemies_hit_harder_after_the_ramp():
	var nm = _run("base:adv_nightmare_ashen_road")
	var enc = _first(nm, "encounter")
	check(RunPressure.ramping(nm) and not RunPressure.nightmare_lead(nm), "during the ramp: no extra Power")
	nm.state["stats"]["wins"] = 20
	_enter(nm, enc)
	check(RunPressure.nightmare_lead(nm), "after the ramp it bites")
	var now = float(nm.encounter_config()["enemy"].get("power_mult", {}).get("unit_power", 1.0))
	_enter(nm, enc, 12)
	var old = float(nm.encounter_config()["enemy"].get("power_mult", {}).get("unit_power", 1.0))
	check(not RunPressure.nightmare_lead(nm) and now > old, "a battle saved under enemy rules 12 keeps its old Power (%.2f vs %.2f)" % [old, now])
	completed = true

# Enemy rules 14 (engagement round 26): past the threat top the enemy Nexus grows faster (longer max-star fights).
func test_longer_fights_past_the_threat_top():
	var run = _run("base:adv_crown_of_ash")
	var t = RunPressure.table(run)
	check(is_equal_approx(RunPressure.over_nexus(run, t), float(RunPressure.LONGER_NEXUS["normal"])), "rules 14 grows the Nexus faster")
	check(RunPressure.lead_road(run), "5-star roads get the harder-hitting fights from rules 14")
	var boss = _first(run, "boss")
	_enter(run, boss, 13)
	check(is_equal_approx(RunPressure.over_nexus(run, t), float(t["nexus"])) and not RunPressure.lead_road(run), "a battle saved under enemy rules 13 keeps the old growth and Power")
	var nm = _run("base:adv_nightmare_ashen_road")
	check(is_equal_approx(RunPressure.over_nexus(nm, RunPressure.table(nm)), float(RunPressure.LONGER_NEXUS["nightmare"])), "Nightmares have their own")
	completed = true

# Enemy rules 15 (engagement round 28): a new player's first road has shorter boss and elite fights, same bite.
func test_first_road_bosses_are_quicker():
	var run = _run("base:adv_ashen_road")
	var boss = _first(run, "boss")
	_enter(run, boss)
	var quick = run.encounter_config()["enemy"]
	_enter(run, boss, 14)
	var old = run.encounter_config()["enemy"]
	check(int(quick["nexus"]) < int(old["nexus"]), "less Nexus (%d -> %d)" % [int(old["nexus"]), int(quick["nexus"])])
	var p0 = float(old.get("power_mult", {}).get("unit_power", 1.0))
	var p1 = float(quick.get("power_mult", {}).get("unit_power", 1.0))
	check(p1 > p0, "and harder hits (%.2f -> %.2f)" % [p0, p1])
	var mid = _run("base:adv_undercity")
	check(not RunPressure.first_road(mid), "only on the first road")
	completed = true
