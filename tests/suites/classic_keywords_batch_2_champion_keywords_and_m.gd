extends "res://tests/suite.gd"
# K. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.eywords batch 2 (champion keywords and more)

func test_kw2_champion_keywords():
	var g = make_game()
	# Herald draws a champion; Echo of Legend, Warcry and Inspire follow your champion; Ascendant counts level-ups
	g.players[0]["deck"] = ["base:spark", "base:veyra", "base:recruit"]
	runner.kw1_card("kw1:herald", 1, 1, ["herald"])
	g.summon(0, "kw1:herald")
	g._resolve_events()
	check(g.players[0]["hand"].has("base:veyra") and g.players[0]["deck"].size() == 2, "Herald draws the champion")
	var champ = runner.put(g, 0, runner.kw1_card("kw1:champ", 3, 3, [], {"champion": true, "level_up": {"counter": "kw1_lv", "at_least": 1, "into": "kw1:champ2"}}))
	runner.kw1_card("kw1:champ2", 4, 4, [], {"champion": true})
	var echo = runner.put(g, 0, runner.kw1_card("kw1:echo", 1, 1, ["echo_of_legend"]))
	var asc = runner.put(g, 0, runner.kw1_card("kw1:asc", 1, 1, ["ascendant"]))
	var insp = g.summon(0, runner.kw1_card("kw1:insp", 1, 1, ["inspire"]))
	g._resolve_events()
	check(champ["power"] == 4 and champ["health"] == 4, "Inspire: champions +1|+1")
	g.players[0]["counters"]["kw1_lv"] = 1
	g._settle()
	check(champ["card"] == "kw1:champ2" and echo["power"] == 3 and echo["health"] == 3, "Echo of Legend: +2|+2 on a level-up")
	check(g.power_of(asc) == 3 and g.health_of(asc) == 3, "Ascendant: +2|+2 per level-up")
	var cry = runner.put(g, 0, runner.kw1_card("kw1:cry", 1, 1, ["warcry"]))
	g.apply({"type": "attack", "player": 0, "attackers": [{"attacker": champ["uid"]}]})
	check(g.power_of(cry) == 2 and g.health_of(cry) == 2, "Warcry: +1|+1 when the champion attacks")
	# Mantle and Martyr when a champion dies / a unit dies
	var g2 = make_game()
	var heir = runner.put(g2, 0, runner.kw1_card("kw1:mantle", 1, 1, ["mantle"]))
	var hero = runner.put(g2, 0, runner.kw1_card("kw1:hero", 2, 2, ["overwhelm", "sunder"], {"champion": true, "stacks": {"sunder": 2}}))
	var martyr = runner.put(g2, 0, runner.kw1_card("kw1:martyr", 1, 1, ["martyr"]))
	var hero2 = runner.put(g2, 0, runner.kw1_card("kw1:hero2", 2, 2, [], {"champion": true}))
	martyr["doomed"] = true
	g2._check_deaths()
	g2._resolve_events()
	check(hero2["power"] == 4 and hero2["health"] == 4, "Martyr: champions +2|+2")
	hero["doomed"] = true
	g2._check_deaths()
	g2._resolve_events()
	check(g2.has_kw(heir, "overwhelm") and g2.stacks_of(heir, "sunder") == 2 and heir["power"] == 2, "Mantle takes the champion's keywords and stacks")
	runner.kw1_cleanup()
	completed = true

func test_kw2_combat_keywords():
	# Afterimage: an Ephemeral copy without Afterimage
	var g = make_game()
	var ghost = runner.put(g, 0, runner.kw1_card("kw1:ghost", 2, 2, ["afterimage"]))
	ghost["doomed"] = true
	g._check_deaths()
	g._resolve_events()
	var copies = g.players[0]["board"].filter(func(x): return x["card"] == "kw1:ghost")
	check(copies.size() == 1 and g.has_kw(copies[0], "ephemeral") and not g.has_kw(copies[0], "afterimage"), "Afterimage copy")
	copies[0]["doomed"] = true
	g._check_deaths()
	g._resolve_events()
	check(g.players[0]["board"].is_empty(), "the copy does not copy itself")
	# Brimming
	var g2 = make_game()
	var hoard = runner.put(g2, 0, runner.kw1_card("kw1:brimming", 1, 1, ["brimming"]))
	g2.players[0]["hand"] = ["base:spark", "base:spark", "base:spark", "base:spark", "base:spark"]
	check(g2.power_of(hoard) == 3, "Brimming: +1|+0 per card beyond 3")
	# Undertow returns a weaker attacker to hand
	var g3 = make_game()
	var att = runner.put(g3, 0, runner.kw1_card("kw1:weak", 1, 3))
	var tide = runner.put(g3, 1, runner.kw1_card("kw1:tide", 3, 3, ["undertow"]))
	g3.apply({"type": "attack", "player": 0, "attackers": [{"attacker": att["uid"]}]})
	g3.apply({"type": "block", "player": 1, "blocks": {att["uid"]: tide["uid"]}})
	check(g3.find_unit(att["uid"]) == null and g3.players[0]["hand"].has("kw1:weak"), "Undertow returns the attacker")
	# Thorns, Grudge, Momentum, Scavenger, Spellbound
	var g4 = make_game()
	var a4 = runner.put(g4, 0, runner.kw1_card("kw1:a4", 2, 5, ["momentum"]))
	var thorn = runner.put(g4, 1, runner.kw1_card("kw1:thorn", 0, 5, [], {"stacks": {"thorns": 2}}))
	runner.fight(g4, a4, thorn)
	check(a4["damage"] == 2, "Thorns 2 hits the striker")
	check(a4["power"] == 3, "Momentum: +1|+0 for good on attack")
	var g5 = make_game()
	var grudge = runner.put(g5, 0, runner.kw1_card("kw1:grudge", 1, 1, ["grudge"]))
	var scav = runner.put(g5, 0, runner.kw1_card("kw1:scav", 1, 1, ["scavenger"]))
	var friend = runner.put(g5, 0, "base:recruit")
	var foe = runner.put(g5, 1, "base:recruit")
	friend["doomed"] = true
	foe["doomed"] = true
	g5._check_deaths()
	g5._resolve_events()
	check(grudge["power"] == 2 and grudge["health"] == 1, "Grudge: +1|+0 when an ally dies")
	check(scav["power"] == 2 and scav["health"] == 2, "Scavenger: +1|+1 when an enemy dies")
	var bound = runner.put(g5, 0, runner.kw1_card("kw1:bound", 1, 1, ["spellbound"]))
	g5._broadcast(0, "spell_cast", {"event_card": "base:spark"})
	g5._resolve_events()
	check(g5.power_of(bound) == 2 and bound["power"] == 1, "Spellbound: +1|+0 this round when you cast a spell")
	var omen_g = make_game()
	omen_g.players[0]["deck"] = ["base:spark", "base:recruit", "base:bolt"]
	omen_g.summon(0, runner.kw1_card("kw1:omen", 1, 1, ["omen"]))
	omen_g._resolve_events()
	check(not omen_g.choices.is_empty() and omen_g.choices[0]["kind"] == "top", "Omen asks to Foresee")
	runner.kw1_cleanup()
	completed = true
