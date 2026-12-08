extends "res://tests/suite.gd"
# Thyra Glasswinter (tools/champions63/b8_thyra.py, 2026-12-07): Sleepers wake when their last Thaw melts (trigger
# on_stacks_gone), melted Thaw counts as Meltwater (keywords.json loss_counter), Hrimgard buries the enemy deck from the
# bottom (op mill bottom/leave) and wins beside Thyra's final form when the enemy deck is down to 3.
const Effects = preload("res://src/engine/effects.gd")
const X = "expansion1:"
const TH = "expansion1:thaw"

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

func run(gm, effects):
	Effects.run_list(gm, effects, {"player": 0, "source": -1})
	gm._resolve_events()

func melt(n):
	return {"op": "add_stacks", "target": "all_allies", "keyword": TH, "amount": -n, "with_keyword": TH}

func ctr(gm, name):
	return int(gm.players[0]["counters"].get(name, 0))

func find(gm, p, id) -> Variant:
	for u in gm.players[p]["board"]:
		if u["card"] == id:
			return u
	return null

func test_a_sleeper_wakes_when_its_last_thaw_melts():
	var gm = game()
	var s = runner.put(gm, 0, X + "glacier_sleeper")
	check(gm.stacks_of(s, TH) == 3 and gm.has_kw(s, "immobile"), "a Glacier Sleeper arrives with Thaw 3 and Immobile")
	run(gm, [melt(2)])
	check(s["card"] == X + "glacier_sleeper" and gm.stacks_of(s, TH) == 1, "Thaw 1 left: still asleep")
	check(ctr(gm, "meltwater") == 2, "two Thaw melted = 2 Meltwater (%d)" % ctr(gm, "meltwater"))
	run(gm, [melt(1)])
	check(s["card"] == X + "risen_ice_giant", "the last Thaw melted and it woke (%s)" % s["card"])
	check(gm.power_of(s) == 8 and gm.health_of(s) == 8 and not gm.has_kw(s, "immobile"), "an 8|8 that can attack")
	check(ctr(gm, "giants_risen") == 1 and ctr(gm, "meltwater") == 3, "woken and Meltwater counted")
	run(gm, [melt(1)])
	check(ctr(gm, "meltwater") == 3, "an awake giant has no Thaw left to melt")
	check(str(gm.error) == "", "no engine errors: %s" % gm.error)
	completed = true

func test_thaw_melts_at_round_start():
	var gm = game()
	var s = runner.put(gm, 0, X + "rimelocked_mammoth")
	gm._end_round()
	check(gm.stacks_of(s, TH) == 1, "Round Start melted 1 Thaw (%d)" % gm.stacks_of(s, TH))
	gm._end_round()
	check(s["card"] == X + "woken_mammoth", "the Mammoth woke on the second Round Start (%s)" % s["card"])
	completed = true

func test_another_keyword_running_out_does_not_wake_a_sleeper():
	var gm = game()
	var s = runner.put(gm, 0, X + "glacier_sleeper")
	gm.add_stacks(s, "expansion1:rime", 1)
	gm.add_stacks(s, "expansion1:rime", -1)
	gm._resolve_events()
	check(s["card"] == X + "glacier_sleeper", "losing its last Rime is not waking up")
	completed = true

func test_thyra_melts_when_you_frostbite():
	var gm = game()
	runner.put(gm, 0, X + "thyra")
	var s = runner.put(gm, 0, X + "icelocked_jarl")
	runner.put(gm, 1, "base:recruit")
	runner.put(gm, 1, "base:recruit")
	runner.put(gm, 1, "base:recruit")
	run(gm, [{"op": "frostbite", "target": "all_enemies"}])
	check(s["card"] == X + "jarl_of_the_old_ice", "three Frostbites melted all 3 Thaw and the Jarl woke (%s)" % s["card"])
	completed = true

func test_jarl_frostbites_everything_when_he_wakes():
	var gm = game()
	var s = runner.put(gm, 0, X + "icelocked_jarl")
	var foe = runner.put(gm, 1, "base:recruit")
	run(gm, [melt(3)])
	check(s["card"] == X + "jarl_of_the_old_ice", "the Jarl woke")
	check(foe["frozen"], "and Frostbit the enemies")
	completed = true

func test_bury_takes_from_the_bottom_and_can_leave_cards():
	var gm = game()
	gm.players[1]["deck"] = ["base:recruit", "base:bolt", "base:spark", "base:shieldbearer"]
	run(gm, [{"op": "mill", "amount": 1, "side": "enemy", "bottom": true}])
	check(gm.players[1]["deck"] == ["base:recruit", "base:bolt", "base:spark"], "the bottom card was buried")
	run(gm, [{"op": "mill", "amount": 9, "side": "enemy", "bottom": true, "leave": 2}])
	check(gm.players[1]["deck"] == ["base:recruit", "base:bolt"], "never below the 2 it must leave")
	check(ctr(gm, "cards_buried") == 2, "cards_buried counted (%d)" % ctr(gm, "cards_buried"))
	completed = true

