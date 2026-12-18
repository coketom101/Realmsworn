extends "res://tests/suite.gd"
# Champion playstyle swaps (tools/champion_swaps_list.py, 2026-12-18): ten champions took a playstyle none of the others
# plays. One test per new style, plus the two engine words they need: trigger enemy_nexus_damaged (with
# damage_is_noncombat) and op inherit's `helpful` (Vorath keeps what he kills, never harmful keywords).

func put(gm, p, id):
	return runner.put(gm, p, id)

func game(d):
	var gm = Combat.new(d, 11)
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
	gm.attacking_player = -1
	gm.priority = 0
	var list = []
	for u in units:
		list.append({"attacker": u["uid"]})
	var ok = gm.apply({"type": "attack", "player": 0, "attackers": list})
	gm._settle()
	return ok

func board_of(gm, p, id):
	return gm.players[p]["board"].filter(func(u): return gm.db.base_of(gm.db.strip_mods(str(u["card"]))) == id)

func test_tamsin_backlash_hits_every_enemy():
	var d = runner.bundled_db()
	var gm = game(d)
	put(gm, 0, "base:tamsin")
	var a = put(gm, 1, "base:recruit")
	var b = put(gm, 1, "base:recruit")
	a["health"] = 5
	b["health"] = 5
	gm.damage_nexus(1, 2, false)   # a strike: no Backlash
	gm._settle()
	check(int(gm.players[0]["counters"].get("backlash", 0)) == 0, "combat damage builds no Backlash")
	gm.damage_nexus(1, 3)
	gm._settle()
	check(int(gm.players[0]["counters"].get("backlash", 0)) == 3, "3 non-combat damage: 3 Backlash")
	check(gm.health_of(a) == 4 and gm.health_of(b) == 4, "every 3: 1 to all enemies (%d, %d)" % [gm.health_of(a), gm.health_of(b)])
	gm.damage_nexus(1, 6)
	gm._settle()
	check(gm.health_of(a) == 2, "6 more damage: 2 more hits (%d)" % gm.health_of(a))
	completed = true

func test_vesna_ash_ledger_grows_all_adventure():
	var d = runner.bundled_db()
	var gm = game(d)
	var e = put(gm, 1, "base:recruit")
	e["health"] = 20
	gm.players[0]["persist"]["counters"]["ledger"] = 2
	check(play(gm, 0, "base:ash_ledger"), "Ash Ledger cast")
	gm.apply({"type": "pass", "player": 1})
	gm._settle()
	check(gm.health_of(e) == 16, "2 + 2 Ledgers cast before = 4 damage (health %d)" % gm.health_of(e))
	check(int(gm.players[0]["persist"]["counters"].get("ledger", 0)) == 3, "this cast counts for the adventure")
	gm.players[0]["persist"]["counters"]["ledger"] = 9
	gm.priority = 0
	var before = gm.health_of(e)
	play(gm, 0, "base:ash_ledger")
	gm.apply({"type": "pass", "player": 1})
	gm._settle()
	check(before - gm.health_of(e) == 6, "the growth stops at +4 (%d)" % (before - gm.health_of(e)))
	completed = true

func test_nerra_haul_after_a_nexus_strike():
	var d = runner.bundled_db()
	var gm = game(d)
	put(gm, 0, "base:nerra")
	play(gm, 0, "base:recruit")
	gm._settle()
	var first = board_of(gm, 0, "base:recruit")[0]
	check(gm.power_of(first) == 2, "no strike yet: no haul")
	gm.players[0]["counters"]["nexus_strikes_round"] = 1
	play(gm, 0, "base:recruit")
	gm._settle()
	var later = board_of(gm, 0, "base:recruit").filter(func(u): return u["uid"] != first["uid"])[0]
	check(gm.power_of(later) == 3, "summoned after a Nexus strike: +1|+0 (%d)" % gm.power_of(later))
	completed = true

func test_orla_weapon_rack_turns():
	var d = runner.bundled_db()
	var gm = game(d)
	var o = put(gm, 0, "base:orla_2")
	var rack = ["base:iron_edge", "base:hearthsteel_hammer", "base:oath_plate"]
	var worn = []
	for i in range(3):
		runner.end_round(gm)
		gm._settle()
		worn.append(gm.db.base_of(gm.db.strip_mods(str(o["equip"]))))
	worn.sort()
	var want = rack.duplicate()
	want.sort()
	check(worn == want, "three Round Starts arm her with the whole rack: " + str(worn))
	check(int(gm.players[0]["counters"].get("allies_equipped", 0)) >= 3, "each one counts as equipping an ally")
	var back = gm.players[0]["hand"].map(func(id): return gm.db.base_of(gm.db.strip_mods(str(id)))).filter(func(id): return rack.has(id))
	check(back.size() == 2, "the weapons she wore before go back to hand: " + str(back))
	completed = true

