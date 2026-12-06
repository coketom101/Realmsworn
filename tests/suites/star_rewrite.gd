extends "res://tests/suite.gd"
# Overhaul Phase 2 star powers (tools/star_rewrite.py): the engine words they added (op echo, op share_keywords,
# op mirror_strongest, the max_power filter, keyword rules frostbite.shatter and deep.threshold), the signature
# card item a 5-star puts on the champion card, and a few of the rewritten stars working in a battle.
const Effects = preload("res://src/engine/effects.gd")
const Progression = preload("res://src/progression/progression.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const SaveSystem = preload("res://src/save/save_system.gd")

func put(g, p, id):
	return runner.put(g, p, id)

func end_round(g):
	runner.end_round(g)

func run_effect(g, effect, extra = {}):
	runner.run_effect(g, effect, extra)

func fire(g, p, trigger, info = {}):
	g._fire_powers(p, trigger, info)
	g._resolve_events()
	g._check_deaths()
	g._settle()

func test_echo_makes_a_trigger_go_off_again():
	var g = make_game(["base:star_veyra_6"])
	var ally = put(g, 0, "base:troll")
	run_effect(g, {"op": "damage", "target": "chosen", "amount": 1}, {"target": ally["uid"]})
	check(int(g.players[0]["counters"].get("bled_round", 0)) == 1, "without echo one survival counts once: %s" % g.players[0]["counters"].get("bled_round", 0))
	run_effect(g, {"op": "echo", "trigger": "ally_survives_damage", "amount": 1})
	check(int(g.players[0].get("echo", {}).get("ally_survives_damage", 0)) == 1, "echo is stored for the side")
	run_effect(g, {"op": "damage", "target": "chosen", "amount": 1}, {"target": ally["uid"]})
	check(int(g.players[0]["counters"].get("bled_round", 0)) == 3, "with echo it goes off twice: %s" % g.players[0]["counters"].get("bled_round", 0))
	for i in range(5):
		g.add_echo(0, "ally_survives_damage", 1)
	g.players[0]["counters"]["bled_round"] = 0
	run_effect(g, {"op": "damage", "target": "chosen", "amount": 1}, {"target": ally["uid"]})
	check(int(g.players[0]["counters"].get("bled_round", 0)) == 1 + Combat.MAX_ECHO, "echo is capped at MAX_ECHO repeats")
	completed = true

func test_veyra_round_end_bleeds_the_enemy_nexus():
	var g = make_game(["base:star_veyra_6"])
	var ally = put(g, 0, "base:troll")
	var nexus = g.players[1]["nexus"]
	run_effect(g, {"op": "damage", "target": "chosen", "amount": 1}, {"target": ally["uid"]})
	run_effect(g, {"op": "damage", "target": "chosen", "amount": 1}, {"target": ally["uid"]})
	fire(g, 0, "round_end")
	check(g.players[1]["nexus"] == nexus - 2, "2 survivals this round: 2 damage at Round End (%d)" % (nexus - g.players[1]["nexus"]))
	check(int(g.players[0]["counters"].get("bled_round", 0)) == 0, "the count starts again")
	completed = true

func test_max_power_filter():
	var g = make_game()
	var small = put(g, 1, "base:recruit")
	var big = put(g, 1, "base:colossus")
	g.players[0]["counters"]["dread"] = 3
	run_effect(g, {"op": "stun", "target": "all_enemies", "max_power": {"sub": [{"counter": "dread"}, 1]}})
	check(small["stunned"], "an enemy under the line is stunned")
	check(not big["stunned"], "a bigger enemy is not")
	completed = true

func test_mordaunt_six_star_stuns_below_dread():
	var g = make_game(["base:star_mordaunt_6"])
	var small = put(g, 1, "base:recruit")
	var big = put(g, 1, "base:colossus")
	g.players[0]["counters"]["dread"] = g.power_of(small) + 1
	fire(g, 0, "round_start")
	check(small["stunned"] and not big["stunned"], "Round Start stuns enemies with less Power than your Dread")
	completed = true

func test_frostbite_shatter_rule():
	var g = make_game(["base:star_ysolde_6"])
	fire(g, 0, "game_start")
	var e = put(g, 1, "base:brute")
	var mine = put(g, 0, "base:colossus")
	run_effect(g, {"op": "frostbite", "target": "chosen"}, {"target": e["uid"]})
	check(e["frozen"], "the enemy is Frostbitten")
	run_effect(g, {"op": "damage", "target": "chosen", "amount": 1}, {"target": e["uid"]})
	check(not g.players[1]["board"].has(e), "1 damage shatters a Frostbitten enemy")
	mine["frozen"] = true
	run_effect(g, {"op": "damage", "target": "chosen", "amount": 1}, {"target": mine["uid"]})
	check(g.players[0]["board"].has(mine), "the rule is on enemies only: an own Frostbitten ally survives")
	completed = true

func test_deep_threshold_rule():
	var g = make_game()
	var u = put(g, 0, "base:recruit")
	u["keywords"].append("deep")
	g.players[0]["deck"] = []
	for i in range(20):
		g.players[0]["deck"].append("base:recruit")
	var p0 = g.power_of(u)
	run_effect(g, {"op": "keyword_rule", "keyword": "deep", "rule": "threshold", "amount": 10})
	check(g.power_of(u) == p0 + 3, "with the rule Deep works at 20 cards in the deck: %d -> %d" % [p0, g.power_of(u)])
	completed = true

func test_share_keywords_and_mirror_strongest():
	var g = make_game()
	var a = put(g, 0, "base:thistling")
	var b = put(g, 0, "base:thistling")
	var other = put(g, 0, "base:recruit")
	a["keywords"].append("elusive")
	b["keywords"].append("tough")
	run_effect(g, {"op": "share_keywords", "target": "all_allies", "with_subtype": "thistling"})
	check(g.has_kw(a, "tough") and g.has_kw(b, "elusive"), "Thistlings share their keywords")
	check(not g.has_kw(other, "elusive"), "units without the subtype are left out")
	a["power"] = 5
	a["health"] = 6
	var c = put(g, 0, "base:thistling")
	run_effect(g, {"op": "mirror_strongest", "target": "chosen", "with_subtype": "thistling"}, {"target": c["uid"]})
	check(g.power_of(c) >= 5 and g.health_of(c) >= 6, "the new Thistling takes the strongest one's stats: %d|%d" % [g.power_of(c), g.health_of(c)])
	check(g.has_kw(c, "elusive"), "and its keywords")
	completed = true

func test_tibbet_six_star_on_summon():
	var g = make_game(["base:star_tibbet_6"])
	var a = put(g, 0, "base:thistling")
	a["power"] = 4
	a["health"] = 4
	var c = g.summon(0, "base:thistling")
	g._resolve_events()
	g._settle()
	check(g.power_of(c) >= 4, "a summoned Thistling copies the strongest Thistling: %d" % g.power_of(c))
	completed = true

func test_tamsin_clock_strikes_thirteen():
	var g = make_game(["base:star_tamsin_6"])
	var nexus = g.players[1]["nexus"]
	g.players[0]["counters"]["hours"] = 12
	fire(g, 0, "card_played", {"card": "base:recruit"})
	check(g.players[1]["nexus"] == nexus - 13, "the 13th Hour deals 13 to the enemy Nexus")
	check(int(g.players[0]["counters"].get("hours", 0)) == 0, "and the clock starts again: %s" % g.players[0]["counters"].get("hours", 0))
	completed = true

func test_idris_six_star_wins_on_an_empty_deck():
	var g = make_game(["base:star_idris_6"])
	g.players[0]["hand"] = ["base:recruit", "base:recruit"]
	g.players[1]["deck"] = ["base:recruit", "base:recruit"]
	fire(g, 0, "round_end")
	check(g.players[1]["deck"].is_empty(), "two cards in hand mill two")
	check(g.winner == 0, "an empty enemy deck at Round End wins")
	completed = true

func _star_ids(prog, champ, n):
	var c = prog.active_constellation(champ)
	var ids = []
	for nd in db.constellations[c]["nodes"]:
		if nd["kind"] == "star" and int(nd.get("star", 0)) <= n:
			ids.append(nd["id"])
	prog.profile["constellations"][c] = ids

func test_five_star_puts_the_signature_item_on_the_champion():
	var champ = "base:champ_veyra"
	var card = db.champions[champ]["card"]
	var prog = Progression.new(db, SaveSystem.new().new_profile("t"))
	_star_ids(prog, champ, 4)
	var b4 = prog.start_bonuses(champ)
	check(not b4["items"].any(func(p): return p.get("card", "") == card), "no signature item below 5 stars")
	_star_ids(prog, champ, 5)
	var b5 = prog.start_bonuses(champ)
	var pairs = b5["items"].filter(func(p): return p.get("card", "") == card)
	check(pairs.size() == 1 and db.items.has(pairs[0]["item"]), "5 stars: one signature item for the champion card")
	if pairs.size() == 1:
		var item = db.items[pairs[0]["item"]]
		check(item.get("archetype", "") == "star_signature" and item.get("champion", "") == champ, "it is Veyra's own signature item")
		check(not item.get("keywords", []).is_empty(), "it brings a keyword")
		var run = AdventureRun.new(db)
		run.start("base:adv_ashen_road", champ, 5, b5)
		var with_item = run.state["deck"].filter(func(id): return db.base_of(id) == card and id.contains(pairs[0]["item"]))
		var copies = run.state["deck"].filter(func(id): return db.base_of(id) == card)
		check(not copies.is_empty() and with_item.size() == copies.size(), "every champion copy in the run deck carries it")
	completed = true

func test_every_base_champion_has_a_signature_item_at_five_stars():
	var prog = Progression.new(db, SaveSystem.new().new_profile("t"))
	for champ in db.champions:
		if not champ.begins_with("base:"):
			continue
		var card = db.champions[champ]["card"]
		_star_ids(prog, champ, 6)
		var found = prog.start_bonuses(champ)["items"].filter(func(p): return p.get("card", "") == card and db.items.has(p["item"]) and db.items[p["item"]].get("archetype", "") == "star_signature")
		check(found.size() == 1, champ + " carries one signature item at 5 stars")
		check(prog.start_bonuses(champ)["powers"].size() >= 5, champ + " star powers load")
	completed = true

func test_signature_items_are_never_offered():
	var prog = Progression.new(db, SaveSystem.new().new_profile("t"))
	var run = AdventureRun.new(db)
	run.start("base:adv_ashen_road", "base:champ_veyra", 3, prog.start_bonuses("base:champ_veyra"))
	for i in range(30):
		for id in run._pool("item", "items"):
			if db.items.has(id) and db.items[id].get("archetype", "") == "star_signature":
				check(false, "signature item offered: " + id)
				completed = true
				return
	completed = true
