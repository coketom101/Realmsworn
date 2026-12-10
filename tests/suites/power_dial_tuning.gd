extends "res://tests/suite.gd"
# Power dials phase 5 (2026-12-09, tools/balance_loop.py): levers the balance loop tunes. Star powers and adventure
# powers sleep until Round 3 on Balanced (wake_round_star / wake_round_power), and dial steps carry their own numbers
# per difficulty tier ("tiers"), so Balanced Nightmares can differ from Balanced 1-star adventures while Power
# Fantasy stays exactly as it was.
const PowerDials = preload("res://src/engine/power_dials.gd")

func _frozen(preset, tier = ""):
	return PowerDials.resolve(db, PowerDials.choice(db, {"power_preset": preset}), tier)

func _game(preset, powers):
	var g = Combat.new(db, 5)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	g.setup({"rules": Combat.RULES, "power_dials": _frozen(preset), "player": {"cards": filler, "powers": powers}, "enemy": {"cards": filler}})
	g.apply({"type": "mulligan", "player": 0, "indices": []})
	g.apply({"type": "mulligan", "player": 1, "indices": []})
	return g

# Veyra's 1-star adds a level-up head start at Game Start: on Balanced it waits for Round 3 (and is halved).
func test_balanced_star_powers_wake_on_round_three():
	var key = "allies_survived_damage"
	var pf = _game(PowerDials.DEFAULT_PRESET, ["base:star_veyra_1"])
	var bal = _game(PowerDials.BALANCED_PRESET, ["base:star_veyra_1"])
	check(int(pf.players[0]["counters"].get(key, 0)) == 2, "Power Fantasy: head start at once")
	check(int(bal.players[0]["counters"].get(key, 0)) == 0, "Balanced Round 1: the star still sleeps")
	bal._start_round()
	check(int(bal.players[0]["counters"].get(key, 0)) == 0, "Balanced Round 2: still asleep")
	bal._start_round()
	bal._resolve_events()
	check(bal.round_num == 3 and int(bal.players[0]["counters"].get(key, 0)) == 1, "Balanced Round 3: the Game Start head start arrives, halved (%s)" % bal.players[0]["counters"].get(key))
	bal._start_round()
	bal._resolve_events()
	check(int(bal.players[0]["counters"].get(key, 0)) == 1, "it arrives once")
	completed = true

# Power Fantasy and the steps above it carry no tier numbers: every tier resolves to the plain dials.
func test_power_fantasy_has_no_tier_numbers():
	for pre in ["base:preset_power_fantasy", "base:preset_heroic", "base:preset_mythic"]:
		var plain = _frozen(pre)
		for t in PowerDials.tiers(db):
			check(_frozen(pre, t["id"]) == plain, "%s is the same on %s" % [pre, t["id"]])
	completed = true

func test_step_tier_numbers_and_the_panel_add_up():
	var m = PowerDials.merge_tier({"enemy_nexus": 0.8, "enemy_gems": 1}, {"enemy_nexus": 1.5, "enemy_gems": 1, "gold": 2.0})
	check(is_equal_approx(m["enemy_nexus"], 1.2) and int(m["enemy_gems"]) == 2 and m["gold"] == 2.0, "multipliers multiply, gems add: " + str(m))
	check(PowerDials.merge_tier({"enemy_gems": 3}, {"enemy_gems": 3})["enemy_gems"] == 3, "clamped to the range")
	# Balanced carries its own Nightmare numbers; your tier panel goes on top of them.
	var bal = _frozen(PowerDials.BALANCED_PRESET)
	var nm = _frozen(PowerDials.BALANCED_PRESET, "nightmare_9_10")
	check(nm.get("tier", "") == "nightmare_9_10" and nm["enemy"] != bal["enemy"], "Balanced Nightmares differ: " + str(nm["enemy"]))
	var st = {"power_preset": PowerDials.BALANCED_PRESET}
	PowerDials.set_tier_number(st, "nightmare_9_10", "enemy_nexus", 2.0)
	var mine = PowerDials.resolve(db, PowerDials.choice(db, st), "nightmare_9_10")
	check(is_equal_approx(float(mine["enemy"].get("nexus", 1.0)), float(nm["enemy"].get("nexus", 1.0)) * 2.0), "the panel's x2 on top")
	completed = true

# Balanced: an alternative win before Round 4 waits for Round 4's start (alt_win_round); Power Fantasy wins at once.
func test_balanced_alternative_wins_wait_for_round_four():
	var Effects = load("res://src/engine/effects.gd")
	var pf = _game(PowerDials.DEFAULT_PRESET, [])
	Effects.run(pf, {"op": "win_game", "reason": "test win"}, {"player": 0})
	check(pf.winner == 0 and pf.phase == "over", "Power Fantasy: the alternative win lands at once")
	var bal = _game(PowerDials.BALANCED_PRESET, [])
	Effects.run(bal, {"op": "win_game", "reason": "test win"}, {"player": 0})
	check(bal.phase != "over" and bal.players[0].get("pending_win", "") == "test win", "Balanced Round 1: the win waits")
	bal._start_round()
	bal._start_round()
	check(bal.round_num == 3 and bal.phase != "over", "Balanced Round 3: still waiting")
	bal._start_round()
	check(bal.round_num == 4 and bal.winner == 0 and bal.phase == "over", "Balanced Round 4: the win lands")
	completed = true

# Balanced: the first time the deck runs dry, 10 cards of the starting deck come back once (deck_refill).
func test_balanced_deck_refills_once():
	var pf = _game(PowerDials.DEFAULT_PRESET, [])
	var bal = _game(PowerDials.BALANCED_PRESET, [])
	check(not pf.players[0].has("refill_from"), "Power Fantasy keeps no refill list")
	for g in [pf, bal]:
		g.players[0]["deck"] = []
		g.draw_card(0)
	check(pf.players[0]["decked"], "Power Fantasy: an empty deck loses as before")
	check(not bal.players[0]["decked"] and bal.players[0]["deck"].size() == 9, "Balanced: 10 cards come back and one is drawn (%d left)" % bal.players[0]["deck"].size())
	bal.players[0]["deck"] = []
	bal.draw_card(0)
	check(bal.players[0]["decked"], "only once")
	completed = true
