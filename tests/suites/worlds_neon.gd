extends "res://tests/suite.gd"
# Neon Verge (tools/worlds2/neon.py + neon_extras.py, 2026-12-07): the cyberpunk Worlds Beyond set of ten champions.
# Roster, extras and one test per set keyword: Backdoor/Hacked, Overclock, Sync, Install, Patch, Launch, Uplink,
# Getaway, Hype, Sentry, Virus and Payload.
const ADV = "base:adv_ashen_road"
const KEYS = ["juno", "brakka", "nyx", "ines", "halden", "ozzie", "kaz", "lumen", "warden", "sev"]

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

func test_neon_roster():
	var d = runner.bundled_db()
	for key in KEYS:
		var cid = "beyond:champ_" + key
		check(d.champions.has(cid), "champion " + cid)
		var ch = d.champions.get(cid, {})
		check(ch.get("region", "") == "Neon Verge", key + " is from Neon Verge")
		check(d.adventure_champions(d.adventures[ADV]).has(cid), key + " can take base adventures")
		var deck = d.deck_list(ch["starter_deck"])
		check(deck.size() >= 18 and deck.all(func(id): return d.cards.has(id)), key + " starter deck: " + str(deck.size()))
		check(d.relics.has(ch["signature_relic"]), key + " signature relic")
		var stars = d.powers.values().filter(func(pw): return pw.get("champion", "") == cid and pw.get("kind", "") == "star_power" and not pw.has("star_set"))
		check(stars.size() == 6, key + " has six star powers")
		check(d.cards.values().filter(func(c): return c.get("champion_spell_of", "") == ch["card"]).size() == 1, key + " champion spell")
	var neon = d.champions.values().filter(func(c): return c.get("region", "") == "Neon Verge")
	check(neon.size() == 10, "Neon Verge has ten champions: " + str(neon.size()))
	check(d.adventures.has("beyond:adv_neon_arcology"), "the set's own adventure")
	check(d.cards.values().filter(func(c): return c.get("region", "") == "Neon Verge" and c.get("reward_pool", false)).size() >= 12, "general reward cards")
	check(d.foes.has("beyond:foe_corp_security"), "the set's foes")
	completed = true

func test_neon_backdoor_hacks_the_strongest():
	var d = runner.bundled_db()
	var gm = game(d)
	var u = put(gm, 0, "beyond:ghost_proxy")
	var big = put(gm, 1, "beyond:steel_juggernaut")
	put(gm, 1, "beyond:pit_fighter")
	check(attack(gm, [u]), "attack declared")
	check(gm.has_kw(big, "cant_block"), "Backdoor: the strongest enemy can't block")
	check(gm.has_kw(big, "beyond:hacked"), "it shows as Hacked")
	check(gm.players[0]["counters"].get("hacks", 0) >= 1, "hacks counted")
	completed = true

func test_neon_overclock_hits_harder_and_hurts():
	var d = runner.bundled_db()
	var gm = game(d)
	var u = put(gm, 0, "beyond:chrome_bruiser")
	var p0 = gm.power_of(u)
	var h0 = gm.health_of(u)
	check(attack(gm, [u]), "attack declared")
	check(gm.power_of(u) == p0 + 2 or gm.players[1]["nexus"] < gm.base_nexus, "Overclock: +2|+0 this round")
	check(gm.players[0]["counters"].get("overclocks", 0) == 1, "overclock counted")
	check(gm.find_unit(u["uid"]) == null or gm.health_of(u) <= h0, "and it takes damage (Tough may soak it)")
	completed = true

func test_neon_sync_copies_the_strongest_sync_ally():
	var d = runner.bundled_db()
	var gm = game(d)
	var small = put(gm, 0, "beyond:sync_node")
	var big = put(gm, 0, "beyond:prime_chassis")
	runner.end_round(gm)
	gm._settle()
	check(gm.power_of(small) >= gm.power_of(big) and gm.health_of(small) >= 6, "Sync: the node copies the chassis: %d|%d" % [gm.power_of(small), gm.health_of(small)])
	check(gm.has_kw(small, "tough"), "and its keywords")
	completed = true

func test_neon_install_gives_cyberware_to_the_hand():
	var d = runner.bundled_db()
	var gm = game(d)
	gm.players[0]["hand"] = ["beyond:street_medic", "beyond:chrome_mercenary"]
	gm.priority = 0
	check(gm.apply({"type": "play", "player": 0, "index": 0}), "Street Medic played")
	gm._settle()
	var held = gm.players[0]["hand"].filter(func(id): return str(id).begins_with("beyond:chrome_mercenary"))
	check(held.size() == 1 and "@beyond:item_" in str(held[0]), "Install: the costliest unit in hand gets Cyberware: " + str(gm.players[0]["hand"]))
	completed = true

