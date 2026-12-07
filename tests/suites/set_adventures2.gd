extends "res://tests/suite.gd"
# More adventures and bosses for the four newest Worlds Beyond sets (tools/set_adventures2.py, 2026-12-07): a 3-star
# adventure and a Nightmare per set, a power of its own for every mid-boss, set elite powers, final bosses with phases
# (the Nightmares' third phase at a quarter health) and two new foes per set.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const AdventureStructure = preload("res://src/adventure/adventure_structure.gd")
const Foes = preload("res://src/adventure/foes.gd")
const Effects = preload("res://src/engine/effects.gd")
const ArtFolderPath = preload("res://src/content/art_folder.gd")

# id -> [region, stops on the shortest walk, mid-bosses]
const ADVENTURES = {
	"beyond:adv_drake_hatching": ["The Drake Clans", 17, 2],
	"beyond:adv_nightmare_wyrm_moot": ["The Drake Clans", 26, 4],
	"beyond:adv_carnival_matinee": ["The Hollow Carnival", 17, 2],
	"beyond:adv_nightmare_last_show": ["The Hollow Carnival", 26, 4],
	"beyond:adv_neon_night_market": ["Neon Verge", 17, 2],
	"beyond:adv_nightmare_system_crash": ["Neon Verge", 26, 4],
	"beyond:adv_spine_foothills": ["The Worldspine", 17, 2],
	"beyond:adv_nightmare_titan_wake": ["The Worldspine", 26, 4],
}
const NEW_FOES = ["beyond:foe_smoke_riders", "beyond:foe_moot_champions", "beyond:foe_fire_eaters", "beyond:foe_clockwork_band",
	"beyond:foe_rooftop_snipers", "beyond:foe_rogue_mainframe", "beyond:foe_thunder_herders", "beyond:foe_quarry_giants"]

var _db = null

func _pack_db():
	if _db == null:
		_db = runner.bundled_db()
	return _db

func _walk(adv):
	var nodes = {}
	for n in adv["nodes"]:
		if not n.has("secret"):
			nodes[n["id"]] = n
	var dist = {}
	var frontier = adv["start"]["nodes"].duplicate()
	for id in frontier:
		dist[id] = 1
	var best = 0
	while not frontier.is_empty():
		var id = frontier.pop_front()
		var n = nodes.get(id)
		if n == null:
			continue
		if n["next"].is_empty():
			best = dist[id] if best == 0 else min(best, dist[id])
		for nxt in n["next"]:
			if nodes.has(nxt) and not dist.has(nxt):
				dist[nxt] = dist[id] + 1
				frontier.append(nxt)
	return best

