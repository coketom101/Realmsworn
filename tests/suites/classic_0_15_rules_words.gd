extends "res://tests/suite.gd"
# 0.15: rules words. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.
const Effects = preload("res://src/engine/effects.gd")
const Validator = preload("res://src/content/validator.gd")
const Describe = preload("res://src/content/describe.gd")

func test_hand_changes_cost_and_stats():
	var g = make_game()
	g.players[0]["hand"] = ["base:haggle", "base:colossus", "base:recruit"]
	check(runner.play_on(g), "Haggle played")
	var hand = g.players[0]["hand"]
	check(hand.size() == 2 and hand[0].begins_with("base:colossus~"), "the costliest card is changed: " + str(hand))
	check(g.card(hand[0])["cost"] == 5 and g.card(hand[0])["base_cost"] == 7, "cost cut by 2")
	check(db.base_of(hand[0]) == "base:colossus", "a changed card keeps its base id")
	g.priority = 0
	g.players[0]["mana"] = 5
	check(g.apply({"type": "play", "player": 0, "index": 0}), "the cheaper card can be played for 5")
	var u = g.players[0]["board"].back()
	check(u["card"] == "base:colossus" and g.power_of(u) == 7, "the unit on board is the plain card")
	# Hand buffs become the unit's stats when it is played.
	var g2 = make_game()
	g2.players[0]["hand"] = ["base:letters_home", "base:recruit", "base:spark"]
	check(runner.play_on(g2), "Letters Home played")
	g2.apply({"type": "pass", "player": 1})
	var h2 = g2.players[0]["hand"]
	check(g2.card(h2[0])["power"] == 3 and g2.card(h2[0])["health"] == 2, "unit in hand got +1|+1: " + str(h2))
	check(h2[1] == "base:spark", "spells are not buffed")
	g2.priority = 0
	check(g2.apply({"type": "play", "player": 0, "index": 0}), "buffed unit played")
	var r = g2.players[0]["board"].back()
	check(r["card"] == "base:recruit" and g2.power_of(r) == 3 and g2.health_of(r) == 2, "it keeps +1|+1 on the board")
	# Items and hand changes together.
	var both = db.with_item(db.with_mods("base:recruit", -1, 0, 0), "base:item_whetstone")
	check(both.contains("@base:item_whetstone") and both.contains("~"), "an item keeps the hand change: " + both)
	check(db.base_of(both) == "base:recruit" and db.items_on(both) == ["base:item_whetstone"], "base and items read through hand changes")
	check(not db.content_card_ids().has(both), "changed cards never show in pickers")
	var g3 = make_game()
	g3.players[0]["hand"] = ["base:recruit", "base:spark"]
	Effects.run(g3, {"op": "give_item", "cards": "hand_units", "item": "base:item_whetstone"}, {"player": 0, "source": -1})
	check(g3.players[0]["hand"][0] == "base:recruit@base:item_whetstone" and g3.players[0]["hand"][1] == "base:spark", "give_item on units in hand")
	completed = true

