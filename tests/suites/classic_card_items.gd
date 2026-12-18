extends "res://tests/suite.gd"
# C. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.ard items
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const ADV = "base:adv_ashen_road"
const Progression = preload("res://src/progression/progression.gd")
const Validator = preload("res://src/content/validator.gd")
const Describe = preload("res://src/content/describe.gd")

func test_items_make_derived_cards():
	var id = db.with_item("base:recruit", "base:item_whetstone")
	check(id == "base:recruit@base:item_whetstone", "derived id: " + id)
	check(db.cards[id]["power"] == db.cards["base:recruit"]["power"] + 2, "Whetstone adds +2|+0")
	check(db.cards["base:recruit"].get("items", []).is_empty(), "the base card is unchanged")
	var two = db.with_item(id, "base:item_padded_vest")
	check(db.cards[two]["health"] == db.cards["base:recruit"]["health"] + 3 and db.cards[two]["items"].size() == 2, "two items stack")
	check(db.why_no_item(two, "base:item_whetstone") != "", "the same item cannot go on twice")
	var three = db.with_item(two, "base:item_swift_greaves")
	check(db.cards[three]["keywords"].has("quick_attack"), "keyword item")
	check(db.why_no_item(three, "base:item_blood_thorn").contains("at most"), "at most 3 items per card")
	check(db.with_item("base:veyra", "base:item_lean_build") == "", "follower-only item refused on a champion")
	check(db.with_item("base:recruit", "base:item_champions_crest") == "", "champion-only item refused on a follower")
	check(db.with_item("base:bolt", "base:item_whetstone") == "", "unit item refused on a spell")
	var echo = db.with_item("base:bolt", "base:item_echo_rune")
	check(db.cards[echo]["effects"].size() == db.cards["base:bolt"]["effects"].size() * 2, "Echo Rune doubles the spell's effects")
	var quick = db.with_item("base:pyre", "base:item_quick_gears")
	check(db.cards[quick]["countdown"] == max(1, db.cards["base:pyre"]["countdown"] - 1), "Quickened Gears shortens the countdown")
	var cheap = db.with_item("base:bolt", "base:item_thrift_rune")
	check(db.cards[cheap]["cost"] == db.cards["base:bolt"]["cost"] - 1, "Thrift Rune lowers the cost")
	check(db.materialize("base:recruit@base:nothing") == false and not db.cards.has("base:recruit@base:nothing"), "unknown items are refused")
	check(db.content_card_ids().all(func(x): return not x.contains("@")), "pickers list content cards only")
	completed = true

func test_items_in_battle_and_through_level_up():
	var crest = db.with_item("base:veyra", "base:item_champions_crest")
	check(db.cards[crest]["level_up"]["into"] == db.cards["base:veyra"]["level_up"]["into"] + "@base:item_champions_crest", "the levelled form keeps the item")
	var g = make_game()
	var v = runner.put(g, 0, crest)
	check(g.has_kw(v, "tough") and g.power_of(v) == db.cards["base:veyra"]["power"] + 2, "item stats and keyword in battle")
	var rule = db.cards[crest]["level_up"]
	# exactly the first condition (Veyra has a second level-up further on, tests/suites/level3_forms.gd)
	g.players[0]["counters"][rule["counter"]] = rule["at_least"]
	g._settle()
	check(db.base_of(v["card"]) == db.cards["base:veyra"]["level_up"]["into"], "levels up: " + v["card"])
	check(v["card"].ends_with("@base:item_champions_crest") and g.has_kw(v, "tough"), "the item stays on after levelling")
	# Echo Rune: Cinder Bolt hits twice.
	var e = runner.put(g, 1, "base:troll")
	runner.give(g, db.with_item("base:bolt", "base:item_echo_rune"))
	g.priority = 0
	runner.play_on(g, e["uid"])
	g.apply({"type": "pass", "player": 1})
	check(g.find_unit(e["uid"]) == null, "a doubled 3-damage spell kills a 5-health unit")
	# Enemy items from the battle setup.
	var g2 = Combat.new(db, 3)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	g2.setup({"player": {"cards": filler}, "enemy": {"cards": filler, "items": [{"card": "base:recruit", "item": "base:item_whetstone"}]}})
	check(g2.players[1]["deck"].all(func(x): return x == "base:recruit@base:item_whetstone"), "enemy deck items go on every copy")
	check(g2.players[1]["hand"].all(func(x): return x.ends_with("@base:item_whetstone")), "and are drawn")
	completed = true

func test_items_in_adventures():
	var run = runner.new_run(5, "base:starter_veyra", true)
	run.state["status"] = "map"
	run._grant({"choose": "item", "count": 3})
	check(run.state["status"] == "reward" and run.state["offer"]["kind"] == "item", "item reward offered")
	var opts = run.state["offer"]["options"]
	check(opts.size() == 3, "three item offers")
	var bases = {}
	for o in opts:
		check(db.why_no_item(run.state["deck"][o["index"]], o["item"]) == "", "offer fits its card: " + o["item"])
		bases[db.base_of(o["card"])] = true
	check(bases.size() == 3, "offers go on different cards")
	var pick = opts[0]
	var count = run.state["deck"].size()
	run.state["node"] = "a1"
	check(run.choose_reward(0), "item chosen")
	check(run.state["deck"].size() == count and run.state["deck"][pick["index"]] == pick["card"] + "@" + pick["item"], "the card now holds the item")
	# Save and load: derived ids are rebuilt.
	var saved = JSON.parse_string(JSON.stringify(run.state))
	var fresh = CardDB.new()
	fresh.load_pack("res://content/base")
	var again = AdventureRun.new(fresh, saved)
	check(fresh.cards.has(again.state["deck"][pick["index"]]), "saved run rebuilds item cards")
	# The run's battle deck carries the item.
	run.state["status"] = "combat"
	run.state["node"] = "a1"
	check(run.encounter_config()["player"]["cards"].has(pick["card"] + "@" + pick["item"]), "the battle deck carries the item")
	# Starting items from champion levels and stars go on every copy.
	var r2 = AdventureRun.new(db)
	r2.start(ADV, "base:champ_veyra", 3, {"items": [{"card": "base:veyra", "item": "base:item_champions_crest"}]})
	var champs = r2.state["deck"].filter(func(x): return db.base_of(x) == "base:veyra")
	check(not champs.is_empty() and champs.all(func(x): return x == "base:veyra@base:item_champions_crest"), "starting item on every champion copy")
	check(r2.why_cannot_remove(r2.state["deck"].find(champs[0])) != "" or r2.state["status"] != "shop", "champion with an item is still the champion")
	completed = true

