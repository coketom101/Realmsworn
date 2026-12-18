extends "res://tests/suite.gd"
# 0.23: Astralab import, bundled packs, new engine words, Oren and Brisa. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const ADV = "base:adv_ashen_road"
const Effects = preload("res://src/engine/effects.gd")
const Validator = preload("res://src/content/validator.gd")
const Describe = preload("res://src/content/describe.gd")
const Astralab = preload("res://src/packs/astralab_import.gd")
const PackMgr = preload("res://src/packs/pack_manager.gd")
const BUNDLED = "res://content/packs"

func test_play_and_draw_counters_and_triggers():
	var d = runner.bundled_db()
	var gm = runner.pack_game(d)
	var acolyte = gm.summon(0, "astra_torment:torment_acolyte")   # Torment: the first enemy draw and overdraw each round -> 1 to their Nexus
	gm.events.clear()
	gm.priority = 1
	gm.players[1]["hand"] = ["base:recruit", "base:recruit"]
	var before = gm.players[1]["nexus"]
	check(gm.apply({"type": "play", "player": 1, "index": 0}), "enemy plays a unit")
	check(gm.players[1]["nexus"] == before, "Torment (balanced) does not count plays")
	check(gm.players[1]["counters"].get("cards_played", 0) == 1 and gm.players[0]["counters"].get("enemy_cards_played", 0) == 1, "played counters for both sides")
	check(gm.players[0]["counters"].get("enemy_cards_played_round", 0) == 1, "round counter")
	gm.draw_card(1, true)
	gm._resolve_events()
	check(gm.players[1]["nexus"] == before, "opening-hand draws do not count")
	gm.draw_card(1)
	gm._resolve_events()
	check(gm.players[1]["nexus"] == before - 1, "Torment hits when the opponent draws")
	gm.draw_card(1)
	gm._resolve_events()
	check(gm.players[1]["nexus"] == before - 2, "Torment hits every draw (no per-round cap since the overhaul)")
	gm.players[1]["hand"] = []
	for i in range(10):
		gm.players[1]["hand"].append("base:recruit")
	gm.draw_card(1)
	gm._resolve_events()
	check(gm.players[1]["nexus"] <= before - 3, "Torment hits on an overdraw: %d" % (before - gm.players[1]["nexus"]))
	gm.players[1]["hand"] = []
	gm._end_round()
	check(not gm.players[0]["counters"].has("enemy_cards_played_round") and gm.players[0]["counters"].get("enemy_cards_played", 0) == 1, "round counters reset, battle counters stay")
	# Chain Warden: the first time each round the opponent plays a unit, deal 1 to it.
	var gm2 = runner.pack_game(d)
	gm2.summon(0, "astra_torment:torment_warden")
	gm2.events.clear()
	gm2.priority = 1
	gm2.players[1]["hand"] = ["base:troll"]
	gm2.apply({"type": "play", "player": 1, "index": 0})
	var troll = gm2.players[1]["board"][0]
	check(troll["damage"] == 1, "Chain Warden hits the unit just played (event unit)")
	check(acolyte != null, "acolyte placed")
	completed = true

