extends "res://tests/suite.gd"
# Your stronghold (src/progression/stronghold.gd) and its page (src/ui/stronghold_screen.gd).
const Stronghold = preload("res://src/progression/stronghold.gd")
const Trips = preload("res://src/progression/expeditions.gd")
const Dark = preload("res://src/progression/encroaching_dark.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const SaveTransfer = preload("res://src/save/save_transfer.gd")
const NOW = 1766400000
const VEYRA = "base:champ_veyra"

func check_eq(got, want, what):
	check(got == want, "%s (%s, expected %s)" % [what, str(got).left(120), str(want).left(120)])

var last_ui = null

func _fresh_ui(rooms = {}, stone = 0):
	var ui = make_ui(3)
	ui.clock_override = NOW
	ui.profile.erase("stronghold")
	if not rooms.is_empty() or stone > 0:
		var s = Stronghold.open_state(ui.profile)
		s["seen"] = true
		s["rooms"] = rooms
		s["stone"] = stone
	last_ui = ui
	return ui

# The tests share one saved profile: a built keep left in it would strengthen every later test's champions.
func _tear_down():
	last_ui.profile.erase("stronghold")
	last_ui.saves.save(last_ui.PROFILE, last_ui.profile)
	last_ui = null

func test_the_data_fits_the_game():
	check_eq(Stronghold.rooms().size(), 3, "three rooms")
	for id in Stronghold.rooms():
		check_eq(Stronghold.room(id)["levels"].size(), Stronghold.MAX_LEVEL, id + " has its levels")
		check(ArtFolder.find("stronghold", id) != "", "a painting of " + id)
	for look in ["ruin", "rebuilt", "grand"]:
		check(ArtFolder.find("stronghold", look) != "", "the keep as " + look)
	completed = true

func test_stone_and_building():
	var ui = _fresh_ui()
	var p = ui.profile
	check(Stronghold.state(p).is_empty() and Stronghold.stone(p) == 0 and Stronghold.bonuses(p).is_empty(), "nothing before the first stone")
	check(Stronghold.build(p, "forge").is_empty(), "a room needs stone")
	var pay = Stronghold.data()["stone"]
	check_eq(Stronghold.after_run(p, {"status": "won"}), pay["won"], "stone for a win")
	check_eq(Stronghold.after_run(p, {"status": "lost"}, true), pay["lost"], "and for a loss, with nothing on top")
	check_eq(Stronghold.after_run(p, {"status": "won"}, true, true), pay["won"] + pay["nightmare"] + pay["freed"], "a Nightmare that frees a place brings most")
	p["stronghold"]["stone"] = 10
	check_eq(Stronghold.ready(p), Stronghold.rooms(), "enough for any first level")
	check_eq(Stronghold.build(p, "forge").get("name", ""), Stronghold.room("forge")["levels"][0]["name"], "the first level stands")
	check(Stronghold.stone(p) == 0 and Stronghold.level(p, "forge") == 1, "paid and built")
	check(Stronghold.why_not(p, "forge") != "", "the next one costs more")
	p["stronghold"]["stone"] = 9999
	for i in range(9):
		Stronghold.build(p, "forge")
	check_eq(Stronghold.level(p, "forge"), Stronghold.MAX_LEVEL, "five levels and no more")
	var kept = JSON.parse_string(JSON.stringify(p))
	check(Stronghold.level(kept, "forge") == 5 and Stronghold.stone(kept) == Stronghold.stone(p), "it survives a save")
	kept["stronghold"] = {"stone": "lots", "rooms": {"forge": "x", "library": 77}}
	check(Stronghold.level(kept, "forge") == 0 and Stronghold.level(kept, "library") == 5, "a damaged save is read safely")
	Stronghold.open_state(kept)
	check_eq(Stronghold.stone(kept), 0, "and mended")
	check(SaveTransfer.PROFILE_DICTS.has("stronghold"), "imports check its shape")
	_tear_down()
	completed = true

func test_perks_reach_the_run():
	var bare = _fresh_ui()
	var a = bare.progression.start_bonuses(VEYRA)
	var full = _fresh_ui({"forge": 5, "library": 5, "war_room": 5})
	var b = full.progression.start_bonuses(VEYRA)
	for k in ["rerolls", "revives", "regen", "vision"]:
		check(int(b.get(k, 0)) > int(a.get(k, 0)), "more %s (%s, %s)" % [k, a.get(k, 0), b.get(k, 0)])
	for k in ["item_options", "shop_discount", "support_item_bonus", "card_options", "power_options"]:
		check(int(b["perks"].get(k, 0)) > int(a.get("perks", {}).get(k, 0)), "more " + k)
	var trial = full.progression.start_bonuses(VEYRA, {"level": 10, "stars": 2})
	check(not trial.has("champion_item") and int(trial["rerolls"]) == int(bare.progression.start_bonuses(VEYRA, {"level": 10, "stars": 2})["rerolls"]), "a trial with fixed progress stays the same for everyone")
	var aid = db.adventures.keys().filter(func(x): return not db.adventures[x].get("nightmare", false))[0]
	var seen = {}
	for s in range(1, 9):
		var run = AdventureRun.new(db)
		run.start(aid, VEYRA, s, b)
		var item = str(run.state.get("smith_item", ""))
		check(item != "" and db.items[item]["rarity"] == "rare", "a rare item from the smith: " + item)
		check(run.state["deck"].any(func(c): return db.base_of(c) == db.champions[VEYRA]["card"] and str(c).contains(item)), "it is on the champion")
		seen[item] = true
		var again = AdventureRun.new(db)
		again.start(aid, VEYRA, s, b)
		check_eq(again.state["deck"], run.state["deck"], "the same run again gets the same item")
	check(seen.size() > 1, "not always the same item (%d)" % seen.size())
	check(not a.has("keep") and is_equal_approx(b["keep"], 1.0) and not trial.has("keep"), "a finished keep is told to the run")
	_tear_down()
	completed = true

func test_perks_outside_the_run():
	var bare = _fresh_ui()
	var full = _fresh_ui({"forge": 5, "library": 5, "war_room": 5})
	var relic = db.relics.keys().filter(func(r): return not bare.progression.relic_upgrade_cost(r).is_empty())[0]
	var x = bare.progression.relic_upgrade_cost(relic)
	var y = full.progression.relic_upgrade_cost(relic)
	for k in x:
		check(int(y[k]) <= int(x[k]) and int(y[k]) >= int(x[k]) * 0.8, "cheaper relic levels: %s %s, %s" % [k, x[k], y[k]])
	check(int(y.values()[0]) < int(x.values()[0]), "by a fifth")
	check_eq(Trips.slots(full.profile), Trips.slots(bare.profile) + 1, "one more expedition")
	check_eq(Trips.hurry(full.profile), Trips.hurry(bare.profile) + 2, "nearer home with every adventure")
	check_eq(Dark.spread_every(full.profile), Dark.spread_every(bare.profile) + 1, "the Dark takes longer")
	var xp = []
	for ui in [bare, full]:
		var run = AdventureRun.new(db)
		run.start(db.adventures.keys()[0], VEYRA, 5)
		run.state["status"] = "won"
		xp.append(int(ui.progression.apply_run(run.state)["xp"]))
	check(abs(xp[1] - xp[0] * 1.25) <= 1.0, "a quarter more XP (%s)" % str(xp))
	_tear_down()
	completed = true

func test_expeditions_bring_stone():
	var ui = _fresh_ui()
	ui.profile.erase("expeditions")
	var m = Trips.board(ui.db, ui.profile, NOW)[0]
	m["length"] = "long"
	Trips.send(ui.progression, ui.profile, m["id"], Trips.best_party(ui.progression, ui.profile, m), NOW - 90000)
	var r = Trips.collect(ui.progression, ui.profile, Trips.state(ui.profile)["away"][0], NOW)
	check_eq(r["loot"].get("stone", 0), Stronghold.trip_stone("long"), "the tale names the stone")
	check_eq(Stronghold.stone(ui.profile), Stronghold.trip_stone("long"), "and it is home")
	_tear_down()
	completed = true

func test_the_end_of_a_run_brings_stone():
	var ui = _fresh_ui()
	ui.start_adventure(db.adventures.keys()[0], VEYRA)
	ui.run.state["status"] = "won"
	ui._apply_run_result()
	var n = int(ui.run.state["result"].get("stone", 0))
	check(n > 0 and Stronghold.stone(ui.profile) == n, "stone for the run: %d" % n)
	var lines = ui.adventure_ui.result_lines(ui.run.state["result"], ui.run.state, true)
	check(lines.any(func(l): return l[0] == "STONE" and l[1].contains("enough to build")), "the end page says so")
	ui._apply_run_result()
	check_eq(Stronghold.stone(ui.profile), n, "only once")
	_tear_down()
	completed = true

func test_the_page():
	var ui = _fresh_ui()
	var page = ui.menus.stronghold()
	ui.menus.show_stronghold()
	check(ui.screen_root.find_child("KeepStory", true, false) != null and ui.profile["stronghold"]["seen"], "the first visit tells how it came to you")
	check(ui.screen_root.find_child("BuildRoom", true, false).disabled, "no stone, no building")
	ui.profile["stronghold"]["stone"] = 30
	page.show("library")
	check_eq(ui.screen, "stronghold", "its own screen")
	var button = page.build
	button.call()
	check_eq(Stronghold.level(ui.profile, "library"), 1, "BUILD builds the open room")
	button.call()
	check_eq(Stronghold.level(ui.profile, "library"), 2, "and again")
	button.call()
	check(Stronghold.level(ui.profile, "library") == 2 and Stronghold.stone(ui.profile) == 0, "until the stone is gone")
	check(ui.menus.expeditions().hub_sections()[0]["id"] == "stronghold", "it is the first section beside the expeditions")
	_tear_down()
	completed = true

func test_by_the_fire():
	var ui = _fresh_ui({"forge": 1})
	var name_of = func(c): return "<%s>" % c
	check(Stronghold.hearth(ui.profile, ["a"], NOW, name_of).is_empty(), "nobody talks alone")
	var lines = {}
	for i in range(40):
		ui.profile["stronghold"]["runs"] = i
		var h = Stronghold.hearth(ui.profile, ["a", "b", "c"], NOW, name_of)
		check(h["who"][0] != h["who"][1] and not h["text"].contains("{"), "two different people: " + h["text"])
		lines[h["text"]] = true
	check(lines.size() > 8, "many different evenings (%d)" % lines.size())
	_tear_down()
	completed = true

# The enemies grow with what stands of your stronghold; your own side never changes (AdventureRun.KEEP_ANSWER).
func test_enemies_answer_a_stronghold():
	var kept = AdventureRun.KEEP_ANSWER
	for setting in kept:
		check(kept[setting]["nexus"] >= 0 and kept[setting]["power"] >= 0, "enemies only ever gain (%s)" % setting)
	check(kept["boosted"]["power"] == 0, "only more Nexus on Power Fantasy")
	AdventureRun.KEEP_ANSWER = {"boosted": {"nexus": 100, "power": 0}, "balanced": {"nexus": 50, "power": 20}}
	var fights = []
	for keep in [0.0, 0.5, 1.0]:
		var run = AdventureRun.new(db)
		run.start("base:adv_ashen_road", VEYRA, 5, {"keep": keep})
		check(run.state.has("keep") == (keep > 0.0), "no stronghold leaves no mark on the run")
		run.state["status"] = "combat"
		run.state["combat"] = {"seed": 1, "history": []}
		run.state["node"] = run.adventure()["nodes"].filter(func(n): return n["type"] == "encounter")[0]["id"]
		fights.append(run.encounter_config())
	var bare = int(fights[0]["enemy"]["nexus"])
	for i in [1, 2]:
		check(absi(int(fights[i]["enemy"]["nexus"]) - int(round(bare * (1.0 + 0.25 * i)))) <= 1, "more enemy Nexus, by how much stands: %d -> %d" % [bare, fights[i]["enemy"]["nexus"]])
		check(fights[i]["player"]["nexus"] == fights[0]["player"]["nexus"], "your side is untouched")
	var stats = func(f): return float(f["enemy"].get("power_mult", {}).get("unit_stats", 1.0))
	check(is_equal_approx(stats.call(fights[2]), stats.call(fights[0]) * 1.2), "and stronger units on Balanced")
	AdventureRun.KEEP_ANSWER = kept
	completed = true
