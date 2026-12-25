extends "res://tests/suite.gd"
# Game feel round 19 (2026-12-12): a buff's stat plate and a Nexus number finish before the board counts its
# animations done (they outlived the plan's count and the next move cut them), while the enemy still moves once it
# has read them land (their hold is an after-touch).
const BattleFx = preload("res://src/ui/battle_fx.gd")
const Juice = preload("res://src/ui/battle_juice.gd")

func test_a_stat_plate_is_counted_until_it_starts_to_fade():
	var plan = [{"anim": "buff", "at": 0.3, "uid": 1, "power": 1, "health": 1}]
	check(is_equal_approx(BattleFx.duration(plan), 0.3 + Juice.STAT_SHOWN), "the plan lasts while the plate reads")
	check(is_equal_approx(Juice.STAT_SHOWN, Juice.STAT_LEAD + 0.6 + Juice.STAT_HOLD), "lead, landing and shine, then the hold")
	check(BattleFx.core_duration(plan) < BattleFx.duration(plan), "the enemy does not wait out the plate's hold")
	check(is_equal_approx(BattleFx.core_duration(plan), 0.3 + BattleFx.Small.READ["buff"]), "a small effect is waited for only until it has read")
	completed = true

func test_a_nexus_number_is_counted_until_it_fades():
	var plan = [{"anim": "lunge", "at": 0.0}, {"anim": "nexus_hit", "at": 0.25, "side": 1, "amount": -3}]
	check(BattleFx.duration(plan) >= 0.25 + BattleFx.NEXUS_READ, "the number and burst finish inside the plan")
	check(BattleFx.NEXUS_READ >= 0.7, "the number fades only from 0.7 s (HudWidgets.FLOAT_STEPS)")
	check(BattleFx.core_duration(plan) < BattleFx.duration(plan), "the enemy reads it land, the rest fast-forwards")
	completed = true
