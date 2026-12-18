extends "res://tests/suite.gd"
# K. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.eywords batch 1 (stacking, champion keywords, steal, recruit, volley)
const Effects = preload("res://src/engine/effects.gd")
const Validator = preload("res://src/content/validator.gd")
const Describe = preload("res://src/content/describe.gd")

func test_kw1_stacks_basics():
	var g = make_game()
	var u = runner.put(g, 0, runner.kw1_card("kw1:a", 2, 2, ["sunder", "tough"], {"stacks": {"sunder": 2}}))
	check(g.stacks_of(u, "sunder") == 2 and g.has_kw(u, "sunder") and g.has_kw(u, "tough"), "printed stacks: Sunder 2")
	check(g.keywords_of(u).has("sunder") and not u["keywords"].has("sunder"), "stacking keywords live in stacks")
	Effects.run(g, {"op": "grant_keyword", "target": "chosen", "keyword": "sunder"}, {"player": 0, "source": -1, "target": u["uid"]})
	check(g.stacks_of(u, "sunder") == 3, "a permanent grant adds a stack")
	Effects.run(g, {"op": "grant_keyword", "target": "chosen", "keyword": "sunder", "duration": "round"}, {"player": 0, "source": -1, "target": u["uid"]})
	check(g.stacks_of(u, "sunder") == 4, "a temporary grant adds one while it lasts")
	Effects.run(g, {"op": "add_stacks", "target": "chosen", "keyword": "sunder", "amount": -2}, {"player": 0, "source": -1, "target": u["uid"]})
	check(g.stacks_of(u, "sunder") == 2, "add_stacks with a negative amount removes")
	check(g.players[0]["counters"].get("stacks_added", 0) == 1, "stacks_added counts gains only")
	g.silence(u)
	check(g.stacks_of(u, "sunder") == 0 and not g.has_kw(u, "sunder"), "silence clears stacks")
	var plain = runner.put(g, 0, runner.kw1_card("kw1:b", 1, 1, ["bloom"]))
	check(g.stacks_of(plain, "bloom") == 1, "a printed stacking keyword without a count is 1 stack")
	g.transform(plain, "kw1:a")
	check(g.stacks_of(plain, "bloom") == 0 and g.stacks_of(plain, "sunder") == 2, "transform takes the new card's stacks")
	# spend_stacks runs its effects with the number spent
	var e = runner.put(g, 0, runner.kw1_card("kw1:c", 1, 1, [], {"stacks": {"ember": 3}}))
	Effects.run(g, {"op": "spend_stacks", "target": "chosen", "keyword": "ember", "effects": [{"op": "damage", "target": "enemy_nexus", "amount": {"spent": true}}]},
		{"player": 0, "source": e["uid"], "target": e["uid"]})
	check(g.stacks_of(e, "ember") == 0 and g.players[1]["nexus"] == 17, "spend_stacks: 3 spent, 3 damage")
	check(Effects.value(g, {"stacks": "sunder", "of": "chosen"}, {"player": 0, "source": -1, "target": u["uid"]}) == 0, "stacks value reads the unit")
	check(Effects.value(g, {"stat": "cost", "of": "chosen"}, {"player": 0, "source": -1, "target": e["uid"]}) == 2, "stat cost")
	runner.kw1_cleanup()
	completed = true

