extends "res://tests/suite.gd"
# Bonus stars that change how a champion plays (Thomas, 2026-12-06; tools/bonus_stars_pass.py,
# src/progression/star_effects.gd): items on a key starting card, run perks, items on gained cards of a synergy
# bucket, a bucket power and items on support champions.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const Progression = preload("res://src/progression/progression.gd")
const SaveSystem = preload("res://src/save/save_system.gd")
const StarEffects = preload("res://src/progression/star_effects.gd")
const Synergies = preload("res://src/content/synergies.gd")
const ADV = "base:adv_ashen_road"
const BONUS = ["b_blessing", "b_bounty", "b_discovery", "b_wonder", "b_legends"]

func _fitting_card(bucket, type):
	var ids = db.cards.keys()
	ids.sort()
	for id in ids:
		var c = db.cards[id]
		if c.get("collectible", true) and not c.get("champion", false) and c.get("type", "") == type and Synergies.fits(db, id, [bucket]) \
				and not id.contains("@"):
			return id
	return ""

func test_every_constellation_has_new_bonus_stars():
	var old_only = []
	var kinds = {}
	for cid in db.constellations:
		var nodes = {}
		for n in db.constellations[cid]["nodes"]:
			nodes[n["id"]] = n
		for b in BONUS:
			if not nodes.has(b):
				old_only.append("%s missing %s" % [cid, b])
				continue
			var e = nodes[b].get("effect", {})
			if e.has("max_nexus") or e.has("start_gold") or e.has("heal_bonus"):
				old_only.append("%s %s still gives plain Nexus/gold/healing" % [cid, b])
			kinds[b] = kinds.get(b, 0) + 1
		check(nodes.get("b_wonder", {}).get("effect", {}).get("powers", []).all(func(p): return db.powers.get(p, {}).get("kind", "") == "bonus_star"),
			cid + ": the Wonder Star gives a bucket power")
	check(old_only.is_empty(), "every bonus star is redesigned: " + str(old_only.slice(0, 5)))
	completed = true

func test_bonus_star_content_is_never_offered_at_random():
	var run = AdventureRun.new(db)
	run.start(ADV, "base:champ_veyra", 3)
	for id in run._pool("item", ""):
		check(db.items[id].get("archetype", "") != "bonus_star", "star item %s stays out of item rewards" % id)
	for id in db.powers:
		if db.powers[id].get("kind", "") == "bonus_star":
			check(not db.powers[id].get("universal", false) and run.power_weight(id, {"legendary": 1}) == 0, id + " is never offered")
	completed = true

func test_star_text_describes_every_part():
	var e = {"rerolls": 1, "perks": {"card_options": 1, "shop_discount": 25},
		"acquire_items": [{"bucket": "base:syn_empower", "item": "base:bonus_item_empower_unit"}],
		"support_items": ["base:bonus_legend_aggro"], "items": [{"card": "base:recruit", "item": "base:item_whetstone"}]}
	var lines = StarEffects.describe(db, e)
	var text = "\n".join(PackedStringArray(lines))
	check(text.contains("+1 reroll") and text.contains("Card rewards offer 1 more") and text.contains("25% lower"), "perks: " + text)
	check(text.contains("Empower units you gain") and text.contains("Growing Star"), "gained cards: " + text)
	check(text.contains("Support champions that join you gain Vanguard Star"), "support items: " + text)
	check(text.contains("start with Whetstone"), "starting items: " + text)
	check(StarEffects.picture_source(e)[0] == ["items", "base:item_whetstone"], "the picture comes from the first item")
	completed = true

func test_bonuses_add_up_and_reach_the_run():
	var b = Progression.combine_bonuses([{"perks": {"card_options": 1}, "acquire_items": [{"bucket": "base:syn_swarm", "item": "base:bonus_item_swarm_unit"}]},
		{"perks": {"card_options": 1, "shop_discount": 25}, "support_items": ["base:bonus_legend_ramp"]}])
	check(b["perks"] == {"card_options": 2, "shop_discount": 25}, "perks add up: " + str(b["perks"]))
	check(b["acquire_items"].size() == 1 and b["support_items"] == ["base:bonus_legend_ramp"], "item lists merge")
	var run = AdventureRun.new(db)
	run.start(ADV, "base:champ_veyra", 3, b)
	check(run.perk("card_options") == 2 and run.perk("shop_discount") == 25, "perks are in the run")
	var back = AdventureRun.new(db, JSON.parse_string(JSON.stringify(run.state)))
	check(back.perk("card_options") == 2 and back.state["support_items"] == ["base:bonus_legend_ramp"], "and survive save and load")
	completed = true

