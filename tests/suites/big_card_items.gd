extends "res://tests/suite.gd"
# Big-card items (2026-12-10, tools/items_big_cards.py): items that fit only cards costing 6 or more (item field
# min_cost / max_cost, CardDB._item_fit).
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const Validator = preload("res://src/content/validator.gd")
const BIG = "base:cragborn_titan"   # an 8-cost reward unit
const SMALL = "base:recruit"

func test_big_items_fit_only_big_cards():
	var tread = "base:item_big_quaking_tread"
	check(db.items.has(tread) and int(db.items[tread]["min_cost"]) == 6, "big-card item loaded")
	check(int(db.cards[BIG]["cost"]) >= 7 and int(db.cards[SMALL]["cost"]) < 6, "test cards")
	check(db.why_no_item(BIG, tread) == "", "fits an 8-cost unit")
	check(db.why_no_item(SMALL, tread).contains("6 or more"), "not a cheap unit: " + db.why_no_item(SMALL, tread))
	var load = "base:item_big_lightened_load"
	var cheaper = db.with_item(BIG, load)
	db.materialize(cheaper)
	check(cheaper != "" and int(db.cards[cheaper]["cost"]) == int(db.cards[BIG]["cost"]) - 2, "Lightened Load: 2 less")
	check(Validator.new(db).validate("items", {"id": "base:item_x", "name": "X", "rarity": "rare", "applies_to": ["unit"], "text": "X.", "min_cost": 7, "max_cost": 3}).size() > 0, "min above max is refused")
	check(Validator.new(db).validate("items", db.items[tread]).is_empty(), "the item validates")
	completed = true

func test_offers_need_a_big_card_in_the_deck():
	var run = AdventureRun.new(db)
	run.start("base:adv_ashen_road", "base:champ_veyra", 7)
	run.state["deck"] = [SMALL, SMALL, "base:spark"]
	check(run.item_targets("base:item_big_giants_tithe").is_empty(), "no big card: nothing to put it on")
	run.state["deck"].append(BIG)
	check(run.item_targets("base:item_big_giants_tithe") == [3], "the big card takes it")
	var offers = run._roll_item_offers(20, "")
	for o in offers:
		if str(o["item"]).begins_with("base:item_big_"):
			check(db.base_of(o["card"]) == BIG, "big items are only offered on the big card: " + o["card"])
	completed = true
