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

# ---------- Expansion 1 (tools/star_rewrite_exp1.py) ----------
func _bundled_game(d, powers):
	var g = Combat.new(d, 7)
	var filler = []
	for i in range(30):
		filler.append("base:recruit")
	g.setup({"player": {"cards": filler, "powers": powers}, "enemy": {"cards": filler}})
	g.apply({"type": "mulligan", "player": 0, "indices": []})
	g.apply({"type": "mulligan", "player": 1, "indices": []})
	for pl in g.players:
		pl["hand"] = []
		pl["gems"] = 10
		pl["mana"] = 10
	return g

func test_exp1_every_champion_has_a_signature_item():
	var d = runner.bundled_db()
	var prog = Progression.new(d, SaveSystem.new().new_profile("t"))
	var n = 0
	for champ in d.champions:
		if not champ.begins_with("expansion1:"):
			continue
		n += 1
		var card = d.champions[champ]["card"]
		var c = prog.active_constellation(champ)
		var ids = []
		for nd in d.constellations[c]["nodes"]:
			if nd["kind"] == "star":
				ids.append(nd["id"])
		prog.profile["constellations"][c] = ids
		var found = prog.start_bonuses(champ)["items"].filter(func(p): return p.get("card", "") == card and d.items.has(p["item"]) and d.items[p["item"]].get("archetype", "") == "star_signature")
		check(found.size() == 1, champ + " carries one signature item at 5 stars")
	check(n >= 27, "every Expansion 1 champion checked, at least the first 27 (%d)" % n)
	completed = true

func test_exp1_wynn_card_sharp_and_double_down():
	var d = runner.bundled_db()
	var g = _bundled_game(d, ["expansion1:star_wynn_4"])
	g.players[0]["counters"]["fortune"] = 24
	fire(g, 0, "round_end")
	check(int(g.players[0]["counters"]["fortune"]) == 18, "Card Sharp: over 21 drops to 18 (%s)" % g.players[0]["counters"]["fortune"])
	var h = _bundled_game(d, ["expansion1:star_wynn_6"])
	h.players[0]["counters"]["fortune"] = 21
	var nexus = h.players[1]["nexus"]
	fire(h, 0, "round_end")
	check(int(h.players[0]["counters"].get("jackpots", 0)) == 1 and h.players[1]["nexus"] == nexus - 5, "Double Down: an extra Jackpot and 5 damage at 21")
	completed = true

func test_exp1_juniper_and_kesh_rules():
	var d = runner.bundled_db()
	var g = _bundled_game(d, ["expansion1:star_juniper_4"])
	check(int(g.players[0]["counters"].get("cards_played_round", 0)) == 1, "Wound Tight: round 1 starts one card in")
	runner.end_round(g)
	check(int(g.players[0]["counters"].get("cards_played_round", 0)) == 1, "and so does the next round")
	var k = _bundled_game(d, ["expansion1:star_kesh_6"])
	check(k.would_be_on_beat(0, d.cards["base:recruit"]), "The Whole Pit Sings: any card is On the Beat")
	completed = true

func test_exp1_quenna_hunted_and_open_season():
	var d = runner.bundled_db()
	var g = _bundled_game(d, ["expansion1:star_quenna_4", "expansion1:star_quenna_6"])
	var e = runner.put(g, 1, "base:troll")
	fire(g, 0, "round_start")
	check(g.has_kw(e, "vulnerable"), "Open Season: every enemy is marked")
	run_effect(g, {"op": "damage", "target": "chosen", "amount": 1}, {"target": e["uid"]})
	check(e["damage"] == 2, "Hunted: a marked enemy takes 1 more (%d)" % e["damage"])
	completed = true

func test_exp1_nim_shares_learned_keywords():
	var d = runner.bundled_db()
	var g = _bundled_game(d, ["expansion1:star_nim_3", "expansion1:star_nim_6"])
	var u = runner.put(g, 0, "base:recruit")
	fire(g, 0, "round_start")
	check(g.has_kw(u, "tough") and g.has_kw(u, "quick_attack") and g.has_kw(u, "overwhelm"), "Graduation: allies get the keywords Nim learned")
	check(not g.has_kw(u, "elusive"), "but not ones Nim never learned")
	completed = true

