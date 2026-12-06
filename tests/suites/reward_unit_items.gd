extends "res://tests/suite.gd"
# Reward units come armed and items go on every copy (Thomas, 2026-12-06): a unit picked from a card reward, boss loot
# or a shop arrives with a card item of its own rarity, plus the items its copies already wear; an item put on a card
# goes on every copy of it (AdventureRun.roll_unit_item, arriving_card, _spread_items; item_scope "all_copies").
const AdventureRun = preload("res://src/adventure/adventure_run.gd")

const CHAMP = "base:champ_veyra"
const ADV = "base:adv_frostmere"

func _run(seed_value = 5):
	var run = AdventureRun.new(db)
	run.start(ADV, CHAMP, seed_value)
	run.state["node"] = run.adventure()["nodes"][0]["id"]   # a real stop, so finishing a reward works
	return run

func _rank(rarity) -> int:
	return int(AdventureRun.RARITY_RANK.get(str(rarity), 0))

func _plain_unit(run):
	for id in db.content_card_ids():
		var c = db.cards[id]
		if c.get("type", "") == "unit" and not c.get("champion", false) and not c.get("token", false) \
				and run.roll_unit_item(id, "t") != "" and not run.state["deck"].any(func(d): return db.base_of(d) == id):
			return id
	return ""

func test_reward_units_arrive_with_an_item_of_their_rarity():
	var run = _run()
	var units = 0
	for seed_value in range(1, 9):
		run = _run(seed_value)
		run._grant({"choose": "card", "count": 4})
		check(run.state["status"] == "reward", "a card reward opens")
		var offer = run.state["offer"]
		for id in offer["options"]:
			var c = db.cards[id]
			var item = run.offer_unit_item(id)
			if c.get("type", "") != "unit":
				check(item == "", "only units come with an item: " + id)
				continue
			units += 1
			check(item != "", "an offered unit has an item: " + id)
			check(db.why_no_item(id, item) == "", "the item fits the unit")
			check(run.item_offered(item), "never an upgrade, burden, bonus-star or signature item")
			# its own rarity whenever an item of that rarity fits the unit
			var same = run._pool("item", "").filter(func(i): return db.items.has(i) and run.item_offered(i) and run.why_no_item_offer(i) == "" \
				and db.why_no_item(id, i) == "" and _rank(db.items[i].get("rarity", "common")) == _rank(c.get("rarity", "common")))
			if not same.is_empty():
				check(_rank(db.items[item].get("rarity", "common")) == _rank(c.get("rarity", "common")), "the item matches the card's rarity: %s %s" % [id, item])
		# picking a unit: both copies wear the item
		for i in range(offer["options"].size()):
			var id = offer["options"][i]
			var item = run.offer_unit_item(id)
			if item == "":
				continue
			var before = run.state["deck"].size()
			check(run.choose_reward(i), "the unit can be picked")
			var added = run.state["deck"].slice(before)
			check(added.size() == run.card_copies(id), "every copy joins")
			check(added.all(func(d): return db.base_of(d) == id and db.items_on(d).has(item)), "and every copy wears the item: %s" % str(added))
			break
	check(units > 0, "the offers held units")
	completed = true

func test_roll_does_not_touch_the_run_random_stream():
	var run = _run()
	var rng_before = run.rng.state
	var unit = _plain_unit(run)
	check(unit != "", "a unit with a fitting item exists")
	var a = run.roll_unit_item(unit, "x")
	check(run.rng.state == rng_before, "rolling a unit item leaves the run's own random stream alone")
	check(run.roll_unit_item(unit, "x") == a, "and the same stop, salt and card give the same item")
	var spell = ""
	for id in db.content_card_ids():
		if db.cards[id].get("type", "") == "spell":
			spell = id
			break
	check(run.roll_unit_item(spell, "x") == "", "spells get no reward item")
	completed = true

func test_reroll_rolls_new_unit_items():
	var run = _run(11)
	run.state["rerolls"] = 2
	run._grant({"choose": "card", "count": 3})
	check(run.reroll(), "the reward can be rerolled")
	for id in run.state["offer"]["options"]:
		if db.cards[id].get("type", "") == "unit":
			check(run.offer_unit_item(id) != "", "a rerolled unit option has an item too")
	completed = true

