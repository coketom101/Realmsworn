extends "res://tests/suite.gd"
# The Worldspine (tools/worlds2/spine.py + spine_extras.py + spine_support.py, 2026-12-07): the titans Worlds Beyond
# set of ten champions. Roster, extras and one test per set keyword: Dormant, Footfall, Splinter, Titanborn, Engulf,
# Hurl, Trample, Roar, Growth Spurt and Assemble.
const ADV = "base:adv_ashen_road"
const KEYS = ["ommu", "hrafa", "grenna", "kethra", "uvvu", "ragna", "brunhar", "gaurok", "tiko", "vellka"]

func put(gm, p, id):
	return runner.put(gm, p, id)

func game(d):
	var gm = Combat.new(d, 7)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	gm.setup({"player": {"cards": filler}, "enemy": {"cards": filler}})
	gm.apply({"type": "mulligan", "player": 0, "indices": []})
	gm.apply({"type": "mulligan", "player": 1, "indices": []})
	for pl in gm.players:
		pl["hand"] = []
		pl["gems"] = 10
		pl["mana"] = 10
	return gm

func play(gm, p, id, target = -1):
	gm.players[p]["hand"] = [id]
	gm.priority = p
	return gm.apply({"type": "play", "player": p, "index": 0, "target": target})

func attack(gm, units):
	gm.players[0]["attack_token"] = true
	gm.attacking_player = 0
	gm.priority = 0
	var list = []
	for u in units:
		list.append({"attacker": u["uid"]})
	var ok = gm.apply({"type": "attack", "player": 0, "attackers": list})
	gm._settle()
	return ok

func test_spine_roster():
	var d = runner.bundled_db()
	for key in KEYS:
		var cid = "beyond:champ_" + key
		check(d.champions.has(cid), "champion " + cid)
		var ch = d.champions.get(cid, {})
		check(ch.get("region", "") == "The Worldspine", key + " is from The Worldspine")
		check(d.adventure_champions(d.adventures[ADV]).has(cid), key + " can take base adventures")
		var deck = d.deck_list(ch["starter_deck"])
		check(deck.size() >= 18 and deck.all(func(id): return d.cards.has(id)), key + " starter deck: " + str(deck.size()))
		check(d.relics.has(ch["signature_relic"]), key + " signature relic")
		var stars = d.powers.values().filter(func(pw): return pw.get("champion", "") == cid and pw.get("kind", "") == "star_power" and not pw.has("star_set"))
		check(stars.size() == 6, key + " has six star powers")
		check(d.cards.values().filter(func(c): return c.get("champion_spell_of", "") == ch["card"]).size() == 1, key + " champion spell")
		check(d.cards.values().filter(func(c): return c.get("support_of", "") == cid and not c.get("own_big_unit", false)).size() == 8, key + " has eight support cards")
	var spine = d.champions.values().filter(func(c): return c.get("region", "") == "The Worldspine")
	check(spine.size() == 10, "The Worldspine has ten champions: " + str(spine.size()))
	check(d.adventures.has("beyond:adv_spine_climb"), "the set's own adventure")
	check(d.cards.values().filter(func(c): return c.get("region", "") == "The Worldspine" and c.get("reward_pool", false)).size() >= 12, "general reward cards")
	check(d.foes.has("beyond:foe_titan_herd"), "the set's foes")
	completed = true

func test_spine_dormant_grows_then_wakes():
	var d = runner.bundled_db()
	var gm = game(d)
	var u = put(gm, 0, "beyond:moss_giant")
	var p0 = gm.power_of(u)
	runner.end_round(gm)
	gm._settle()
	check(gm.power_of(u) == p0 + 1, "Dormant: +1|+1 at Round Start: %d -> %d" % [p0, gm.power_of(u)])
	check(attack(gm, [u]), "attack declared")
	check(gm.find_unit(u["uid"]) == null or not gm.has_kw(u, "beyond:dormant"), "it wakes and loses Dormant")
	check(gm.players[0]["counters"].get("wakes", 0) == 1, "a wake counted")
	completed = true

func test_spine_footfall_hits_every_enemy():
	var d = runner.bundled_db()
	var gm = game(d)
	var u = put(gm, 0, "beyond:thunderhoof_giant")
	var a = put(gm, 1, "base:recruit")
	var b = put(gm, 1, "base:recruit")
	var ha = gm.health_of(a)
	check(attack(gm, [u]), "attack declared")
	check(gm.find_unit(a["uid"]) == null or gm.health_of(a) < ha, "Footfall: the first enemy is hit")
	check(gm.find_unit(b["uid"]) == null or gm.health_of(b) < ha, "and the second")
	check(gm.players[0]["counters"].get("footfalls", 0) == 1, "footfall counted")
	completed = true

