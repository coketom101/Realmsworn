extends "res://tests/suite.gd"
# Null, the Unmaker rework (2026-12-09, Thomas: "every 3 void shards all enemies get -1 attack"): op add_counter fires
# trigger counter_added, value {"counter_steps": "void", "every": 3} counts the steps of 3 it passed, and Null's
# level-1 power The Unmaking gives enemies Everywhere -1|-0 per step (board now, hand, deck and later summons), so
# more of them fall under Unmake's Power limits. The 6-star adds -0|-1, the signature relic grows your champions,
# the 3-star Unmakes a follower shrunk to 1 or less at Round End.
const Effects = preload("res://src/engine/effects.gd")
const R = "astra_rev:"
const UNMAKING = "astra_rev:power_the_unmaking"

var _bundled = null

func bdb():
	if _bundled == null:
		_bundled = runner.bundled_db()
	return _bundled

func game(powers = []):
	var gm = Combat.new(bdb(), 11)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	gm.setup({"rules": Combat.RULES, "player": {"cards": filler, "powers": powers}, "enemy": {"cards": filler}})
	gm.apply({"type": "mulligan", "player": 0, "indices": []})
	gm.apply({"type": "mulligan", "player": 1, "indices": []})
	for pl in gm.players:
		pl["hand"] = []
		pl["gems"] = 10
		pl["mana"] = 10
	gm.events.clear()
	return gm

# Runs an add_counter for the player as an effect (as Null's cards do) and resolves what it sets off.
func add_void(gm, n, counter = "void"):
	Effects.run_list(gm, [{"op": "add_counter", "counter": counter, "amount": n}], {"player": 0, "source": -1})
	gm._resolve_events()

func play(gm, id, target = -1):
	gm.players[0]["hand"] = [id]
	gm.priority = 0
	var ok = gm.apply({"type": "play", "player": 0, "index": 0, "target": target})
	for i in range(6):
		if gm.stack.is_empty():
			break
		gm.apply({"type": "pass", "player": gm.priority})
	return ok

func test_every_three_void_shards_shrink_every_enemy():
	var gm = game([UNMAKING])
	var foe = runner.put(gm, 1, "base:frost_colossus")
	var p0 = gm.power_of(foe)
	add_void(gm, 2)
	check(gm.power_of(foe) == p0, "2 Void Shards: nothing yet (%d)" % gm.power_of(foe))
	add_void(gm, 1)
	check(gm.power_of(foe) == p0 - 1, "the third Void Shard gives the enemy -1|-0 (%d -> %d)" % [p0, gm.power_of(foe)])
	# cards still in the enemy's hand and deck carry it, and so does a unit summoned later
	var plain = gm.card("base:frost_colossus")
	check(gm.shown_stats(1, "base:frost_colossus")[0] == max(0, int(plain["power"]) - 1), "an enemy card in hand shows -1 Power")
	var later = runner.put(gm, 1, "base:frost_colossus")
	check(gm.power_of(later) == p0 - 1, "an enemy summoned later arrives with -1 Power (%d)" % gm.power_of(later))
	# your own side is untouched
	var mine = runner.put(gm, 0, "base:frost_colossus")
	check(gm.power_of(mine) == p0, "your own units keep their Power")
	check(str(gm.error) == "", "no engine errors: %s" % gm.error)
	completed = true

func test_a_big_gain_counts_every_step_it_passes():
	var gm = game([UNMAKING])
	var foe = runner.put(gm, 1, "base:frost_colossus")
	var p0 = gm.power_of(foe)
	add_void(gm, 2)
	add_void(gm, 5)   # 2 -> 7 passes 3 and 6
	check(gm.power_of(foe) == max(0, p0 - 2), "two steps at once give -2|-0 (%d -> %d)" % [p0, gm.power_of(foe)])
	add_void(gm, 4, "unmade")
	check(gm.power_of(foe) == max(0, p0 - 2), "another counter never sets it off")
	completed = true

func test_shrunk_enemies_fall_to_unmake():
	var gm = game([UNMAKING])
	var foe = runner.put(gm, 1, "base:frost_colossus")
	var small = max(0, gm.power_of(foe))
	# shrink it until it is small enough for Null's When summoned Unmake (3 or less Power)
	while gm.power_of(foe) > 3:
		add_void(gm, 3)
	check(gm.power_of(foe) <= 3, "the enemy shrank to %d" % gm.power_of(foe))
	gm.players[0]["mana"] = 10
	play(gm, R + "null")
	check(gm.find_unit(foe["uid"]) == null, "Null Unmade the shrunk enemy (it had %d Power at first)" % small)
	check(int(gm.players[0]["counters"].get("unmade", 0)) >= 1, "it counts toward Null's level-up")
	completed = true

func test_six_star_takes_health_too():
	var gm = game([UNMAKING, R + "star_null_6"])
	var foe = runner.put(gm, 1, "base:recruit")
	var h0 = gm.health_of(foe)
	add_void(gm, 3)
	if h0 <= 1:
		check(gm.find_unit(foe["uid"]) == null, "a 1-Health enemy is gone")
	else:
		check(gm.health_of(foe) == h0 - 1, "the enemy lost 1 Health (%d -> %d)" % [h0, gm.health_of(foe)])
	check(gm.shown_stats(1, "base:frost_colossus")[1] == max(1, int(gm.card("base:frost_colossus")["health"]) - 1), "enemy cards in hand show -1 Health")
	completed = true

func test_signature_relic_grows_your_champions_per_step():
	var gm = game([R + "relic_shard_of_nothing"])
	var null_unit = runner.put(gm, 0, R + "null")
	var p0 = gm.power_of(null_unit)
	add_void(gm, 6)
	check(gm.power_of(null_unit) == p0 + 2, "6 Void Shards: Null +2|+2 (%d -> %d)" % [p0, gm.power_of(null_unit)])
	completed = true

func test_three_star_unmakes_the_shrunk_at_round_end():
	var gm = game([R + "star_null_3"])
	var foe = runner.put(gm, 1, "base:recruit")
	Effects.run_list(gm, [{"op": "buff", "target": "all_enemies", "power": -9, "health": 0, "duration": "permanent"}], {"player": 0, "source": -1})
	gm._broadcast(0, "round_end", {})
	gm._resolve_events()
	check(gm.find_unit(foe["uid"]) == null, "a 0-Power enemy follower is Unmade at Round End")
	check(int(gm.players[0]["counters"].get("void", 0)) == 1, "and it adds a Void Shard")
	completed = true

func test_null_starts_with_the_unmaking():
	var champ = bdb().champions.get(R + "champ_null", {})
	var first = {}
	for r in champ.get("level_rewards", []):
		if int(r.get("level", 0)) == 1:
			first = r
	check(first.get("reward", {}).get("powers", []).has(UNMAKING), "The Unmaking is Null's level-1 reward")
	check(bdb().powers.has(UNMAKING), "the power is loaded")
	completed = true
