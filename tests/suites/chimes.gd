extends "res://tests/suite.gd"
# Celandine Galefair, the Chime-Keeper (tools/champions63/celandine.py, 2026-12-07): a Chime (card field "chime")
# rings the moment it is drawn and the draw is replaced (never decking you), opening hands send it to the bottom, op
# ring takes Chimes from the deck, her level-1 power shuffles 1 + (Power+Health)/6 Chimes per summoned ally (twice as
# many once 8 have rung), she levels at 8 and 20 rung, and her last form hits the enemy Nexus with every Chime.
const Effects = preload("res://src/engine/effects.gd")
const X = "expansion1:"
const CHIME = "expansion1:chime"
const WIND = "expansion1:power_wind_through_the_chimes"

var _bundled = null

func bdb():
	if _bundled == null:
		_bundled = runner.bundled_db()
	return _bundled

func game(d):
	var gm = Combat.new(d, 7)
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

func play(gm, id, target = -1):
	gm.players[0]["hand"] = [id]
	gm.priority = 0
	var ok = gm.apply({"type": "play", "player": 0, "index": 0, "target": target})
	for i in range(6):
		if gm.stack.is_empty():
			break
		gm.apply({"type": "pass", "player": gm.priority})
	return ok

func ctr(gm, name):
	return int(gm.players[0]["counters"].get(name, 0))

func chimes_in_deck(gm):
	return gm.players[0]["deck"].count(CHIME)

func test_a_drawn_chime_rings_and_is_replaced():
	var gm = game(bdb())
	var ally = runner.put(gm, 0, "base:recruit")
	var before = gm.power_of(ally) + gm.health_of(ally)
	var deck = gm.players[0]["deck"]
	var size = deck.size()
	deck.insert(0, CHIME)
	gm.draw_card(0)
	gm._resolve_events()
	check(ctr(gm, "chimes_rung") == 1 and ctr(gm, "chimes_rung_round") == 1, "the Chime rang (%d)" % ctr(gm, "chimes_rung"))
	check(gm.players[0]["hand"].size() == 1 and gm.players[0]["hand"][0] != CHIME, "the draw was replaced: %s" % [gm.players[0]["hand"]])
	check(deck.size() == size - 1, "one real card left the deck")
	check(not gm.players[0]["hand"].has(CHIME), "a Chime never sits in hand")
	check(str(gm.error) == "", "no engine errors: %s" % gm.error)
	# a blessing went somewhere (stats, keyword, heal, damage or a cheaper card): at least nothing broke
	check(gm.power_of(ally) + gm.health_of(ally) >= before, "no ally lost stats")
	completed = true

func test_a_deck_of_chimes_never_decks_you():
	var gm = game(bdb())
	gm.players[0]["deck"] = [CHIME, CHIME, CHIME]
	gm.draw_card(0)
	gm._resolve_events()
	check(ctr(gm, "chimes_rung") == 2, "one draw rings the Chime and the one it pulls (%d)" % ctr(gm, "chimes_rung"))
	check(not gm.players[0].get("decked", false), "not decked")
	check(gm.players[0]["deck"].size() == 1, "the last Chime waits")
	completed = true

func test_opening_hand_sends_chimes_to_the_bottom():
	var gm = game(bdb())
	var deck = gm.players[0]["deck"]
	deck.insert(0, CHIME)
	gm.draw_card(0, true)
	check(ctr(gm, "chimes_rung") == 0, "a quiet draw does not ring")
	check(deck[deck.size() - 1] == CHIME, "the Chime went to the bottom")
	check(gm.players[0]["hand"].size() == 1 and gm.players[0]["hand"][0] != CHIME, "a real card came instead")
	completed = true

