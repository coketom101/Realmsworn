extends "res://tests/suite.gd"
# The answer window (src/ui/answer_window.gd) and the deck & discard view's tabs and discard pile
# (src/ui/deck_viewer.gd, Combat players[p]["grave"]); Thomas, 2026-12-10.
const Effects = preload("res://src/engine/effects.gd")
const AnswerWindow = preload("res://src/ui/answer_window.gd")
const DeckViewer = preload("res://src/ui/deck_viewer.gd")

func _game():
	var g = Combat.new(db, 7)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	g.setup({"rules": Combat.RULES, "player": {"cards": filler}, "enemy": {"cards": filler}})
	g.apply({"type": "mulligan", "player": 0, "indices": []})
	g.apply({"type": "mulligan", "player": 1, "indices": []})
	for pl in g.players:
		pl["hand"] = []
		pl["gems"] = 10
		pl["mana"] = 10
	return g

func _graves(g, p) -> Array:
	return g.players[p]["grave"].map(func(e): return [e["card"], e["how"]])

func test_answer_window_on_an_enemy_spell():
	var g = _game()
	var mine = runner.put(g, 0, "base:recruit")
	mine["health"] = 9
	g.priority = 1
	g.players[1]["hand"] = ["base:bolt"]
	check(g.apply({"type": "play", "player": 1, "index": 0, "target": mine["uid"]}), "the enemy casts a fast spell")
	check(g.priority == 0 and not g.stack.is_empty(), "you have priority with the spell waiting")
	var s = AnswerWindow.state(g, 0)
	check(s.get("kind", "") == "spell" and s["title"] == "ENEMY CASTS " + str(g.card("base:bolt")["name"]).to_upper(), "it names the enemy's spell: %s" % str(s))
	check(str(s["line"]).contains("At your " + str(g.card(mine["card"])["name"])), "and its target: %s" % s["line"])
	check(int(s["answers"]) == 0 and str(s["line"]).contains("Nothing"), "no answer in an empty hand")
	g.players[0]["hand"] = ["base:spark", "base:spark", "base:recruit"]
	s = AnswerWindow.state(g, 0)
	check(int(s["answers"]) == 2, "two Sparks can answer, a unit can't: %s" % s["answers"])
	check(AnswerWindow.state(g, 1).is_empty(), "nothing for the side without priority")
	completed = true

func test_answer_window_when_attacked_blocked_and_before_the_fight():
	var g = _game()
	var a = runner.put(g, 1, "base:recruit")
	runner.put(g, 0, "base:recruit")
	g.priority = 1
	g.players[1]["attack_token"] = true
	check(g.apply({"type": "attack", "player": 1, "attackers": [{"attacker": a["uid"]}]}), "the enemy attacks")
	check(AnswerWindow.state(g, 0).get("kind", "") == "attack", "ENEMY ATTACKS while you choose blocks")
	check(g.apply({"type": "block", "player": 0, "blocks": {}}), "no blocks")
	check(AnswerWindow.state(g, 0).is_empty(), "nothing while the attacker decides")
	g.priority = 0   # as after an enemy trick resolved in the fight
	check(AnswerWindow.state(g, 0).get("kind", "") == "fight", "BEFORE THE FIGHT once you may answer again")
	var h = _game()
	var mine = runner.put(h, 0, "base:recruit")
	var theirs = runner.put(h, 1, "base:recruit")
	check(h.apply({"type": "attack", "player": 0, "attackers": [{"attacker": mine["uid"]}]}), "you attack")
	check(h.apply({"type": "block", "player": 1, "blocks": {str(mine["uid"]): theirs["uid"]}}), "the enemy blocks")
	var s = AnswerWindow.state(h, 0)
	check(s.get("kind", "") == "blocked" and s["title"] == "ENEMY BLOCKED", "ENEMY BLOCKED with your trick window: %s" % str(s))
	completed = true

func test_answer_window_nexus_target_text():
	var g = _game()
	check(AnswerWindow.target_text(g, 0, Combat.nexus_id(0)) == "At your Nexus", "a pick of your Nexus")
	check(AnswerWindow.target_text(g, 0, -1) == "", "no target, no words")
	completed = true

func test_auto_pass_and_the_answer_window_modes():
	var ui = make_ui(17)
	var g = ui.game
	g.phase = "main"
	var mine = runner.put(g, 0, "base:recruit")
	g.players[0]["hand"] = []
	g.players[0]["attack_token"] = false
	g.stack.append({"player": 1, "card": "base:bolt", "target": mine["uid"], "targets": [mine["uid"]]})
	g.priority = 0
	ui._refresh()
	check(not ui.screen_root.find_children("AnswerWindow", "", true, false).is_empty(), "the window is drawn")
	check(ui.answer_window_mode() == "auto", "When I can answer by default")
	check(ui._auto_pass_due(), "auto: with no answer Auto pass still passes")
	check(ui.answer_pause_due(), "after a look at the enemy's spell first")
	ui.answer_pause_step = g.history.size()
	check(not ui.answer_pause_due(), "once per move")
	ui.answer_pause_step = -1
	ui.profile["settings"]["answer_window"] = "off"
	check(ui._auto_pass_due() and not ui.answer_pause_due(), "off: no look, passed at once")
	ui.profile["settings"]["answer_window"] = "always"
	check(not ui._auto_pass_due(), "always: the battle waits for you")
	ui.profile["settings"]["answer_window"] = "auto"
	ui.profile["settings"]["effects"] = "off"
	check(not ui.answer_pause_due(), "no look with battle effects off")
	ui.free()
	completed = true

