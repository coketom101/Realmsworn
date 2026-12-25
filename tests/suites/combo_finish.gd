extends "res://tests/suite.gd"
# A long chain of damage (src/ui/combo_finish.gd): hit by hit, each one sooner, bigger and higher than the last, then a
# breath and one big last hit with the damage of the whole chain. Shorter moves play as they always did.
const BattleFx = preload("res://src/ui/battle_fx.gd")
const Combo = preload("res://src/ui/combo_finish.gd")
const Juice = preload("res://src/ui/battle_juice.gd")
const Haptics = preload("res://src/ui/haptics.gd")
const Drama = preload("res://src/ui/drama/drama.gd")
const Camera = preload("res://src/ui/drama/camera.gd")
const Replay = preload("res://src/ui/drama/instant_replay.gd")
const Small = preload("res://src/ui/small_moments.gd")
const Effects = preload("res://src/engine/effects.gd")

func _all(steps, anim) -> Array:
	return steps.filter(func(s): return s["anim"] == anim)

func _bolt(src, dst, hurt, p = 0) -> Dictionary:
	return {"t": "zap", "p": p, "src": src, "dst": dst, "hurt": hurt, "amount": hurt, "foe": 1 - p, "hp": 5, "kind": "hurt"}

# `n` times `amount` damage to `target` from one of your units: [battle, before, events, the enemy units].
func _chain(n, target = "enemy_nexus", amount = 3, foes = 0, side = 0) -> Array:
	var g = make_game()
	var src = runner.put(g, side, "base:recruit")
	var units = []
	for i in range(foes):
		units.append(runner.put(g, 1 - side, "base:troll"))
	var before = BattleFx.snapshot(g)
	var start = g.fx.size()
	for i in range(n):
		Effects.run_list(g, [{"op": "damage", "target": target, "amount": amount}], {"player": side, "source": src["uid"]}, 1)
	g._resolve_events()
	return [g, before, g.fx.slice(start), units]

func _plan(c, level = "full") -> Array:
	return BattleFx.plan(c[1], BattleFx.snapshot(c[0]), c[2], level)

func test_what_counts_as_a_long_chain():
	var five = []
	for i in range(5):
		five.append(_bolt(1, 9, 2))
	var c = Combo.read(five)
	check(c.get("beats", 0) == 5 and c["total"] == 10 and c["hits"] == 5 and c["side"] == 0, "five hits one after another: " + str(c))
	check(c["sum"] == [2, 4, 6, 8, 10] and c["count"] == [1, 2, 3, 4, 5], "and the count climbs with each")
	check(Combo.read(five.slice(0, 4)).is_empty(), "four are not a long chain")
	check(Combo.read(five.map(func(e): return _bolt(1, 9, 1))).is_empty(), "five hits for 1 are not worth a finish")
	var burn = range(6).map(func(i): return _bolt(1, 10 + i, 2))
	check(Combo.read(burn).is_empty(), "one spell on six units is one effect, not a chain")
	var burns = []
	for i in range(5):
		burns.append_array(burn)
	c = Combo.read(burns)
	check(c["beats"] == 5 and c["hits"] == 30 and c["total"] == 60, "five such spells are five beats of six hits")
	check(Combo.read(five.map(func(e): return _bolt(1, 9, 2).merged({"foe": 0}, true))).is_empty(), "hurting your own side is no combo")
	check(Combo.read(five.map(func(e): return _bolt(1, 9, 0))).is_empty(), "nor are hits a Barrier eats")
	check(Combo.read(five.map(func(e): return _bolt(1, 9, 2, 1)))["side"] == 1, "the enemy's chains count too")
	# an ordinary blow ends what went before it, a Volley's blades are hits of the chain
	var blow = {"t": "strike", "p": 0, "src": 1, "dst": 9, "amount": 4, "hp": 3}
	check(Combo.read(five.slice(0, 3) + [blow] + five.slice(0, 4)).is_empty(), "blows in between: the fight, not a chain")
	c = Combo.read([blow] + five)
	check(c["beats"] == 5 and c["from"] == 1, "a chain set off by a blow starts after it")
	var blades = range(6).map(func(i): return {"t": "strike", "p": 0, "src": 20 + i, "nexus": 1, "amount": 2, "nx": 18 - 2 * i, "blade": true})
	c = Combo.read(blades)
	check(c["beats"] == 6 and c["total"] == 12, "six blades are a chain")
	completed = true

