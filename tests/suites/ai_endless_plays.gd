extends "res://tests/suite.gd"
# The AI never goes round in circles (2026-12-25, found by the champion rating runs): a free unit and a free recall, cast
# for each other without end, kept one battle going forever. After AIPlayer.MAX_PLAYS cards in a round it plays no more.

func test_a_free_loop_ends():
	db.cards["looptest:unit"] = {"id": "looptest:unit", "name": "Loop Runner", "type": "unit", "cost": 0, "power": 2,
		"health": 2, "keywords": [], "text": "", "abilities": []}
	for level in AIPlayer.DIFFICULTIES:
		var g = make_game()
		g.players[0]["hand"] = ["looptest:unit"]
		var bot = AIPlayer.new("midrange", level)
		check(not bot._play_actions(g, 0).is_empty(), "%s: a free unit can be played" % level)
		g.players[0]["counters"]["cards_played_round"] = AIPlayer.MAX_PLAYS
		check(bot._play_actions(g, 0).is_empty(), "%s: no more cards after %d in one round" % [level, AIPlayer.MAX_PLAYS])
		var act = bot.choose(g, 0)
		check(str(act.get("type", "")) != "play", "%s: it attacks or passes instead" % level)
		check(g.apply(act), "%s: and the battle goes on" % level)
	db.cards.erase("looptest:unit")
	completed = true