func test_deck_cost_changes_named_draw_and_temporary_powers():
	var d = runner.bundled_db()
	var gm = runner.pack_game(d)
	gm.players[0]["deck"].push_front("astra_rev:rev_eternus")
	gm.players[0]["hand"] = ["astra_rev:rev_eternus", "astra_rev:rev_prayer"]
	check(gm.apply({"type": "play", "player": 0, "index": 1}), "Ancient Prayer cast")
	check(gm.card(gm.players[0]["hand"][0])["cost"] == 98, "Eternus in hand costs 2 less")
	check(gm.card(gm.players[0]["deck"][0])["cost"] == 98, "Eternus in the deck costs 2 less too")
	check(gm.card(gm.players[0]["deck"][1])["cost"] == 1, "other deck cards unchanged")
	# Prophet of Revelation: draw an Eternus from the deck.
	gm.players[0]["deck"].push_back("astra_rev:rev_eternus")
	var deck_before = gm.players[0]["deck"].size()
	gm.players[0]["hand"] = ["astra_rev:rev_prophet"]
	gm.priority = 0
	gm.apply({"type": "play", "player": 0, "index": 0})
	var drawn = gm.players[0]["hand"].filter(func(id): return d.base_of(id) == "astra_rev:rev_eternus")
	check(drawn.size() == 1 and gm.players[0]["deck"].size() == deck_before - 1, "named draw takes Eternus from the deck")
	check(gm.card(drawn[0])["cost"] <= 93, "drawn Eternus keeps its cost changes (Awakening 5 more)")
	var empty = Effects.new()
	var nothing_deck = gm.players[0]["deck"].size()
	Effects.run(gm, {"op": "draw", "amount": 1, "card": "astra_rev:rev_ritual"}, {"player": 0, "source": -1})
	check(gm.players[0]["deck"].size() == nothing_deck and not gm.players[0]["decked"], "a named draw with no copy left draws nothing")
	check(empty != null, "effects object")
	# Painful Decision: the next enemy card played this round deals 1 to their Nexus, then the emblem ends.
	var gm2 = runner.pack_game(d)
	gm2.players[0]["hand"] = ["astra_torment:torment_decision"]
	gm2.apply({"type": "play", "player": 0, "index": 0})
	check(gm2.players[0]["powers"].has("astra_torment:power_torment_decision_e"), "the spell gives a temporary power")
	var n = gm2.players[1]["nexus"]
	gm2.priority = 1
	gm2.players[1]["hand"] = ["base:recruit", "base:recruit"]
	gm2.apply({"type": "play", "player": 1, "index": 0})
	check(gm2.players[1]["nexus"] == n - 1, "1 damage on the next enemy card")
	check(not gm2.players[0]["powers"].has("astra_torment:power_torment_decision_e"), "the power removes itself")
	gm2.priority = 1
	gm2.apply({"type": "play", "player": 1, "index": 0})
	check(gm2.players[1]["nexus"] == n - 1, "no damage after it ended")
	# Eternal Suffering is unique: casting it twice gives one power.
	var gm3 = runner.pack_game(d)
	for i in range(2):
		Effects.run(gm3, {"op": "gain_power", "power_id": "astra_torment:power_torment_eternal_e", "unique": true}, {"player": 0, "source": -1})
	check(gm3.players[0]["powers"].count("astra_torment:power_torment_eternal_e") == 1, "unique power only once")
	Effects.run(gm3, {"op": "lose_power", "power_id": "astra_torment:power_torment_eternal_e"}, {"player": 0, "source": -1})
	check(gm3.players[0]["powers"].is_empty(), "lose_power by id")
	completed = true

func test_pack_keywords_with_abilities():
	var d = runner.bundled_db()
	check(d.keywords.has("astra_elight:blessed_keyword") and d.keywords["astra_elight:blessed_keyword"].has("abilities"), "pack keyword with abilities loaded")
	var gm = runner.pack_game(d)
	var u = gm.summon(0, "base:brute")
	gm.events.clear()
	u["damage"] = 3
	gm.players[0]["hand"] = ["astra_elight:elight_mark"]   # Mark of Judgement: grant Judgement and +1|+0
	check(gm.apply({"type": "play", "player": 0, "index": 0, "target": u["uid"]}), "Mark of Judgement cast")
	Effects.run(gm, {"op": "grant_keyword", "target": "chosen", "keyword": "astra_elight:blessed_keyword", "duration": "permanent"}, {"player": 0, "source": -1, "target": u["uid"]})
	check(gm.has_kw(u, "astra_elight:blessed_keyword") and gm.has_kw(u, "astra_elight:judgement_keyword"), "keywords granted")
	gm.players[0]["nexus"] = 10
	gm._end_round()
	check(u["damage"] == 2 and gm.players[0]["nexus"] >= 11, "Blessed (granted): Round Start heals the unit 1 and the Nexus 1")
	gm.silence(u)
	gm.players[0]["nexus"] = 10
	gm._end_round()
	check(gm.players[0]["nexus"] == 10, "silenced units lose keyword abilities")
	completed = true

