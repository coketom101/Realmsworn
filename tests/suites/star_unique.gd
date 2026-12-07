extends "res://tests/suite.gd"
# Uniqueness step 4 (Thomas, 2026-12-07): champions listed in tools/star_unique_<pack>.py have a 3-star of their own
# that stands beside the 1-star, and a signature item with a rule of its own.
const Effects = preload("res://src/engine/effects.gd")
const Progression = preload("res://src/progression/progression.gd")
const SaveSystem = preload("res://src/save/save_system.gd")

const DONE_PACKS = ["base"]

func bundled_db():
	return runner.bundled_db()

func _game(d, powers, seed_value = 7):
	var g = Combat.new(d, seed_value)
	var cards = []
	while cards.size() < 30:
		cards.append("base:recruit")
	g.setup({"player": {"cards": cards, "powers": powers}, "enemy": {"cards": cards.duplicate()}})
	g.apply({"type": "mulligan", "player": 0, "indices": []})
	g.apply({"type": "mulligan", "player": 1, "indices": []})
	return g

func _pack(id):
	return str(id).split(":")[0]

func test_three_stars_stand_beside_the_one_star():
	var d = bundled_db()
	var prog = Progression.new(d, SaveSystem.new().new_profile("tunique"))
	var seen = 0
	for champ in d.champions.values():
		if not DONE_PACKS.has(_pack(champ["id"])):
			continue
		var con = null
		for c in d.constellations.values():
			if c.get("champion", "") == champ["id"] and c.get("default", true):
				con = c
				break
		if con == null:
			continue
		seen += 1
		var s1 = ""
		var s3 = ""
		for n in con["nodes"]:
			if n.get("kind", "") == "star" and int(n["star"]) == 3:
				check(not n.has("replaces"), "%s: the 3-star no longer replaces the 1-star" % champ["id"])
				s3 = n["effect"]["powers"][0]
			if n.get("kind", "") == "star" and int(n["star"]) == 1:
				s1 = n["effect"]["powers"][0]
		var b = prog.start_bonuses(champ["id"], {"level": 1, "stars": 3, "bonus_nodes": false})
		check(b["powers"].has(s1) and b["powers"].has(s3), "%s: 3 stars give both the 1-star and the 3-star" % champ["id"])
		check(not d.powers[s3]["name"].ends_with(" III"), "%s: the 3-star is not a bigger 1-star (%s)" % [champ["id"], d.powers[s3]["name"]])
	check(seen >= 40, "every finished champion checked (%d)" % seen)
	completed = true

func test_signature_items_have_a_rule():
	var d = bundled_db()
	var seen = 0
	for it in d.items.values():
		if it.get("archetype", "") != "star_signature" or str(it["id"]).contains("^") or not DONE_PACKS.has(_pack(it["id"])):
			continue
		seen += 1
		check(not it.get("abilities", []).is_empty(), "%s has a rule of its own" % it["id"])
		check(str(it.get("text", "")).contains(":"), "%s says its rule: %s" % [it["id"], it.get("text", "")])
	check(seen >= 40, "every finished signature item checked (%d)" % seen)
	completed = true

func test_night_terrors_hurts_stunned_enemies():
	var d = bundled_db()
	var g = _game(d, ["base:star_mordaunt_3"])
	var foe = g.summon(1, "base:recruit")
	foe["health"] = 5
	foe["stunned"] = true
	var other = g.summon(1, "base:recruit")
	other["health"] = 5
	g._end_round()
	check(foe["damage"] == 2, "Mordaunt's 3-star: 2 to a Stunned enemy at Round End (%d)" % foe["damage"])
	check(other["damage"] == 0, "an enemy that is not Stunned is left alone (%d)" % other["damage"])
	completed = true

func _quake_damage(d, powers):
	var g = _game(d, powers)
	for pl in g.players:
		pl["gems"] = 10
		pl["mana"] = 10
	var foe = g.summon(1, "base:recruit")
	foe["health"] = 9
	g.players[0]["hand"] = ["base:barrowback_titan"]
	g.priority = 0
	check(g.apply({"type": "play", "player": 0, "index": 0}), "Titan played")
	g._settle()
	return foe["damage"]

func test_mountain_quake_on_big_units():
	var d = bundled_db()
	var without = _quake_damage(d, [])
	var with_star = _quake_damage(d, ["base:star_kettu_3"])
	check(with_star - without == 2, "Kettu's 3-star: a 6+ cost unit deals 2 to all enemies (%d vs %d)" % [with_star, without])
	completed = true

func test_signature_item_rule_runs_on_the_champion():
	var d = bundled_db()
	# Rhoswen's Watch Lantern: When I block, heal all allies 2.
	var card = d.with_item("base:rhoswen", "base:sig_rhoswen")
	check(card != "", "the item fits Rhoswen")
	var abilities = d.cards[card].get("abilities", [])
	check(abilities.any(func(a): return a.get("trigger", "") == "on_block"), "the champion card carries the item's rule")
	completed = true
