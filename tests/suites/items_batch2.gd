extends "res://tests/suite.gd"
# Items batch 2 (overhaul Phase 2, tools/make_items_batch2.py): ~400 new card items in every pack, item offer rules
# (champions, requires, synergy, weight, archetypes never offered) and fit rules (subtypes, fits).
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const Validator = preload("res://src/content/validator.gd")
const FOLDERS = ["res://content/base", "res://content/packs/expansion1", "res://content/packs/beyond",
	"res://content/packs/astra_torment", "res://content/packs/astra_elight", "res://content/packs/astra_rev"]

# The batch-2 item ids, read from the fragment files the script writes.
func batch_ids() -> Array:
	var out = []
	for f in FOLDERS:
		var path = f + "/items/items_batch2.json"
		if not FileAccess.file_exists(path):
			continue
		var data = JSON.parse_string(FileAccess.get_file_as_string(path))
		for it in data["items"]:
			out.append(it["id"])
	return out

func _card(d, id, extra = {}):
	var c = {"id": id, "name": id, "type": "unit", "cost": 2, "power": 2, "health": 3, "keywords": [], "abilities": [], "text": ""}
	c.merge(extra, true)
	d.cards[id] = c
	return id

func test_every_new_item_is_valid_and_fits_some_card():
	var d = runner.bundled_db()
	var ids = batch_ids()
	check(ids.size() >= 140, "batch 2 items loaded: %d" % ids.size())
	var v = Validator.new(d)
	var bad = []
	var homeless = []
	var cards = d.content_card_ids().filter(func(c): return not d.cards[c].get("token", false))
	for id in ids:
		check(d.items.has(id), "loaded: " + id)
		var errs = v.validate("items", d.items[id])
		if not errs.is_empty():
			bad.append("%s %s" % [id, errs])
		if not cards.any(func(c): return d.why_no_item(c, id) == ""):
			homeless.append(id)
		for ch in d.items[id].get("champions", []):
			check(d.champions.has(ch), "%s names a known champion %s" % [id, ch])
	check(bad.is_empty(), "every new item validates: " + str(bad.slice(0, 5)))
	check(homeless.is_empty(), "every new item fits some collectible card: " + str(homeless))
	completed = true

func test_fit_rules_subtypes_and_spell_targets():
	var d = CardDB.new()
	d.load_pack("res://content/base")
	_card(d, "t:knight", {"subtypes": ["knight"]})
	_card(d, "t:plain")
	d.items["t:knight_item"] = {"id": "t:knight_item", "name": "Knight Item", "rarity": "common", "applies_to": ["unit"], "text": "", "subtypes": ["knight"], "power": 1}
	check(d.why_no_item("t:knight", "t:knight_item") == "", "a Knight takes the Knight item")
	check(d.why_no_item("t:plain", "t:knight_item") != "", "a unit with no subtype does not")
	_card(d, "t:zap", {"type": "spell", "speed": "fast", "target": "enemy_unit", "effects": [{"op": "damage", "target": "chosen", "amount": 2}]})
	_card(d, "t:pep", {"type": "spell", "speed": "fast", "target": "ally_unit", "effects": [{"op": "buff", "target": "chosen", "power": 1, "health": 1}]})
	check(d.why_no_item("t:zap", "base:item_siege_sigil") == "", "Siege fits a damage spell that aims at an enemy")
	check(d.why_no_item("t:pep", "base:item_siege_sigil") != "", "and never a buff spell for an ally")
	check(d.why_no_item("t:pep", "base:item_mending_glyph") == "" and d.why_no_item("t:zap", "base:item_mending_glyph") != "", "ally-target items fit ally spells only")
	completed = true

func test_siege_item_aims_a_spell_at_the_nexus():
	var g = make_game()
	_card(db, "t:zap2", {"type": "spell", "speed": "burst", "cost": 0, "target": "enemy_unit", "effects": [{"op": "damage", "target": "chosen", "amount": 3}]})
	var id = db.with_item("t:zap2", "base:item_battering_glyph")
	check(id != "", "the spell takes the Battering Glyph")
	runner.put(g, 1, _card(db, "t:dummy", {"health": 9}))
	check(g.target_options(0, db.cards[id]).has(Combat.nexus_id(1)), "Siege offers the enemy Nexus as a target")
	g.players[0]["hand"] = [id]
	var before = g.players[1]["nexus"]
	check(g.apply({"type": "play", "player": 0, "index": 0, "target": Combat.nexus_id(1)}), "cast at the Nexus")
	g.apply({"type": "pass", "player": 0})
	g.apply({"type": "pass", "player": 1})
	check(g.players[1]["nexus"] == before - 4, "3 from the spell and 1 from the glyph: %d -> %d" % [before, g.players[1]["nexus"]])
	completed = true