func test_hrimgard_buries_by_meltwater_but_leaves_three():
	var gm = game()
	gm.players[1]["deck"] = []
	for i in range(30):
		gm.players[1]["deck"].append("base:recruit")
	gm.players[0]["counters"]["meltwater"] = 4
	var h = runner.put(gm, 0, X + "hrimgard")
	check(gm.stacks_of(h, TH) == 6 and gm.has_kw(h, "immobile"), "Hrimgard sleeps with Thaw 6")
	run(gm, [melt(6)])
	check(h["card"] == X + "hrimgard_awake", "Hrimgard woke (%s)" % h["card"])
	check(gm.players[1]["deck"].size() == 10, "10 Meltwater buried 2 each, 20 of 30 (%d left)" % gm.players[1]["deck"].size())
	check(ctr(gm, "colossus_woken") == 1, "colossus_woken counted")
	var gm2 = game()
	gm2.players[0]["counters"]["meltwater"] = 40
	var h2 = runner.put(gm2, 0, X + "hrimgard")
	run(gm2, [melt(6)])
	check(gm2.players[1]["deck"].size() == 3, "a big Meltwater leaves the enemy just 3 cards (%d)" % gm2.players[1]["deck"].size())
	check(h2["card"] == X + "hrimgard_awake", "awake")
	completed = true

func test_hrimgard_wins_beside_thyras_final_form():
	var gm = game()
	runner.put(gm, 0, X + "hrimgard_awake")
	gm.players[1]["deck"] = ["base:recruit", "base:recruit", "base:recruit", "base:recruit", "base:recruit"]
	gm._end_round()
	check(gm.winner == -1, "5 cards in the enemy deck: no win")
	var gm2 = game()
	runner.put(gm2, 0, X + "hrimgard_awake")
	gm2.players[1]["deck"] = ["base:recruit", "base:recruit", "base:recruit"]
	gm2._end_round()
	check(gm2.winner == -1, "3 cards but no Thyra in her final form: no win")
	var gm3 = game()
	runner.put(gm3, 0, X + "hrimgard_awake")
	runner.put(gm3, 0, X + "thyra_3")
	gm3.players[1]["deck"] = ["base:recruit", "base:recruit", "base:recruit"]
	gm3._end_round()
	check(gm3.winner == 0, "3 cards, Hrimgard awake and Thyra's final form: the glacier closes (winner %d)" % gm3.winner)
	completed = true

func test_thyra_raises_hrimgard_when_she_levels_up():
	var gm = game()
	var t = runner.put(gm, 0, X + "thyra")
	gm._level_up(t, X + "thyra_2")
	gm._resolve_events()
	var h = find(gm, 0, X + "hrimgard")
	check(t["card"] == X + "thyra_2", "Thyra levelled")
	check(h != null and gm.stacks_of(h, TH) == 6, "Hrimgard rose on the board, asleep with Thaw 6")
	completed = true

func test_thyra_levels_from_her_sleepers_and_then_from_hrimgard():
	var gm = game()
	var t = runner.put(gm, 0, X + "thyra")
	runner.put(gm, 0, X + "rimelocked_mammoth")
	runner.put(gm, 0, X + "snowbound_ogre")
	run(gm, [melt(2)])
	gm._settle()
	gm._resolve_events()
	check(t["card"] == X + "thyra_2", "two Sleepers woke: Thyra levelled (%s)" % t["card"])
	var h = find(gm, 0, X + "hrimgard")
	check(h != null, "and raised Hrimgard")
	run(gm, [melt(6)])
	gm._settle()
	gm._resolve_events()
	check(t["card"] == X + "thyra_3", "Hrimgard woke: Thyra reached her final form (%s)" % t["card"])
	check(str(gm.error) == "", "no engine errors: %s" % gm.error)
	completed = true

func test_hailfall_spares_your_side_and_rimehide_grows_from_it():
	var gm = game()
	var t = runner.put(gm, 0, X + "thyra")
	var s = runner.put(gm, 0, X + "glacier_sleeper")
	var foe = runner.put(gm, 1, "base:recruit")
	var foe_hp = gm.health_of(foe)
	run(gm, [{"op": "damage", "target": "all_units", "amount": 1, "spare_allies": true}])
	check(t["damage"] == 0 and s["damage"] == 0, "your own units took no damage")
	check(gm.power_of(t) == 4 and gm.health_of(t) == 7, "Rimehide: Thyra still counts as hit and grew +2|+2 (%d|%d)" % [gm.power_of(t), gm.health_of(t)])
	check(gm.health_of(foe) == foe_hp - 1 or foe["doomed"], "the enemy took 1")
	completed = true

