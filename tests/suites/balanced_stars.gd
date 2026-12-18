extends "res://tests/suite.gd"
# Balanced stars (18 Dec 2026, Thomas: "on Balanced, stars make you weaker"). Enemy rules 17: on Balanced a star
# power counts only part of a power held toward the enemy's Nexus growth and threat (RunPressure.balanced_star_discount,
# the first stars least); Power Fantasy and battles saved under rules 16 count every star whole. The Balanced powers
# step names Champion's Call in awake_powers, so its "Round 1" champion draw comes on Round 1, not Round 3.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const RunPressure = preload("res://src/adventure/run_pressure.gd")
const PowerDials = preload("res://src/engine/power_dials.gd")
const CALL = "base:power_champions_call"

func _frozen(preset):
	return PowerDials.resolve(db, PowerDials.choice(db, {"power_preset": preset}))

func _stars(champ, n) -> Array:
	var out = []
	for i in range(1, 7):
		var id = "base:star_%s_%d" % [champ, i]
		if db.powers.has(id) and out.size() < n:
			out.append(id)
	return out

func _run(preset, stars):
	var run = AdventureRun.new(db)
	run.start("base:adv_ashen_road", "base:champ_veyra", 7, {"powers": [CALL] + stars})
	run.set_power_dials(_frozen(preset))
	return run

func test_balanced_stars_count_less_threat():
	check(AdventureRun.ENEMY_TUNING >= RunPressure.BALANCED_STARS_TUNING, "enemy rules 17 is in use")
	var stars = _stars("veyra", 6)
	check(stars.size() >= 4, "Veyra has star powers to test with (%d)" % stars.size())
	for s in stars:
		check(db.power_kind(s) == "star", s + " is a star power")
	var none = _run(PowerDials.BALANCED_PRESET, [])
	var bal = _run(PowerDials.BALANCED_PRESET, stars)
	var pf = _run(PowerDials.DEFAULT_PRESET, stars)
	check(RunPressure.counted_powers(none) == 1.0, "Balanced with no stars: Champion's Call counts as one power")
	var want = 1.0
	for i in range(stars.size()):
		want += RunPressure.BALANCED_STAR_WEIGHTS[min(i, RunPressure.BALANCED_STAR_WEIGHTS.size() - 1)]
	check(is_equal_approx(RunPressure.counted_powers(bal), want), "Balanced: stars count by their weights (%.2f, want %.2f)" % [RunPressure.counted_powers(bal), want])
	check(RunPressure.counted_powers(bal) < 1.0 + stars.size(), "Balanced: stars count less than whole powers")
	check(bal.enemy_scaling_percent() < _run(PowerDials.BALANCED_PRESET, stars).enemy_scaling_percent() + 0.001, "same run, same growth")
	check(RunPressure.balanced_star_discount(pf) == 0.0, "Power Fantasy: no discount")
	var three = _run(PowerDials.BALANCED_PRESET, stars.slice(0, 3))
	check(RunPressure.counted_powers(three) - 1.0 < 0.5, "Balanced: the first three stars add less than half a power of threat")
	# A battle saved under rules 16 keeps counting every star whole.
	bal.state["status"] = "combat"
	bal.state["combat"] = {"enemy_tuning": RunPressure.BALANCED_STARS_TUNING - 1, "power_dials": _frozen(PowerDials.BALANCED_PRESET)}
	check(RunPressure.counted_powers(bal) == 1.0 + stars.size(), "a battle saved under rules 16 counts every star")
	completed = true

func _game(dials, deck):
	var g = Combat.new(db, 3)
	g.setup({"rules": Combat.RULES, "power_dials": dials, "player": {"cards": deck, "no_shuffle": true, "powers": [CALL]},
		"enemy": {"cards": deck.duplicate()}})
	g.apply({"type": "mulligan", "player": 0, "indices": []})
	g.apply({"type": "mulligan", "player": 1, "indices": []})
	return g

func _champions_in_hand(g) -> int:
	var n = 0
	for c in g.players[0]["hand"]:
		if db.base_of(c) == "base:veyra":
			n += 1
	return n

func test_champions_call_on_round_one_on_balanced():
	var deck = []
	for i in range(30):
		deck.append("base:recruit")
	deck[20] = "base:veyra"
	var bal = _frozen(PowerDials.BALANCED_PRESET)
	check(bal["player"].get("rules", {}).get("awake_powers", []).has(CALL), "the Balanced dial keeps Champion's Call awake")
	var g = _game(bal, deck)
	check(g.round_num == 1 and _champions_in_hand(g) == 1, "Balanced: Champion's Call draws the champion on Round 1")
	var pf = _game(_frozen(PowerDials.DEFAULT_PRESET), deck)
	check(_champions_in_hand(pf) == 1, "Power Fantasy: on Round 1 as before")
	# A battle frozen before (its dial block has no awake_powers) replays as it was played: the draw waits for Round 3.
	var old = bal.duplicate(true)
	old["player"]["rules"].erase("awake_powers")
	var g_old = _game(old, deck)
	check(_champions_in_hand(g_old) == 0, "a battle saved before: still asleep on Round 1")
	completed = true
