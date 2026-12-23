extends "res://tests/suite.gd"
# The second set of game feel effects (src/ui/drama, 2026-12-22): the camera, the living hand, portraits that react,
# weather, mood light, footsteps on the map, menus with weight, legendary entrances and the instant replay.
const Drama = preload("res://src/ui/drama/drama.gd")
const Fx = preload("res://src/ui/battle_fx.gd")
const Entrance = preload("res://src/ui/card_entrance.gd")
const Camera = preload("res://src/ui/drama/camera.gd")
const MoodLight = preload("res://src/ui/drama/mood_light.gd")
const Weather = preload("res://src/ui/drama/weather.gd")
const LivingHand = preload("res://src/ui/drama/living_hand.gd")
const Portraits = preload("res://src/ui/drama/portraits.gd")
const Journey = preload("res://src/ui/drama/journey.gd")
const Ground = preload("res://src/ui/drama/ground_sounds.gd")
const MenuWeight = preload("res://src/ui/drama/menu_weight.gd")
const Signature = preload("res://src/ui/drama/signature.gd")
const Replay = preload("res://src/ui/drama/instant_replay.gd")
const Partners = preload("res://src/content/partners.gd")

func _hows(list):
	return list.map(func(s): return s["how"])

func test_the_camera_leans_in_on_great_moments():
	Drama.level = "full"
	check(Camera.moments([{"anim": "hit", "uid": 1, "at": 0.0}]).is_empty(), "a plain hit leaves the camera alone")
	var last = Camera.moments([{"anim": "death", "uid": 1, "at": 0.1, "champ": true}, {"anim": "finisher", "loser": 1, "win": true, "own": true, "at": 0.4}])
	check(_hows(last) == ["finish"] and last[0]["win"], "the last blow has it to itself")
	var two = Camera.moments([{"anim": "death", "uid": 1, "at": 0.1, "weight": 3}, {"anim": "death", "uid": 2, "at": 0.2, "weight": 3}])
	check(_hows(two) == ["nudge"] and two[0]["uid"] == 1, "one nudge a move at most")
	check(Camera.moments([{"anim": "death", "uid": 1, "at": 0.1, "weight": 3, "how": "recall"}]).is_empty(), "a unit going home is no death")
	Drama.level = "light"
	check(Camera.moments([{"anim": "death", "uid": 1, "at": 0.1, "weight": 3}]).is_empty(), "no nudges on light")
	Drama.level = "off"
	check(Camera.moments([{"anim": "finisher", "loser": 1, "at": 0.4}]).is_empty(), "nothing with the setting off")
	Drama.level = "full"
	completed = true

func test_the_light_follows_the_fight():
	var g = make_game()
	for p in g.players:
		p["nexus"] = p.get("max_nexus", 20)
		p["board"].clear()
	check(is_zero_approx(MoodLight.strength(MoodLight.balance(g, 0))), "an even fight is plainly lit")
	g.players[1]["nexus"] = 1
	var ahead = MoodLight.balance(g, 0)
	check(ahead > 0.5 and is_equal_approx(ahead, -MoodLight.balance(g, 1)), "ahead for one is behind for the other")
	check(MoodLight.strength(ahead) > 0.5 and MoodLight.strength(-ahead) < -0.5, "gold when you lead, red when you trail")
	check(MoodLight.turned(-0.4, 0.4) == 1 and MoodLight.turned(0.4, -0.4) == -1 and MoodLight.turned(0.4, 0.6) == 0 and MoodLight.turned(0.0, 0.1) == 0, "a band of light only when the lead changes hands")
	completed = true

