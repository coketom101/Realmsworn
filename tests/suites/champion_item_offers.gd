extends "res://tests/suite.gd"
# Champion item stops favour your own champion (Thomas, 2026-12-09: "it always seems to be your support champion").
# The first offer of a {"choose": "item", "target": "champion"} reward goes on the main champion whenever an item fits
# it (AdventureRun._roll_item_offers), and items the champion's progression builds in (5-star signature item, bonus
# star items: CardDB.FREE_ITEM_ARCHETYPES) no longer fill the card's three item places (CardDB.counted_items).
# Odds over many runs: tools/champion_item_odds.gd.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")

const CHAMP = "base:champ_veyra"
const ADV = "base:adv_frostmere"

func _run(seed_value, supports = 2):
	var run = AdventureRun.new(db)
	run.start(ADV, CHAMP, seed_value)
	for k in range(supports):
		var cands = run._support_candidates("")
		run._add_support(cands[(seed_value * 7 + k * 13) % cands.size()], 2)
	return run

func test_first_champion_item_offer_is_the_main_champion():
	for seed_value in range(1, 13):
		var run = _run(seed_value)
		var offers = run._roll_item_offers(3, "", "champion")
		check(offers.size() == 3, "three champion item offers")
		check(not offers.is_empty() and db.base_of(offers[0]["card"]) == run.state["champion"], "seed %d: the first offer goes on your own champion" % seed_value)
		var cards = offers.map(func(o): return db.base_of(o["card"]))
		check(cards.count(run.state["champion"]) == 1, "seed %d: the others go on the supports' champion cards" % seed_value)
	completed = true

func test_plain_item_offers_do_not_lean():
	# Item stops without target "champion" keep picking any card.
	var run = _run(3)
	var offers = run._roll_item_offers(3, "")
	check(offers.size() == 3, "three item offers")
	check(offers.any(func(o): return not db.cards[db.base_of(o["card"])].get("champion", false)), "plain offers reach non-champion cards")
	completed = true

func test_built_in_items_leave_the_three_places_free():
	var card = db.champions[CHAMP]["card"]
	var sig = "base:sig_veyra"
	var legend = "base:bonus_legend_midrange"
	check(db.items.has(sig) and db.free_item(sig), "the 5-star signature item is built in")
	check(db.free_item(legend), "bonus star items are built in")
	var id = db.with_item(db.with_item(card, sig), legend)
	check(id != "" and db.counted_items(id).is_empty(), "built-in items take none of the three places")
	var plain = db.items.keys().filter(func(i): return not db.free_item(i) and db.items[i].get("applies_to", []).has(db.item_slot(card)) \
			and db.items[i].get("champion", "") == "" and db.items[i].get("subtypes", []).is_empty() and db.items[i].get("fits", []).is_empty())
	plain.sort()
	var full = id
	for i in range(CardDB.MAX_ITEMS):
		full = db.with_item(full, plain[i])
		check(full != "", "item %d still fits" % (i + 1))
	check(db.items_on(full).size() == 5, "two built-in items and three found ones")
	check(db.why_no_item(full, plain[CardDB.MAX_ITEMS]) != "", "a fourth found item is refused")
	completed = true

func test_max_star_champion_still_gets_champion_items():
	var run = AdventureRun.new(db)
	var card = db.champions[CHAMP]["card"]
	var legend = "base:bonus_legend_midrange"
	run.start(ADV, CHAMP, 4, {"items": [{"card": card, "item": "base:item_champions_crest"}, {"card": card, "item": "base:sig_veyra"},
			{"card": card, "item": legend}]})
	check(run.state["deck"].any(func(d): return db.base_of(d) == card and db.items_on(d).size() == 3), "the champion card starts with three items")
	var offers = run._roll_item_offers(3, "", "champion")
	check(not offers.is_empty() and db.base_of(offers[0]["card"]) == card, "a full-star champion card is still offered an item")
	completed = true
