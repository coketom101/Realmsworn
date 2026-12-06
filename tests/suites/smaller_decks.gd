extends "res://tests/suite.gd"
# Smaller starting decks (overhaul Phase 2, tools/smaller_decks.py): every champion's starting deck holds about 20
# cards, and the cards cut from it ("reward_cards" on the champion) come back in that champion's card offers.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const ADV = "base:adv_ashen_road"

func test_starting_decks_are_small():
	var d = runner.bundled_db()
	var big = []
	for cid in d.champions:
		var deck = d.decks[d.champions[cid]["starter_deck"]]["cards"]
		var n = 0
		for id in deck:
			n += int(deck[id])
		if n > 23:
			big.append("%s %d" % [cid, n])
	check(big.is_empty(), "every starting deck holds about 20 cards: %s" % [big])
	completed = true

func test_reward_cards_join_that_champions_runs():
	var d = CardDB.new()
	d.load_pack("res://content/base")
	var cut = d.champions["base:champ_veyra"].get("reward_cards", [])
	check(not cut.is_empty(), "Veyra's cut cards are listed")
	var run = AdventureRun.new(d)
	run.start(ADV, "base:champ_veyra", 3)
	var pool = run._pool("card", "")
	check(cut.all(func(x): return pool.has(x)), "they join the card pool of Veyra's runs")
	check(run.champion_cards_in(cut).size() == cut.size(), "and count as her own cards in offers")
	var other = AdventureRun.new(d)
	other.start(ADV, "base:champ_kael", 3)
	var mine = d.champions["base:champ_kael"].get("reward_cards", [])
	var only_veyra = cut.filter(func(x): return not mine.has(x) and not d.adventures[ADV]["pools"]["cards"].has(x) \
		and not d.cards[x].get("reward_pool", false))
	check(only_veyra.all(func(x): return not other._pool("card", "").has(x)), "another champion's runs leave them out")
	completed = true
