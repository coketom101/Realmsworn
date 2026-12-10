extends "res://tests/suite.gd"
# Gap check fixes (2026-12-06, rules 3): combat tricks go back and forth, a copied spell keeps every target, a Nexus
# at 0 ends the game between two triggers, equipment can be taken off (op unequip), summon places landmarks, the
# spells_cast_round counter, and the deck and graveyard view in battle (src/ui/deck_viewer.gd).
const Effects = preload("res://src/engine/effects.gd")
const DeckViewer = preload("res://src/ui/deck_viewer.gd")

func _game(rules = 3):
	var g = Combat.new(db, 7)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	g.setup({"rules": rules, "player": {"cards": filler}, "enemy": {"cards": filler}})
	g.apply({"type": "mulligan", "player": 0, "indices": []})
	g.apply({"type": "mulligan", "player": 1, "indices": []})
	for pl in g.players:
		pl["hand"] = []
		pl["gems"] = 10
		pl["mana"] = 10
	return g

# Player 0 attacks with one unit, player 1 declares no blocks: the fight waits in combat_response.
func _attack_unblocked(g):
	var a = runner.put(g, 0, "base:recruit")
	var foe = runner.put(g, 1, "base:recruit")
	foe["health"] = 10
	check(g.apply({"type": "attack", "player": 0, "attackers": [{"attacker": a["uid"]}]}), "attack accepted")
	check(g.apply({"type": "block", "player": 1, "blocks": {}}), "no blocks")
	check(g.phase == "combat_response" and g.priority == 0, "the attacker has priority after blocks")
	return foe

func test_attacker_pass_after_blocks_starts_the_fight():
	var g = _game()
	_attack_unblocked(g)
	var before = g.players[1]["nexus"]
	check(g.apply({"type": "pass", "player": 0}), "attacker passes")
	check(g.phase == "main" and g.players[1]["nexus"] == before - 2, "the fight resolved at once (blocking was the defender's pass)")
	completed = true

func test_tricks_go_back_and_forth():
	var g = _game()
	var foe = _attack_unblocked(g)
	g.players[0]["hand"] = ["base:bolt"]
	g.players[1]["hand"] = ["base:bolt"]
	check(g.apply({"type": "play", "player": 0, "index": 0, "target": foe["uid"]}), "attacker casts a trick")
	check(g.priority == 1, "the defender may answer")
	check(g.apply({"type": "pass", "player": 1}), "defender lets it resolve")
	check(foe["damage"] == 3, "the spell resolved")
	check(g.phase == "combat_response" and g.priority == 1, "the fight still waits; the defender gets a window: %s %d" % [g.phase, g.priority])
	var attacker = g.attacks[0]["attacker"]
	check(g.apply({"type": "play", "player": 1, "index": 0, "target": attacker}), "the defender casts after the first trick resolved")
	check(g.apply({"type": "pass", "player": 0}), "attacker lets it resolve")
	check(g.find_unit(attacker) == null, "the attacker died to the answer")
	check(g.phase == "main", "with no attacker left the fight ends: %s" % g.phase)
	completed = true

func test_both_must_pass_in_a_row():
	var g = _game()
	var foe = _attack_unblocked(g)
	g.players[0]["hand"] = ["base:bolt"]
	check(g.apply({"type": "play", "player": 0, "index": 0, "target": foe["uid"]}), "attacker casts")
	check(g.apply({"type": "pass", "player": 1}), "resolves")
	check(g.apply({"type": "pass", "player": 1}), "the defender passes")
	check(g.phase == "combat_response" and g.priority == 0, "one pass is not enough")
	var before = g.players[1]["nexus"]
	check(g.apply({"type": "pass", "player": 0}), "the attacker passes too")
	check(g.phase == "main" and g.players[1]["nexus"] == before - 2, "two passes in a row start the fight")
	completed = true

func test_rules_1_keep_the_old_window():
	var g = _game(1)
	var foe = _attack_unblocked(g)
	g.players[0]["hand"] = ["base:bolt"]
	check(g.apply({"type": "play", "player": 0, "index": 0, "target": foe["uid"]}), "attacker casts")
	check(g.apply({"type": "pass", "player": 1}), "resolves")
	check(g.phase == "main", "a rules 1 battle fights as soon as the spells resolve (old saves replay the same)")
	completed = true

func test_ai_plays_a_rules_3_battle_to_the_end():
	var g = Combat.new(db, 11)
	g.setup({"rules": 3, "player": {"deck": "base:deck_veyra"}, "enemy": {"deck": "base:deck_kael"}})
	var bots = [AIPlayer.new("aggressive"), AIPlayer.new("control", "hard")]
	var steps = 0
	while g.phase != "over" and steps < 3000 and g.error == "":
		steps += 1
		var who = g.priority
		if g.phase == "mulligan":
			who = 0 if not g.players[0]["mulligan_done"] else 1
		elif not g.choices.is_empty():
			who = g.choices[0]["player"]
		if not g.apply(bots[who].choose(g, who)):
			check(false, "the bot's move was refused at step %d" % steps)
			break
	check(g.error == "" and g.phase == "over", "two bots finish a rules 3 battle (%d moves, %s)" % [steps, g.error])
	completed = true