func test_hrodna_grows_as_the_enemy_nexus_falls():
	var d = runner.bundled_db()
	var gm = game(d)
	var h = put(gm, 0, "expansion1:hrodna")
	put(gm, 1, "base:recruit")
	gm.players[1]["nexus"] = gm.players[1]["max_nexus"] - 8
	var p0 = gm.power_of(h)
	check(attack(gm, [h]), "attack declared")
	check(gm.power_of(h) == p0 + 1 + 2, "+1 per enemy, +1 per 4 Nexus damage: %d -> %d" % [p0, gm.power_of(h)])
	completed = true

func test_hrodna_last_form_rallies_at_half():
	var d = runner.bundled_db()
	var gm = game(d)
	put(gm, 0, "expansion1:hrodna_3")
	gm.players[1]["nexus"] = gm.players[1]["max_nexus"] / 2
	runner.end_round(gm)
	gm._settle()
	check(gm.players[0]["attack_token"], "Round Start: Rally when the enemy Nexus is at half")
	completed = true

func test_dagny_outriders_ride_in():
	var d = runner.bundled_db()
	var gm = game(d)
	put(gm, 0, "expansion1:dagny")
	runner.end_round(gm)
	gm._settle()
	var riders = board_of(gm, 0, "expansion1:steppe_outrider")
	check(riders.size() == 1, "Round Start: an Outrider")
	check(not riders.is_empty() and gm.has_kw(riders[0], "ephemeral"), "the Outrider is Ephemeral")
	completed = true

func test_lyss_double_joins_the_attack():
	var d = runner.bundled_db()
	var gm = game(d)
	var l = put(gm, 0, "voidwar:lyss")
	check(attack(gm, [l]), "attack declared")
	var decoys = board_of(gm, 0, "voidwar:phantom_decoy")
	check(decoys.size() == 1, "a Phantom Decoy rides in")
	if not decoys.is_empty():
		check(gm.power_of(decoys[0]) == gm.power_of(l), "with her Power (%d vs %d)" % [gm.power_of(decoys[0]), gm.power_of(l)])
		check(gm.attacks.any(func(a): return a["attacker"] == decoys[0]["uid"]), "and attacks")
	completed = true

func test_vorath_keeps_helpful_keywords():
	var d = runner.bundled_db()
	var gm = game(d)
	var e = put(gm, 1, "base:recruit")
	e["keywords"].append("fearsome")
	e["keywords"].append("vulnerable")
	play(gm, 0, "voidwar:vorath")
	gm._settle()
	var v = board_of(gm, 0, "voidwar:vorath")
	check(not v.is_empty(), "Vorath on the board")
	check(gm.find_unit(e["uid"]) == null, "he devoured the follower")
	if not v.is_empty():
		check(gm.has_kw(v[0], "fearsome"), "he keeps its Fearsome")
		check(not gm.has_kw(v[0], "vulnerable"), "but never a harmful keyword")
	completed = true

func test_abaket_underdogs_punch_up():
	var d = runner.bundled_db()
	var gm = game(d)
	var a = put(gm, 0, "beyond:abaket")
	var r = put(gm, 0, "base:recruit")
	var big = put(gm, 1, "base:recruit")
	big["power"] = 3
	var pa = gm.power_of(a)
	check(attack(gm, [r, a]), "attack declared")
	check(gm.power_of(r) == 4, "an attacker weaker than the strongest enemy gets +2|+2 (%d)" % gm.power_of(r))
	check(gm.power_of(a) <= pa + 1, "one as strong as the strongest enemy gets no underdog bonus (%d -> %d)" % [pa, gm.power_of(a)])
	completed = true

func test_koharu_dusk_after_the_first_card():
	var d = runner.bundled_db()
	var gm = game(d)
	put(gm, 0, "beyond:koharu")
	play(gm, 0, "base:recruit")
	gm._settle()
	var first = board_of(gm, 0, "base:recruit")[0]
	check(gm.power_of(first) == 2, "the first card each round gets nothing")
	play(gm, 0, "base:recruit")
	gm._settle()
	var later = board_of(gm, 0, "base:recruit").filter(func(u): return u["uid"] != first["uid"])[0]
	check(gm.power_of(later) == 3, "a later unit gets +1|+0 (%d)" % gm.power_of(later))
	completed = true
