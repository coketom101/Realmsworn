extends "res://tests/suite.gd"
# Archetype foes and enemy rules version 2 (2026-12-06, Thomas: stronger, more varied enemies, harder Nightmares,
# fights of 2 to 5 minutes): content kind "foes" (src/adventure/foes.gd), rolled into each run's own map by
# AdventureRun.cast_foes; enemy Nexus by stop type (NEXUS_MULT) and enemy strength from powers held (THREAT,
# NIGHTMARE_THREAT); Nightmare-only enemy effects; battles saved before version 2 keep their old numbers.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const Foes = preload("res://src/adventure/foes.gd")
const Validator = preload("res://src/content/validator.gd")

func _run(adv_id, seed_value = 11):
	var run = AdventureRun.new(db)
	run.start(adv_id, "base:champ_veyra", seed_value)
	return run

func _foe_stops(run):
	return run.adventure()["nodes"].filter(func(n): return typeof(n.get("enemy")) == TYPE_DICTIONARY and n["enemy"].has("foe"))

# Puts the run on a battle stop as a new battle (as enter() does, without walking the map).
func _battle_at(run, n):
	run.state["node"] = n["id"]
	run.state["status"] = "combat"
	run.state["combat"] = {"seed": 5, "history": []}

func test_foe_content_is_valid_and_covers_every_archetype():
	check(db.foes.size() >= 90, "at least 90 foes (got %d)" % db.foes.size())
	var v = Validator.new(db)
	var bad = []
	var seen = {}
	for id in db.foes:
		var f = db.foes[id]
		var errs = v.validate("foes", f)
		if not errs.is_empty():
			bad.append("%s %s" % [id, errs])
		for pw in f.get("powers", []):
			if not db.powers.has(pw):
				bad.append("%s: unknown power %s" % [id, pw])
		seen["%s|%s|%d" % [f["archetype"], f["stops"][0], int(f["tiers"][0])]] = true
	check(bad.is_empty(), "every foe passes the in-game validator: %s" % str(bad.slice(0, 3)))
	for arch in Foes.ARCHETYPES:
		for key in ["encounter|1", "encounter|3", "encounter|6", "elite|2", "elite|6", "elite|10"]:
			var parts = key.split("|")
			check(seen.has("%s|%s|%s" % [arch, parts[0], parts[1]]), "%s has a %s foe from difficulty %s" % [arch, parts[0], parts[1]])
	completed = true

func test_runs_roll_foes_into_their_own_map():
	var content_before = JSON.stringify(db.adventures["base:adv_iron_march"]["nodes"])
	var a = _run("base:adv_iron_march", 11)
	var b = _run("base:adv_iron_march", 11)
	check(not _foe_stops(a).is_empty(), "some battle stops meet an archetype foe")
	check(JSON.stringify(db.adventures["base:adv_iron_march"]["nodes"]) == content_before, "the adventure content is not changed")
	check(JSON.stringify(a.adventure()["nodes"]) == JSON.stringify(b.adventure()["nodes"]), "the same seed meets the same foes")
	var differs = false
	for s in range(12, 20):
		if JSON.stringify(_run("base:adv_iron_march", s).adventure()["nodes"]) != JSON.stringify(a.adventure()["nodes"]):
			differs = true
	check(differs, "other seeds meet other foes")
	for n in a.adventure()["nodes"]:
		if n["type"] == "boss" or n.has("secret"):
			check(not n.get("enemy", {}).has("foe"), "bosses and secret stops keep their own enemy (%s)" % n["id"])
	# A saved run keeps its foes: the map is in the run's state.
	var saved = JSON.parse_string(JSON.stringify(a.state))
	var again = AdventureRun.new(db, saved)
	check(_foe_stops(again).size() == _foe_stops(a).size(), "a loaded save keeps its foes")
	completed = true

func test_named_fixed_and_off():
	var foe_id = db.foes.keys()[0]
	var adv = {"id": "test:adv", "name": "T", "difficulty": 3, "start": {"nexus": 20, "nodes": ["a"]},
		"nodes": [
			{"id": "a", "type": "encounter", "x": 0, "y": 0, "next": ["b"], "enemy": {"deck": "base:deck_kael", "nexus": 9, "fixed": true}},
			{"id": "b", "type": "encounter", "x": 1, "y": 0, "next": ["c"], "enemy": {"deck": "base:deck_kael", "nexus": 9, "foe": foe_id, "powers": ["base:power_thick_hide"]}},
			{"id": "c", "type": "boss", "x": 2, "y": 0, "next": [], "enemy": {"deck": "base:deck_kael", "nexus": 15}}]}
	var run = AdventureRun.new(db)
	run.start(adv.duplicate(true), "base:champ_veyra", 3)
	check(not run.node("a")["enemy"].has("foe"), "an enemy marked fixed is never rolled")
	var e = run.node("b")["enemy"]
	check(e.get("foe", "") == foe_id, "a named foe is always met")
	check(e["cards"] == db.foes[foe_id]["cards"], "the foe brings its deck")
	check(e["powers"].has("base:power_thick_hide") and e["powers"].has(db.foes[foe_id]["powers"][0]), "foe powers and the stop's powers together")
	check(int(e["nexus"]) == 9, "the stop keeps its Nexus")
	check(run.node("b")["name"] == db.foes[foe_id]["name"], "the stop takes the foe's name")
	var off = adv.duplicate(true)
	off["foes"] = false
	var run2 = AdventureRun.new(db)
	run2.start(off, "base:champ_veyra", 3)
	check(not run2.node("b")["enemy"].has("foe_rolled") and not run2.node("b")["enemy"].has("cards"), "an adventure with foes false rolls none")
	completed = true

