extends "res://tests/suite.gd"
# Story events (src/adventure/stories.gd, tools/events_batch2.py): event stops that deal a fresh event on arrival,
# road moments after battle wins, story threads, pacts and the new event choices (remove, revives, rerolls, curse,
# max_nexus cost, wins/hurt/deck requirements).
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const Stories = preload("res://src/adventure/stories.gd")
const MapGenerator = preload("res://src/adventure/map_generator.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")
const RunCode = preload("res://src/adventure/run_code.gd")
const ADV = "base:adv_frostmere"
const CHAMP = "base:champ_veyra"

var _db = null

func _pack_db():
	if _db == null:
		_db = runner.bundled_db()
	return _db

func _run(seed_value, stories = true, d = null, adv = ADV):
	var run = AdventureRun.new(db if d == null else d)
	run.start(adv, CHAMP, seed_value)
	run.set_stories(stories)
	return run

func _story_nodes(run) -> Array:
	return run.adventure()["nodes"].filter(func(n): return n.get("story", false))

# Puts the run at a stop as if it had walked there (tests skip the walk).
func _arrive(run, n):
	run.state["status"] = "map"
	run.state["node"] = n["id"]
	run.state["status"] = "event"
	Stories.arrive(run, n)

func _story_ids(d) -> Array:
	return d.stops.keys().filter(func(id): return d.stops[id].get("story", false))

func test_off_by_default_and_on_with_the_setting():
	var plain = _run(11, false)
	check(_story_nodes(plain).is_empty(), "without the setting no event stop becomes a story stop")
	var marked = 0
	var kept = 0
	for s in range(1, 30):
		var run = _run(s)
		var events = run.adventure()["nodes"].filter(func(n): return n["type"] == "event" and not n.get("guest_star", false))
		marked += _story_nodes(run).size()
		kept += events.size() - _story_nodes(run).size()
		for n in _story_nodes(run):
			check(n["name"] == Stories.NAME and n["description"] == Stories.DESCRIPTION, "a story stop hides its event on the map")
	check(marked > 0 and kept > 0, "most event stops become story stops, some authored ones stay (%d / %d)" % [marked, kept])
	check(_story_nodes(_run(5)).size() == _story_nodes(_run(5)).size(), "the same seed marks the same stops")
	var guided = AdventureRun.new(db)
	guided.start(ADV, CHAMP, 5)
	guided.state["guided"] = "guided"
	guided.set_stories(true)
	check(_story_nodes(guided).is_empty(), "guided runs never get story events")
	completed = true

func test_arrival_deals_a_fitting_event_once():
	var run = _run(7)
	var stops = _story_nodes(run)
	check(stops.size() >= 1, "Frostmere has a story stop")
	var regions = run.run_regions() + ["Frostmere", ""]
	var cands = Stories.candidates(run)
	check(cands.size() >= 10, "the deck has many events for this road (%d)" % cands.size())
	check(cands.all(func(c): return regions.has(str(db.stops[c[0]].get("region", "")))), "only wanderers and this road's regions")
	check(cands.any(func(c): return str(db.stops[c[0]].get("region", "")) == "Frostmere"), "Frostmere's own events are in")
	check(not cands.any(func(c): return db.stops[c[0]].get("road_only", false)), "road-only moments never sit on a stop")
	check(not cands.any(func(c): return str(db.stops[c[0]].get("after", "")) != ""), "no thread's next part before its start")
	_arrive(run, stops[0])
	check(run.state["status"] == "event" and typeof(run.state.get("story_now")) == TYPE_DICTIONARY, "arriving deals an event")
	var dealt = str(run.state["story_now"]["id"])
	check(run.current_event()["name"] == db.stops[dealt]["name"], "the dealt event is the one on screen")
	check(run.event_options().size() == db.stops[dealt]["event"]["options"].size(), "with its own options")
	check(run.pick_event(run.event_options().size() - 1), "its last option can always be taken")
	while run.state["status"] == "reward":
		run.choose_reward(0)
	if run.state["status"] == "removal":
		run.leave()
	check(run.state["status"] == "map" and not run.state.has("story_now"), "back on the map, the story is put away")
	check(run.state["stories_seen"] == [dealt], "the event is remembered")
	check(not Stories.candidates(run).any(func(c): return c[0] == dealt), "and never dealt again this run")
	completed = true