func test_discard_toss_forge_and_new_triggers():
	db.powers["test:watch"] = {"id": "test:watch", "name": "Watch", "abilities": [
		{"trigger": "card_drawn", "effects": [{"op": "add_counter", "counter": "seen_draw", "amount": 1}]},
		{"trigger": "card_discarded", "effects": [{"op": "add_counter", "counter": "seen_discard", "amount": 1}]},
		{"trigger": "you_heal", "effects": [{"op": "add_counter", "counter": "seen_heal", "amount": 1}]},
		{"trigger": "landmark_destroyed", "effects": [{"op": "add_counter", "counter": "seen_landmark", "amount": 1}]},
		{"trigger": "card_created", "effects": [{"op": "add_counter", "counter": "seen_create", "amount": 1}]},
		{"trigger": "ally_forged", "effects": [{"op": "add_counter", "counter": "seen_forge", "amount": 1}]},
		{"trigger": "enemy_frostbitten", "effects": [{"op": "add_counter", "counter": "seen_frost", "amount": 1}]}]}
	var g = make_game(["test:watch"])
	g.players[0]["hand"] = ["base:ash_scrounger", "base:spark", "base:colossus"]
	var drawn_before = g.players[0]["counters"].get("cards_drawn", 0)
	check(drawn_before == 1, "the Round 1 draw counts, the opening hand does not")
	g.players[0]["counters"]["seen_draw"] = 0
	check(runner.play_on(g), "Ash Scrounger played")
	var c = g.players[0]["counters"]
	check(not g.players[0]["hand"].has("base:spark") and g.players[0]["hand"].has("base:colossus"), "the cheapest card is discarded")
	check(c.get("cards_discarded", 0) == 1 and c.get("seen_discard", 0) == 1, "discard counted and triggered")
	check(c.get("cards_drawn", 0) == drawn_before + 2 and c.get("seen_draw", 0) == 2, "two draws counted and triggered")
	# Toss skips champions.
	g.players[0]["deck"] = ["base:recruit", "base:veyra", "base:spark", "base:recruit"]
	Effects.run(g, {"op": "toss", "amount": 3}, {"player": 0, "source": -1})
	check(g.players[0]["deck"] == ["base:veyra"], "toss removes 3 non-champions from the bottom: " + str(g.players[0]["deck"]))
	check(c.get("cards_tossed", 0) == 3, "tossed counted")
	# Forge: equipment gets +1|+0, a unit with none gets it itself.
	var a = runner.put(g, 0, "base:recruit")
	var b = runner.put(g, 0, "base:recruit")
	g.equip(a, "base:iron_edge")
	g.events.clear()
	var before = g.power_of(a)
	Effects.run(g, {"op": "forge", "target": "all_allies", "amount": 1}, {"player": 0, "source": -1})
	g._resolve_events()
	check(g.power_of(a) == before + 1 and a["forge"] == 1 and a["power"] == 2, "equipment forged")
	check(g.power_of(b) == 3, "unequipped unit forged itself")
	check(c.get("forges", 0) == 3 and c.get("seen_forge", 0) == 3, "forges counted and triggered (Scrounger, a, b)")
	# Healing, landmarks, creating and frostbite triggers.
	g.players[0]["nexus"] = 10
	Effects.run(g, {"op": "heal", "target": "own_nexus", "amount": 2}, {"player": 0, "source": -1})
	g._resolve_events()
	check(c.get("seen_heal", 0) == 1, "healing the Nexus triggers")
	Effects.run(g, {"op": "heal", "target": "own_nexus", "amount": 0}, {"player": 0, "source": -1})
	g._resolve_events()
	check(c.get("seen_heal", 0) == 1, "no healing, no trigger")
	var l = g.place_landmark(0, "base:shrine")
	g.events.clear()
	g.destroy_landmark(l)
	g._resolve_events()
	check(c.get("seen_landmark", 0) == 1, "landmark destroyed triggers")
	Effects.run(g, {"op": "create", "card": "base:spark"}, {"player": 0, "source": -1})
	g._resolve_events()
	check(c.get("seen_create", 0) == 1 and c.get("cards_created", 0) == 1, "creating triggers")
	var foe = runner.put(g, 1, "base:troll")
	Effects.run(g, {"op": "frostbite", "target": "all_enemies"}, {"player": 0, "source": -1})
	g._resolve_events()
	check(foe["frozen"] and c.get("seen_frost", 0) == 1, "frostbiting an enemy triggers")
	# On block: Watchful Sentry frostbites the attacker.
	var g2 = make_game()
	var att = runner.put(g2, 0, "base:troll")
	var sentry = runner.put(g2, 1, "base:watchful_sentry")
	runner.fight(g2, att, sentry)
	check(att["frozen"] and sentry["damage"] == 0, "the blocker frostbit its attacker before the strike")
	check(g2.players[1]["counters"].get("blocks", 0) == 1, "blocks counted")
	db.powers.erase("test:watch")
	completed = true

