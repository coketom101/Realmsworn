extends "res://tests/suite.gd"
# Boss phases (2026-12-10, Thomas): every final boss turns into a second phase the first time its Nexus falls to half.
# The phase power ("phase": 2, tools/boss_phases.py) sleeps until then (Combat._fire_powers), AdventureRun.boss_phase
# gives one to the stop that ends a map (enemy rules 6), and the battle shows it (enemy intent, SECOND PHASE banner).
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const MapGenerator = preload("res://src/adventure/map_generator.gd")
const EnemyIntent = preload("res://src/ui/enemy_intent.gd")
const BattleFx = preload("res://src/ui/battle_fx.gd")

const WARDEN_PHASE = "base:phase_warden_unbound"

func _run(adv_id, seed_value = 11):
	var run = AdventureRun.new(db)
	run.start(adv_id, "base:champ_veyra", seed_value)
	return run

func _enter(run, n, tuning = -1):
	run.state["node"] = n["id"]
	run.state["status"] = "combat"
	run.state["combat"] = {"seed": 5, "history": []}
	if tuning > 0:
		run.state["combat"]["enemy_tuning"] = tuning

func _final(run) -> Variant:
	for n in run.adventure()["nodes"]:
		if n["type"] == "boss" and n.get("next", []).is_empty() and not n.get("secret_boss", false):
			return n
	return null

func _units(g, p) -> int:
	return g.players[p]["board"].size()

func test_a_phase_power_sleeps_until_half_health_then_stays_on():
	var g = make_game([WARDEN_PHASE])
	g._fire_powers(0, "round_start", {})
	g._resolve_events()
	check(_units(g, 0) == 0, "before the phase: no Wisp at Round Start")
	g.damage_nexus(0, 1)
	g._resolve_events()
	check(not g.players[0].get("half_fired", false), "one damage is not half yet")
	var half = g.players[0]["nexus"] - g.players[0]["max_nexus"] / 2
	g.damage_nexus(0, half)
	g._resolve_events()
	check(g.players[0].get("half_fired", false), "the Nexus reached half")
	g._fire_powers(0, "round_start", {})
	g._resolve_events()
	check(_units(g, 0) == 1 and g.players[0]["board"][0]["card"] == "base:wisp", "after the phase: Round Start summons a Wisp")
	g._fire_powers(0, "round_start", {})
	g._resolve_events()
	check(_units(g, 0) == 2, "and keeps doing it every round")
	completed = true

func test_the_phase_goes_off_at_once_with_its_now_effects():
	var g = make_game([WARDEN_PHASE])
	var champ = runner.put(g, 0, "base:veyra")
	var before = int(champ["power"])
	g.damage_nexus(0, g.players[0]["nexus"] - g.players[0]["max_nexus"] / 2)
	g._resolve_events()
	check(int(champ["power"]) == before + 2, "Now: your champions get +2|+2 (%d -> %d)" % [before, int(champ["power"])])
	completed = true

func test_enemy_intent_warns_of_the_second_phase():
	var g = make_game([WARDEN_PHASE])
	var ph = EnemyIntent.phase(g, 0)
	check(not ph.is_empty() and ph["powers"].any(func(e): return e["id"] == WARDEN_PHASE and e.get("phase", false)), "the phase power is listed for the half-health mark")
	check(EnemyIntent.chip_text({"phase": ph}).ends_with("SECOND PHASE"), "the chip says SECOND PHASE: " + EnemyIntent.chip_text({"phase": ph}))
	check(not EnemyIntent.next_round(g, 0).any(func(e): return e["id"] == WARDEN_PHASE), "its Round Start is not warned of while it sleeps")
	g.damage_nexus(0, g.players[0]["nexus"] - g.players[0]["max_nexus"] / 2)
	g._resolve_events()
	check(EnemyIntent.phase(g, 0).is_empty(), "after the phase there is nothing left to warn of at half")
	check(EnemyIntent.next_round(g, 0).any(func(e): return e["id"] == WARDEN_PHASE), "and its Round Start is warned of now")
	completed = true

