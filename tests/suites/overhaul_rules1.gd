extends "res://tests/suite.gd"
# Overhaul Phase 1, part 1 (2026-12-06): Siege spells that may aim at the enemy Nexus (printed or added by a card item),
# Fleeting created cards that leave the hand at Round End, and unit subtypes the effect engine can build on
# (content/base/subtypes.json; with_subtype filters, subtype_count values, draw/hand/target by subtype).
const Effects = preload("res://src/engine/effects.gd")
const Validator = preload("res://src/content/validator.gd")

func _card(id, extra = {}):
	var c = {"id": id, "name": id, "type": "unit", "cost": 2, "power": 2, "health": 3, "keywords": [], "abilities": [], "text": ""}
	c.merge(extra, true)
	db.cards[id] = c
	return id

func _bolt(id, keywords = []):
	return _card(id, {"type": "spell", "speed": "burst", "cost": 1, "target": "enemy_unit", "keywords": keywords,
		"effects": [{"op": "damage", "target": "chosen", "amount": 3}]})

func _hand(g, p, id):
	g.players[p]["hand"].append(id)
	return g.players[p]["hand"].size() - 1

func test_siege_spell_can_aim_at_the_enemy_nexus():
	var g = make_game()
	var siege = _bolt("t:siege_bolt", ["siege"])
	var plain = _bolt("t:plain_bolt")
	runner.put(g, 1, "base:troll")
	var i = _hand(g, 0, siege)
	check(g.target_options(0, g.card(siege)).has(g.nexus_id(1)), "a Siege spell lists the enemy Nexus as a target")
	check(not g.target_options(0, g.card(siege)).has(g.nexus_id(0)), "never your own Nexus")
	check(not g.target_options(0, g.card(plain)).has(g.nexus_id(1)), "a plain spell does not")
	var before = g.players[1]["nexus"]
	check(g.apply({"type": "play", "player": 0, "index": i, "target": g.nexus_id(1)}), "the play is accepted")
	check(g.players[1]["nexus"] == before - 3, "the spell hits the Nexus: %d -> %d" % [before, g.players[1]["nexus"]])
	var j = _hand(g, 0, plain)
	check(not g.apply({"type": "play", "player": 0, "index": j, "target": g.nexus_id(1)}), "a plain spell can't be aimed at it")
	# with no enemy unit at all, a Siege spell can still be played at the Nexus
	var g2 = make_game()
	var k = _hand(g2, 0, siege)
	check(g2.can_play(0, k), "playable with an empty enemy board")
	completed = true

func test_a_card_item_adds_siege():
	var g = make_game()
	var plain = _bolt("t:plain_bolt2")
	db.items["t:seeking_sigil"] = {"id": "t:seeking_sigil", "name": "Seeking Sigil", "applies_to": ["spell"], "keywords": ["siege"], "text": ""}
	var with_item = db.with_item(plain, "t:seeking_sigil")
	check(with_item != "" and g.card(with_item)["keywords"].has("siege"), "the item gives the spell Siege")
	check(g.target_options(0, g.card(with_item)).has(g.nexus_id(1)), "so it may aim at the enemy Nexus")
	db.items.erase("t:seeking_sigil")
	completed = true

func test_ai_takes_a_lethal_siege_shot():
	var g = make_game()
	var siege = _bolt("t:siege_bolt3", ["siege"])
	runner.put(g, 1, "base:troll")
	g.players[1]["nexus"] = 3
	_hand(g, 0, siege)
	var bot = AIPlayer.new("midrange")
	var act = bot.choose(g, 0)
	check(act.get("type", "") == "play" and act.get("target") == g.nexus_id(1), "the AI finishes the Nexus: " + str(act))
	completed = true