func test_rules_keywords_015():
	var g = make_game()
	var golem = runner.put(g, 0, "base:oathstone_golem")
	check(g.strike_power(golem) == 8 and g.power_of(golem) == 1, "Formidable strikes with health")
	runner.fight(g, golem)
	check(g.players[1]["nexus"] == 12, "Formidable hits the Nexus for its health")
	# Titanic
	var g2 = make_game()
	var tit = runner.put(g2, 1, "base:reedback_colossus")
	Effects.run(g2, {"op": "frostbite", "target": "all_enemies"}, {"player": 0, "source": -1})
	Effects.run(g2, {"op": "stun", "target": "all_enemies"}, {"player": 0, "source": -1})
	check(not tit["frozen"] and not tit["stunned"], "Titanic ignores Frostbite and Stun")
	var duel = runner.put(g2, 0, "base:duelist")
	check(not g2.apply({"type": "attack", "player": 0, "attackers": [{"attacker": duel["uid"], "challenge": tit["uid"]}]}), "Challenger can't pull a Titanic unit")
	# Brash and Spirit
	var brawler = runner.put(g2, 0, "base:tavern_brawler")
	check(not g2.can_block(runner.put(g2, 1, "base:recruit"), brawler), "a 1-health unit can't block Brash")
	check(g2.can_block(runner.put(g2, 1, "base:shieldbearer"), brawler), "a 4-health unit can block Brash")
	var moth = runner.put(g2, 0, "base:moth")
	check(g2.can_block(runner.put(g2, 1, "base:lantern_ghost"), moth), "Spirit blocks Elusive")
	# Deathless
	var g3 = make_game()
	var squire = runner.put(g3, 0, "base:undying_squire")
	g3.damage_unit(squire, 10, true)
	g3._check_deaths()
	check(g3.find_unit(squire["uid"]) != null and g3.health_of(squire) == 1 and not g3.has_kw(squire, "deathless"), "Deathless survives once at 1 health")
	g3.damage_unit(squire, 1, true)
	g3._check_deaths()
	check(g3.find_unit(squire["uid"]) == null, "and dies the second time")
	# Gloom
	var knight = runner.put(g3, 0, "base:mourning_knight")
	check(g3.power_of(knight) == 2, "Gloom off at high health")
	g3.players[0]["nexus"] = 10
	check(g3.power_of(knight) == 4, "Gloom +2 at 10 health")
	# Augment
	var tinker = runner.put(g3, 0, "base:tinker_apprentice")
	g3.create_in_hand(0, "base:spark")
	check(g3.power_of(tinker) == 2, "Augment grows when a card is created")
	# Evolve
	var g4 = make_game()
	var mimic = runner.put(g4, 0, "base:tidepool_mimic")
	var r = runner.put(g4, 0, "base:recruit")
	r["keywords"] = ["tough", "elusive", "overwhelm", "fearsome", "lifesteal"]
	g4._settle()
	check(g4.power_of(mimic) == 3, "5 keywords are not enough")
	r["keywords"].append("challenger")
	g4._settle()
	g4._settle()
	check(g4.power_of(mimic) == 5 and g4.health_of(mimic) == 6, "Evolve +2|+2 once at 6 keywords")
	# Lurk and Support
	var g5 = make_game()
	g5.players[0]["hand"] = ["base:reed_stalker"]
	var sq = runner.put(g5, 0, "base:banner_squire")
	var rec = runner.put(g5, 0, "base:recruit")
	check(g5.apply({"type": "attack", "player": 0, "attackers": [{"attacker": sq["uid"]}, {"attacker": rec["uid"]}]}), "attack")
	check(g5.power_of(rec) == 3 and g5.health_of(rec) == 2, "Support buffed the ally to its right")
	check(g5.card(g5.players[0]["hand"][0])["power"] == 4, "Lurk grew in hand: " + g5.players[0]["hand"][0])
	completed = true

func test_choices_foresee_conjure_and_copied_spells():
	var g = make_game()
	g.players[0]["deck"] = ["base:recruit", "base:colossus", "base:spark", "base:recruit", "base:recruit"]
	runner.give(g, "base:seers_glance")
	check(runner.play_on(g), "Seer's Glance played")
	check(g.choices.size() == 1 and g.choices[0]["kind"] == "top" and g.choices[0]["options"].size() == 3, "Foresee asks for a choice")
	check(g.priority == 0 and g.players[0]["hand"].is_empty(), "the draw waits for the choice")
	var acts = g.legal_actions(0)
	check(acts.size() == 3 and acts.all(func(a): return a["type"] == "choose"), "only choices are legal")
	check(g.legal_actions(1).is_empty(), "the other side waits")
	check(not g.apply({"type": "pass", "player": 0}), "passing is refused while choosing")
	check(g.apply({"type": "choose", "player": 0, "index": 1}), "choice made")
	check(g.players[0]["hand"] == ["base:colossus"], "the chosen card was put on top, then drawn: " + str(g.players[0]["hand"]))
	check(g.players[0]["counters"].get("foresees", 0) == 1, "Foresee counted")
	check(g.priority == 0 and g.choices.is_empty(), "a burst spell keeps priority, as before the choice")
	# Conjure from a fast spell; the AI can answer choices too.
	var g2 = make_game()
	runner.give(g2, "base:wild_conjuring")
	check(runner.play_on(g2), "Wild Conjuring cast")
	g2.apply({"type": "pass", "player": 1})
	check(g2.choices.size() == 1 and g2.priority == 0, "Conjure choice goes to the caster")
	var opts = g2.choices[0]["options"]
	check(opts.size() == 3, "three options")
	for o in opts:
		var cd = db.cards[o]
		check(cd["type"] == "unit" and cd["cost"] <= 3 and not cd.get("champion", false) and not cd.get("token", false), "option fits the filter: " + o)
	var act = AIPlayer.new().choose(g2, 0)
	check(act["type"] == "choose", "the AI answers a choice")
	check(g2.apply(act), "AI choice is legal")
	check(g2.players[0]["hand"].size() == 1 and opts.has(g2.players[0]["hand"][0]), "the chosen card is created")
	check(g2.priority == 1, "priority returns to who had it")
	# Echo Scribe copies the first spell each round.
	var g3 = make_game()
	runner.put(g3, 0, "base:echo_scribe")
	var troll = runner.put(g3, 1, "base:troll")
	runner.give(g3, "base:bolt")
	check(runner.play_on(g3, troll["uid"]), "bolt cast")
	g3.apply({"type": "pass", "player": 1})
	check(g3.find_unit(troll["uid"]) == null, "the copy hit too (3 + 3 kills 5 health)")
	check(g3.players[0]["counters"].get("spells_cast", 0) == 1, "a copy is not a cast")
	var troll2 = runner.put(g3, 1, "base:troll")
	g3.priority = 0
	runner.give(g3, "base:bolt")
	runner.play_on(g3, troll2["uid"])
	g3.apply({"type": "pass", "player": 1})
	check(g3.find_unit(troll2["uid"]) != null and troll2["damage"] == 3, "only once per round")
	# Replays give the same result with choices in the history.
	var g4 = make_game()
	g4.players[0]["deck"] = ["base:recruit", "base:colossus", "base:spark"]
	runner.give(g4, "base:seers_glance")
	runner.play_on(g4)
	g4.apply({"type": "choose", "player": 0, "index": 2})
	check(g4.history.back()["type"] == "choose", "choices are recorded for replays")
	completed = true