func test_op_ring_takes_chimes_from_the_deck():
	var gm = game(bdb())
	var deck = gm.players[0]["deck"]
	for i in range(5):
		deck.insert(3 + i * 2, CHIME)
	var size = deck.size()
	Effects.run_list(gm, [{"op": "ring", "count": 2}], {"player": 0, "source": -1})
	gm._resolve_events()
	check(ctr(gm, "chimes_rung") == 2 and chimes_in_deck(gm) == 3, "two rang (%d), three left" % ctr(gm, "chimes_rung"))
	check(deck.size() == size - 2 and gm.players[0]["hand"].is_empty(), "no replacement draws")
	Effects.run_list(gm, [{"op": "ring", "all": true}], {"player": 0, "source": -1})
	gm._resolve_events()
	check(ctr(gm, "chimes_rung") == 5 and chimes_in_deck(gm) == 0, "ring all empties them (%d)" % ctr(gm, "chimes_rung"))
	Effects.run_list(gm, [{"op": "ring", "count": 3}], {"player": 0, "source": -1})
	check(ctr(gm, "chimes_rung") == 5 and str(gm.error) == "", "ringing with none left does nothing")
	completed = true

func test_wind_power_scales_with_size_and_doubles():
	var gm = game(bdb())
	gm.players[0]["powers"].append(WIND)
	var size = chimes_in_deck(gm)
	gm.summon(0, "base:recruit")
	gm._resolve_events()
	var small = chimes_in_deck(gm) - size
	var u = gm.players[0]["board"][gm.players[0]["board"].size() - 1]
	var want = 1 + (gm.power_of(u) + gm.health_of(u)) / 6
	check(small == want, "a %d|%d adds %d Chimes (%d)" % [gm.power_of(u), gm.health_of(u), want, small])
	size = chimes_in_deck(gm)
	var big = gm.summon(0, X + "glasswind_sentinel")
	gm._resolve_events()
	var want_big = 1 + (gm.power_of(big) + gm.health_of(big)) / 6
	check(want_big >= 2 and chimes_in_deck(gm) - size == want_big, "a %d|%d adds %d (%d)" % [gm.power_of(big), gm.health_of(big), want_big, chimes_in_deck(gm) - size])
	gm.players[0]["counters"]["chimes_rung"] = 8
	size = chimes_in_deck(gm)
	gm.summon(0, "base:recruit")
	gm._resolve_events()
	check(chimes_in_deck(gm) - size == want * 2, "after 8 rung it doubles (%d)" % (chimes_in_deck(gm) - size))
	check(str(gm.error) == "", "no engine errors: %s" % gm.error)
	completed = true

func test_celandine_grows_levels_and_her_last_form_hits_the_nexus():
	var gm = game(bdb())
	var cel = runner.put(gm, 0, X + "celandine")
	var p0 = gm.power_of(cel)
	var deck = gm.players[0]["deck"]
	for i in range(8):
		deck.insert(i, CHIME)
	Effects.run_list(gm, [{"op": "ring", "count": 3}], {"player": 0, "source": -1})
	gm._resolve_events()
	# +1|+1 from her own text and +1|+0 from Resonant per Chime
	check(gm.power_of(cel) == p0 + 6, "she grew +2 Power per Chime (%d -> %d)" % [p0, gm.power_of(cel)])
	check(play(gm, X + "catch_the_wind"), "cast Catch the Wind")
	Effects.run_list(gm, [{"op": "ring", "count": 3}], {"player": 0, "source": -1})
	gm._settle()
	check(ctr(gm, "chimes_rung") >= 8, "8 rang (%d)" % ctr(gm, "chimes_rung"))
	check(cel["card"] == X + "celandine_2", "she levelled up to Wind-Singer (%s)" % cel["card"])
	gm.transform(cel, X + "celandine_3")   # one Celandine in play (rules 5): her last form is the same unit
	var final = cel
	var nexus = gm.players[1]["nexus"]
	deck.insert(0, CHIME)
	Effects.run_list(gm, [{"op": "ring", "count": 1}], {"player": 0, "source": -1})
	gm._resolve_events()
	check(gm.players[1]["nexus"] < nexus, "the last form's Chime hit the enemy Nexus (%d -> %d)" % [nexus, gm.players[1]["nexus"]])
	check(final != null and str(gm.error) == "", "no engine errors: %s" % gm.error)
	completed = true

func test_round_counter_resets():
	var gm = game(bdb())
	gm.players[0]["counters"]["chimes_rung_round"] = 4
	gm._start_round()
	check(ctr(gm, "chimes_rung_round") == 0, "chimes_rung_round resets at Round Start")
	completed = true

