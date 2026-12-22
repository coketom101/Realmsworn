extends "res://tests/suite.gd"
# Grudge foes (22 Dec 2026, src/adventure/grudges.gd): the elite or boss that ended a run comes back in a later one
# with a title, a power it took from you and lines that remember you; beating it pays a trophy relic.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const Grudges = preload("res://src/adventure/grudges.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")
const SettingsModel = preload("res://src/ui/settings_model.gd")
const Rng = preload("res://src/engine/rng.gd")
const ADV = "base:adv_ashen_road"
const VEYRA = "base:champ_veyra"

# The first universal power a grudge may take (sorted, so the test is stable).
func _a_power(skip = []) -> String:
	var ids = db.powers.keys()
	ids.sort()
	for id in ids:
		var p = db.powers[id]
		if p.get("universal", false) and not p.get("abilities", []).is_empty() and not p.get("pet", false) \
				and not p.has("oath") and not p.has("champions") and not p.has("requires") and not skip.has(id) and not str(id).contains("^"):
			return id
	return ""

# A run that has just lost at its first elite, holding one power gained on the road.
func _lost_at_elite(seed_value = 81, power = "") -> AdventureRun:
	var run = AdventureRun.new(db)
	run.start(ADV, VEYRA, seed_value)
	if power != "":
		run.state["powers"].append(power)
	var elite = run.adventure()["nodes"].filter(func(n): return n["type"] == "elite" and not n.has("secret"))[0]
	run.state["node"] = elite["id"]
	run.state["status"] = "combat"
	run.state["combat"] = {"seed": 1, "history": []}
	run.state["revives"] = 0
	run.finish_combat(1, 0)
	return run

func test_trophy_relics_are_kept_apart():
	var all = Grudges.trophies(db)
	check(all.size() == 8, "eight trophy relics: %d" % all.size())
	for id in all:
		var r = db.relics[id]
		check(r.get("rarity", "") == "epic" and not r.get("universal", false), "an epic trophy, never universal: " + id)
		check(ArtFolder.find("relics", id) != "", "it has a picture: " + id)
		check(not r.get("abilities", []).is_empty(), "it does something: " + id)
	var ui = runner.make_adventure_ui()
	var opts = ui.vault().relic_options(Rng.new(5), 2000, "common")
	check(not opts.is_empty() and not opts.any(func(id): return Grudges.is_trophy(db, id)), "the Weekly Cache never offers a trophy")
	var run = AdventureRun.new(db)
	run.start(ADV, VEYRA, 3)
	var pool = run._pool("relic", "")
	check(not pool.is_empty() and not all.any(func(id): return pool.has(id)), "runs never offer one")
	completed = true

