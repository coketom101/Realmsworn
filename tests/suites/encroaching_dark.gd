extends "res://tests/suite.gd"
# The Encroaching Dark (src/progression/encroaching_dark.gd, src/ui/dark_ui.gd): it wakes, spreads, deepens, is turned
# away, freed and broken; its curses, pay and perks reach the runs; the world map and the end of a run show it.
const Dark = preload("res://src/progression/encroaching_dark.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")

func _named(n, node_name) -> Variant:
	return n.find_child(node_name, true, false)

func _open() -> Dictionary:
	return Dark.open_places(db, func(_a): return "")

func _profile(won = 5) -> Dictionary:
	return {"adventures": {"won": won, "completed": {}, "started": 0}}

func _road(place, nightmare = false) -> String:
	for a in _open()[place]:
		if bool(db.adventures[a].get("nightmare", false)) == nightmare:
			return a
	return ""

func _ended(aid, status, dark_of = {}) -> Dictionary:
	var s = {"adventure": aid, "status": status}
	if not dark_of.is_empty():
		s["dark"] = dark_of
	return s

func test_dark_data_is_whole():
	var known = Dark.data()["places"]
	for p in Dark.all_places():
		check(known.has(p["id"]), "%s has a perk and a story" % p["id"])
		var row = known.get(p["id"], {})
		check(db.powers.has(row.get("perk", "")), "%s: its perk exists" % p["id"])
		check(db.powers.get(row.get("perk", ""), {}).get("dawn", false), "%s: marked as a perk" % p["id"])
		check(Dark.story(p["id"], "fell") != "" and Dark.story(p["id"], "freed") != "", "%s: both story lines" % p["id"])
		check(preload("res://src/content/art_folder.gd").find("dark", p["id"]) != "", "%s: its dark painting" % p["id"])
		var two = db.ability_source(Dark.perk_id(p["id"], 2))
		var one = db.ability_source(Dark.perk_id(p["id"], 1))
		check(two != null and str(two["name"]).ends_with(" II"), "%s: its perk has a second rank" % p["id"])
		check(two["text"] != one["text"] and not str(two["text"]).contains("grow"), "%s: a stronger one, in its own words: %s" % [p["id"], two["text"]])
	for c in Dark.data()["curses"]:
		check(db.powers.has(c) and db.powers[c].get("dark_curse", false) and int(db.powers[c].get("weight", 1)) == 0, "%s: a curse that is never offered" % c)
	completed = true

func test_dark_wakes_spreads_and_deepens():
	var p = _profile(4)
	check(not Dark.wake(db, p, _open(), 7), "too early: it sleeps")
	check(not p.has("dark"), "nothing is written before it wakes")
	p["adventures"]["won"] = 5
	check(Dark.wake(db, p, _open(), 7), "five wins: it wakes")
	check(Dark.held(p).size() == Dark.num("wake_places"), "it takes its first places")
	check(Dark.threatened(p) != "", "and reaches for the next")
	check(not Dark.wake(db, p, _open(), 7), "it wakes once")
	for h in Dark.held(p):
		check(not Dark.data()["protected"].has(h), "%s is not one of the first roads" % h)
	var next = Dark.threatened(p)
	var other = _road("iron_dominion")
	var out = {}
	for i in range(Dark.num("spread_every")):
		check(Dark.held(p).size() == Dark.num("wake_places"), "not yet (%d)" % i)
		out = Dark.after_run(db, p, _ended(other, "lost" if i % 2 == 0 else "won"), _open())
	check(out["fell"] == next and Dark.is_held(p, next), "the place it reached for falls")
	check(Dark.runs_left(p) == Dark.num("spread_every"), "the count starts again")
	var first = Dark.held(p)[0]
	check(Dark.level_of(p, first) == 0, "Dusk at first")
	for i in range(60):
		Dark.after_run(db, p, _ended(other, "lost"), _open())
	check(Dark.level_of(p, first) == 2, "Midnight in the end")
	check(Dark.curses_at(db, p, first).size() == 2, "with two curses")
	check(Dark.held(p).size() == Dark.num("max_held"), "it never holds more than its most")
	check(Dark.threatened(p) == "", "then it reaches for nothing")
	check(p["dark"]["news"].size() <= Dark.NEWS_MAX, "the news list stays short")
	check(JSON.parse_string(JSON.stringify(p["dark"])) != null, "plain JSON")
	completed = true

