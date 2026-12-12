extends "res://tests/suite.gd"
# Run pacing (2026-12-11, from studying runs of the original game at every star level; src/adventure/run_pacing.gd):
# mid-boss wins give back lost Nexus health by star level, Regen heals after every win, early enemies on 1- and
# 2-star roads open with fewer cards (enemy rules 7), and mid-bosses are rolled from pools at run start.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const RunPacing = preload("res://src/adventure/run_pacing.gd")
const Progression = preload("res://src/progression/progression.gd")

func _run(adv_id, seed_value = 11):
	var run = AdventureRun.new(db)
	run.start(adv_id, "base:champ_veyra", seed_value)
	return run

func _enter(run, n, tuning = -1):
	run.state["node"] = n["id"]
	run.state["status"] = "combat"
	run.state["combat"] = {"seed": 5, "history": []}
	if tuning > 0:
		run.state["combat"]["enemy_tuning"] = tuning

func _first(run, kind) -> Variant:
	for n in run.adventure()["nodes"]:
		if n["type"] == kind and (kind != "boss" or run.is_midboss(n)) and not n.has("secret"):
			return n
	return null

func test_recovery_shrinks_with_the_star_level():
	check(RunPacing.recovery_percent({"difficulty": 1}) == 100, "1 star: all lost health back")
	check(RunPacing.recovery_percent({"difficulty": 2}) == 100, "2 stars: all")
	check(RunPacing.recovery_percent({"difficulty": 4}) < RunPacing.recovery_percent({"difficulty": 3}), "less on harder roads")
	check(RunPacing.recovery_percent({"difficulty": 7, "nightmare": true}) == 0, "none in Nightmares")
	check(RunPacing.recovery_percent({"difficulty": 1, "boss_recovery": 0}) == 0, "an adventure can turn it off")
	check(RunPacing.recovery_amount({"difficulty": 3}, 10, 30) == 12, "60% of 20 lost = 12")
	completed = true

func test_a_mid_boss_win_gives_lost_health_back():
	var run = _run("base:adv_frostmere")
	var boss = _first(run, "boss")
	check(boss != null, "Frostmere has a mid-boss")
	_enter(run, boss)
	run.finish_combat(0, 4)
	check(int(run.state["nexus"]) == int(run.state["max_nexus"]), "a 2-star mid-boss win heals to full (%d/%d)" % [run.state["nexus"], run.state["max_nexus"]])
	var run2 = _run("base:adv_frostmere")
	var enc = _first(run2, "encounter")
	_enter(run2, enc)
	run2.finish_combat(0, 4)
	check(int(run2.state["nexus"]) == 4, "a normal battle win heals nothing without Regen")
	completed = true

func test_nightmare_mid_bosses_give_nothing_back():
	var run = _run("base:adv_nightmare_hollowfen")
	var boss = _first(run, "boss")
	_enter(run, boss)
	run.finish_combat(0, 4)
	check(int(run.state["nexus"]) == 4, "Nightmare mid-boss: no recovery")
	completed = true

func test_regen_heals_after_every_win_but_not_event_fights():
	var run = _run("base:adv_frostmere")
	run.state["regen"] = 2
	var enc = _first(run, "encounter")
	_enter(run, enc)
	run.finish_combat(0, 5)
	check(int(run.state["nexus"]) == 7, "Regen 2 heals 2 after a win (%d)" % run.state["nexus"])
	_enter(run, enc)
	run.state["fight"] = {"name": "A fight", "enemy": {"deck": "base:starter_ember"}}
	run.finish_combat(0, 5)
	check(int(run.state["nexus"]) == 5, "an event's fight heals nothing")
	completed = true

