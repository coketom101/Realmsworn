extends "res://tests/suite.gd"
# Gilded cards and golden foes (spice idea 4, 2026-12-22): src/adventure/gilded.gd (offers, golden stops),
# src/progression/gilded_book.gd (the collection book), Combat config "flee_round", the card look and the page.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const Progression = preload("res://src/progression/progression.gd")
const SaveSystem = preload("res://src/save/save_system.gd")
const Cosmetics = preload("res://src/progression/cosmetics.gd")
const Gilded = preload("res://src/adventure/gilded.gd")
const GildedBook = preload("res://src/progression/gilded_book.gd")
const CardShine = preload("res://src/ui/card_shine.gd")

const CHAMP = "base:champ_veyra"
const ADV = "base:adv_frostmere"

func _run(seed_value = 5, on = true):
	var run = AdventureRun.new(db)
	run.start(ADV, CHAMP, seed_value)
	run.set_gilded(on)
	run.state["node"] = run.adventure()["nodes"][0]["id"]   # a real stop, so finishing a reward works
	return run

func _first(pred) -> String:
	for id in db.content_card_ids():
		var c = db.cards[id]
		if not c.get("token", false) and pred.call(c):
			return id
	return ""

func _plain_unit() -> String:
	return _first(func(c): return c.get("type", "") == "unit" and not c.get("champion", false) and int(c.get("cost", 0)) >= 2)

func _plain_spell() -> String:
	return _first(func(c): return c.get("type", "") == "spell" and int(c.get("cost", 0)) >= 2)

func test_gilded_items_fit_and_change_the_card():
	var unit = _plain_unit()
	var spell = _plain_spell()
	check(Gilded.item_for(db, unit) == Gilded.ITEM_UNIT, "a unit takes the +1|+1 foil")
	check(Gilded.item_for(db, spell) == Gilded.ITEM_COST, "a spell takes the cost foil")
	var champ = db.champions[CHAMP]["card"]
	check(Gilded.item_for(db, champ) == "", "champions are never Gilded")
	var zero = _first(func(c): return c.get("type", "") == "spell" and int(c.get("cost", 0)) == 0)
	if zero != "":
		check(Gilded.item_for(db, zero) == "", "a 0-cost spell has nothing to save, so it is never Gilded")
	var gu = db.with_item(unit, Gilded.ITEM_UNIT)
	check(int(db.cards[gu]["power"]) == int(db.cards[unit]["power"]) + 1 and int(db.cards[gu]["health"]) == int(db.cards[unit]["health"]) + 1, "a Gilded unit has +1|+1")
	var gs = db.with_item(spell, Gilded.ITEM_COST)
	check(int(db.cards[gs]["cost"]) == int(db.cards[spell]["cost"]) - 1, "a Gilded spell costs 1 less")
	check(Gilded.is_gilded(gu) and Gilded.is_gilded(gs) and not Gilded.is_gilded(unit), "Gilded copies are told apart by their foil")
	check(Gilded.item_for(db, gu) == "", "a Gilded copy is never gilded twice")
	check(db.free_item(Gilded.ITEM_UNIT) and db.counted_items(gu).is_empty(), "the foil takes none of a card's item places")
	var run = _run()
	check(not run.item_offered(Gilded.ITEM_UNIT) and not run.item_offered(Gilded.ITEM_COST), "the foil is never offered as an item")
	completed = true

func test_offers_gild_about_one_in_forty_only_when_on():
	var seen = 0
	var gilded = 0
	var off_gilded = 0
	for seed_value in range(1, 121):
		var run = _run(seed_value)
		run._grant({"choose": "card", "count": 4})
		var offer = run.state["offer"]
		check(typeof(offer.get("gilded")) == TYPE_DICTIONARY, "a card offer says which cards come Gilded")
		for id in offer["options"]:
			if Gilded.item_for(db, id) != "":
				seen += 1
		gilded += offer["gilded"].size()
		for id in offer["gilded"]:
			check(offer["options"].has(id) and Gilded.item_for(db, id) == offer["gilded"][id], "a Gilded offer names its card's foil")
		var plain = _run(seed_value, false)
		plain._grant({"choose": "card", "count": 4})
		off_gilded += plain.state["offer"].get("gilded", {}).size()
	check(off_gilded == 0, "with the setting off nothing is Gilded")
	check(seen > 200, "the offers held cards that can be Gilded (%d)" % seen)
	# 1 in 40 of ~400 cards: about 10; anything from 2 to 30 is the roll, not a bug
	check(gilded >= 2 and gilded <= 30, "about one card in forty comes Gilded (%d of %d)" % [gilded, seen])
	completed = true

