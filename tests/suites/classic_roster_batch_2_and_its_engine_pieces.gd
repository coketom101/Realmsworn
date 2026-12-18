extends "res://tests/suite.gd"
# R. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.oster batch 2 and its engine pieces
const Validator = preload("res://src/content/validator.gd")

func test_engine_custom_counter_climbs_several_forms():
	var g = make_game()
	var k = runner.put(g, 0, "base:kaito")
	g.players[0]["counters"]["ascension"] = 2
	g._settle()
	check(k["card"] == "base:kaito", "below 3 Ascension stays base form")
	g.players[0]["counters"]["ascension"] = 10
	g._settle()
	check(k["card"] == "base:kaito_4", "10 Ascension climbs all the way to the fourth form: " + k["card"])
	check(g.power_of(k) == 8 and g.health_of(k) == 8, "fourth form stats 8|8")
	check(g.has_kw(k, "quick_attack") and g.has_kw(k, "overwhelm"), "keywords from the later forms")
	completed = true

func test_roster_kaito_ascension_and_healing():
	var g = make_game(["base:star_kaito_1"])
	var k = runner.put(g, 0, "base:kaito")
	g.players[0]["nexus"] = 10
	var asc = g.players[0]["counters"].get("ascension", 0)
	runner.end_round(g)
	check(g.players[0]["counters"].get("ascension", 0) == asc + 2, "Round Start: Kaito and Inner Calm III each add 1 Ascension: %d" % g.players[0]["counters"].get("ascension", 0))
	check(g.players[0]["nexus"] == 11, "Inner Calm heals the Nexus 1")
	runner.give(g, "base:mountain_herb")
	g.priority = 0
	runner.play_on(g, k["uid"])
	g.apply({"type": "pass", "player": 1})
	g._settle()
	check(k["card"] != "base:kaito", "Mountain Herb's Ascension levels Kaito: " + k["card"])
	completed = true

func test_roster_varek_pride():
	var g = make_game()
	var v = runner.put(g, 0, "base:varek")
	var e = runner.put(g, 1, "base:recruit")
	g.players[0]["attack_token"] = true
	runner.fight(g, v, e, true)
	check(g.players[0]["counters"].get("pride", 0) == 3, "attack +1 and kill +2 Pride: %d" % g.players[0]["counters"].get("pride", 0))
	g.players[0]["counters"]["pride"] = 5
	g._settle()
	check(v["card"] == "base:varek_2", "levels at 5 Pride")
	completed = true

func test_roster_gorm_morsels_feed_champions():
	var g = make_game()
	var lone = runner.put(g, 0, "base:morsel")
	runner.end_round(g)
	check(g.find_unit(lone["uid"]) != null, "a Morsel waits while there is no champion")
	var gorm = runner.put(g, 0, "base:gorm")
	runner.end_round(g)
	check(g.find_unit(lone["uid"]) == null, "the Morsel is eaten at Round End")
	check(g.power_of(gorm) >= 4 and g.health_of(gorm) >= 6, "your champions get +1|+1: %d|%d" % [g.power_of(gorm), g.health_of(gorm)])
	check(g.players[0]["counters"].get("morsels_eaten", 0) >= 1, "Morsels Eaten counted")
	var snack = runner.put(g, 0, "base:troll")
	var before = g.power_of(gorm)
	runner.give(g, "base:feast")
	g.priority = 0
	runner.play_on(g, snack["uid"])
	g.apply({"type": "pass", "player": 1})
	check(g.find_unit(snack["uid"]) == null, "Feast kills the ally")
	check(g.power_of(gorm) == before + 3, "Feast passes the ally's power to the champion")
	completed = true

func test_roster_sorvane_soldier_subtype():
	var g = make_game()
	var s = runner.put(g, 0, "base:sorvane_2")
	var soldier = runner.put(g, 0, "base:legion_soldier")
	var other = runner.put(g, 0, "base:recruit")
	var nexus = g.players[1]["nexus"]
	var p0 = g.power_of(s)
	other["damage"] = 5
	g._settle()
	check(g.power_of(s) == p0, "a non-Soldier dying does not trigger")
	soldier["damage"] = 5
	g._settle()
	check(g.power_of(s) == p0 + 1, "an allied Soldier dying grants champions +1|+0")
	check(g.players[1]["nexus"] == nexus - 1, "Legion Soldier Last Breath hits the enemy Nexus")
	check(db.cards["base:legion_soldier"]["subtypes"] == ["soldier"], "subtype stored on the card")
	completed = true