func test_every_region_has_its_weather():
	var regions = Entrance.Painted.library().get("regions", {})
	check(regions.size() > 20, "the regions are listed")
	for r in regions:
		check(Weather.KINDS.has(Weather.kind_of(r)), "%s has weather" % r)
		check(Ground.GROUNDS.has(Journey.ground(r)["name"].trim_prefix("step_")), "%s has a ground to walk on" % r)
	check(Weather.kind_of("frostmere") == Weather.kind_of("Frostmere"), "names in any case")
	check(Weather.kind_of("Nowhere") == "", "no weather in a land nobody knows")
	var g = make_game()
	for p in g.players:
		p["nexus"] = 20
		p["max_nexus"] = 20
	check(Weather.stage(g) == 0, "calm at the start")
	g.players[1]["nexus"] = 11
	check(Weather.stage(g) == 1, "it rises")
	g.players[0]["nexus"] = 5
	check(Weather.stage(g) == 2, "a storm near the end")
	completed = true

func test_cards_that_work_together():
	Drama.level = "full"
	check(LivingHand.rise("playable") > 0.0 and LivingHand.rise("") == 0.0, "playable cards stand higher")
	Drama.level = "off"
	check(LivingHand.rise("playable") == 0.0, "not with the setting off")
	Drama.level = "full"
	var g = make_game()
	var spell = ""
	var likes = ""
	for id in db.cards:
		var c = db.cards[id]
		if spell == "" and c.get("type", "") == "spell" and str(id).begins_with("base:"):
			spell = id
		if likes == "" and c.get("type", "") == "unit" and c.get("abilities", []).any(func(a): return a is Dictionary and a.get("trigger", "") == "spell_cast"):
			likes = id
	check(spell != "" and likes != "", "cards to try")
	check(Partners.fit(db, spell, likes) and Partners.fit(db, likes, spell), "a spell fits a unit that wants spells, both ways round")
	g.players[0]["hand"] = [spell, likes]
	check(LivingHand.partners(g, db, 0, 0)["hand"] == [1], "picked up, the spell lights that unit")
	check(LivingHand.partners(g, db, 0, 9) == {"hand": [], "table": []}, "no card, no light")
	completed = true

func test_portraits_react():
	Drama.level = "full"
	var hit = {"anim": "nexus_hit", "side": 1, "amount": 6, "at": 0.3}
	check(_hows(Portraits.steps([hit])) == ["wince", "gloat"], "a hard blow: one winces, the other gloats")
	check(_hows(Portraits.steps([{"anim": "nexus_hit", "side": 1, "amount": 1, "at": 0.3}])) == ["wince"], "a scratch is nothing to gloat over")
	check(_hows(Portraits.steps([{"anim": "nexus_heal", "side": 0, "amount": 3, "at": 0.0}])) == ["relief"], "healing is a relief")
	check(_hows(Portraits.steps([hit, {"anim": "finisher", "loser": 1, "own": true, "at": 0.4}])) == ["fall", "triumph"], "the end")
	check(Portraits.wear_of(5, 20) == 0.75 and Portraits.wear_of(25, 20) == 0.0, "worn by what it lost")
	Drama.level = "off"
	check(Portraits.steps([hit]).is_empty() and Portraits.wear_of(5, 20) == 0.0, "still with the setting off")
	Drama.level = "full"
	completed = true

func test_footsteps_along_the_road():
	Drama.level = "full"
	var road = PackedVector2Array([Vector2(0, 0), Vector2(100, 0), Vector2(200, 40)])
	var feet = Journey.footfalls(road)
	check(feet.size() >= 6, "a walked road has prints")
	check(feet[0][2] != feet[1][2] and feet[0][0].y * feet[1][0].y < 0.0, "left and right in turn, on both sides of the road")
	check(feet[0][0].x >= 33.0 and feet[-1][0].x <= 170.0, "clear of the stops at its ends")
	check(Journey.footfalls(PackedVector2Array([Vector2.ZERO, Vector2(40, 0)])).is_empty(), "none on a road too short for them")
	check(Journey.tread(road, 0.0, 6)["pos"] == road[0] and Journey.tread(road, 1.0, 6)["pos"].distance_to(road[2]) < 0.1, "from stop to stop")
	var nodes = [{"id": "a", "x": 0}, {"id": "b", "x": 5}, {"id": "end", "x": 10}, {"id": "hid", "x": 14, "secret": {}}]
	check(Journey.far(nodes, "a") == 0.0 and Journey.far(nodes, "b") == 0.5 and Journey.far(nodes, "end") == 1.0, "how far along")
	check(Journey.stage(0.0) == 0 and Journey.stage(0.6) == 1 and Journey.stage(1.0) == 2, "the weather rises towards the boss")
	check(Journey.pitch(1.0, true) < Journey.pitch(0.0, true), "and the steps get heavier")
	check(Journey.walk_time(5.0) <= Journey.LONGEST, "a long road is no long wait")
	Drama.level = "off"
	check(Journey.walk_time(0.5) == 0.5, "the old walk with the setting off")
	Drama.level = "full"
	completed = true