func test_validator_and_text_for_new_words():
	var v = Validator.new(db)
	var good = {"id": "x:good", "name": "Good", "type": "spell", "cost": 1, "speed": "burst", "text": "t", "effects": [
		{"op": "reduce_cost", "cards": "hand_units", "amount": 1}, {"op": "conjure", "card_type": "spell", "max_cost": 2},
		{"op": "discard", "amount": 1, "pick": "random"}, {"op": "foresee", "amount": 3}, {"op": "give_item", "cards": "hand", "item": "base:item_whetstone"}]}
	check(v.validate("cards", good).is_empty(), "new words validate: " + str(v.validate("cards", good)))
	var bad = good.duplicate(true)
	bad["effects"] = [{"op": "reduce_cost", "cards": "deck", "amount": 1}, {"op": "give_item", "cards": "hand", "item": "base:nope"}, {"op": "discard", "amount": 1, "pick": "best"}]
	check(v.validate("cards", bad).size() >= 3, "bad hand cards, item and pick refused: " + str(v.validate("cards", bad)))
	check(Describe.effect(db, {"op": "conjure", "card_type": "unit", "max_cost": 3}).contains("unit cards costing 3 or less"), "conjure text: " + Describe.effect(db, {"op": "conjure", "card_type": "unit", "max_cost": 3}))
	check(Describe.effect(db, {"op": "conjure"}) == "Conjure (choose 1 of 3 cards to create in hand)", "plain conjure text: " + Describe.effect(db, {"op": "conjure"}))
	check(Describe.effect(db, {"op": "reduce_cost", "cards": "costliest_hand_card", "amount": 2}) == "Reduce the cost of the costliest card in your hand by 2", "reduce cost text")
	for kw in ["formidable", "titanic", "brash", "deathless", "spirit", "gloom", "augment", "evolve", "lurk", "support"]:
		check(db.keywords.has(kw), "keyword defined: " + kw)
	completed = true

func test_ui_choice_picker_and_changed_costs():
	var ui = make_ui(21)
	ui._on_confirm_mulligan()
	var g = ui.game
	g.players[ui.ME]["hand"] = ["base:wild_conjuring", "base:haggle", "base:colossus"]
	g.players[ui.ME]["gems"] = 10
	g.players[ui.ME]["mana"] = 10
	g.priority = ui.ME
	ui._do({"type": "play", "player": ui.ME, "index": 0})
	check(ui._my_choice(), "the choice picker is shown after the enemy passes")
	check(ui._prompt() == "Choose one of the cards." and ui._primary()[0] == "CHOOSE", "prompt and ring ask for the choice")
	var size = g.players[ui.ME]["hand"].size()
	ui._on_choose(1)
	check(not ui._my_choice() and g.players[ui.ME]["hand"].size() == size + 1, "clicking an option creates it")
	g.priority = ui.ME
	ui._do({"type": "play", "player": ui.ME, "index": 0})
	var changed = g.players[ui.ME]["hand"][0]
	var info = ui._card_info(changed)
	check(info["cost"] == 5 and info["base_cost"] == 7, "a cheaper card shows its new and old cost: " + changed)
	ui.free()
	completed = true
