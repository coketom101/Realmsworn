extends "res://tests/suite.gd"
# The rules of the ten champions of the eight small lands (src/engine/small_lands.gd, card_rewrite.gd; 2026-12-22).
const Effects = preload("res://src/engine/effects.gd")
const SmallLands = preload("res://src/engine/small_lands.gd")
const Heroics = preload("res://src/engine/heroics.gd")
var made = []

func game(config = {}):
	var gm = Combat.new(db, 7)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	var side = {"cards": filler}
	side.merge(config)
	gm.setup({"rules": Combat.RULES, "player": side, "enemy": {"cards": filler}})
	for p in range(2):
		gm.apply({"type": "mulligan", "player": p, "indices": []})
	for pl in gm.players:
		pl["hand"] = []
		pl["gems"] = 10
		pl["mana"] = 10
	return gm

func run(gm, list, p = 0, source = -1, extra = {}):
	var ctx = {"player": p, "source": source}
	ctx.merge(extra)
	Effects.run_list(gm, list, ctx)
	gm._resolve_events()
	gm._check_deaths()

# A card for one test (db.cards is shared by the whole run, so drop() takes them out again).
func add(id, info):
	var c = {"id": "t:" + id, "name": id, "type": "unit", "cost": 1, "power": 2, "health": 2, "text": ""}
	c.merge(info, true)
	if c["type"] != "unit":
		c.erase("power")
		c.erase("health")
	db.cards[c["id"]] = c
	db.invalidate_champion_index()
	return c["id"]

func drop():
	for id in db.cards.keys():
		if str(id).begins_with("t:"):
			db.cards.erase(id)
	for id in db.items.keys():
		if str(id).begins_with("expansion1:ink_"):
			db.items.erase(id)
	db.invalidate_champion_index()

func play(gm, id, target = -1):
	gm.priority = 0
	gm.players[0]["mana"] = 10
	gm.players[0]["hand"].append(id)
	return gm.apply({"type": "play", "player": 0, "index": gm.players[0]["hand"].size() - 1, "target": target})

func test_tumble_happens_again_with_the_next_card():
	var a = add("tile", {"tumble": [{"op": "damage", "target": "enemy_nexus", "amount": 2}]})
	var gm = game()
	var foe = gm.players[1]["nexus"]
	play(gm, a)
	check(foe - gm.players[1]["nexus"] == 2, "it happens when played")
	play(gm, "base:recruit")
	check(foe - gm.players[1]["nexus"] == 4, "and again when the next card is played")
	play(gm, "base:recruit")
	check(foe - gm.players[1]["nexus"] == 4, "but no more after that")
	check(int(gm.players[0]["counters"].get("tumbles", 0)) == 1, "tumbles counts")
	run(gm, [{"op": "tumble", "count": 2}])
	check(foe - gm.players[1]["nexus"] == 6, "op tumble reaches two cards back")
	gm._start_round()
	run(gm, [{"op": "tumble", "count": 5}])
	check(foe - gm.players[1]["nexus"] == 6, "a new round starts a new line")
	drop()
	completed = true

func test_an_ultimate_that_never_burns_out():
	var gm = game()
	run(gm, [{"op": "overcharge", "toll": 3}, {"op": "charge_ultimate", "amount": 50}])
	var u = gm.players[0]["ult"]
	check(int(u["points"]) * 2 == int(u["need"]), "half charged, with an Ultimate made on the spot")
	run(gm, [{"op": "charge_ultimate", "amount": 50}])
	var hp = gm.players[0]["nexus"]
	gm.priority = 0
	check(gm.apply({"type": "ultimate", "player": 0}), "the first one goes off")
	check(gm.players[0]["nexus"] == hp, "and is free")
	check(not gm.can_ultimate(0), "it has to charge again")
	run(gm, [{"op": "charge_ultimate", "amount": 100}])
	gm.priority = 0
	hp = gm.players[0]["nexus"]
	check(gm.apply({"type": "ultimate", "player": 0}), "the second one goes off too")
	check(gm.players[0]["nexus"] <= hp - 3 + 9 and int(gm.players[0].get("nexus_lost", 0)) == 3, "and costs 3 Nexus health")
	run(gm, [{"op": "charge_ultimate", "amount": 100}])
	gm.players[0]["nexus"] = 3
	gm.priority = 0
	check(not gm.can_ultimate(0), "never your last health")
	completed = true

func test_guards_and_stolen_powers():
	var gm = game()
	run(gm, [{"op": "raise_guard", "amount": 3}])
	check(int(gm.players[1]["guard"]["left"]) == 3, "the enemy has a guard bar")
	var some = db.powers.keys().filter(func(id): return db.powers[id].get("abilities", []).any(func(a): return a["trigger"] == "round_start"))
	gm.players[1]["powers"] = [some[0]]
	run(gm, [{"op": "batter", "amount": 3}])
	check(int(gm.players[0]["counters"].get("guard_breaks", 0)) == 1, "broken")
	run(gm, [{"op": "steal_power", "otherwise": [{"op": "draw", "amount": 1}]}])
	check(gm.players[1]["powers"].is_empty() and gm.players[0]["powers"] == [some[0]], "the power changed sides")
	check(gm.players[0]["persist"]["powers_stolen"] == [some[0]], "the adventure hears of it")
	run(gm, [{"op": "steal_power", "otherwise": [{"op": "draw", "amount": 1}]}])
	check(gm.players[0]["hand"].size() == 1, "nothing left to take: the other effect")
	completed = true

