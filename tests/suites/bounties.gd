extends "res://tests/suite.gd"
# Monster bounties (src/progression/bounties.gd): the board, clues, tracks in runs, the hunt's road and fights, what is
# left after it, and the pages (src/ui/bounty_board.gd, bounty_ui.gd).
const Bounties = preload("res://src/progression/bounties.gd")
const RunStory = preload("res://src/progression/run_story.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const Modes = preload("res://src/adventure/modes.gd")
const Grudges = preload("res://src/adventure/grudges.gd")

func hunter_profile(seed_value = 11):
	return {"adventures": {"won": 5}, "bounties": {"seed": seed_value}}

# A run on the hunt for `id` with `tool_id` ("weak" = the right one, "wrong" = a wrong one).
func hunt_run(profile, id, tool_id, seed_value = 5):
	Bounties.book(profile)["board"] = [id]
	Bounties.case_of(profile, id)["clues"] = 2
	var weak = Bounties.weakness(profile, id)
	if tool_id == "weak":
		tool_id = weak
	elif tool_id == "wrong":
		tool_id = Bounties.tools_left(profile, id).filter(func(t): return t != weak)[0]
	check(Bounties.prepare(profile, id, tool_id) == "", "ready to set out")
	var built = Modes.new(db, profile).build(Bounties.mode_id(), {"year": 2026, "month": 12, "day": 22, "weekday": 2, "hour": 10, "minute": 0, "second": 0}, seed_value)
	var run = AdventureRun.new(db)
	run.start(built["adventure"], db.champions.keys()[0], built["seed"], {}, [], "hunt", built["opts"])
	return run

func boss_stops(run):
	return run.adventure()["nodes"].filter(func(n): return n["type"] == "boss")

func fight(run, stop):
	run.state["node"] = stop["id"]
	run.state["status"] = "combat"
	run.state["combat"] = {}
	return run.encounter_config()

func test_the_board():
	var p = hunter_profile()
	var board = Bounties.board(p)
	check(board.size() == 3 and Bounties.board(p) == board, "three posters that stay: %s" % str(board))
	check(board.all(func(id): return int(Bounties.monster(id)["danger"]) <= Bounties.EASY_DANGER), "the first ones are not the worst")
	check(Bounties.tracking(p) == board[0], "the first is tracked")
	check(Bounties.track(p, board[2]) and Bounties.tracking(p) == board[2], "you choose which")
	check(not Bounties.track(p, "nobody"), "only from the board")
	check(Bounties.wins_missing({"adventures": {"won": 0}}) == 4 and Bounties.wins_missing(p) == 0, "a new player wins four adventures first")
	completed = true

func test_clues_leave_one_tool():
	for seed_value in range(1, 40):
		var p = hunter_profile(seed_value)
		for m in Bounties.data()["monsters"]:
			var left = [6, 4, 3, 2, 1]
			var shown = []
			for n in range(5):
				Bounties.case_of(p, m["id"])["clues"] = n
				var tools = Bounties.tools_left(p, m["id"])
				if tools.size() != left[n] or not tools.has(Bounties.weakness(p, m["id"])):
					check(false, "%s with %d clues leaves %s" % [m["id"], n, str(tools)])
				if n > 0:
					var c = Bounties.clue(p, m["id"], n)
					shown.append(c["power"])
					if c["lines"].size() != c["rules_out"].size() + (1 if n == 4 else 0) or (c["found"] != "") != (n == 4):
						check(false, "clue %d of %s reads wrong" % [n, m["id"]])
			if shown != Bounties.powers_known(p, m["id"]):
				check(false, "clues show its powers")
	var weak = {}
	for seed_value in range(1, 200):
		weak[Bounties.weakness(hunter_profile(seed_value), "redmaw")] = true
	check(weak.size() == 6, "any tool can be the one")
	completed = true

func test_tracks_in_a_run():
	var p = hunter_profile()
	var id = Bounties.tracking(p)
	var run = AdventureRun.new(db)
	run.start("base:adv_ashen_road", db.champions.keys()[0], 77)
	var stops = Bounties.mark(p, run)
	check(stops.size() >= 2 and Bounties.mark(p, run) == stops, "the same stops for the same seed: %s" % str(stops))
	var columns = {}
	for s in stops:
		var n = run.node(s)
		columns[n["x"]] = true
		check(n["type"] != "boss" and not n["next"].is_empty() and not n.has("secret") and not run.adventure()["start"]["nodes"].has(s), "a stop on the way: %s" % s)
	check(columns.size() == stops.size(), "never two side by side")
	check(Bounties.tracks_at(run.state, stops[0]) == id and Bounties.tracks_at(run.state, "nowhere") == "", "the stop knows")
	run.state["node"] = stops[0]
	run._finish_node()
	check(Bounties.tracks_at(run.state, stops[0]) == "" and Bounties.clues(p, id) == 0, "read, not banked yet")
	check(Bounties.bank(p, run.state) and Bounties.clues(p, id) == 1 and not Bounties.bank(p, run.state), "banked once")
	var news = Bounties.news(p)
	check(news["monster"] == id and news["clue"]["n"] == 1 and news["clue"]["rules_out"].size() == 2, "news to show")
	Bounties.saw_news(p, id)
	check(Bounties.news(p).is_empty(), "shown once")
	Bounties.case_of(p, id)["clues"] = 4
	check(Bounties.mark(p, run).is_empty() and not run.state.has("tracks"), "nothing left to learn, no tracks")
	completed = true

func test_home_ground_has_more_tracks():
	var p = hunter_profile()
	Bounties.book(p)["board"] = ["redmaw", "old_grist", "rimeantler"]
	Bounties.track(p, "rimeantler")
	var run = AdventureRun.new(db)
	run.start("base:adv_frostmere", db.champions.keys()[0], 3)
	check(run.adventure()["region"] == "Frostmere" and Bounties.mark(p, run).size() == 3, "three in its own land")
	Bounties.track(p, "redmaw")
	check(Bounties.mark(p, run).size() == 2, "two anywhere else")
	completed = true

func test_no_tracks_where_they_do_not_belong():
	var p = hunter_profile()
	var run = hunt_run(p, "redmaw", "weak")
	check(Bounties.mark(p, run).is_empty(), "not on a hunt")
	p["adventures"]["won"] = 0
	run = AdventureRun.new(db)
	run.start("base:adv_ashen_road", db.champions.keys()[0], 77)
	check(Bounties.mark(p, run).is_empty(), "not for a new player")
	completed = true

func test_setting_out():
	var p = hunter_profile()
	var id = Bounties.tracking(p)
	check(Bounties.prepare(p, id, "flame").begins_with("Find 2 more clues"), "two clues first")
	check(Modes.new(db, p).why_locked(Bounties.mode_id(), {}) != "", "and the mode says so")
	Bounties.case_of(p, id)["clues"] = 2
	check(Bounties.early_percent(p, id) == 50, "half as much again for going early")
	var early = Bounties.pay(p, id)["gemstones"]
	var out = Bounties.ruled_out(p, id)[0]
	check(Bounties.prepare(p, id, out) != "", "not with a tool you know is wrong")
	check(Bounties.prepare(p, id, Bounties.tools_left(p, id)[0]) == "", "with any other")
	Bounties.case_of(p, id)["clues"] = 4
	check(Bounties.pay(p, id)["gemstones"] < early, "sure hunts pay less")
	check(not Modes.new(db, p).order().has(Bounties.mode_id()), "it is not in the list of modes")
	completed = true

func test_every_hunt_can_be_built():
	for m in Bounties.data()["monsters"]:
		var p = hunter_profile()
		var run = hunt_run(p, m["id"], "weak")
		var stops = boss_stops(run)
		check(stops.size() == 2 and stops[0]["name"] == m["name"] and stops[1]["name"] == m["name"], "%s is met twice" % m["name"])
		check(not stops[0]["lair"] and stops[1]["lair"] and stops[1]["next"].is_empty(), "and its lair is the end")
		check(db.foes.has(m["foe"]) and stops[1]["enemy"].has("cards"), "%s leads %s" % [m["id"], m["foe"]])
		check(db.relics.has(m["trophy"]) and not Grudges.trophies(db).has(m["trophy"]), "%s has a trophy no grudge pays" % m["id"])
		check(run.adventure()["region"] == m["regions"][0] and int(run.adventure()["difficulty"]) == int(m["danger"]), "at home")
		for pw in Bounties.powers_of(m):
			check(db.powers.has(pw), "%s exists" % pw)
		run.set_day_night(true)
		check(not run.state.has("night"), "%s: no night on a hunt" % m["id"])
		check(run.adventure().get("monsters") == false, "%s: no wild monster on a hunt" % m["id"])
	completed = true

func test_the_right_tool():
	var p = hunter_profile()
	var run = hunt_run(p, "kilnback", "weak")
	var m = Bounties.monster("kilnback")
	var stops = boss_stops(run)
	check(run.stop_enemy_powers(stops[0]).has([m["hide"], "hide"]), "the preview shows its hide")
	var cfg = fight(run, stops[0])
	check(not cfg["enemy"]["powers"].has(m["hide"]) and cfg["bounty"]["right"], "the hide is no use")
	var t = Bounties.tool(run.state["bounty_hunt"]["tool"])
	check(cfg["player"]["powers"].has(t["kit"]) and not cfg["player"]["powers"].has(t["kit_dud"]), "you brought the tool")
	run.finish_combat(0, 20)
	check(run.state["bounty_hunt"]["proven"] and not run.state["bounty_hunt"]["pick"], "now you know")
	check(not run.stop_enemy_powers(stops[1]).any(func(e): return e[0] == m["hide"]), "and so does the lair's preview")
	cfg = fight(run, stops[1])
	check(cfg["enemy"]["powers"].has(m["rage"]) and not cfg["enemy"]["powers"].has(m["hide"]), "it has a second phase in its lair")
	run.finish_combat(0, 20)
	check(run.state["bounty_hunt"]["slain"] and run.state["relics_found"].has(m["trophy"]), "slain, with its trophy")
	var out = Bounties.settle(p, run.state, 100)
	check(out["slain"] and out["right"] and out["times"] == 1, "the end page knows")
	check(Bounties.times_slain(p, "kilnback") == 1 and not Bounties.board(p).has("kilnback") and Bounties.board(p).size() == 3, "a new poster takes its place")
	check(Bounties.clues(p, "kilnback") == 0 and p["bounties"]["log"].size() == 1, "its case is closed")
	completed = true

func test_a_wrong_tool():
	var p = hunter_profile()
	var run = hunt_run(p, "old_grist", "wrong")
	var m = Bounties.monster("old_grist")
	var stops = boss_stops(run)
	var first = run.state.get("bounty_hunt", Bounties.hunt(run))["tool"]
	var cfg = fight(run, stops[0])
	check(cfg["enemy"]["powers"].has(m["hide"]) and not cfg["bounty"]["right"], "its hide holds")
	check(cfg["player"]["powers"].has(Bounties.tool(first)["kit_dud"]), "your cards come all the same")
	check(not Bounties.choose_tool(run, run.state["bounty_hunt"]["weak"]), "no changing before you have met it")
	run.finish_combat(0, 20)
	check(run.state["bounty_hunt"]["pick"] and run.state["bounty_hunt"]["crossed"] == [first], "crossed out")
	check(Bounties.bank(p, run.state) and Bounties.ruled_out(p, "old_grist").has(first), "for good, even if you give up now")
	check(not Bounties.choose_tool(run, first) and Bounties.choose_tool(run, run.state["bounty_hunt"]["weak"]), "another one for the lair")
	cfg = fight(run, stops[1])
	check(not cfg["enemy"]["powers"].has(m["hide"]), "and it works")
	run.finish_combat(1, 0)
	check(run.state["status"] == "lost" and not run.state.has("fell_to"), "lost, and no grudge")
	var out = Bounties.settle(p, run.state)
	check(not out["slain"] and Bounties.clues(p, "old_grist") == 2 and Bounties.board(p).has("old_grist"), "every clue stays")
	check(Bounties.case_of(p, "old_grist")["fails"] == 1, "counted")
	completed = true

func test_it_comes_back_stronger():
	var p = hunter_profile()
	var before = boss_stops(hunt_run(p, "redmaw", "weak"))[1]["enemy"]["nexus"]
	var paid = Bounties.pay(p, "redmaw")["stardust"]
	Bounties.book(p)["slain"]["redmaw"] = 2
	var after = boss_stops(hunt_run(p, "redmaw", "weak"))[1]["enemy"]["nexus"]
	check(after > before * 1.35 and Bounties.pay(p, "redmaw")["stardust"] > paid * 1.4, "more Nexus and more pay: %d to %d" % [before, after])
	check(Bounties.powers_known(p, "redmaw").size() == 4, "you remember its powers")
	completed = true

func test_tools_in_a_battle():
	for t in Bounties.tools():
		for right in [true, false]:
			var gm = Combat.new(db, 7)
			var filler = []
			for i in range(30):
				filler.append("base:recruit")
			gm.setup({"rules": Combat.RULES, "player": {"cards": filler, "powers": [t["kit" if right else "kit_dud"]]}, "enemy": {"cards": filler, "nexus": 60,
				"guard": {"pips": 6}}})
			for p in range(2):
				gm.apply({"type": "mulligan", "player": p, "indices": []})
			var card = t["card" if right else "card_dud"]
			check(not gm.players[0]["hand"].has(card), "not in Round 1")
			for i in range(20):
				if gm.round_num >= 2:
					break
				gm.apply({"type": "pass", "player": gm.priority})
			check(gm.players[0]["hand"].has(card), "%s in Round 2" % card)
			gm.priority = 0
			var before = gm.players[1]["nexus"]
			check(gm.apply({"type": "play", "player": 0, "index": gm.players[0]["hand"].find(card)}), "%s can be thrown" % card)
			check((gm.players[1]["nexus"] <= before - 5) == right, "%s wounds the beast only when it is the one: %d to %d" % [card, before, gm.players[1]["nexus"]])
	completed = true

# ---------- on the screen ----------
# The control of the page that is up now (outside the scene tree the pages before it wait to be freed).
func button(ui, name) -> Variant:
	for n in ui.screen_root.find_children(name, "", true, false):
		var at = n
		while at != ui.screen_root and not at.is_queued_for_deletion():
			at = at.get_parent()
		if at == ui.screen_root:
			return n
	return null

func hunter_ui(won = 5):
	var ui = make_ui(3)
	ui.bounties_live = true
	ui.saves.delete_run(ui.PROFILE)
	ui.run = null
	ui.profile["adventures"]["won"] = won
	ui.profile["unlock_ladder"] = "on"
	ui.profile["intro"] = {}   # features open by wins here (make_ui opens them all)
	ui.profile["bounties"] = {"seed": 11, "board": ["redmaw", "rimeantler", "fogspinner"], "tracking": "redmaw"}
	return ui

func test_the_board_page():
	var ui = hunter_ui(0)
	ui.menus.show_bounties()
	check(button(ui, "BountyGate") != null and button(ui, "Posters") == null, "a new player's board is still empty")
	ui.profile["adventures"]["won"] = 5
	ui.menus.show_bounties()
	check(button(ui, "Section_bounties") != null, "a section of the Quests hub")
	check(button(ui, "Poster_redmaw").on and not button(ui, "Poster_rimeantler").on, "one is tracked")
	var go = button(ui, "BountySetOut")
	check(go.disabled and "2 MORE CLUES" in go.text, "clues first: %s" % go.text)
	check(button(ui, "Tool_flame").disabled, "no tool to choose yet")
	Bounties.case_of(ui.profile, "redmaw")["clues"] = 2
	ui.menus.show_bounties()
	check(button(ui, "BountySetOut").text == "CHOOSE A TOOL", "then a tool")
	var left = Bounties.tools_left(ui.profile, "redmaw")
	for t in Bounties.tool_ids():
		check(button(ui, "Tool_" + t).out != left.has(t), "%s is crossed out when a clue ruled it out" % t)
	ui.menus.bounty_board._on_tool(left[1])
	check(button(ui, "Tool_" + left[1]).chosen and not button(ui, "BountySetOut").disabled, "ready")
	button(ui, "Poster_rimeantler").pressed.emit()
	check(Bounties.tracking(ui.profile) == "rimeantler" and button(ui, "Poster_rimeantler").on, "a press follows another one")
	button(ui, "Poster_redmaw").pressed.emit()
	check(Bounties.clues(ui.profile, "redmaw") == 2, "its clues stayed")
	ui.menus.bounty_board._on_tool(left[1])
	button(ui, "BountySetOut").pressed.emit()
	check(ui.screen == "adventure_champions", "then a champion")
	ui.menus.adventure_setup().set_out("", Bounties.mode_id(), "base:champ_veyra")
	check(ui.run != null and Bounties.is_hunt(ui.run) and Bounties.hunt(ui.run)["tool"] == left[1], "and the hunt is on with the chosen tool")
	check(button(ui, "BountyLine") != null, "the map says what you hunt (%s, %s)" % [ui.screen, ui.run.state["status"]])
	ui.saves.delete_run(ui.PROFILE)   # no adventure left over for the next suite
	ui.free()
	completed = true

func test_a_clue_on_the_map():
	var ui = hunter_ui()
	ui.hunt_live = true   # the map's Hunter keeps notes of its own in the run
	ui.start_adventure("base:adv_undercity", "base:champ_veyra", 7)
	var stops = ui.run.state["tracks"]["stops"]
	check(stops.size() == 2 and button(ui, "BountyLine").text == "TRACKS: 2 STOPS", "fresh tracks on the road, as one of the notes over the map")
	check("Redmaw" in button(ui, "BountyLine").tooltip_text, "whose they are is a hover or a tap away")
	ui.fog_live = true
	ui.show_run()
	for id in stops:
		var b = button(ui, "Stop_" + str(id).validate_node_name())
		check(b != null and b.tracks and not b.has_meta("fogged"), "a paw at the stop, through the fog too")
		check("Fresh tracks of Redmaw" in ui.adventure_ui.node_details(ui.run.node(id)), "and its details say so")
	check(button(ui, "CluePanel") == null, "nothing to tell yet")
	Bounties.after_stop(ui.run.state, stops[0])
	ui.save_run()
	check(ui.run.state["story"].any(func(s): return s["k"] == "tracks"), "the run's story knows of it")
	check(Bounties.clues(ui.profile, "redmaw") == 1, "the clue is on the profile at once")
	ui.show_run()
	var panel = button(ui, "CluePanel")
	check(panel != null and panel.find_child("ClueLine1", true, false) != null, "the clue is told, a line for each tool it rules out")
	check(panel.find_child("ClueReady", true, false) == null, "one clue is not enough to hunt")
	button(ui, "ClueOk").pressed.emit()
	ui.show_run()
	check(button(ui, "CluePanel") == null, "once")
	ui.bounties_live = false
	ui.saves.delete_run(ui.PROFILE)
	ui.run = null
	ui.start_adventure("base:adv_undercity", "base:champ_veyra", 7)
	check(not ui.run.state.has("tracks"), "no tracks with the setting off")
	ui.saves.delete_run(ui.PROFILE)   # no adventure left over for the next suite
	ui.free()
	completed = true

func test_the_hunt_on_the_screen():
	var ui = hunter_ui()
	var weak = Bounties.weakness(ui.profile, "redmaw")
	Bounties.case_of(ui.profile, "redmaw")["clues"] = 2
	var wrong = Bounties.tools_left(ui.profile, "redmaw").filter(func(t): return t != weak)[0]
	Bounties.prepare(ui.profile, "redmaw", wrong)
	ui.start_mode(Bounties.mode_id(), "base:champ_veyra", 7)
	var bosses = boss_stops(ui.run)
	check(ui.adventure_ui.node_label(bosses[0]) == "Sighting" and ui.adventure_ui.node_label(bosses[1]) == "Its lair", "its two stops are named")
	ui.run.state["position"] = bosses[0]["id"]
	ui.run.state["node"] = bosses[0]["id"]
	ui.run.state["status"] = "combat"
	ui.run.state["combat"] = {"seed": 5, "history": []}
	ui.start_run_battle()
	check(button(ui, "BountyPainting") != null, "it stands behind its half of the table")
	check("Its hide holds" in Bounties.speech(ui.run, bosses[0], "intro"), "a wrong tool shows at once")
	Bounties.won(ui.run, bosses[0])
	ui.run.state["status"] = "map"
	ui.show_run()
	check(button(ui, "ToolPanel") != null and button(ui, "TakeTool_" + wrong) == null, "another tool is asked for")
	button(ui, "TakeTool_" + weak).pressed.emit()
	check(button(ui, "ToolPanel") == null and Bounties.right_tool(Bounties.hunt(ui.run)), "and taken along")
	check("shrinks back" in Bounties.speech(ui.run, bosses[1], "intro"), "the right one makes it shrink")
	Bounties.won(ui.run, bosses[1])
	ui.run.state["status"] = "won"
	ui.show_run()
	check(Bounties.times_slain(ui.profile, "redmaw") == 1 and ui.progression.owned("base:trophy_redmaws_tusk") == 1, "the bounty and the trophy are paid")
	var lines = ui.adventure_ui.result_lines(ui.run.state["result"], ui.run.state, true)
	check(lines.any(func(l): return l[0] == "BOUNTY PAID"), "the end page says so")
	var story = RunStory.moments(ui.run.state, db)
	check(story.any(func(s): return s["k"] == "bounty" and s["title"] == "Redmaw" and RunStory.picture(db, s["pic"]) != ""), "and the run's story has a scene of it: %s" % str(story.map(func(s): return s["k"])))
	check(not Bounties.board(ui.profile).has("redmaw") and Bounties.board(ui.profile).size() == 3, "another poster hangs in its place")
	ui.saves.delete_run(ui.PROFILE)   # no adventure left over for the next suite
	ui.free()
	completed = true

func test_the_runs_story_shows_the_monster():
	var ui = hunter_ui()
	Bounties.case_of(ui.profile, "redmaw")["clues"] = 2
	Bounties.prepare(ui.profile, "redmaw", Bounties.weakness(ui.profile, "redmaw"))
	ui.start_mode(Bounties.mode_id(), "base:champ_veyra", 7)
	var stop = boss_stops(ui.run)[0]
	ui.run.state["position"] = stop["id"]
	ui.run.state["node"] = stop["id"]
	ui.run.state["status"] = "combat"
	ui.run.state["combat"] = {"seed": 5, "history": []}
	ui.start_run_battle()
	ui.game.winner = 0
	ui._on_battle_done()
	check(ui.run.state["recap"]["battles"][-1].get("pic", "") == "bounty:redmaw", "a hunted monster has its painting in the story, by day too")
	ui.saves.delete_run(ui.PROFILE)
	ui.free()
	completed = true
