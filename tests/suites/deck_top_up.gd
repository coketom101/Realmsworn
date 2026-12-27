extends "res://tests/suite.gd"
# 27 Dec 2026 (Thomas: "keep the players decks topped up at all times", and "i want the enemays still run out of cards").
# Combat rules 9: in every adventure battle your side has "top_up" 10, so an empty deck gets 10 cards of the deck you
# started with back every time, as soon as the last card is gone. The enemy has none and still loses to an empty deck.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const LairRun = AdventureRun.LairRun
const BattleFx = preload("res://src/ui/battle_fx.gd")
const DeckViewer = preload("res://src/ui/deck_viewer.gd")

func _filler(n, id = "base:recruit"):
	var out = []
	for i in range(n):
		out.append(id)
	return out

func _game(player_extra = {}, enemy_extra = {}, rules = -1):
	var g = Combat.new(db, 5)
	var config = {"rules": Combat.RULES if rules < 0 else rules, "player": {"cards": _filler(30), "spare_deck": 10, "top_up": 10},
		"enemy": {"cards": _filler(30)}}
	config["player"].merge(player_extra, true)
	config["enemy"].merge(enemy_extra, true)
	g.setup(config)
	g.apply({"type": "mulligan", "player": 0, "indices": []})
	g.apply({"type": "mulligan", "player": 1, "indices": []})
	return g

# Both sides pass until the round is over.
func _next_round(g):
	var now = g.round_num
	for i in range(12):
		if g.round_num != now or g.phase == "over":
			return
		g.apply({"type": "pass", "player": g.priority})

func test_every_adventure_battle_tops_your_deck_up():
	var run = AdventureRun.new(db)
	run.start("base:adv_ashen_road", "base:champ_veyra", 11)
	run.state["node"] = "a1"
	run.state["status"] = "combat"
	run.state["combat"] = {"seed": 5, "history": []}
	var cfg = run.encounter_config()
	check(int(cfg["player"].get("top_up", 0)) == AdventureRun.TOP_UP, "a new battle tops your deck up")
	check(int(cfg["enemy"].get("top_up", 0)) == 0 and int(cfg["enemy"].get("spare_deck", 0)) == 0, "the enemy gets nothing")
	run.state["combat"] = {"seed": 5, "history": [{"type": "pass", "player": 0}], "rules": 8}
	cfg = run.encounter_config()
	check(int(cfg["player"].get("top_up", 0)) == 0 and int(cfg["player"]["spare_deck"]) == AdventureRun.SPARE_DECK, "a battle saved under rules 8 keeps its one spare deck")
	completed = true

func test_it_fills_up_every_time():
	var g = _game()
	for i in range(3):
		g.players[0]["deck"] = []
		g.round_num += 1
		g.draw_card(0)
		check(not g.players[0]["decked"] and g.players[0]["deck"].size() == 9, "time %d: 10 came back and one was drawn (%d left)" % [i + 1, g.players[0]["deck"].size()])
	check(int(g.players[0]["refills"]) == 3, "three times in one battle")
	# under rules 8 the same set-up fills up once
	var old = _game({}, {}, 8)
	old.players[0]["deck"] = []
	old.draw_card(0)
	old.players[0]["deck"] = []
	old.draw_card(0)
	check(old.players[0]["decked"] and not old.never_dry(0), "rules 8: once, then an empty deck loses")
	completed = true

func test_the_pile_is_full_again_as_soon_as_the_last_card_is_gone():
	var g = _game()
	g.players[0]["deck"] = _filler(1)
	g.players[0]["hand"] = []
	g.fx.clear()
	_next_round(g)
	check(g.round_num == 2 and g.players[0]["hand"].size() == 1, "round 2 drew the last card")
	check(g.players[0]["deck"].size() == 10, "and the deck holds 10 again at once (%d)" % g.players[0]["deck"].size())
	completed = true