func test_threads_follow_their_flags():
	var run = _run(3)
	var ids = Stories.candidates(run).map(func(c): return c[0])
	check(ids.has("base:story_torn_map_1") and not ids.has("base:story_torn_map_2"), "a thread starts with its first part")
	run.state["flags"] = ["map_piece_1"]
	var with_flag = Stories.candidates(run)
	var second = with_flag.filter(func(c): return c[0] == "base:story_torn_map_2")
	check(second.size() == 1 and second[0][1] == 40, "the next part waits, dealt four times as often")
	check(not with_flag.any(func(c): return c[0] == "base:story_debt_3"), "other threads stay closed")
	run.state["stats"]["wins"] = 0
	check(not Stories.candidates(run).any(func(c): return c[0] == "base:story_debt_1"), "min_wins holds an event back")
	run.state["stats"]["wins"] = 1
	check(Stories.candidates(run).any(func(c): return c[0] == "base:story_debt_1"), "until enough battles are won")
	completed = true

func test_road_moments_after_battle_wins():
	var opened = 0
	for s in range(1, 60):
		var run = _run(s)
		var fights = run.adventure()["nodes"].filter(func(n): return n["type"] == "encounter" and not n["next"].is_empty())
		if fights.is_empty():
			continue
		var n = fights[0]
		run.state["node"] = n["id"]
		run.state["status"] = "reward"
		run._finish_node()
		if run.state["status"] != "event":
			check(run.state["status"] == "map", "no moment: straight back to the map")
			continue
		opened += 1
		check(run.current_event().get("road", false), "a road moment is marked as one")
		check(db.stops[run.state["story_now"]["id"]].get("road", false), "only road events open after a battle")
		run.pick_event(run.event_options().size() - 1)
		while run.state["status"] == "reward":
			run.choose_reward(0)
		if run.state["status"] == "removal":
			run.leave()
		check(run.state["status"] == "map" and not run.state.has("story_now"), "after the moment, the map")
		check(run.state["completed"].has(n["id"]), "the battle stop stays done")
		# Never twice in a row, and never twice for the same stop.
		run.state["status"] = "reward"
		run._finish_node()
		check(run.state["status"] == "map", "finishing the same stop again opens nothing")
		var other = fights[1] if fights.size() > 1 else null
		if other != null:
			run.state["node"] = other["id"]
			run.state["status"] = "reward"
			run._finish_node()
			check(run.state["status"] == "map", "the battle after a road moment never has one")
	check(opened >= 8 and opened <= 30, "about a third of battle wins open a road moment (%d of 59)" % opened)
	var off = _run(4, false)
	var f0 = off.adventure()["nodes"].filter(func(n): return n["type"] == "encounter" and not n["next"].is_empty())[0]
	off.state["node"] = f0["id"]
	off._finish_node()
	check(off.state["status"] == "map", "with story events off a battle never opens one")
	completed = true

func test_road_moments_stop_at_the_cap():
	var run = _run(9)
	run.state["road_count"] = {"1": Stories.ROAD_MAX}
	var fights = run.adventure()["nodes"].filter(func(n): return n["type"] == "encounter" and not n["next"].is_empty())
	for n in fights:
		run.state["node"] = n["id"]
		run._finish_node()
		check(run.state["status"] == "map", "no road moment past the cap")
	completed = true