func test_shop_units_come_with_an_item():
	var found = false
	for seed_value in range(1, 12):
		var run = _run(seed_value)
		var shop = run._make_shop({"cards": 4, "powers": 0, "items": 0, "upgrades": 0})
		run.state["status"] = "shop"
		run.state["offer"] = shop
		run.state["gold"] = 999
		for i in range(shop["items"].size()):
			var ware = shop["items"][i]
			if ware["kind"] != "card" or db.cards[ware["id"]].get("type", "") != "unit":
				continue
			check(str(ware.get("unit_item", "")) != "", "a unit ware has an item")
			var before = run.state["deck"].size()
			check(run.buy(i), "the unit can be bought")
			var added = run.state["deck"].slice(before)
			check(added.size() == run.card_copies(ware["id"]) and added.all(func(d): return db.items_on(d).has(ware["unit_item"])), "every bought copy wears it")
			found = true
			break
		if found:
			break
	check(found, "a shop offered a unit")
	completed = true

func test_items_go_on_every_copy_and_new_copies_inherit_them():
	var run = _run()
	check(run.items_on_all_copies(), "items go on every copy by default")
	var unit = _plain_unit(run)
	var item = run.roll_unit_item(unit, "a")
	var other = ""
	for i in run._pool("item", ""):
		if db.items.has(i) and i != item and run.item_offered(i) and db.why_no_item(db.with_item(unit, item), i) == "":
			other = i
			break
	check(other != "", "a second item fits the unit")
	# a plain copy first, then one with an item: the item spreads to the plain copy
	run._add_card(unit)
	run._add_card(unit, [item])
	var copies = run.state["deck"].filter(func(d): return db.base_of(d) == unit)
	check(copies.size() == 2 and copies.all(func(d): return db.items_on(d) == [item]), "the older copy gets the new copy's item: %s" % str(copies))
	# an item found later goes on both
	var at = run.state["deck"].find(copies[0])
	check(run._apply_item(at, other, copies[0]), "an item reward goes on the card")
	copies = run.state["deck"].filter(func(d): return db.base_of(d) == unit)
	check(copies.all(func(d): return db.items_on(d).has(item) and db.items_on(d).has(other)), "and on every copy: %s" % str(copies))
	# a copy gained later (no item of its own) wears them too
	run._add_card(unit)
	check(db.items_on(run.state["deck"].back()).has(other) and db.items_on(run.state["deck"].back()).has(item), "a new copy inherits the deck's items")
	# a stale card id from an offer still finds the card
	check(run.deck_index_of(unit) >= 0, "a card is found by its plain id once its copies wear items")
	completed = true

func test_starting_deck_items_reach_new_copies():
	var run = _run()
	var deck = run.state["deck"]
	var armed = ""
	for id in deck:
		if not db.items_on(id).is_empty() and not db.cards[db.base_of(id)].get("champion", false):
			armed = id
			break
	if armed == "":
		# no level items at this level: put one on a starting card by hand
		for id in deck:
			if db.cards[db.base_of(id)].get("type", "") == "unit" and not db.cards[db.base_of(id)].get("champion", false):
				var it = run.roll_unit_item(db.base_of(id), "s")
				if it != "":
					run._apply_item(deck.find(id), it, id)
					armed = db.with_item(id, it)
					break
	check(armed != "", "a starting card wears an item")
	run._add_card(db.base_of(armed))
	check(db.items_on(run.state["deck"].back()) == db.items_on(armed), "a reward copy of a starting card gets its star/level items")
	completed = true

func test_burdens_stay_on_their_copy():
	var run = _run()
	var burden = ""
	for i in db.items:
		if str(db.items[i].get("archetype", "")) == "burden":
			burden = i
			break
	if burden == "":
		completed = true
		return
	var unit = ""
	for id in db.content_card_ids():
		var c = db.cards[id]
		if c.get("type", "") == "unit" and not c.get("champion", false) and db.why_no_item(id, burden) == "" \
				and not run.state["deck"].any(func(d): return db.base_of(d) == id):
			unit = id
			break
	check(unit != "", "a unit can carry the burden")
	run._add_card(unit)
	run._add_card(db.with_item(unit, burden))
	var plain = run.state["deck"].filter(func(d): return db.base_of(d) == unit and not db.items_on(d).has(burden))
	check(plain.size() == 1, "a trader burden does not spread to the other copies")
	run._add_card(unit)
	check(not db.items_on(run.state["deck"].back()).has(burden), "nor to copies gained later")
	completed = true

func test_card_scope_keeps_items_on_one_copy():
	var run = _run()
	run.state["item_scope"] = "card"
	var unit = _plain_unit(run)
	var item = run.roll_unit_item(unit, "a")
	run._add_card(unit)
	run._add_card(unit, [item])
	var copies = run.state["deck"].filter(func(d): return db.base_of(d) == unit)
	check(copies.filter(func(d): return db.items_on(d).has(item)).size() == 1, "with item_scope card the item stays on its own copy")
	completed = true
