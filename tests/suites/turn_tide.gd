extends "res://tests/suite.gd"
# Turn the tide (src/engine/turn_tide.gd): badly behind when a round starts, a small goal appears for that round, and
# doing it draws a card and gives mana back. When one appears, each kind of goal, what it pays, what it never does, which
# battles can bring one (src/adventure/tides.gd), the bots, the strip and its moments (src/ui/tide_ui.gd), the switch.
const TurnTide = preload("res://src/engine/turn_tide.gd")
const Tides = preload("res://src/adventure/tides.gd")
const Spotlight = preload("res://src/adventure/spotlight.gd")
const Giants = preload("res://src/adventure/giants.gd")
const Plans = preload("res://src/adventure/plans.gd")
const LastStand = preload("res://src/engine/last_stand.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const AIMission = preload("res://src/ai/ai_mission.gd")
const TideUI = preload("res://src/ui/tide_ui.gd")
const RunRecap = preload("res://src/progression/run_recap.gd")

func battle(theirs = {}, mine = {}):
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	var cfg = {"rules": Combat.RULES, "player": {"cards": filler, "tide": Tides.config()}, "enemy": {"cards": filler}}
	cfg["player"].merge(mine, true)
	cfg["enemy"].merge(theirs, true)
	var gm = Combat.new(db, 7)
	gm.setup(cfg)
	for p in range(2):
		gm.apply({"type": "mulligan", "player": p, "indices": []})
	return gm

# On to the next round: nobody does anything.
func next_round(gm):
	var n = gm.round_num
	for i in range(30):
		if gm.phase == "over" or gm.round_num != n:
			return
		gm.apply({"type": "block", "player": gm.priority, "blocks": []} if gm.phase == "block" else {"type": "pass", "player": gm.priority})

# Nexus fullness in percent and units on the table, then the check a round's start makes.
func stand(gm, mine: int, theirs: int, units: int, foes: int):
	for p in range(2):
		gm.players[p]["nexus"] = max(1, gm.players[p]["max_nexus"] * [mine, theirs][p] / 100)
		gm.players[p]["board"].clear()
		for i in range([units, foes][p]):
			gm.summon(p, "base:recruit")
	gm.events.clear()

func fell(gm, n: int):
	for u in gm.players[1]["board"].slice(0, n):
		u["doomed"] = true
	gm._settle()

func test_badly_behind():
	var gm = battle()
	for x in [[100, 100, 0, 0, false, "an even start"], [100, 100, 1, 4, false, "their board alone, with your Nexus whole"], [40, 90, 1, 1, true, "a Nexus nearly gone"],
			[40, 30, 0, 3, false, "both nearly gone, theirs more"], [40, 90, 4, 1, false, "a low Nexus and twice their board"], [65, 90, 1, 2, true, "low, and their board is stronger"],
			[65, 90, 2, 1, false, "low, but your board is stronger"], [65, 70, 1, 1, false, "low, and theirs too"], [85, 100, 1, 3, true, "a little hurt and overrun"]]:
		stand(gm, x[0], x[1], x[2], x[3])
		check(TurnTide.behind(gm) == x[4], x[5])
	completed = true

func test_a_goal_appears_and_goes():
	var gm = battle()
	next_round(gm)
	check(gm.round_num == 2 and TurnTide.goal(gm).is_empty(), "level: no goal")
	stand(gm, 40, 100, 3, 4)
	var fx = gm.fx.size()
	next_round(gm)
	var now = TurnTide.goal(gm)
	check(not now.is_empty() and now["round"] == 3 and now["got"] == 0 and now["need"] > 0, "badly behind: a goal for this round")
	check(gm.fx.slice(fx).any(func(e): return e.get("t") == "tide" and e["how"] == "set" and e["words"] == TurnTide.goal_words(now)), "the screen hears of it")
	var mine = [gm.players[0]["nexus"], gm.players[0]["hand"].size()]
	var kind = now["kind"]
	stand(gm, 40, 100, 3, 4)
	for u in gm.players[1]["board"]:
		u["cant_attack"] = true
	TurnTide.round_end(gm)
	check(TurnTide.goal(gm).is_empty() and gm.players[0]["tide"]["ends"] == [[kind, "missed"]], "over with the round")
	check([gm.players[0]["nexus"], gm.players[0]["hand"].size()] == mine, "a missed goal costs nothing")
	var seen = []
	for r in range(4, 12):   # still badly behind for many rounds
		stand(gm, 40, 100, 3, 4)
		gm.round_num = r
		TurnTide.round_start(gm)
		if not TurnTide.goal(gm).is_empty():
			seen.append(r)
			check(TurnTide.goal(gm)["kind"] != kind, "never the same kind twice running")
		TurnTide.round_end(gm)
	check(seen == [6], "three rounds apart, twice a battle at the most: %s" % str(seen))
	completed = true

func test_each_kind():
	var gm = battle()
	stand(gm, 40, 100, 3, 4)
	TurnTide.begin(gm, "kill")
	check(TurnTide.goal(gm)["need"] == 2 and TurnTide.goal_words(TurnTide.goal(gm)) == "Defeat 2 enemy units", "against a full board: two")
	fell(gm, 1)
	check(TurnTide.goal(gm)["got"] == 1, "one of two")
	fell(gm, 1)
	check(TurnTide.goal(gm).is_empty() and gm.players[0]["tide"]["ends"].back() == ["kill", "done"], "both")
	# damage to their Nexus, as much of it as your units could do
	gm = battle()
	stand(gm, 40, 100, 4, 2)
	gm.players[0]["attack_token"] = true
	gm.players[1]["attack_token"] = false
	TurnTide.begin(gm, "strike")
	var need = TurnTide.goal(gm)["need"]
	check(need == max(2, ceili(4 * gm.power_of(gm.players[0]["board"][0]) * 0.4)), "a share of your units' Power: %d" % need)
	gm.damage_nexus(0, 1)
	check(TurnTide.goal(gm)["got"] == 0, "your own Nexus doesn't count")
	gm.damage_nexus(1, need + 3)
	gm._settle()
	check(TurnTide.goal(gm).is_empty(), "done")
	check(TurnTide._need(gm, "block") == 0, "nothing to block in your own round")
	# blocking, in the enemy's round, through a real attack
	gm = battle()
	stand(gm, 40, 100, 2, 1)
	gm.players[0]["attack_token"] = false
	gm.players[1]["attack_token"] = true
	gm.priority = 1
	check(TurnTide._need(gm, "strike") == 0, "nothing to strike with in theirs")
	TurnTide.begin(gm, "block")
	check(TurnTide.goal(gm)["need"] == 1, "one attacker can come")
	var foe = gm.players[1]["board"][0]
	check(gm.apply({"type": "attack", "player": 1, "attackers": [{"attacker": foe["uid"]}]}), "it attacks")
	for i in range(4 if gm.phase != "block" else 0):
		gm.apply({"type": "pass", "player": gm.priority})
	check(gm.apply({"type": "block", "player": 0, "blocks": {foe["uid"]: gm.players[0]["board"][0]["uid"]}}), "blocked")
	check(gm.players[0]["tide"]["ends"] == [["block", "done"]], "done")
	# cards, as many as the mana pays for
	gm = battle()
	stand(gm, 40, 100, 0, 2)
	gm.players[0]["hand"] = ["base:recruit", "base:recruit"]
	gm.players[0]["gems"] = 1
	gm.players[0]["mana"] = 1
	check(TurnTide._need(gm, "cards") == 0, "one card isn't a goal")
	gm.players[0]["mana"] = 10
	TurnTide.begin(gm, "cards")
	check(TurnTide.goal(gm)["need"] == 2, "as many as you could play")
	for i in range(2):
		gm.priority = 0
		check(gm.apply({"type": "play", "player": 0, "index": 0}), "a card")
	check(gm.players[0]["tide"]["ends"] == [["cards", "done"]], "done")
	check(TurnTide._need(gm, "kill") == 1, "one of two")
	gm.players[1]["board"].clear()
	check(TurnTide._need(gm, "kill") == 0, "nobody there to defeat")
	completed = true

func test_what_it_pays():
	var gm = battle()
	stand(gm, 40, 100, 1, 1)
	var me = gm.players[0]
	me["gems"] = 5
	me["mana"] = 0
	me["spell_mana"] = 0
	var hand = me["hand"].size()
	var deck = me["deck"].size()
	TurnTide.begin(gm, "kill")
	fell(gm, 1)
	check(me["mana"] == 3 and me["spell_mana"] == 0, "3 mana back")
	check(me["hand"].size() == hand + 1 and me["deck"].size() == deck - 1, "and a card")
	check(gm.fx.any(func(e): return e.get("t") == "tide" and e["how"] == "done"), "the screen hears of it")
	stand(gm, 40, 100, 1, 1)   # full gems: what is left over is kept for spells, never more than fits
	me["mana"] = 4
	me["deck"] = []
	hand = me["hand"].size()
	TurnTide.begin(gm, "kill")
	fell(gm, 1)
	check(me["mana"] == 5 and me["spell_mana"] == 2, "one gem was empty, two go to spells")
	check(me["hand"].size() == hand and gm.phase != "over", "an empty deck is left alone")
	check(RunRecap.battle_summary(gm, 0, "The Pale Warden")["tides"] == 2, "the run hears of both")
	completed = true

func test_never_beside_something_else():
	var gm = battle({"plans": Plans.setup_of([Plans.plan("firestorm")], 2)})
	stand(gm, 40, 100, 3, 4)
	next_round(gm)
	check(TurnTide.EnemyPlans.coming(gm).size() > 0 and TurnTide.goal(gm).is_empty(), "a boss's plan comes first")
	gm = battle()
	stand(gm, 40, 100, 3, 4)
	gm.round_num = 4
	gm.stand_side = 0
	TurnTide.round_start(gm)
	check(TurnTide.goal(gm).is_empty(), "the final round has one thing to do")
	gm.stand_side = LastStand.NO_STAND
	TurnTide.round_start(gm)
	check(not TurnTide.goal(gm).is_empty(), "(else there would be one)")
	gm = battle()
	gm.players[0].erase("tide")
	stand(gm, 40, 100, 3, 4)
	next_round(gm)
	fell(gm, 2)
	check(not TurnTide.on(gm) and gm.phase != "over", "a battle without them is as before")
	completed = true

func test_which_battles():
	var kinds = {}
	for adv in ["base:adv_ashen_road", "base:adv_crown_of_ash", "base:adv_nightmare_crown"]:
		for s in range(1, 4):
			var run = AdventureRun.new(db)
			run.start(adv, "base:champ_veyra", s)
			for f in ["set_portents", "set_living_ground", "set_missions", "set_wild_monsters", "set_gilded", "set_giants", "set_spotlight"]:
				run.call(f, true)
			for n in run.adventure()["nodes"].filter(func(x): return x["type"] in ["encounter", "elite", "boss"]):
				var giant = not Giants.of_enemy(n["enemy"]).is_empty()
				check(Tides.fits(run, n) == (Spotlight.of(run, n) == Spotlight.TALK and not giant), "%s %s: only where nothing else is going on" % [adv, n["id"]])
				if Tides.fits(run, n):
					kinds[n["type"]] = true
	check(kinds.has("encounter") and kinds.has("boss"), "plain battles and bosses have them: %s" % str(kinds))
	var run = AdventureRun.new(db)
	run.start("base:adv_ashen_road", "base:champ_veyra", 5)
	var n = run.adventure()["nodes"].filter(func(x): return x["type"] == "encounter" and Tides.fits(run, x))[0]
	run.state["node"] = n["id"]
	check(not run.encounter_config()["player"].has("tide"), "off unless the battle froze them on")
	run.state["combat"] = {"tide": true}
	check(run.encounter_config()["player"].get("tide", {}) == Tides.config(), "on")
	run.state["guided"] = "x"
	check(not Tides.on(run) and not Tides.fits(run, n), "never in the guided adventure")
	completed = true

func test_bots_and_replays():
	var ends = []
	for turn in range(2):   # the same battle twice, and once more from a copy half way
		var gm = battle()
		stand(gm, 45, 100, 2, 3)
		var copy = null
		for i in range(400):
			if gm.phase == "over":
				break
			if i == 40:
				copy = gm.clone()
				check(copy.players[0]["tide"] == gm.players[0]["tide"], "a copy keeps the goal")
			check(gm.apply(AIPlayer.new().choose(gm, gm.priority)), "a legal move")
		ends.append([gm.winner, gm.round_num, gm.players[0]["tide"]["ends"], gm.players[0]["tide"]["set"]])
	check(ends[0] == ends[1] and ends[0][3] > 0, "the same goals each time: %s" % str(ends[0]))
	var gm = battle()
	stand(gm, 40, 100, 3, 4)
	gm.priority = 0
	var plain = [AIMission.planks(gm, 1, 3), AIMission.candle(gm, 1), AIMission.position(gm, 0), AIMission.position(gm, 1)]
	TurnTide.begin(gm, "kill")
	check(AIMission.candle(gm, 1) > plain[1] and AIMission.planks(gm, 1, 3) == plain[0], "a bot on your side wants what the goal wants")
	gm.priority = 1
	check(AIMission.candle(gm, 1) == plain[1] and AIMission.position(gm, 1) == plain[3], "the enemy knows nothing of it")
	completed = true

# ---------- on the screen ----------
func test_the_strip_and_its_moments():
	var ui = make_ui(3)
	for shot in [["tide_goal", "Defeat 2 enemy units", "0/2"], ["tide_half", "Defeat 2 enemy units", "1/2"], ["tide_strike", "Deal ", "0/"]]:
		ui.screenshot_setup(shot[0])
		var strip = ui.plan_widget
		check(is_instance_valid(strip) and strip.name == "TideStrip", "%s: a strip" % shot[0])
		if not is_instance_valid(strip):
			continue
		check(strip.line.begins_with(shot[1]) and strip.tally.begins_with(shot[2]), "%s: %s %s" % [shot[0], strip.line, strip.tally])
		check(strip.gain == "This round, for a card and 3 mana", "what it brings: %s" % strip.gain)
		check(strip.has_meta("tap_tip") and strip.tooltip_text.contains("Miss it and nothing happens"), "a tap tells the whole of it")
		check(ui._screen_part().talk_part()._quiet(), "nobody talks over it")
	ui.screenshot_setup("tide_turned")
	check(ui.plan_widget == null, "done: it is gone")
	check(ui.game.players[0]["mana"] == 4, "the mana shows")
	var out = TideUI.steps([{"t": "tide", "how": "step"}, {"t": "tide", "how": "done", "words": "x"}, {"t": "tide", "how": "missed"}, {"t": "tide", "how": "set", "words": "y"}], [{"anim": "hit", "at": 1.0}], true)
	check(out.map(func(s): return s["anim"]) == ["hit", "tide_step", "tide_done", "tide_set"], "a moment for each, none for a missed one")
	completed = true

func test_the_switch():
	var ui = make_ui(9)
	check(not ui.tide_on(), "tests and tools play without goals")
	ui.tide_live = true
	check(ui.tide_on(), "on")
	ui.profile["settings"]["turn_tide"] = false
	check(not ui.tide_on(), "the setting turns them off")
	ui.profile["settings"]["turn_tide"] = true
	ui.profile["intro"] = {}
	ui.profile["unlock_ladder"] = "on"
	check(not ui.tide_on(), "a new player meets them after a first win")
	ui.profile["intro"] = {"all": true}
	var run = AdventureRun.new(db)
	run.start("base:adv_ashen_road", "base:champ_veyra", 5)
	ui.run = run
	var n = run.adventure()["nodes"].filter(func(x): return x["type"] == "encounter" and Tides.fits(run, x))[0]
	run.state["node"] = n["id"]
	run.state["status"] = "combat"
	run.state["combat"] = {"seed": 3, "history": []}
	ui.start_run_battle()
	check(ui.game.players[0].has("tide") and run.state["combat"]["tide"], "the battle has them, and keeps them")
	ui.profile["settings"]["turn_tide"] = false
	ui.start_run_battle()
	check(ui.game.players[0].has("tide"), "a battle that is resumed stays as it was")
	completed = true