func test_gained_cards_of_the_bucket_arrive_with_items():
	var bucket = "base:syn_empower"
	var unit = _fitting_card(bucket, "unit")
	var spell = _fitting_card(bucket, "spell")
	check(unit != "" and spell != "", "the bucket has a unit and a spell")
	var run = AdventureRun.new(db)
	run.start(ADV, "base:champ_veyra", 3, Progression.combine_bonuses([{"acquire_items": [
		{"bucket": bucket, "item": "base:bonus_item_empower_unit"}, {"bucket": bucket, "item": "base:bonus_item_empower_spell"}]}]))
	run._add_card(unit)
	run._add_card(spell)
	var deck = run.state["deck"]
	check(deck.has(unit + "@base:bonus_item_empower_unit"), "the unit gets the unit item: " + str(deck.slice(-2)))
	check(deck.has(spell + "@base:bonus_item_empower_spell"), "the spell gets the spell item")
	var other = ""
	for id in db.cards:
		var c = db.cards[id]
		if c.get("type", "") == "unit" and not c.get("champion", false) and not Synergies.fits(db, id, [bucket]) and c.get("collectible", true):
			other = id
			break
	run._add_card(other)
	check(deck[deck.size() - 1] == other, "a card outside the bucket stays as it is")
	completed = true

func test_support_champions_arrive_with_the_legend_item():
	var run = AdventureRun.new(db)
	run.start(ADV, "base:champ_veyra", 3, Progression.combine_bonuses([{"support_items": ["base:bonus_legend_aggro"]}]))
	var sup = "base:champ_orla"
	run._add_support(sup, 2)
	var card = db.champions[sup]["card"]
	var copies = run.state["deck"].filter(func(id): return db.base_of(id) == card)
	check(copies.size() == 2 and copies.all(func(id): return id.contains("base:bonus_legend_aggro")), "both copies carry it: " + str(copies))
	completed = true

func test_perks_change_offers_and_prices():
	var plain = AdventureRun.new(db)
	plain.start(ADV, "base:champ_veyra", 3)
	var rich = AdventureRun.new(db)
	rich.start(ADV, "base:champ_veyra", 3, Progression.combine_bonuses([{"perks": {"card_options": 1, "power_options": 1, "shop_discount": 25}}]))
	plain._grant({"choose": "card", "count": 3})
	rich._grant({"choose": "card", "count": 3})
	check(rich.state["offer"]["options"].size() == plain.state["offer"]["options"].size() + 1, "one more card to choose from")
	var a = plain._make_shop({"cards": 3, "powers": 0, "items": 0, "upgrades": 0})
	var b = rich._make_shop({"cards": 3, "powers": 0, "items": 0, "upgrades": 0})
	check(b["removal_price"] < a["removal_price"], "shop prices are lower: %d vs %d" % [b["removal_price"], a["removal_price"]])
	completed = true

func test_wonder_powers_work_in_battle():
	var g = make_game(["base:bonus_wonder_bulwark"])
	var u = runner.put(g, 0, "base:recruit")
	g.summon(0, "base:recruit")
	g._resolve_events()
	var units = g.players[0]["board"]
	check(units.size() == 2 and g.has_kw(units[1], "tough"), "an ally summoned with Unbroken Line has Tough")
	var h = make_game(["base:bonus_wonder_empower"])
	var v = runner.put(h, 0, "base:recruit")
	var before = h.power_of(v)
	h.apply({"type": "pass", "player": h.priority})
	h.apply({"type": "pass", "player": h.priority})
	check(h.power_of(v) > before, "Ever Rising grows allies at Round End (%d -> %d)" % [before, h.power_of(v)])
	completed = true

func test_constellation_star_map_shows_new_stars():
	var ui = make_ui(71)
	ui.menus.show_constellation("base:champ_veyra")
	var con = ui.menus.prog().active_constellation("base:champ_veyra")
	var n = ui.menus.prog().const_node(con, "b_discovery")
	var text = ui.menus._star_text(con, n)
	check(text.contains("you gain in adventures arrive with"), "the star text explains it: " + text)
	check(ui.menus.star_picture(ui.menus.prog().const_node(con, "b_wonder")) != null or not ArtFolderHas("powers", "base:bonus_wonder_bulwark"),
		"the Wonder Star shows its power's picture when it has one")
	completed = true

func ArtFolderHas(kind, id):
	return preload("res://src/content/art_folder.gd").find(kind, id) != ""