func test_a_loss_at_an_elite_keeps_a_grudge():
	var power = _a_power()
	check(power != "", "a universal power to take")
	var run = _lost_at_elite(81, power)
	check(run.state["status"] == "lost", "the run is lost")
	var fell = run.state.get("fell_to", {})
	check(not fell.is_empty() and fell.get("type", "") == "elite" and fell.get("power", "") == power, "the elite keeps a grudge and takes the power: " + str(fell.get("power", "")))
	check(not fell["enemy"].has("nexus") and not fell["enemy"].has("loot") and (fell["enemy"].has("cards") or fell["enemy"].has("deck")), "its enemy keeps its deck, not its stop")
	var profile = {}
	var held = Grudges.record(profile, db, run.state, 100)
	check(profile["grudges"].size() == 1 and held["wins"] == 1 and held["stolen"] == [power] and held["beat"] == [VEYRA], "recorded: " + str(held.get("stolen", [])))
	check(Grudges.title(db, held).ends_with(", Bane of Veyra"), "its title: " + Grudges.title(db, held))
	# a later run with a fresh power loses to the same foe: the same grudge grows, takes a second power
	var power2 = _a_power([power])
	var again = _lost_at_elite(81, power2)
	Grudges.record(profile, db, again.state, 200)
	check(profile["grudges"].size() == 1 and held["wins"] == 2 and held["stolen"].size() == 2, "the same foe grows its grudge")
	check(Grudges.title(db, held).ends_with("Twice Victorious"), "twice: " + Grudges.title(db, held))
	held["wins"] = 5
	check(Grudges.title(db, held).ends_with("the Unbeaten"), "four or more: " + Grudges.title(db, held))
	held["wins"] = 2
	# a run that recovered (a later win) keeps no grudge; a normal battle loss keeps none
	var won = _lost_at_elite(81)
	won.state["status"] = "combat"
	won.state["combat"] = {"seed": 2, "history": []}
	won.finish_combat(0, 10)
	check(not won.state.has("fell_to"), "a win clears the loss")
	var normal = AdventureRun.new(db)
	normal.start(ADV, VEYRA, 81)
	normal.state["node"] = "a1"
	normal.state["status"] = "combat"
	normal.state["combat"] = {"seed": 1, "history": []}
	normal.state["revives"] = 0
	normal.finish_combat(1, 0)
	check(not normal.state.has("fell_to"), "a normal battle keeps no grudge")
	# at most MAX grudges: a new one pushes out the weakest older one
	for i in range(Grudges.MAX + 1):
		var fake = {"status": "lost", "champion_id": VEYRA, "fell_to": {"key": "fake%d" % i, "name": "Fake %d" % i, "type": "boss",
			"enemy": {"deck": "base:starter_veyra"}, "power": "", "tier": 1}}
		Grudges.record(profile, db, fake, 300 + i)
	check(profile["grudges"].size() == Grudges.MAX, "at most %d grudges" % Grudges.MAX)
	check(profile["grudges"].any(func(x): return x["key"] == held["key"]), "the twice-victorious one stays")
	check(profile["grudges"].any(func(x): return x["key"] == "fake%d" % Grudges.MAX), "the newest stays")
	completed = true

func test_a_grudge_comes_back_and_pays_a_trophy():
	var power = _a_power()
	var profile = {}
	var held = Grudges.record(profile, db, _lost_at_elite(81, power).state, 100)
	var run = AdventureRun.new(db)
	run.start(ADV, VEYRA, 77)
	var trophy = Grudges.trophy_for(db, held, func(_id): return false)
	check(Grudges.is_trophy(db, trophy), "a trophy to pay: " + trophy)
	held["name"] = "Old Foe"   # from another road: it takes a normal battle's place
	var stop = Grudges.place(run, held, trophy)
	check(stop != "" and run.state.get("grudge", {}).get("stop", "") == stop, "placed on the map: " + stop)
	var n = run.node(stop)
	check(n["type"] == "elite" and n["name"] == Grudges.title(db, held) and n["enemy"].get("fixed", false), "a marked elite with its title: " + str(n["name"]))
	check(not _opening(run).has(stop) and not n.get("next", []).is_empty(), "never an opening stop or the last one")
	check(n["enemy"]["powers"].has(power), "it holds the power it took")
	check(run.stop_enemy_powers(n).any(func(e): return e[0] == power and e[1] == "stolen"), "the stop preview marks it as taken from you")
	check(Grudges.brief(db, n["grudge"]).contains(db.powers[power]["name"]) and Grudges.brief(db, n["grudge"]).contains(db.relics[trophy]["name"]), "its brief names the power and the trophy")
	# its battle builds and plays
	run.state["node"] = stop
	run.state["status"] = "combat"
	run.state["combat"] = {"seed": 4, "history": []}
	var cfg = run.encounter_config()
	check(cfg["enemy"]["powers"].has(power) and cfg["name"] == n["name"], "the battle has the stolen power")
	var game = Combat.new(db, 4)
	game.setup(cfg)
	check(game.players.size() == 2, "the battle sets up")
	# a later grudge (two wins) has more Nexus at the same stop
	var held2 = held.duplicate(true)
	held2["wins"] = 3
	var run2 = AdventureRun.new(db)
	run2.start(ADV, VEYRA, 77)
	var stop2 = Grudges.place(run2, held2, trophy)
	check(int(run2.node(stop2)["enemy"]["nexus"]) > int(n["enemy"]["nexus"]), "more wins, more Nexus: %d > %d" % [int(run2.node(stop2)["enemy"]["nexus"]), int(n["enemy"]["nexus"])])
	# beat it: the trophy goes home with you and the grudge is settled
	run.finish_combat(0, 10)
	check(run.state["relics_found"].has(trophy) and run.state.get("grudge_won", {}).get("trophy", "") == trophy, "the trophy is found")
	var entry = Grudges.settle(profile, run.state, 500)
	check(profile["grudges"].is_empty() and entry.get("trophy", "") == trophy, "the grudge is gone, the log keeps it")
	check(Grudges.settled_by(profile, VEYRA) == 1, "Veyra settled one")
	completed = true