func test_the_battle_shows_a_second_phase_banner():
	var g = make_game([WARDEN_PHASE])
	var before = BattleFx.snapshot(g)
	g.damage_nexus(0, g.players[0]["nexus"] - g.players[0]["max_nexus"] / 2)
	g._resolve_events()
	var after = BattleFx.snapshot(g)
	check(after["phase"][0] and after["phase_name"][0] == "Warden Unbound", "the snapshot marks the phase and names it")
	var steps = BattleFx.plan(before, after, [], "full")
	var ph = steps.filter(func(s): return s["anim"] == "phase")
	check(ph.size() == 1 and ph[0]["name"] == "Warden Unbound", "one phase step carrying the power's name for the banner")
	completed = true

func test_every_final_boss_gets_a_phase_and_mid_bosses_do_not():
	for adv_id in db.adventures:
		var run = _run(adv_id)
		var fin = _final(run)
		if fin == null:
			continue
		_enter(run, fin)
		var cfg = run.encounter_config()
		var phase = run.boss_phase(fin)
		check(phase != "" and db.powers.has(phase) and cfg["enemy"]["powers"].has(phase), "%s: %s has a second phase (%s)" % [adv_id, fin["name"], phase])
		check(not phase.contains("pool_"), "%s: %s has a phase of its own" % [adv_id, fin["name"]])
		for n in run.adventure()["nodes"]:
			if run.is_midboss(n):
				check(run.boss_phase(n) == "", "%s: mid-boss %s has no second phase" % [adv_id, n["name"]])
	completed = true

func test_secret_bosses_take_one_from_the_shared_pool():
	var run = _run("base:adv_ashen_road")
	for n in run.adventure()["nodes"]:
		if n.get("secret_boss", false):
			_enter(run, n)
			var phase = run.boss_phase(n)
			check(phase != "" and db.powers[phase].get("phase_pool", false), "%s takes a shared phase (%s)" % [n["name"], phase])
			check(run.boss_phase(n) == phase, "the same boss always gets the same one")
	completed = true

func test_generated_maps_end_in_a_phase_boss():
	var adv = MapGenerator.new(db).generate(7, {"id": "gen:phase", "columns": 7, "difficulty": 3})
	var run = AdventureRun.new(db)
	run.start(adv, "base:champ_veyra", 7)
	var fin = _final(run)
	check(fin != null, "the map has a final boss")
	_enter(run, fin)
	check(run.boss_phase(fin) != "", "generated final boss %s has a second phase" % fin["name"])
	completed = true

func test_a_battle_saved_before_enemy_rules_6_keeps_its_powers():
	var run = _run("base:adv_ashen_road")
	var fin = _final(run)
	_enter(run, fin, 5)
	check(run.boss_phase(fin) == "", "enemy rules 5: no second phase")
	check(not run.encounter_config()["enemy"]["powers"].any(func(p): return str(p).contains(":phase_")), "and none in the battle config")
	completed = true

func test_a_stop_can_opt_out_or_name_its_phase():
	var run = _run("base:adv_ashen_road")
	var fin = _final(run)
	_enter(run, fin)
	fin["enemy"]["phase"] = "none"
	check(run.boss_phase(fin) == "", "enemy phase \"none\" leaves it out")
	fin["enemy"]["phase"] = "base:phase_pool_unbroken"
	check(run.boss_phase(fin) == "base:phase_pool_unbroken", "a named phase wins")
	fin["enemy"].erase("phase")
	completed = true

func test_the_stop_preview_lists_the_phase():
	var run = _run("base:adv_ashen_road")
	var fin = _final(run)
	check(run.stop_enemy_powers(fin).any(func(e): return e[1] == "phase"), "the stop preview shows the second phase")
	completed = true

func test_every_bundled_final_boss_has_a_phase_of_its_own():
	var d = runner.bundled_db()
	for adv_id in d.adventures:
		var a = d.adventures[adv_id]
		var run = AdventureRun.new(d)
		run.start(adv_id, "base:champ_veyra", 3)
		for n in run.adventure()["nodes"]:
			if run.is_final_boss(n) and not n.get("secret_boss", false):
				_enter(run, n)
				var phase = run.boss_phase(n)
				check(phase != "" and not phase.contains("pool_"), "%s: %s has a second phase of its own (%s)" % [adv_id, n["name"], phase])
				var cfg = run.encounter_config()
				check(cfg["enemy"]["powers"].has(phase), "%s: it is in the battle" % adv_id)
	completed = true
