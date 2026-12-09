extends SceneTree
# Rules check (2.6 playtest, Thomas: two of the same champion on the board): bot games with each champion's starting
# deck, checking after every move that no side holds two units of the same champion (any form; masks and
# reflections aside). Prints the first move that broke it per champion and "champion dupes: N champions".
#   godot --headless --path . -s tools/champion_dupes.gd -- [games=N] [only=a,b] [shard=i/n]
const CardDB = preload("res://src/engine/card_db.gd")
const Combat = preload("res://src/engine/combat.gd")
const AIPlayer = preload("res://src/ai/ai_player.gd")

func _dupe(g, db, p) -> String:
	var seen = {}
	for u in g.players[p]["board"]:
		if not g.is_champion(u) or u.has("mask_of") or u.has("reflector"):
			continue
		var r = db.champion_root(u["card"])
		if seen.has(r):
			return "%s + %s" % [seen[r], u["card"]]
		seen[r] = u["card"]
	return ""

func _initialize():
	var games = 4
	var only = []
	var shard = [0, 1]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("games="):
			games = int(a.substr(6))
		elif a.begins_with("only="):
			only = Array(a.substr(5).split(","))
		elif a.begins_with("shard="):
			shard = [int(a.substr(6).get_slice("/", 0)) - 1, int(a.substr(6).get_slice("/", 1))]
	var db = CardDB.new()
	db.load_pack("res://content/base")
	load("res://src/packs/pack_manager.gd").new("user://sim_no_user_packs", "res://content/packs").load_into(db)
	var ids = db.champions.keys()
	ids.sort()
	if not only.is_empty():
		ids = ids.filter(func(id): return only.has(id) or only.has(id.get_slice(":", 1)))
	var bad = 0
	var foe = db.champions["base:champ_veyra"]["starter_deck"] if db.champions.has("base:champ_veyra") else db.champions[ids[0]]["starter_deck"]
	for n in range(ids.size()):
		if n % shard[1] != shard[0]:
			continue
		var champ = ids[n]
		var found = ""
		for gi in range(games):
			if found != "":
				break
			var g = Combat.new(db, 1000 + gi)
			g.setup({"rules": Combat.RULES, "player": {"deck": db.champions[champ]["starter_deck"], "nexus": 40},
				"enemy": {"deck": foe, "nexus": 40}})
			var bots = [AIPlayer.new("midrange", "normal"), AIPlayer.new("midrange", "normal")]
			var steps = 0
			while g.phase != "over" and g.error == "" and steps < 3000:
				steps += 1
				var p = g.priority
				if g.phase == "mulligan":
					p = 0 if not g.players[0]["mulligan_done"] else 1
				var action = bots[p].choose(g, p)
				var log_at = g.log_lines.size()
				if not g.apply(action):
					break
				for side in range(2):
					var d = _dupe(g, db, side)
					if d != "":
						found = "P%d %s after %s; log: %s" % [side, d, JSON.stringify(action), " | ".join(PackedStringArray(g.log_lines.slice(log_at).map(func(x): return str(x))))]
						break
				if found != "":
					break
		if found != "":
			bad += 1
			print("DUPE %s: %s" % [champ, found.left(900)])
	print("champion dupes: %d champions" % bad)
	quit()
