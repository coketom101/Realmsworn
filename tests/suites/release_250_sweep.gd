extends "res://tests/suite.gd"
# 2.5 release sweep (2026-12-08). Closing the game cleanly: a WorkerThreadPool task that is never waited on crashed Godot as it
# closed. The Codex index the home menu builds on a worker thread (codex_screen.prewarm) is picked up when it is done
# and waited for when the game closes (main._exit_tree -> codex_screen.finish_warm).
const CodexScreen = preload("res://src/ui/codex_screen.gd")

func test_codex_prewarm_task_is_always_waited_on():
	var ui = make_ui(6)
	var cs = CodexScreen.new(ui)
	cs.prewarm()
	check(cs._warm_task != -1, "the index build starts on a worker thread")
	cs.finish_warm()
	check(cs._warm_task == -1, "finish_warm waits for the task and lets it go")
	check(cs.codex != null, "and keeps the finished index for the first visit")
	cs.finish_warm()
	check(cs._warm_task == -1, "a second call does nothing")
	completed = true

func test_main_waits_for_the_codex_build_when_it_closes():
	var ui = make_ui(6)
	ui.menus.codex_screen = CodexScreen.new(ui)
	ui.menus.codex_screen.prewarm()
	ui._exit_tree()
	check(ui.menus.codex_screen._warm_task == -1, "main's _exit_tree waits for a running index build")
	completed = true

# Random play (monkey seed 927, phone) opened Battles > Play local with a deck picked earlier whose pack content was
# no longer loaded: the deck tile read db.decks[id] and the page broke. A stale pick now falls back to a random deck.
func test_play_local_forgets_a_deck_that_is_gone():
	var ui = make_ui(6)
	ui.menus.battles_tab = "local"
	ui.menus.show_battles()
	ui.menus.local.decks[0] = "beyond:no_such_deck"
	ui.menus.show_battles()
	check(ui.menus.local.decks[0] == "", "the missing deck falls back to a random one")
	check(_find(ui.screen_root, "Chosen0") != null, "and the side panel still shows its banner")
	completed = true

func _find(n, name) -> Variant:
	if n.name == name:
		return n
	for c in n.get_children():
		var f = _find(c, name)
		if f != null:
			return f
	return null
