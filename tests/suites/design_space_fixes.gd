extends "res://tests/suite.gd"
# Fixes for the design-space champions (2026-12-10, Thomas): battle rules 6 (Combat.SPILL_RULES) stops Reprise from
# bringing back Reprise spells (free One More Time copies drew Pascal's whole deck), lets Spillover play a copy so the
# deck card stays (Ivo ran out of cards) and lets Amalgam work with one fallen follower (Ondine); older battles keep
# the old rules. Surge can be turned off per play ("surge": false), and the battle bar shows Snares, the Surge switch
# and an EDGE mark on the edge cards of your hand.
const Effects = preload("res://src/engine/effects.gd")

var _bundled = null

func bdb():
	if _bundled == null:
		_bundled = runner.bundled_db()   # the expansion1 cards (Pascal, Ivo, Brea, Dace) live in a bundled pack
	return _bundled

func game(rules = Combat.RULES):
	var gm = Combat.new(bdb(), 7)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	gm.setup({"rules": rules, "player": {"cards": filler}, "enemy": {"cards": filler}})
	gm.apply({"type": "mulligan", "player": 0, "indices": []})
	gm.apply({"type": "mulligan", "player": 1, "indices": []})
	for pl in gm.players:
		pl["hand"] = []
		pl["gems"] = 10
		pl["mana"] = 10
	return gm

func run(gm, list, p = 0):
	Effects.run_list(gm, list, {"player": p, "source": -1})
	gm._resolve_events()
	gm._check_deaths()

func test_new_battles_play_rules_6():
	check(Combat.RULES >= Combat.SPILL_RULES and Combat.SPILL_RULES == 6, "new battles play rules 6")
	completed = true

func test_reprise_passes_over_reprise_spells():
	var gm = game()
	gm.players[0]["spent_spells"] = ["base:spark", "expansion1:one_more_time"]
	run(gm, [{"op": "reprise", "amount": 2}])
	check(gm.players[0]["hand"].size() == 1, "one copy comes back")
	check(gm.db.base_of(gm.db.strip_mods(gm.players[0]["hand"][0])) == "base:spark", "it is the last spell that is not a Reprise spell")
	check(gm.players[0]["spent_spells"] == ["expansion1:one_more_time"], "only that cast is used up")
	run(gm, [{"op": "reprise"}])
	check(gm.players[0]["hand"].size() == 1, "a Reprise spell never comes back")
	# older battles keep the old rule
	var old = game(5)
	old.players[0]["spent_spells"] = ["base:spark", "expansion1:one_more_time"]
	run(old, [{"op": "reprise", "amount": 2}])
	check(old.db.base_of(old.db.strip_mods(old.players[0]["hand"][0])) == "expansion1:one_more_time", "rules 5: the last spell, whatever it is")
	completed = true

func test_pascal_cannot_draw_his_deck_with_free_copies():
	var gm = game()
	gm.priority = 0
	gm.players[0]["hand"] = ["expansion1:one_more_time"]
	var deck_before = gm.players[0]["deck"].size()
	check(gm.apply({"type": "play", "player": 0, "index": 0}), "cast One More Time")
	gm.apply({"type": "pass", "player": 1})
	var casts = 0
	while casts < 10:
		var i = -1
		for k in range(gm.players[0]["hand"].size()):
			if gm.db.base_of(gm.db.strip_mods(gm.players[0]["hand"][k])) == "expansion1:one_more_time" and gm.can_play(0, k):
				i = k
		if i < 0:
			break
		gm.priority = 0
		gm.apply({"type": "play", "player": 0, "index": i})
		gm.apply({"type": "pass", "player": 1})
		casts += 1
	check(casts == 0, "no free copy of One More Time comes back (%d)" % casts)
	check(deck_before - gm.players[0]["deck"].size() <= 1, "it drew once")
	completed = true