func test_kw1_sunder_bloom_wither_ember_brood():
	# Sunder: on an unblocked strike and when striking a blocker while attacking
	var g = make_game()
	var s = runner.put(g, 0, runner.kw1_card("kw1:s", 2, 3, ["sunder"], {"stacks": {"sunder": 2}}))
	runner.fight(g, s)
	check(g.players[1]["nexus"] == 16, "Sunder 2 adds 2 to a 2-power Nexus hit: %d" % g.players[1]["nexus"])
	var g2 = make_game()
	var s2 = runner.put(g2, 0, "kw1:s")
	var wall = runner.put(g2, 1, runner.kw1_card("kw1:wall", 0, 9))
	runner.fight(g2, s2, wall)
	check(g2.players[1]["nexus"] == 18 and wall["damage"] == 2, "Sunder hits the Nexus when blocked")
	# a blocker with Sunder does nothing
	var g3 = make_game()
	var att = runner.put(g3, 0, runner.kw1_card("kw1:att", 1, 9))
	var sb = runner.put(g3, 1, "kw1:s")
	runner.fight(g3, att, sb)
	check(g3.players[0]["nexus"] == 20, "Sunder only while attacking")
	# Bloom and Wither at Round Start
	var g4 = make_game()
	var b = runner.put(g4, 0, runner.kw1_card("kw1:bloom", 1, 1, ["bloom"], {"stacks": {"bloom": 2}}))
	var w = runner.put(g4, 1, runner.kw1_card("kw1:wither", 3, 3, ["wither"]))
	var weak = runner.put(g4, 1, runner.kw1_card("kw1:weak", 1, 1, ["wither"]))
	g4._end_round()
	check(g4.power_of(b) == 3 and g4.health_of(b) == 3, "Bloom 2: +2|+2 at Round Start")
	check(g4.power_of(w) == 2 and g4.health_of(w) == 2, "Wither 1: -1|-1 at Round Start")
	check(g4.find_unit(weak["uid"]) == null, "Wither kills a 1-health unit")
	Effects.run(g4, {"op": "cleanse", "target": "all_allies"}, {"player": 1, "source": -1})
	check(not g4.has_kw(w, "wither"), "Cleanse removes Wither")
	w["frozen"] = true
	g4.add_stacks(w, "wither", 2)
	Effects.run(g4, {"op": "cleanse", "target": "chosen"}, {"player": 1, "source": -1, "target": w["uid"]})
	check(g4.stacks_of(w, "wither") == 0 and not w["frozen"], "Cleanse clears all stacks and Frostbite")
	# Ember: spends on attack for +N|+0 this round
	var g5 = make_game()
	var em = runner.put(g5, 0, runner.kw1_card("kw1:ember", 1, 2, ["ember"], {"stacks": {"ember": 3}}))
	check(g5.apply({"type": "attack", "player": 0, "attackers": [{"attacker": em["uid"]}]}), "ember attacks")
	check(g5.power_of(em) == 4 and g5.stacks_of(em, "ember") == 0, "Ember 3 spent for +3|+0")
	g5.apply({"type": "block", "player": 1, "blocks": {}})
	g5.apply({"type": "pass", "player": 0})
	check(g5.players[1]["nexus"] == 16, "Ember power hits")
	# Brood: Broodlings on death, one per stack
	var g6 = make_game()
	var br = runner.put(g6, 0, runner.kw1_card("kw1:brood", 1, 1, ["brood"], {"stacks": {"brood": 2}}))
	br["doomed"] = true
	g6._check_deaths()
	g6._resolve_events()
	var lings = g6.players[0]["board"].filter(func(x): return x["card"] == "base:broodling")
	check(lings.size() == 2, "Brood 2 summons 2 Broodlings: %d" % lings.size())
	runner.kw1_cleanup()
	completed = true

func test_kw1_oathbound_rivalry_legacy():
	var g = make_game()
	var champ = runner.put(g, 0, runner.kw1_card("kw1:champ", 3, 3, [], {"champion": true}))
	var oath = runner.put(g, 0, runner.kw1_card("kw1:oath", 2, 2, ["oathbound"]))
	check(g.apply({"type": "attack", "player": 0, "attackers": [{"attacker": champ["uid"]}]}), "champion attacks")
	check(g.attacks.size() == 2 and g.attacks.any(func(a): return a["attacker"] == oath["uid"]), "Oathbound joins its champion")
	var g1 = make_game()
	var plain = runner.put(g1, 0, runner.kw1_card("kw1:plain", 3, 3))
	var oath1 = runner.put(g1, 0, "kw1:oath")
	g1.apply({"type": "attack", "player": 0, "attackers": [{"attacker": plain["uid"]}]})
	check(g1.attacks.size() == 1, "no champion, no Oathbound")
	# Rivalry
	var g2 = make_game()
	var small = runner.put(g2, 1, runner.kw1_card("kw1:small", 2, 2))
	var big = runner.put(g2, 1, runner.kw1_card("kw1:big", 3, 7))
	var duel = runner.put(g2, 0, runner.kw1_card("kw1:rival", 3, 9, ["rivalry"]))
	check(g2.rival_of(duel) == big, "Rivalry marks the strongest enemy")
	runner.fight(g2, duel, big)
	check(big["damage"] == 6, "double damage to the Rival: %d" % big["damage"])
	g2._end_round()
	var duel2 = runner.put(g2, 0, "kw1:rival")
	big["doomed"] = true
	g2._check_deaths()
	g2._resolve_events()
	check(duel["power"] == 4 and duel["health"] == 10, "Rival defeated: +1|+1")
	check(g2.rival_of(duel) == small and g2.players[0]["counters"].get("rivals_defeated", 0) == 2, "marks a new Rival; both rivals counted")
	g2.steal_unit(0, small)
	check(g2.rival_of(duel) == null, "a Rival that changes sides is no longer a Rival")
	# Legacy: kept stats carry to the next battle of the adventure
	var g3 = make_game()
	var heir = runner.put(g3, 0, runner.kw1_card("kw1:heir", 2, 2, ["legacy"]))
	heir["power"] += 3
	heir["health"] += 1
	g3._end_round()
	var kept = g3.players[0]["persist"]["legacy"].get("kw1:heir", {})
	check(kept.get("p", 0) == 3 and kept.get("h", 0) == 1, "Legacy stored at Round End: " + str(kept))
	heir["power"] = 50
	g3.declare_winner(0, "test")
	check(g3.players[0]["persist"]["legacy"]["kw1:heir"]["p"] == Combat.LEGACY_CAP, "capped and stored at the end of the battle")
	var g4 = Combat.new(db, 3)
	g4.setup({"player": {"cards": ["base:recruit"], "persist": g3.players[0]["persist"]}, "enemy": {"cards": ["base:recruit"]}})
	var heir2 = g4.summon(0, "kw1:heir")
	check(g4.power_of(heir2) == 2 + Combat.LEGACY_CAP and g4.health_of(heir2) == 3, "the next battle's copy starts with the bonus")
	runner.kw1_cleanup()
	completed = true