func test_level_one_reward_gives_the_chime_power():
	var d = bdb()
	var champ = d.champions.get(X + "champ_celandine", {})
	check(not champ.is_empty(), "Celandine is in the bundled packs")
	var first = champ.get("level_rewards", [{}])[0]
	check(int(first.get("level", 0)) == 1 and first.get("reward", {}).get("powers", []).has(WIND), "level 1 gives Wind Through the Chimes")
	check(d.powers.has(WIND), "the power exists")
	check(d.cards.get(CHIME, {}).get("chime", false), "the Chime card keeps its chime field through the pack loader")
	completed = true

func test_chimes_go_in_as_a_stack_and_ring_together():
	var gm = game(bdb())
	var deck = gm.players[0]["deck"]
	Effects.run_list(gm, [{"op": "shuffle_into_deck", "card": CHIME, "count": 4, "together": true}], {"player": 0, "source": -1})
	var at = deck.find(CHIME)
	check(at >= 0 and deck.slice(at, at + 4).count(CHIME) == 4, "the four Chimes sit together")
	# bring the stack to the top: one draw rings all four, then a real card arrives
	for i in range(at):
		deck.pop_front()
	gm.draw_card(0)
	gm._resolve_events()
	check(ctr(gm, "chimes_rung") == 4, "one draw rang the whole stack (%d)" % ctr(gm, "chimes_rung"))
	check(gm.players[0]["hand"].size() == 1 and gm.players[0]["hand"][0] != CHIME, "then a real card")
	check(str(gm.error) == "", "no engine errors: %s" % gm.error)
	completed = true

func test_a_drawn_chime_pulls_another_from_anywhere():
	var gm = game(bdb())
	var deck = gm.players[0]["deck"]
	deck.insert(0, CHIME)
	deck.insert(deck.size() - 2, CHIME)
	deck.insert(deck.size() - 6, CHIME)
	gm.draw_card(0)
	gm._resolve_events()
	check(ctr(gm, "chimes_rung") == 2, "the drawn Chime pulled one more (%d)" % ctr(gm, "chimes_rung"))
	check(chimes_in_deck(gm) == 1, "one Chime still waits in the deck")
	check(gm.players[0]["hand"].size() == 1 and gm.players[0]["hand"][0] != CHIME, "then a real card")
	Effects.run_list(gm, [{"op": "ring", "count": 1}], {"player": 0, "source": -1})
	gm._resolve_events()
	check(ctr(gm, "chimes_rung") == 3, "op ring does not pull (%d)" % ctr(gm, "chimes_rung"))
	completed = true

# With six stars her Chimes grew into the thousands and ringing them all stopped the battle for good (2026-12-24).
func test_a_deck_holds_so_many_chimes_and_ringing_them_all_goes_on():
	var d = bdb()
	var gm = game(d)
	gm.players[0]["powers"] = [X + "star_celandine_3", X + "star_celandine_4", X + "star_celandine_5", X + "star_celandine_6"]
	runner.put(gm, 0, X + "celandine")
	var ctx = {"player": 0, "source": -1}
	Effects.run_list(gm, [{"op": "shuffle_into_deck", "card": CHIME, "count": 40}], ctx, 1)
	check(gm.chimes_in_deck(0) == 40, "40 go in")
	Effects.run_list(gm, [{"op": "shuffle_into_deck", "card": CHIME, "count": 4000}], ctx, 1)
	check(gm.chimes_in_deck(0) == gm.CHIME_ROOM, "and no more than the deck has room for: %d" % gm.chimes_in_deck(0))
	Effects.run_list(gm, [{"op": "shuffle_into_deck", "card": CHIME, "count": 1}], ctx, 1)
	check(gm.chimes_in_deck(0) == gm.CHIME_ROOM, "a full deck takes none")
	Effects.run_list(gm, [{"op": "ring", "all": true}], ctx, 1)
	gm._settle()
	check(gm.chimes_in_deck(0) < 5 and gm.error == "" and gm.chains_cut == 0, "all of them ring to the end: %s, %d cut" % [gm.error, gm.chains_cut])
	var old = game(d)
	old.rules = 7
	Effects.run_list(old, [{"op": "shuffle_into_deck", "card": CHIME, "count": 300}], ctx, 1)
	check(old.chimes_in_deck(0) == 300, "a battle saved before this keeps its Chimes")
	completed = true