func test_dark_same_seed_same_dark():
	var a = _profile()
	var b = _profile()
	for p in [a, b]:
		Dark.wake(db, p, _open(), 99)
		for i in range(9):
			Dark.after_run(db, p, _ended(_road("iron_dominion"), "lost"), _open())
	check(JSON.stringify(a["dark"]) == JSON.stringify(b["dark"]), "the same seed, the same Dark")
	completed = true

func test_dark_place_is_freed_by_wins():
	var p = _profile()
	Dark.wake(db, p, _open(), 3)
	var place = Dark.held(p)[0]
	var terms = Dark.terms(db, p, place)
	var aid = _open()[place].filter(func(a): return not db.adventures[a].get("nightmare", false))
	if aid.is_empty():
		aid = _open()[place]
	var before = Dark.runs_left(p)
	var lost = Dark.after_run(db, p, _ended(aid[0], "lost", terms), _open())
	check(lost["place"] == place and lost["wins"] == 0, "a loss frees nothing")
	check(Dark.runs_left(p) == before - 1, "and the Dark comes nearer")
	p["dark"]["held"][place]["wins"] = 1
	var step = Dark.runs_left(p)
	var won = Dark.after_run(db, p, _ended(aid[0], "won", terms), _open())
	check(won["wins"] >= 2 and Dark.runs_left(p) == step, "a win there counts and holds it back")
	p["dark"]["held"][place]["wins"] = 2 if Dark.is_held(p, place) else 0
	won = Dark.after_run(db, p, _ended(aid[0], "won", terms), _open())
	check(won["freed"] and not Dark.is_held(p, place), "three wins free it")
	check(won["rank"] == 1 and won["perk"] == Dark.perk_id(place, 1), "with its perk")
	check(int(won["reward"].get("gemstones", 0)) > 0, "and a gift")
	check(Dark.safe_left(p, place) == Dark.num("safe_runs"), "it is safe for a while")
	check(not Dark.candidates(p["dark"], _open()).has(place), "the Dark can't take it back yet")
	p["dark"]["runs"] += Dark.num("safe_runs")
	check(Dark.candidates(p["dark"], _open()).has(place) or Dark.is_held(p, place), "later it can")
	check(Dark.release(p["dark"], place)["rank"] == 2, "a second time makes the perk stronger")
	check(Dark.release(p["dark"], place)["rank"] == Dark.num("max_rank"), "up to its last rank")
	completed = true

func test_dark_is_turned_away():
	var p = _profile()
	Dark.wake(db, p, _open(), 5)
	var next = Dark.threatened(p)
	var out = Dark.after_run(db, p, _ended(_open()[next][0], "won"), _open())
	check(out["turned"] and not Dark.is_held(p, next), "a win at the place it reaches for turns it away")
	check(Dark.threatened(p) != next, "it reaches somewhere else")
	check(not Dark.candidates(p["dark"], _open()).has(next), "and leaves that place alone for a while")
	completed = true

func test_dark_heart_ends_a_chapter():
	var p = _profile()
	Dark.wake(db, p, _open(), 11)
	check(Dark.why_no_heart(p) != "", "the road to the Heart is shut")
	for i in range(Dark.num("heart_after")):
		var held = Dark.held(p)
		if held.is_empty():
			held = [Dark.candidates(p["dark"], _open())[0]]
		Dark.release(p["dark"], held[0])
	check(Dark.why_no_heart(p) == "", "freed places open it")
	var modes = preload("res://src/adventure/modes.gd").new(db, p)
	var mid = str(Dark.data()["mode"])
	check(modes.why_locked(mid, {"year": 2026, "month": 12, "day": 22, "hour": 1}) == "", "the mode opens with it")
	var adv = modes.build(mid, {"year": 2026, "month": 12, "day": 22}, 4)["adventure"]
	var bosses = adv["nodes"].filter(func(n): return n["type"] == "boss")
	check(bosses.any(func(n): return n["name"] == "The Unlit King" and n.get("next", []).is_empty()), "the Unlit King waits at its end")
	check(bosses.size() >= 3 and bosses.any(func(n): return str(n["name"]).ends_with(", Hollowed")), "lost bosses of freed lands stand before it")
	var run = AdventureRun.new(db)
	run.start(adv, "base:champ_veyra", 4, {}, [], "dark_heart", {})
	check(run.available_nodes().size() > 0, "it can be walked")
	Dark._fall(db, p["dark"], "frostmere")
	var out = Dark.after_run(db, p, {"status": "won", "mode_id": mid}, _open())
	check(out.get("heart", false) and out["places"].has("frostmere"), "breaking the Heart frees what it held")
	check(Dark.held(p).is_empty() and not Dark.awake(p), "the Dark sleeps")
	check(p["dark"]["freed"].has("frostmere"), "with their perks")
	for i in range(Dark.num("rest_runs") - 1):
		check(not Dark.after_run(db, p, _ended(_road("iron_dominion"), "won"), _open()).get("woke", false), "it rests")
	check(Dark.after_run(db, p, _ended(_road("iron_dominion"), "won"), _open()).get("woke", false), "then it wakes again")
	check(int(p["dark"]["chapter"]) == 2 and Dark.chapter_nexus(p) > 0, "a chapter later and a little stronger")
	completed = true