func test_regen_comes_from_levels_and_powers():
	var b = Progression.combine_bonuses([{"regen": 1}, {"regen": 2}, {"max_nexus": 3}])
	check(int(b["regen"]) == 3, "level rewards add up Regen")
	var run = AdventureRun.new(db)
	run.start("base:adv_frostmere", "base:champ_veyra", 3, {"regen": 2})
	check(int(run.state["regen"]) == 2, "a run starts with its champion's Regen")
	run._power_bonus({"regen": 1})
	check(int(run.state["regen"]) == 3, "a power or relic bonus can add Regen")
	var found = 0
	for r in db.progression["base:default_levels"]["rewards"]:
		found += int(r["reward"].get("regen", 0))
	check(found == 4, "the default level track gives Regen 4 by level 50 (%d)" % found)
	completed = true

func test_early_enemies_on_easy_roads_open_with_fewer_cards():
	var run = _run("base:adv_thornwild_ramble")
	var enc = _first(run, "encounter")
	_enter(run, enc)
	check(int(run.encounter_config()["enemy"].get("open_cards", 4)) == 2, "1 star, first battle: 2 cards")
	run.state["stats"]["wins"] = 1
	check(int(run.encounter_config()["enemy"].get("open_cards", 4)) == 3, "after a win: 3 cards")
	run.state["stats"]["wins"] = 3
	check(not run.encounter_config()["enemy"].has("open_cards"), "later: the normal four")
	run.state["stats"]["wins"] = 0
	_enter(run, enc, 6)
	check(not run.encounter_config()["enemy"].has("open_cards"), "a battle saved under enemy rules 6 keeps four")
	var boss = _first(run, "boss")
	_enter(run, boss)
	check(not run.encounter_config()["enemy"].has("open_cards"), "bosses open with four")
	var hard = _run("base:adv_deep_forge")
	var e2 = _first(hard, "encounter")
	_enter(hard, e2)
	check(not hard.encounter_config()["enemy"].has("open_cards"), "6-star roads open with four")
	completed = true

func test_combat_deals_the_smaller_opening_hand():
	var deck = []
	for i in range(20):
		deck.append("base:recruit")
	var g = Combat.new(db)
	g.setup({"seed": 3, "player": {"cards": deck}, "enemy": {"cards": deck, "open_cards": 2}})
	check(g.players[1]["hand"].size() == 2, "enemy opens with 2 (%d)" % g.players[1]["hand"].size())
	check(g.players[0]["hand"].size() == 4, "player keeps 4")
	completed = true

func test_mid_boss_pools_change_the_boss_between_runs():
	var adv = db.adventures["base:adv_frostmere"]
	var mids = RunPacing.midbosses(adv)
	check(mids.size() == 1, "Frostmere has one mid-boss")
	var choices = RunPacing.choices(db, adv, 0)
	check(choices.size() >= 3, "it has a pool of three or more (%d)" % choices.size())
	var names = {}
	var own_nexus = mids[0]["enemy"].get("nexus", null)
	for s in range(1, 25):
		var run = _run("base:adv_frostmere", s)
		var n = run.node(mids[0]["id"])
		names[n["name"]] = true
		check(n["enemy"].get("nexus", null) == own_nexus, "the stop keeps its own Nexus")
		check(not n["enemy"].has("loot"), "no other adventure's treasure")
		run.state["node"] = n["id"]
		run.state["status"] = "combat"
		run.state["combat"] = {"seed": 5, "history": []}
		var cfg = run.encounter_config()
		check(cfg["enemy"].has("deck") or cfg["enemy"].has("cards"), "the pooled boss has a deck")
	check(names.size() >= 2, "different runs meet different mid-bosses (%s)" % ", ".join(PackedStringArray(names.keys())))
	var a = _run("base:adv_frostmere", 77).node(mids[0]["id"])["name"]
	var b = _run("base:adv_frostmere", 77).node(mids[0]["id"])["name"]
	check(a == b, "the same seed meets the same boss")
	completed = true

func test_pools_stay_inside_their_kind():
	for id in RunPacing.partners(db, db.adventures["base:adv_nightmare_hollowfen"]):
		check(db.adventures[id].get("nightmare", false), "Nightmares pool only with Nightmares: " + id)
	for id in RunPacing.partners(db, db.adventures["base:adv_frostmere"]):
		check(not db.adventures[id].get("nightmare", false), "normal roads pool with normal roads: " + id)
		check(abs(int(db.adventures[id]["difficulty"]) - 2) <= RunPacing.POOL_SPREAD, "about the same stars: " + id)
	check(not RunPacing.pool_on({"guided": {}}), "guided runs keep their bosses")
	check(RunPacing.cast(db, {"boss_pool": false, "nodes": []}, [], "x") == 0, "an adventure can turn pools off")
	completed = true

