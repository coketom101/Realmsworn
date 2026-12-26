extends "res://tests/suite.gd"
# Expeditions (src/progression/expeditions.gd) and their page (src/ui/expeditions_screen.gd).
const Trips = preload("res://src/progression/expeditions.gd")
const Dark = preload("res://src/progression/encroaching_dark.gd")
const ChampionFilters = preload("res://src/content/champion_filters.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")
const Progression = preload("res://src/progression/progression.gd")
const NOW = 1766400000

func check_eq(got, want, what):
	check(got == want, "%s (%s, expected %s)" % [what, str(got).left(120), str(want).left(120)])

func _fresh_ui():
	var ui = make_ui(3)
	ui.profile.erase("expeditions")
	ui.profile.erase("dark")
	ui.profile.erase("stronghold")   # its library pays travellers more
	ui.clock_override = NOW
	return ui

func _out(ui, m, party = [], at = NOW) -> Dictionary:
	if party.is_empty():
		party = Trips.best_party(ui.progression, ui.profile, m)
	check(Trips.send(ui.progression, ui.profile, m["id"], party, at), "the party sets out")
	return Trips.state(ui.profile)["away"].back()

func test_the_data_fits_the_game():
	var words = ChampionFilters.ids_of(ChampionFilters.THEMES) + ChampionFilters.ids_of(ChampionFilters.CATEGORIES)
	for k in Trips.data()["kinds"]:
		for w in Trips.kind(k)["wants"]:
			check(words.has(str(w).get_slice(":", 1)), "%s looks for something champions have: %s" % [k, w])
	for s in ChampionFilters.ids_of(ChampionFilters.CATEGORIES):
		check(Trips.data()["styles"].has(s), "a line for the playstyle " + s)
	for p in Trips.data()["keepsakes"]:
		check(ArtFolder.find("keepsakes", p) != "", "keepsake pictures of " + p)
	completed = true

func test_the_board_is_kept_and_renewed():
	var ui = _fresh_ui()
	var board = Trips.board(ui.db, ui.profile, NOW).duplicate(true)
	check_eq(board.size(), Trips.num("offers"), "a full board")
	var places = {}
	for m in board:
		places[m["place"]] = true
		check(not Trips.kind(m["kind"]).get("dark", false), "no lamp to carry while the Dark holds nothing")
	check_eq(places.size(), board.size(), "every mission in a place of its own")
	check_eq(Trips.board(ui.db, ui.profile, NOW + 60), board, "the same board a minute later")
	check(Trips.board(ui.db, ui.profile, NOW + Trips.num("board_hours") * Trips.HOUR) != board, "a new one half a day later")
	completed = true

func test_out_and_back():
	var ui = _fresh_ui()
	var p = ui.profile
	var m = Trips.board(ui.db, p, NOW)[0]
	m["length"] = "medium"
	var a = _out(ui, m)
	var who = a["party"][0]
	check(not Trips.at_home(ui.progression, p).has(who), "whoever is out is not at home")
	check(Trips.collect(ui.progression, p, a, NOW).is_empty(), "nothing to collect before they are back")
	check_eq(Trips.board(ui.db, p, NOW).size(), Trips.num("offers"), "the board is topped up")
	Trips.after_run(p)
	check_eq(Trips.seconds_left(a, NOW), 3 * Trips.HOUR, "a finished adventure brings them three hours nearer")
	Trips.after_run(p)
	check_eq(Trips.waiting(p, NOW).size(), 1, "and the next one home")
	var xp = ui.progression.record(who)["xp"]
	var gems = ui.progression.currency("gemstones")
	var r = Trips.collect(ui.progression, p, a, NOW)
	check(r["text"].length() > 40 and not r["text"].contains("{"), "a whole story: " + r["text"])
	check_eq(ui.progression.record(who)["xp"], xp + Trips.xp(m), "XP for the traveller")
	check(ui.progression.currency("gemstones") >= gems + int(r["loot"].get("gemstones", 0)) and not r["loot"].is_empty(), "the loot is paid")
	check(r["first"].has(who), "the first time out")
	check_eq(Trips.state(p)["journal"].size(), 1, "the story is kept")
	check(Trips.at_home(ui.progression, p).has(who), "home again")
	completed = true

func test_outcomes_differ_and_never_cost_anything():
	var ui = _fresh_ui()
	var p = ui.profile
	var loot = {}
	for how in [["hard", 0], ["good", 50], ["great", 99]]:
		Trips.board(ui.db, p, NOW)
		var m = {"id": 900 + how[1], "kind": "guard", "place": "frostmere", "length": "long", "title": "Guard the caravan", "wants": ["theme:defence", "style:control"]}
		Trips.state(p)["board"].append(m)
		var a = _out(ui, m, ["base:champ_veyra"], NOW - 100 * Trips.HOUR)
		a["odds"] = {"hard": 20, "good": 60, "great": 20}
		a["roll"] = how[1]
		Trips.state(p)["seen"]["base:champ_veyra"] = 1
		var had = Trips.keepsake_count(p)
		var r = Trips.collect(ui.progression, p, a, NOW)
		check_eq(r["outcome"], how[0], "the roll decides")
		loot[how[0]] = int(r["loot"]["stardust"])
		if how[0] == "great":
			check(r["keepsake"] != "" and Trips.keepsake_count(p) == had + 1, "a great one always brings a keepsake")
	check(loot["hard"] > 0 and loot["hard"] < loot["good"] and loot["good"] < loot["great"], "the better it goes, the more it brings: %s" % str(loot))
	completed = true

