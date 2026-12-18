extends "res://tests/suite.gd"
# R. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.elics and items batch 1 (0.30)
const Effects = preload("res://src/engine/effects.gd")
const BATCH1_RELICS = ["rime_pin", "glacier_shard", "winters_hold", "scar_salve", "bramble_clasp", "martyrs_brand", "chalk_circle",
	"inkwell_of_sparks", "crown_of_echoes", "leather_strap", "bellows", "starforged_anvil", "masons_level", "cracked_sundial",
	"ashen_hourglass", "rally_whistle", "warren_lantern", "drowned_bell", "grave_lily", "mourning_veil", "emberheart_reliquary",
	"motheaten_page", "silent_quill", "unbound_index", "tinkers_pouch", "scrap_sack", "tinderbox", "feather_charm",
	"mist_cloak_clasp", "skyroad_map", "stoneroot_heart"]
const BATCH1_ITEMS = ["spark_rune", "rime_rune", "tidal_rune", "riveted_plate", "masterwork", "mossy_footing", "surveyors_stake",
	"hasty_boots", "blood_bandage", "ink_stain", "scrappers_glove", "duelists_ribbon", "ram_plating", "rallying_banner",
	"cinder_soul", "gale_boots", "spellward_charm", "giants_pulse"]

func test_relic_item_batch1_content():
	check(db.relics.size() >= 62 and db.items.size() >= 36, "relics and items doubled: %d, %d" % [db.relics.size(), db.items.size()])
	var rarities = {}
	var archetypes = {}
	for k in BATCH1_RELICS:
		var r = db.relics.get("base:relic_" + k, {})
		check(not r.is_empty() and not r.has("champion") and r.get("archetype", "") != "", "universal relic with an archetype: " + k)
		rarities[r.get("rarity", "")] = int(rarities.get(r.get("rarity", ""), 0)) + 1
		archetypes[r.get("archetype", "")] = true
	check(rarities == {"common": 10, "rare": 10, "epic": 8, "legendary": 3}, "relic rarity spread: " + str(rarities))
	check(archetypes.size() == 11, "ten archetypes plus universal: " + str(archetypes.keys()))
	var slots = {"unit": "base:recruit", "champion": "base:veyra", "spell": "base:bolt", "equipment": "base:iron_edge", "landmark": "base:pyre"}
	var item_rarities = {}
	for k in BATCH1_ITEMS:
		var id = "base:item_" + k
		var it = db.items.get(id, {})
		check(not it.is_empty() and it.get("archetype", "") != "", "item with an archetype: " + k)
		item_rarities[it.get("rarity", "")] = int(item_rarities.get(it.get("rarity", ""), 0)) + 1
		for slot in it.get("applies_to", []):
			check(db.with_item(slots[slot], id) != "", "%s goes on a %s" % [k, slot])
	check(item_rarities.size() == 4, "items in all four rarities: " + str(item_rarities))
	for a in db.adventures.values():
		check(a["pools"]["relics"].has("base:relic_stoneroot_heart") and a["pools"]["relics"].has("base:relic_rime_pin"), "new relics offered in " + a["id"])
	completed = true