func test_beats_come_sooner_then_a_breath():
	for n in [5, 8, 12]:
		var t = Combo.Kit.times(n)
		check(t.size() == n and t[0] == 0.0, "a time for each beat")
		for i in range(2, n - 1):
			check(t[i] - t[i - 1] <= t[i - 1] - t[i - 2] + 0.0001, "each gap is no longer than the one before (%d)" % n)
		check(t[n - 1] - t[n - 2] > (t[n - 2] - t[n - 3]) * 1.5, "then a breath before the last")
		check(t[n - 2] <= Combo.WINDOW + 0.001, "and never a long wait")
		check(Combo.Kit.times(n, false)[-1] < t[-1], "quicker at 2x and 3x")
		for i in range(1, n):
			check(Combo.Kit.power(i, n) > Combo.Kit.power(i - 1, n), "every beat is stronger")
		check(Combo.Kit.power(n - 1, n) == 1.0 and Combo.Kit.power(n - 2, n) <= 0.71, "the last by far")
	var many = []
	for i in range(40):
		many.append(_bolt(1, 9, 1))
	var c = Combo.read(many)
	check(c["beats"] == Combo.MOST_BEATS and c["hits"] == 40 and c["sum"][-1] == 40, "forty hits share twelve beats and none is lost")
	check(c["count"][-1] - c["count"][-2] == 1, "the last hit still lands alone")
	completed = true

func test_a_chain_plays_hit_by_hit():
	var c = _chain(6)
	var steps = _plan(c)
	var run = _all(steps, "combo_run")
	check(run.size() == 1 and run[0]["total"] == 18 and run[0]["hits"] == 6 and run[0]["beats"].size() == 6, "one combo of 18 damage in 6 hits")
	var hits = _all(steps, "nexus_hit")
	check(hits.size() == 6 and hits.all(func(h): return h["amount"] == 3), "the Nexus takes six hits of 3, not one of 18")
	for i in range(1, hits.size()):
		check(hits[i]["at"] > hits[i - 1]["at"] and hits[i]["from"] == hits[i - 1]["to"], "one after another, each from where the last left it")
		check(Combo.font(hits[i], 28) >= Combo.font(hits[i - 1], 28) and hits[i]["combo"] > hits[i - 1]["combo"], "each bigger")
	check(hits[-1]["to"] == c[0].players[1]["nexus"] and Combo.font(hits[-1], 28) > Combo.font(hits[-2], 28), "the last is the biggest and ends on the real count")
	check(is_equal_approx(run[0]["at"], hits[0]["at"]) and is_equal_approx(run[0]["at"] + run[0]["beats"][-1]["at"], hits[-1]["at"]), "the counter keeps time with the hits")
	var bolts = _all(steps, "zap")
	check(bolts.size() == 6, "a bolt for each")
	for i in range(6):
		check(is_equal_approx(bolts[i]["at"] + bolts[i]["flight"], hits[i]["at"]), "and each hit lands with its own bolt")
	check(BattleFx.duration(steps) >= hits[-1]["at"] + Combo.HOLD and BattleFx.core_duration(steps) >= hits[-1]["at"] + 0.5, "the game waits until the total has been read")
	check(Small.big(steps), "it is one of the big moments")
	# shorter moves, reduced effects and Battle drama off: as before
	var four = _plan(_chain(4))
	check(_all(four, "combo_run").is_empty() and _all(four, "nexus_hit").size() == 1, "four hits play as they always did")
	check(_all(_plan(c, "reduced"), "combo_run").is_empty() and _plan(c, "off").is_empty(), "nothing extra with reduced effects or none")
	var keep = Drama.level
	Drama.level = "off"
	check(_all(_plan(c), "combo_run").is_empty(), "nor with Battle drama off")
	Drama.level = "light"
	check(_all(_plan(c), "combo_run").size() == 1, "but on phones")
	Drama.level = keep
	completed = true