func test_taking_a_gilded_card_gilds_one_copy_that_never_spreads():
	var run = null
	var pick = -1
	for seed_value in range(1, 400):
		run = _run(seed_value)
		run._grant({"choose": "card", "count": 4})
		var offer = run.state["offer"]
		for i in range(offer["options"].size()):
			if offer["gilded"].has(offer["options"][i]):
				pick = i
				break
		if pick >= 0:
			break
	check(pick >= 0, "some seed offers a Gilded card")
	if pick < 0:
		completed = true
		return
	var id = run.state["offer"]["options"][pick]
	var before = run.state["deck"].size()
	check(run.choose_reward(pick), "the Gilded card can be picked")
	var added = run.state["deck"].slice(before)
	check(added.size() == run.card_copies(id), "every copy joins")
	check(added.filter(func(d): return Gilded.is_gilded(d)).size() == 1, "exactly one copy is Gilded: %s" % str(added))
	# another copy joining later does not take the foil
	run._add_card(id)
	check(not Gilded.is_gilded(run.state["deck"][-1]), "a later copy of the card comes plain")
	check(not run.deck_items(id).has(Gilded.ITEM_UNIT) and not run.deck_items(id).has(Gilded.ITEM_COST), "the foil is not an item the copies share")
	completed = true

func test_shop_wares_can_come_gilded():
	var found = false
	for seed_value in range(1, 400):
		var run = _run(seed_value)
		var shop = run._make_shop({"cards": 4, "powers": 0, "items": 0, "upgrades": 0})
		for i in range(shop["items"].size()):
			var w = shop["items"][i]
			if w["kind"] != "card" or str(w.get("gilded", "")) == "":
				continue
			found = true
			check(Gilded.item_for(db, w["id"]) == w["gilded"], "the ware names its card's foil")
			run.state["status"] = "shop"
			run.state["offer"] = shop
			run.state["gold"] = 999
			var before = run.state["deck"].size()
			check(run.buy(i), "a Gilded ware can be bought")
			var added = run.state["deck"].slice(before)
			check(added.filter(func(d): return Gilded.is_gilded(d)).size() == 1, "one bought copy is Gilded")
			break
		if found:
			break
	check(found, "some shop sells a Gilded card")
	completed = true

func test_golden_foe_flees_after_its_round():
	var g = Combat.new(db, 7)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	g.setup({"player": {"cards": filler}, "enemy": {"cards": filler}, "flee_round": 2})
	g.apply({"type": "mulligan", "player": 0, "indices": []})
	g.apply({"type": "mulligan", "player": 1, "indices": []})
	for r in range(2):
		check(g.phase != "over", "the golden foe stays through round %d" % (r + 1))
		var guard = 0
		while g.phase != "over" and int(g.round_num) == r + 1 and guard < 20:
			guard += 1
			g.apply({"type": "pass", "player": g.priority})
	check(g.phase == "over" and g.winner == 0 and g.fled, "at the end of its round it flees: the battle ends as yours, marked fled")
	check(Combat.CLONE_FIELDS.has("flee_round") and Combat.CLONE_FIELDS.has("fled"), "look-ahead copies keep the rule")
	var plain = make_game()
	check(plain.flee_round == 0 and not plain.fled, "other battles never flee")
	completed = true

func _golden_run() -> Variant:
	for seed_value in range(1, 600):
		var run = _run(seed_value)
		for n in run.adventure()["nodes"]:
			if Gilded.is_golden(run, n):
				run.state["node"] = n["id"]
				return run
	return null

func test_golden_stops_set_up_and_pay():
	var run = _golden_run()
	check(run != null, "some seed has a golden foe")
	if run == null:
		completed = true
		return
	var n = run.current_node()
	check(str(n["type"]) == "encounter", "golden foes wait only at normal battles")
	check(not Gilded.is_golden(_run(int(run.state["seed"]), false), n), "with the setting off no stop is golden")
	run.state["status"] = "combat"
	run.state["combat"] = {"seed": 1}
	var cfg = run.encounter_config()
	check(int(cfg.get("flee_round", 0)) == Gilded.FLEE_ROUND and cfg.get("golden", false), "the battle flees after Round %d" % Gilded.FLEE_ROUND)
	check(run.finish_combat(0, int(run.state["nexus"])), "the win counts")
	check(int(run.state.get("golden_won", 0)) == 1, "a golden foe beaten before it fled is noted for the pay")
	# one that got away pays nothing extra
	var run2 = _golden_run()
	run2.state["status"] = "combat"
	run2.state["combat"] = {"seed": 1, "fled": true}
	check(run2.finish_combat(0, int(run2.state["nexus"])), "a fled golden foe still counts as won")
	check(int(run2.state.get("golden_won", 0)) == 0 and int(run2.state["stats"].get("golden_fled", 0)) == 1, "but pays no golden reward")
	completed = true

