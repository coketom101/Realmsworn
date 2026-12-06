extends "res://tests/suite.gd"
# The battle History (2026-12-06, Thomas): what happened on the board, newest first, with card pictures.
const BoardHistory = preload("res://src/ui/board_history.gd")

func test_entries_from_a_move():
	var before = {"round": 2, "nexus": [20, 20], "units": {
		"u1": {"side": 0, "card": "base:recruit"}, "u2": {"side": 1, "card": "base:recruit"}}}
	var after = {"round": 2, "nexus": [20, 17], "units": {"u1": {"side": 0, "card": "base:recruit"}}}
	var events = [{"t": "play", "p": 0, "card": "base:bolt", "type": "spell"},
		{"t": "strike", "src": "u1", "nexus": 1, "amount": 2, "nx": 18},
		{"t": "strike", "src": "u1", "dst": "u2", "amount": 1, "hp": 0}]
	var out = BoardHistory.entries(db, before, after, events)
	var kinds = out.map(func(e): return e["kind"])
	check(kinds.has("play") and kinds.has("nexus") and kinds.has("strike") and kinds.has("died"), "plays, Nexus hits, strikes and deaths: %s" % str(kinds))
	var play = out.filter(func(e): return e["kind"] == "play")[0]
	check(play["side"] == 0 and play["card"] == "base:bolt" and BoardHistory.line(play).begins_with("You cast"), "a spell is cast by you")
	var died = out.filter(func(e): return e["kind"] == "died")[0]
	check(died["side"] == 1 and died["text"].begins_with("Enemy "), "the enemy unit died")
	var rest = out.filter(func(e): return e["kind"] == "nexus_change")
	check(rest.size() == 1 and rest[0]["text"] == "Enemy Nexus took 1", "Nexus damage no strike explains is its own line: %s" % str(rest))
	var next = BoardHistory.entries(db, after, {"round": 3, "nexus": [20, 17], "units": after["units"]}, [])
	check(next.size() == 1 and next[0]["kind"] == "round", "a new round is marked")
	check(BoardHistory.entries(db, {}, after, []).is_empty(), "nothing before the first snapshot")
	completed = true

func test_history_button_and_panel():
	var ui = make_ui(95)
	ui.start_game("base:enc_hours", 21)
	ui._on_confirm_mulligan()
	check(not ui.screen_root.find_children("HistoryButton", "", true, false).is_empty(), "the battle bar has a History button")
	var me = AIPlayer.new("aggressive")
	var foe = AIPlayer.new("aggressive")
	var k = 0
	while k < 300 and ui.game.phase != "over" and ui.game.round_num < 4:
		k += 1
		var who = ui.game.priority
		if ui.game.phase == "mulligan":
			who = ui.ME if not ui.game.players[ui.ME]["mulligan_done"] else ui.FOE
		ui.game.apply(me.choose(ui.game, ui.ME) if who == ui.ME else foe.choose(ui.game, ui.FOE))
		ui._record_board()
	check(ui.board_log.any(func(e): return e["kind"] == "play"), "plays are recorded")
	check(ui.board_log.all(func(e): return e.has("move") and e.has("round")), "entries keep their move and round")
	ui.toggle_board_history()
	var panels = ui.screen_root.get_parent().find_children("BattleHistory", "", true, false) if ui.screen_root.get_parent() != null else []
	if panels.is_empty():
		panels = ui.find_children("BattleHistory", "", true, false)
	check(not panels.is_empty() and panels[-1].visible, "the button opens the panel")
	check(not panels[-1].find_children("HistoryRow", "", true, false).is_empty(), "with a row per thing that happened")
	var with_card = panels[-1].find_children("HistoryRow", "", true, false).filter(func(r): return r.has_meta("zoom_card"))
	check(not with_card.is_empty(), "rows open their card")
	ui.toggle_board_history()
	check(not ui.board_history_open, "and closes it")
	ui.free()
	completed = true

func test_a_new_battle_starts_a_new_history():
	var ui = make_ui(96)
	ui.start_game("base:enc_hours", 21)
	ui.board_log = [{"round": 1, "side": 0, "card": "", "text": "x", "kind": "play", "move": 99}]
	ui.start_game("base:enc_hours", 22)
	ui._record_board()
	check(ui.board_log.is_empty(), "the old battle's lines are gone")
	ui.free()
	completed = true