func test_the_right_party_matters():
	var ui = _fresh_ui()
	var db = ui.db
	var m = {"id": 1, "kind": "tomb", "place": "frostmere", "length": "medium", "title": "", "wants": ["theme:swarm", "style:control"]}
	var good = db.champions.keys().filter(func(c): return Trips.meets(db, c, "style:control") and Trips.is_local(db, c, "frostmere"))[0]
	var bad = db.champions.keys().filter(func(c): return not Trips.meets(db, c, "style:control") and not Trips.meets(db, c, "theme:swarm") and not Trips.is_local(db, c, "frostmere"))[0]
	check(Trips.fit(ui.progression, m, [good]) > Trips.fit(ui.progression, m, [bad]), "wishes met make it go better")
	for party in [[], [bad], [good], [good, bad]]:
		var o = Trips.odds(ui.progression, m, party)
		check(o["hard"] + o["good"] + o["great"] == 100 and o["hard"] >= 0 and o["good"] >= 0, "odds add up: %s" % str(o))
	completed = true

func test_places_out_open_with_practice():
	var ui = _fresh_ui()
	var p = ui.profile
	Trips.board(ui.db, p, NOW)
	check_eq(Trips.slots(p), 1, "one expedition at a time at first")
	_out(ui, Trips.board(ui.db, p, NOW)[0])
	var m = Trips.board(ui.db, p, NOW)[0]
	check(Trips.why_not(ui.progression, p, m["id"], Trips.best_party(ui.progression, p, m)) != "", "the second has to wait")
	Trips.state(p)["done"] = 3
	check_eq(Trips.slots(p), 2, "two after three finished")
	Trips.state(p)["done"] = 12
	check_eq(Trips.slots(p), 3, "three after twelve")
	completed = true

func test_playing_someone_calls_them_home():
	var ui = _fresh_ui()
	var p = ui.profile
	var m = Trips.board(ui.db, p, NOW)[0]
	m["length"] = "long"
	Trips.state(p)["board"] = [m]
	var a = _out(ui, m, ["base:champ_veyra", ui.db.champions.keys().filter(func(c): return c != "base:champ_veyra" and ui.progression.is_unlocked(c))[0]])
	ui.start_adventure("base:adv_ashen_road", "base:champ_veyra")
	check_eq(a["party"].size(), 1, "one comes home, the other carries on")
	check(Trips.away_of(p, "base:champ_veyra").is_empty(), "the champion you play is not away")
	check_eq(ui.menus.expeditions().busy(), ["base:champ_veyra"], "and can't be sent out during the adventure")
	ui.end_run()
	completed = true

func test_milestones_and_sets_pay_once():
	var ui = _fresh_ui()
	var p = ui.profile
	Trips.board(ui.db, p, NOW)
	var s = Trips.state(p)
	for i in range(5):
		s["seen"]["c%d" % i] = 1
	var pays = {}
	check_eq(Trips._milestones(s, pays), [5], "five different champions")
	check(int(pays["gemstones"]) > 0 and Trips._milestones(s, {}).is_empty(), "paid once")
	s["keepsakes"]["frostmere"] = ["bell", "skate"]
	check_eq(Trips._find_keepsake(s, "frostmere", "x"), "lantern", "only what is still missing")
	check_eq(Trips._find_keepsake(s, "frostmere", "x"), "", "then nothing is left there")
	completed = true

func test_a_lamp_helps_against_the_dark():
	var ui = _fresh_ui()
	var p = ui.profile
	p["dark"] = Dark._fresh(3)
	p["dark"]["woke"] = true
	p["dark"]["held"]["frostmere"] = {"since": 0, "wins": 0, "curses": []}
	check(Dark.held(p).has("frostmere"), "the Dark holds Frostmere")
	var lamp = Trips.board(ui.db, p, NOW).filter(func(m): return m["kind"] == "lamp")
	check_eq(lamp.size(), 1, "one lamp to carry")
	check_eq(lamp[0]["place"] if not lamp.is_empty() else "", "frostmere", "into the place it holds")
	check_eq(Dark.lamp(p, "frostmere"), 1, "it counts as a win")
	check_eq(Dark.lamp(p, "frostmere"), 2, "and a second one")
	check_eq(Dark.lamp(p, "frostmere"), 0, "but the last win has to be yours")
	check(Dark.is_held(p, "frostmere"), "so the place is still held")
	completed = true

func test_an_old_or_broken_save_is_mended():
	var ui = _fresh_ui()
	ui.profile["expeditions"] = {"seed": 4.0, "away": "nobody", "done": 2.0}
	check_eq(Trips.board(ui.db, ui.profile, NOW).size(), Trips.num("offers"), "the board comes up")
	check(Trips.state(ui.profile)["away"] is Array and int(Trips.state(ui.profile)["done"]) == 2, "what is good is kept, the rest is new")
	completed = true

func test_the_pages():
	var ui = _fresh_ui()
	ui.menus.show_expeditions()
	var page = ui.menus.expeditions()
	check_eq(ui.screen, "expeditions", "the page is open")
	check(ui.screen_root.find_child("SendExpedition", true, false) != null and not page.party.is_empty(), "a mission is chosen with its party")
	page.pick_for(0)
	check(ui.screen_root.find_child("PickGrid", true, false).get_child_count() > 2, "champions to choose from")
	var other = Trips.at_home(ui.progression, ui.profile, page.busy()).filter(func(c): return not page.party.has(c))[0]
	page.pick(other)
	check_eq(page.party[0], other, "someone else leads")
	page.send()
	var away = Trips.state(ui.profile)["away"]
	check_eq(away.size(), 1, "they are out")
	away[0]["back"] = NOW
	page.tell(away[0])
	check(ui.screen_root.find_child("TripText", true, false) != null, "the story is told")
	for s in ["stories", "keepsakes", "missions"]:
		page.show(s)
		check_eq(ui.screen, "expeditions", "the page stays open on " + s)
	completed = true