func test_book_pages_and_run_pay():
	var profile = SaveSystem.new().new_profile("g")
	var pr = Progression.new(db, profile)
	var units = []
	for id in db.content_card_ids():
		var c = db.cards[id]
		if c.get("type", "") == "unit" and not c.get("champion", false) and not c.get("token", false) and GildedBook.region_of(db, id) != GildedBook.NEUTRAL:
			if GildedBook.region_of(db, id) == GildedBook.region_of(db, units[0] if not units.is_empty() else id):
				units.append(id)
		if units.size() >= GildedBook.PAGE_SIZE + 1:
			break
	check(units.size() == GildedBook.PAGE_SIZE + 1, "enough units of one region")
	var deck = units.map(func(u): return db.with_item(u, Gilded.ITEM_UNIT)) + [units[0]]
	var run = _run()
	run.state["deck"] = deck
	run.state["status"] = "lost"
	run.state["golden_won"] = 1
	# what the same run pays by itself (a fresh profile, no Gilded copies, no golden foe)
	var plain = run.state.duplicate(true)
	plain["deck"] = [units[0]]
	plain.erase("golden_won")
	var plain_pr = Progression.new(db, SaveSystem.new().new_profile("p"))
	var plain_before = plain_pr.currency("gemstones")
	plain_pr.apply_run(plain)
	var own_gems = plain_pr.currency("gemstones") - plain_before
	var gems_before = pr.currency("gemstones")
	var treats_before = pr.currency("pet_treats")
	var result = pr.apply_run(run.state)
	check(GildedBook.count(profile) == units.size(), "every Gilded copy joins the book once, win or lose")
	check(GildedBook.pages_done(profile) == 1, "a full page of %d" % GildedBook.PAGE_SIZE)
	check(pr.currency("gemstones") - gems_before == own_gems + GildedBook.PAGE_GEMS + Gilded.GOLDEN_GEMS, "the page and the golden foe pay gemstones on top of the run's own (%d, run %d)" % [pr.currency("gemstones") - gems_before, own_gems])
	check(pr.currency("pet_treats") - treats_before >= Gilded.GOLDEN_TREATS, "the golden foe pays Pet Treats")
	check(typeof(result.get("gilded")) == TYPE_DICTIONARY and result["gilded"]["new"].size() == units.size(), "the result lists the new cards")
	check(Gilded.result_text(db, result["gilded"]).contains("page"), "and the end page says so")
	# the same cards again add nothing and pay no page twice
	var again = pr.apply_run(run.state.duplicate(true))
	check(GildedBook.count(profile) == units.size() and int(again.get("gilded", {}).get("gems", 0)) == 0, "a card is kept once and a page pays once")
	var cos = Cosmetics.new(profile)
	check(cos.is_owned("back_gilded_leaf") and not cos.is_owned("back_gilded_star"), "one filled page unlocks the first gold card back")
	check(Cosmetics.check(Cosmetics.load_list()).is_empty(), "the cosmetics list is still valid")
	completed = true

func test_card_look_and_page():
	var ui = make_ui(3)
	var unit = _plain_unit()
	var gu = ui.db.with_item(unit, Gilded.ITEM_UNIT)
	var info = ui._card_info(gu)
	check(info.get("gilded", false), "a Gilded copy's card info says so")
	check(not info.get("items", []).any(func(it): return Gilded.ITEMS.has(str(it["id"]))), "and the foil is not shown as an item icon")
	check(not ui._card_info(unit).get("gilded", false), "a plain copy is not gold")
	check(CardShine.style_for(info).get("tint") == CardShine.GILDED_TINT, "the shine layer sweeps it in gold")
	ui.gilded_live = true
	check(ui.gilded_on(), "the setting is on by default")
	GildedBook.book(ui.profile)["order"] = [unit]
	GildedBook.book(ui.profile)["cards"] = {unit: GildedBook.region_of(db, unit)}
	var line = load("res://src/ui/centre_line.gd").new().setup(2, false)
	check(line.round_text() == "ROUND 2", "a plain battle counts its rounds")
	line.last_round = Gilded.FLEE_ROUND
	check(line.round_text() == "ROUND 2 OF 3", "a golden foe's battle says which round is its last")
	line.free()
	ui.menus.show_gilded()
	check(ui.screen == "gilded", "Collection > Gilded opens")
	check(ui.screen_root.find_child("GildedCard_" + unit.validate_node_name(), true, false) != null, "the book shows the kept card")
	completed = true
