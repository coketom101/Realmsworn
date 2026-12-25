extends "res://tests/suite.gd"
# A blow's weight (2026-12-25, src/ui/blow_weight.gd): a small unit taps, a giant shakes the board. And the small
# moments that play together (src/ui/small_moments.gd).
const BattleFx = preload("res://src/ui/battle_fx.gd")
const Blows = preload("res://src/ui/blow_weight.gd")
const Small = preload("res://src/ui/small_moments.gd")
const Haptics = preload("res://src/ui/haptics.gd")
const Juice = preload("res://src/ui/battle_juice.gd")

func test_a_blow_weighs_what_its_unit_is_worth_on_this_table():
	check(Blows.tier(1, 4.0, 0) == Blows.TAP, "a 1-Power unit taps")
	check(Blows.tier(4, 4.0, 1) == Blows.SOLID, "an ordinary one hits")
	check(Blows.tier(7, 4.0, 1) == Blows.HEAVY, "one well above the rest hits hard")
	check(Blows.tier(12, 4.0, 1) == Blows.GIANT, "a giant's blow shakes the board")
	check(Blows.tier(12, 30.0, 1) == Blows.TAP and Blows.tier(20, 60.0, 1) == Blows.SOLID, "late in a run 12 Power is small, but 20 is never a tap")
	check(Blows.tier(3, 1.0, 3) <= Blows.HEAVY and Blows.tier(6, 1.0, 1) <= Blows.HEAVY, "small numbers never play the giant")
	var last = -1
	for power in range(0, 60):
		var t = Blows.tier(power, 12.0, 1)
		check(t >= last, "more Power is never a lighter blow (%d)" % power)
		last = t
	completed = true

func test_heavier_blows_are_more_of_everything():
	for t in range(1, 4):
		var a = Blows.PROFILES[t - 1]
		var b = Blows.PROFILES[t]
		for k in ["beat", "quake", "stop"]:
			check(b[k] > a[k], "%s grows from weight %d to %d" % [k, t - 1, t])
	for pair in [["tap", "solid"], ["solid", "heavy"], ["heavy", "giant"]]:
		check(_buzz(pair[1]) > _buzz(pair[0]), "the phone buzzes harder for %s than for %s" % [pair[1], pair[0]])
	completed = true

func _buzz(name) -> float:
	return Haptics.PATTERNS[name].reduce(func(sum, b): return sum + b[1] * b[2], 0.0)

func test_two_attackers_strike_with_their_own_weight():
	var g = make_game()
	for card in ["base:recruit", "base:gorebull", "base:recruit"]:
		g.summon(0, card)
	var before = BattleFx.snapshot(g)
	var uids = before["units"].keys()
	before["units"][uids[0]]["power"] = 1
	before["units"][uids[2]]["power"] = 2
	before["units"][uids[1]]["power"] = 14
	var after = before.duplicate(true)
	after["nexus"] = [before["nexus"][0], before["nexus"][1] - 15]
	var events = [{"t": "strike", "src": uids[0], "nexus": 1, "amount": 1}, {"t": "strike", "src": uids[1], "nexus": 1, "amount": 14}]
	var plan = BattleFx.plan(before, after, events, "full")
	var lunges = plan.filter(func(s): return s["anim"] == "lunge")
	check(lunges.size() == 2, "both strike")
	if lunges.size() == 2:
		check(lunges[0]["blow"] == Blows.TAP and lunges[1]["blow"] == Blows.GIANT, "one taps, the other is a giant")
		check(lunges[1]["at"] > lunges[0]["at"], "one after the other")
	completed = true

func test_small_moments_play_together_and_big_ones_do_not_shrink():
	check(Small.spread(1, 0.1) == 0.1 and is_equal_approx(Small.spread(3, 0.1), 0.1), "a few keep their own beat")
	for n in range(2, 14):
		check((n - 1) * Small.spread(n, 0.1) <= Small.WINDOW + 0.001, "%d of them start inside one short window" % n)
	check(Small.big([{"anim": "level_up", "at": 0.0}]) and not Small.big([{"anim": "buff", "at": 0.0}]), "a level-up is big, a buff is not")
	var buff = [{"anim": "buff", "at": 0.0, "uid": 1, "power": 1, "health": 1}]
	check(BattleFx.core_duration(buff) < Juice.duration_of("buff"), "nobody waits out a buff")
	var level = [{"anim": "level_up", "at": 0.0, "uid": 1}]
	check(BattleFx.core_duration(level) >= Juice.duration_of("level_up") - 0.001, "a level-up is still watched")
	completed = true
