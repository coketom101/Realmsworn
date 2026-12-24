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

# A battle that started while the index was being built made derived cards, and the walk over the card table on the
# other thread ran off its end: the whole game closed (test bot, 2026-12-24). The build reads a copy of the tables.
func test_the_codex_build_reads_tables_of_its_own():
	var ui = make_ui(6)
	var still = ui.db.snapshot()
	check(still.cards.size() == ui.db.cards.size() and still.content_key == ui.db.content_key, "the copy holds the same content")
	check(not is_same(still.cards, ui.db.cards) and not is_same(still.powers, ui.db.powers) and not is_same(still.relics, ui.db.relics), "in tables of its own")
	var id = ui.db.content_card_ids()[0]
	check(is_same(still.cards[id], ui.db.cards[id]), "with the same entries (nothing is copied twice)")
	ui.db.cards["base:made_later@x"] = ui.db.cards[id]
	check(not still.cards.has("base:made_later@x"), "a card made in a battle never reaches the copy")
	ui.db.cards.erase("base:made_later@x")
	var cs = CodexScreen.new(ui)
	cs.prewarm()
	cs.finish_warm()
	check(is_same(cs.codex.db, ui.db) and is_same(cs.codex.lib.db, ui.db), "the finished index then reads the live content")
	check(cs.codex.entries("champions").size() == ui.db.champions.size(), "and lists it")
	completed = true