func test_astralab_importer():
	DirAccess.make_dir_recursive_absolute("user://test_astra")
	var path = "user://test_astra/test.astrapack"
	runner.make_astrapack(path, {"../evil.json": "{}".to_utf8_buffer()})
	var imp = Astralab.new(db)
	var src = imp.read(path)
	check(not src.has("error"), "reads the pack: " + str(src.get("error", "")))
	check(imp.report.any(func(l): return l.contains("unsafe name")), "unsafe zip names are skipped")
	var deck = "Test deck\n3x Hero – The Tester [hero]\n3x Test Bolt [bolt]\n4 Pal [pal]\n2x Missing [nope]\n"
	check(imp.best_deck_text(src, ["nothing here [x]", deck]) == deck, "picks the deck list that names this pack's cards")
	var result = imp.convert(src, deck)
	check(result["id"] == "astra_tp", "pack id from the prefix")
	var cards = {}
	for c in result["content"]["cards"]:
		cards[c["id"]] = c
	check(cards.has("astra_tp:hero") and cards.has("astra_tp:hero_2") and cards.has("astra_tp:bolt") and cards.has("astra_tp:pal"), "cards converted")
	check(not cards.has("astra_tp:weird"), "unknown card types left out")
	var hero = cards["astra_tp:hero"]
	check(hero["power"] == 3 and hero["health"] == 4 and hero["champion"] and hero["keywords"] == ["tough", "astra_tp:zap_kw"], "stats and keywords (an unknown keyword dropped)")
	check(hero["level_up"] == {"counter": "cards_played", "at_least": 3, "into": "astra_tp:hero_2"}, "level-up mapped to a counter")
	check(hero["art"]["image"] == "images/hero.png" and result["images"].has("images/hero.png"), "art image kept with its real type")
	check(cards["astra_tp:hero_2"].get("token", false), "non-collectible cards are tokens")
	check(cards["astra_tp:bolt"]["target"] == "enemy_unit" and cards["astra_tp:bolt"]["effects"].size() == 1, "spell target, unsupported effect dropped")
	check(cards["astra_tp:pal"]["abilities"].size() == 1 and cards["astra_tp:pal"]["abilities"][0]["trigger"] == "on_summon", "passive dropped, summon kept")
	check(result["content"]["keywords"][0]["abilities"][0]["trigger"] == "round_start", "keyword abilities converted")
	check(result["content"]["decks"][0]["cards"] == {"astra_tp:hero": 3, "astra_tp:bolt": 3, "astra_tp:pal": 4}, "deck list read")
	var champ = result["content"]["champions"][0]
	check(champ["name"] == "Hero" and champ["starter_deck"] == "astra_tp:deck" and champ["description"] == "A tiny test archetype.", "champion entry")
	for needle in ["wobbly", "castSpell", "passive", "trap", "nope"]:
		check(result["report"].any(func(l): return l.to_lower().contains(needle.to_lower())), "report mentions " + needle)
	# Install and load like any pack.
	var root = "user://test_astra_packs"
	PackMgr._remove_tree(root)
	check(imp.install(result, root)["ok"], "installed")
	check(not imp.install(result, root)["ok"], "not replaced without asking")
	check(FileAccess.file_exists(root + "/astra_tp/images/hero.png") and FileAccess.file_exists(root + "/astra_tp/import_report.txt"), "image and report written")
	var d = CardDB.new()
	d.load_pack("res://content/base")
	var pm = PackMgr.new(root)
	var problems = pm.load_into(d)
	check(problems.is_empty(), "imported pack validates: " + str(problems))
	check(d.champions.has("astra_tp:champ_hero") and d.art_file("astra_tp:hero") == root + "/astra_tp/images/hero.png", "champion and art file")
	var CardWidget = load("res://src/ui/card_widget.gd")
	check(CardWidget.texture(d.art_file("astra_tp:hero")) != null, "the image loads as a texture")
	check(pm.delete_pack("astra_tp") and not DirAccess.dir_exists_absolute(root + "/astra_tp"), "delete removes the images folder too")
	# Not an Astralab pack
	var bad = "user://test_astra/bad.astrapack"
	var z = ZIPPacker.new()
	z.open(bad)
	z.start_file("pack.json")
	z.write_file(JSON.stringify({"format": "other"}).to_utf8_buffer())
	z.close_file()
	z.close()
	check(Astralab.new(db).read(bad).has("error") and Astralab.new(db).read("user://test_astra/missing.astrapack").has("error"), "other files are refused")
	completed = true

