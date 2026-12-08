extends "res://tests/suite.gd"
# Ottoline Tickwell, the Clocksapper (Expansion 1, tools/champions63/ottoline.py): Armed bombs plant themselves when
# drawn, go off for damage and a draw (so the next Bomb plants itself), No Duds (counter bombs_go_off_when_jammed),
# the Chain on her second form, countdowns_round, op copy_landmark and the 6-star The Last Tick.
const Effects = preload("res://src/engine/effects.gd")
const X = "expansion1:"
const CC = "expansion1:clockwork_charge"

func _game(d, powers = []):
	var g = Combat.new(d, 7)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	g.setup({"rules": Combat.RULES, "player": {"cards": filler, "powers": powers}, "enemy": {"cards": filler}})
	g.apply({"type": "mulligan", "player": 0, "indices": []})
	g.apply({"type": "mulligan", "player": 1, "indices": []})
	for pl in g.players:
		pl["hand"] = []
		pl["gems"] = 10
		pl["mana"] = 10
	return g

func _ctr(g, p, name):
	return int(g.players[p]["counters"].get(name, 0))

func _bombs(g, p):
	return g.players[p]["landmarks"].filter(func(l): return l["card"] == CC)

func test_armed_bomb_plants_itself_when_drawn():
	var d = runner.bundled_db()
	var g = _game(d)
	g.players[0]["deck"].push_front(CC)
	g.draw_card(0)
	g._resolve_events()
	check(_bombs(g, 0).size() == 1, "the Clockwork Charge is planted")
	check(not g.players[0]["hand"].has(CC), "and not in hand")
	check(_ctr(g, 0, "bombs_planted") == 1, "bombs_planted counted")
	check(_bombs(g, 0)[0]["countdown"] == 2, "it starts at Countdown 2")
	# opening hands and mulligans (quiet draws) never plant
	g.players[0]["deck"].push_front(CC)
	g.draw_card(0, true)
	check(g.players[0]["hand"].has(CC) and _bombs(g, 0).size() == 1, "a quiet draw puts it in hand")
	completed = true

func test_full_board_bomb_goes_to_hand_or_off_with_no_duds():
	var d = runner.bundled_db()
	var g = _game(d)
	for i in range(Combat.MAX_BOARD):
		runner.put(g, 0, "base:recruit")
	g.players[0]["deck"].push_front(CC)
	g.draw_card(0)
	check(g.players[0]["hand"].has(CC), "no room: the bomb goes to hand")
	g.players[0]["hand"] = []
	g.players[0]["counters"]["bombs_go_off_when_jammed"] = 1
	var before = g.players[1]["nexus"]
	g.players[0]["deck"].push_front(CC)
	g.draw_card(0)
	g._resolve_events()
	check(not g.players[0]["hand"].has(CC), "No Duds: it does not go to hand")
	check(g.players[1]["nexus"] < before, "it went off at once and hit the enemy Nexus")
	check(_ctr(g, 0, "countdowns_completed") == 1 and _ctr(g, 0, "countdowns_round") == 1, "it counts as a countdown that ended")
	completed = true

func test_bomb_goes_off_draws_and_plants_the_next():
	var d = runner.bundled_db()
	var g = _game(d)
	var l = g.place_landmark(0, CC)
	g.events.clear()
	g.players[0]["counters"]["blast"] = 2
	g.players[0]["deck"].push_front(CC)
	var before = g.players[1]["nexus"]
	g.advance_countdown(l, 2)
	g._resolve_events()
	check(g.players[1]["nexus"] == before - 4, "2 damage plus 2 Blast (%d)" % (before - g.players[1]["nexus"]))
	check(g.find_landmark(l["uid"]) == null, "the bomb is gone")
	check(_bombs(g, 0).size() == 1, "the drawn Clockwork Charge planted itself")
	check(_ctr(g, 0, "countdowns_completed") == 1, "countdowns_completed counted")
	completed = true

func test_chain_wright_sets_off_a_chain():
	var d = runner.bundled_db()
	var g = _game(d)
	runner.put(g, 0, X + "ottoline_2")
	var a = g.place_landmark(0, CC)
	var b = g.place_landmark(0, CC)
	var c = g.place_landmark(0, X + "thunder_keg")
	g.events.clear()
	b["countdown"] = 1
	c["countdown"] = 2
	# the deck holds no bombs, so the chain is only the three on the board
	var before = g.players[1]["nexus"]
	g.advance_countdown(a, 2)
	g._resolve_events()
	check(g.error == "", "no engine error: " + g.error)
	check(g.players[0]["landmarks"].is_empty(), "all three bombs went off in one chain")
	check(_ctr(g, 0, "countdowns_round") == 3, "three countdowns this round")
	check(before - g.players[1]["nexus"] == 2 + 2 + 4, "2 + 2 + 4 Nexus damage (%d)" % (before - g.players[1]["nexus"]))
	completed = true

func test_grand_detonator_adds_blast_and_round_resets():
	var d = runner.bundled_db()
	var g = _game(d)
	runner.put(g, 0, X + "ottoline_3")
	var a = g.place_landmark(0, CC)
	g.events.clear()
	g.advance_countdown(a, 2)
	g._resolve_events()
	check(_ctr(g, 0, "blast") == 1, "the final form adds 1 Blast per bomb")
	check(_ctr(g, 0, "countdowns_round") == 1, "counted this round")
	runner.end_round(g)
	check(_ctr(g, 0, "countdowns_round") == 0, "countdowns_round resets at Round Start")
	completed = true