func test_fleeting_cards_fade_at_round_end():
	var g = make_game()
	var keep = _card("t:keeper")
	Effects.run_list(g, [{"op": "create", "card": "base:troll", "fleeting": true}, {"op": "create", "card": keep}], {"player": 0, "source": -1})
	var hand = g.players[0]["hand"]
	check(hand.size() == 2 and db.is_fleeting(hand[0]) and not db.is_fleeting(hand[1]), "one Fleeting copy, one plain: " + str(hand))
	check(g.card(hand[0])["keywords"].has("fleeting"), "it shows the Fleeting keyword")
	# hand changes keep the mark
	g.change_hand_card(0, 0, -1, 1, 0)
	check(db.is_fleeting(hand[0]) and g.card(hand[0])["cost"] == db.cards["base:troll"]["cost"] - 1, "a cost change keeps Fleeting: " + str(hand[0]))
	var start = g.fx.size()
	g._end_round()
	check(g.players[0]["hand"] == [keep] or g.players[0]["hand"].slice(0, 1) == [keep], "the Fleeting card left, the plain one stayed: " + str(g.players[0]["hand"]))
	check(int(g.players[0]["counters"].get("fleeting_faded", 0)) == 1, "counted as fleeting_faded")
	check(g.fx.slice(start).any(func(e): return e.get("t") == "cards" and e.get("how") == "fade"), "the battle screen is told (fx fade)")
	completed = true

func test_a_played_fleeting_unit_drops_the_mark():
	var g = make_game()
	g.create_in_hand(0, "base:troll", true)
	g.change_hand_card(0, 0, 0, 2, 0)
	check(g.apply({"type": "play", "player": 0, "index": 0}), "played")
	var u = g.players[0]["board"][-1]
	check(not db.is_fleeting(u["card"]) and not g.has_kw(u, "fleeting"), "no Fleeting on the board: " + str(u["card"]))
	check(g.power_of(u) == db.cards["base:troll"]["power"] + 2, "but it keeps its hand buff")
	completed = true

func test_subtype_list_is_loaded():
	for sub in ["drake", "bloodsworn", "rimeborn", "construct", "wraith", "thistling", "soldier", "beast"]:
		check(db.subtypes.has(sub), "subtype %s is listed" % sub)
	check(db.subtypes.size() >= 25, "about 25 subtypes: %d" % db.subtypes.size())
	completed = true

func test_effects_build_on_subtypes():
	var g = make_game()
	var drake = _card("t:drake", {"subtypes": ["drake"]})
	var beast = _card("t:beast", {"subtypes": ["beast"]})
	var d1 = runner.put(g, 0, drake)
	var d2 = runner.put(g, 0, drake)
	var b1 = runner.put(g, 0, beast)
	runner.put(g, 1, drake)
	# "Grant your Drakes +1|+1"
	Effects.run_list(g, [{"op": "buff", "target": "all_allies", "with_subtype": "drake", "power": 1, "health": 1}], {"player": 0, "source": -1})
	check(g.power_of(d1) == 3 and g.power_of(d2) == 3 and g.power_of(b1) == 2, "only the allied Drakes grew")
	Effects.run_list(g, [{"op": "buff", "target": "all_allies", "without_subtype": "drake", "power": 5}], {"player": 0, "source": -1})
	check(g.power_of(b1) == 7 and g.power_of(d1) == 3, "without_subtype skips them")
	# counts
	var ctx = {"player": 0, "source": -1}
	check(Effects.value(g, {"subtype_count": "drake"}, ctx) == 2, "2 Drakes on your board")
	check(Effects.value(g, {"subtype_count": "drake", "in": "enemies"}, ctx) == 1, "1 on the enemy's")
	g.players[0]["hand"] = [drake, beast, drake]
	check(Effects.value(g, {"subtype_count": "drake", "in": "hand"}, ctx) == 2, "2 in hand")
	check(Effects.hand_indices(g, "hand_subtype:drake", 0) == [0, 2], "hand_subtype picks them")
	# draw a Drake
	g.players[0]["hand"] = []
	g.players[0]["deck"] = ["base:recruit", "base:recruit", drake, "base:recruit"]
	Effects.run_list(g, [{"op": "draw", "amount": 1, "subtype": "drake"}], ctx)
	check(g.players[0]["hand"] == [drake] and g.players[0]["deck"].size() == 3, "drew the Drake from the deck")
	Effects.run_list(g, [{"op": "draw", "amount": 1, "subtype": "drake"}], ctx)
	check(g.players[0]["hand"].size() == 1, "none left: nothing drawn")
	completed = true

