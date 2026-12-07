extends "res://tests/suite.gd"
# Every champion has a Champion Mark of its own (tools/champion_marks.py, 2026-12-05): it loads, only its champion can
# carry it, it plays a whole bot battle without engine errors, and a few marks do exactly what they say.
const Marks = preload("res://src/progression/marks.gd")
const Progression = preload("res://src/progression/progression.gd")
const SaveSystem = preload("res://src/save/save_system.gd")
const Effects = preload("res://src/engine/effects.gd")

var _bundled = null

func bdb():
	if _bundled == null:
		_bundled = runner.bundled_db()
	return _bundled

func game(d, powers = []):
	var gm = Combat.new(d, 7)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	gm.setup({"player": {"cards": filler, "powers": powers}, "enemy": {"cards": filler}})
	gm.apply({"type": "mulligan", "player": 0, "indices": []})
	gm.apply({"type": "mulligan", "player": 1, "indices": []})
	for pl in gm.players:
		pl["hand"] = []
		pl["gems"] = 10
		pl["mana"] = 10
	return gm

func play(gm, id, target = -1):
	gm.players[0]["hand"] = [id]
	gm.priority = 0
	return gm.apply({"type": "play", "player": 0, "index": 0, "target": target})

func mark_power(d, champ):
	var m = Marks.new(d, Progression.new(d, SaveSystem.new().new_profile("t")))
	var mid = m.own_mark(champ)
	return d.marks[mid]["power"] if mid != "" else ""

func test_every_champion_has_its_own_mark():
	var d = bdb()
	var m = Marks.new(d, Progression.new(d, SaveSystem.new().new_profile("t")))
	var powers = {}
	for cid in d.champions:
		var mid = m.own_mark(cid)
		check(mid != "", cid + " has a mark of its own")
		if mid == "":
			continue
		check(d.powers.has(d.marks[mid]["power"]), mid + ": its power loads")
		check(not powers.has(d.marks[mid]["power"]), mid + ": its power is its own")
		powers[d.marks[mid]["power"]] = cid
		check(m.ids_for(cid)[0] == mid, cid + ": its own mark comes first")
	check(powers.size() == d.champions.size(), "one mark per champion: %d of %d" % [powers.size(), d.champions.size()])
	completed = true

func test_every_mark_plays_a_bot_battle():
	var d = bdb()
	var fired = 0
	var played = 0
	var ids = d.champions.keys()
	ids.sort()
	for cid in ids:
		var pw = mark_power(d, cid)
		var deck = d.champions[cid].get("starter_deck", "")
		if pw == "" or not d.decks.has(deck):
			continue
		var g = Combat.new(d, 17)
		g.setup({"player": {"deck": deck, "powers": [pw]}, "enemy": {"deck": "base:starter_veyra"}})
		var bots = [AIPlayer.new("midrange"), AIPlayer.new("aggressive")]
		var steps = 0
		while g.phase != "over" and g.error == "" and steps < 2500:
			steps += 1
			var p = g.priority
			if g.phase == "mulligan":
				p = 0 if not g.players[0]["mulligan_done"] else 1
			if not g.choices.is_empty():
				p = int(g.choices[0].get("player", p))
			if not g.apply(bots[p].choose(g, p)):
				check(false, "%s: illegal AI action in %s" % [cid, g.phase])
				break
		check(g.error == "", "%s: no engine error with its mark (%s)" % [cid, g.error])
		played += 1
		for key in g.players[0]["uses"]:
			if str(key).begins_with(pw + ":"):
				fired += 1
				break
	check(played == d.champions.size(), "every champion played: %d" % played)
	# Some marks wait for a rare moment (round 7, half Nexus, a Gambit), so not every one fires in one battle.
	check(fired >= played * 3 / 4, "most marks fired in their battle: %d of %d" % [fired, played])
	completed = true