func test_units_that_fall_in_a_chain():
	var c = _chain(6, "all_enemies", 1, 3)
	var hp = c[1]["units"][c[3][0]["uid"]]["health"]
	var steps = _plan(c)
	var run = _all(steps, "combo_run")[0]
	var land = run["at"] + run["beats"][hp - 1]["at"]
	check(_all(steps, "hit").is_empty(), "all three fell")
	var falls = _all(steps, "death")
	check(falls.size() == 3 and falls.all(func(d): return d["at"] >= land and d["at"] < land + 0.4), "they fall as the hit that kills them lands, not at the first one")
	check(run["beats"][0]["marks"].size() == 3 and run["beats"][0]["marks"][0]["hurt"] == 1, "and still show every hit they take")
	check(run["word"] == "TRIPLE KILL" and _all(steps, "callout").is_empty(), "the kills are named under the total, not over it")
	check(run["total"] == 3 * hp, "only damage that was dealt is counted: %d" % run["total"])
	completed = true

func test_the_enemys_chain_and_the_last_blow():
	var steps = _plan(_chain(5, "enemy_nexus", 2, 0, 1))
	check(_all(steps, "combo_run")[0]["side"] == 1 and _all(steps, "nexus_hit").all(func(h): return h["side"] == 0), "the enemy's chain on you is counted as theirs")
	var c = _chain(5, "enemy_nexus", 10)
	check(c[0].phase == "over" or c[0].players[1]["nexus"] <= 0, "ten a hit ends it")
	c[0]._check_winner()
	steps = _plan(c)
	var run = _all(steps, "combo_run")
	if run.size() == 1:   # (a Nexus with little left may be gone before the fifth hit)
		check(run[0]["ends"] and _all(steps, "finisher").size() == 1, "the finishing blow takes over from it")
		check(Combo.length(run[0]) < run[0]["beats"][-1]["at"] + Combo.HOLD, "without a second big moment behind it")
	var ends = {"anim": "combo_run", "at": 0.0, "side": 0, "total": 20, "ends": true, "beats": [{"at": 0.0, "power": 0.0}, {"at": 0.4, "power": 1.0}]}
	check(Combo.sounds(ends).all(func(s): return s[1] == "combo_hit"), "nor a second slam")
	completed = true

func test_sound_buzz_camera_and_replay():
	var steps = _plan(_chain(7, "enemy_nexus", 2))
	var notes = Juice.sound_times(steps).filter(func(s): return s[1] == "combo_hit")
	check(notes.size() == 6, "a note for each hit but the last")
	for i in range(1, notes.size()):
		check(notes[i][0] > notes[i - 1][0] and notes[i][2] > notes[i - 1][2] and notes[i][3] > notes[i - 1][3], "each higher and louder than the one before")
	check(Juice.sound_times(steps).any(func(s): return s[1] == "combo_end"), "and a slam for the last")
	var thuds = Juice.sound_times(steps).filter(func(s): return s[1] == "nexus").map(func(s): return s[3])
	check(thuds.size() >= 4 and thuds[0] < -8.0 and thuds[-1] == 0.0, "the thuds grow with it: " + str(thuds))
	var Sound = load("res://src/ui/sound.gd")
	for name in ["combo_hit", "combo_end"]:
		var data = Sound.samples(name)
		var peak = 0.0
		for v in data:
			peak = maxf(peak, absf(v))
		check(data.size() > 1000 and peak > 0.3 and peak <= 1.0, "%s can be heard and does not crackle (%.2f)" % [name, peak])
	var buzz = Haptics.of_plan(_all(steps, "combo_run")).map(func(b): return int(Haptics.RANK[b[1]]))
	check(buzz.size() == 7 and buzz[0] == 0 and buzz[-1] == 3 and buzz.max() == 3, "the phone buzzes harder with every hit: " + str(buzz))
	for i in range(1, buzz.size()):
		check(buzz[i] >= buzz[i - 1], "never softer again")
	var look = Camera.moments(steps)
	check(look.size() == 1 and look[0]["how"] == "combo" and look[0]["build"] > 0.3, "the camera leans in while it builds")
	check(Replay.score(steps, {"units": {}, "nexus": [20, 20]}, 0)["title"] == "14 DAMAGE AT ONCE", "and it can be the moment played again")
	completed = true
