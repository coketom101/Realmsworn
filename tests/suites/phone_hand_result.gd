extends "res://tests/suite.gd"
# 0.40 phone playtest fixes (Thomas, 2026-12-06): hand cards readable at a glance (name ribbons, spells marked by
# speed), a tap on a hand card with the touch layout opens the full card with PLAY, the result screen fills the
# screen with its feats in their own row, and open adventure stops are entered without a box first.
const HandPeek = preload("res://src/ui/hand_peek.gd")
const TableMoments = preload("res://src/ui/table_moments.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")
const SettingsModel = preload("res://src/ui/settings_model.gd")
const AdventureFeel = preload("res://src/ui/adventure_feel.gd")

func _hand_ui(ids):
	var ui = make_ui(21)
	ui._on_confirm_mulligan()
	ui.game.players[ui.ME]["hand"] = ids
	ui.game.players[ui.ME]["mana"] = 10
	ui.game.players[ui.ME]["gems"] = 10
	ui.game.phase = "main"
	ui.game.priority = ui.ME
	ui._refresh()
	return ui

func test_hand_cards_say_what_they_are():
	check(HandPeek.kind_of({"type": "unit"}) == "unit" and HandPeek.kind_of({"type": "unit", "kind": "champion"}) == "unit", "units and champions")
	check(HandPeek.kind_of({"type": "spell", "speed": "burst"}) == "burst", "a spell by its speed")
	check(HandPeek.kind_of({"type": "spell", "subtitle": "Fast spell"}) == "fast", "or by the screen's subtitle")
	check(HandPeek.kind_of({"type": "spell"}) == "slow", "a spell without a speed is slow")
	check(HandPeek.tag_of({"type": "spell", "speed": "focus"}) == "FOCUS SPELL" and HandPeek.tag_of({"type": "landmark"}) == "LANDMARK", "tags")
	check(HandPeek.tag_of({"type": "unit"}) == "", "units carry no tag")
	var ui = _hand_ui(["base:knight_errant", "base:spark", "base:iron_edge"])
	check(ui.hand_widgets.size() == 3, "three cards in hand")
	var peeks = []
	for w in ui.hand_widgets:
		peeks.append(w.get_node_or_null("HandPeek"))
	check(peeks.all(func(p): return p != null), "every hand card names itself on the part that shows")
	check(peeks[1] != null and HandPeek.kind_of(peeks[1].info) == "burst", "the spell is marked as a Burst spell (%s)" % [peeks[1].info.get("subtitle", "") if peeks[1] != null else ""])
	var step = ui.hand_widgets[1].position.x - ui.hand_widgets[0].position.x
	check(peeks[0] != null and is_equal_approx(peeks[0].room, min(step + 4.0, ui.hand_widgets[0].size.x)) and is_equal_approx(peeks[2].room, ui.hand_widgets[2].size.x),
		"the name fits the part not covered by the next card (a card with room, and the last, have all of it)")
	var font = ThemeDB.fallback_font
	var fitted = HandPeek.fit_name(font, "A Very Long Card Name Indeed That Runs On", 60.0)
	check(fitted[1] >= HandPeek.MIN_SIZE and font.get_string_size(fitted[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fitted[1]).x <= 60.0, "a long name shrinks, then is cut: %s" % [fitted])
	ui.hand_widgets[0]._hover(true)
	check(not peeks[0].visible, "a lifted card shows whole, without the ribbon")
	ui.hand_widgets[0]._hover(false)
	check(peeks[0].visible, "and gets it back when it settles")
	ui.free()
	completed = true

func test_tapping_a_hand_card_on_a_phone():
	var ui = _hand_ui(["base:knight_errant", "base:recruit"])
	var hand_before = ui.game.players[ui.ME]["hand"].size()
	# a mouse click plays the card as before
	ui._on_hand(1)
	check(ui.game.players[ui.ME]["hand"].size() == hand_before - 1 and ui.card_zoom == null, "a click plays the card")
	ui.free()
	ui = _hand_ui(["base:knight_errant", "base:recruit"])
	UITheme.touch = true
	check(SettingsModel.value({}, "hand_tap") == "details", "a tap shows the card by default")
	ui._on_hand(1)
	check(ui.card_zoom != null and ui.game.players[ui.ME]["hand"].size() == 2, "a tap opens the full card and plays nothing")
	var go = ui.card_zoom.find_child("ZoomAction", true, false) if ui.card_zoom != null else null
	check(go != null and go.text == "PLAY", "with a PLAY button")
	if go != null:
		go.pressed.emit()
	check(ui.card_zoom == null and ui.game.players[ui.ME]["hand"].size() == 1, "PLAY closes it and plays the card")
	# a card you can't play now: the view has no PLAY
	ui.game.players[ui.ME]["mana"] = 0
	ui._refresh()
	ui._on_hand(0)
	check(ui.card_zoom != null and ui.card_zoom.find_child("ZoomAction", true, false) == null, "a card you can't afford opens without PLAY")
	ui.close_card_zoom()
	# Settings > Controls "Tapping a card in your hand": Play the card
	ui.profile["settings"]["hand_tap"] = "play"
	ui.game.players[ui.ME]["mana"] = 10
	ui.game.priority = ui.ME   # (the enemy had priority after your play)
	ui._on_hand(0)
	check(ui.card_zoom == null and not ui.game.players[ui.ME]["hand"].has("base:knight_errant"), "set to play, a tap plays as a click does (%s %s %s)" % [ui.message, ui.game.players[ui.ME]["hand"], ui.game.phase])
	UITheme.touch = false
	ui.free()
	completed = true

func test_opening_hand_taps_still_swap():
	var ui = make_ui(21)
	UITheme.touch = true
	ui._on_hand(0)
	check(ui.mulligan_pick == [0] and ui.card_zoom == null, "in the opening hand a tap marks the card to swap")
	UITheme.touch = false
	ui.free()
	completed = true

func test_result_screen_fills_the_screen():
	var spot = TableMoments.ResultScreen.layout(Vector2(1778, 800), 2)
	check(spot["buttons_y"] + 50 < 800 * 0.75, "crest, title, line, feats and buttons fit the top three quarters of a phone: %s" % [spot])
	check(spot["feats_y"] > spot["line_y"] and spot["buttons_y"] >= spot["feats_y"] + spot["feat_h"], "feats sit in their own row under the line, the buttons under them")
	var g = make_game()
	g.phase = "over"
	g.winner = 0
	check(TableMoments.result_of(g, 0)["feats"].any(func(f): return f["text"] == "FLAWLESS"), "a win without Nexus damage is FLAWLESS")
	g.players[0]["nexus_lost"] = 3
	check(TableMoments.result_of(g, 0)["feats"].is_empty(), "with damage it is not")
	var ui = make_ui(21)
	ui._on_confirm_mulligan()
	ui.game.phase = "over"
	ui.game.winner = ui.ME
	ui._refresh()
	var screen = ui.result_banner
	check(screen != null and screen.size.x >= 1280 and screen.position.x <= 0 and screen.position.y <= 0, "the veil covers the whole screen, edge margins too: %s %s" % [screen.position, screen.size] if screen != null else "no screen")
	var buttons = screen.find_child("ResultButtons", true, false) if screen != null else null
	check(buttons != null and buttons.get_child_count() == 2, "its own buttons: the way on and Main menu")
	check(buttons != null and buttons.get_child(0).text == "AGAIN" and buttons.get_child(1).text == "MAIN MENU", "AGAIN, MAIN MENU")
	check(screen.mouse_filter == Control.MOUSE_FILTER_IGNORE and buttons.get_child(0).mouse_filter == Control.MOUSE_FILTER_STOP, "only the buttons take clicks")
	# a callout from the last move goes into the feats row and stays there when the screen is drawn again
	screen.add_feat("DOUBLE KILL")
	screen.add_feat("DOUBLE KILL")
	check(screen.feats.filter(func(f): return f["text"] == "DOUBLE KILL").size() == 1, "a feat is listed once")
	ui._refresh()
	check(ui.result_banner != screen and ui.result_banner.feats.any(func(f): return f["text"] == "DOUBLE KILL"), "and is still there after a redraw")
	ui.free()
	completed = true

func test_result_screen_in_a_run_says_continue():
	var ui = make_ui(21)
	ui.saves.delete_run(ui.PROFILE)
	ui.start_adventure("base:adv_ashen_road", "base:starter_orla", 316)
	var run = ui.run
	var acts = []
	ui.start_game("base:enc_hours", 21)
	ui.run = run   # a free battle start clears the run: stand in an adventure battle
	ui.game.phase = "over"
	ui.game.winner = ui.ME
	acts = ui.result_actions()
	check(acts.size() == 1 and acts[0][0] == "CONTINUE" and acts[0][2], "an adventure battle won: CONTINUE only (%s)" % [acts.map(func(a): return a[0])])
	ui.game.winner = 1 - ui.ME
	acts = ui.result_actions()
	check(acts.size() == 1 and acts[0][0] == "RESULTS", "lost: RESULTS")
	ui.saves.delete_run(ui.PROFILE)
	ui.free()
	completed = true

func test_open_stops_go_straight_in():
	var ui = make_ui(71)
	ui.saves.delete_run(ui.PROFILE)
	ui.start_adventure("base:adv_ashen_road", "base:starter_orla", 316)
	ui.show_run()
	var a = ui.adventure_ui
	check(SettingsModel.value({}, "stop_preview") == true, "the enemy panel before going in is on by default (Thomas, 2026-12-08)")
	var open = ui.run.available_nodes()
	if not open.is_empty() and not AdventureFeel.previews(ui.run.node(open[0])):
		a._on_node(open[0])
		if ui.run.state["status"] == "reward":
			a._on_reward(0)
		ui.show_run()
	var battle = ""
	for id in ui.run.available_nodes():
		if AdventureFeel.previews(ui.run.node(id)):
			battle = id
	check(battle != "", "an open battle on the road")
	if battle != "":
		ui.profile["settings"]["stop_preview"] = false   # Settings: battle details off (the enemy panel is the default since 2.6)
		a._on_stop(battle)
		check(a.stop_preview == null and ui.run.state["status"] == "combat", "with details off, tapping it starts the battle with no box first (%s)" % ui.run.state["status"])
		ui.profile["settings"].erase("stop_preview")
	ui.saves.delete_run(ui.PROFILE)
	ui.free()
	completed = true