func test_copied_spell_keeps_every_target():
	for rules in [1, 3]:
		var g = _game(rules)
		runner.put(g, 0, "base:echo_scribe")
		var a = runner.put(g, 1, "base:recruit")
		var b = runner.put(g, 1, "base:recruit")
		a["health"] = 10
		b["health"] = 10
		g.players[0]["hand"] = ["base:forked_ember"]
		check(g.apply({"type": "play", "player": 0, "index": 0, "targets": [a["uid"], b["uid"]]}), "two targets")
		check(g.apply({"type": "pass", "player": 1}), "resolves")
		if rules == 3:
			check(a["damage"] == 4 and b["damage"] == 4, "rules 3: the copy hits both picks again (%d, %d)" % [a["damage"], b["damage"]])
		else:
			check(a["damage"] == 4 and b["damage"] == 2, "rules 1: the copy only had the first pick (%d, %d)" % [a["damage"], b["damage"]])
	completed = true

func test_copy_drops_a_pick_that_is_gone():
	var g = _game()
	runner.put(g, 0, "base:echo_scribe")
	var a = runner.put(g, 1, "base:recruit")
	var b = runner.put(g, 1, "base:recruit")
	a["health"] = 10
	g.players[0]["hand"] = ["base:forked_ember"]
	check(g.apply({"type": "play", "player": 0, "index": 0, "targets": [a["uid"], b["uid"]]}), "two targets")
	check(g.apply({"type": "pass", "player": 1}), "resolves")
	check(g.find_unit(b["uid"]) == null and a["damage"] == 4, "the dead pick drops out, the living one is hit again")
	check(g.error == "", "no engine error: " + g.error)
	completed = true

func _chain(g):
	g.players[1]["nexus"] = 2
	g.events.append({"ability": {"trigger": "round_start", "effects": [{"op": "damage", "target": "enemy_nexus", "amount": 2}]}, "ctx": {"player": 0, "source": -1}, "key": "t:0"})
	g.events.append({"ability": {"trigger": "round_start", "effects": [{"op": "heal", "target": "own_nexus", "amount": 5}]}, "ctx": {"player": 1, "source": -1}, "key": "t:1"})
	g._resolve_events()

func test_a_nexus_at_0_ends_the_game_mid_chain():
	var g = _game()
	_chain(g)
	check(g.phase == "over" and g.winner == 0, "rules 3: the game ends before the heal (%s, %d)" % [g.phase, g.winner])
	var old = _game(1)
	_chain(old)
	check(old.phase != "over" and old.players[1]["nexus"] == 5, "rules 1: the later heal still saved it")
	completed = true

func test_unequip_back_to_hand():
	var g = _game()
	var u = runner.put(g, 1, "base:recruit")
	g.equip(u, "base:iron_edge")
	g.events.clear()
	check(g.power_of(u) == 4, "equipped: 2 + 2 Power")
	Effects.run(g, {"op": "unequip", "target": "chosen"}, {"player": 0, "source": -1, "target": u["uid"]})
	check(u["equip"] == "" and g.power_of(u) == 2, "the equipment is off and its Power gone")
	check(g.players[1]["hand"] == ["base:iron_edge"], "it went back to its owner's hand")
	completed = true

func test_unequip_destroy_and_steal():
	var g = _game()
	var u = runner.put(g, 1, "base:recruit")
	g.equip(u, "base:iron_edge")
	Effects.run(g, {"op": "unequip", "target": "chosen", "into": "destroy"}, {"player": 0, "source": -1, "target": u["uid"]})
	check(u["equip"] == "" and g.players[1]["hand"].is_empty() and g.players[0]["hand"].is_empty(), "destroyed: in nobody's hand")
	g.equip(u, "base:iron_edge")
	Effects.run(g, {"op": "unequip", "target": "chosen", "into": "steal"}, {"player": 0, "source": -1, "target": u["uid"]})
	check(u["equip"] == "" and g.players[0]["hand"] == ["base:iron_edge"], "stolen: in the caster's hand")
	Effects.run(g, {"op": "unequip", "target": "chosen"}, {"player": 0, "source": -1, "target": u["uid"]})
	check(g.error == "" and g.players[0]["hand"] == ["base:iron_edge"], "nothing to take off is harmless")
	completed = true

func test_unequip_can_kill_through_lost_health():
	var g = _game()
	var u = runner.put(g, 1, "base:recruit")
	g.equip(u, "base:oath_plate")
	var gives = g.equip_bonus(u, "health")
	check(gives > 0, "Oath Plate gives Health")
	u["damage"] = u["health"] + gives - 1
	Effects.run(g, {"op": "unequip", "target": "chosen", "into": "destroy"}, {"player": 0, "source": -1, "target": u["uid"]})
	g._settle()
	check(g.find_unit(u["uid"]) == null, "a unit kept alive by its equipment's Health dies without it")
	completed = true