func test_new_set_adventures_have_their_own_bosses():
	var d = _pack_db()
	var mid_powers = {}
	for id in ADVENTURES:
		var want = ADVENTURES[id]
		check(d.adventures.has(id), id + " is loaded")
		if not d.adventures.has(id):
			continue
		var adv = d.adventures[id]
		check(adv["region"] == want[0], id + " belongs to " + want[0])
		check(AdventureStructure.check(adv).is_empty(), "%s has the standard structure: %s" % [id, str(AdventureStructure.check(adv))])
		check(_walk(adv) >= want[1], "%s: %d stops on the shortest walk (target %d)" % [id, _walk(adv), want[1]])
		check(adv.get("any_champion", false) and not adv.get("unlock", {}).has("completed"), id + " is open to all, unlocks by wins")
		check(adv.get("foes", "") == "region", id + " rolls its own set's foes")
		check(not ArtFolderPath.find("adventures", id).is_empty(), id + " has a tile picture")
		check(adv["nodes"].any(func(n): return n.has("secret")), id + " has a secret stop")
		var nightmare = want[1] >= 26
		check(adv.get("nightmare", false) == nightmare, id + " Nightmare flag")
		# Mid-bosses: each its champion's own power, none shared inside the adventure.
		var mids = adv["nodes"].filter(func(n): return n["type"] == "boss" and not n["next"].is_empty() and not n.has("secret"))
		check(mids.size() == want[2], "%s has %d mid-bosses" % [id, mids.size()])
		var seen = {}
		for m in mids:
			var pws = m["enemy"]["powers"]
			check(pws.size() == 1 and pws[0].begins_with("beyond:miniboss_") and d.powers.has(pws[0]), m["name"] + " has a mid-boss power of its own")
			check(not seen.has(pws[0]), m["name"] + " power not shared in the adventure")
			seen[pws[0]] = true
			mid_powers[pws[0]] = true
		# Elites carry a set elite power.
		for n in adv["nodes"]:
			if n["type"] == "elite":
				check(n["enemy"]["powers"].any(func(p): return p.begins_with("beyond:elite_") and d.powers.has(p)), "%s/%s has a set elite power" % [id, n["id"]])
		# The final boss: a boss power with a half-health phase, and a quarter-health phase in the Nightmares.
		var finals = adv["nodes"].filter(func(n): return n["type"] == "boss" and n["next"].is_empty() and not n.has("secret"))
		check(finals.size() == 1, id + " has one final boss")
		var own = finals[0]["enemy"]["powers"].filter(func(p): return p.begins_with("beyond:boss_"))
		check(own.size() == 1 and d.powers.has(own[0]), id + " final boss has its own boss power")
		if own.size() == 1 and d.powers.has(own[0]):
			var triggers = d.powers[own[0]]["abilities"].map(func(a): return a["trigger"])
			check(triggers.has("round_start") and triggers.has("nexus_half"), own[0] + " has a half-health phase")
			check(triggers.has("nexus_damaged") == nightmare, own[0] + " quarter phase only in Nightmares")
	check(mid_powers.size() == 24, "24 different mid-boss powers: %d" % mid_powers.size())
	for f in NEW_FOES:
		check(d.foes.has(f) and d.powers.has(d.foes[f]["powers"][0]), f + " is loaded with its power")
	completed = true

func test_new_foes_roll_into_the_old_set_adventure():
	var d = _pack_db()
	var foes = Foes.new(d)
	var adv = d.adventures["beyond:adv_nightmare_wyrm_moot"]
	check(foes.pool(adv, "elite").has("beyond:foe_moot_champions"), "the Moot Champions can meet a Nightmare elite stop")
	check(foes.pool(d.adventures["beyond:adv_drake_hatching"], "encounter").has("beyond:foe_smoke_riders"), "Smoke Riders roll at 3 stars")
	check(foes.pool(d.adventures["beyond:adv_burning_aeries"], "encounter").has("beyond:foe_smoke_riders"), "and in the old 6-star adventure")
	check(not foes.pool(adv, "encounter").any(func(f): return not d.foes[f].get("regions", []).has("The Drake Clans")), "only Drake Clans foes")
	completed = true

func test_nightmare_boss_quarter_phase_fires_once():
	var d = _pack_db()
	var run = AdventureRun.new(d)
	run.start("beyond:adv_nightmare_wyrm_moot", "base:champ_kael", 3)
	run.state["node"] = "final"
	run.state["status"] = "combat"
	var g = Combat.new(d, 21)
	g.setup(run.encounter_config())
	check(g.error == "", "the Moot's final boss sets up: " + g.error)
	check(g.players[1]["powers"].has("beyond:boss_voice_of_the_moot"), "the boss holds Voice of the Moot")
	var u = g.summon(0, "base:recruit")
	check(u != null, "a unit to take the blast")
	if u == null:
		completed = true
		return
	u["health"] = 9
	var m = int(g.players[1]["max_nexus"])
	var q = m / 4
	g.damage_nexus(1, m - q - 1)   # past half, not yet a quarter
	g._settle()
	check(int(u["damage"]) == 0, "no quarter-health blast above a quarter: %d" % int(u["damage"]))
	g.damage_nexus(1, 1)
	g._settle()
	check(int(u["damage"]) == 2, "at a quarter health the boss deals 2 to all enemies: %d" % int(u["damage"]))
	g.damage_nexus(1, 1)
	g._settle()
	check(int(u["damage"]) == 2, "the quarter phase fires only once")
	completed = true