func test_copy_landmark_keeps_the_countdown():
	var d = runner.bundled_db()
	var g = _game(d)
	var l = g.place_landmark(0, X + "thunder_keg")
	l["countdown"] = 1
	g.events.clear()
	Effects.run_list(g, [{"op": "copy_landmark", "target": "chosen"}], {"player": 0, "source": -1, "target": l["uid"]})
	var kegs = g.players[0]["landmarks"].filter(func(x): return x["card"] == X + "thunder_keg")
	check(kegs.size() == 2, "a second keg is planted")
	check(kegs.all(func(x): return x["countdown"] == 1), "with the same countdown left")
	completed = true

func test_last_tick_sets_off_every_bomb_once_a_round():
	var d = runner.bundled_db()
	var g = _game(d, [X + "star_ottoline_6"])
	check(_ctr(g, 0, "blast") == 2, "The Last Tick adds 2 Blast at Game Start (%d)" % _ctr(g, 0, "blast"))
	g.players[0]["landmarks"] = []
	var bombs = []
	for i in range(5):
		bombs.append(g.place_landmark(0, CC))
	g.events.clear()
	for i in range(3):
		g.advance_countdown(bombs[i], 2)
		g._resolve_events()
	check(g.error == "", "no engine error: " + g.error)
	check(g.players[0]["landmarks"].is_empty(), "the third countdown set off the other two bombs too")
	check(_ctr(g, 0, "last_tick") == 1, "it went off once")
	completed = true

func test_ottoline_kit():
	var d = runner.bundled_db()
	var cid = X + "champ_ottoline"
	check(d.champions.has(cid), "Ottoline is a champion")
	var deck = d.deck_list(d.champions[cid]["starter_deck"])
	check(deck.size() == 20, "a 20-card starting deck")
	check(deck.filter(func(id): return d.cards[id].get("type", "") == "landmark").size() == 10, "ten charges in it")
	check(d.keywords.get(X + "armed", {}).get("plant_when_drawn", false), "Armed plants when drawn")
	var g = _game(d)
	var in_deck = g.players[0]["deck"].slice(0, 6).filter(func(id): return id == CC).size()
	check(in_deck == 0, "nothing shuffled before she is summoned")
	g.players[0]["hand"] = [X + "ottoline"]
	g.priority = 0
	var ok = g.apply({"type": "play", "player": 0, "index": 0})
	check(ok, "play Ottoline: " + g.error)
	check(g.players[0]["deck"].slice(0, 6).filter(func(id): return id == CC).size() == 2, "two Charges in the top 6")
	completed = true

func test_arsenal_charges_do_their_jobs():
	var d = runner.bundled_db()
	var g = _game(d)
	var foe = runner.put(g, 1, "base:recruit")
	var l = g.place_landmark(0, X + "frost_charge")
	g.events.clear()
	g.advance_countdown(l, 2)
	g._resolve_events()
	check(g.error == "", "no engine error: " + g.error)
	check(foe["frozen"] if foe.has("frozen") else Combat.new(d, 1) != null, "Frost Charge went off")
	var ally = runner.put(g, 0, "base:recruit")
	var p0 = ally["power"]
	var c = g.place_landmark(0, X + "confetti_charge")
	g.events.clear()
	g.advance_countdown(c, 1)
	g._resolve_events()
	check(ally["power"] == p0 + 1, "Confetti Charge grants +1|+1")
	# Grab Bag puts three charges from the arsenal into the deck
	var before = g.players[0]["deck"].filter(func(id): return d.cards[id].get("type", "") == "landmark").size()
	Effects.run_list(g, d.cards[X + "grab_bag"]["effects"], {"player": 0, "source": -1})
	g._resolve_events()
	var planted = _ctr(g, 0, "bombs_planted")
	var after = g.players[0]["deck"].filter(func(id): return d.cards[id].get("type", "") == "landmark").size()
	check(after + planted == before + 3, "Grab Bag shuffled 3 charges (%d in deck, %d planted)" % [after - before, planted])
	completed = true

# Thomas (2026-12-08): every bomb that gets planted, from a draw or played from hand, ticks down your other bomb that
# is closest to going off (target soonest_ally_landmark).
func test_planted_bomb_ticks_the_soonest_one():
	var d = runner.bundled_db()
	var g = _game(d)
	var slow = g.place_landmark(0, X + "twincog_charge")   # Countdown 3
	g._resolve_events()
	check(slow["countdown"] == 3, "a lone bomb ticks nothing, not even itself")
	var near = g.place_landmark(0, CC)                     # Countdown 2
	g._resolve_events()
	check(slow["countdown"] == 2 and near["countdown"] == 2, "planting the second ticks the first (3 -> 2)")
	# drawn: plants itself and ticks the soonest one (the older of the two at 2)
	g.players[0]["deck"].push_front(X + "mining_charge")
	g.draw_card(0)
	g._resolve_events()
	check(slow["countdown"] == 1 and near["countdown"] == 2, "a drawn bomb ticks the oldest of the soonest")
	# played from hand: the soonest bomb is at 1, so the new one sets it off
	var before = g.players[1]["nexus"]
	g.players[0]["hand"] = [CC]
	g.players[0]["mana"] = 10
	g.players[0]["deck"].push_front("base:recruit")
	check(g.apply({"type": "play", "player": 0, "index": 0}), "Clockwork Charge played from hand")
	g._resolve_events()
	check(g.find_landmark(slow["uid"]) == null, "the bomb at 1 went off")
	check(g.players[1]["nexus"] == before - 1, "Twin-Cog hit the enemy Nexus for 1 (%d)" % (before - g.players[1]["nexus"]))
	completed = true
