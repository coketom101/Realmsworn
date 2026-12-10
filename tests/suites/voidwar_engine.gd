extends "res://tests/suite.gd"
# The Void War (2026-12-10; tools/champions63/voidwar_covenant.py, voidwar_ascendancy.py, voidwar_brood.py), played
# through the real cards: Heat from damage taken, Weighted stuns at 3, Linked drones graft, Airspeed fades, Rifts are
# counted on the landmark row (subtype_count in "landmarks"), Ward breaks count, Recorded strikes again, Spores bloom,
# Carapace sheds Volatile Husks, Assimilated units go home at Round End, Vorath devours, Sythrix picks a Trial.
const X = "voidwar:"
const Effects = preload("res://src/engine/effects.gd")

var _bundled = null

func bdb():
	if _bundled == null:
		_bundled = runner.bundled_db()
	return _bundled

func game():
	var gm = Combat.new(bdb(), 7)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	gm.setup({"rules": Combat.RULES, "player": {"cards": filler}, "enemy": {"cards": filler}})
	gm.apply({"type": "mulligan", "player": 0, "indices": []})
	gm.apply({"type": "mulligan", "player": 1, "indices": []})
	for pl in gm.players:
		pl["hand"] = []
		pl["gems"] = 10
		pl["mana"] = 10
	return gm

func play(gm, hand, p = 0, index = 0, target = -1):
	gm.players[p]["hand"] = hand.duplicate()
	gm.priority = p
	var ok = gm.apply({"type": "play", "player": p, "index": index, "target": target})
	for i in range(6):
		if gm.stack.is_empty():
			break
		gm.apply({"type": "pass", "player": gm.priority})
	return ok

func base_card(gm, u):
	return gm.db.base_of(gm.db.strip_mods(u["card"]))

func counter(gm, p, key):
	return int(gm.players[p]["counters"].get(key, 0))

func hit(gm, u, n):
	gm.damage_unit(u, n, true)
	gm._resolve_events()

func test_every_void_war_champion_loads():
	var d = bdb()
	var n = 0
	for cid in d.champions:
		if str(cid).begins_with(X):
			n += 1
			var ch = d.champions[cid]
			check(str(ch.get("region", "")) == "The Void War", "%s is in The Void War" % cid)
	check(n == 15, "fifteen Void War champions (%d)" % n)
	for key in ["ostrag", "lyss", "draxon", "kaela", "orion"]:
		check(d.cards[X + key].get("subtypes", []).has("covenant"), "%s is Iron Covenant" % key)
	for key in ["aethurion", "vaelkor", "seralyth", "malzareth", "chronvel"]:
		check(d.cards[X + key].get("subtypes", []).has("ascendant"), "%s is Ascendant" % key)
	for key in ["vorath", "xyra", "gorvax", "nethryx", "sythrix"]:
		check(d.cards[X + key].get("subtypes", []).has("brood"), "%s is Brood" % key)
	completed = true

func test_rifts_are_counted_on_the_landmark_row():
	var gm = game()
	var ctx = {"player": 0}
	check(Effects.value(gm, {"subtype_count": "rift", "in": "landmarks"}, ctx) == 0, "no Rift yet")
	gm.place_landmark(0, X + "rift")
	gm.place_landmark(0, X + "rift")
	gm.place_landmark(0, X + "forge_bastion")
	check(Effects.value(gm, {"subtype_count": "rift", "in": "landmarks"}, ctx) == 2, "two Rifts on the landmark row")
	check(Effects.value(gm, {"subtype_count": "rift", "in": "landmarks"}, {"player": 1}) == 0, "the enemy has none")
	completed = true

func test_ostrag_turns_damage_into_heat():
	var gm = game()
	var o = gm.summon(0, X + "ostrag")
	hit(gm, o, 4)
	check(gm.stacks_of(o, X + "heat") == 3, "4 damage, Tough takes 1: 3 Heat (%d)" % gm.stacks_of(o, X + "heat"))
	check(counter(gm, 0, "heat_gained") == 3, "heat_gained counts the Heat, not the hits (%d)" % counter(gm, 0, "heat_gained"))
	gm.add_stacks(o, X + "heat", 2)
	gm._end_round()
	check(gm.stacks_of(o, X + "heat") == 3, "Round End: half the Heat (5 -> 3) stays (%d)" % gm.stacks_of(o, X + "heat"))
	completed = true

func test_weighted_drags_and_stuns_at_three():
	var gm = game()
	var foe = gm.summon(1, X + "siege_walker")
	var before = gm.power_of(foe)
	play(gm, [X + "gravity_grenade"], 0, 0, foe["uid"])
	check(gm.stacks_of(foe, X + "weighted") == 1, "Gravity Grenade gives 1 Weighted")
	# The Siege Walker turns the grenade's damage into Heat (+1|+0 each), so count that back out.
	var heat = gm.stacks_of(foe, X + "heat")
	check(gm.power_of(foe) == before - 1 + heat, "Weighted is -1|-0 per stack (%d -> %d, %d Heat)" % [before, gm.power_of(foe), heat])
	gm.add_stacks(foe, X + "weighted", 2)
	gm._start_round()
	check(foe["stunned"], "3 Weighted: Stunned at Round Start")
	completed = true

func test_linked_drone_grafts_at_round_end():
	var gm = game()
	var big = gm.summon(0, X + "siege_walker")
	var drone = gm.summon(0, X + "scrap_drone")
	check(drone != null, "a Scrap Drone")
	var p0 = gm.power_of(big)
	gm._end_round()
	check(counter(gm, 0, "grafts") >= 1, "the Linked drone grafted (%d)" % counter(gm, 0, "grafts"))
	check(gm.power_of(big) > p0, "into the strongest other ally")
	completed = true