func test_bundled_packs_and_pack_champions():
	var pm = PackMgr.new("user://test_bundled_root", BUNDLED)
	PackMgr._remove_tree("user://test_bundled_root")
	check(["astra_elight", "astra_rev", "astra_torment", "expansion1"].all(func(x): return pm.pack_ids().has(x)), "bundled packs: " + str(pm.pack_ids()))
	check(pm.is_bundled("astra_rev") and not pm.delete_pack("astra_rev"), "bundled packs cannot be deleted")
	pm.set_enabled("astra_rev", false)
	var d = CardDB.new()
	d.load_pack("res://content/base")
	pm.load_into(d)
	check(not d.champions.has("astra_rev:champ_rev_eternus") and d.champions.has("astra_torment:champ_torment_king"), "a bundled pack can be turned off")
	pm.set_enabled("astra_rev", true)
	var full = runner.bundled_db()
	for champ in ["astra_torment:champ_torment_king", "astra_elight:champ_elight_aurelian", "astra_rev:champ_rev_eternus"]:
		check(full.champions.has(champ), "champion " + champ)
		check(full.adventure_champions(full.adventures[ADV]).has(champ), champ + " can take base adventures")
		var deck = full.deck_list(full.champions[champ]["starter_deck"])
		check(deck.size() >= 18 and deck.size() <= 23, "%s deck has about 20 cards (smaller starting decks): %d" % [champ, deck.size()])
		check(full.constellations.has(champ.replace(":champ_", ":const_")), champ + " has a six-star path")
	# The pack keeps its imported WebP picture; the repainted drop-in picture in art/cards wins (2026-12-06).
	var pack_pic = full.art_files.get("astra_elight:elight_aurelian", "")
	check(pack_pic.ends_with(".webp") and FileAccess.file_exists(pack_pic), "art file")
	check(full.art_file("astra_elight:elight_aurelian").ends_with("astra_elight--elight_aurelian.jpg"), "repainted art wins: " + full.art_file("astra_elight:elight_aurelian"))
	var CardWidget = load("res://src/ui/card_widget.gd")
	check(CardWidget.texture(pack_pic) != null, "bundled WebP art loads")
	# Malachar levels up after the opponent plays 10 cards.
	var gm = runner.pack_game(full)
	var mal = gm.summon(0, "astra_torment:torment_king")
	gm.events.clear()
	for i in range(10):
		gm.priority = 1
		gm.players[1]["hand"] = ["base:spark"]
		gm.players[1]["mana"] = 10
		gm.apply({"type": "play", "player": 1, "index": 0, "target": mal["uid"]})
		if gm.phase != "main":
			break
	check(mal["card"] == "astra_torment:torment_king_l2", "Malachar levels up after 10 enemy cards")
	# A full adventure battle with a pack champion.
	var run = AdventureRun.new(full)
	run.start(ADV, "astra_elight:champ_elight_aurelian", 3)
	check(run.state["deck"].size() >= 18 and run.state["deck"].size() <= 23 and run.state["champion_id"] == "astra_elight:champ_elight_aurelian", "adventure starts with Aurelian")
	runner.skip_stop(run, "boon0")
	run.enter("a1")
	var cfg = run.encounter_config()
	var battle = Combat.new(full, 5)
	battle.setup(cfg)
	check(battle.error == "" and battle.players[0]["hand"].size() == 4, "the battle sets up")
	# Eternus (costs 100) is never offered as a support champion.
	check(not run._support_candidates("").has("astra_rev:champ_rev_eternus"), "100-cost champion not offered as support")
	completed = true