func test_relic_batch1_in_battle():
	# Rime Pin (rewritten in the overhaul, tools/relics_batch2.py): enemies you Frostbite also take 1 damage.
	var g = make_game(["base:relic_rime_pin"])
	var t = runner.put(g, 1, "base:troll")
	var hp = g.health_of(t)
	Effects.run_list(g, [{"op": "frostbite", "target": "event_unit"}], {"player": 0, "source": -1, "event_unit": t["uid"]})
	Effects.run_list(g, [{"op": "frostbite", "target": "event_unit"}], {"player": 0, "source": -1, "event_unit": t["uid"]})
	g._settle()
	check(g.health_of(t) == hp - 2, "Rime Pin deals 1 on every Frostbite: %d" % g.health_of(t))
	# Bramble Clasp: allies surviving damage hit the enemy Nexus, twice per round.
	g = make_game(["base:relic_bramble_clasp"])
	var a = runner.put(g, 0, "base:troll")
	var nx = g.players[1]["nexus"]
	for i in range(3):
		g.damage_unit(a, 1, true)
		g._settle()
	check(g.players[1]["nexus"] == nx - 6, "Bramble Clasp: all 3 counted: %d" % (nx - g.players[1]["nexus"]))
	# Crown of Echoes: the first spell each round is cast again (a 3-damage bolt kills a 5-health unit).
	g = make_game(["base:relic_crown_of_echoes"])
	var e = runner.put(g, 1, "base:troll")
	runner.give(g, "base:bolt")
	g.priority = 0
	runner.play_on(g, e["uid"])
	g.apply({"type": "pass", "player": 1})
	check(g.find_unit(e["uid"]) == null, "Crown of Echoes copied the bolt")
	# Drowned Bell and Warren Lantern at Round Start.
	g = make_game(["base:relic_drowned_bell", "base:relic_warren_lantern"])
	for i in range(3):
		runner.put(g, 0, "base:recruit")
	runner.end_round(g)
	var board = g.players[0]["board"]
	check(board.size() == 4 and board.any(func(u): return db.base_of(u["card"]) == "base:wisp"), "Drowned Bell summoned a Wisp")
	check(g.power_of(board[0]) == db.cards["base:recruit"]["power"] + 2, "Warren Lantern: 4 allies get +2|+0")
	# Tinderbox (uniqueness pass, 2026-12-07): each discard deals 1 to all enemies.
	g = make_game(["base:relic_tinderbox"])
	var tinder_foe = runner.put(g, 1, "base:troll")
	var tinder_hp = g.health_of(tinder_foe)
	g.players[0]["hand"] = ["base:recruit", "base:recruit", "base:recruit"]
	g.discard(0, 3)
	g._settle()
	check(g.find_unit(tinder_foe["uid"]) == null or g.health_of(tinder_foe) == tinder_hp - 3, "Tinderbox dealt 1 to all enemies for each of 3 discards: %d" % (tinder_hp - g.health_of(tinder_foe)))
	# Skyroad Map only counts Elusive allies.
	g = make_game(["base:relic_skyroad_map"])
	var plain = runner.put(g, 0, "base:recruit")
	nx = g.players[1]["nexus"]
	g._broadcast(0, "ally_strikes_nexus", {"event_unit": plain["uid"]})
	g._settle()
	check(g.players[1]["nexus"] == nx, "no bonus for a non-Elusive ally")
	plain["keywords"].append("elusive")
	g._broadcast(0, "ally_strikes_nexus", {"event_unit": plain["uid"]})
	g._settle()
	check(g.players[1]["nexus"] == nx - 3, "Skyroad Map: 3 more for an Elusive ally")
	completed = true

func test_relic_batch1_deck_burn_and_revive():
	var plain = make_game()
	var g = make_game(["base:relic_motheaten_page"])
	check(g.players[1]["deck"].size() == plain.players[1]["deck"].size() - 2, "Moth-eaten Page milled 2 at Game Start")
	# Unbound Index only bites when the enemy deck is low.
	g = make_game(["base:relic_unbound_index"])
	runner.end_round(g)
	var full = g.players[1]["deck"].size()
	plain = make_game()
	runner.end_round(plain)
	check(full == plain.players[1]["deck"].size(), "Unbound Index waits while the deck is big")
	g = make_game(["base:relic_unbound_index"])
	g.players[1]["deck"] = g.players[1]["deck"].slice(0, 8)
	runner.end_round(g)
	check(g.players[1]["deck"].size() == 8 - 2 - 1, "Unbound Index milled 2, then the enemy drew 1: %d" % g.players[1]["deck"].size())
	# Emberheart Reliquary: from round 5, revive the 2 most recent dead allies, once per battle.
	g = make_game(["base:relic_emberheart_reliquary"])
	for i in range(2):
		var u = runner.put(g, 0, "base:recruit")
		g.damage_unit(u, 5, true)
		g._settle()
	check(g.players[0]["board"].is_empty(), "both allies died")
	# no round gate since the overhaul: the next Round Start brings them back
	runner.end_round(g)
	check(g.round_num == 2 and g.players[0]["board"].size() == 2, "revived 2 in round 2: %d" % g.players[0]["board"].size())
	for u in g.players[0]["board"].duplicate():
		g.damage_unit(u, 5, true)
	g._settle()
	runner.end_round(g)
	check(g.players[0]["board"].is_empty(), "only once per battle")
	completed = true

