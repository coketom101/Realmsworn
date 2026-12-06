extends "res://tests/suite.gd"
# Realmsworn 2.0: the extra battle sound moments (battle_sounds.gd) and the code-made sounds behind them.
const BattleSounds = preload("res://src/ui/battle_sounds.gd")
const Sound = preload("res://src/ui/sound.gd")

func _snap(units, nexus = [20, 20], token = [true, false], round_num = 1):
	return {"units": units, "nexus": nexus, "token": token, "round": round_num}

func _unit(side, health, power, max_hp, kw = []):
	return {"side": side, "health": health, "power": power, "max": max_hp, "kw": kw}

func test_moments_from_changes():
	var before = _snap({1: _unit(0, 3, 2, 3), 2: _unit(1, 4, 3, 4)})
	check(BattleSounds.moments(before, before).is_empty(), "no change, no sound")
	check(BattleSounds.moments({}, before).is_empty(), "nothing to compare, no sound")
	var fight = _snap({1: _unit(0, 1, 2, 3), 2: _unit(1, 2, 3, 4)})
	var m = BattleSounds.moments(before, fight)
	check(m.has("clash") and m.has("sweat"), "both sides struck, one left on 1 health")
	var buffed = _snap({1: _unit(0, 4, 3, 4), 2: _unit(1, 4, 3, 4)})
	check(BattleSounds.moments(before, buffed) == ["buff"], "a small buff")
	var flexed = _snap({1: _unit(0, 3, 6, 3), 2: _unit(1, 4, 3, 4)})
	check(BattleSounds.moments(before, flexed) == ["flex"], "a big boost")
	var weak = _snap({1: _unit(0, 3, 1, 3), 2: _unit(1, 4, 3, 4, ["barrier"])})
	var w = BattleSounds.moments(before, weak)
	check(w.has("debuff") and w.has("keyword"), "a weakened unit and a keyword gained")
	check(BattleSounds.moments(before, before, 2, 1) == ["resolve"], "a spell resolves")
	check(BattleSounds.moments(before, _snap(before["units"], [20, 20], [false, false])) == ["token"], "the attack token used")
	check(BattleSounds.moments(before, _snap(before["units"], [20, 20], [false, true], 2)).is_empty(), "a new round moves the token silently")
	check(BattleSounds.moments(before, _snap(before["units"], [20, 0])).has("explode"), "a Nexus destroyed")
	var many = _snap({1: _unit(0, 1, 6, 3, ["tough"]), 2: _unit(1, 2, 1, 4)}, [0, 20])
	check(BattleSounds.moments(before, many, 1, 0).size() == BattleSounds.MAX_MOMENTS, "at most a few at once")
	completed = true

func test_moment_sounds_are_made():
	for name in Sound.MOMENT_NAMES:
		var data = Sound.samples(name)
		check(data.size() > 0, "%s has a clip" % name)
		var peak = 0.0
		for v in data:
			peak = max(peak, abs(v))
		check(peak > 0.02 and peak <= 1.2, "%s is audible and does not clip much (%.2f)" % [name, peak])
	completed = true

func test_click_sounds_by_label():
	var Main = load("res://src/ui/main.gd")
	check(Main.click_sound("BACK") == "back", "back")
	check(Main.click_sound("◀ BACK") == "back", "back with an arrow")
	check(Main.click_sound("START") == "confirm", "start")
	check(Main.click_sound("Settings") == "click", "anything else clicks")
	check(Main.click_sound("") == "click", "no label clicks")
	completed = true

func test_enemy_play_is_revealed_first():
	var BattleFx = load("res://src/ui/battle_fx.gd")
	var before = {"units": {}, "nexus": [20, 20], "round": 1, "token": [true, false]}
	var after = {"units": {7: {"side": 1, "card": "base:troll", "health": 5, "power": 5, "max": 5, "slot": 0, "kw": [], "status": []}},
		"nexus": [20, 20], "round": 1, "token": [true, false]}
	var events = [{"t": "play", "p": 1, "card": "base:troll", "type": "unit"}]
	var steps = BattleFx.plan(before, after, events, "full")
	var reveal = steps.filter(func(s): return s["anim"] == "reveal")
	var summon = steps.filter(func(s): return s["anim"] == "summon")
	check(reveal.size() == 1 and reveal[0]["at"] == 0.0 and reveal[0]["card"] == "base:troll", "the enemy's card is shown first")
	check(summon.size() == 1 and summon[0]["at"] >= BattleFx.REVEAL_LEAD, "and lands once it has been seen")
	check(BattleFx.duration(steps) >= BattleFx.REVEAL_LEAD + BattleFx.REVEAL_FLY, "the move lasts long enough to show it")
	var mine = BattleFx.plan(before, {"units": {7: after["units"][7].merged({"side": 0}, true)}, "nexus": [20, 20], "round": 1, "token": [true, false]},
		[{"t": "play", "p": 0, "card": "base:troll", "type": "unit"}], "full")
	check(mine.filter(func(s): return s["anim"] == "reveal").is_empty(), "your own plays fly from your hand instead")
	check(BattleFx.plan(before, after, events, "reduced").filter(func(s): return s["anim"] == "reveal").is_empty(), "reduced effects skip it")
	completed = true
