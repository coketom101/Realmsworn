extends "res://tests/suite.gd"
# Engine words for the 63 new champions, batch 3 (Gearhaven, Starweald, Thornwild, Hollowfen, Saltspire, 2026-12-07):
# counter different_cards (Exhibit), gain_gem overflow into rings + gems_gained (Rings), op swell (Swell), op iterate
# (Prototype), copy_to_hand fleeting (Rebuke) and mill wash_up (Flotsam).
const Effects = preload("res://src/engine/effects.gd")

func _game(rules = 4):
	var g = Combat.new(db, 7)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	g.setup({"rules": rules, "player": {"cards": filler}, "enemy": {"cards": filler}})
	g.apply({"type": "mulligan", "player": 0, "indices": []})
	g.apply({"type": "mulligan", "player": 1, "indices": []})
	for pl in g.players:
		pl["hand"] = []
		pl["gems"] = 10
		pl["mana"] = 10
	return g

func _ctr(g, p, name):
	return int(g.players[p]["counters"].get(name, 0))

func test_different_cards_counts_each_card_once():
	var g = _game()
	var p = g.priority
	g.players[p]["hand"] = ["base:recruit", "base:recruit", "base:shieldbearer"]
	check(g.apply({"type": "play", "player": p, "index": 0}), "play a Recruit")
	g.priority = p
	check(g.apply({"type": "play", "player": p, "index": 0}), "play a second Recruit")
	g.priority = p
	check(g.apply({"type": "play", "player": p, "index": 0}), "play a Shieldbearer")
	check(_ctr(g, p, "different_cards") == 2, "two different cards played (%d)" % _ctr(g, p, "different_cards"))
	check(_ctr(g, 1 - p, "different_cards") == 0, "the other side played none")
	completed = true

func test_gem_overflow_becomes_rings():
	var g = _game()
	g.players[0]["gems"] = 8
	Effects.run_list(g, [{"op": "gain_gem", "amount": 1}], {"player": 0, "source": -1})
	check(g.players[0]["gems"] == 9 and _ctr(g, 0, "rings") == 0, "a gem under 10 is no Ring")
	Effects.run_list(g, [{"op": "gain_gem", "amount": 3}], {"player": 0, "source": -1})
	check(g.players[0]["gems"] == 10, "gems stop at 10")
	check(_ctr(g, 0, "rings") == 2, "the two past 10 became Rings (%d)" % _ctr(g, 0, "rings"))
	check(_ctr(g, 0, "gems_gained") == 2, "gems_gained counts only real gems (%d)" % _ctr(g, 0, "gems_gained"))
	Effects.run_list(g, [{"op": "gain_gem", "amount": 1}], {"player": 0, "source": -1})
	check(_ctr(g, 0, "rings") == 3, "at 10 every gem is a Ring")
	completed = true

func test_swell_raises_nexus_past_its_maximum():
	var g = _game()
	var top = g.players[0]["max_nexus"]
	g.players[0]["nexus"] = top
	Effects.run_list(g, [{"op": "swell", "amount": 3}], {"player": 0, "source": -1})
	check(g.players[0]["max_nexus"] == top + 3 and g.players[0]["nexus"] == top + 3, "Nexus and maximum both rose by 3")
	check(_ctr(g, 0, "swells") == 1 and _ctr(g, 0, "swelled") == 3, "swells and swelled counted")
	g.heal_nexus(0, 5)
	check(g.players[0]["nexus"] == top + 3, "healing still stops at the new maximum")
	completed = true

func test_iterate_grows_hand_and_deck_units_with_the_keyword():
	var g = _game()
	g.players[0]["hand"] = ["base:shieldbearer", "base:recruit", "base:spark"]
	g.players[0]["deck"] = ["base:shieldbearer", "base:recruit"]
	Effects.run_list(g, [{"op": "iterate", "keyword": "tough", "power": 1, "health": 2}], {"player": 0, "source": -1})
	var h = g.card(g.players[0]["hand"][0])
	check(h["power"] == 2 and h["health"] == 6, "the Shieldbearer in hand grew (%d|%d)" % [h["power"], h["health"]])
	check(g.players[0]["hand"][1] == "base:recruit", "a unit without the keyword is left alone")
	var d = g.card(g.players[0]["deck"][0])
	check(d["power"] == 2 and d["health"] == 6, "the Shieldbearer in the deck grew too")
	check(g.players[0]["deck"][1] == "base:recruit", "the deck Recruit is left alone")
	Effects.run_list(g, [{"op": "iterate", "keyword": "tough", "power": 1, "health": 1}], {"player": 0, "source": -1})
	check(g.card(g.players[0]["deck"][0])["power"] == 3, "iterations stack")
	check(_ctr(g, 0, "iterations") == 2, "iterations counted")
	check(str(g.error) == "", "no engine errors: %s" % g.error)
	completed = true

func test_copy_to_hand_can_make_a_fleeting_copy():
	var g = _game()
	Effects.run_list(g, [{"op": "copy_to_hand", "fleeting": true}], {"player": 0, "source": -1, "event_card": "base:bolt"})
	check(g.players[0]["hand"].size() == 1, "a copy arrived")
	var id = g.players[0]["hand"][0]
	check(db.is_fleeting(id) and db.base_of(id) == "base:bolt", "the copy is a Fleeting Bolt (%s)" % id)
	completed = true

func test_mill_wash_up_summons_milled_units():
	var g = _game()
	g.players[0]["board"] = []
	g.players[1]["deck"] = ["base:recruit", "base:bolt", "base:shieldbearer"]
	Effects.run_list(g, [{"op": "mill", "amount": 2, "wash_up": true}], {"player": 0, "source": -1})
	check(g.players[1]["deck"] == ["base:shieldbearer"], "two cards were milled")
	check(g.players[0]["board"].size() == 1, "the milled unit washed up on my side, the spell did not")
	var u = g.players[0]["board"][0]
	check(u["card"] == "base:recruit" and g.has_kw(u, "ephemeral"), "an Ephemeral Recruit")
	check(_ctr(g, 0, "washed_up") == 1, "washed_up counted")
	Effects.run_list(g, [{"op": "mill", "amount": 1}], {"player": 0, "source": -1})
	check(g.players[0]["board"].size() == 1, "a plain mill washes nothing up")
	completed = true