func test_exp1_ebba_grand_muster():
	var d = runner.bundled_db()
	var g = _bundled_game(d, ["expansion1:star_ebba_6"])
	g.players[0]["board"].clear()
	fire(g, 0, "round_start")
	check(g.players[0]["board"].size() == 5, "Grand Muster: recruits up to 5 allies (%d)" % g.players[0]["board"].size())
	completed = true

# ---------- Worlds Beyond (batch 3)
func test_beyond_every_champion_has_a_signature_item():
	var d = runner.bundled_db()
	var prog = Progression.new(d, SaveSystem.new().new_profile("t"))
	var n = 0
	for champ in d.champions:
		if not champ.begins_with("beyond:"):
			continue
		n += 1
		var card = d.champions[champ]["card"]
		var c = prog.active_constellation(champ)
		var ids = []
		for nd in d.constellations[c]["nodes"]:
			if nd["kind"] == "star":
				ids.append(nd["id"])
		prog.profile["constellations"][c] = ids
		var found = prog.start_bonuses(champ)["items"].filter(func(p): return p.get("card", "") == card and d.items.has(p["item"]) and d.items[p["item"]].get("archetype", "") == "star_signature")
		check(found.size() == 1, champ + " carries one signature item at 5 stars")
	check(n >= 60, "all Worlds Beyond champions checked (%d, at least the first 60)" % n)
	completed = true

# Every Worlds Beyond champion's six stars together, through the triggers they listen to: no engine error.
func test_beyond_all_six_stars_run_without_errors():
	var d = runner.bundled_db()
	var n = 0
	for champ in d.champions:
		if not champ.begins_with("beyond:"):
			continue
		n += 1
		var slug = champ.trim_prefix("beyond:champ_")
		var powers = []
		for s in range(1, 7):
			powers.append("beyond:star_%s_%d" % [slug, s])
		var g = _bundled_game(d, powers)
		put(g, 0, d.champions[champ]["card"])
		put(g, 0, "base:recruit")
		put(g, 1, "base:recruit")
		put(g, 1, "base:troll")
		for t in ["round_start", "round_end", "spell_cast", "card_played", "ally_attacks", "ally_blocks", "ally_kills",
				"ally_strikes_nexus", "you_capture", "foreseen", "ally_countdown_completes", "ally_wins_duel", "enemy_plays"]:
			var u = g.players[0]["board"][0] if not g.players[0]["board"].is_empty() else null
			fire(g, 0, t, {"event_unit": u["uid"] if u != null else -1, "event_card": u["card"] if u != null else "base:recruit"})
		var ally = g.summon(0, "base:recruit")
		g._resolve_events()
		g._check_deaths()
		g._settle()
		for e in g.players[1]["board"].duplicate():
			e["doomed"] = true
		g._check_deaths()
		g._resolve_events()
		g._settle()
		check(g.error == "", champ + " stars run cleanly (" + g.error + ")")
	check(n >= 60, "all Worlds Beyond champions ran (%d, at least the first 60)" % n)
	completed = true

func test_beyond_ayame_permanent_record():
	var d = runner.bundled_db()
	var g = _bundled_game(d, ["beyond:star_ayame_6"])
	var e = put(g, 1, "base:troll")
	e["stunned"] = true
	var hp = g.health_of(e)
	fire(g, 0, "round_end")
	check(g.has_kw(e, "beyond:detention"), "a Stunned enemy gets Detention again")
	check(g.health_of(e) == hp - 1, "and takes 1 damage")
	completed = true

func test_beyond_velorrun_crush_collapses():
	var d = runner.bundled_db()
	var g = _bundled_game(d, ["beyond:star_velorrun_1"])
	var e = put(g, 1, "base:recruit")
	e["power"] = 1
	fire(g, 0, "round_start")
	check(e["doomed"] or not g.players[1]["board"].has(e), "Graviton Pulse: a weakest enemy crushed to 0 Power collapses")
	check(int(g.players[0]["counters"].get("crushed", 0)) >= 2, "crushes count toward the level-up")
	completed = true