func test_oren_masks_and_level_up():
	var gm = make_game()
	gm.players[0]["hand"] = ["base:oren"]
	gm.apply({"type": "play", "player": 0, "index": 0})
	var oren = gm.players[0]["board"][0]
	check(oren["card"] in ["base:oren_stag", "base:oren_serpent", "base:oren_bear"], "Oren puts on a mask when summoned: " + oren["card"])
	check(gm.players[0]["counters"].get("masks_worn", 0) == 1, "a mask is counted")
	gm._end_round()
	check(gm.players[0]["counters"].get("masks_worn", 0) == 2, "a new mask at Round Start")
	var seen = {}
	for i in range(4):
		seen[oren["card"]] = true
		gm._end_round()
		gm._settle()
	check(gm.players[0]["counters"].get("masks_worn", 0) >= 4, "masks counted each round")
	check(oren["card"].begins_with("base:oren_2"), "Oren levels up after 4 masks and wears great masks: " + oren["card"])
	check(gm.health_of(oren) >= 5, "levelled stats")
	var power_before = gm.power_of(oren)
	gm.players[0]["hand"] = ["base:recruit"]
	gm.priority = 0
	gm.apply({"type": "play", "player": 0, "index": 0})
	check(gm.error == "" and power_before > 0 and seen.size() >= 1, "no engine errors")
	completed = true

func test_brisa_bond_and_level_up():
	var gm = make_game()
	var brisa = runner.put(gm, 0, "base:brisa")
	var ally = runner.put(gm, 0, "base:troll")
	var foe = runner.put(gm, 1, "base:troll")
	gm.players[0]["nexus"] = 10
	gm.players[0]["hand"] = ["base:warm_meal"]
	gm.apply({"type": "play", "player": 0, "index": 0, "target": ally["uid"]})
	check(gm.players[0]["counters"].get("bond", 0) == 1 and gm.players[0]["nexus"] == 11, "a spell on an ally adds Bond and heals the Nexus")
	check(ally["health"] == gm.card("base:troll")["health"] + 1, "the ally gets +0|+1 for good")
	gm.players[0]["hand"] = ["base:spark"]
	gm.priority = 0
	gm.apply({"type": "play", "player": 0, "index": 0, "target": foe["uid"]})
	check(gm.players[0]["counters"].get("bond", 0) == 1, "a spell on an enemy does not count")
	for i in range(3):
		gm.players[0]["hand"] = ["base:warm_meal"]
		gm.players[0]["mana"] = 10
		gm.priority = 0
		gm.apply({"type": "play", "player": 0, "index": 0, "target": ally["uid"]})
	check(brisa["card"] == "base:brisa_2", "Brisa levels up at 4 Bond")
	# Hearth Guard heals when a spell targets it (and only it).
	var gm2 = make_game()
	var guard = runner.put(gm2, 0, "base:hearth_guard")
	var other = runner.put(gm2, 0, "base:recruit")
	gm2.players[0]["nexus"] = 10
	gm2.players[0]["hand"] = ["base:warm_meal", "base:warm_meal"]
	gm2.apply({"type": "play", "player": 0, "index": 0, "target": other["uid"]})
	check(gm2.players[0]["nexus"] == 10, "Hearth Guard ignores spells on others")
	gm2.priority = 0
	gm2.apply({"type": "play", "player": 0, "index": 0, "target": guard["uid"]})
	check(gm2.players[0]["nexus"] == 12, "Hearth Guard heals 2 when a spell targets it")
	completed = true

