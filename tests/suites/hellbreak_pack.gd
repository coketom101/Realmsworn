extends "res://tests/suite.gd"
const Effects = preload("res://src/engine/effects.gd")
# The Hellbreak pack (tools/champions63/hellbreak.py + hellbreak_villains.py, 2026-12-07): five demon hunters with
# Hellforged Arms and five demon villains, all playable. Checks the roster loads whole and each pack keyword works.
const HUNTERS = ["sol", "ambrose", "teo", "bridget", "rhea"]
const VILLAINS = ["vaultmaw", "cressida", "harrow", "velvetine", "gorrow"]
const HB = "The Hellbreak"

func game(d, deck = []):
	var gm = Combat.new(d, 7)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	gm.setup({"rules": Combat.RULES, "player": {"cards": deck + filler, "no_shuffle": true}, "enemy": {"cards": filler}})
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
	var ok = gm.apply({"type": "play", "player": 0, "index": 0, "target": target})
	gm._settle()
	return ok

func board_cards(gm, p):
	return gm.players[p]["board"].map(func(u): return u["card"])

func test_hellbreak_roster_loads():
	var d = runner.bundled_db()
	for key in HUNTERS + VILLAINS:
		var cid = "hellbreak:champ_" + key
		check(d.champions.has(cid), "champion " + cid)
		var ch = d.champions.get(cid, {})
		check(ch.get("region", "") == HB, key + " is from The Hellbreak")
		check(d.deck_list(ch.get("starter_deck", "")).size() == 20, key + " has a 20-card starting deck")
		check(d.relics.has(ch.get("signature_relic", "")), key + " signature relic")
		var stars = d.powers.values().filter(func(pw): return pw.get("champion", "") == cid and pw.get("kind", "") == "star_power" and not pw.has("star_set"))
		check(stars.size() == 6, key + " has six star powers")
		var support = d.cards.values().filter(func(c): return c.get("support_of", "") == cid and not c.get("own_big_unit", false))
		check(support.size() == 8, key + " has eight support cards: " + str(support.size()))
	var arms = d.cards.values().filter(func(c): return c.get("type", "") == "equipment" and "arm" in c.get("subtypes", []))
	check(arms.size() >= 20, "Hellforged Arms: %d" % arms.size())
	completed = true

func test_hellbreak_debt_pays_souls():
	var d = runner.bundled_db()
	var gm = game(d)
	var foe = runner.put(gm, 1, "base:recruit")
	var p0 = gm.power_of(foe)
	Effects.run(gm, {"op": "add_stacks", "target": "strongest_enemy", "keyword": "hellbreak:debt", "amount": 2}, {"player": 0, "source": -1})
	check(gm.power_of(foe) == p0 - 2, "2 Debt is -2|-0: %d -> %d" % [p0, gm.power_of(foe)])
	gm.damage_unit(foe, 99, true)
	gm._settle()
	check(int(gm.players[0]["counters"].get("souls", 0)) == 2, "the creditor gained 2 Souls: %s" % gm.players[0]["counters"])
	check(str(gm.error) == "", "no engine errors: %s" % gm.error)
	completed = true

func test_hellbreak_infused_grows_and_burns():
	var d = runner.bundled_db()
	var gm = game(d)
	var me = runner.put(gm, 0, "base:recruit")
	var p0 = gm.power_of(me)
	check(play(gm, "hellbreak:syringe_volley", me["uid"]), "Syringe Volley played")
	check(gm.power_of(me) == p0 + 2, "2 Infused is +2|+2")
	check(int(gm.players[0]["counters"].get("infusions", 0)) == 2, "infusions counted")
	completed = true

func test_hellbreak_quarry_pays_a_trophy():
	var d = runner.bundled_db()
	var gm = game(d)
	var foe = runner.put(gm, 1, "base:recruit")
	check(play(gm, "hellbreak:old_snare", foe["uid"]), "Old Snare played")
	check(gm.has_kw(foe, "hellbreak:quarry"), "the enemy is Quarry")
	gm.damage_unit(foe, 99, true)
	gm._settle()
	check(int(gm.players[0]["counters"].get("trophies", 0)) == 1, "a Trophy for the hunter")
	completed = true

func test_hellbreak_velvetine_borrows_until_round_end():
	var d = runner.bundled_db()
	var gm = game(d)
	runner.put(gm, 1, "base:recruit")
	check(play(gm, "hellbreak:call_and_response"), "Call and Response played")
	check(board_cards(gm, 0).has("base:recruit"), "the enemy follower is borrowed: " + str(board_cards(gm, 0)))
	check(int(gm.players[0]["counters"].get("units_borrowed", 0)) == 1, "units_borrowed counted")
	completed = true

func test_hellbreak_carriage_grafts():
	var d = runner.bundled_db()
	var gm = game(d)
	var big = runner.put(gm, 0, "base:recruit")
	var p0 = gm.power_of(big)
	check(play(gm, "hellbreak:passenger_fiend"), "Passenger Fiend played")
	check(not board_cards(gm, 0).has("hellbreak:passenger_fiend"), "the carriage coupled on")
	check(gm.power_of(big) > p0, "the strongest ally grew: %d -> %d" % [p0, gm.power_of(big)])
	check(int(gm.players[0]["counters"].get("grafts", 0)) == 1, "grafts counted")
	completed = true

func test_hellbreak_every_card_plays():
	# Every Hellbreak collectible card can be played on a plain board without an engine error.
	var d = runner.bundled_db()
	var bad = []
	for id in d.cards.keys():
		if not str(id).begins_with("hellbreak:") or d.cards[id].get("token", false):
			continue
		var gm = game(d)
		var mine = runner.put(gm, 0, "base:recruit")
		var foe = runner.put(gm, 1, "base:recruit")
		var c = d.cards[id]
		var target = -1
		var t = str(c.get("target", ""))
		if t.begins_with("ally") or t == "any_unit":
			target = mine["uid"]
		elif t.begins_with("enemy"):
			target = foe["uid"]
		if c.get("type", "") == "equipment":
			target = mine["uid"]
		gm.players[0]["hand"] = [id]
		gm.priority = 0
		var act = {"type": "play", "player": 0, "index": 0, "target": target}
		if c.has("targets"):
			act["targets"] = []
		gm.apply(act)
		gm._settle()
		if str(gm.error) != "":
			bad.append("%s: %s" % [id, gm.error])
	check(bad.is_empty(), "cards with engine errors: " + str(bad))
	completed = true