func test_beyond_ezra_lawmen_capture():
	var d = runner.bundled_db()
	var g = _bundled_game(d, ["beyond:star_ezra_4"])
	put(g, 1, "base:recruit")
	var lawman = ""
	for id in d.cards:
		if str(id).begins_with("beyond:") and d.cards[id].get("type", "") == "unit" and d.cards[id].get("subtypes", []).has("lawman") and d.cards[id].get("supertype", "") != "champion" and not d.cards[id].get("keywords", []).has("beyond:lockup"):
			lawman = id
			break
	check(lawman != "", "a Lawman follower exists")
	g.summon(0, lawman)
	g._resolve_events()
	g._settle()
	check(g.players[1]["board"].is_empty(), "Life Sentence: the Lawman captures the weakest enemy")
	completed = true

func test_beyond_kessa_perfect_copy():
	var d = runner.bundled_db()
	var g = _bundled_game(d, ["beyond:star_kessa_6"])
	var u = put(g, 0, "base:recruit")
	u["keywords"].append("ephemeral")
	fire(g, 0, "round_end")
	check(not g.has_kw(u, "ephemeral"), "Perfect Copy: allies lose Ephemeral at Round End")
	completed = true

func test_beyond_tsubaki_ghost_fire_and_daigo_drums():
	var d = runner.bundled_db()
	var g = _bundled_game(d, ["beyond:star_tsubaki_4"])
	var e = put(g, 1, "base:troll")
	var other = put(g, 1, "base:recruit")
	g.add_stacks(e, "beyond:foxfire", 2)
	fire(g, 0, "round_end")
	check(g.stacks_of(e, "beyond:foxfire") == 3, "Ghost Fire: an enemy with Foxfire gets 1 more (%d)" % g.stacks_of(e, "beyond:foxfire"))
	check(g.stacks_of(other, "beyond:foxfire") == 0, "an enemy without Foxfire gets none")
	g = _bundled_game(d, ["beyond:star_daigo_4"])
	var a = put(g, 0, "base:recruit")
	g.add_stacks(a, "beyond:drumbeat", 1)
	check(g.stacks_of(a, "beyond:drumbeat") == 2, "Thunder Drums: each Beat adds 1 more (%d)" % g.stacks_of(a, "beyond:drumbeat"))
	completed = true

func test_beyond_hettie_brews_on_tonics_and_ixa_first_contact():
	var d = runner.bundled_db()
	var g = _bundled_game(d, ["beyond:star_hettie_4"])
	fire(g, 0, "spell_cast", {"event_card": "beyond:bitter_tonic"})
	check(g.players[0]["hand"].size() == 1 and d.cards[g.db.base_of(g.players[0]["hand"][0])].get("subtypes", []).has("tonic"), "Bottomless Bottle: a Tonic Brews another")
	g = _bundled_game(d, ["beyond:star_ixa_6"])
	g.players[0]["counters"]["countdowns_completed"] = 6
	fire(g, 0, "ally_countdown_completes")
	check(g.phase == "over" and g.winner == 0, "First Contact: 6 countdowns win")
	completed = true

# ---------- batch 4: Astralab ----------
func _astra_champs(d):
	var out = []
	for champ in d.champions:
		if str(champ).begins_with("astra_"):
			out.append(champ)
	return out

func test_astra_every_champion_has_a_signature_item():
	var d = runner.bundled_db()
	var prog = Progression.new(d, SaveSystem.new().new_profile("t"))
	var champs = _astra_champs(d)
	for champ in champs:
		var card = d.champions[champ]["card"]
		var c = prog.active_constellation(champ)
		var ids = []
		for nd in d.constellations[c]["nodes"]:
			if nd["kind"] == "star":
				ids.append(nd["id"])
		prog.profile["constellations"][c] = ids
		var found = prog.start_bonuses(champ)["items"].filter(func(p): return p.get("card", "") == card and d.items.has(p["item"]) and d.items[p["item"]].get("archetype", "") == "star_signature")
		check(found.size() == 1, champ + " carries one signature item at 5 stars")
	check(champs.size() == 18, "all 18 Astralab champions checked (%d)" % champs.size())
	completed = true