func test_kaela_airspeed_comes_from_spells_and_fades():
	var gm = game()
	var k = gm.summon(0, X + "kaela")
	play(gm, [X + "tracer_rounds"], 0, 0, gm.summon(1, X + "siege_walker")["uid"])
	check(gm.stacks_of(k, X + "airspeed") >= 2, "a spell (+1) and Tracer Rounds (+1) (%d)" % gm.stacks_of(k, X + "airspeed"))
	gm._end_round()
	check(gm.stacks_of(k, X + "airspeed") == 0, "Airspeed is gone at Round End")
	completed = true

func test_ward_gives_barrier_and_counts_breaks():
	var gm = game()
	var m = gm.summon(0, X + "malzareth")
	check(gm.stacks_of(m, X + "ward") == 3, "Mal'Zareth arrives with 3 Ward (%d)" % gm.stacks_of(m, X + "ward"))
	gm._start_round()
	check(gm.has_kw(m, "barrier"), "Round Start: Barrier")
	hit(gm, m, 2)
	check(gm.stacks_of(m, X + "ward") == 2, "the broken Barrier costs 1 Ward (%d)" % gm.stacks_of(m, X + "ward"))
	check(counter(gm, 0, "wards_broken") == 1, "wards_broken counts")
	completed = true

func test_recorded_strikes_again_at_round_start():
	var gm = game()
	var mine = gm.summon(0, X + "siege_walker")
	var foe = gm.summon(1, X + "siege_walker")
	mine["keywords"].append(X + "recorded")
	gm._start_round()
	check(gm.health_of(foe) < 8, "the Recorded ally struck the strongest enemy again (%d)" % gm.health_of(foe))
	check(not gm.has_kw(mine, X + "recorded"), "then lost Recorded")
	check(counter(gm, 0, "replays") == 1, "replays counts")
	completed = true

func test_spores_burn_then_bloom():
	var gm = game()
	var foe = gm.summon(1, X + "fungal_behemoth")
	foe["keywords"].erase("tough")
	gm.add_stacks(foe, X + "spores", 3)
	var h = gm.health_of(foe)
	gm._end_round()
	check(gm.health_of(foe) == h - 4, "Round End: 1 for the Spores and 3 for the bloom (%d -> %d)" % [h, gm.health_of(foe)])
	check(gm.stacks_of(foe, X + "spores") == 0, "a bloom uses up the Spores")
	completed = true

func test_xyra_counts_spores_spread():
	var gm = game()
	var foe = gm.summon(1, X + "siege_walker")
	play(gm, [X + "toxic_drift"])
	check(gm.stacks_of(foe, X + "spores") == 2, "Toxic Drift: 2 Spores")
	check(counter(gm, 0, "spores_spread") >= 2, "each Spore counts toward Xyra (%d)" % counter(gm, 0, "spores_spread"))
	completed = true

func test_carapace_sheds_volatile_husks():
	var gm = game()
	var g = gm.summon(0, X + "gorvax")
	check(gm.stacks_of(g, X + "carapace") == 3, "Gorvax arrives with 3 Carapace")
	hit(gm, g, 2)
	check(gm.stacks_of(g, X + "carapace") == 2, "a hit (past Tough) sheds 1 (%d)" % gm.stacks_of(g, X + "carapace"))
	var husks = 0
	for u in gm.players[0]["board"]:
		if base_card(gm, u) == X + "volatile_husk":
			husks += 1
	check(husks == 1, "the shed plate is a Volatile Husk (%d)" % husks)
	check(counter(gm, 0, "carapace_shed") == 1, "carapace_shed counts")
	completed = true

func test_nethryx_assimilates_until_round_end():
	var gm = game()
	gm.summon(1, "base:recruit")
	play(gm, [X + "nethryx"])
	var taken = null
	for u in gm.players[0]["board"]:
		if base_card(gm, u) == "base:recruit":
			taken = u
	check(taken != null, "the weakest enemy follower crossed over")
	check(gm.has_kw(taken, X + "assimilated"), "it wears Assimilated")
	check(counter(gm, 0, "units_stolen") >= 1, "units_stolen counts toward Nethryx")
	# Round End sends it home (return_borrowed); the next Round Start would take it again.
	gm.return_borrowed()
	var home = []
	for u in gm.players[1]["board"]:
		home.append(base_card(gm, u))
	check(home.has("base:recruit"), "it went home at Round End (%s)" % str(home))
	completed = true

func test_vorath_devours_on_arrival():
	var gm = game()
	gm.summon(1, "base:recruit")
	play(gm, [X + "vorath"])
	check(gm.players[1]["board"].is_empty(), "Vorath devoured the weakest enemy follower")
	check(counter(gm, 0, "mutations") >= 1, "a kill gives a mutation (%d)" % counter(gm, 0, "mutations"))
	completed = true

func test_sythrix_trial_follows_the_enemy():
	var gm = game()
	var s = gm.summon(0, X + "sythrix")
	for i in range(3):
		play(gm, ["base:recruit"], 1)
	check(counter(gm, 0, "sythrix_hunter") == 3, "three enemy units grow the Hunter Trial")
	# The Trial is met at once: Sythrix levels into Hunterform (not Nullform or Spineform).
	check(base_card(gm, s) == X + "sythrix_hunter", "Sythrix became Hunterform (%s)" % base_card(gm, s))
	completed = true
