extends SceneTree
# Plays runs in the lairs of the bosses you can play as (src/adventure/lair_run.gd), the AI on both sides.
# godot --headless --path . -s tools/lair_sim.gd -- [runs=4] [boss=<id>,...] [set=1,2,3] [stars=1,6] [rank=1] [shard=i/n]
#   [feast=<health percent below which it feasts, default 45>] [noschemes] [tune=<key>:<json>] [log] [out=<file.csv>]
# Prints a line per boss and set: runs won, heroes beaten on average, where runs ended, rounds a battle.
const CardDB = preload("res://src/engine/card_db.gd")
const PackManager = preload("res://src/packs/pack_manager.gd")
const Combat = preload("res://src/engine/combat.gd")
const AIPlayer = preload("res://src/ai/ai_player.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const LairRun = AdventureRun.LairRun
const Lairs = LairRun.Lairs
const MAX_STEPS = 3000

var opts = {"runs": "4", "boss": "", "set": "1,2,3", "stars": "1,6", "rank": "1", "shard": "0/1", "feast": "45", "out": ""}
var flags = {}

func _initialize():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("tune="):
			var t = a.substr(5)
			LairRun.TUNE[t.get_slice(":", 0)] = Lairs._ints(JSON.parse_string(t.substr(t.find(":") + 1)))
		elif a.contains("="):
			opts[a.get_slice("=", 0)] = a.get_slice("=", 1)
		else:
			flags[a] = true
	var db = CardDB.new()
	db.load_pack("res://content/base")
	for p in PackManager.new("user://sim_no_user_packs", "res://content/packs").load_into(db):
		print("pack problem: ", p)
	var jobs = []
	for b in Lairs.all():
		if opts["boss"] == "" or b["id"] in opts["boss"].split(","):
			for set in opts["set"].split(","):
				for stars in opts["stars"].split(","):
					for rank in opts["rank"].split(","):
						jobs.append([b["id"], int(set), int(stars), int(rank)])
	var part = int(opts["shard"].get_slice("/", 0))
	var parts = int(opts["shard"].get_slice("/", 1))
	var rows = ["boss,set,stars,rank,seed,beaten,won,rounds,nexus"]
	var total = {}
	for j in range(jobs.size()):
		if j % parts != part:
			continue
		var job = jobs[j]
		var won = 0
		var beaten = 0
		var rounds = 0
		var fights = 0
		var ends = [0, 0, 0, 0, 0, 0, 0]
		for seed in range(1, int(opts["runs"]) + 1):
			var r = play(db, job[0], job[1], job[2], job[3], seed)
			won += 1 if r["won"] else 0
			beaten += r["beaten"]
			ends[r["beaten"]] += 1
			rounds += r["rounds"]
			fights += r["fights"]
			rows.append("%s,%d,%d,%d,%d,%d,%d,%d,%s" % [job[0], job[1], job[2], job[3], seed, r["beaten"], 1 if r["won"] else 0, r["rounds"], " ".join(r["nexus"])])
		var n = float(opts["runs"])
		print("%-18s set %d stars %d siege %d: won %3d%%  beaten %.2f  ends %s  rounds %.1f" % [job[0], job[1], job[2], job[3], round(100.0 * won / n), beaten / n, ends, float(rounds) / max(1, fights)])
		var key = "stars %d siege %d" % [job[2], job[3]]
		var t = total.get(key, [0, 0, 0])
		total[key] = [t[0] + won, t[1] + beaten, t[2] + int(n)]
	for key in total:
		print("ALL %s: won %.1f%%, beaten %.2f of 6 over %d runs" % [key, 100.0 * total[key][0] / total[key][2], float(total[key][1]) / total[key][2], total[key][2]])
	if opts["out"] != "":
		FileAccess.open(opts["out"], FileAccess.WRITE).store_string("\n".join(rows) + "\n")
	quit()

func play(db, boss: String, set: int, stars: int, rank: int, seed: int) -> Dictionary:
	var run = AdventureRun.new(db)
	LairRun.begin(run, boss, set, stars, rank, seed * 7919 + 13)
	var out = {"won": false, "beaten": 0, "rounds": 0, "fights": 0, "nexus": []}
	while run.state["status"] == "map":
		var lair = run.state["lair"]
		match lair["step"]:
			"spoils":
				LairRun.spoils(run, "feast" if 100 * run.state["nexus"] < int(opts["feast"]) * run.state["max_nexus"] else "corrupt")
			"upgrade":
				LairRun.take(run, lair["options"][seed % lair["options"].size()])
			_:
				LairRun.face(run)
				var cfg = run.encounter_config()
				if flags.has("noschemes"):
					cfg["player"].erase("plans")
				var c = Combat.new(db, run.state["combat"]["seed"])
				c.setup(cfg)
				var bots = [AIPlayer.new(LairRun._style({"playstyle": {"brute": "midrange", "army": "aggro", "tricks": "control"}[LairRun.boss_of(run.state)["sets"][set - 1]["plan"]]}), "normal"),
					AIPlayer.new(cfg["enemy"]["personality"], cfg["enemy"]["ai_level"])]
				var steps = 0
				while c.phase != "over" and c.error == "" and steps < MAX_STEPS:
					steps += 1
					var p = c.priority
					if not c.choices.is_empty():
						p = int(c.choices[0].get("player", p))
					elif c.phase == "mulligan":
						p = 0 if not c.players[0]["mulligan_done"] else 1
					var a = bots[p].choose(c, p)
					if not c.apply(a):
						printerr("ILLEGAL %s fight %d: %s (%s)" % [boss, lair["beaten"], a, c.error])
						break
				if steps >= MAX_STEPS or c.error != "":
					printerr("STUCK %s vs %s, round %d: %s" % [boss, lair["hero"]["name"], c.round_num, c.error])
				run.state["combat"]["how"] = LairRun.how(c, str(lair["hero"]["reason"]))
				run.state["combat"]["rounds"] = c.round_num
				out["rounds"] += c.round_num
				out["fights"] += 1
				if flags.has("log"):
					print("  %d %s (%d stars, %s) Nexus %d -> %d, round %d, winner %d, %s; schemes %s" % [lair["beaten"], lair["hero"]["name"], lair["hero"]["stars"], lair["hero"]["reason"],
						run.state["nexus"], c.base_nexus(0), c.round_num, c.winner, run.state["combat"]["how"], c.players[0].get("plans", {}).get("ends", []).map(func(e): return e[2])])
				run.finish_combat(c.winner if c.phase == "over" else 1, c.base_nexus(0), c.players[0]["persist"])
				out["nexus"].append(str(run.state["nexus"]))
	out["won"] = run.state["status"] == "won"
	out["beaten"] = run.state["lair"]["beaten"]
	return out