func _opening(run) -> Array:
	return preload("res://src/adventure/foes.gd").opening_stops(run.adventure(), run.adventure()["nodes"])

# On the road where it stands anyway, its own stop carries the grudge: no second copy, and a boss stays a boss.
func test_on_its_own_road_it_keeps_its_stop():
	var run = AdventureRun.new(db)
	run.start(ADV, VEYRA, 77)
	var boss = run.adventure()["nodes"].filter(func(n): return run.is_final_boss(n) and not n.has("secret"))[0]
	var before = boss.duplicate(true)
	var phase = run.boss_phase(before)
	var held = Grudges.candidate(run, boss)
	held["wins"] = 2
	held["stolen"] = [_a_power()]
	check(Grudges.place(run, held, "") == before["id"], "the final boss's own stop")
	var n = run.node(before["id"])
	check(n["type"] == "boss" and run.is_final_boss(n) and str(n["name"]).ends_with("Twice Victorious"), "still the final boss, with its title: " + str(n["name"]))
	check(run.boss_phase(n) == phase, "with the same second phase")
	check(n["enemy"]["powers"].has(held["stolen"][0]) and int(n["enemy"]["nexus"]) > int(before["enemy"]["nexus"]), "the stolen power and more Nexus")
	check(run.adventure()["nodes"].filter(func(m): return m.has("grudge")).size() == 1, "one grudge stop")
	completed = true

func test_when_a_grudge_comes_back():
	var profile = {}
	var held = Grudges.record(profile, db, _lost_at_elite(81, _a_power()).state, 100)
	var adv = db.adventures[ADV]
	check(Grudges.fits(held, adv), "it fits a road of its own tier")
	held["tier"] = 9
	check(not Grudges.fits(held, adv) and Grudges.pick(profile, db, adv).is_empty(), "a Nightmare's grudge never walks into a 1-star road")
	held["tier"] = 1
	# half the time, surely after SURE_AFTER runs without it
	var came = 0
	for seed_value in range(1, 41):
		held["waited"] = 0
		var run = AdventureRun.new(db)
		run.start(ADV, VEYRA, seed_value)
		if Grudges.at_start(profile, run, func(_id): return false) != "":
			came += 1
			check(held["waited"] == 0, "it waited no more")
		else:
			check(held["waited"] == 1, "one more run without it")
	check(came > 8 and came < 32, "about half the runs: %d of 40" % came)
	held["waited"] = Grudges.SURE_AFTER
	for seed_value in range(1, 6):
		var run = AdventureRun.new(db)
		run.start(ADV, VEYRA, seed_value)
		check(Grudges.at_start(profile, run, func(_id): return false) != "", "surely after waiting %d runs" % Grudges.SURE_AFTER)
		held["waited"] = Grudges.SURE_AFTER
	# a grudge whose deck no longer loads stays away
	var bad = held.duplicate(true)
	bad["enemy"] = {"deck": "nowhere:deck"}
	check(not Grudges.playable(db, bad), "a deck that no longer loads")
	completed = true