func test_you_never_lose_to_an_empty_deck_and_the_enemy_does():
	var g = _game()
	g.players[0]["deck"] = _filler(2)
	g.players[1]["deck"] = _filler(14)
	for i in range(30):
		if g.phase == "over":
			break
		g.players[0]["hand"] = []
		g.players[1]["hand"] = []
		_next_round(g)
	check(g.phase == "over" and g.winner == 0, "passing for 15 rounds: the enemy ran out of cards (winner %d, round %d)" % [g.winner, g.round_num])
	check(g.players[1]["decked"] and not g.players[0]["decked"], "only the enemy was decked")
	completed = true

func test_a_chain_of_draws_still_ends():
	var g = _game()
	for i in range(200):
		g.draw_card(0)
	check(int(g.players[0]["refills"]) == Combat.TOP_UPS_A_ROUND, "at most %d times a round (%d)" % [Combat.TOP_UPS_A_ROUND, int(g.players[0]["refills"])])
	check(not g.players[0]["decked"], "a draw that finds nothing costs nothing")
	g.apply({"type": "pass", "player": g.priority})
	check(g.phase != "over", "the battle goes on")
	_next_round(g)
	check(g.players[0]["deck"].size() > 0, "and next round there are cards again")
	completed = true

func test_your_champion_comes_back_as_its_spell_while_it_is_in_play():
	var g = _game({"cards": _filler(6) + ["base:veyra", "base:veyra", "base:veyra"]})
	g.players[0]["hand"] = ["base:veyra"]
	g.players[0]["gems"] = 10
	g.players[0]["mana"] = 10
	g.priority = 0
	check(g.apply({"type": "play", "player": 0, "index": 0}), "Veyra is played: %s" % g.error)
	g.players[0]["deck"] = []
	g.apply({"type": "pass", "player": g.priority})
	check(g.players[0]["deck"].size() >= 8, "the deck is full again (%d)" % g.players[0]["deck"].size())
	check(not g.players[0]["deck"].has("base:veyra"), "no second Veyra in it while she is in play")
	completed = true

func test_a_boss_you_play_has_it_and_the_heroes_do_not():
	var run = AdventureRun.new(db)
	LairRun.begin(run, "iron_warden", 1, 1, 1, 5)
	LairRun.face(run)
	var cfg = run.encounter_config()
	check(int(cfg["player"].get("top_up", 0)) > 0 and int(cfg["enemy"].get("top_up", 0)) == 0, "your boss's deck fills up, the heroes' runs out")
	completed = true

func test_the_ai_knows_whose_deck_is_endless():
	var g = _game()
	g.players[0]["deck"] = _filler(2)
	g.players[1]["deck"] = _filler(2)
	check(AIPlayer.cards_left(g, 0) == AIPlayer.ENDLESS and AIPlayer.cards_left(g, 1) == 2, "yours never runs out, the enemy's does")
	completed = true

func test_it_shows():
	var g = _game()
	var before = BattleFx.snapshot(g)
	g.fx.clear()
	g.players[0]["deck"] = []
	g.draw_card(0)
	var steps = BattleFx.plan(before, BattleFx.snapshot(g), g.fx, "full")
	var piles = steps.filter(func(s): return s["anim"] == "pile" and s["how"] == "top_up")
	check(piles.size() == 1 and int(piles[0]["n"]) == 10 and int(piles[0]["side"]) == 0, "cards fly into your deck once, ten of them")
	before = BattleFx.snapshot(g)
	g.players[0]["deck"] = _filler(1)
	g.fx.clear()
	_next_round(g)
	piles = BattleFx.plan(before, BattleFx.snapshot(g), g.fx, "full").filter(func(s): return s["anim"] == "pile" and s["how"] == "top_up")
	check(piles.size() == 1 and float(piles[0]["at"]) >= BattleFx.ROUND_BANNER, "at Round Start they come after the round banner")
	check(str(DeckViewer.sections(g, 0, "draw")[0]["note"]).contains("never runs out"), "the deck view says so")
	check(not str(DeckViewer.sections(_game({"top_up": 0}), 0, "draw")[0]["note"]).contains("never runs out"), "and only where it holds")
	completed = true