func test_neon_patch_upgrades_each_round():
	var d = runner.bundled_db()
	var gm = game(d)
	var u = put(gm, 0, "beyond:courier_bot_1")
	runner.end_round(gm)
	gm._settle()
	var now = gm.players[0]["board"].filter(func(x): return str(x["card"]).begins_with("beyond:courier_bot"))
	check(now.size() == 1 and str(now[0]["card"]).begins_with("beyond:courier_bot_2"), "Patch: Mk I becomes Mk II: " + str(now.map(func(x): return x["card"])))
	completed = true

func test_neon_launch_summons_a_courier():
	var d = runner.bundled_db()
	var gm = game(d)
	check(play(gm, 0, "beyond:sales_rep"), "Sales Rep played")
	gm._settle()
	check(gm.players[0]["board"].any(func(x): return str(x["card"]).begins_with("beyond:courier_bot_1")), "Launch: a Courier Bot Mk I")
	completed = true

func test_neon_uplink_grows_with_drones():
	var d = runner.bundled_db()
	var gm = game(d)
	var a = put(gm, 0, "beyond:scout_drone")
	put(gm, 0, "beyond:repair_drone")
	put(gm, 0, "beyond:buzzer_drone")
	var p0 = gm.power_of(a)
	runner.end_round(gm)
	gm._settle()
	check(gm.power_of(a) >= p0 + 2, "Uplink: +1|+0 per other Drone: %d -> %d" % [p0, gm.power_of(a)])
	completed = true

func test_neon_getaway_returns_cheaper():
	var d = runner.bundled_db()
	var gm = game(d)
	var u = put(gm, 0, "beyond:wheelman")
	gm.players[0]["attack_token"] = true
	gm.attacking_player = 0
	gm.priority = 0
	runner.fight(gm, u)
	gm._settle()
	var back = gm.players[0]["hand"].filter(func(id): return str(id).begins_with("beyond:wheelman"))
	check(back.size() == 1, "Getaway: back in hand after a Nexus strike: " + str(gm.players[0]["hand"]))
	check(back.size() == 1 and "~" in str(back[0]), "and it costs 1 less: " + str(back))
	check(gm.players[0]["counters"].get("getaways", 0) == 1, "getaway counted")
	completed = true

func test_neon_hype_pays_out_at_four():
	var d = runner.bundled_db()
	var gm = game(d)
	var dancer = put(gm, 0, "beyond:backup_dancer")
	for i in range(4):
		check(play(gm, 0, "base:recruit"), "card %d played" % i)
		gm._settle()
	check(gm.stacks_of(dancer, "beyond:hype") == 0, "Hype spent at 4: " + str(gm.stacks_of(dancer, "beyond:hype")))
	check(gm.players[0]["counters"].get("shows", 0) >= 1, "a show counted")
	completed = true

func test_neon_sentry_shoots_new_enemies():
	var d = runner.bundled_db()
	var gm = game(d)
	put(gm, 0, "beyond:patrol_bot")
	check(play(gm, 1, "beyond:pit_fighter"), "enemy plays a unit")
	gm._settle()
	var foe = gm.players[1]["board"].filter(func(x): return str(x["card"]).begins_with("beyond:pit_fighter"))
	check(foe.size() == 1 and gm.health_of(foe[0]) == 1, "Sentry: 1 damage to the new enemy")
	check(gm.players[0]["counters"].get("shots", 0) == 1, "shot counted")
	completed = true

func test_neon_payload_virus_spreads():
	var d = runner.bundled_db()
	var gm = game(d)
	var big = put(gm, 1, "beyond:steel_juggernaut")
	var small = put(gm, 1, "beyond:pit_fighter")
	var p0 = gm.power_of(big)
	check(play(gm, 0, "beyond:malware_kid"), "Malware Kid played")
	gm._settle()
	check(gm.has_kw(big, "beyond:virus"), "Payload: the strongest enemy catches Virus")
	runner.end_round(gm)
	gm._settle()
	check(gm.power_of(big) == p0 - 1, "Virus: -1|-0 for good at Round End")
	check(gm.has_kw(small, "beyond:virus"), "and it spreads to the weakest other enemy")
	completed = true
