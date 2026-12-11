extends "res://tests/suite.gd"
# Two-half signature relics (uniqueness report direction 6, tools/relic_halves.py): a signature relic's card half
# (item field half_of) rides on every copy of its champion's card for the run.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const ADV = "base:adv_ashen_road"

func test_every_base_signature_relic_has_a_card_half():
	var missing = []
	for cid in db.champions:
		if not str(cid).begins_with("base:"):
			continue
		var sig = str(db.champions[cid].get("signature_relic", ""))
		var half = db.relic_half(sig)
		if half == "" or str(db.items[half].get("champion", "")) != cid:
			missing.append(cid)
	check(missing.is_empty(), "every base champion's signature relic has its own card half (missing %s)" % [missing])
	check(db.relic_half("base:relic_ferrymans_coin+4") == db.relic_half("base:relic_ferrymans_coin"), "a levelled relic keeps its half")
	completed = true

func test_card_half_rides_on_the_champion_card():
	var run = AdventureRun.new(db)
	var sig = str(db.champions["base:champ_gorm"]["signature_relic"])
	run.start(ADV, "base:champ_gorm", 5, {}, [sig])
	var on = 0
	for id in run.state["deck"]:
		if db.base_of(id) == "base:gorm":
			on += 1 if str(id).contains("base:half_gorm") else 0
			check(str(id).contains("base:half_gorm"), "every Gorm copy carries the card half (%s)" % id)
	check(on > 0, "Gorm is in the deck")
	check(not run.item_offered("base:half_gorm"), "a card half is never offered at random")
	var plain = AdventureRun.new(db)
	plain.start(ADV, "base:champ_gorm", 5)
	for id in plain.state["deck"]:
		check(not str(id).contains("base:half_gorm"), "no half without the relic")
	# In battle: Gorm with the half summons two Morsels when summoned.
	var g = make_game()
	var gorm = db.with_item("base:gorm", "base:half_gorm")
	check(gorm != "", "the half fits Gorm")
	g.players[0]["hand"].append(gorm)
	g.players[0]["mana"] = 10
	check(g.apply({"type": "play", "player": 0, "index": g.players[0]["hand"].size() - 1}), "Gorm played")
	g._resolve_events()
	var morsels = 0
	for u in g.players[0]["board"]:
		if db.base_of(u["card"]) == "base:morsel":
			morsels += 1
	check(morsels >= 2, "two Morsels came with him (%d)" % morsels)
	completed = true