func test_spine_splinter_leaves_two_shards():
	var d = runner.bundled_db()
	var gm = game(d)
	var u = put(gm, 0, "beyond:basalt_golem")
	check(play(gm, 1, "base:bolt", u["uid"]), "enemy bolts the golem")
	gm._settle()
	gm.priority = 0
	gm.apply({"type": "pass", "player": 0})
	gm._settle()
	var shards = gm.players[0]["board"].filter(func(x): return str(x["card"]) == "beyond:stone_shard")
	check(gm.find_unit(u["uid"]) == null, "the golem died")
	check(shards.size() == 2, "Splinter: two Stone Shards: " + str(gm.players[0]["board"].map(func(x): return x["card"])))
	completed = true

func test_spine_titanborn_lifts_other_titans():
	var d = runner.bundled_db()
	var gm = game(d)
	var t = put(gm, 0, "beyond:sleeping_hill")
	var p0 = gm.power_of(t)
	check(play(gm, 0, "beyond:titan_calf"), "Titan Calf played")
	gm._settle()
	check(gm.power_of(t) == p0 + 1, "Titanborn: the other Titan gets +1|+1")
	completed = true

func test_spine_engulf_captures_the_weakest():
	var d = runner.bundled_db()
	var gm = game(d)
	var small = put(gm, 1, "base:recruit")
	check(play(gm, 0, "beyond:cave_lurker"), "Cave Lurker played")
	gm._settle()
	check(gm.find_unit(small["uid"]) == null or not gm.players[1]["board"].any(func(x): return x["uid"] == small["uid"]), "Engulf: the weakest enemy follower is captured")
	check(gm.players[0]["counters"].get("engulfs", 0) == 1, "engulf counted")
	completed = true

func test_spine_hurl_throws_at_the_weakest():
	var d = runner.bundled_db()
	var gm = game(d)
	var u = put(gm, 0, "beyond:rock_tosser")
	var e = put(gm, 1, "beyond:moss_giant")
	var h0 = gm.health_of(e)
	check(attack(gm, [u]), "attack declared")
	check(gm.find_unit(e["uid"]) == null or gm.health_of(e) <= h0 - 2, "Hurl: 2 damage to the weakest enemy")
	check(gm.players[0]["counters"].get("hurls", 0) == 1, "hurl counted")
	completed = true

func test_spine_trample_grows_on_nexus_strikes():
	var d = runner.bundled_db()
	var gm = game(d)
	var u = put(gm, 0, "beyond:stampede_calf")
	var p0 = gm.power_of(u)
	var h0 = gm.health_of(u)
	gm.players[0]["attack_token"] = true
	gm.attacking_player = 0
	gm.priority = 0
	runner.fight(gm, u)
	gm._settle()
	check(gm.power_of(u) == p0 + 2, "Trample: +1|+0 this round on attack and +1|+1 for good after a Nexus strike: %d" % gm.power_of(u))
	check(gm.health_of(u) == h0 + 1, "the +1 Health stays")
	check(gm.players[0]["counters"].get("tramples", 0) == 1, "trample counted")
	completed = true

func test_spine_roar_lifts_the_team_this_round():
	var d = runner.bundled_db()
	var gm = game(d)
	var a = put(gm, 0, "base:recruit")
	var p0 = gm.power_of(a)
	check(play(gm, 0, "beyond:ash_hound"), "Ash Hound played")
	gm._settle()
	check(gm.power_of(a) == p0 + 1, "Roar: allies +1|+0 this round")
	check(gm.players[0]["counters"].get("roars", 0) == 1, "roar counted")
	completed = true

func test_spine_growth_spurt_stacks_each_round():
	var d = runner.bundled_db()
	var gm = game(d)
	var u = put(gm, 0, "beyond:sprout_titan")
	var p0 = gm.power_of(u)
	runner.end_round(gm)
	gm._settle()
	runner.end_round(gm)
	gm._settle()
	check(gm.power_of(u) >= p0 + 2, "Growth Spurt: +1|+1 each Round Start: %d -> %d" % [p0, gm.power_of(u)])
	check(gm.stacks_of(u, "beyond:growth_spurt") >= 2, "and Growth stacks up: " + str(gm.stacks_of(u, "beyond:growth_spurt")))
	completed = true

func test_spine_assemble_builds_the_strongest_titan():
	var d = runner.bundled_db()
	var gm = game(d)
	var t = put(gm, 0, "beyond:sleeping_hill")
	var p0 = gm.power_of(t)
	check(play(gm, 0, "beyond:ridge_crew"), "Ridge Crew played")
	gm._settle()
	check(gm.power_of(t) == p0 + 1, "Assemble: the strongest Titan gets +1|+1")
	check(gm.players[0]["counters"].get("parts", 0) == 1, "a Part counted")
	completed = true