func test_bribes_cost_gold():
	var a = add("bought", {"bribe": 10, "abilities": [{"trigger": "on_summon", "conditions": [{"type": "bribed"}],
		"effects": [{"op": "draw", "amount": 1}]}]})
	var gm = game({"purse": 15})
	play(gm, a)
	check(SmallLands.purse(gm, 0) == 5 and gm.players[0]["hand"].size() == 1, "10 gold for a card")
	gm.players[0]["hand"] = []
	play(gm, a)
	check(SmallLands.purse(gm, 0) == 5 and gm.players[0]["hand"].is_empty(), "too little gold: a plain unit")
	run(gm, [{"op": "fill_purse", "amount": 20}])
	gm.priority = 0
	gm.players[0]["hand"] = [a]
	gm.apply({"type": "play", "player": 0, "index": 0, "target": -1, "bribe": false})
	check(SmallLands.purse(gm, 0) == 25, "bribe false keeps the gold")
	check(int(gm.players[0]["persist"]["purse_left"]) == 5, "what is left travels to the adventure")
	drop()
	completed = true

func test_two_thrones():
	var gm = game()
	var full = gm.players[0]["nexus"]
	run(gm, [{"op": "second_throne", "percent": 50}])
	gm.priority = 0
	check(gm.legal_actions(0).any(func(a): return a["type"] == "throne"), "you may change thrones")
	check(gm.apply({"type": "throne", "player": 0}), "you do")
	check(gm.players[0]["nexus"] == int(round(full / 2.0)) and gm.priority == 0, "the second throne is your Nexus now")
	check(not gm.apply({"type": "throne", "player": 0}), "once a round")
	gm.damage_nexus(0, 999)
	gm._check_winner()
	check(gm.phase != "over" and gm.players[0]["nexus"] == full, "it falls and the first one takes over")
	check(gm.base_nexus(0) == full, "the adventure keeps your own Nexus")
	gm._resolve_events()
	gm.damage_nexus(0, 999)
	gm._check_winner()
	check(gm.phase == "over" and gm.winner == 1, "both have fallen")
	completed = true

func _inks():
	for row in [["bigger", {"numbers": 2}], ["wider", {"targets": "all"}], ["again", {"again": true}], ["smaller", {"numbers": -1}]]:
		db.items["expansion1:ink_" + row[0]] = {"id": "expansion1:ink_" + row[0], "name": row[0], "rarity": "epic", "archetype": "rewrite",
			"applies_to": ["unit", "spell", "landmark", "equipment"], "rewrite": row[1]}

func test_rewriting_a_card():
	_inks()
	var a = add("bolt", {"type": "spell", "speed": "fast", "cost": 2, "target": "enemy_unit", "text": "Deal 2 to an enemy. Draw 1.",
		"effects": [{"op": "damage", "target": "chosen", "amount": 2}, {"op": "draw", "amount": 1}]})
	var big = db.cards[SmallLands.rewritten(db, a, "bigger")]
	check(big["text"] == "Deal 4 to an enemy. Draw 2." and int(big["effects"][0]["amount"]) == 4, "bigger numbers: " + big["text"])
	var wide = db.cards[SmallLands.rewritten(db, a, "wider")]
	check(wide["text"] == "Deal 2 to all enemies. Draw 1." and not wide.has("target"), "all enemies: " + wide["text"])
	check(db.cards[SmallLands.rewritten(db, a, "again")]["effects"].size() == 4, "twice")
	check(db.cards[SmallLands.rewritten(db, a, "smaller")]["effects"][0]["amount"] == 1, "smaller")
	check(int(db.cards[a]["effects"][0]["amount"]) == 2, "the plain card stays as it was")
	check(SmallLands.rewritten(db, "base:recruit", "wider") == "", "a card with no such words is left alone")
	var gm = game()
	gm.players[0]["hand"] = [a]
	run(gm, [{"op": "rewrite", "ask": true}])
	check(gm.choices.size() == 1 and gm.choices[0]["options"].size() == 3, "you choose among the rewritten cards")
	gm.priority = 0
	var pick = gm.choices[0]["options"][1]
	check(gm.apply({"type": "choose", "player": 0, "index": 1}), "chosen")
	check(gm.players[0]["hand"] == [pick] and int(gm.players[0]["counters"].get("rewrites", 0)) == 1, "it is in your hand")
	gm.players[1]["hand"] = [a]
	run(gm, [{"op": "rewrite", "side": "enemy", "rewrite": "smaller"}])
	check(gm.card(gm.players[1]["hand"][0])["effects"][0]["amount"] == 1, "the enemy's card got smaller")
	drop()
	completed = true