func _play(d, id, n, seed_value):
	var run = AdventureRun.new(d)
	run.start(id, "base:champ_kael", 5)
	run.state["node"] = n["id"]
	run.state["status"] = "combat"
	var cfg = run.encounter_config()
	var g = Combat.new(d, seed_value)
	g.setup(cfg)
	check(g.error == "", "%s/%s sets up: %s" % [id, n["id"], g.error])
	var bots = [AIPlayer.new("midrange"), AIPlayer.new(cfg["enemy"].get("personality", "midrange"))]
	var steps = 0
	while g.phase != "over" and g.error == "" and steps < 3000:
		steps += 1
		var p = g.priority
		if g.phase == "mulligan":
			p = 0 if not g.players[0]["mulligan_done"] else 1
		if not g.choices.is_empty():
			p = int(g.choices[0].get("player", p))
		if not g.apply(bots[p].choose(g, p)):
			check(false, "%s/%s: illegal AI action in %s" % [id, n["id"], g.phase])
			break
	check(g.error == "", "%s/%s: no engine error (%s)" % [id, n["id"], g.error])
	return g.phase == "over"

func test_new_bosses_and_elites_play():
	var d = _pack_db()
	var total = 0
	var finished = 0
	for id in ADVENTURES:
		var adv = d.adventures.get(id)
		if adv == null:
			continue
		var picked = []
		var mid = adv["nodes"].filter(func(n): return n["type"] == "boss" and not n["next"].is_empty() and not n.has("secret"))
		var fin = adv["nodes"].filter(func(n): return n["type"] == "boss" and n["next"].is_empty() and not n.has("secret"))
		var elite = adv["nodes"].filter(func(n): return n["type"] == "elite" and not n.has("secret"))
		picked += [mid[mid.size() - 1], fin[0], elite[0]]
		for n in picked:
			total += 1
			if _play(d, id, n, 31 + total):
				finished += 1
	check(total == 24, "%d set battles" % total)
	check(finished >= total - 1, "battles finish: %d of %d" % [finished, total])
	completed = true

func test_new_foes_play():
	var d = _pack_db()
	var foes = Foes.new(d)
	var played = 0
	for f in NEW_FOES:
		if not d.foes.has(f):
			continue
		var region = d.foes[f]["regions"][0]
		var adv_id = ""
		for id in ADVENTURES:
			if ADVENTURES[id][0] == region and ADVENTURES[id][1] >= 26:
				adv_id = id
		var stop = d.foes[f]["stops"][0]
		var n = d.adventures[adv_id]["nodes"].filter(func(x): return x["type"] == stop and not x.has("secret"))[0].duplicate(true)
		n["enemy"] = foes.enemy_with(n["enemy"], f)
		var run = AdventureRun.new(d)
		run.start(adv_id, "base:champ_kael", 5)
		# The run's own map copy holds the stop with this foe in it.
		var nodes = run.adventure()["nodes"].duplicate(true)
		for i in nodes.size():
			if nodes[i]["id"] == n["id"]:
				nodes[i] = n
		run.state["map_nodes"] = nodes
		run.state["node"] = n["id"]
		run.state["status"] = "combat"
		var cfg = run.encounter_config()
		check(cfg["enemy"]["powers"].has(d.foes[f]["powers"][0]), f + " brings its power")
		var g = Combat.new(d, 70 + played)
		g.setup(cfg)
		check(g.error == "", f + " sets up: " + g.error)
		var bots = [AIPlayer.new("midrange"), AIPlayer.new(cfg["enemy"].get("personality", "midrange"))]
		var steps = 0
		while g.phase != "over" and g.error == "" and steps < 3000:
			steps += 1
			var p = g.priority
			if g.phase == "mulligan":
				p = 0 if not g.players[0]["mulligan_done"] else 1
			if not g.choices.is_empty():
				p = int(g.choices[0].get("player", p))
			if not g.apply(bots[p].choose(g, p)):
				check(false, f + ": illegal AI action in " + g.phase)
				break
		check(g.error == "", f + ": no engine error " + g.error)
		played += 1
	check(played == NEW_FOES.size(), "%d new foes played" % played)
	completed = true
