extends "res://tests/suite.gd"
# Astralab balance (tools/balance_astralab.py). Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.
const Effects = preload("res://src/engine/effects.gd")

# Aurelian, Malachar and Eternus each have six star powers, a signature relic, a constellation that gives them, and level rewards.
func test_astralab_champions_have_stars_and_relics():
	var d = runner.bundled_db()
	for champ in ["astra_torment:champ_torment_king", "astra_elight:champ_elight_aurelian", "astra_rev:champ_rev_eternus"]:
		var c = d.champions[champ]
		var relic = c.get("signature_relic", "")
		check(d.relics.has(relic) and d.relics[relic].get("champion", "") == champ, champ + " has its signature relic")
		var stars = d.powers.values().filter(func(p): return p.get("kind", "") == "star_power" and not p.has("star_set") and p.get("champion", "") == champ)
		check(stars.size() == 6, "%s has 6 star powers (%d)" % [champ, stars.size()])
		var cons = d.constellations[champ.replace(":champ_", ":const_")]
		var given = []
		for n in cons["nodes"]:
			if n.get("kind", "") == "star":
				given.append_array(n["effect"].get("powers", []))
		check(given.size() == 6 and stars.all(func(p): return given.has(p["id"])), champ + ": each of the six stars gives one of its star powers")
		check(cons["nodes"].filter(func(n): return n["id"] == "s3")[0].get("replaces", "s1") == "s1", champ + ": 3 stars replaces the 1-star power or stands beside it")
		check(c["level_rewards"].any(func(r): return r["reward"].get("relics", []).has(relic)), champ + ": a level unlocks the relic")
	completed = true

func test_astralab_star_powers_run():
	var d = runner.bundled_db()
	var gm = Combat.new(d, 5)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	gm.setup({"player": {"cards": filler, "powers": ["astra_elight:star_aurelian_1", "astra_rev:relic_sealbreaker_key", "astra_rev:star_eternus_1"]},
		"enemy": {"cards": filler}, "sandbox": true})
	gm.apply({"type": "mulligan", "player": 0, "indices": []})
	gm.apply({"type": "mulligan", "player": 1, "indices": []})
	check(int(gm.players[0]["counters"].get("cards_drawn", 0)) >= 4, "Dawn Vow (the old III numbers, now on the 1-star) counts 4 cards drawn toward the level-up")
	gm.players[0]["hand"].append("astra_rev:rev_eternus")
	Effects.run(gm, {"op": "reduce_cost", "card": "astra_rev:rev_eternus", "cards": "hand", "deck": true, "amount": 0}, {"player": 0, "source": -1})
	check(gm.card(gm.players[0]["hand"].back())["cost"] == 100, "Eternus added after Game Start keeps its base cost")
	# Malachar's Rack and Ruin: every enemy draw deals 2 to their strongest unit.
	var gm2 = runner.pack_game(d)
	gm2.players[0]["powers"].append("astra_torment:star_malachar_4")
	var foe = runner.put(gm2, 1, "base:troll")
	var hp = gm2.health_of(foe)
	gm2.draw_card(1)
	gm2.draw_card(1)
	gm2._resolve_events()
	check(gm2.health_of(foe) == hp - 4, "Rack and Ruin: 2 per enemy draw, no round cap")
	completed = true