func test_a_card_can_aim_only_at_a_subtype():
	var g = make_game()
	var drake = _card("t:drake2", {"subtypes": ["drake"]})
	var d = runner.put(g, 0, drake)
	var other = runner.put(g, 0, "base:troll")
	var feed = _card("t:feed", {"type": "spell", "speed": "burst", "cost": 1, "target": "ally_unit", "target_subtype": "drake",
		"effects": [{"op": "buff", "target": "chosen", "power": 2}]})
	var opts = g.target_options(0, g.card(feed))
	check(opts.has(d["uid"]) and not opts.has(other["uid"]), "only the Drake can be picked")
	completed = true

func test_summon_trigger_by_subtype():
	var g = make_game()
	var drake = _card("t:drake3", {"subtypes": ["drake"]})
	var mother = _card("t:mother", {"abilities": [{"trigger": "ally_summoned", "conditions": [{"type": "event_card_subtype", "subtype": "drake"}, {"type": "event_is_other"}],
		"effects": [{"op": "draw", "amount": 1}]}]})
	runner.put(g, 0, mother)
	g.players[0]["deck"] = ["base:recruit", "base:recruit", "base:recruit"]
	g.summon(0, "base:troll")
	g._resolve_events()
	check(g.players[0]["hand"].is_empty(), "a non-Drake does nothing")
	g.summon(0, drake)
	g._resolve_events()
	check(g.players[0]["hand"].size() == 1, "a Drake draws a card")
	completed = true

func test_validator_knows_the_new_words():
	var v = Validator.new(db)
	var good = {"id": "t:x", "name": "X", "type": "spell", "speed": "fast", "cost": 2, "target": "enemy_unit", "keywords": ["siege"], "text": "",
		"target_subtype": "drake", "effects": [{"op": "damage", "target": "chosen", "amount": {"subtype_count": "drake", "in": "hand"}},
		{"op": "buff", "target": "all_allies", "with_subtype": "drake", "power": 1}, {"op": "create", "card": "base:troll", "fleeting": true},
		{"op": "draw", "amount": 1, "subtype": "drake"}]}
	var errs = v.validate("cards", good)
	check(errs.is_empty(), "accepted: " + str(errs))
	var bad = good.duplicate(true)
	bad["effects"][1]["with_subtype"] = "Not A Word"
	check(not v.validate("cards", bad).is_empty(), "a bad subtype is refused")
	check(v.validate("subtypes", {"id": "drake", "name": "Drake", "plural": "Drakes"}).is_empty(), "a subtype entry checks out")
	completed = true

func test_battle_screen_aims_a_siege_spell_at_the_nexus():
	var ui = make_ui(5)
	ui._on_confirm_mulligan()
	var g = ui.game
	var guard = 0
	while g.priority != ui.ME and g.phase != "over" and guard < 50:
		guard += 1
		ui._do(AIPlayer.new("midrange").choose(g, g.priority))
	var siege = _bolt("t:siege_bolt_ui", ["siege"])
	g.db.cards[siege] = db.cards[siege]   # the battle screen has its own content
	g.players[ui.ME]["hand"].append(siege)
	g.players[ui.ME]["mana"] = 10
	var i = g.players[ui.ME]["hand"].size() - 1
	ui._refresh()
	ui._on_hand(i)
	var nid = g.nexus_id(1 - ui.ME)
	check(ui.selected_hand == i and ui._is_target(nid), "the enemy Nexus is a valid target while aiming")
	check(ui.target_widgets.has(nid) and ui.target_widgets[nid].mark == "target", "its orb is ringed as a target")
	var before = g.players[1 - ui.ME]["nexus"]
	ui._pick_target(nid)
	if not g.stack.is_empty():
		ui._do({"type": "pass", "player": ui.ME})
	check(g.players[1 - ui.ME]["nexus"] <= before - 3, "the Nexus took the hit: %d -> %d" % [before, g.players[1 - ui.ME]["nexus"]])
	ui.free()
	completed = true
