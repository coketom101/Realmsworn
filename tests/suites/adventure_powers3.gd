extends "res://tests/suite.gd"
# Adventure powers batch 3 (overhaul Phase 2, 2026-12-06; tools/powers_batch3.py, tools/powers_batch3_packs.py):
# 300 more player powers in the base game and every bundled pack, synergy bucket tags, boss-offer legendaries,
# run-shaping fields (run, after_elite, after_boss), and every new power playing out in bot games without errors.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const Validator = preload("res://src/content/validator.gd")

const FILES = {
	"base": "res://content/base/powers/adventure_powers3.json",
	"expansion1": "res://content/packs/expansion1/powers/adventure_powers3.json",
	"beyond": "res://content/packs/beyond/powers/adventure_powers3.json",
	"astra_elight": "res://content/packs/astra_elight/powers/adventure_powers3.json",
	"astra_rev": "res://content/packs/astra_rev/powers/adventure_powers3.json",
	"astra_torment": "res://content/packs/astra_torment/powers/adventure_powers3.json",
}
const MIN = {"base": 85, "expansion1": 45, "beyond": 100, "astra_elight": 20, "astra_rev": 20, "astra_torment": 20}

func _batch(pack):
	return JSON.parse_string(FileAccess.get_file_as_string(FILES[pack]))["powers"]

func test_batch3_is_loaded_valid_and_tagged():
	var d = runner.bundled_db()
	var v = Validator.new(d)
	var total = 0
	var legendary = 0
	for pack in FILES:
		var list = _batch(pack)
		total += list.size()
		check(list.size() >= MIN[pack], "%s has its share: %d" % [pack, list.size()])
		for p in list:
			check(d.powers.has(p["id"]) and p["id"].begins_with(pack + ":"), "loaded with its pack prefix: " + p["id"])
			check(p.get("universal", false), "universal: " + p["id"])
			var errs = v.validate("powers", p)
			check(errs.is_empty(), "%s is valid: %s" % [p["id"], str(errs)])
			check(not p.get("synergies", []).is_empty(), "has synergy buckets: " + p["id"])
			for b in p.get("synergies", []):
				check(d.synergies.has(b), "%s names a known bucket %s" % [p["id"], b])
			if p["rarity"] == "legendary":
				legendary += 1
				check(p.get("boss_offer", false), "legendary is a boss offer: " + p["id"])
	check(total >= 300, "300 new powers: %d" % total)
	check(legendary >= 40, "about 40 new legendaries: %d" % legendary)
	completed = true

func test_dull_legendaries_were_rewritten():
	for id in ["base:power_star_well", "base:power_champions_ascent", "base:power_titans_stride", "base:power_library_of_ages",
			"base:power_hive_mother", "base:power_crown_of_conquest", "base:power_phoenix_ember"]:
		check(db.powers.has(id) and db.powers[id].get("boss_offer", false), "rewritten and offered after bosses: " + id)
	check(db.powers["base:power_star_well"]["text"].contains("2 mana gems"), "Star Well now gives 2 gems")
	completed = true

# A bot game with these powers on the player's side, using a starter deck that fits them.
func _bot_game(d, powers, deck, seed_value):
	var g = Combat.new(d, seed_value)
	g.setup({"player": {"cards": deck, "powers": powers}, "enemy": {"cards": deck}})
	var bots = [AIPlayer.new("midrange"), AIPlayer.new("aggressive")]
	var steps = 0
	while g.phase != "over" and steps < 1500 and g.error == "":
		steps += 1
		var p = g.priority
		if g.phase == "mulligan":
			p = 0 if not g.players[0]["mulligan_done"] else 1
		if not g.apply(bots[p].choose(g, p)):
			check(false, "%s: illegal AI action in %s" % [str(powers), g.phase])
			break
	return g

func _decks_of(d, pack):
	var out = []
	var ids = d.champions.keys()
	ids.sort()
	for cid in ids:
		if cid.begins_with(pack + ":") and d.decks.has(d.champions[cid].get("starter_deck", "")):
			var list = d.deck_list(d.champions[cid]["starter_deck"])
			if list.size() >= 20:
				out.append(list)
	return out

func test_batch3_powers_play_out():
	var d = runner.bundled_db()
	var games = 0
	var finished = 0
	for pack in FILES:
		var decks = _decks_of(d, pack)
		check(not decks.is_empty(), "starter decks for " + pack)
		var list = _batch(pack)
		var i = 0
		while i < list.size():
			var group = []
			for k in range(3):
				if i + k < list.size():
					group.append(list[i + k]["id"])
			var g = _bot_game(d, group, decks[(i / 3) % decks.size()], 7 + i)
			check(g.error == "", "%s: no engine error (%s)" % [str(group), g.error])
			games += 1
			if g.phase == "over":
				finished += 1
			i += 3
	check(finished >= games - 4, "games finish: %d of %d" % [finished, games])
	completed = true

func _node_of(run, t):
	for n in run.adventure()["nodes"]:
		if n.get("type", "") == t:
			return n["id"]
	return ""

