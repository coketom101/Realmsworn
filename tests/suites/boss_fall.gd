extends "res://tests/suite.gd"
# A final boss's own ending (2026-12-25, src/ui/drama/boss_fall.gd): which battles get it, how the plan makes room for
# it, that a tap goes straight on, and that its sounds, vibration and the way on wait for it.
const BattleFx = preload("res://src/ui/battle_fx.gd")
const BossFall = preload("res://src/ui/drama/boss_fall.gd")
const Drama = preload("res://src/ui/drama/drama.gd")
const Haptics = preload("res://src/ui/haptics.gd")
const Entrance = preload("res://src/ui/card_entrance.gd")
const Sound = preload("res://src/ui/sound.gd")

const AFTER = {"units": {1: {"side": 0, "slot": 0}, 2: {"side": 1, "slot": 1}, 3: {"side": 1, "slot": 0}}}
const BOSS = {"name": "The Ashen King", "side": 1}

func _won(own := true) -> Array:
	return [{"anim": "lunge", "at": 0.0, "uid": 1, "side": 0}, {"anim": "finisher", "at": 0.5, "loser": 1, "win": true, "slow": true, "own": own, "uid": 1},
		{"anim": "flawless", "at": 1.4}]

func _with_drama(level, body: Callable):
	var was = Drama.level
	Drama.level = level
	body.call()
	Drama.level = was

func test_a_final_boss_falls_after_the_last_blow():
	_with_drama("full", func():
		var plan = BossFall.steps(_won(), AFTER, BOSS)
		var s = BossFall.in_plan(plan)
		check(s != null, "the boss that ends the road falls")
		check(s["at"] > 0.5 + Drama.BLOW_LANDS, "once the champion's blow has landed")
		check(s["uids"] == [3, 2], "what is left of its army goes with it, in the order it stands")
		check(plan.any(func(o): return o["anim"] == "finisher" and o.get("boss", false)), "the victory waits for it")
		check(plan.filter(func(o): return o["anim"] == "flawless")[0]["at"] > s["at"] + BossFall.LENGTH, "so do the feats")
		check(plan.any(func(o): return o["anim"] == "react" and o["uid"] == 1 and o["how"] == "cheer"), "your side cheers")
		check(BattleFx.duration(plan) >= s["at"] + BossFall.LENGTH, "the plan lasts until it is over")
		check(BossFall.broken_at(plan) > s["at"] and BossFall.broken_at(_won()) == 0.0, "the victory's music comes in as it breaks")
		check(BossFall.steps(_won(false), AFTER, BOSS).any(func(o): return o["anim"] == "boss_fall" and o["at"] < s["at"]), "without a champion's blow there is less to wait for"))
	completed = true

func test_other_endings_stay_as_they_are():
	_with_drama("full", func():
		check(BossFall.in_plan(BossFall.steps(_won(), AFTER, {})) == null, "a battle that ends no road")
		var lost = _won()
		lost[1]["win"] = false
		check(BossFall.in_plan(BossFall.steps(lost, AFTER, BOSS)) == null, "a battle lost")
		var plain = _won()
		plain[1]["slow"] = false
		check(BossFall.in_plan(BossFall.steps(plain, AFTER, BOSS)) == null, "reduced effects")
		check(BossFall.in_plan(BossFall.steps([], AFTER, BOSS)) == null, "no plan at all"))
	_with_drama("off", func():
		check(BossFall.in_plan(BossFall.steps(_won(), AFTER, BOSS)) == null, "Battle drama off"))
	completed = true

func test_only_the_boss_that_ends_the_road():
	var ui = make_ui(4242)
	ui.start_adventure("base:adv_ashen_road", "base:starter_veyra", 42)
	var run = ui.run
	var bosses = run.adventure()["nodes"].filter(func(n): return n["type"] == "boss")
	var seen = {}
	for n in bosses:
		var ends = run.is_final_boss(n)
		if seen.has(ends):
			continue
		seen[ends] = true
		ui.start_config({"name": n["name"], "player": {"deck": "base:starter_veyra"}, "enemy": {"deck": "base:starter_orla"}}, 5)
		ui.run = run
		run.state["node"] = n["id"]
		run.state["status"] = "combat"
		var part = ui._screen_part()
		check(part._boss_falling().is_empty(), "not while the battle is still on")
		ui.game.phase = "over"
		ui.game.winner = ui.ME
		check(part._boss_falling().is_empty() != ends, "%s: %s" % [n["name"], "falls" if ends else "is beaten like any other"])
		ui.watching = true
		check(part._boss_falling().is_empty(), "a replay ends as usual")
		ui.watching = false
		ui.game.winner = ui.FOE
		check(part._boss_falling().is_empty(), "nor when it beats you")
	check(seen.has(true), "the road ends with a boss")
	completed = true

func test_it_is_heard_and_felt_and_waited_for():
	_with_drama("full", func():
		var plan = BossFall.steps([{"anim": "phase", "at": 0.0, "side": 1}] + _won(), AFTER, BOSS)
		check(not plan.any(func(s): return s["anim"] == "phase"), "one swing to its end announces no second phase")
		check(BossFall.SOUNDS.count([BossFall.BREAKS, "boss_break"]) == 1, "it breaks with its own sound")
		check(BossFall.SOUNDS.filter(func(s): return s[1] == "boss_crack").map(func(s): return s[0]) == BossFall.CRACKS, "and each crack is heard")
		check(Haptics.RANK["boss_fall"] > Haptics.RANK["win"], "the phone shakes harder for it than for any win"))
	var sound = Sound.new()
	for n in ["boss_crack", "boss_break"]:
		check(sound.has_method("play") and Sound.EXTRA_NAMES.has(n), "%s is one of the game's sounds" % n)
	sound.free()
	completed = true

func test_the_fall_itself():
	for r in Entrance.Painted.library()["regions"].keys() + ["", "nowhere"]:
		check(BossFall.light_of(r).get_luminance() > 0.35, "%s: the light in the cracks can be seen" % r)
	var lines = BossFall.cracks(7)
	check(lines == BossFall.cracks(7) and lines != BossFall.cracks(8), "every boss cracks its own way, always the same")
	for i in range(BossFall.CRACKS.size()):
		check(lines.any(func(l): return l["at"] == i), "crack %d shows" % (i + 1))
	check(BossFall.cracks(7, true).size() < lines.size(), "fewer on the light setting")
	for view in [Vector2(1280, 720), Vector2(1333, 600), Vector2(600, 1333), Vector2(1920, 800)]:
		var f = BossFall.frame_in(view)
		check(Rect2(Vector2.ZERO, view).encloses(f), "it fits a %s table" % str(view))
	var done = [0]
	var fall = BossFall.Fall.new()
	fall.size = Vector2(1280, 720)
	fall.on_done = func(): done[0] += 1
	var tap = InputEventMouseButton.new()
	tap.pressed = true
	fall.now = 0.1
	fall._gui_input(tap)
	check(done[0] == 0, "the tap that ended the battle does not skip it")
	fall.now = 1.0
	fall._gui_input(tap)
	fall.finish()
	check(done[0] == 1, "a tap goes on to the victory, once")
	completed = true