func test_lines_remember_you():
	var power = _a_power()
	var profile = {}
	var held = Grudges.record(profile, db, _lost_at_elite(81, power).state, 100)
	for moment in ["intro", "phase", "defeat", "win"]:
		for salt in range(6):
			var line = Grudges.line(db, held, moment, VEYRA, salt)
			check(line != "" and not line.contains("{"), "%s line: %s" % [moment, line])
	var said_power = false
	for salt in range(20):
		said_power = said_power or Grudges.line(db, held, "intro", VEYRA, salt).contains(db.powers[power]["name"])
	check(said_power, "it brings up the power it took")
	completed = true

func test_main_places_and_records_grudges():
	var ui = runner.make_adventure_ui()
	var keep_settings = ui.profile["settings"].duplicate(true)
	ui.profile["settings"]["grudge_foes"] = true
	ui.profile["grudges"] = []
	if ui.saves.load_run(ui.PROFILE) != null:
		ui.saves.delete_run(ui.PROFILE)
	check(SettingsModel.DEFAULTS["grudge_foes"] == true and SettingsModel.TAB_KEYS["gameplay"].has("grudge_foes"), "a gameplay setting, on by default")
	# tests and tools get none unless they ask
	ui.start_adventure(ADV, VEYRA, 81)
	ui.run.state["fell_to"] = _lost_at_elite(81, _a_power()).state["fell_to"]
	ui.run.state["status"] = "lost"
	ui._apply_run_result()
	check(ui.profile["grudges"].is_empty(), "no grudge outside the real game")
	ui.saves.delete_run(ui.PROFILE)
	ui.run = null
	# the real game records the foe that ended the run...
	ui.grudges_live = true
	ui.start_adventure(ADV, VEYRA, 81)
	ui.run.state["fell_to"] = _lost_at_elite(81, _a_power()).state["fell_to"]
	ui.run.state["status"] = "lost"
	ui._apply_run_result()
	check(ui.profile["grudges"].size() == 1, "the grudge is kept")
	var lines = ui.adventure_ui.result_lines(ui.run.state["result"], ui.run.state, false)
	check(lines.any(func(l): return l[0] == "GRUDGE" and str(l[1]).contains("Bane of Veyra")), "the end page says who holds a grudge")
	ui.saves.delete_run(ui.PROFILE)
	ui.run = null
	# ...and it comes back on the map, marked, in a later run
	ui.profile["grudges"][0]["waited"] = Grudges.SURE_AFTER
	ui.start_adventure(ADV, VEYRA, 91)
	var stop = str(ui.run.state.get("grudge", {}).get("stop", ""))
	check(stop != "", "it came back")
	ui.adventure_ui.show_map()
	var b = ui.screen_root.find_children("Stop_" + stop.validate_node_name(), "", true, false)[-1]   # the page just drawn (freed ones linger outside the tree)
	check(b != null and b.grudge, "its map stop carries the grudge mark")
	ui.adventure_ui.open_stop_preview(stop)
	var brief = ui.screen_root.find_child("StopGrudge", true, false)
	check(brief != null and brief.text.begins_with("Grudge:"), "the stop preview says so")
	ui.adventure_ui.close_stop_preview()
	# a new player's first adventures stay free of it
	ui.run.state["intro_wins"] = 0
	check(Grudges.at_start(ui.profile, ui.run, func(_id): return false) == "", "not before a new player's second win")
	# the setting turns it off
	ui.saves.delete_run(ui.PROFILE)
	ui.run = null
	ui.profile["grudges"][0]["waited"] = Grudges.SURE_AFTER
	ui.profile["settings"]["grudge_foes"] = false
	ui.start_adventure(ADV, VEYRA, 92)
	check(not ui.run.state.has("grudge"), "the off switch")
	ui.saves.delete_run(ui.PROFILE)
	ui.run = null
	ui.profile.erase("grudges")
	ui.profile["settings"] = keep_settings
	ui.saves.save(ui.PROFILE, ui.profile)
	completed = true