func test_dark_road_curses_and_pays():
	var aid = _road("frostmere")
	var p = _profile()
	Dark.wake(db, p, _open(), 7)
	p["dark"]["held"] = {}
	Dark._fall(db, p["dark"], "frostmere")
	var plain = AdventureRun.new(db)
	plain.start(aid, "base:champ_veyra", 3)
	var run = AdventureRun.new(db)
	run.start(aid, "base:champ_veyra", 3)
	check(not Dark.at_start(db, p, run).is_empty(), "the road knows it is dark")
	check(run.season_powers("enemy_powers") == run.state["dark"]["curses"], "every enemy has the curse")
	check(run.run_rule("reward_options") == plain.run_rule("reward_options") + 1, "one more choice in every reward")
	check(run.run_rule("gold_percent") > plain.run_rule("gold_percent"), "more gold")
	var saved = AdventureRun.new(db)
	saved.state = JSON.parse_string(JSON.stringify(run.state))
	check(saved.season_powers("enemy_powers").size() == 1, "it survives a save")
	for k in ["nexus", "nexus_boosted"]:   # a Midnight's, so a small Nexus shows it too
		run.state["dark"][k] = Dark.level_info(2)[k]
	for r in [plain, run]:
		var stop = r.adventure()["nodes"].filter(func(n): return n["type"] == "encounter")[0]
		r.state["node"] = stop["id"]
		r.state["status"] = "combat"
	var a = plain.encounter_config()
	var b = run.encounter_config()
	check(int(b["enemy"]["nexus"]) > int(a["enemy"]["nexus"]), "tougher Nexus (%s, %s)" % [a["enemy"]["nexus"], b["enemy"]["nexus"]])
	check(b["enemy"]["powers"].has(run.state["dark"]["curses"][0]) and not a["enemy"]["powers"].has(run.state["dark"]["curses"][0]), "the curse is in the battle")
	check(JSON.stringify(b["player"]) == JSON.stringify(a["player"]), "your own side is untouched")
	var other = AdventureRun.new(db)
	other.start(_road("iron_dominion"), "base:champ_veyra", 3)
	check(Dark.at_start(db, p, other).is_empty() and not other.state.has("dark"), "other roads stay as they were")
	completed = true

func test_dawn_perks_ride_along():
	var p = _profile()
	Dark.wake(db, p, _open(), 7)
	Dark.release(p["dark"], "crimson_reach")
	var region = str(db.champions["base:champ_veyra"].get("region", ""))
	var mine = Dark.all_places().filter(func(x): return x.get("regions", []).has(region))[0]["id"]
	Dark.release(p["dark"], mine)
	var perks = Dark.perks_of(db, p, ["base:champ_veyra"])
	check(perks.has(Dark.perk_id(mine, p["dark"]["freed"][mine]["rank"])), "a champion of that land keeps its perk")
	var far = db.champions.keys().filter(func(c): return not Dark.perk_fits(mine, str(db.champions[c].get("region", ""))))[0]
	check(not Dark.perks_of(db, p, [far]).has(Dark.perk_id(mine, 1)), "a champion of another land does not")
	for c in db.champions:
		check(Dark.all_places().any(func(x): return Dark.perk_fits(x["id"], str(db.champions[c].get("region", "")))), "%s can earn a perk" % c)
	var run = AdventureRun.new(db)
	run.start(_road("iron_dominion"), "base:champ_veyra", 3)
	run.state["perks"] = {"card_options": 1}   # what bonus stars give a run has a place of its own
	run.state["lasting"] = perks
	check(run.perk("card_options") == 1, "bonus stars still work beside it")
	check(run.season_powers().has(perks[0]), "the perk works in the run")
	check(not run.state["powers"].has(perks[0]), "without being a held power")
	completed = true