func test_mark_veyra_rewards_surviving_damage():
	# 3-star (kit rework): summoned allies get Regeneration; 6-star: an ally that survives damage hits back.
	var d = bdb()
	var gm = game(d, [mark_power(d, "base:champ_veyra")])
	Effects.run_list(gm, [{"op": "summon", "card": "base:duelist"}], {"player": 0, "source": -1})
	gm._settle()
	var u = gm.players[0]["board"][-1]
	check(gm.has_kw(u, "regeneration"), "Veyra's mark: a summoned ally gets Regeneration")
	var gm6 = game(d, [d.marks["base:mark_veyra_6"]["power"]])
	var a = runner.put(gm6, 0, "base:duelist")
	var foe = runner.put(gm6, 1, "base:duelist")
	var foe_hp = gm6.health_of(foe)
	Effects.run_list(gm6, [{"op": "damage", "target": "chosen", "amount": 1}], {"player": 1, "source": -1, "target": a["uid"]})
	gm6._settle()
	check(gm6.health_of(foe) == foe_hp - gm6.power_of(a), "Veyra's 6-star mark: the survivor deals its Power to an enemy")
	completed = true

func test_mark_kessa_keeps_the_first_ephemeral():
	# kit rework: the 6-star Mark keeps every Ephemeral ally
	var d = bdb()
	var gm = game(d, [d.marks["beyond:mark_kessa_6"]["power"]])
	var eph = d.cards.keys().filter(func(id): return d.cards[id].get("type", "") == "unit" and d.cards[id].get("keywords", []).has("ephemeral") and not d.cards[id].get("champion", false) and int(d.cards[id].get("cost", 9)) <= 3)
	check(not eph.is_empty(), "an Ephemeral unit to play")
	check(play(gm, eph[0]), "played " + eph[0])
	gm._settle()
	var u = gm.players[0]["board"][-1]
	check(not gm.has_kw(u, "ephemeral"), "Kessa's 6-star mark: an Ephemeral ally loses Ephemeral")
	check(play(gm, eph[0]), "a second one")
	gm._settle()
	check(not gm.has_kw(gm.players[0]["board"][-1], "ephemeral"), "every Ephemeral ally (no per-round cap since the overhaul)")
	completed = true

func test_mark_teremun_and_linnet_hit_the_enemy_side():
	# kit rework: Linnet's signature relic plants the doll; Teremun's 6-star Mark taxes the whole enemy hand
	var d = bdb()
	var gm = Combat.new(d, 7)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	gm.setup({"player": {"cards": filler, "powers": [d.marks["beyond:mark_teremun_6"]["power"], "beyond:relic_glass_eye"]}, "enemy": {"cards": filler}})
	gm.apply({"type": "mulligan", "player": 0, "indices": []})
	gm.apply({"type": "mulligan", "player": 1, "indices": []})
	var dolls = gm.players[1]["board"].filter(func(u): return d.base_of(u["card"]) == "beyond:cursed_doll")
	check(dolls.size() == 1, "Linnet's relic: a Cursed Doll on the enemy side at Round Start")
	var taxed = 0
	for i in range(gm.players[1]["hand"].size()):
		var cid = gm.players[1]["hand"][i]
		d.materialize(cid)
		if int(d.cards[cid]["cost"]) > int(d.cards[d.base_of(cid)]["cost"]):
			taxed += 1
	check(taxed == gm.players[1]["hand"].size() and taxed >= 1, "Teremun's 6-star mark: every enemy card costs more: %d" % taxed)
	completed = true

func test_mark_lio_makes_a_spark_for_each_spell():
	# uniqueness pass: the Mark no longer echoes the spell (crown_of_echoes does); every spell makes a Fleeting Spark
	var d = bdb()
	var gm = game(d, [mark_power(d, "base:champ_lio")])
	var foe = runner.put(gm, 1, "base:duelist")
	check(play(gm, "base:spark", foe["uid"]), "Spark in round 1")
	gm._settle()
	var hand = gm.players[0]["hand"]
	check(hand.size() == 1 and str(hand[0]).begins_with("base:spark"), "the cast Spark leaves a new Spark in hand: %s" % [hand])
	var foe2 = runner.put(gm, 1, "base:duelist")
	check(play(gm, "base:spark", foe2["uid"]), "a second Spark")
	gm._settle()
	check(gm.players[0]["hand"].size() == 1, "the second spell makes one too")
	completed = true
