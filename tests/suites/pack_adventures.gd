extends "res://tests/suite.gd"
# Pack adventures (Thomas, 2026-12-06: new content goes to every pack): one long adventure per Worlds Beyond set,
# Expansion 1 and each Astralab pack (tools/pack_adventures.py). Checks the standard structure, the walk length for
# the difficulty, pictures, the adventure's own completion rewards, the boss powers, and plays a battle of each kind.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const AdventureStructure = preload("res://src/adventure/adventure_structure.gd")
const Progression = preload("res://src/progression/progression.gd")
const SaveSystem = preload("res://src/save/save_system.gd")
const ArtFolderPath = preload("res://src/content/art_folder.gd")

# id -> stops on one walk (tools/pack_adventures.py ADVENTURES "walk")
const PACK_ADVENTURES = {
	"beyond:adv_hikari_festival": 15, "beyond:adv_moonward_pilgrimage": 17, "beyond:adv_starfall_crash": 18,
	"beyond:adv_ashfall_last_train": 20, "beyond:adv_gaslit_masquerade": 21, "beyond:adv_necropolis_descent": 23,
	"expansion1:adv_uncharted_marches": 20, "astra_elight:adv_dawn_crusade": 21,
	"astra_torment:adv_thorned_throne": 26, "astra_rev:adv_end_of_days": 28}

var _db = null

func _pack_db():
	if _db == null:
		_db = runner.bundled_db()
	return _db

# Stops on the shortest walk from the start to the final boss (secret stops left out).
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

func test_every_pack_has_a_long_adventure():
	var d = _pack_db()
	for id in PACK_ADVENTURES:
		check(d.adventures.has(id), id + " is loaded")
		if not d.adventures.has(id):
			continue
		var adv = d.adventures[id]
		check(AdventureStructure.check(adv).is_empty(), "%s has the standard structure: %s" % [id, str(AdventureStructure.check(adv))])
		check(_walk(adv) >= PACK_ADVENTURES[id], "%s: %d stops on the shortest walk (target %d)" % [id, _walk(adv), PACK_ADVENTURES[id]])
		check(adv.get("any_champion", false), id + " is open to every champion")
		check(not adv.get("unlock", {}).has("completed"), id + " unlocks by wins only (packs can be turned off one by one)")
		check(not ArtFolderPath.find("adventures", id).is_empty(), id + " has a tile picture")
		var finals = adv["nodes"].filter(func(n): return n["type"] == "boss" and n["next"].is_empty() and not n.has("secret"))
		check(finals.size() == 1, id + " has one final boss")
		var mids = adv["nodes"].filter(func(n): return n["type"] == "boss" and not n["next"].is_empty())
		check(mids.size() >= 1, "%s has %d mid-bosses" % [id, mids.size()])
		check(adv["nodes"].any(func(n): return n.has("secret")), id + " has a secret stop")
		check(adv.get("rewards", {}).get("win", {}).has("fragments"), id + " pays its own completion rewards")
		var fin = finals[0]
		var own = fin["enemy"]["powers"].filter(func(p): return p.begins_with(id.split(":")[0] + ":boss_"))
		check(own.size() == 1 and d.powers.has(own[0]), id + " final boss has its pack's boss power")
		if own.size() == 1 and d.powers.has(own[0]):
			var triggers = d.powers[own[0]]["abilities"].map(func(a): return a["trigger"])
			check(triggers.has("nexus_half") and triggers.has("round_start"), own[0] + " has a half-health phase")
		if id.begins_with("astra_torment") or id.begins_with("astra_rev"):
			check(adv.get("nightmare", false) and adv.get("enemy_scaling", {}).has("stats_from_powers"), id + " is a Nightmare with enemy growth")
	completed = true

func test_pack_adventure_pays_its_own_rewards():
	var d = _pack_db()
	var profile = SaveSystem.new().new_profile("pack_adv")
	var pr = Progression.new(d, profile)
	var before = pr.currency("gemstones")
	# No champion: no first-win bonus or XP, only the adventure's own payout.
	pr.apply_run({"adventure": "beyond:adv_starfall_crash", "status": "won", "champion_id": "",
		"xp": 0, "stats": {"wins": 0}})
	var want = int(d.adventures["beyond:adv_starfall_crash"]["rewards"]["win"]["gemstones"])
	var eco = pr.economy()
	check(pr.currency("gemstones") - before == want * int(eco.get("multiplier", 1)), "a pack adventure win pays its own gemstones: %d" % (pr.currency("gemstones") - before))
	completed = true

func test_a_battle_of_each_kind_plays():
	var d = _pack_db()
	var total = 0
	var finished = 0
	for id in PACK_ADVENTURES:
		if not d.adventures.has(id):
			continue
		var picked = {}
		for n in d.adventures[id]["nodes"]:
			if AdventureRun.COMBAT_TYPES.has(n["type"]) and not picked.has(n["type"]):
				picked[n["type"]] = n
		for t in picked:
			var n = picked[t]
			var run = AdventureRun.new(d)
			run.start(id, "base:champ_kael", 5)
			run.state["node"] = n["id"]
			run.state["status"] = "combat"
			var cfg = run.encounter_config()
			var g = Combat.new(d, 5 + total)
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
			total += 1
			if g.phase == "over":
				finished += 1
	check(total >= 25, "%d pack battles" % total)
	check(finished >= total - 1, "battles finish: %d of %d" % [finished, total])
	completed = true
