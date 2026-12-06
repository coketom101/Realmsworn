extends "res://tests/suite.gd"
# Open card pool (overhaul Phase 2): cards marked "reward_pool" join every adventure's card pool, and a champion's
# own cards ("support_of") join only while that champion is in the run, taking one slot of about half the offers.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const ADV = "base:adv_ashen_road"

func _db():
	var d = CardDB.new()
	d.load_pack("res://content/base")
	var wide = d.cards["base:recruit"].duplicate(true)
	wide["id"] = "base:test_wide_card"
	wide["reward_pool"] = true
	d.cards[wide["id"]] = wide
	var own = d.cards["base:recruit"].duplicate(true)
	own["id"] = "base:test_orla_card"
	own["support_of"] = "base:champ_orla"
	d.cards[own["id"]] = own
	return d

func test_reward_pool_cards_join_every_adventure():
	var d = _db()
	var run = AdventureRun.new(d)
	run.start(ADV, "base:champ_veyra", 3)
	var pool = run._pool("card", "")
	check(pool.has("base:test_wide_card"), "a reward_pool card joins the default card pool")
	check(not pool.has("base:test_orla_card"), "another champion's own card stays out")
	var listed = d.adventures[ADV]["pools"]["cards"]
	var extra = 0
	for id in d.cards:
		var c = d.cards[id]
		if (c.get("reward_pool", false) or c.get("support_of", "") == "base:champ_veyra") and not listed.has(id) \
				and not c.get("token", false) and not c.get("loot", false):
			extra += 1
	for id in d.champions["base:champ_veyra"].get("reward_cards", []):
		var c = d.cards[id]
		if not listed.has(id) and not c.get("reward_pool", false) and c.get("support_of", "") != "base:champ_veyra":
			extra += 1
	check(listed.all(func(x): return pool.has(x)), "the listed pool is kept as it is")
	check(pool.size() == listed.size() + extra, "plus every open card (%d + %d = %d)" % [listed.size(), extra, pool.size()])
	check(not run._pool("card", "cards_custom").has("base:test_wide_card"), "named pools stay as listed")
	run.adventure()["open_card_pool"] = false
	check(not run._pool("card", "").has("base:test_wide_card"), "an adventure can opt out")
	completed = true

func test_champion_cards_follow_their_champion():
	var d = _db()
	var run = AdventureRun.new(d)
	run.start(ADV, "base:champ_orla", 3)
	check(run._pool("card", "").has("base:test_orla_card"), "Orla's own card is in her run's pool")
	var hits = 0
	for i in range(60):
		if not run.champion_cards_in(run._roll_choices("card", 3, "")).is_empty():
			hits += 1
	check(hits >= 18 and hits <= 50, "about half the offers hold one of her own cards (%d of 60)" % hits)
	run.adventure()["champion_card_chance"] = 0
	var none = 0
	for i in range(40):
		if run._roll_choices("card", 3, "").has("base:test_orla_card"):
			none += 1
	check(none <= 6, "with chance 0 her card is only an ordinary pool card (%d of 40)" % none)
	# a support champion brings its own cards into the pool
	var run2 = AdventureRun.new(d)
	run2.start(ADV, "base:champ_veyra", 3)
	check(not run2._pool("card", "").has("base:test_orla_card"), "not in another champion's run")
	run2.state["supports"] = ["base:champ_orla"]
	check(run2._pool("card", "").has("base:test_orla_card"), "in the pool once Orla joins as support")
	completed = true

# A card given an item (or a cost change) in one run becomes a derived card in the shared db; it keeps the base
# card's reward_pool/support_of, but must never join a later run's pool (found 2026-12-06: same-seed runs differed).
func test_derived_cards_stay_out_of_later_runs():
	var d = _db()
	var first = AdventureRun.new(d)
	first.start(ADV, "base:champ_orla", 3)
	var derived = d.with_item("base:test_wide_card", "base:item_whetstone")
	check(derived != "" and d.materialize(derived), "an item makes a derived copy: " + str(derived))
	var cheap = d.with_mods("base:test_orla_card", -1, 0, 0)
	check(d.cards.has(cheap), "a cost change makes a derived copy: " + str(cheap))
	var later = AdventureRun.new(d)
	later.start(ADV, "base:champ_orla", 3)
	var pool = later._pool("card", "")
	check(pool.has("base:test_wide_card") and pool.has("base:test_orla_card"), "the base cards still join")
	check(not pool.has(derived) and not pool.has(cheap), "their derived copies do not")
	completed = true