func test_roster_specimen_assimilates_constructs():
	var g = make_game()
	var sv = runner.put(g, 0, "base:specimen_v")
	var drone = runner.put(g, 0, "base:lab_drone")
	runner.give(g, "base:assimilate")
	g.priority = 0
	runner.play_on(g, drone["uid"])
	g.apply({"type": "pass", "player": 1})
	g._settle()
	check(g.players[0]["counters"].get("assimilated", 0) == 1, "a Construct death adds Assimilated")
	check(g.power_of(sv) == 7 and g.health_of(sv) == 9, "+1|+1 from the death and +2|+2 from Assimilate: %d|%d" % [g.power_of(sv), g.health_of(sv)])
	var twin = runner.put(g, 0, "base:vat_automaton")
	twin["damage"] = 9
	g._settle()
	check(sv["card"] == "base:specimen_v_2", "second Construct levels to Refined")
	check(g.players[0]["board"].any(func(u): return u["card"] == "base:lab_drone"), "Vat Automaton leaves a Lab Drone")
	g.players[0]["counters"]["assimilated"] = 4
	g._settle()
	check(sv["card"] == "base:specimen_v_3", "four Assimilated reaches Apex")
	completed = true

func test_roster_grask_rage():
	var g = make_game()
	var gr = runner.put(g, 0, "base:grask")
	runner.give(g, "base:spark")
	g.priority = 0
	runner.play_on(g, gr["uid"])
	g.apply({"type": "pass", "player": 1})
	g._settle()
	check(g.players[0]["counters"].get("rage", 0) == 1, "surviving damage adds Rage")
	for i in range(2):
		var r = runner.put(g, 0, "base:recruit")
		r["damage"] = 5
		g._settle()
	check(gr["card"] == "base:grask_2", "three Rage: Unchained")
	g.players[0]["counters"]["rage"] = 7
	g._settle()
	check(gr["card"] == "base:grask_3" and g.has_kw(gr, "tough"), "seven Rage: Calamity")
	completed = true

func test_roster_velzhar_corruption():
	var g = make_game()
	var vz = runner.put(g, 0, "base:velzhar")
	var fiend = runner.put(g, 0, "base:rift_fiend")
	var e = runner.put(g, 1, "base:recruit")
	runner.give(g, "base:rift_touch")
	g.priority = 0
	runner.play_on(g, e["uid"])
	g.apply({"type": "pass", "player": 1})
	check(g.has_kw(e, "corrupted"), "Rift Touch corrupts an enemy")
	var plain = runner.put(g, 1, "base:recruit")
	runner.end_round(g)
	check(g.find_unit(e["uid"]) == null, "Corrupted: the 1-health enemy dies at Round Start")
	check(g.find_unit(plain["uid"]) != null, "uncorrupted enemies are untouched")
	check(g.players[0]["counters"].get("corruption", 0) == 1, "the dead unit's Corrupted keyword is still seen: %d" % g.players[0]["counters"].get("corruption", 0))
	check(g.players[1]["counters"].get("allies_died", 0) >= 1 and g.players[0]["counters"].get("enemies_died", 0) >= 1, "deaths counted for both sides")
	check(g.power_of(fiend) == 4, "Rift Fiend grows from a Corrupted death")
	g.players[0]["counters"]["corruption"] = 6
	g._settle()
	check(vz["card"] == "base:velzhar_3", "six Corruption: Rift Sovereign")
	completed = true

func test_validator_subtypes_and_counters():
	var v = Validator.new(db)
	var c = db.cards["base:lab_drone"].duplicate(true)
	c["id"] = "custom:x"
	check(v.validate("cards", c).is_empty(), "subtyped card passes")
	c["subtypes"] = ["Bad Word"]
	check(not v.validate("cards", c).is_empty(), "bad subtype refused")
	c["subtypes"] = ["construct"]
	c["abilities"] = [{"trigger": "ally_dies", "conditions": [{"type": "event_card_subtype"}], "effects": [{"op": "draw", "amount": 1}]}]
	check(not v.validate("cards", c).is_empty(), "subtype condition needs a subtype")
	c["abilities"][0]["conditions"][0]["subtype"] = "construct"
	check(v.validate("cards", c).is_empty(), "subtype condition with a subtype passes")
	var k = db.cards["base:kaito"].duplicate(true)
	k["id"] = "custom:k"
	k["level_up"]["counter"] = "Not OK!"
	check(not v.validate("cards", k).is_empty(), "bad custom counter name refused")
	k["level_up"]["counter"] = "ascension"
	check(v.validate("cards", k).is_empty() and k.has("art"), "champion card with art passes")
	k["art"] = {"motif": "dragon", "hue": 400}
	var errs = v.validate("cards", k)
	check(errs.size() == 2, "unknown motif and hue out of range both reported: " + str(errs))
	completed = true