# Every Astralab champion's six stars together, through the triggers they listen to: no engine error.
func test_astra_all_six_stars_run_without_errors():
	var d = runner.bundled_db()
	var champs = _astra_champs(d)
	for champ in champs:
		var powers = []
		for c in d.constellations:
			if d.constellations[c].get("champion", "") != champ:
				continue
			for nd in d.constellations[c]["nodes"]:
				if nd["kind"] == "star":
					powers.append_array(nd.get("effect", {}).get("powers", []))
		check(powers.size() == 6, champ + " has six star powers (%d)" % powers.size())
		var g = _bundled_game(d, powers)
		put(g, 0, d.champions[champ]["card"])
		put(g, 0, "base:recruit")
		put(g, 1, "base:recruit")
		put(g, 1, "base:troll")
		for t in ["round_start", "round_end", "spell_cast", "card_played", "ally_attacks", "ally_blocks", "ally_kills",
				"ally_strikes_nexus", "enemy_plays", "enemy_draws", "enemy_discards", "nexus_damaged", "you_invert",
				"hex_bursts", "nexus_overheals", "enemy_dies"]:
			var u = g.players[0]["board"][0] if not g.players[0]["board"].is_empty() else null
			fire(g, 0, t, {"event_unit": u["uid"] if u != null else -1, "event_card": u["card"] if u != null else "base:recruit", "amount": 2})
		g.draw_card(1)
		g.summon(0, "base:recruit")
		g._resolve_events()
		g._check_deaths()
		g._settle()
		for e in g.players[1]["board"].duplicate():
			e["doomed"] = true
		g._check_deaths()
		g._resolve_events()
		g._settle()
		check(g.error == "", champ + " stars run cleanly (" + g.error + ")")
	check(champs.size() == 18, "all 18 Astralab champions ran (%d)" % champs.size())
	completed = true

func test_astra_ysgarde_eye_for_an_eye():
	var d = runner.bundled_db()
	var g = _bundled_game(d, ["astra_torment:star_ysgarde_6"])
	var en = g.players[1]["nexus"]
	run_effect(g, {"op": "damage", "target": "own_nexus", "amount": 2})
	g._resolve_events()
	run_effect(g, {"op": "damage", "target": "own_nexus", "amount": 3})
	g._resolve_events()
	fire(g, 0, "round_end")
	check(g.players[1]["nexus"] == en - 2 - 3, "Round End: the enemy Nexus takes what yours took this round (%d)" % (en - g.players[1]["nexus"]))
	fire(g, 0, "round_end")
	check(g.players[1]["nexus"] == en - 2 - 3, "the count starts again next round")
	completed = true

func test_astra_brask_chopping_block():
	var d = runner.bundled_db()
	var g = _bundled_game(d, ["astra_torment:star_brask_6"])
	put(g, 1, "base:recruit")
	put(g, 1, "base:recruit")
	var big = put(g, 1, "base:troll")
	var en = g.players[1]["nexus"]
	fire(g, 0, "round_end")
	check(g.players[1]["board"].size() == (1 if g.health_of(big) > 3 else 0), "Round End: enemies at 3 Health or less are executed")
	check(g.players[1]["nexus"] <= en - 2, "each execution deals 1 to the enemy Nexus (%d)" % (en - g.players[1]["nexus"]))
	completed = true

func test_astra_vaeth_the_end_is_here():
	var d = runner.bundled_db()
	var g = _bundled_game(d, ["astra_rev:star_vaeth_6"])
	g.round_num = 6
	var en = g.players[1]["nexus"]
	fire(g, 0, "round_start")
	check(g.players[1]["nexus"] == en - 3, "round 6: 3 damage to the enemy Nexus (%d)" % (en - g.players[1]["nexus"]))
	completed = true
