extends "res://tests/suite.gd"
# Who turns up on a road (2026-12-25, src/adventure/road_extras.gd): one or two of the rival, the Hunter, a grudge foe
# and an Echo, never two of a kind, never the same one twice running; and main deals them at the start of a run.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const Echoes = preload("res://src/adventure/echoes.gd")
const Grudges = preload("res://src/adventure/grudges.gd")
const MapHunter = preload("res://src/adventure/map_hunter.gd")
const RoadExtras = preload("res://src/adventure/road_extras.gd")
const RoadRival = preload("res://src/adventure/road_rival.gd")
const RunCode = preload("res://src/adventure/run_code.gd")
const SaveTransfer = preload("res://src/save/save_transfer.gd")
const EASY = "base:adv_ashen_road"                  # 1 star
const MIDDLE = "base:adv_undercity"                 # 3 stars
const LONG = "base:adv_nightmare_ashen_road"
const VEYRA = "base:champ_veyra"
const ALL = ["grudge", "echo", "rival", "hunter"]

func _start(adv, seed_value) -> AdventureRun:
	var run = AdventureRun.new(db)
	run.start(adv, VEYRA, seed_value)
	return run

# Forty roads in a row with everyone ready: [how often each came, most on one road, roads with two].
func _forty(adv, ready) -> Array:
	var profile = {}
	var last = []
	var times = {}
	var most = 0
	var two = 0
	for s in range(1, 41):
		var run = _start(adv, s)
		var came = RoadExtras.deal(run, ready, profile)
		check(came == RoadExtras.deal(run, ready, profile), "the seed decides")
		RoadExtras.note(profile, came)
		most = max(most, came.size())
		two += int(came.size() == 2)
		for id in came:
			check(ready.has(id) and not last.has(id), "%s did not come on the road before" % id)
			times[id] = int(times.get(id, 0)) + 1
		check(came.size() < 2 or RoadExtras.KINDS[came[0]] != RoadExtras.KINDS[came[1]], "two are never of one kind: " + str(came))
		last = came
	return [times, most, two]

func test_one_on_most_roads_two_on_long_ones():
	check(MapHunter.road_length(db.adventures[MIDDLE]) < RoadExtras.LONG_ROAD and MapHunter.road_length(db.adventures[LONG]) >= RoadExtras.LONG_ROAD, "a 3-star road is not a long one, a Nightmare is")
	var got = _forty(MIDDLE, ALL)
	check(got[1] == 1, "never more than one on a 3-star road")
	for id in ALL:
		check(got[0].get(id, 0) >= 6 and got[0].get(id, 0) <= 14, "each takes its turn: %s came %d times in 40" % [id, got[0].get(id, 0)])
	got = _forty(LONG, ALL)
	check(got[1] == 2 and got[2] >= 10 and got[2] <= 30, "a Nightmare has a second one about half the time (%d of 40)" % got[2])
	# a player who only holds a grudge meets it on every other road, not on each
	got = _forty(EASY, ["grudge"])
	check(got[0]["grudge"] == 20 and got[1] == 1, "every other road: " + str(got[0]))
	check(_forty(EASY, [])[1] == 0, "nobody ready, nobody comes")
	completed = true

func test_long_waits_and_new_features_come_first():
	var first = 0
	for s in range(1, 41):
		first += int(RoadExtras.deal(_start(MIDDLE, s), ALL, {"road_extras": {"grudge": 1, "echo": 1, "rival": 1}}).has("hunter"))   # the Hunter has just opened
	check(first >= 22, "one that never came is the likeliest: %d of 40" % first)
	check(RoadExtras.waited({"road_extras": {"rival": 99}}, "rival") == RoadExtras.MOST_WAIT, "a wait never grows past its limit")
	check(SaveTransfer.PROFILE_DICTS.has("road_extras"), "part of a save moved between devices")
	completed = true

func test_main_deals_them():
	var ui = runner.make_adventure_ui()
	var keep = {"settings": ui.profile["settings"].duplicate(true), "adventures": ui.profile["adventures"].duplicate(true), "intro": ui.profile.get("intro", {}).duplicate(true)}
	ui.profile["intro"] = {"all": true}
	ui.grudges_live = true
	ui.echoes_live = true
	ui.rival_live = true
	ui.hunt_live = true
	ui.profile["adventures"]["won"] = 30
	var setup = RunCode.setup_of(db, ui.profile["settings"])
	var kinds = {}
	var asked = 0
	for s in range(1, 13):
		var foe = _start(MIDDLE, 5)
		var stop = foe.adventure()["nodes"].filter(func(n): return n["type"] == "elite" and not n.has("secret"))[0]
		ui.profile["grudges"] = [{"key": "old", "name": "Old Foe", "type": "elite", "enemy": foe.foes().playable(stop["enemy"]).duplicate(true), "stolen": [], "wins": 1, "beat": [VEYRA], "tier": 1, "since": 1}]
		ui.saves.delete_run(ui.PROFILE)
		ui.run = null
		ui.message = ""
		ui.start_mode("base:mode_starfall", VEYRA, s)   # (hard enough for a Hunter)
		if ui.run == null:
			check(false, "the run starts: " + ui.message)
			break
		var st = ui.run.state
		var came = []
		for n in ui.run.adventure()["nodes"]:
			came += ["grudge", "echo"].filter(func(k): return n.has(k))
		came += ["rival"].filter(func(_k): return RoadRival.active(st)) + ["hunter"].filter(func(_k): return MapHunter.active(st))
		asked += 1
		check(came.size() <= 1, "a short road has one at most: " + str(came))
		for id in came:
			kinds[id] = true
			check(ui.profile["road_extras"][id] == 0, "%s is written down" % id)
		# whoever starts the run's code meets the same chaser, and none of your foes
		var code = RunCode.read(db, st["share_code"])
		check(code["rival"] == bool(st.get("race", false)) and code["hunter"] == bool(st.get("hunt", false)), "the code says who follows")
	check(asked == 12 and kinds.size() >= 3, "different ones on different roads: " + str(kinds.keys()))
	ui.saves.delete_run(ui.PROFILE)
	ui.run = null
	for k in ["grudges", "road_extras", "echoes", "intro"]:
		ui.profile.erase(k)
	ui.profile.merge(keep, true)
	ui.saves.save(ui.PROFILE, ui.profile)
	completed = true

func test_a_dealt_chaser_comes_on_every_map_of_the_run():
	for s in range(1, 9):
		var run = _start(MIDDLE, s)
		run.set_chasers(true, false)
		check(RoadRival.active(run.state) and not MapHunter.active(run.state), "a dealt rival comes for sure")
		run._cast_chasers()   # a new floor or chapter
		check(RoadRival.active(run.state), "and on the next map")
		run = _start(MIDDLE, s)
		run.set_chasers(false, true)
		check(MapHunter.active(run.state) and not RoadRival.active(run.state), "a dealt Hunter too")
		run = _start(MIDDLE, s)
		run.set_chasers(false, false)
		check(not MapHunter.active(run.state) and not RoadRival.active(run.state), "nobody when nobody was dealt")
	var run = _start(EASY, 1)
	check(not RoadExtras.chases(run, MapHunter.fits(run)), "no Hunter on a 1-star road")
	run.state["mode"] = "endless"
	check(RoadExtras.chases(run, MapHunter.fits(run)), "endless floors grow into it")
	completed = true