func test_spillover_keeps_the_deck_card():
	var gm = game()
	gm.players[0]["deck"] = ["base:recruit"]
	run(gm, [{"op": "spillover", "below": 9}])
	check(gm.players[0]["deck"] == ["base:recruit"], "the deck card stays")
	check(gm.players[0]["board"].size() == 1, "a copy came out for free")
	check(int(gm.players[0]["counters"].get("spillovers", 0)) == 1, "it counts")
	var old = game(5)
	old.players[0]["deck"] = ["base:recruit"]
	run(old, [{"op": "spillover", "below": 9}])
	check(old.players[0]["deck"].is_empty(), "rules 5: the card left the deck")
	completed = true

func test_amalgam_works_with_one_fallen_follower():
	var gm = game()
	gm.players[0]["dead"] = ["base:recruit"]
	run(gm, [{"op": "amalgam", "count": 2, "card": "base:recruit"}])
	check(gm.players[0]["board"].size() == 1, "one is enough")
	check(gm.players[0]["dead"].is_empty(), "it was used")
	var none = game()
	run(none, [{"op": "amalgam", "count": 2, "card": "base:recruit"}])
	check(none.players[0]["board"].is_empty(), "none: nothing happens")
	var old = game(5)
	old.players[0]["dead"] = ["base:recruit"]
	run(old, [{"op": "amalgam", "count": 2, "card": "base:recruit"}])
	check(old.players[0]["board"].is_empty(), "rules 5: two were needed")
	completed = true

func test_surge_can_be_turned_off():
	var gm = game()
	var c = gm.card("expansion1:steam_recruit")
	check(c.has("surge"), "Steam Recruit has Surge")
	gm.priority = 0
	gm.players[0]["hand"] = ["expansion1:steam_recruit", "expansion1:steam_recruit"]
	var mana = gm.players[0]["mana"]
	check(gm.apply({"type": "play", "player": 0, "index": 0, "surge": false}), "played with Surge off")
	check(not gm.players[0]["surged"], "not surged")
	check(gm.players[0]["mana"] == mana - int(c["cost"]), "only the card's cost was paid")
	gm.apply({"type": "pass", "player": 1})
	gm.priority = 0
	mana = gm.players[0]["mana"]
	check(gm.apply({"type": "play", "player": 0, "index": 0}), "played with Surge on")
	check(gm.players[0]["surged"], "surged")
	check(gm.players[0]["mana"] == mana - int(c["cost"]) - int(c["surge"]), "the extra cost was paid")
	completed = true

func test_battle_bar_hints():
	var ui = make_ui(3)
	ui.game = game()
	var gm = ui.game
	gm.players[0]["hand"] = ["expansion1:steam_recruit"]
	var bar = HBoxContainer.new()
	var chip = ui._surge_chip(bar)
	check(chip != null and chip.text == "SURGE: ON", "a Surge card in hand shows the switch")
	ui.surge_off = true
	var off = ui._surge_chip(bar)
	check(off.text == "SURGE: OFF", "and it says when it is off")
	ui.surge_off = false
	check(ui._snare_chip(bar) == null, "no Snares: no chip")
	gm.set_snare(0, "expansion1:bramble_snare")
	gm.set_snare(1, "expansion1:leech_pit")
	var sn = ui._snare_chip(bar)
	check(sn != null and sn.text.contains("YOUR SNARES 1") and sn.text.contains("ENEMY SNARES 1"), "both sides' Snares are counted")
	check(sn.tooltip_text.contains("Briar Tripwire") and not sn.tooltip_text.contains("Leech Pit"), "yours are named, the enemy's stay hidden")
	check(not ui._edgeplay_matters(), "no Edgeplay card: no edge marks")
	gm.players[0]["hand"] = ["expansion1:dace", "base:recruit"]
	check(ui._edgeplay_matters(), "Dace in hand: the edges are marked")
	check(ui._edge_mark(Vector2(100, 140), true).name == "EdgeMark", "the mark")
	bar.free()
	completed = true
