extends "res://tests/suite.gd"
# Everywhere buffs (2026-12-07, Thomas): buff / grant_keyword / add_stacks with "everywhere": true reach the matching
# units on your board now and every matching unit card of yours wherever it is (hand, deck, created or summoned
# later). Scope "adventure" keeps them for the rest of the adventure (persist "everywhere").
const Effects = preload("res://src/engine/effects.gd")

func _game():
	var g = Combat.new(db, 11)
	var deck = []
	for i in range(10):
		deck.append("base:recruit")
		deck.append("base:duelist")
	g.setup({"rules": Combat.RULES, "player": {"cards": deck}, "enemy": {"cards": deck.duplicate()}})
	g.apply({"type": "mulligan", "player": 0, "indices": []})
	g.apply({"type": "mulligan", "player": 1, "indices": []})
	for pl in g.players:
		pl["hand"] = []
		pl["gems"] = 10
		pl["mana"] = 10
	return g

func _buff(g, extra = {}, source = -1):
	var e = {"op": "buff", "target": "all_allies", "power": 1, "health": 2, "duration": "permanent", "everywhere": true}
	e.merge(extra, true)
	Effects.run_list(g, [e], {"player": 0, "source": source})

func test_everywhere_reaches_board_hand_deck_and_later_summons():
	var g = _game()
	var on_board = runner.put(g, 0, "base:recruit")
	var foe = runner.put(g, 1, "base:recruit")
	g.players[0]["hand"] = ["base:recruit"]
	_buff(g)
	check(g.power_of(on_board) == 3 and g.health_of(on_board) == 3, "the unit on the board took +1|+2 at once")
	check(g.power_of(foe) == 2, "enemy units are not touched")
	check(g.shown_stats(0, "base:recruit") == [3, 3], "a card in hand shows +1|+2")
	check(g.shown_stats(1, "base:recruit") == [2, 1], "the enemy's copies do not")
	var later = runner.put(g, 0, "base:recruit")
	check(g.power_of(later) == 3 and g.health_of(later) == 3, "a unit summoned later (from hand or deck) has it too")
	check(int(later.get("everywhere", 0)) == 1, "the unit remembers it carries an Everywhere buff (the mark)")
	g.create_in_hand(0, "base:duelist")
	check(g.shown_stats(0, "base:duelist") == [4, 4], "a created card has it too")
	_buff(g)
	var third = runner.put(g, 0, "base:recruit")
	check(g.power_of(third) == 4 and g.health_of(third) == 5, "two Everywhere buffs add up")
	check(g.players[0]["everywhere"].size() == 1, "equal buffs merge into one entry")
	check(g.power_of(on_board) == 4, "the first unit took the second buff once, not twice")
	check(int(g.players[0]["counters"].get("everywhere_buffs", 0)) == 2, "counter everywhere_buffs")
	check(str(g.error) == "", "no engine errors: %s" % g.error)
	completed = true

func test_everywhere_filters():
	var g = _game()
	_buff(g, {"with_subtype": "gladiator"})
	check(g.shown_stats(0, "base:duelist") == [4, 4], "Gladiators everywhere get it")
	check(g.shown_stats(0, "base:recruit") == [2, 1], "other units do not")
	var g2 = _game()
	_buff(g2, {"with_keyword": "challenger"})
	check(g2.shown_stats(0, "base:duelist") == [4, 4] and g2.shown_stats(0, "base:recruit") == [2, 1], "with_keyword reads printed keywords")
	# a single unit: that card and every copy of it
	var g3 = _game()
	var one = runner.put(g3, 0, "base:duelist")
	Effects.run_list(g3, [{"op": "buff", "target": "self", "power": 2, "duration": "permanent", "everywhere": true}], {"player": 0, "source": one["uid"]})
	check(g3.power_of(one) == 5, "self gets it")
	check(g3.shown_stats(0, "base:duelist")[0] == 5 and g3.shown_stats(0, "base:recruit")[0] == 2, "copies of that card everywhere, nothing else")
	# a round buff never becomes an Everywhere buff
	var g4 = _game()
	_buff(g4, {"duration": "round"})
	check(g4.players[0]["everywhere"].is_empty(), "a this-round buff is not recorded")
	# keywords and stacks
	var g5 = _game()
	Effects.run_list(g5, [{"op": "grant_keyword", "target": "all_allies", "keyword": "tough", "everywhere": true}], {"player": 0})
	var t = runner.put(g5, 0, "base:recruit")
	check(g5.has_kw(t, "tough"), "a keyword granted Everywhere arrives with later units")
	Effects.run_list(g5, [{"op": "add_stacks", "target": "all_allies", "keyword": "thorns", "amount": 2, "everywhere": true}], {"player": 0})
	var s = runner.put(g5, 0, "base:recruit")
	check(g5.stacks_of(s, "thorns") == 2 and g5.stacks_of(t, "thorns") == 2, "stacks Everywhere: on the board now and on later units")
	check(str(g5.error) == "", "no engine errors: %s" % g5.error)
	completed = true

func test_everywhere_adventure_scope_and_clone():
	var g = _game()
	_buff(g, {"scope": "adventure"})
	check(g.players[0]["persist"].get("everywhere", []).size() == 1, "adventure scope keeps the buff in persist")
	var copy = g.clone()
	runner.put(copy, 0, "base:recruit")
	check(g.players[0]["board"].is_empty(), "a look-ahead copy never touches the battle")
	# the next battle of the adventure starts with it
	var g2 = Combat.new(db, 12)
	var deck = []
	for i in range(20):
		deck.append("base:recruit")
	g2.setup({"rules": Combat.RULES, "player": {"cards": deck, "persist": g.players[0]["persist"].duplicate(true)}, "enemy": {"cards": deck.duplicate()}})
	check(g2.shown_stats(0, "base:recruit") == [3, 3], "the next battle's cards show it")
	var u = runner.put(g2, 0, "base:recruit")
	check(g2.power_of(u) == 3 and g2.health_of(u) == 3, "and its units are summoned with it")
	completed = true

func test_everywhere_in_hand_display_and_keyword():
	check(db.keywords.has("everywhere"), "Everywhere is a keyword with a tooltip")
	var ui = make_ui(5)
	ui._on_confirm_mulligan()
	var unit_id = ""
	for id in ui.game.players[0]["hand"]:
		if ui.game.card(id)["type"] == "unit":
			unit_id = id
			break
	if unit_id != "":
		var before = ui._with_power_fantasy(ui._card_info(unit_id), 0)
		Effects.run_list(ui.game, [{"op": "buff", "target": "all_allies", "power": 1, "health": 1, "duration": "permanent", "everywhere": true}], {"player": 0})
		var after = ui._with_power_fantasy(ui._card_info(unit_id), 0)
		check(after["power"] == before["power"] + 1 and after["health"] == before["health"] + 1, "the hand card shows the buff")
		check(after["keyword_ids"].has("everywhere"), "the hand card shows the Everywhere mark")
	check(CardText.glossary("Grant your Drakes +1|+1 Everywhere.", db.keywords).size() == 1, "card text names it and the hover explains it")
	ui.free()
	completed = true

const CardText = preload("res://src/ui/card_text.gd")