func test_validator_and_text_for_astralab_words():
	var v = Validator.new(db)
	var c = db.cards["base:recruit"].duplicate(true)
	c["id"] = "x:pic"
	c["art"] = {"image": "images/pic.webp"}
	check(v.validate("cards", c).is_empty(), "a pack image is accepted")
	for bad in ["../pic.png", "images/../x.png", "images/pic.exe", "/abs/pic.png", "images/a/b.png", "images/Pic.png"]:
		c["art"] = {"image": bad}
		check(not v.validate("cards", c).is_empty(), "bad image path refused: " + bad)
	c.erase("art")
	c["cost"] = 100
	check(v.validate("cards", c).is_empty(), "cost up to 100")
	c["cost"] = 101
	check(not v.validate("cards", c).is_empty(), "cost over 100 refused")
	var kw = {"id": "x:zap", "name": "Zap", "text": "Round Start: deal 1.", "abilities": [{"trigger": "round_start", "effects": [{"op": "damage", "target": "enemy_nexus", "amount": 1}]}]}
	check(v.validate("keywords", kw).is_empty(), "keyword with abilities")
	kw["abilities"][0]["trigger"] = "whenever"
	check(not v.validate("keywords", kw).is_empty(), "keyword abilities are checked")
	kw["abilities"] = []
	kw["rules"] = "x"
	check(not v.validate("keywords", kw).is_empty(), "unknown keyword fields refused")
	var p = {"id": "x:pw", "name": "P", "abilities": [{"trigger": "enemy_plays", "effects": [{"op": "gain_power", "power_id": "x:nope"}]}]}
	check(not v.validate("powers", p).is_empty(), "unknown power id refused")
	p["abilities"][0]["effects"] = [{"op": "gain_power", "power_id": "base:power_red_harvest", "unique": "yes"}]
	check(not v.validate("powers", p).is_empty(), "unique must be true or false")
	p["abilities"][0]["effects"] = [{"op": "reduce_cost", "cards": "hand", "amount": 2, "card": "base:recruit", "deck": true}, {"op": "draw", "amount": 1, "side": "enemy"}, {"op": "lose_power"}]
	check(v.validate("powers", p).is_empty(), "new effect fields accepted")
	check(Describe.effect(db, {"op": "draw", "amount": 2, "side": "enemy"}) == "Your opponent draws 2", "text: opponent draws")
	check(Describe.effect(db, {"op": "draw", "amount": 1, "card": "base:recruit"}).begins_with("Draw 1 "), "text: named draw")
	check(Describe.effect(db, {"op": "reduce_cost", "cards": "hand", "amount": 3, "card": "base:recruit", "deck": true}).ends_with("(and in your deck)"), "text: deck cost change")
	var adv = db.adventures[ADV].duplicate(true)
	adv["id"] = "x:adv"
	adv["champions"] = []
	adv["any_champion"] = false
	check(v.validate("adventures", adv).any(func(e): return e.contains("champion")), "an adventure needs champions unless any_champion")
	completed = true

func test_packs_screen_imports_astralab():
	var ui = runner.make_studio_ui("astra")
	PackMgr._remove_tree(ui.packs_root + "/astra_tp")
	ui.reload_content()
	DirAccess.make_dir_recursive_absolute("user://test_astra_ui")
	runner.make_astrapack("user://test_astra_ui/my.astrapack")
	var f = FileAccess.open("user://test_astra_ui/my_deck.txt", FileAccess.WRITE)
	f.store_string("3x Hero [hero]\n3x Bolt [bolt]\n4x Pal [pal]\n")
	f.close()
	var screen = load("res://src/ui/packs_screen.gd").new(ui)
	screen.io_path = "user://test_astra_ui/my.astrapack"
	screen.on_import_astralab()
	check(screen.note.begins_with("Imported Test Pack"), "import note: " + screen.note)
	check(ui.db.champions.has("astra_tp:champ_hero") and ui.db.decks["astra_tp:deck"]["cards"].size() == 3, "the game sees the new champion and deck")
	check(ui.screen == "packs", "packs screen shown")
	check(ui.packs.pack_ids().has("astra_torment") and ui.packs.is_bundled("astra_torment"), "bundled packs listed")
	completed = true
