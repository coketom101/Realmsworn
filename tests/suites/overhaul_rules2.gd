extends "res://tests/suite.gd"
# Overhaul Phase 1, part 2 (2026-12-06, rules 2): one champion of each kind on a board. While a champion is on your
# board, copies of it in your hand (any of its forms) turn into its champion spell, or Champion's Echo when it has
# none yet. Both sides. Battles started before rules 2 keep the old rule (Combat.rules frozen per battle).

func _game(rules = 2):
	var g = Combat.new(db, 7)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	g.setup({"rules": rules, "player": {"cards": filler}, "enemy": {"cards": filler}})
	g.apply({"type": "mulligan", "player": 0, "indices": []})
	g.apply({"type": "mulligan", "player": 1, "indices": []})
	for pl in g.players:
		pl["hand"] = []
		pl["gems"] = 10
		pl["mana"] = 10
	return g

# Every bundled champion has a champion spell now (tools/champion_spells_batch2.py), so the Echo tests use a
# spell-less copy of Kael made for the test; _drop_spellless() takes it out again.
const SPELLLESS = "base:test_spellless_champ"

func _spellless() -> String:
	if not db.cards.has(SPELLLESS):
		var c = db.cards["base:kael"].duplicate(true)
		c["id"] = SPELLLESS
		c["name"] = "Spell-less Champion"
		c.erase("level_up")
		c.erase("level_paths")
		db.cards[SPELLLESS] = c
		db._roots = {}
		db._champion_spells = {}
	return SPELLLESS

func _drop_spellless():
	db.cards.erase(SPELLLESS)
	db._roots = {}
	db._champion_spells = {}

func test_champion_index():
	check(db.champion_root("base:veyra_2") == "base:veyra", "a levelled form leads back to its champion")
	check(db.champion_root("base:veyra_3") == "base:veyra", "the final form too")
	check(db.champion_root("base:recruit") == "", "a follower is no champion")
	check(db.champion_spell_for("base:veyra_2") == "base:rite_of_the_red_vow", "Veyra's champion spell, from any form")
	check(db.champion_spell_for("base:kael") == "base:blood_sport", "Kael's own spell")
	check(db.champion_spell_for(_spellless()) == "", "a champion without one has none")
	_drop_spellless()
	completed = true

func test_a_second_copy_becomes_the_champion_spell():
	var g = _game()
	runner.put(g, 0, "base:veyra")
	g.players[0]["hand"] = ["base:veyra", "base:recruit"]
	g._settle()
	check(g.players[0]["hand"] == ["base:rite_of_the_red_vow", "base:recruit"], "the copy turned: " + str(g.players[0]["hand"]))
	check(int(g.players[0]["counters"].get("champion_copies_turned", 0)) == 1, "counted")
	completed = true

func test_levelled_champion_on_board_counts():
	var g = _game()
	runner.put(g, 0, "base:veyra_2")
	g.players[0]["hand"] = ["base:veyra"]
	g._settle()
	check(g.players[0]["hand"] == ["base:rite_of_the_red_vow"], "a level 2 Veyra turns a level 1 copy")
	completed = true

func test_no_spell_yet_gives_champions_echo():
	var g = _game()
	var champ = _spellless()
	runner.put(g, 0, champ)
	g.players[0]["hand"] = [champ]
	g._settle()
	check(g.players[0]["hand"] == [Combat.CHAMPION_ECHO], "Champion's Echo: " + str(g.players[0]["hand"]))
	var before = g.players[0]["deck"].size()
	var kael = g.players[0]["board"][0]
	check(g.apply({"type": "play", "player": 0, "index": 0}), "the Echo is played")
	check(g.players[0]["deck"].size() == before - 1 and g.power_of(kael) == db.cards[champ]["power"] + 1, "draws 1, champions +1|+1")
	_drop_spellless()
	completed = true

func test_both_sides_and_other_champions_untouched():
	var g = _game()
	runner.put(g, 1, "base:veyra")
	g.players[1]["hand"] = ["base:veyra", "base:orla"]
	g.players[0]["hand"] = ["base:veyra"]
	g._settle()
	check(g.players[1]["hand"] == ["base:rite_of_the_red_vow", "base:orla"], "the enemy's copy turns, another champion stays")
	check(g.players[0]["hand"] == ["base:veyra"], "your copy stays: your board has no Veyra")
	completed = true

func test_cannot_play_a_champion_already_out():
	var g = _game()
	runner.put(g, 0, "base:kael")
	g.players[0]["hand"] = ["base:kael"]   # not settled yet, as if it just arrived
	check(not g.can_play(0, 0), "a second Kael can't be played: " + g.why_not_playable(0, 0))
	completed = true

func test_cast_spell_brings_the_champion_back_after_it_dies():
	var g = _game()
	var v = runner.put(g, 0, "base:veyra")
	g.players[0]["hand"] = ["base:veyra"]
	g._settle()
	v["doomed"] = true
	g._settle()
	check(g.players[0]["hand"] == ["base:rite_of_the_red_vow"], "the spell stays a spell after the champion leaves")
	completed = true

func test_old_rules_keep_three_copies():
	var g = _game(1)
	runner.put(g, 0, "base:veyra")
	g.players[0]["hand"] = ["base:veyra"]
	g._settle()
	check(g.players[0]["hand"] == ["base:veyra"], "rules 1: no change")
	check(g.can_play(0, 0), "and the copy can be played")
	completed = true

func test_new_battles_use_the_new_rules():
	check(Combat.RULES >= 2, "RULES is 2 or more")
	var ui = make_ui(3)
	check(ui.game.rules == Combat.RULES and ui.battle_config.get("rules") == Combat.RULES, "a new battle plays the current rules")
	ui.free()
	completed = true
