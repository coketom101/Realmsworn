extends "res://tests/suite.gd"
# Buffs you can follow and seeded deck cards (2026-12-08, Thomas testing Celandine: "could not see which units got
# buffed", an animation when a card is added to a deck, and "show the number of that said item in the deck"):
# src/ui/buff_fx.gd (engine fx lift / hand / everywhere), deck piles for shuffles, src/content/seeded_cards.gd.
const BattleFx = preload("res://src/ui/battle_fx.gd")
const BuffFx = preload("res://src/ui/buff_fx.gd")
const Effects = preload("res://src/engine/effects.gd")
const SeededCards = preload("res://src/content/seeded_cards.gd")
const PlaystyleCounters = preload("res://src/content/playstyle_counters.gd")

func _run(g, effects, ctx) -> Array:
	var before = BattleFx.snapshot(g)
	var start = g.fx.size()
	var c = {"player": 0, "source": -1}
	c.merge(ctx, true)
	Effects.run_list(g, effects, c, 1)
	g._resolve_events()
	return BattleFx.plan(before, BattleFx.snapshot(g), g.fx.slice(start), "full")

func _bundled_game():
	var d = runner.bundled_db()
	var g = Combat.new(d, 7)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	g.setup({"player": {"cards": filler}, "enemy": {"cards": filler}})
	g.apply({"type": "mulligan", "player": 0, "indices": []})
	g.apply({"type": "mulligan", "player": 1, "indices": []})
	return g

func test_each_buffed_unit_lights_up_in_turn():
	var g = make_game()
	var a = runner.put(g, 0, "base:recruit")
	var b = runner.put(g, 0, "base:troll")
	var c = runner.put(g, 0, "base:brute")
	var steps = _run(g, [{"op": "buff", "target": "all_allies", "power": 1, "health": 1}], {"source": a["uid"]})
	var lifts = steps.filter(func(s): return s["anim"] == "lift")
	check(lifts.size() == 3, "every buffed unit gets a light: %d" % lifts.size())
	check(float(lifts[1]["at"]) > float(lifts[0]["at"]) and float(lifts[2]["at"]) > float(lifts[1]["at"]), "one after another")
	check(lifts.filter(func(s): return s.has("src")).size() == 2, "the light flies from the unit that did it (not to itself)")
	for l in lifts:
		var chip = steps.filter(func(s): return s["anim"] == "buff" and s["uid"] == l["uid"])
		check(chip.size() == 1 and float(chip[0]["at"]) >= float(l["at"]), "the +1|+1 chip lands with the unit's light")
	# a keyword granted and a heal light up too
	var dmg = b
	dmg["damage"] = 1
	steps = _run(g, [{"op": "grant_keyword", "target": "chosen", "keyword": "elusive"}, {"op": "heal", "target": "chosen", "amount": 1}],
		{"source": -1, "target": dmg["uid"]})
	var ops = steps.filter(func(s): return s["anim"] == "lift").map(func(s): return s["op"])
	check(ops == ["grant_keyword"], "one light per unit, the first effect's look: %s" % [ops])
	check(BuffFx.hand_text(-1, 0, 0) == "-1 cost" and BuffFx.hand_text(0, 2, 1) == "+2|+1", "hand chip words")
	completed = true

func test_chimes_ring_then_their_buffs_fly():
	var g = _bundled_game()
	g.summon(0, "base:recruit")
	g.summon(0, "base:brute")
	for i in range(3):
		g.players[0]["deck"].push_front("expansion1:chime")
	var before = BattleFx.snapshot(g)
	var n0 = g.fx.size()
	g.draw_card(0)
	g._resolve_events()
	var steps = BattleFx.plan(before, BattleFx.snapshot(g), g.fx.slice(n0), "full")
	var pile = steps.filter(func(s): return s["anim"] == "pile" and s["how"] == "chime")
	check(pile.size() == 1, "the Chimes show at the deck")
	var lifts = steps.filter(func(s): return s["anim"] == "lift")
	var hand = steps.filter(func(s): return s["anim"] == "hand_buff")
	check(lifts.size() + hand.size() >= 1 or steps.any(func(s): return s["anim"] in ["hit", "nexus_heal"]), "what the Chimes did shows: %s" % [steps.map(func(s): return s["anim"])])
	for l in lifts:
		check(float(l["at"]) >= float(pile[0]["at"]) + BuffFx.CHIME_WAIT - 0.001, "a Chime's light leaves once its card was seen")
		check(str(l.get("card", "")).ends_with("chime"), "the light comes from the Chime (the deck)")
	completed = true

func test_hand_and_everywhere_changes_show():
	var g = make_game()
	g.players[0]["hand"] = ["base:recruit", "base:spark"]
	var start = g.fx.size()
	var before = BattleFx.snapshot(g)
	g.change_hand_card(0, 0, 0, 1, 1)
	g.change_hand_card(0, 1, -1, 0, 0)
	g.change_hand_card(1, 0, 1, 0, 0)   # the enemy's hand stays hidden
	g.add_everywhere(0, {"power": 1, "health": 0})
	var steps = BattleFx.plan(before, BattleFx.snapshot(g), g.fx.slice(start), "full")
	var hand = steps.filter(func(s): return s["anim"] == "hand_buff")
	check(hand.size() == 2, "your two hand cards light up, not the enemy's: %s" % [hand])
	check(hand.any(func(s): return s["text"] == "+1|+1") and hand.any(func(s): return s["text"] == "-1 cost"), "with what changed")
	var ew = steps.filter(func(s): return s["anim"] == "everywhere")
	check(ew.size() == 1 and ew[0]["text"] == "+1|+0 EVERYWHERE", "an Everywhere buff names itself at the deck: %s" % [ew])
	completed = true