func test_every_dark_power_plays():
	for id in Dark.data()["curses"] + Dark.all_places().map(func(x): return Dark.perk_id(x["id"], 2)) + ["base:dark_king", "base:phase_unlit_king"]:
		var perk = id.contains("dawn_")
		var cfg = db.encounters["base:enc_pit"].duplicate(true)
		var side = "player" if perk else "enemy"
		cfg[side]["powers"] = cfg[side].get("powers", []) + [id]
		var g = Combat.new(db, 3)
		g.setup(cfg)
		var bots = [AIPlayer.new("midrange", "easy"), AIPlayer.new("aggressive", "easy")]
		var steps = 0
		while g.phase != "over" and g.error == "" and steps < 2000:
			steps += 1
			var pl = g.priority
			if g.phase == "mulligan":
				pl = 0 if not g.players[0]["mulligan_done"] else 1
			if not g.apply(bots[pl].choose(g, pl)):
				break
		check(g.error == "" and g.phase == "over", "a battle with %s plays out: %s" % [id, g.error])
	completed = true

func test_dark_world_map_and_end_of_run():
	var ui = make_ui(3)
	ui.dark_live = true
	ui.profile.erase("dark")
	ui.profile["adventures"]["won"] = 30
	ui.saves.delete_run(ui.PROFILE)
	ui.menus.world_map().open("base:champ_veyra")
	check(Dark.awake(ui.profile), "the Dark wakes when the map opens")
	check(_named(ui.screen_root, "DarkBanner") != null and _named(ui.screen_root, "DarkVeil") != null, "the banner and the smoke are there")
	check(_named(ui.screen_root, "DarkStory") != null, "its waking is told")
	check(_named(ui.screen_root, "StoryText").text != "", "in words")
	_named(ui.screen_root, "StoryContinue").pressed.emit()
	ui.menus.world_map().open_place("~dark")
	check(_named(ui.screen_root, "HeartBox") != null, "the overview shows the road to the Heart")
	check(ui.in_the_dark(), "the music goes low there")
	var place = Dark.held(ui.profile)[0]
	check(_named(ui.screen_root, "DarkPlace_" + place) != null, "and every held place")
	_named(ui.screen_root, "DarkPlace_" + place).pressed.emit()
	check(ui.menus.world_map().place_id == place and _named(ui.screen_root, "DarkBlock") != null, "a held place explains itself")
	var aid = ui.menus.world_map().adventure
	ui.start_adventure(aid, "base:champ_veyra", 3)
	check(ui.run != null and ui.run.state.has("dark"), "an adventure there is a dark one")
	check(ui.run_painting() == Dark.painting(ui.run.state) and ui.run_painting() != "", "behind its dark painting")
	check(_named(ui.screen_root, "DarkChip") != null, "with its curse on the map")
	ui.profile["dark"]["held"][place]["wins"] = 2
	var gems = ui.progression.currency("gemstones")
	ui.run.state["status"] = "won"
	ui._apply_run_result()
	var d = ui.run.state["result"].get("dark", {})
	check(d.get("freed", false), "the third win frees it")
	check(ui.progression.currency("gemstones") >= gems + 60, "and pays its gift")
	check(ui.dark_ui().result_lines(d).any(func(l): return l[0] == "DAWN"), "the end of the run says so")
	var told = ui.run.state.get("story", []).filter(func(m): return m["k"] == "dawn")
	check(told.size() == 1 and ui.dark_ui().RunStory.picture(ui.db, told[0]["pic"]) != "", "and the run's story has a painted scene for it")
	ui.end_run()
	ui.menus.world_map().open("base:champ_veyra")
	check(ui.dark_ui().pin_state(place).has("dawn"), "the map shows it free")
	ui.dark_live = false
	ui.menus.world_map().open("base:champ_veyra")
	check(_named(ui.menus.world_map().view, "DarkVeil") == null, "off: no sign of it")
	completed = true

func test_dark_is_off_for_tests_and_sandbox():
	var ui = make_ui(3)
	ui.profile["adventures"]["won"] = 30
	ui.profile.erase("dark")
	ui.saves.delete_run(ui.PROFILE)
	ui.menus.world_map().open("base:champ_veyra")
	check(not ui.profile.has("dark"), "off outside the real game")
	ui.dark_live = true
	ui.profile["sandbox"] = true
	check(not ui.dark_on(), "never on the testing profile")
	completed = true
