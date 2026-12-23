extends "res://tests/suite.gd"
# Heist runs (2026-12-22, src/adventure/heist.gd): the alarm, the bag, leaving early, getting caught, and the screens.
const Modes = preload("res://src/adventure/modes.gd")
const Heist = preload("res://src/adventure/heist.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const Progression = preload("res://src/progression/progression.gd")
const RunCode = preload("res://src/adventure/run_code.gd")
const SaveSystem = preload("res://src/save/save_system.gd")
const Validator = preload("res://src/content/validator.gd")
const Monsters = preload("res://src/adventure/monsters.gd")
const DayNight = preload("res://src/adventure/day_night.gd")
const Bounties = preload("res://src/progression/bounties.gd")
const RelicForge = preload("res://src/progression/relic_forge.gd")
const Stronghold = preload("res://src/progression/stronghold.gd")
const Missions = preload("res://src/adventure/missions.gd")
const FeatureStats = preload("res://src/progression/feature_stats.gd")
const HeistUI = preload("res://src/ui/heist_ui.gd")
const T0 = 1796342400   # 2026-12-04 00:00 UTC
const ID = "base:mode_heist"

func _modes(name):
	var m = Modes.new(db, SaveSystem.new().new_profile(name))
	m.profile["adventures"]["won"] = 3
	return m

func _run(seed_value := 5, mode := ID, m = null):
	if m == null:
		m = _modes("theist")
	var built = m.build(mode, T0, seed_value)
	var run = AdventureRun.new(db)
	run.start(built["adventure"], "base:champ_veyra", built["seed"], {}, [], "heist", built["opts"])
	run.state["mode_id"] = mode
	return run

# Walks the map until the next battle, takes nothing on the way.
func _to_battle(run):
	var guard = 0
	while run.state["status"] != "combat" and guard < 40:
		guard += 1
		match run.state["status"]:
			"map":
				run.enter(run.available_nodes()[0])
			"reward":
				run.choose_reward(-1)
			"shop", "healer":
				run.leave()

# Wins the battle and lifts the piece of `noise` (-1: nothing).
func _win(run, noise := 0, rounds := 4):
	run.state["combat"]["rounds"] = rounds
	run.finish_combat(0, run.state["nexus"])
	while run.state["status"] == "reward":
		var haul = run.state["offer"]["kind"] == Heist.OFFER
		run.choose_reward(noise if haul else -1)
		if haul:
			return

func test_heist_map_is_a_job_in_one_region():
	var m = _modes("theist_map")
	check(Modes.KINDS.has("heist") and db.modes.has(ID) and db.modes.has("base:mode_grand_heist"), "both heist modes are loaded")
	m.profile["adventures"]["won"] = 0
	check(m.why_locked(ID, T0) != "", "a new player wins an adventure first")
	m.profile["adventures"]["lost"] = 2
	check(m.why_locked(ID, T0) == "" and m.why_locked("base:mode_grand_heist", T0) != "", "two defeats count as that win")
	m.profile["adventures"]["lost"] = 0
	m.profile["intro"] = {"all": true}
	check(m.why_locked(ID, T0) == "", "or everything was opened in the Guide")
	m.profile.erase("intro")
	m.profile["adventures"]["won"] = 1
	check(m.why_locked(ID, T0) == "" and m.why_locked("base:mode_grand_heist", T0) != "", "the Grand Heist opens later")
	var jobs = {}
	for s in range(1, 40):
		var adv = m.build(ID, T0, s)["adventure"]
		jobs[adv["heist"]["job"]] = true
		if s > 3:
			continue
		var errs = Validator.new(db).validate("adventures", adv)
		check(errs.is_empty(), "the map validates: " + str(errs))
		var types = adv["nodes"].map(func(n): return n["type"])
		check(types == ["power", "encounter", "champion", "elite", "encounter", "shop", "healer", "encounter", "elite", "power", "item", "boss", "elite"], "the job's stops: " + str(types))
		check(adv["region"] == Heist.job_of(s)["region"] and adv["name"].ends_with(Heist.job_of(s)["name"]), "named after its job: " + adv["name"])
		check(adv["nodes"].filter(func(n): return n["next"].is_empty()).map(func(n): return n["id"]) == [Heist.EXIT], "one way out")
		check(JSON.stringify(adv) == JSON.stringify(m.build(ID, T0 + 999999, s)["adventure"]), "the same seed is the same job")
	check(jobs.size() == Heist.data()["jobs"].size(), "every job turns up: %d" % jobs.size())
	for j in Heist.data()["jobs"]:
		check(load("res://src/content/region_art.gd").has_all(j["region"]), "a region of the game: " + j["region"])
	check(RunCode.mode_ok(db, ID), "a heist can be shared as a run code")
	completed = true

func test_the_alarm_rises_and_strengthens_enemies():
	var run = _run()
	check(Heist.on(run.state) and Heist.alarm(run.state) == 0 and Heist.stage(run.state)["id"] == "quiet", "it starts quiet")
	_to_battle(run)
	var plain = run.encounter_config()
	_win(run, 0)
	check(Heist.alarm(run.state) == 1, "a fight and a quiet piece: 1, got %d" % Heist.alarm(run.state))
	_to_battle(run)
	var type = run.current_node()["type"]
	_win(run, 2, 9)
	var expect = 1 + (2 if type == "elite" else 1) + 1 + 2
	check(Heist.alarm(run.state) == expect, "fight, nine rounds and a loud piece: %d of %d" % [Heist.alarm(run.state), expect])
	check(run.state["heist"]["rise"]["why"].size() == 2, "it says why: " + str(run.state["heist"]["rise"]))
	_to_battle(run)
	run.state["heist"]["alarm"] = 0
	var calm = run.encounter_config()
	run.state["heist"]["alarm"] = 4
	var tense = run.encounter_config()
	check(int(tense["enemy"]["nexus"]) == int(round(int(calm["enemy"]["nexus"]) * 1.18)), "alarm 4: 18%% more Nexus, %d of %d" % [tense["enemy"]["nexus"], calm["enemy"]["nexus"]])
	check(tense["enemy"].get("board", []).size() == calm["enemy"].get("board", []).size(), "no guard yet")
	run.state["heist"]["alarm"] = 10
	var shut = run.encounter_config()
	check(shut["enemy"].get("board", []).size() == calm["enemy"].get("board", []).size() + 2, "two guards on the board")
	check(int(shut["enemy"].get("gems", 1)) == int(calm["enemy"].get("gems", 1)) + 2, "and two more mana gems")
	check(not db.cards[shut["enemy"]["board"].back()].get("champion", false), "the guard is a follower")
	var g = runner.Combat.new(db, 3)
	g.setup(shut)
	check(g.error == "" and not g.players[1]["board"].is_empty(), "the battle opens with it")
	check(plain["enemy"]["nexus"] > 0, "a first fight")
	completed = true

func test_leaving_quietly_and_leaving_with_a_fight():
	var run = _run()
	check(Heist.why_not_leave(run) != "" and not Heist.leave(run), "not before the second win")
	_to_battle(run)
	_win(run, 0)
	check(Heist.why_not_leave(run).contains("1 more fight"), "one more: " + Heist.why_not_leave(run))
	_to_battle(run)
	_win(run, 0)
	run.state["heist"]["alarm"] = 2
	check(Heist.why_not_leave(run) == "" and Heist.leave(run), "out it is")
	check(run.state["status"] == "won" and run.state["heist"]["clean"] and run.state["stats"]["wins"] == 2, "slipped out without a fight")
	# too loud: the captain waits
	run = _run()
	for i in range(2):
		_to_battle(run)
		_win(run, 2)
	check(not Heist.quiet(run.state) and Heist.leave(run), "running for it")
	check(run.state["status"] == "combat" and run.state["node"] == Heist.EXIT, "a fight at the way out")
	run.finish_combat(0, run.state["nexus"])
	check(run.state["status"] == "won" and not run.state["heist"].get("clean", false), "beaten: out with the bag, no loot page")
	completed = true

func test_the_whole_job_and_what_it_pays():
	var run = _run()
	var guard = 0
	while run.state["status"] == "map" and guard < 60 or run.state["status"] == "combat":
		guard += 1
		if run.state["status"] == "map" and run.available_nodes() == [Heist.EXIT]:
			break
		_to_battle(run)
		_win(run, 1)
	check(run.state["completed"].has(Heist.VAULT) and run.state["stats"]["wins"] == 4, "the vault is open after four wins")
	var bag = run.state["heist"]["bag"]
	check(bag.size() == 4 and bag[3]["id"] == "sealed_reliquary" and db.relics.has(bag[3]["relic"]), "its reliquary holds a relic: " + str(bag))
	check(int(bag[2]["pays"].values()[0]) > int(Heist.piece(bag[2]["id"])["pays"].values()[0]), "deeper loot is worth more")
	run.enter(Heist.EXIT)
	check(run.state["status"] == "combat", "the captain waits at the way out")
	run.finish_combat(0, run.state["nexus"])
	var total = Heist.bag_total(run.state)
	var prog = Progression.new(db, SaveSystem.new().new_profile("theist_pay"))
	var before = prog.currency("stardust")
	var result = prog.apply_run(run.state)
	check(prog.currency("stardust") - before >= int(total.get("stardust", 0)) and int(total["stardust"]) > 0, "the bag is paid: %d stardust" % int(total["stardust"]))
	check(result.get("relics", []).has(bag[3]["relic"]), "the relic too: " + str(result.get("relics", [])))
	check(FeatureStats.of_run(run.state)["heists_won"] == 1, "and it counts for the heist goals")
	var paid = run.state["generated"]["rewards"]["win"].duplicate()
	Heist.settle(run.state)
	check(run.state["generated"]["rewards"]["win"] == paid, "and only once")
	var m = _modes("theist_rec")
	var rec = m.finish(run.state)
	check(rec["heist"]["value"] == Heist.bag_value(run.state) and rec["heist"]["best"] and rec["heist"]["vault"], "the mode keeps the best haul: " + str(rec))
	check(int(m.record(ID)["best_haul"]) == Heist.bag_value(run.state), "on its record")
	completed = true

func test_caught_loses_the_bag():
	var run = _run()
	_to_battle(run)
	_win(run, 2)
	run.state["loot_claimed"] = ["base:any_treasure"]
	run.state["revives"] = 0
	_to_battle(run)
	run.finish_combat(1, 0)
	check(run.state["status"] == "lost", "caught")
	var prog = Progression.new(db, SaveSystem.new().new_profile("theist_caught"))
	var result = prog.apply_run(run.state)
	check(int(result["currencies"].get("stardust", 0)) == 0 and int(result["currencies"].get("gemstones", 0)) == 0, "nothing of the bag is paid: " + str(result["currencies"]))
	check(run.state["loot_claimed"].is_empty() and result["xp"] > 0, "treasures stay behind, the XP is yours")
	completed = true

func test_calming_them_down():
	var run = _run()
	run.state["heist"]["alarm"] = 5
	run.state["status"] = "healer"
	run.state["node"] = "n4_1"
	check(Heist.lie_low(run) and Heist.alarm(run.state) == 3 and run.state["status"] == "map", "lying low: 5 to 3, and on")
	run.state["status"] = "shop"
	run.state["node"] = "n4_0"
	run.state["gold"] = 10
	check(not Heist.bribe(run) and Heist.why_no_bribe(run).contains("gold"), "a bribe costs gold")
	run.state["gold"] = 100
	check(Heist.bribe(run) and Heist.alarm(run.state) == 2 and run.state["gold"] == 100 - Heist.bribe_price(), "paid: 3 to 2")
	check(not Heist.bribe(run), "once per stop")
	run.state["status"] = "reward"
	run.state["offer"] = {"kind": Heist.OFFER, "options": Heist.offer(run), "count": 3}
	run.state["rerolls"] = 3
	check(run.why_cannot_reroll() != "", "loot can't be rerolled")
	completed = true

func test_other_modes_have_no_alarm():
	var m = _modes("theist_other")
	var built = m.build("base:mode_quick", T0, 7)
	var run = AdventureRun.new(db)
	run.start(built["adventure"], "base:champ_veyra", built["seed"], {}, [], "random", built["opts"])
	check(not Heist.on(run.state) and Heist.percent(run.state) == 0 and Heist.xp_share(run.state) == 1.0, "a Quick Road has none")
	run = _run()
	run.set_hunter(true)
	run.set_rival(true)
	check(not run.state.has("hunter") and not run.state.has("rival"), "nobody chases or races you in a heist")
	completed = true

func test_a_revive_drops_the_dearest_piece():
	var run = _run()
	_to_battle(run)
	_win(run, 2)
	_to_battle(run)
	_win(run, 0)
	var dear = Heist.dearest(run.state)["id"]
	check(run.state["heist"]["bag"].size() == 2 and int(Heist.piece(dear)["noise"]) == 2, "two pieces, the loud one is worth more")
	_to_battle(run)
	run.state["revives"] = 1
	run.finish_combat(1, 0)
	check(run.state["status"] == "defeated" and run.state["heist"]["bag"].size() == 2, "beaten: nothing is lost before you choose")
	check(HeistUI.defeat_text(run.state).contains(str(Heist.piece(dear)["name"])), "the page names what you would drop")
	run.use_revive()
	check(run.state["status"] == "combat" and run.state["heist"]["bag"].size() == 1 and run.state["heist"]["bag"][0]["id"] != dear, "up again without it")
	check(run.state["story"].any(func(n): return n["k"] == "heist_drop"), "the run's story tells it")
	completed = true

# ---------- the screens ----------
func _heist_ui():
	var ui = make_ui(5)
	ui.profile["adventures"]["won"] = 3
	ui.clock_override = T0
	ui.saves.delete_run(ui.PROFILE)
	ui.start_mode(ID, "base:champ_veyra", 5)
	return ui

func _find(ui, name) -> Variant:
	var found = ui.screen_root.find_children(name, "", true, false)   # a redraw keeps the old page for a moment: the newest is last
	return null if found.is_empty() else found.back()

func _stat(ui) -> Variant:
	var row = HBoxContainer.new()
	HeistUI.add_stats(ui.adventure_ui, row, false)
	return row.find_child("RunStat_Alarm", true, false)

func test_the_map_shows_the_alarm_and_the_way_out():
	var ui = _heist_ui()
	check(Heist.on(ui.run.state) and _find(ui, "AlarmMeter") != null, "the meter is on the map")
	check(_find(ui, "HeistLeave").disabled, "no running before two wins")
	check(_find(ui, "RunStat_Alarm") == null, "and only once: the run bar shows it on pages without the meter")
	ui.run.state["status"] = "healer"
	check(_stat(ui) != null, "such as the camp")
	ui.run.state["status"] = "map"
	for i in range(2):
		_to_battle(ui.run)
		_win(ui.run, 1)
	ui.run.state["status"] = "map"
	ui.show_run()
	var b = _find(ui, "HeistLeave")
	check(not b.disabled and b.text == "RUN FOR IT", "two wins and an alarm: run for it")
	b.pressed.emit()
	var sheet = _find(ui, "HeistSheet")
	check(sheet != null and sheet.find_child("HeistSheetText", true, false).text.contains("captain of the guard"), "the sheet says who waits")
	sheet.find_child("HeistSheetYes", true, false).pressed.emit()
	check(ui.run.state["status"] == "combat" and ui.run.state["node"] == Heist.EXIT, "and the way out is fought")
	ui.free()
	completed = true

func test_slipping_out_ends_the_run_with_the_bag_paid():
	var ui = _heist_ui()
	for i in range(2):
		_to_battle(ui.run)
		_win(ui.run, 0)
	ui.run.state["status"] = "map"
	ui.run.state["heist"]["alarm"] = 1
	ui.show_run()
	check(_find(ui, "HeistLeave").text == "SLIP OUT", "quiet: slip out")
	var before = ui.progression.record("base:champ_veyra").duplicate(true)
	HeistUI.open_sheet(ui.adventure_ui, true).find_child("HeistSheetYes", true, false).pressed.emit()
	check(ui.run.state["status"] == "won" and ui.run.state["heist"]["settled"] == "out", "the run is won without a fight")
	check(not before.is_empty() and ui.run.state["result"]["mode"]["heist"]["value"] == Heist.bag_value(ui.run.state), "the record keeps the haul")
	var lines = ui.adventure_ui.result_lines(ui.run.state["result"], ui.run.state, true)
	check(lines.any(func(l): return l[0] == "HAUL" and l[1].contains("slipped out unseen")), "the end page says how you left")
	ui.free()
	completed = true

func test_the_loot_page():
	var ui = _heist_ui()
	_to_battle(ui.run)
	ui.run.state["combat"]["rounds"] = 9
	ui.run.finish_combat(0, 20)
	while ui.run.state["offer"].get("kind", "") != Heist.OFFER:
		ui.run.choose_reward(-1)
	ui.show_run()
	check(_find(ui, "HaulRise").text.contains("9 rounds"), "it says why the alarm rose")
	var page = ui.adventure_ui._rewards_part().haul_page
	check(page.pieces.size() == 3 and page.take.disabled, "three pieces, none chosen")
	var level = Heist.alarm(ui.run.state)
	page.pieces[2].pressed.emit()
	check(page.meter.preview == 2 and not page.take.disabled and ui.run.state["heist"]["bag"].is_empty(), "a tap shows what it would do")
	page.take.pressed.emit()
	check(ui.run.state["heist"]["bag"].size() == 1 and Heist.alarm(ui.run.state) == level + 2, "TAKE IT puts it in the bag")
	check(ui.run.state["status"] == "map" and _find(ui, "AlarmMeter") != null, "and the road goes on")
	ui.free()
	completed = true

func test_the_camp_the_shop_and_the_battle():
	var ui = _heist_ui()
	ui.run.state["heist"]["alarm"] = 7
	for kind in ["healer", "shop"]:
		var id = ui.run.adventure()["nodes"].filter(func(n): return n["type"] == kind)[0]["id"]
		ui.run.state["status"] = "map"
		ui.run._open_stop(id)
		ui.run.state["gold"] = 200
		ui.show_run()
		if kind == "healer":
			check(_find(ui, "HealBlessing") == null, "no blessing in the attic")
			_find(ui, "HealLieLow").pressed.emit()
			check(Heist.alarm(ui.run.state) == 5 and ui.run.state["status"] == "map", "lying low takes the stop and 2 off the alarm")
		else:
			_find(ui, "HeistBribe").pressed.emit()
			check(Heist.alarm(ui.run.state) == 4 and ui.run.state["status"] == "shop" and _find(ui, "HeistBribe").disabled, "one bribe a shop")
	ui.run.leave()
	ui.run.state["status"] = "map"
	ui.run._open_stop(Heist.VAULT)
	ui.show_run()
	var chip = _find(ui, "AlarmChip")
	var rules = _find(ui, "RulesPill")   # beside other rules of the battle it stands in their one pill
	check((chip != null and chip.text.contains("SUSPICIOUS")) or (rules != null and rules.tooltip_text.contains("Suspicious")), "the battle bar shows the alarm")
	ui.game.round_num = 7
	ui._refresh()
	check(_find(ui, "AlarmChip").text.contains("LOUD"), "and warns when the fight gets loud")
	ui.free()
	completed = true

func test_the_grand_heist_bites_harder():
	var run = _run(5, "base:mode_grand_heist")
	_to_battle(run)
	var calm = run.encounter_config()["enemy"]
	run.state["heist"]["alarm"] = 12
	var loud = run.encounter_config()["enemy"]
	var per = int(db.modes["base:mode_grand_heist"]["power_per"])
	check(is_equal_approx(float(loud["power_mult"]["unit_stats"]), float(calm.get("power_mult", {}).get("unit_stats", 1.0)) * (1.0 + per / 10.0)), "ten points past quiet: stronger units")
	check(HeistUI.effect_text(run.state, 12).contains("%d%% stronger units" % (per * 10)), "and the meter says so: " + HeistUI.effect_text(run.state, 12))
	run = _run()
	_to_battle(run)
	run.state["heist"]["alarm"] = 12
	check(not HeistUI.effect_text(run.state, 12).contains("stronger"), "not in the Midnight Heist")
	completed = true

func test_one_twist_inside_and_none_at_the_way_out():
	var missions = 0
	var monsters = 0
	for s in range(1, 40):
		var run = _run(s)
		run.set_missions(true)
		run.set_wild_monsters(true)
		var out = run.node(Heist.EXIT)
		check(Missions.for_stop(run, out).is_empty() and Monsters.for_stop(run, out) == "", "job %d: the captain is a straight fight" % s)
		check(Monsters.for_stop(run, run.node(Heist.VAULT)) == "", "and nothing wild gets into the vault")
		for n in run.adventure()["nodes"]:
			missions += 0 if Missions.for_stop(run, n).is_empty() else 1
			monsters += 0 if Monsters.for_stop(run, n) == "" else 1
	check(missions > 0 and monsters > 0, "but fights inside have them (%d missions, %d monsters)" % [missions, monsters])
	completed = true

func test_a_job_is_done_in_one_night():
	var run = _run()
	run.set_day_night(true)
	check(not DayNight.on(run.state), "no day and night in a heist, so nobody sleeps until dawn in the attic")
	completed = true

func test_fresh_tracks_in_a_heist():
	var profile = {"adventures": {"won": 50}}
	for s in range(1, 20):
		var run = _run(s)
		var stops = Bounties.mark(profile, run)
		check(not stops.is_empty() and not stops.has(Heist.EXIT) and not stops.has(Heist.VAULT), "tracks lie on the way in, never at the vault or the way out")
	completed = true

func test_the_vault_boss_leaves_materials():
	var run = _run()
	check(not RelicForge.drop_of(run, run.node(Heist.VAULT)).is_empty(), "the vault's boss carries materials for the forge")
	check(RelicForge.drop_of(run, run.node(Heist.EXIT)).is_empty(), "the captain does not")
	completed = true

func test_a_quick_getaway_brings_a_share_of_the_stone():
	var got = {}
	for wins in [2, 5]:
		var run = _run()
		run.state["status"] = "won"
		run.state["stats"]["wins"] = wins
		got[wins] = Stronghold.after_run({}, run.state)
	check(got[5] == int(Stronghold.data()["stone"]["won"]), "the whole job pays the whole stone: %d" % got[5])
	check(got[2] < got[5] and got[2] >= int(Stronghold.data()["stone"]["lost"]), "two fights pay a share: %d" % got[2])
	completed = true