# ---------- map fog (src/adventure/map_fog.gd) ----------
const MapFog = preload("res://src/adventure/map_fog.gd")

func _road() -> Dictionary:
	# a straight road a-b-c-d-e-f with a power stop at e and a boss at f
	var ids = ["a", "b", "c", "d", "e", "f"]
	var nodes = []
	for i in range(ids.size()):
		nodes.append({"id": ids[i], "type": "power" if ids[i] == "e" else ("boss" if ids[i] == "f" else "encounter"),
			"next": [ids[i + 1]] if i + 1 < ids.size() else []})
	return {"start": {"nodes": ["a"]}, "nodes": nodes}

func test_fog_hides_stops_beyond_sight_but_never_bosses_or_powers():
	var adv = _road()
	var st = {"position": "", "completed": []}
	var f = MapFog.fogged(adv, st)
	check(not f.has("a") and not f.has("b"), "the first two stops show")
	check(f.has("c") and f.has("d"), "further ones are in fog")
	check(not f.has("e") and not f.has("f"), "power stops and bosses always show")
	st = {"position": "b", "completed": ["a", "b"]}
	f = MapFog.fogged(adv, st)
	check(not f.has("c") and not f.has("d"), "walking on clears the fog ahead")
	st = {"position": "", "completed": [], "vision": 2}
	check(MapFog.fogged(adv, st).is_empty() or not MapFog.fogged(adv, st).has("d"), "more sight sees further")
	check(MapFog.fogged(adv, {"position": "", "completed": [], "guided": "x"}).is_empty(), "guided runs have no fog")
	completed = true

func test_fog_never_hides_an_open_stop_on_a_real_map():
	var run = _run("base:adv_iron_march")
	for step in range(6):
		var open = run.available_nodes()
		var f = MapFog.fogged(run.adventure(), run.state)
		for id in open:
			check(not f.has(id), "open stop %s is never in fog" % id)
		if open.is_empty():
			break
		run.state["completed"].append(open[0])
		run.state["position"] = open[0]
	completed = true

func test_sight_comes_from_levels():
	var b = Progression.combine_bonuses([{"vision": 1}, {"vision": 1}])
	check(int(b["vision"]) == 2, "level rewards add up sight")
	var run = AdventureRun.new(db)
	run.start("base:adv_frostmere", "base:champ_veyra", 3, {"vision": 2})
	check(MapFog.sight(run.state) == MapFog.BASE_SIGHT + 2, "a run sees further with it")
	completed = true

func test_mid_bosses_never_bring_the_final_boss_enemy():
	const RunPacing = preload("res://src/adventure/run_pacing.gd")
	const AdventureRun = preload("res://src/adventure/adventure_run.gd")
	for adv_id in ["base:adv_undercity", "base:adv_rift_below"]:
		for s in range(12):
			var run = AdventureRun.new(db)
			run.start(adv_id, "base:champ_veyra", 100 + s)
			var nodes = run.adventure()["nodes"]
			var final_enemy = ""
			for n in nodes:
				if n["type"] == "boss" and n.get("next", []).is_empty() and not n.has("secret") and not n.get("secret_boss", false):
					final_enemy = RunPacing.enemy_of(n)
			check(final_enemy != "", "%s has a final boss" % adv_id)
			var seen = {}
			for n in nodes:
				if RunPacing.is_midboss(n):
					var who = RunPacing.enemy_of(n)
					check(who != final_enemy, "%s seed %d: mid-boss %s does not bring the final boss's enemy (%s)" % [adv_id, s, n["id"], who])
					check(not seen.has(who), "%s seed %d: no two mid-bosses bring the same enemy (%s)" % [adv_id, s, who])
					seen[who] = true
	completed = true