func test_new_choices():
	var run = _run(21)
	var n = _story_nodes(run)[0]
	run.state["node"] = n["id"]
	run.state["status"] = "event"
	var w = run.wayfarers()
	# requirements
	run.state["stats"]["wins"] = 1
	check(w.why_not_option({"label": "x", "requires": {"wins": 2}}) != "", "wins: needs more battles won")
	run.state["stats"]["wins"] = 2
	check(w.why_not_option({"label": "x", "requires": {"wins": 2}}) == "", "wins: then open")
	run.state["nexus"] = run.state["max_nexus"]
	check(w.why_not_option({"label": "x", "requires": {"hurt": 5}}) != "", "hurt: closed at full health")
	run.state["nexus"] = run.state["max_nexus"] - 5
	check(w.why_not_option({"label": "x", "requires": {"hurt": 5}}) == "", "hurt: open when wounded")
	check(w.why_not_option({"label": "x", "requires": {"deck": 999}}) != "", "deck: needs a big deck")
	# max_nexus cost, never below the floor
	var before = run.state["max_nexus"]
	w._pay({"max_nexus": 3})
	check(run.state["max_nexus"] == before - 3 and run.state["nexus"] <= run.state["max_nexus"], "max_nexus cost lowers the maximum")
	run.state["max_nexus"] = w.MIN_MAX_NEXUS + 1
	check(w.why_not_option({"label": "x", "cost": {"max_nexus": 2}}) != "", "never below the floor")
	# revives, rerolls
	var rv = int(run.state.get("revives", 0))
	var rr = int(run.state.get("rerolls", 0))
	run.state["status"] = "event"
	run._grant({"revives": 1, "rerolls": 2})
	check(int(run.state["revives"]) == rv + 1 and int(run.state["rerolls"]) == rr + 2, "revives and rerolls are given")
	# remove: the removal screen, leaving it finishes the stop
	run.state["status"] = "event"
	run.state["node"] = n["id"]
	run._grant({"remove": 2})
	check(run.state["status"] == "removal" and int(run.state["offer"]["left"]) == 2, "remove opens two free removals")
	var size = run.state["deck"].size()
	var idx = -1
	for i in range(size):
		if run.why_cannot_purge(i) == "":
			idx = i
			break
	check(idx >= 0 and run.purge_card(idx) and run.state["deck"].size() == size - 1, "a card is removed for free")
	check(run.leave() and run.state["status"] == "map", "leaving the removal finishes the stop")
	# a chain that ends in a removal: choose first, then remove
	run.state["status"] = "event"
	run._grant({"choose": "card", "then": {"remove": 1}})
	check(run.state["status"] == "reward", "the choice comes first")
	run.choose_reward(0)
	check(run.state["status"] == "removal", "then the removal")
	run.leave()
	completed = true

func test_pacts_take_a_curse_and_pay_heat():
	var run = _run(22)
	var n = _story_nodes(run)[0]
	run.state["node"] = n["id"]
	run.state["status"] = "event"
	var w = run.wayfarers()
	var pact = {"label": "Pact", "reward": {"curse": "base:curse_stubborn_foes", "gold": 5}}
	check(w.why_not_option(pact) == "", "a pact can be taken")
	check(run.heat() == 0, "no heat before")
	w.pick(pact)
	check(run.state.get("curses", []).has("base:curse_stubborn_foes") and run.heat() == 1, "the curse and its heat join the run")
	check(int(run.state.get("curse_gold", 0)) > 0, "curse gold per win starts")
	check(run.run_mutators().get("enemy_nexus", 0) > 0, "and its rule is in force")
	check(w.why_not_option(pact) != "", "the same pact is closed once taken")
	run.state["status"] = "event"
	var hp = run.state["max_nexus"]
	run.take_curse("base:curse_frail")
	check(run.state["max_nexus"] == hp - 5 and run.heat() == 2, "a pact's start changes happen at once")
	completed = true

func test_map_generator_never_copies_story_events():
	var gen = MapGenerator.new(db)
	var lib = gen._library_events()
	var texts = {}
	for id in _story_ids(db):
		texts[db.stops[id]["event"]["text"]] = true
	check(not lib.any(func(e): return texts.has(e["event"]["text"])), "story events stay out of generated maps")
	check(not lib.is_empty(), "older library events still join them")
	completed = true