func test_kw1_steal_recruit_volley():
	# Pickpocket
	var g = make_game()
	var thief = runner.put(g, 0, runner.kw1_card("kw1:thief", 1, 1, ["pickpocket"]))
	var top = g.players[1]["deck"][0]
	var deck_before = g.players[1]["deck"].size()
	runner.fight(g, thief)
	check(g.players[0]["hand"].has(top) and g.players[1]["deck"].size() == deck_before - 1, "Pickpocket steals the top card")
	check(g.players[0]["counters"].get("cards_stolen", 0) == 1, "cards_stolen counted")
	# Filch from hand; Seize
	var g2 = make_game()
	g2.players[1]["hand"] = ["base:spark"]
	Effects.run(g2, {"op": "steal_card", "from": "hand"}, {"player": 0, "source": -1})
	check(g2.players[0]["hand"] == ["base:spark"] and g2.players[1]["hand"].is_empty(), "steal from hand")
	var foe = runner.put(g2, 1, runner.kw1_card("kw1:foe", 4, 4))
	Effects.run(g2, {"op": "steal_unit", "target": "chosen"}, {"player": 0, "source": -1, "target": foe["uid"]})
	check(foe["owner"] == 0 and g2.board_ids(0).has(foe["uid"]) and not g2.board_ids(1).has(foe["uid"]), "Seize takes control")
	check(g2.players[0]["counters"].get("units_stolen", 0) == 1, "units_stolen counted")
	var g3 = make_game()
	for i in range(6):
		runner.put(g3, 0, "base:recruit")
	var foe3 = runner.put(g3, 1, "kw1:foe")
	Effects.run(g3, {"op": "steal_unit", "target": "chosen"}, {"player": 0, "source": -1, "target": foe3["uid"]})
	check(foe3["owner"] == 1, "no room, no seize")
	# Muster: first unit in the deck that costs less
	var g4 = make_game()
	g4.players[0]["deck"] = ["base:spark", runner.kw1_card("kw1:pricey", 5, 5, [], {"cost": 6}), runner.kw1_card("kw1:cheap", 1, 1, [], {"cost": 1}), "kw1:foe"]
	runner.put(g4, 0, runner.kw1_card("kw1:muster", 2, 2, ["muster"], {"cost": 4}))
	g4.summon(0, "kw1:muster")
	g4._resolve_events()
	check(g4.players[0]["board"].any(func(x): return x["card"] == "kw1:cheap"), "Muster summons the cheaper unit")
	check(g4.players[0]["deck"] == ["base:spark", "kw1:pricey", "kw1:foe"], "it left the deck: " + str(g4.players[0]["deck"]))
	# Volley from a spell: a free attack that keeps the token
	var g5 = make_game()
	db.cards["kw1:volley_spell"] = {"id": "kw1:volley_spell", "name": "Volley Test", "type": "spell", "cost": 1, "speed": "burst",
		"effects": [{"op": "volley", "count": 2, "power": 1}], "text": ""}
	g5.players[0]["hand"] = ["kw1:volley_spell"]
	check(g5.apply({"type": "play", "player": 0, "index": 0}), "volley spell played")
	check(g5.phase == "block" and g5.attacking_player == 0 and g5.attacks.size() == 2 and g5.priority == 1, "the blades attack")
	check(g5.players[0]["attack_token"], "a free attack keeps the token")
	g5.apply({"type": "block", "player": 1, "blocks": {}})
	g5.apply({"type": "pass", "player": 0})
	check(g5.players[1]["nexus"] == 16 and g5.players[0]["board"].is_empty(), "2|1 blades strike and vanish: %d" % g5.players[1]["nexus"])
	check(g5.players[0]["counters"].get("volley_units", 0) == 2, "volley_units counted")
	# Volley during your own attack joins it
	var g6 = make_game()
	var a = runner.put(g6, 0, runner.kw1_card("kw1:caller", 1, 3, [], {"abilities": [{"trigger": "on_attack", "effects": [{"op": "volley", "count": 1}]}]}))
	g6.apply({"type": "attack", "player": 0, "attackers": [{"attacker": a["uid"]}]})
	check(g6.attacks.size() == 2, "volley blades join the attack")
	runner.kw1_cleanup()
	completed = true