func test_item_batch1_in_battle():
	var g = make_game()
	var big = runner.put(g, 0, db.with_item("base:recruit", "base:item_giants_pulse"))
	check(g.power_of(big) == 5 and g.health_of(big) == 4 and g.has_kw(big, "regeneration"), "Giant's Pulse: +3|+3 and Regeneration")
	# Ink Stain mills the enemy when summoned.
	var deck = g.players[1]["deck"].size()
	runner.give(g, db.with_item("base:recruit", "base:item_ink_stain"))
	g.priority = 0
	runner.play_on(g)
	g._settle()
	check(g.players[1]["deck"].size() == deck - 1, "Ink Stain milled 1")
	# Rallying Banner: the champion grants the other allies +1|+1.
	g = make_game()
	var r = runner.put(g, 0, "base:recruit")
	runner.give(g, db.with_item("base:veyra", "base:item_rallying_banner"))
	g.priority = 0
	runner.play_on(g)
	g._settle()
	check(g.power_of(r) == 4 and g.health_of(r) == 3, "Rallying Banner buffed the other ally")
	# Spark Rune: the spell also hits the enemy Nexus.
	g = make_game()
	var e = runner.put(g, 1, "base:troll")
	var nx = g.players[1]["nexus"]
	runner.give(g, db.with_item("base:bolt", "base:item_spark_rune"))
	g.priority = 0
	runner.play_on(g, e["uid"])
	g.apply({"type": "pass", "player": 1})
	check(g.players[1]["nexus"] == nx - 2 and g.health_of(e) == 2, "Spark Rune: bolt plus 2 to the Nexus")
	# Scrapper's Glove: discard the cheapest card to draw 2.
	g = make_game()
	g.players[0]["hand"] = [db.with_item("base:troll", "base:item_scrappers_glove"), "base:recruit", "base:bolt"]
	g.players[0]["mana"] = 10
	g.priority = 0
	g.apply({"type": "play", "player": 0, "index": 0})
	g._settle()
	var hand = g.players[0]["hand"]
	# the deck is all Recruits, so: Recruit discarded (the cheapest), Bolt kept, 2 Recruits drawn
	check(hand.size() == 3 and hand.count("base:recruit") == 2 and hand.has("base:bolt") and int(g.players[0]["counters"].get("cards_discarded", 0)) == 1,
		"Scrapper's Glove: discarded Recruit, drew 2: " + str(hand))
	completed = true

# Content can be split into <kind>/*.json fragment files next to <kind>.json (fewer merge conflicts).
func test_content_fragments_load():
	var dir = "user://test_fragments"
	DirAccess.make_dir_recursive_absolute(dir + "/cards")
	var unit = func(id): return {"id": id, "name": id, "type": "unit", "cost": 1, "power": 1, "health": 1, "keywords": [], "abilities": []}
	var write = func(path, data):
		var f = FileAccess.open(path, FileAccess.WRITE)
		f.store_string(JSON.stringify(data))
		f.close()
	write.call(dir + "/cards.json", {"schema_version": 1, "cards": [unit.call("t:a")]})
	write.call(dir + "/cards/b_more.json", {"schema_version": 1, "cards": [unit.call("t:c")]})
	write.call(dir + "/cards/a_extra.json", {"schema_version": 1, "cards": [unit.call("t:b")]})
	check(CardDB.content_files(dir, "cards") == [dir + "/cards.json", dir + "/cards/a_extra.json", dir + "/cards/b_more.json"], "main file first, then fragments by name")
	var d = CardDB.new()
	check(d.load_pack(dir), "fragments load: " + str(d.errors))
	check(d.cards.has("t:a") and d.cards.has("t:b") and d.cards.has("t:c"), "cards from every file")
	write.call(dir + "/cards/c_dupe.json", {"schema_version": 1, "cards": [unit.call("t:a")]})
	var d2 = CardDB.new()
	check(not d2.load_pack(dir) and "Duplicate id: t:a" in d2.errors, "a fragment cannot reuse an id")
	for n in DirAccess.get_files_at(dir + "/cards"):
		DirAccess.remove_absolute(dir + "/cards/" + n)
	DirAccess.remove_absolute(dir + "/cards")
	DirAccess.remove_absolute(dir + "/cards.json")
	completed = true
