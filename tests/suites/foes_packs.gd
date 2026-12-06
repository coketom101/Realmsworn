extends "res://tests/suite.gd"
# Foes in every bundled pack (Thomas, 2026-12-06: "i want new content to be added to all packs"): Worlds Beyond,
# Expansion 1 and the three Astralab packs each bring themed foes (tools/foes_packs.py) that join every adventure's
# roll while the pack is on; a rolled pack foe falls back to the stop's own enemy when its pack is switched off.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const Validator = preload("res://src/content/validator.gd")

const PACKS = ["beyond", "expansion1", "astra_elight", "astra_rev", "astra_torment"]

func test_every_bundled_pack_has_valid_foes():
	var d = runner.bundled_db()
	var v = Validator.new(d)
	for pack in PACKS:
		var mine = d.foes.keys().filter(func(id): return id.begins_with(pack + ":"))
		check(mine.size() >= 4, "%s has foes (got %d)" % [pack, mine.size()])
		var elites = mine.filter(func(id): return d.foes[id]["stops"].has("elite"))
		check(elites.size() >= 2 and elites.size() < mine.size(), "%s has encounter and elite foes" % pack)
		for id in mine:
			var f = d.foes[id]
			check(v.validate("foes", f).is_empty(), "%s is valid: %s" % [id, str(v.validate("foes", f))])
			check(str(f.get("style", "")) != "", "%s has its own style line" % id)
			for pw in f["powers"]:
				check(d.powers.has(pw) and int(d.powers[pw].get("weight", 1)) == 0, "%s power %s exists and is never offered" % [id, pw])
	completed = true

func test_pack_foes_join_the_roll():
	var d = runner.bundled_db()
	var met = {}
	for s in range(40):
		var run = AdventureRun.new(d)
		run.start("base:adv_iron_march", "base:champ_veyra", 100 + s)
		for n in run.adventure()["nodes"]:
			if typeof(n.get("enemy")) == TYPE_DICTIONARY and n["enemy"].has("foe"):
				met[str(n["enemy"]["foe"]).get_slice(":", 0)] = true
	check(met.has("base"), "base foes are met")
	check(met.keys().size() >= 3, "pack foes are met too: %s" % str(met.keys()))
	completed = true

func test_switched_off_pack_foe_falls_back_to_the_stop_enemy():
	var d = runner.bundled_db()
	var run = AdventureRun.new(d)
	var pack_foe = ""
	for s in range(60):
		run = AdventureRun.new(d)
		run.start("base:adv_iron_march", "base:champ_veyra", 300 + s)
		for n in run.adventure()["nodes"]:
			if typeof(n.get("enemy")) == TYPE_DICTIONARY and not str(n["enemy"].get("foe", "base:")).begins_with("base:"):
				pack_foe = n["id"]
				break
		if pack_foe != "":
			break
	check(pack_foe != "", "a run meets a pack foe")
	var n = run.node(pack_foe)
	var authored = n["enemy"]["fallback"]
	check(typeof(authored) == TYPE_DICTIONARY and not authored.has("foe_rolled"), "the stop's own enemy is kept beside it")
	# Load the saved run into a game without that pack.
	var saved = JSON.parse_string(JSON.stringify(run.state))
	var again = AdventureRun.new(db, saved)
	var enemy = again.foes().playable(again.node(pack_foe)["enemy"])
	check(enemy == again.node(pack_foe)["enemy"]["fallback"] and not enemy.has("foe_rolled"), "without the pack the battle uses the stop's own enemy")
	again.state["node"] = pack_foe
	again.state["status"] = "combat"
	again.state["combat"] = {"seed": 5, "history": []}
	var cfg = again.encounter_config()
	var known = cfg["enemy"].get("cards", []).all(func(c): return db.cards.has(c))
	check(known, "the battle has only cards this game knows")
	# Base foes keep no copy (smaller saves).
	var base_stop = run.adventure()["nodes"].filter(func(x): return typeof(x.get("enemy")) == TYPE_DICTIONARY and str(x["enemy"].get("foe", "")).begins_with("base:"))
	check(base_stop.is_empty() or not base_stop[0]["enemy"].has("fallback"), "base foes carry no fallback")
	completed = true

func test_every_pack_foe_plays_a_battle():
	var d = runner.bundled_db()
	var bad = []
	var ids = d.foes.keys().filter(func(id): return not id.begins_with("base:"))
	ids.sort()
	for i in range(ids.size()):
		var f = d.foes[ids[i]]
		var g = Combat.new(d, 700 + i)
		g.setup({"player": {"deck": "base:deck_kael", "nexus": 20}, "enemy": {"cards": f["cards"], "powers": f["powers"], "nexus": 12, "personality": f["personality"]}})
		var bots = [AIPlayer.new("midrange"), AIPlayer.new(f["personality"])]
		var steps = 0
		while g.phase != "over" and g.error == "" and steps < 2500:
			steps += 1
			var p = g.priority
			if g.phase == "mulligan":
				p = 0 if not g.players[0]["mulligan_done"] else 1
			if not g.apply(bots[p].choose(g, p)):
				break
		if g.phase != "over" or g.error != "":
			bad.append("%s: %s" % [ids[i], g.error if g.error != "" else "did not finish"])
	check(bad.is_empty(), "every pack foe finishes a bot battle: %s" % str(bad.slice(0, 3)))
	completed = true

func test_region_roads_meet_only_their_own_foes():
	var d = runner.bundled_db()
	var adv = d.adventures["base:adv_iron_march"].duplicate(true)
	adv["id"] = "beyond:adv_test_road"
	adv["region"] = "The Starfall"
	adv["foes"] = "region"
	d.adventures[adv["id"]] = adv
	var met = {}
	for s in range(12):
		var run = AdventureRun.new(d)
		run.start(adv["id"], "base:champ_veyra", 500 + s)
		for n in run.adventure()["nodes"]:
			if typeof(n.get("enemy")) == TYPE_DICTIONARY and n["enemy"].has("foe"):
				met[str(n["enemy"]["foe"])] = true
	check(not met.is_empty(), "the road meets foes")
	check(met.keys().all(func(id): return d.foes[id].get("regions", []).has("The Starfall")), "only Starfall foes: %s" % str(met.keys()))
	# A region with no foes of its own falls back to the pack's foes.
	adv["region"] = "Nowhere Yet"
	var pool = AdventureRun.new(d).foes().pool(adv, "elite")
	check(not pool.is_empty() and pool.all(func(id): return id.begins_with("beyond:")), "no region foes: the pack's own foes")
	adv["foes"] = true
	check(AdventureRun.new(d).foes().pool(adv, "elite").any(func(id): return id.begins_with("base:")), "an open adventure meets every pack's foes")
	d.adventures.erase(adv["id"])
	completed = true