func test_equipped_target_kinds():
	var g = _game()
	var bare = runner.put(g, 1, "base:recruit")
	var armed = runner.put(g, 1, "base:recruit")
	var mine = runner.put(g, 0, "base:recruit")
	g.equip(armed, "base:iron_edge")
	g.equip(mine, "base:iron_edge")
	check(g._options_for(0, "enemy_equipped_unit") == [armed["uid"]], "enemy units with equipment only")
	check(g._options_for(0, "ally_equipped_unit") == [mine["uid"]], "allies with equipment only")
	check(g._options_for(0, "any_equipped_unit").size() == 2 and not g._options_for(0, "any_equipped_unit").has(bare["uid"]), "either side")
	completed = true

func test_ai_values_disarming_an_enemy():
	var g = _game()
	var foe = runner.put(g, 1, "base:recruit")
	g.equip(foe, "base:iron_edge")
	var ai = AIPlayer.new("midrange")
	ai._prepare(g, 0)
	var good = ai._score_effect(g, 0, {"op": "unequip", "target": "chosen"}, foe["uid"])
	check(good > 0.0, "taking an enemy's equipment off scores well: %s" % good)
	completed = true

func test_summon_places_a_landmark():
	var g = _game()
	Effects.run(g, {"op": "summon", "card": "base:pyre"}, {"player": 0, "source": -1})
	check(g.players[0]["landmarks"].size() == 1 and g.players[0]["landmarks"][0]["card"] == "base:pyre", "a summoned landmark is placed")
	check(g.players[0]["landmarks"][0]["countdown"] == 2, "with its countdown")
	Effects.run(g, {"op": "summon", "card": "base:pyre", "side": "enemy"}, {"player": 0, "source": -1})
	check(g.players[1]["landmarks"].size() == 1, "on the enemy side too")
	completed = true

func test_spells_cast_round_counter():
	var g = _game()
	var foe = runner.put(g, 1, "base:recruit")
	foe["health"] = 10
	g.players[0]["hand"] = ["base:spark", "base:spark"]
	check(g.apply({"type": "play", "player": 0, "index": 0, "target": foe["uid"]}), "spark 1")
	check(g.apply({"type": "play", "player": 0, "index": 0, "target": foe["uid"]}), "spark 2")
	check(int(g.players[0]["counters"].get("spells_cast_round", 0)) == 2, "two spells this round")
	g.apply({"type": "pass", "player": 0})
	g.apply({"type": "pass", "player": 1})
	check(int(g.players[0]["counters"].get("spells_cast_round", 0)) == 0, "the count starts again next round")
	check(int(g.players[0]["counters"].get("spells_cast", 0)) == 2, "the game-long count stays")
	completed = true

func test_deck_view_sections():
	var g = _game()
	g.players[0]["deck"] = ["base:bolt", "base:recruit", "base:spark", "base:recruit"]
	g.players[1]["deck"] = ["base:echo_scribe"]
	g.players[0]["hand"] = ["base:recruit"]
	check(g.apply({"type": "play", "player": 0, "index": 0}), "played a unit")
	var s = DeckViewer.sections(g, 0)
	var by = {}
	for x in s:
		by[x["key"]] = x
	check(by["deck"]["cards"] == [["base:recruit", 2], ["base:spark", 1], ["base:bolt", 1]], "your deck grouped, cheapest first: %s" % str(by["deck"]["cards"]))
	check(str(by["deck"]["title"]).contains("4 LEFT"), "with how many are left")
	check(by["played"]["cards"] == [["base:recruit", 1]], "what you played")
	check(str(by["enemy_deck"]["note"]).contains("1 cards left") and by["enemy_deck"]["cards"].is_empty(), "the enemy deck shows only its size")
	for x in s:
		check(not x["cards"].any(func(pair): return pair[0] == "base:echo_scribe"), "the enemy's deck contents stay hidden (%s)" % x["key"])
	var u = g.players[0]["board"][0]
	u["doomed"] = true
	g._settle()
	var fallen = DeckViewer.sections(g, 0).filter(func(x): return x["key"] == "fallen")
	check(fallen.size() == 1 and fallen[0]["cards"] == [["base:recruit", 1]], "a fallen unit shows in your graveyard")
	completed = true

func test_deck_view_panel_opens_from_the_pile():
	var ui = make_ui(31)
	check(not ui.screen_root.find_children("DeckPile0", "", true, false).is_empty(), "your deck pile is named and tappable")
	ui.toggle_deck_view()
	check(ui.deck_view_open and not ui.screen_root.find_children("DeckView", "", true, false).is_empty(), "the panel opens")
	ui.toggle_board_history()
	check(not ui.deck_view_open and ui.board_history_open, "History takes the panel's place")
	ui.toggle_deck_view()
	check(ui.deck_view_open and not ui.board_history_open, "and back")
	ui.start_game("base:enc_hours", 5)
	check(not ui.deck_view_open, "a new battle starts with it closed")
	ui.free()
	completed = true