func test_sounds_made_in_code():
	for g in Ground.GROUNDS:
		for n in ["step_" + g, "air_" + g]:
			check(Ground.has(n), "%s is known" % n)
	for n in Ground.OTHERS + ["step_snow", "air_sand"]:
		var s = Ground.samples(n)
		var loud = 0.0
		for v in s:
			loud = max(loud, absf(v))
		check(s.size() > 500 and loud > 0.05 and loud <= 1.0, "%s can be heard and does not clip" % n)
		check(Ground.bytes(n).size() == s.size() * 2, "%s as 16 bit sound" % n)
	check(not Ground.has("step_") and not Ground.has("click"), "other sounds are not its business")
	completed = true

func test_six_stars_ring_higher_and_higher():
	var last = MenuWeight.note(0)
	for n in range(1, 7):
		check(MenuWeight.note(n) > last, "star %d rings higher" % n)
		last = MenuWeight.note(n)
	check(MenuWeight.star_of("s3") == 3 and MenuWeight.star_of("b2") == 0 and MenuWeight.star_of("star") == 0, "which star a node is")
	completed = true

func test_every_legendary_has_its_own_way_in():
	Drama.level = "full"
	var cards = runner.bundled_db().cards
	var ways = Signature.choose(cards)
	check(ways.size() > 100, "the legendaries of every pack (%d)" % ways.size())
	var seen = {}
	for id in ways:
		var region = str(cards[id].get("region", ""))
		var key = "%s in %s" % [ways[id]["way"], region]
		check(not seen.has(key), "%s: no other card arrives by %s (%s)" % [id, key, seen.get(key, "")])
		seen[key] = id
		check(not Signature.elements(ways[id]["way"], region).is_empty(), "%s has paintings for it" % id)
	for way in Signature.WAYS:
		check(Signature.pose(way, 1.0, 1.0) == Signature._p(), "%s ends in the middle, whole and lit" % way)
		check(Signature.pose(way, 0.0, 1.0)["alpha"] < 0.75, "%s starts out of sight" % way)
		for i in range(21):
			var p = Signature.pose(way, i / 20.0, -1.0)
			check(p["scale"].x > 0.0 and p["scale"].y > 0.0 and p["scale"].x < 4.0, "%s keeps its shape" % way)
	completed = true