func test_rimehide_grows_from_enemy_damage_too():
	var gm = game()
	var c = runner.put(gm, 0, X + "risen_ice_giant")
	Effects.run_list(gm, [{"op": "damage", "target": "all_enemies", "amount": 2}], {"player": 1, "source": -1})
	gm._resolve_events()
	check(gm.power_of(c) == 10 and gm.health_of(c) == 8, "took 2, grew +2|+2: 10|10 with 2 damage = 10|8 (%d|%d)" % [gm.power_of(c), gm.health_of(c)])
	completed = true

# Rework 2026-12-08 (Thomas): Glacier Tombs, 9-mana countdown landmarks that open into 8|8 Tomb Giants.
func tomb_of(gm) -> Variant:
	for l in gm.players[0]["landmarks"]:
		if l["card"] == X + "glacier_tomb":
			return l
	return null

func test_melt_counts_a_glacier_tomb_down_and_it_opens_into_a_tomb_giant():
	var gm = game()
	var foe = runner.put(gm, 1, "base:recruit")
	var l = gm.place_landmark(0, X + "glacier_tomb")
	gm._resolve_events()
	check(l != null and l["countdown"] == 3, "a Glacier Tomb starts at countdown 3")
	check(foe["frozen"], "it Frostbit the enemies when it arrived")
	gm.players[1]["deck"] = []
	for i in range(10):
		gm.players[1]["deck"].append("base:recruit")
	run(gm, bdb().cards[X + "thaw_song"]["effects"])
	check(l["countdown"] == 2, "Thaw Song's Melt 1 counted the tomb down (%d)" % l["countdown"])
	run(gm, bdb().cards[X + "glacier_hymn"]["effects"].slice(1))
	gm._resolve_events()
	var giant = find(gm, 0, X + "tomb_giant")
	check(tomb_of(gm) == null, "the tomb opened and is gone")
	check(giant != null and gm.power_of(giant) == 8 and gm.health_of(giant) == 8, "an 8|8 Tomb Giant broke out")
	check(giant != null and gm.has_kw(giant, "overwhelm"), "with Overwhelm")
	check(gm.players[1]["deck"].size() == 8, "and buried 2 enemy cards (%d left)" % gm.players[1]["deck"].size())
	check(ctr(gm, "giants_risen") == 1, "a giant rose (%d)" % ctr(gm, "giants_risen"))
	check(str(gm.error) == "", "no engine errors: %s" % gm.error)
	completed = true

func test_thyra_makes_a_cheap_tomb_and_levels_from_tomb_giants():
	var gm = game()
	gm.players[0]["hand"] = []
	var t = runner.put(gm, 0, X + "thyra")
	Effects.run_list(gm, bdb().cards[X + "thyra"]["abilities"][0]["effects"], {"player": 0, "source": t["uid"]})
	gm._resolve_events()
	var made = gm.players[0]["hand"].filter(func(id): return bdb().base_of(id) == X + "glacier_tomb")
	check(made.size() == 1, "Thyra created a Glacier Tomb in hand (%s)" % [gm.players[0]["hand"]])
	check(made.size() == 1 and int(gm.card(made[0])["cost"]) == 5, "costing 4 less: 5 (%s)" % [made])
	for i in range(2):
		var l = gm.place_landmark(0, X + "glacier_tomb")
		gm.advance_countdown(l, 3)
		gm._resolve_events()
	gm._settle()
	gm._resolve_events()
	check(t["card"] == X + "thyra_2", "two Tomb Giants rose: Thyra levelled (%s)" % t["card"])
	check(find(gm, 0, X + "hrimgard") != null, "and raised Hrimgard")
	completed = true

func test_tomb_wright_and_the_mark_keep_tombs_coming():
	var gm = game()
	gm.players[0]["hand"] = []
	runner.put(gm, 0, X + "tomb_wright")
	Effects.run_list(gm, bdb().cards[X + "tomb_wright"]["abilities"][0]["effects"], {"player": 0, "source": -1})
	gm._resolve_events()
	check(gm.players[0]["hand"].size() == 1 and int(gm.card(gm.players[0]["hand"][0])["cost"]) == 7, "Tomb-Wright: a tomb at 7 (%s)" % [gm.players[0]["hand"]])
	gm.players[0]["powers"].append(X + "power_mark_thyra")
	var l = gm.place_landmark(0, X + "glacier_tomb")
	gm.advance_countdown(l, 3)
	gm._resolve_events()
	check(gm.players[0]["hand"].size() == 2, "the Mark made the next tomb when one opened (%s)" % [gm.players[0]["hand"]])
	completed = true
