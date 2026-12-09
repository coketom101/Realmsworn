extends "res://tests/suite.gd"
# Rules 5 (2.6 playtest, Thomas, 2026-12-09): "only one copy of a champion should be in play at once, and all copies of
# that champion become their signature spell in the deck; when the champion is removed or dies, restore the champion
# level version in hand and deck". Combat._one_in_play, CardDB.champion_kind. Older battles keep rules 2 (overhaul_rules2.gd).

const SPELL = "base:rite_of_the_red_vow"   # Veyra's champion spell

func _game():
	var g = Combat.new(db, 9)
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

func test_rules_five_is_current():
	check(Combat.RULES >= Combat.ONE_RULES and Combat.ONE_RULES == 5, "new battles play rules 5")
	completed = true

func test_kinds_join_forms_masks_and_stances():
	check(db.champion_kind("base:veyra_3") == db.champion_kind("base:veyra") and db.champion_kind("base:veyra") != "", "levelled forms are one kind")
	check(db.champion_kind("base:oren_serpent") == db.champion_kind("base:oren"), "Oren's masks are one kind")
	check(db.champion_kind("base:rosalind_dirge") == db.champion_kind("base:rosalind"), "Rosalind's stances are one kind")
	check(db.champion_kind("base:oren") != db.champion_kind("base:veyra"), "two champions are two kinds")
	check(db.champion_kind("base:recruit") == "", "a follower has no kind")
	check(db.kind_spell(db.champion_kind("base:veyra_2")) == SPELL, "the kind's champion spell")
	completed = true

func test_copies_in_hand_and_deck_stand_in_as_the_spell():
	var g = _game()
	runner.put(g, 0, "base:veyra")
	g.players[0]["hand"] = ["base:veyra", "base:recruit"]
	g.players[0]["deck"] = ["base:recruit", "base:veyra", SPELL]
	g._settle()
	check(g.players[0]["hand"] == [SPELL, "base:recruit"], "the hand copy: " + str(g.players[0]["hand"]))
	check(g.players[0]["deck"] == ["base:recruit", SPELL, SPELL], "the deck copy too: " + str(g.players[0]["deck"]))
	check(not g.players[0]["deck"].has("base:veyra"), "no champion left to recruit from the deck")
	completed = true

func test_they_come_back_levelled_when_it_dies():
	var g = _game()
	var v = runner.put(g, 0, "base:veyra")
	g.players[0]["hand"] = ["base:veyra"]
	g.players[0]["deck"] = ["base:veyra", SPELL, "base:recruit"]
	g._settle()
	g.transform(v, "base:veyra_2")   # as if it levelled
	g._settle()
	v["doomed"] = true
	g._settle()
	check(g.players[0]["board"].is_empty(), "Veyra died")
	check(g.players[0]["hand"] == ["base:veyra_2"], "the hand copy comes back levelled: " + str(g.players[0]["hand"]))
	var deck = g.players[0]["deck"]
	check(deck.count("base:veyra_2") == 1 and deck.count(SPELL) == 1, "one deck copy back, the deck's own spell stays: " + str(deck))
	completed = true

func test_items_on_a_copy_come_back_with_it():
	var g = _game()
	var v = runner.put(g, 0, "base:veyra")
	var with_item = db.with_item("base:veyra", "base:item_whetstone")
	check(with_item != "", "a Veyra with an item")
	g.players[0]["deck"] = [with_item]
	g._settle()
	check(g.players[0]["deck"] == [SPELL], "it stands in")
	g.recall(v)
	g._settle()
	check(db.items_on(g.players[0]["deck"][0]) == ["base:item_whetstone"], "back with its item: " + str(g.players[0]["deck"]))
	completed = true

func test_no_second_copy_enters_play():
	var g = _game()
	runner.put(g, 0, "base:veyra")
	check(g.summon(0, "base:veyra_2") == null and g.players[0]["board"].size() == 1, "a summon or revive of another Veyra doesn't come in")
	g.players[0]["hand"] = ["base:veyra"]
	check(not g.can_play(0, 0), "nor can one be played: " + g.why_not_playable(0, 0))
	var o = runner.put(g, 0, "base:oren_serpent")
	g.players[0]["hand"] = ["base:oren"]
	check(o != null and not g.can_play(0, 0), "another of Oren's masks can't be played beside him")
	g._settle()
	check(g.players[0]["hand"] == [db.kind_spell(db.champion_kind("base:oren"))] or g.players[0]["hand"] == [Combat.CHAMPION_ECHO], "it stands in as his spell: " + str(g.players[0]["hand"]))
	completed = true

func test_an_extra_copy_on_the_board_goes_back_keeping_the_levelled_one():
	var g = _game()
	g.rules = 4   # put two in play the old way (as a freed captive or a steal-back could)
	runner.put(g, 0, "base:veyra")
	runner.put(g, 0, "base:veyra_2")
	g.rules = Combat.RULES
	g._settle()
	var board = g.players[0]["board"]
	check(board.size() == 1 and board[0]["card"] == "base:veyra_2", "the levelled one stays: " + str(board.map(func(u): return u["card"])))
	check(g.players[0]["hand"] == [SPELL], "the other went back and stands in as the spell: " + str(g.players[0]["hand"]))
	completed = true

func test_the_other_side_and_other_champions_are_untouched():
	var g = _game()
	runner.put(g, 1, "base:veyra")
	g.players[1]["hand"] = ["base:veyra", "base:orla"]
	g.players[0]["hand"] = ["base:veyra"]
	g._settle()
	check(g.players[1]["hand"] == [SPELL, "base:orla"], "the enemy's copy turns, another champion stays")
	check(g.players[0]["hand"] == ["base:veyra"], "your copy stays: your board has no Veyra")
	completed = true