func test_a_legendary_is_shown_before_it_acts():
	Drama.level = "full"
	var way = func(id): return {"way": "fall", "turn": 1} if id == "l" else {}
	var play = {"t": "play", "p": 0, "card": "l", "type": "unit"}
	var first = Signature.mark([play, {"t": "play", "p": 0, "card": "x"}], way, "test-a")
	check(first[0].has("legend") and not first[1].has("legend") and not play.has("legend"), "marked on a copy, legendaries only")
	check(not Signature.mark([play], way, "test-a")[0].has("legend"), "once a battle: the second copy comes in as usual")
	check(Signature.mark([play], way, "test-b")[0].has("legend"), "again in the next battle")
	var plan = [{"anim": "mana", "at": 0.0}, {"anim": "summon", "at": 0.0, "uid": 7, "side": 0, "fly": true, "card": "l", "weight": 1}, {"anim": "hit", "uid": 3, "at": 0.5}]
	var out = Signature.steps(first, Entrance.steps(first, plan.duplicate(true), true), true, Fx.reveal_lead)
	check(out[0]["anim"] == "signature" and out[0]["uid"] == 7, "it is shown first")
	check(not out.any(func(s): return s["anim"] == "showcase"), "in place of the plain showcase")
	var land = out.filter(func(s): return s["anim"] == "summon")[0]
	check(is_equal_approx(land["at"], Signature.LEAD) and out.filter(func(s): return s["anim"] == "hit")[0]["at"] > land["at"], "then it lands, then it acts")
	check(out.filter(func(s): return s["anim"] == "mana")[0]["at"] < Signature.LAND, "the mana is paid meanwhile")
	var foe = Signature.mark([{"t": "play", "p": 1, "card": "l", "type": "unit"}], way, "test-c")
	var theirs = Signature.steps(foe, [{"anim": "reveal", "at": 0.0, "card": "l", "side": 1, "weight": 0}, {"anim": "summon", "at": Fx.reveal_lead(0), "uid": 8, "side": 1, "card": "l"}], true, Fx.reveal_lead)
	var shown = theirs.filter(func(s): return s["anim"] == "reveal")[0]
	check(is_equal_approx(shown["at"], Signature.LEAD) and Fx.reveal_time(shown) == Signature.HAND_OVER, "the enemy's goes on from the middle")
	check(is_equal_approx(theirs.filter(func(s): return s["anim"] == "summon")[0]["at"], Signature.LEAD + Signature.HAND_OVER), "and lands when it gets there")
	check(is_equal_approx(Signature.ends(theirs, "l"), Signature.LEAD) and Signature.ends(theirs, "x") == 0.0, "the stack and landmarks wait for it")
	check(Fx.duration(theirs) >= Signature.duration(), "the game waits for it")
	Drama.level = "off"
	check(not Signature.mark([play], way, "test-d")[0].has("legend"), "as before with the setting off")
	Drama.level = "full"
	completed = true

func test_the_best_moment_is_the_best_one():
	var before = {"units": {1: {"side": 1, "champ": true}, 2: {"side": 1}, 3: {"side": 0}}, "nexus": [20, 10]}
	var one = Replay.score([{"anim": "death", "uid": 2, "side": 1, "weight": 0}], before, 0)
	var two = Replay.score([{"anim": "death", "uid": 2, "side": 1, "weight": 0}, {"anim": "death", "uid": 1, "side": 1, "weight": 2}], before, 0)
	check(two["score"] > one["score"] * 2.0 and two["title"] == "DOUBLE KILL", "two at once, one a champion, beats one")
	check(one["score"] < Replay.LEAST, "a single small kill is no moment")
	check(Replay.score([{"anim": "death", "uid": 3, "side": 0, "weight": 3}], before, 0)["score"] == 0.0, "losing a unit is not one")
	check(Replay.score([{"anim": "death", "uid": 2, "side": 1, "weight": 3, "how": "recall"}], before, 0)["score"] == 0.0, "nor is sending one home")
	var ult = Replay.score([{"anim": "ultimate", "side": 0, "name": "Red Dawn"}], before, 0)
	check(ult["title"] == "RED DAWN" and ult["score"] >= Replay.LEAST, "an Ultimate carries its name")
	check(Replay.score([{"anim": "nexus_hit", "side": 1, "amount": 9}], before, 0)["title"] == "9 TO THE NEXUS", "a great blow at the Nexus")
	completed = true

