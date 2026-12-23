extends "res://tests/suite.gd"
# Keywords that pass on when a unit dies double their stacks with every death (Vrell's Hive). Unlimited, a swarm held
# billions of Brood stacks and a Round End never finished (found by a bot run, 2026-12-23).

func test_stacks_that_double_with_every_death_stop_at_a_limit():
	var game = make_game()
	game.round_num = 3
	var u = game.summon(0, "base:recruit")
	for i in range(80):   # what 80 deaths in a chain pass on
		game.inherit(u, ["brood"], {"brood": game.stacks_of(u, "brood") + 1})
	check(game.stacks_of(u, "brood") == Combat.MAX_STACKS, "the stacks stop at the limit: %d" % game.stacks_of(u, "brood"))
	u["damage"] = 99
	var start = Time.get_ticks_msec()
	game._check_deaths()
	game._resolve_events()
	check(Time.get_ticks_msec() - start < 5000, "its death is over at once")
	check(game.players[0]["board"].size() == Combat.MAX_BOARD, "and fills the board with Broodlings: %d" % game.players[0]["board"].size())
	check(game.error == "", "no engine error: " + game.error)
	completed = true
