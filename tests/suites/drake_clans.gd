extends "res://tests/suite.gd"
# The Drake Clans (tools/champions63/drakes.py + drakes_extras.py, 2026-12-07): ten Worlds Beyond champions and the
# set's keywords at work: Mount grafts a rider into a drake, Molt calls a bigger drake from the deck, Eggbound lays
# an egg that hatches, Breath scorches every enemy, and the set's adventure, foes, relics and powers load.
const KEYS = ["vashka", "kestrel", "thorvaxis", "rangva", "glimmerscale", "ysra", "tavi", "durga", "pip_and_cinder", "vyrrith"]
const DC = "The Drake Clans"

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

func kill(gm, u):
	gm.damage_unit(u, 99, true)
	gm._settle()

func board_cards(gm, p):
	return gm.players[p]["board"].map(func(u): return u["card"])

func test_drake_clans_roster_and_set():
	var d = runner.bundled_db()
	for key in KEYS:
		var cid = "beyond:champ_" + key
		check(d.champions.has(cid), "champion " + cid)
		var ch = d.champions.get(cid, {})
		check(ch.get("region", "") == DC, key + " is from The Drake Clans")
		check(d.deck_list(ch.get("starter_deck", "")).size() == 20, key + " has a 20-card starting deck")
		check(d.relics.has(ch.get("signature_relic", "")), key + " signature relic")
		var stars = d.powers.values().filter(func(pw): return pw.get("champion", "") == cid and pw.get("kind", "") == "star_power" and not pw.has("star_set"))
		check(stars.size() == 6, key + " has six star powers")
		var support = d.cards.values().filter(func(c): return c.get("support_of", "") == cid and not c.get("own_big_unit", false))
		check(support.size() == 8, key + " has eight support cards: " + str(support.size()))
	check(d.champions.values().filter(func(c): return c.get("region", "") == DC).size() == 10, "ten Drake Clans champions")
	check(d.adventures.has("beyond:adv_burning_aeries"), "The Burning Aeries adventure")
	check(d.relics.has("beyond:relic_heart_of_the_first_wyrm"), "the set's legendary relic")
	check(d.powers.has("beyond:power_sky_of_fire"), "the set's legendary power")
	check(d.items.has("beyond:item_brood_bond"), "the set's subtype items")
	completed = true

func test_drake_clans_mount_grafts_into_a_drake():
	var d = runner.bundled_db()
	var gm = game(d)
	var drake = runner.put(gm, 0, "beyond:husk_drake")
	var p0 = gm.power_of(drake)
	check(play(gm, "beyond:clan_lancer"), "Clan Lancer played")
	check(not board_cards(gm, 0).has("beyond:clan_lancer"), "the rider left the board to mount up")
	check(gm.power_of(drake) > p0, "the drake carries the rider: %d -> %d" % [p0, gm.power_of(drake)])
	check(str(gm.error) == "", "no engine errors: %s" % gm.error)
	completed = true

func test_drake_clans_molt_calls_a_bigger_drake():
	var d = runner.bundled_db()
	var gm = game(d, ["beyond:cliff_drake"])
	gm.players[0]["deck"].erase("beyond:cliff_drake")
	gm.players[0]["deck"].push_front("beyond:cliff_drake")
	var husk = runner.put(gm, 0, "beyond:husk_drake")
	kill(gm, husk)
	check(board_cards(gm, 0).has("beyond:cliff_drake"), "Molt summoned a drake costing up to 5 from the deck: " + str(board_cards(gm, 0)))
	check(gm.players[0]["counters"].get("molts", 0) == 1, "molts counted")
	completed = true

func test_drake_clans_eggs_hatch_into_whelps():
	var d = runner.bundled_db()
	var gm = game(d)
	var hatchling = runner.put(gm, 0, "beyond:clutch_drakeling")
	kill(gm, hatchling)
	var eggs = gm.players[0]["landmarks"].filter(func(l): return l["card"] == "beyond:drake_egg")
	check(eggs.size() == 1, "Eggbound laid a Drake Egg: " + str(gm.players[0]["landmarks"].map(func(l): return l["card"])))
	for i in range(3):
		runner.end_round(gm)
		gm._settle()
	check(board_cards(gm, 0).has("beyond:ember_whelp"), "the egg hatched an Ember Whelp: " + str(board_cards(gm, 0)))
	check(gm.players[0]["counters"].get("eggs_hatched", 0) >= 1, "eggs_hatched counted")
	completed = true

func test_drake_clans_breath_scorches_every_enemy():
	var d = runner.bundled_db()
	var gm = game(d)
	var smoke = runner.put(gm, 0, "beyond:smoke_drake")
	var a = runner.put(gm, 1, "base:recruit")
	var b = runner.put(gm, 1, "base:recruit")
	var ha = gm.health_of(a)
	var hb = gm.health_of(b)
	runner.fight(gm, smoke)
	gm._settle()
	check(gm.players[0]["counters"].get("breaths", 0) >= 1, "Breath fired on the attack")
	check(gm.health_of(a) < ha or not gm.players[1]["board"].has(a), "the first enemy was scorched")
	check(gm.health_of(b) < hb or not gm.players[1]["board"].has(b), "the second enemy was scorched")
	completed = true

func test_drake_clans_brood_wins_with_six_drakes():
	var d = runner.bundled_db()
	var gm = game(d)
	runner.put(gm, 0, "beyond:vashka_2")
	for i in range(5):
		runner.put(gm, 0, "beyond:ember_whelp")
	runner.end_round(gm)
	gm._settle()
	check(gm.winner == 0, "six drakes at Round End win the game (winner %s)" % str(gm.winner))
	completed = true