# A real battle: the copy comes out exactly as the battle stood, and showing it changes nothing.
func test_the_replay_leaves_no_trace():
	Drama.level = "full"
	var ui = make_ui(7)
	var bot = AIPlayer.new("aggressive", "normal")
	var guard = 0
	while ui.game.phase != "over" and guard < 300:
		guard += 1
		ui._do(bot.choose(ui.game, 0))
	check(ui.game.phase == "over", "the battle ends")
	check(not Replay.offered(ui) and not Replay.wanted(ui), "only the real game shows one")
	var moment = Replay.best.duplicate() if not Replay.best.is_empty() else {"from": 6, "to": 7, "round": 1, "title": "", "serial": ui.battle_serial}
	check(int(moment["to"]) > int(moment["from"]) and int(moment["to"]) <= ui.game.history.size(), "a moment is a stretch of moves")
	var real = ui.game
	var log = ui.board_log.duplicate(true)
	var hist = real.history.duplicate(true)
	var r = Replay.new()
	r.ui = ui
	r.moment = moment
	check(await r._build(), "the battle can be built again up to it")
	check(r.copy.history.size() == int(moment["from"]) and not is_same(r.copy, real), "a copy, stopped where it begins")
	r._swap_in()
	check(is_same(ui.game, r.copy) and ui.watching and ui.BattleFx.speed < r.speed, "shown slower, with nothing to press")
	for a in hist.slice(int(moment["from"]), int(moment["to"])):
		check(r.copy.apply(a), "its moves go through again")
	ui._refresh()
	r._put_back()
	check(is_same(ui.game, real) and not ui.watching and ui.BattleFx.speed == r.speed, "the real battle is back")
	check(ui.board_log == log and real.history == hist, "its History and moves untouched")
	r.free()
	ui.free()
	completed = true

# With perfect timing on, the rings show a fight's blows one by one and the redraw after it leaves them out
# (timing_ui.gd): it must still know who struck whom.
func test_a_fight_shown_by_the_rings_keeps_its_drama():
	Drama.level = "full"
	var u = func(uid, side, health, root = ""):
		var d = {"side": side, "slot": 0, "health": health, "max": 6, "power": 5, "card": "base:recruit", "kw": [], "status": [], "champ": root != ""}
		if root != "":
			d["root"] = root
		return d
	var before = {"units": {1: u.call(1, 0, 6, "base:champ_veyra"), 2: u.call(2, 1, 0), 3: u.call(3, 0, 6, "base:champ_kael")}, "nexus": [20, 0], "round": 3}
	var after = {"units": {1: before["units"][1].duplicate(true), 3: before["units"][3].duplicate(true)}, "nexus": [20, 0], "round": 3}
	var fell = [{"t": "strike", "src": 1, "dst": 2, "amount": 6, "hp": 0, "shown": true}]
	var plan = Fx.plan(before, after, fell, "full")
	var death = plan.filter(func(s): return s["anim"] == "death")
	check(death.size() == 1 and (not death[0].get("fall", false) or death[0].get("by", "") == "blow"), "it fell to a blow, not to a curse: %s" % [death])
	check(plan.any(func(s): return s["anim"] == "react" and s["how"] == "roar" and s["uid"] == 1), "the unit that struck it down rears up")
	var over = after.duplicate(true)
	over.merge({"over": true, "winner": 0}, true)
	var last = Fx.plan(after, over, [{"t": "strike", "src": 3, "nexus": 1, "amount": 5, "shown": true}], "full").filter(func(s): return s["anim"] == "finisher")
	check(last.size() == 1 and last[0]["champ"] == "base:champ_kael", "the final blow is its striker's own: %s" % [last])
	# the replay counts what the rings took off the Nexus
	var ui = make_ui(3)
	Replay.note(ui, [])
	var foe = 1 - ui.ME
	ui.game.phase = "main"
	ui.game.history.append({"type": "pass", "player": 0})
	Replay.ringed = {"was": 20, "now": 2}
	Replay.note(ui, [{"anim": "react", "how": "cheer", "uid": 1, "at": 0.0}])
	check(Replay.ringed.is_empty() and not Replay.best.is_empty() and Replay.best["title"] == "18 TO THE NEXUS", "%d: %s" % [foe, Replay.best])
	Replay.best = {}
	ui.free()
	completed = true
