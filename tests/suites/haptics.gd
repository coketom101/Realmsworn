extends "res://tests/suite.gd"
# Game feel round 18 (2026-12-12): phone buzzes on battle impacts (src/ui/haptics.gd).
const Haptics = preload("res://src/ui/haptics.gd")

func test_bigger_shakes_buzz_longer_and_harder():
	check(Haptics.length_ms(2.0) < Haptics.length_ms(11.0) and Haptics.length_ms(11.0) < Haptics.length_ms(18.0), "longer for a bigger shake")
	check(Haptics.length_ms(100.0) <= 55 and Haptics.length_ms(0.0) >= 10, "always a short tick, never a long rumble")
	check(Haptics.amplitude(2.0) < Haptics.amplitude(18.0) and Haptics.amplitude(40.0) <= 1.0, "harder for a bigger shake")
	completed = true

func test_buzzes_are_spaced_and_skip_fast_forwards():
	Haptics._busy_until = -100000   # (a suite that ran before this one may have left a pattern running)
	check(Haptics.due(4.0, 1000, 0, 1.0), "a blow buzzes")
	check(not Haptics.due(1.0, 1000, 0, 1.0), "the gentlest settle does not")
	check(not Haptics.due(4.0, 1050, 1000, 1.0), "two blows 50 ms apart are one buzz")
	check(not Haptics.due(4.0, 1000, 0, 3.0), "nothing while the board fast-forwards")
	completed = true

func test_never_on_outside_a_phone():
	var ui = make_ui(61)
	ui.apply_settings()
	check(not ui.BattleFx.Haptics.on, "the vibrate setting does nothing on a PC (or in the tests)")
	ui.free()
	completed = true