func test_offer_rules_for_items():
	var run = AdventureRun.new(db)
	run.start("base:adv_ashen_road", "base:champ_veyra", 3)
	check(run.why_no_item_offer("base:item_scar_ribbon") == "", "Veyra's own item can be offered in her run")
	check(run.why_no_item_offer("base:item_larder_hook") != "", "Gorm's item is not offered to Veyra")
	check(run.item_offered("base:item_whetstone"), "plain items are offered")
	check(not run.item_offered("base:upgrade_honed") and not run.item_offered("base:item_burden_rust"), "upgrades and burdens are not")
	db.items["t:sig"] = {"id": "t:sig", "name": "Sig", "rarity": "epic", "applies_to": ["unit"], "text": "", "archetype": "star_signature"}
	db.items["t:zero"] = {"id": "t:zero", "name": "Zero", "rarity": "epic", "applies_to": ["unit"], "text": "", "weight": 0}
	check(not run.item_offered("t:sig") and not run.item_offered("t:zero"), "star signature items and weight 0 are never offered")
	check(not run._pool("item", "").has("t:sig") and not run._pool("item", "").has("t:zero"), "nor in the default item pool")
	check(run.why_no_item_offer("base:item_splinter_frost") != "" or run.deck_tag_count("frostbite") >= 2, "requires follows the deck")
	var w = {"common": 6, "rare": 3, "epic": 1, "legendary": 1}
	db.items["t:syn"] = {"id": "t:syn", "name": "Syn", "rarity": "rare", "applies_to": ["unit"], "text": "", "synergy": {"deck": "unit", "at_least": 1, "times": 3}}
	check(run.item_weight("t:syn", w) == 900, "synergy triples the weight: " + str(run.item_weight("t:syn", w)))
	db.items.erase("t:sig")
	db.items.erase("t:zero")
	db.items.erase("t:syn")
	for k in range(6):
		for o in run._roll_item_offers(3, ""):
			check(run.why_no_item_offer(o["item"]) == "" and run.item_offered(o["item"]), "offers follow the rules: " + o["item"])
	completed = true

func test_champion_items_feed_their_champion():
	var g = make_game()
	var id = db.with_item("base:recruit", "base:item_prayer_beads")
	check(id != "", "Prayer Beads fit a follower")
	g.players[0]["hand"] = [id]
	check(g.apply({"type": "play", "player": 0, "index": 0}), "played")
	check(int(g.players[0]["counters"].get("ascension", 0)) == 1, "it adds 1 Ascension for Kaito")
	completed = true

func test_keyword_twist_item_sets_its_rule():
	var g = make_game()
	var id = db.with_item("base:recruit", "base:item_hammered_rivets")
	g.players[0]["hand"] = [id]
	check(g.apply({"type": "play", "player": 0, "index": 0}), "played")
	check(g.kw_bonus(g.players[0]["board"][0], "impact.damage") == 1, "Impact deals 1 more for the rest of the battle")
	check(g.has_kw(g.players[0]["board"][0], "impact"), "and the unit has Impact")
	completed = true

# Every new unit, champion, equipment and landmark item: a card wearing it is played without engine errors.
func test_every_new_item_plays():
	var d = runner.bundled_db()
	var ids = batch_ids()
	var pool = d.content_card_ids().filter(func(c): return not d.cards[c].get("token", false) and int(d.cards[c].get("cost", 0)) <= 6)
	pool.sort()
	var played = 0
	for id in ids:
		var slots = d.items[id]["applies_to"]
		var card = ""
		for c in pool:
			if d.why_no_item(c, id) == "" and d.cards[c]["type"] != "spell" and not d.cards[c].get("champion", false):
				card = c
				break
		if card == "":
			continue
		var gm = Combat.new(d, 5)
		var filler = []
		for i in range(30):
			filler.append("base:recruit")
		gm.setup({"player": {"cards": filler}, "enemy": {"cards": filler}, "sandbox": true})
		gm.apply({"type": "mulligan", "player": 0, "indices": []})
		gm.apply({"type": "mulligan", "player": 1, "indices": []})
		gm.summon(1, "base:recruit")
		gm.summon(0, "base:recruit")
		gm.players[0]["gems"] = 10
		gm.players[0]["mana"] = 10
		var with = d.with_item(card, id)
		gm.players[0]["hand"] = [with]
		var act = {"type": "play", "player": 0, "index": 0}
		var opts = gm.target_options(0, d.cards[with]) if gm.needs_target(d.cards[with]) else []
		if gm.needs_target(d.cards[with]):
			if opts.is_empty():
				continue
			act["target"] = opts[0]
		check(gm.apply(act), "%s on %s plays" % [id, card])
		played += 1
	check(played >= ids.size() / 2, "played most new items: %d of %d" % [played, ids.size()])
	completed = true