func test_kw1_ai_text_and_data():
	var ai = AIPlayer.new("midrange", "normal")
	var g = make_game()
	var u = runner.put(g, 0, runner.kw1_card("kw1:x", 2, 2, [], {"stacks": {"sunder": 1}}))
	var base_value = ai._value(g, u)
	g.add_stacks(u, "sunder", 2)
	check(ai._value(g, u) > base_value, "the AI values more stacks")
	g.add_stacks(u, "wither", 2)
	check(ai._value(g, u) < base_value + 2.0, "and curses lower a unit's value")
	var foe = runner.put(g, 1, runner.kw1_card("kw1:y", 5, 5))
	check(ai._score_effect(g, 0, {"op": "steal_unit", "target": "chosen"}, foe["uid"]) > 5.0, "the AI wants to seize a big enemy")
	check(ai._score_effect(g, 0, {"op": "steal_unit", "target": "chosen"}, u["uid"]) < 0.0, "but not its own unit")
	check(ai._score_effect(g, 0, {"op": "cleanse", "target": "chosen"}, u["uid"]) > 0.0, "cleansing a withered ally is good")
	check(ai._score_effect(g, 0, {"op": "add_stacks", "target": "chosen", "keyword": "wither", "amount": 2}, foe["uid"]) > 0.0, "withering an enemy is good")
	check(ai._score_effect(g, 0, {"op": "volley", "count": 2}, -1) > 0.0, "volley scores")
	# the AI plays a volley spell in a real turn
	var g2 = make_game()
	db.cards["kw1:volley_spell"] = {"id": "kw1:volley_spell", "name": "Volley Test", "type": "spell", "cost": 1, "speed": "burst",
		"effects": [{"op": "volley", "count": 2}], "text": ""}
	g2.players[0]["hand"] = ["kw1:volley_spell"]
	var act = ai.choose(g2, 0)
	check(act["type"] == "play", "the AI casts the volley: " + str(act))
	# text and the in-game validator
	check(Describe.effect(db, {"op": "steal_card", "from": "hand", "amount": 1}).contains("enemy hand"), "steal text")
	check(Describe.value(db, {"stacks": "sunder"}).contains("Sunder"), "stacks value text")
	var v = Validator.new(db)
	var errs = v.validate("cards", {"id": "custom:t", "name": "T", "type": "spell", "cost": 1, "speed": "fast", "text": "",
		"effects": [{"op": "volley", "count": {"stacks": "nope"}}]})
	check(not errs.is_empty(), "unknown keyword in a stacks value is rejected")
	errs = v.validate("cards", {"id": "custom:t", "name": "T", "type": "spell", "cost": 1, "speed": "fast", "text": "",
		"effects": [{"op": "steal_card", "from": "deck", "amount": 1}, {"op": "recruit", "max_cost": 3}]})
	check(errs.is_empty(), "new ops validate: " + str(errs))
	for kw in ["oathbound", "rivalry", "legacy", "sunder", "bloom", "wither", "ember", "brood", "pickpocket", "muster"]:
		check(db.keywords.has(kw) and db.keywords[kw]["text"] != "", "keyword tooltip " + kw)
	check(db.keywords["wither"].get("harmful", false) and db.keywords["corrupted"].get("harmful", false), "curses are harmful")
	runner.kw1_cleanup()
	completed = true
