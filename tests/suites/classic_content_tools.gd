extends "res://tests/suite.gd"
# C. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.ontent tools
const Validator = preload("res://src/content/validator.gd")
const Vocab = preload("res://src/content/vocabulary.gd")
const Describe = preload("res://src/content/describe.gd")

func test_vocabulary_matches_schema():
	var schema = JSON.parse_string(FileAccess.get_file_as_string("res://content/schemas/cards.schema.json"))["$defs"]
	var ops = schema["effect"]["properties"]["op"]["enum"]
	check(ops.size() == Vocab.OPS.size(), "same number of ops")
	for op in ops:
		check(Vocab.OPS.has(op), "vocabulary has op " + op)
	for t in schema["effect"]["properties"]["target"]["enum"]:
		check(Vocab.TARGETS.has(t), "vocabulary has target " + t)
	for t in schema["ability"]["properties"]["trigger"]["enum"]:
		check(Vocab.TRIGGERS.has(t), "vocabulary has trigger " + t)
	for t in schema["condition"]["properties"]["type"]["enum"]:
		check(Vocab.CONDITIONS.has(t), "vocabulary has condition " + t)
	check(Vocab.TRIGGERS.size() == schema["ability"]["properties"]["trigger"]["enum"].size(), "same triggers")
	completed = true

func test_in_game_validator_accepts_base_content():
	var v = Validator.new(db)
	var bad = []
	for kind in ["cards", "items", "powers", "relics", "decks", "encounters", "champions", "constellations", "adventures"]:
		var table = db.get(kind)
		for id in table:
			if (kind == "cards" and (str(id).contains("@") or str(id).contains("~"))) or str(id).contains("^") or str(id).contains("=") or str(id).begins_with("fused:"):
				continue   # derived cards (items, hand changes, camp fusions), prestige/level versions ("^") and Deck Bond tiers ("="), built by other tests
			bad.append_array(v.validate(kind, table[id]))
	check(bad.is_empty(), "base content passes: " + str(bad.slice(0, 5)))
	completed = true

func test_validator_constellations_and_adventures():
	var v = Validator.new(db)
	var con = db.constellations["base:const_veyra"].duplicate(true)
	con["id"] = "custom:const_x"
	check(v.validate("constellations", con).is_empty(), "copied constellation passes")
	con["nodes"][0]["requires"] = ["s6"]
	check(v.validate("constellations", con).any(func(e): return e.contains("loop")), "prerequisite loop found")
	con["nodes"][0]["requires"] = ["nope"]
	con["nodes"][1]["cost"] = {"gold_bars": 3}
	con["nodes"][2]["effect"] = {"powers": ["base:nothing"], "fly": 1}
	con["nodes"][3]["kind"] = "planet"
	var errs = v.validate("constellations", con)
	for word in ["unknown node nope", "unknown currency gold_bars", "unknown power base:nothing", "unknown effect fly", "kind must be"]:
		check(errs.any(func(e): return e.contains(word)), "constellation error: " + word)
	var adv = db.adventures["base:adv_ashen_road"].duplicate(true)
	adv["id"] = "custom:adv_x"
	check(v.validate("adventures", adv).is_empty(), "copied adventure passes: " + str(v.validate("adventures", adv)))
	adv["nodes"][-1]["next"] = [adv["nodes"][0]["id"]]
	check(v.validate("adventures", adv).any(func(e): return e.contains("loops")), "route loop found")
	adv["nodes"][-1]["next"] = []
	adv["nodes"].append({"id": "zz", "type": "gold", "x": 9, "y": 1, "next": []})
	adv["nodes"][1]["enemy"] = {"deck": "base:none"}
	adv["nodes"][0]["reward"] = {"choose": "hat"}
	errs = v.validate("adventures", adv)
	for word in ["zz cannot be reached", "known deck", "choose must be"]:
		check(errs.any(func(e): return e.contains(word)), "adventure error: " + word)
	completed = true

func test_in_game_validator_rejects_bad_content():
	var v = Validator.new(db)
	var card = {"id": "custom:x", "name": "X", "type": "spell", "cost": 2, "speed": "fast",
		"effects": [{"op": "run_script", "code": "OS.execute()"}]}
	check(not v.validate("cards", card).is_empty(), "unknown op rejected")
	card["effects"] = [{"op": "damage", "target": "chosen", "amount": 2}]
	check(v.validate("cards", card).any(func(e): return e.contains("chosen")), "chosen needs a target")
	card["target"] = "enemy_unit"
	check(v.validate("cards", card).is_empty(), "fixed card passes")
	card["effects"][0]["amount"] = {"count": "everything"}
	check(not v.validate("cards", card).is_empty(), "bad expression rejected")
	card["effects"][0]["amount"] = {"add": [1, {"counter": "x"}]}
	check(v.validate("cards", card).is_empty(), "expression accepted")
	check(not v.validate("cards", {"id": "Bad Id", "name": "", "type": "unit", "cost": -1}).is_empty(), "bad id and fields")
	var deck = {"id": "custom:d", "name": "D", "cards": {"custom:new": 20}}
	check(not v.validate("decks", deck).is_empty(), "unknown card in deck")
	check(v.validate("decks", deck, {"cards": {"custom:new": {"type": "unit"}}}).is_empty() == false, "copies limit still applies")
	deck["cards"] = {"custom:new": 4, "base:recruit": 6}
	check(v.validate("decks", deck, {"cards": {"custom:new": {"type": "unit"}}}).is_empty(), "pack-local card accepted")
	completed = true

func test_describe_generates_text():
	var t = Describe.entry_text(db, db.cards["base:riposte"])
	check(t.contains("Deal") and t.contains("health of the chosen target"), "riposte described: " + t)
	var a = Describe.ability(db, db.powers["base:power_red_harvest"]["abilities"][0])
	check(a.begins_with("When an ally survives damage") and a.contains("Drain 4"), "power described: " + a)
	for id in db.cards:
		check(not Describe.entry_text(db, db.cards[id]).contains("?"), "no unknown parts in " + id)
	completed = true
