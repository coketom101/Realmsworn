extends "res://tests/suite.gd"
# Subtype items (items batch 2, tools/items_batch2/subtypes.py): items that fit one subtype or pay off for it.

func _card(id, extra = {}):
	var c = {"id": id, "name": id, "type": "unit", "cost": 1, "power": 1, "health": 3, "keywords": [], "abilities": [], "text": ""}
	c.merge(extra, true)
	db.cards[id] = c
	return id

func test_drill_banner_lifts_only_other_soldiers():
	var g = make_game()
	_card("t:soldier", {"subtypes": ["soldier"]})
	_card("t:plain")
	check(db.why_no_item("t:plain", "base:item_drill_banner") != "", "Drill Banner only fits Soldiers")
	var id = db.with_item("t:soldier", "base:item_drill_banner")
	check(id != "", "a Soldier takes it")
	var mate = g.summon(0, "t:soldier")
	var other = g.summon(0, "t:plain")
	g.players[0]["hand"] = [id]
	check(g.apply({"type": "play", "player": 0, "index": 0}), "played")
	check(g.power_of(mate) == 2, "the other Soldier gets +1|+0: %d" % g.power_of(mate))
	check(g.power_of(other) == 1, "a unit of no subtype does not")
	completed = true

func test_pack_totem_grants_beasts_summoned_later():
	var g = make_game()
	_card("t:beast", {"subtypes": ["beast"]})
	var id = db.with_item("t:beast", "base:item_pack_totem")
	g.players[0]["hand"] = [id]
	check(g.apply({"type": "play", "player": 0, "index": 0}), "played")
	var first = g.players[0]["board"][0]
	check(g.power_of(first) == 1, "the totem does not feed itself")
	g.players[0]["hand"] = ["t:beast"]
	g.players[0]["mana"] = 5
	g.apply({"type": "pass", "player": 1})
	check(g.apply({"type": "play", "player": 0, "index": 0}), "the next Beast is played")
	var next = g.players[0]["board"][-1]
	check(g.power_of(next) == 2 and g.health_of(next) == 4, "the next Beast gets +1|+1")
	completed = true

func test_subtype_items_need_the_subtype_in_the_deck():
	var run = preload("res://src/adventure/adventure_run.gd").new(db)
	run.start("base:adv_ashen_road", "base:champ_veyra", 3)
	run.state["deck"] = []
	check(run.why_no_item_offer("base:item_drill_banner") != "", "no Soldiers in the deck: not offered")
	_card("t:soldier2", {"subtypes": ["soldier"]})
	for i in range(4):
		run.state["deck"].append("t:soldier2")
	check(run.why_no_item_offer("base:item_drill_banner") == "", "four Soldiers: offered")
	completed = true