func test_boss_offers_and_synergy_buckets_steer_the_weights():
	var run = AdventureRun.new(db)
	run.start("base:adv_ashen_road", "base:champ_veyra", 5)
	var weights = {"common": 6, "rare": 3, "epic": 1, "legendary": 1}
	var leg = "base:power_sundial_of_ruin"
	run.state["node"] = _node_of(run, "encounter")
	var away = run.power_weight(leg, weights)
	run.state["node"] = _node_of(run, "boss")
	check(run.boss_offer_now(), "a boss stop counts as a boss offer")
	var at_boss = run.power_weight(leg, weights)
	check(at_boss >= away * 20, "boss-offer legendaries come mainly after boss fights: %d vs %d" % [at_boss, away])
	# Synergy buckets: a power in the champion's main bucket weighs more than one in no bucket of the run.
	var mains = run.run_main_synergies()
	var buckets = run.run_synergies()
	check(not mains.is_empty(), "the champion has a main bucket")
	var fit = ""
	var miss = ""
	for id in _batch("base"):
		var p = id
		if p["rarity"] != "rare" or p.has("requires") or p.has("synergy"):
			continue
		var syn = p["synergies"]
		if fit == "" and syn.has(mains[0]):
			fit = p["id"]
		if miss == "" and not syn.any(func(b): return buckets.has(b)):
			miss = p["id"]
	check(fit != "" and miss != "", "found a fitting and an off-theme rare power")
	run.state["node"] = _node_of(run, "encounter")
	check(run.power_weight(fit, weights) == 3 * run.power_weight(miss, weights), "main-bucket powers weigh 3x: %d vs %d" % [run.power_weight(fit, weights), run.power_weight(miss, weights)])
	completed = true

func test_run_shaping_powers():
	var run = AdventureRun.new(db)
	run.start("base:adv_ashen_road", "base:champ_veyra", 9)
	check(is_equal_approx(run.curse_price_factor(), 1.0), "normal prices")
	run.state["powers"].append("base:power_merchants_seal")
	check(is_equal_approx(run.curse_price_factor(), 0.8), "Merchant's Seal: 20% off")
	run.state["powers"].append("base:power_loan_shark")
	check(is_equal_approx(run.curse_price_factor(), 0.95), "Loan Shark adds 15% back")
	run.state["powers"].append("base:power_field_surgeon")
	run.state["node"] = _node_of(run, "healer") if _node_of(run, "healer") != "" else run.state["node"]
	check(run.run_rule("heal_percent") == 50, "Field Surgeon: healers heal 50% more")
	# Wide Roads: one more option on a power reward.
	run.state["powers"].append("base:power_wide_roads")
	run._grant({"choose": "power"})
	check(run.state["status"] == "reward" and run.state["offer"]["options"].size() == 4, "Wide Roads shows 4 options: %d" % run.state["offer"]["options"].size())
	run.choose_reward(-1)
	# Bounty Board: reward gold +25%.
	run.state["powers"].append("base:power_bounty_board")
	var gold = run.state["gold"]
	run._grant({"gold": 40})
	check(run.state["gold"] == gold + 50, "Bounty Board: 40 gold pays 50 (got %d)" % (run.state["gold"] - gold))
	# Elite and boss pay.
	run.state["powers"].append("base:power_trophy_tally")
	run.state["powers"].append("base:power_kings_ransom")
	run.state["node"] = _node_of(run, "elite")
	run.state["status"] = "combat"
	run.state["combat"] = {}
	var rerolls = int(run.state.get("rerolls", 0))
	run.finish_combat(0, run.state["nexus"])
	check(int(run.state.get("rerolls", 0)) == rerolls + 1, "Elite Tally pays a reroll after an elite")
	if run.state["status"] == "reward":
		run.choose_reward(-1)
	run.state["node"] = _node_of(run, "boss")
	run.state["status"] = "combat"
	rerolls = int(run.state.get("rerolls", 0))
	run.finish_combat(0, run.state["nexus"])
	check(int(run.state.get("rerolls", 0)) == rerolls + 2, "King's Ransom pays 2 rerolls after a boss")
	completed = true

func test_some_batch3_powers_do_what_they_say():
	var deck = []
	for i in range(30):
		deck.append("base:recruit")
	# Crown of Edges: two steps stronger since the power sims (2026-12-07): Impact deals 3 instead of 1.
	var g = Combat.new(db, 3)
	g.setup({"player": {"cards": deck, "powers": ["base:power_crown_of_edges", "base:power_colossus_engine"]}, "enemy": {"cards": deck}})
	g.apply({"type": "mulligan", "player": 0, "indices": []})
	g.apply({"type": "mulligan", "player": 1, "indices": []})
	check(int(g.players[0].get("kw_rules", {}).get("allies", {}).get("impact.damage", 0)) == 2, "Crown of Edges twists Impact")
	check(int(g.players[0]["kw_rules"]["allies"].get("overwhelm.extra", 0)) == 4, "and Overwhelm")
	# Sundial of Ruin: Round Start deals the round number to the enemy Nexus.
	var g2 = Combat.new(db, 4)
	g2.setup({"player": {"cards": deck, "powers": ["base:power_sundial_of_ruin"]}, "enemy": {"cards": deck}})
	var before = g2.players[1]["nexus"]
	g2.apply({"type": "mulligan", "player": 0, "indices": []})
	g2.apply({"type": "mulligan", "player": 1, "indices": []})
	check(g2.players[1]["nexus"] == before - 1, "Sundial of Ruin deals 1 in round 1: %d -> %d" % [before, g2.players[1]["nexus"]])
	completed = true