func test_items_shop_and_progression():
	var run = runner.new_run(7)
	run.state["position"] = "c1"
	run.state["completed"] = ["a1", "b1", "c1"]
	run.state["gold"] = 500
	run.enter("d1")
	var items = run.state["offer"]["items"]
	var idx = -1
	for i in range(items.size()):
		if items[i]["kind"] == "item":
			idx = i
	check(idx >= 0, "the shop sells an item")
	var target = items[idx]["card"]
	# Remove a different card first: the item still finds its card.
	var other = run.state["deck"].find(run.state["deck"].filter(func(x): return x != target and db.base_of(x) != run.state["champion"])[0])
	check(run.remove_card(other), "removed another card")
	check(run.buy(idx), "item bought after the deck changed")
	check(run.state["deck"].has(target + "@" + items[idx]["id"]), "item applied to the right card")
	# Champion level 13 gives Champion's Crest.
	var prog = Progression.new(db, runner.fresh_profile())
	prog.add_xp("base:champ_veyra", 999999)
	var b = prog.start_bonuses("base:champ_veyra")
	check(b["items"].any(func(p): return p["item"] == "base:item_champions_crest"), "level reward grants an item")
	completed = true

func test_validator_items():
	var v = Validator.new(db)
	check(v.validate("items", db.items["base:item_whetstone"]).is_empty(), "base item passes")
	var it = db.items["base:item_whetstone"].duplicate(true)
	it["id"] = "custom:x"
	it["applies_to"] = ["unit", "spell"]
	it["abilities"] = [{"trigger": "on_play", "effects": [{"op": "draw", "amount": 1}]}]
	check(v.validate("items", it).any(func(e): return e.contains("abilities")), "abilities refused on spell items")
	it = {"id": "custom:y", "name": "Y", "rarity": "common", "text": "", "applies_to": ["unit"], "countdown": -1, "keywords": ["flying"]}
	var errs = v.validate("items", it)
	check(errs.any(func(e): return e.contains("countdown")) and errs.any(func(e): return e.contains("flying")), "countdown and keyword checked: " + str(errs))
	var adv = db.adventures[ADV].duplicate(true)
	adv["id"] = "custom:adv"
	adv["nodes"][1]["enemy"]["items"] = [{"card": "base:bolt", "item": "base:item_whetstone"}]
	check(v.validate("adventures", adv).any(func(e): return e.contains("cannot go on")), "enemy item must fit its card")
	completed = true

func test_items_in_packs_and_studio():
	var root = "user://test_packs_items"
	runner.rm_tree(root)
	var PM = load("res://src/packs/pack_manager.gd")
	var good = {"id": "delta:item_spark_gem", "name": "Spark Gem", "rarity": "rare", "text": "When summoned, deal 1 to the enemy Nexus.",
		"applies_to": ["unit"], "abilities": [{"trigger": "on_summon", "effects": [{"op": "damage", "target": "enemy_nexus", "amount": 1}]}]}
	var bad = {"id": "delta:item_bad", "name": "Bad", "rarity": "rare", "text": "", "applies_to": ["unit"], "countdown": -1}
	runner.make_pack(root, "delta", [], ["base"], null, {"items": [good, bad]})
	var r = runner.fresh_db(PM.new(root))
	var d = r[0]
	check(d.items.has("delta:item_spark_gem"), "pack items load")
	check(not d.items.has("delta:item_bad") and r[1].any(func(p): return p.contains("countdown")), "invalid pack items are refused")
	check(d.with_item("base:recruit", "delta:item_spark_gem") != "", "pack items go on base cards")
	# Studio: make a spell item that doubles the spell and adds an effect.
	var ui = runner.make_studio_ui("items")
	ui.show_studio()
	var s = ui.studio
	s.select_kind("items")
	s.on_new()
	s.working["applies_to"] = ["spell"]
	s.working.erase("power")
	s.commit()
	s.working["cast_again"] = true
	s.working["effects"] = [{"op": "draw", "amount": 1}]
	s.working["text"] = Describe.entry_text(s.model.db, s.working)
	s.commit()
	var e = s.model.get_entry("items", s.selected)
	check(s.model.validate_entry("items", e).is_empty(), "studio spell item is valid: " + str(s.model.validate_entry("items", e)))
	check(e["text"].contains("twice") and e["text"].contains("Draw"), "generated item text: " + e["text"])
	s.working["applies_to"] = ["unit", "spell"]
	s.commit()
	check(not s.working.has("effects") and not s.working.has("cast_again"), "spell-only fields are dropped when the item also fits units")
	completed = true