func test_discard_pile_records_cards_leaving_play():
	var g = _game()
	var mine = runner.put(g, 0, "base:recruit")
	mine["health"] = 9
	g.players[0]["hand"] = ["base:spark", "base:bolt", "base:recruit"]
	check(g.apply({"type": "play", "player": 0, "index": 0, "target": mine["uid"]}), "a burst spell")
	check(_graves(g, 0) == [["base:spark", "cast"]], "a cast spell goes to the discard pile: %s" % str(_graves(g, 0)))
	g.discard(0, 1, "costliest")
	check(_graves(g, 0)[1] == ["base:bolt", "discard"], "a discarded card")
	g.players[0]["deck"] = ["base:spark", "base:bolt", "base:recruit"]
	g.toss(0, 1)
	check(_graves(g, 0)[2] == ["base:recruit", "toss"], "a tossed card")
	Effects.run_list(g, [{"op": "mill", "amount": 1, "side": "enemy"}], {"player": 1, "source": -1})
	check(_graves(g, 0)[3] == ["base:spark", "mill"], "a milled card, on the deck owner's pile: %s" % str(_graves(g, 0)))
	g.stack.append({"player": 1, "card": "base:bolt", "target": mine["uid"], "targets": [mine["uid"]]})
	check(g.unweave(0), "an enemy spell unwoven")
	check(_graves(g, 1) == [["base:bolt", "countered"]], "the countered spell goes to its caster's pile")
	var copy = g.clone()
	check(copy.players[0]["grave"].size() == 4, "a copy keeps the pile")
	completed = true

func test_deck_view_tabs():
	var g = _game()
	g.players[0]["deck"] = ["base:bolt", "base:recruit"]
	g.players[1]["deck"] = ["base:echo_scribe"]
	g.to_grave(0, "base:spark", "cast")
	g.to_grave(0, "base:recruit", "discard")
	g.players[0]["dead"].append("base:recruit")
	g.to_grave(1, "base:bolt", "cast")
	var draw = DeckViewer.sections(g, 0, "draw")
	check(draw.size() == 1 and draw[0]["key"] == "deck" and draw[0]["cards"].size() == 2, "the draw tab: your deck only")
	var by = {}
	for s in DeckViewer.sections(g, 0, "discard"):
		by[s["key"]] = s
	check(by["cast"]["cards"] == [["base:spark", 1]] and by["fallen"]["cards"] == [["base:recruit", 1]] and by["discarded"]["cards"] == [["base:recruit", 1]], "the discard tab: spells cast, fallen units, discards")
	check(by.has("played"), "and what you played")
	var enemy = {}
	for s in DeckViewer.sections(g, 0, "enemy"):
		enemy[s["key"]] = s
		check(not s["cards"].any(func(pair): return pair[0] == "base:echo_scribe"), "the enemy deck stays hidden (%s)" % s["key"])
	check(enemy["enemy_cast"]["cards"] == [["base:bolt", 1]], "the enemy's discard pile")
	check(str(enemy["enemy_deck"]["note"]).contains("1 cards left"), "the enemy's deck only as a count")
	check(DeckViewer.tab_count(g, 0, "draw") == 2 and DeckViewer.tab_count(g, 0, "discard") == 3 and DeckViewer.tab_count(g, 0, "enemy") == 1, "tab counts")
	completed = true

func test_deck_view_opens_on_tabs():
	var ui = make_ui(23)
	check(not ui.screen_root.find_children("DeckViewButton", "", true, false).is_empty(), "the cards icon is on the battle bar")
	ui.game.to_grave(0, "base:spark", "cast")
	ui._refresh()
	check(not ui.screen_root.find_children("DiscardCount0", "", true, false).is_empty(), "the discard count shows under your pile")
	ui.toggle_deck_view("discard")
	check(ui.deck_view_open and ui.deck_view_tab == "discard", "opened on the discard tab")
	var tab = ui.screen_root.find_children("DeckViewTab_discard", "", true, false)
	check(not tab.is_empty() and tab[0].text == "DISCARD 1", "its tab shows the count")
	ui.toggle_deck_view("enemy")
	check(ui.deck_view_open and ui.deck_view_tab == "enemy", "another pile switches tabs")
	ui.toggle_deck_view("enemy")
	check(not ui.deck_view_open, "the same pile again closes it")
	ui.set_deck_view_tab("draw")
	check(ui.deck_view_tab == "draw", "tabs switch")
	ui.free()
	completed = true