func test_a_beast_climbs_and_bursts_out():
	var a = add("beast", {"climbs": 3, "cost": 8})
	var gm = game()
	gm.players[0]["deck"] = ["base:recruit", "base:recruit", "base:recruit", "base:recruit"]
	run(gm, [{"op": "herd", "card": a}])
	check(gm.players[0]["deck"].size() == 5 and gm.players[0]["deck"][4] == a, "at the bottom")
	run(gm, [{"op": "climb"}])
	check(gm.db.base_of(gm.players[0]["deck"][1]) == a, "three cards up")
	run(gm, [{"op": "climb"}])
	check(gm.players[0]["board"].size() == 1 and gm.players[0]["deck"].size() == 4, "it bursts out at the top")
	check(gm.power_of(gm.players[0]["board"][0]) == 4, "two climbs: +2|+2 (%d)" % gm.power_of(gm.players[0]["board"][0]))
	gm.players[0]["deck"].push_front(a)
	gm.draw_card(0)
	check(gm.players[0]["board"].size() == 2 and gm.players[0]["hand"].is_empty(), "drawn: it bursts out, and it was your draw")
	check(int(gm.players[0]["counters"].get("bursts", 0)) == 2, "bursts counts")
	drop()
	completed = true

func test_copies_in_the_deck():
	var a = add("ooze", {"abilities": [{"trigger": "on_summon", "effects": [{"op": "buff", "target": "self", "power": {"copies_in_deck": "t:ooze"},
		"health": {"copies_in_deck": "t:ooze"}, "duration": "permanent"}]}]})
	var gm = game()
	run(gm, [{"op": "shuffle_into_deck", "card": a, "count": 3}])
	gm.players[0]["deck"].append(gm.db.with_mods(a, -1))
	play(gm, a)
	check(gm.power_of(gm.players[0]["board"][0]) == 6, "2 and one for each of the four (%d)" % gm.power_of(gm.players[0]["board"][0]))
	drop()
	completed = true

func test_a_champion_that_calms_down():
	var calms = {"power": 1, "health": 1}
	add("rage1", {"champion": true, "calms": calms, "level_up": {"counter": "rage", "at_least": 2, "into": "t:rage2"}})
	add("rage2", {"champion": true, "token": true, "power": 5, "health": 5, "calms": calms, "level_up": {"counter": "rage", "at_least": 4, "into": "t:rage3"}})
	add("rage3", {"champion": true, "token": true, "power": 9, "health": 9, "calms": calms})
	var gm = game()
	play(gm, "t:rage1")
	var u = gm.players[0]["board"][0]
	run(gm, [{"op": "add_counter", "counter": "rage", "amount": 4}])
	gm._settle()
	check(u["card"] == "t:rage3" and gm.power_of(u) == 9, "two level-ups at once")
	run(gm, [{"op": "boil_over", "target": "self"}], 0, u["uid"])
	check(int(gm.players[0]["counters"]["champion_levelups"]) == 3, "boiling over is a level-up")
	gm._end_round()
	check(u["card"] == "t:rage1" and int(gm.players[0]["counters"].get("rage", 0)) == 0, "calm again")
	check(gm.power_of(u) == 5, "it keeps +1|+1 for each of the three (%d)" % gm.power_of(u))
	gm._settle()
	check(u["card"] == "t:rage1", "and stays calm")
	drop()
	completed = true

func test_the_nexus_fights():
	var gm = game()
	run(gm, [{"op": "arm_nexus", "power": 3, "keyword": "overwhelm"}])
	var a = runner.put(gm, 0, "base:recruit")
	var b = runner.put(gm, 1, "base:recruit")
	b["health"] = 2
	var foe = gm.players[1]["nexus"]
	gm.priority = 0
	gm.players[0]["attack_token"] = true
	check(gm.apply({"type": "attack", "player": 0, "attackers": [{"attacker": a["uid"]}]}), "attack")
	check(gm.find_unit(b["uid"]) == null and foe - gm.players[1]["nexus"] == 1, "the Nexus kills the weakest enemy, 1 goes through")
	gm.apply({"type": "block", "player": 1, "blocks": {}})
	gm.apply({"type": "pass", "player": 0})
	while gm.phase != "main":
		gm.apply({"type": "pass", "player": gm.priority})
	var c = runner.put(gm, 1, "base:recruit")
	c["health"] = 9
	gm.priority = 1
	gm.players[1]["attack_token"] = true
	gm.apply({"type": "attack", "player": 1, "attackers": [{"attacker": c["uid"]}]})
	gm.apply({"type": "block", "player": 0, "blocks": {}})
	while gm.phase != "main":
		gm.apply({"type": "pass", "player": gm.priority})
	check(c["damage"] == 3, "it strikes back at what hits it (%d)" % c["damage"])
	check(int(gm.players[0]["counters"].get("nexus_blows", 0)) == 2, "nexus_blows counts")
	completed = true