# Every story event of every bundled pack: fits the deck's rules, has a picture, and every option can be taken.
func test_every_story_event_plays():
	var d = _pack_db()
	var ids = _story_ids(d)
	check(ids.size() >= 80, "a big story deck (%d)" % ids.size())
	var regions = {}
	for id in ids:
		var e = d.stops[id]
		regions[str(e.get("region", ""))] = true
		var art = str(e["event"].get("art", ""))
		var found = ArtFolder.find("regions", art.substr(7)) if art.begins_with("region:") else ArtFolder.find("scenes", art)
		check(found != "", "%s: its picture exists (%s)" % [id, art])
		var opts = e["event"]["options"]
		var last = opts[opts.size() - 1]
		check(last.get("cost", {}).is_empty() and last.get("requires", {}).is_empty() and not last.has("fight"),
			"%s: the last option is always free to take" % id)
		if e.get("road", false):
			check(not opts.any(func(o): return o.has("fight")), "%s: road moments never start fights" % id)
		var after = str(e.get("after", ""))
		if after != "":
			var opener = ids.any(func(o): return JSON.stringify(d.stops[o]["event"]).contains('"%s"' % after) and o != id)
			check(opener, "%s: some event sets its flag %s" % [id, after])
		for i in range(opts.size()):
			var run = AdventureRun.new(d)
			run.start(ADV, CHAMP, 31 + i)
			run.state["gold"] = 500
			run.state["stats"]["wins"] = 10
			run.state["max_nexus"] = 60
			run.state["nexus"] = 40
			run.state["flags"] = ["map_piece_2"]
			var stop = run.adventure()["nodes"].filter(func(x): return x["type"] == "event")
			run.state["node"] = stop[0]["id"] if not stop.is_empty() else run.adventure()["nodes"][0]["id"]
			run.state["status"] = "event"
			run.state["story_now"] = {"id": id, "name": e["name"], "description": "", "event": e["event"].duplicate(true), "road": false}
			var why = run.why_cannot_pick(i)
			if why != "":
				check(why.contains("powers") or why.contains("deck") or why.contains("region"), "%s option %d opens (%s)" % [id, i, why])
				continue
			check(run.pick_event(i), "%s option %d can be picked" % [id, i])
			var steps = 0
			while run.state["status"] == "reward" and steps < 6:
				steps += 1
				run.choose_reward(0)
			check(run.state["status"] in ["map", "removal", "combat", "won"], "%s option %d ends well (%s)" % [id, i, run.state["status"]])
	for r in ["", "Frostmere", "Crimson Reach", "Iron Dominion", "Gearhaven", "Cinderholt", "Hollowfen", "Saltspire", "Starweald",
			"Thornwild", "The Starfall", "The Moonward Isles", "Hikari Academy", "The Ashfall Frontier", "The Gaslit Veil",
			"The Gilded Necropolis", "The Drake Clans", "The Hollow Carnival", "Neon Verge", "The Worldspine",
			"Order of the Eternal Light", "The Final Revelation", "Reign of Torment", "The Hellbreak", "The Forgotten One"]:
		check(regions.has(r), "story events for %s" % (r if r != "" else "any road"))
	completed = true

# A shared run code carries story events, so the friend's run deals the same stories (src/adventure/run_code.gd).
func test_run_codes_carry_story_events():
	var run = _run(41)
	var code = RunCode.for_run(db, run.state, RunCode.setup_of(db, {}))
	var info = RunCode.read(db, code)
	check(info["error"] == "" and info["stories"], "a run with story events says so in its code")
	check(info["setup_byte"] == RunCode.setup_byte(db, RunCode.setup_of(db, {})), "the settings byte still compares equal")
	var plain = _run(41, false)
	check(not RunCode.read(db, RunCode.for_run(db, plain.state, RunCode.setup_of(db, {})))["stories"], "and without them, not")
	completed = true