func test_cards_going_into_decks_show():
	var g = make_game()
	var steps = _run(g, [{"op": "shuffle_into_deck", "card": "base:spark", "count": 2}], {})
	var pile = steps.filter(func(s): return s["anim"] == "pile" and s["how"] == "shuffle")
	check(pile.size() == 1 and pile[0]["side"] == 0 and pile[0]["n"] == 2 and pile[0]["cards"].size() == 2, "your own shuffle shows the cards flying in")
	var call = BattleFx.plan(BattleFx.snapshot(g), BattleFx.snapshot(g), [{"t": "champion_call", "p": 0, "card": "base:kael", "how": "shuffle"}], "full")
	check(call.any(func(s): return s["anim"] == "pile" and s["how"] == "call"), "a champion shuffled into the deck shows")
	completed = true

func test_seeded_cards_are_counted():
	var d = runner.bundled_db()
	var table = SeededCards.of(d)
	check(table.has("expansion1:chime") and table["expansion1:chime"]["group"] == "Chimes", "Chimes are seeded cards")
	check(table.has("astra_torment:hex") and table["astra_torment:hex"]["planted"], "Hexes are planted in the enemy deck")
	check(table.has("expansion1:clockwork_charge") and table["expansion1:clockwork_charge"]["group"] == "Charges", "Armed charges")
	check(not table.has("base:flicker_moth"), "a card that only shuffles itself back is an ordinary card")
	check(not table.has("base:recruit"), "plain cards are not counted")
	check(table.keys().all(func(id): return not d.cards[id].get("champion", false)), "champions shuffled in are left to the champion tracker")
	var deck = ["base:recruit", "expansion1:chime", "expansion1:chime", "expansion1:clockwork_charge", "astra_torment:hex"]
	check(SeededCards.line(d, deck, true) == "2 Chimes  1 Charge  1 Hex", "your deck: " + SeededCards.line(d, deck, true))
	check(SeededCards.line(d, deck, false) == "1 Hex", "the enemy deck shows only what you planted: " + SeededCards.line(d, deck, false))
	check(SeededCards.line(d, ["base:recruit"], true) == "", "nothing seeded: no line")
	completed = true

func test_playstyle_counters_show_each_champions_numbers():
	var d = runner.bundled_db()
	var g = Combat.new(d, 5)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	g.setup({"player": {"cards": ["beyond:hinako"] + filler}, "enemy": {"cards": ["base:rosalind"] + filler}})
	check(PlaystyleCounters.champions_of(g, 0) == ["beyond:hinako"], "your champion is found wherever it is")
	var names = PlaystyleCounters.counters_of(d, "beyond:hinako")
	check(names.has("hinako_worship"), "counters from every form, Worship included: %s" % [names])
	g.players[0]["counters"]["hinako_worship"] = 2
	var its = PlaystyleCounters.items(g, 0)
	check(its.size() <= PlaystyleCounters.MAX_ITEMS, "a short line")
	check(not its.any(func(it): return it["counter"] == "hinako_endure"), "the level-up counter the portrait ring shows is left out")
	check(not PlaystyleCounters.line(g, 0).contains("Hinako"), "the champion's own name is not repeated: " + PlaystyleCounters.line(g, 0))
	# a champion whose plan keeps a second number (Rosalind: Harmony levels her, Held is her other count)
	g.players[1]["counters"]["held"] = 3
	var foe = PlaystyleCounters.line(g, 1)
	check(foe == "Held 3", "Rosalind's other number: " + foe)
	check(not names.has("hinako_conquer"), "a later form's Trials wait until she is in that form")
	check(PlaystyleCounters.items(g, 0)[0]["counter"] == "hinako_worship", "numbers already moving come first")
	check(PlaystyleCounters.line(make_game(), 0) == "", "no champions, no line")
	completed = true

func test_your_deck_pile_shows_seeded_cards_and_counters():
	var ui = make_ui(41)
	var pl = ui.game.players[0]
	pl["deck"].append("base:rosalind")
	pl["counters"]["held"] = 1
	ui.game.players[1]["deck"].append("base:rosalind")
	ui._refresh()
	var mine = ui.screen_root.find_children("Tracker0", "", true, false)
	check(mine.size() == 1 and str(mine[0].text) == "Held 1", "your champions' numbers under your deck: %s" % [mine])
	if mine.is_empty():
		completed = true
		return
	check(ui.screen_root.find_children("Tracker1", "", true, false).is_empty(), "never the enemy's (hidden information)")
	var font = mine[0].get_theme_font("font")
	var fitted = ui.fit_parts(["1 Aurelian", "22 Chimes", "3 Charges", "9 Talismans"], font, 11, 108)
	check(font.get_string_size(fitted, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x <= 108 and fitted.begins_with("1 Aurelian"), "only what fits the column: " + fitted)
	check(ui.fit_parts(["1 A very long card name that never fits"], font, 11, 60).ends_with("..."), "one long part is cut short")
	completed = true