func test_battle_config_uses_foe_and_new_nexus():
	var run = _run("base:adv_iron_march", 11)
	var n = _foe_stops(run)[0]
	_battle_at(run, n)
	var cfg = run.encounter_config()
	check(cfg["enemy"]["cards"] == db.foes[n["enemy"]["foe"]]["cards"], "the battle uses the foe's deck")
	var mult = float(AdventureRun.NEXUS_MULT[n["type"]])
	var base = int(round(float(n["enemy"]["nexus"]) * mult))
	check(run.enemy_base_nexus(n) == base, "Nexus = authored x stop multiplier (%d)" % base)
	check(cfg["enemy"]["nexus"] == base + run.enemy_nexus_bonus(base), "plus growth from your strength")
	check(run.state["combat"]["enemy_tuning"] == AdventureRun.ENEMY_TUNING, "the battle is marked with the rules it started with")
	completed = true

func test_battle_saved_before_version_2_keeps_old_numbers():
	var run = _run("base:adv_nightmare_crown", 4)
	var n = null
	for x in run.adventure()["nodes"]:
		if x["type"] == "boss":
			n = x
			break
	_battle_at(run, n)
	run.state["combat"]["history"] = [{"type": "pass", "player": 0}]   # a battle under way, saved without the mark
	run.state["powers"] = ["a", "b", "c", "d", "e", "f", "g", "h"]
	var authored = int(n["enemy"]["nexus"]) + int(run.run_mutators().get("enemy_nexus", 0))
	check(run.enemy_tuning() == 1, "an old battle in progress uses rules version 1")
	check(run.enemy_base_nexus(n) == authored, "old battle: authored Nexus")
	check(is_equal_approx(float(run.enemy_scaling()["stats_from_powers"]["start"]), AdventureRun.STATS_FROM_POWERS["start"]), "old battle: old Nightmare growth")
	run.state["combat"] = {"seed": 5, "history": []}
	check(run.enemy_tuning() == AdventureRun.ENEMY_TUNING, "a new battle uses version 2")
	check(run.enemy_base_nexus(n) > authored, "new battle: higher Nexus")
	check(is_equal_approx(float(run.enemy_scaling()["stats_from_powers"]["start"]), AdventureRun.NIGHTMARE_THREAT["start"]), "new battle: Nightmare threat")
	completed = true

func test_threat_grows_with_powers_in_every_adventure():
	var run = _run("base:adv_ashen_road", 2)
	run.state["powers"] = []
	check(run.enemy_power_growth() == 0.0, "no growth with no powers")
	run.state["powers"] = ["a", "b", "c", "d", "e", "f", "g", "h"]
	check(run.enemy_power_growth() > 0.0, "growth in a normal adventure from version 2")
	var nm = _run("base:adv_nightmare_crown", 2)
	nm.state["powers"] = run.state["powers"].duplicate()
	check(nm.enemy_power_growth() > run.enemy_power_growth(), "Nightmares grow faster")
	completed = true

func test_nightmare_effects_only_in_nightmares():
	var normal = _run("base:adv_iron_march", 2)
	var nm = _run("base:adv_nightmare_crown", 2)
	var only = func(id): return str(db.powers[id]["node_effect"].get("only", "")) == "nightmare"
	var pn = normal.node_effect_pool("encounter")
	var pm = nm.node_effect_pool("encounter")
	check(not pn.is_empty() and not pn.any(only), "normal adventures never roll Nightmare effects")
	check(not pm.is_empty() and pm.all(only), "Nightmares roll only Nightmare effects")
	completed = true

func test_every_foe_plays_a_battle():
	var bad = []
	var ids = db.foes.keys()
	ids.sort()
	for i in range(ids.size()):
		var f = db.foes[ids[i]]
		var g = Combat.new(db, 300 + i)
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
	check(bad.is_empty(), "every foe finishes a bot battle: %s" % str(bad.slice(0, 3)))
	completed = true
