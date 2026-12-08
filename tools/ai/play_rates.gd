extends SceneTree
# Finds the cards an AI holds instead of playing: each champion's starting deck (piloted by the AI under test)
# plays base champions' starting decks (Play local rules, seats swap). For every card of the tested decks it counts
# the games where the card was in hand and the times it was played. A card seen in many games but seldom played is
# an AI blind spot (or a card that waits for a board it rarely gets); the list is sorted by play rate.
# godot --headless --path . -s tools/ai/play_rates.gd -- [champs=late|new|all|a,b] [games=N] [ai=<script>]
#   [level=normal] [seed=N] [shard=i/n] [min=N] [csv=<file>]
#   champs=late (default): the champions added after 2.1 (Hellbreak, Thyra, Odran, Hinako, Celandine, Ottoline, Annis)
#   min= only list cards seen in at least N games (default 6)
const CardDB = preload("res://src/engine/card_db.gd")
const Combat = preload("res://src/engine/combat.gd")
const Versus = preload("res://tools/ai/new_champions_ai.gd")
const LATE_FILES = ["champions63_hellbreak", "champions63_b8", "champions63_annis", "champions63_celandine",
	"champions63_odran", "champions63_ottoline", "champions63_hinako"]

static func champion_ids_in(db, prefixes):
	var out = []
	var dir = DirAccess.open("res://content/packs")
	for pack in dir.get_directories():
		var cdir = DirAccess.open("res://content/packs/%s/champions" % pack)
		if cdir == null:
			continue
		for f in cdir.get_files():
			if not f.ends_with(".json") or not prefixes.any(func(n): return f.begins_with(n)):
				continue
			var data = JSON.parse_string(FileAccess.get_file_as_string("res://content/packs/%s/champions/%s" % [pack, f]))
			for ch in data.get("champions", []):
				if db.champions.has(ch["id"]):
					out.append(ch["id"])
	out.sort()
	return out

func _initialize():
	var args = OS.get_cmdline_user_args()
	var ai = load("res://src/ai/ai_player.gd")
	var games = 8
	var level = "normal"
	var first_seed = 900
	var shard = [0, 1]
	var champs = "late"
	var min_seen = 6
	var csv = ""
	for a in args:
		if a.begins_with("ai="):
			ai = load(a.substr(3))
		elif a.begins_with("games="):
			games = int(a.substr(6))
		elif a.begins_with("level="):
			level = a.substr(6)
		elif a.begins_with("seed="):
			first_seed = int(a.substr(5))
		elif a.begins_with("champs="):
			champs = a.substr(7)
		elif a.begins_with("min="):
			min_seen = int(a.substr(4))
		elif a.begins_with("csv="):
			csv = a.substr(4)
		elif a.begins_with("shard="):
			var parts = a.substr(6).split("/")
			shard = [int(parts[0]), int(parts[1])]
	var db = CardDB.new()
	db.load_pack("res://content/base")
	for problem in load("res://src/packs/pack_manager.gd").new("user://sim_no_user_packs", "res://content/packs").load_into(db):
		print("pack problem: ", problem)
	var tested = []
	match champs:
		"late":
			tested = champion_ids_in(db, LATE_FILES)
		"new":
			tested = Versus.new_champion_ids(db)
		"all":
			tested = db.champions.keys()
			tested.sort()
		_:
			for id in champs.split(","):
				for k in db.champions.keys():
					if k == id or k.get_slice(":", 1) == id or k.get_slice(":", 1) == "champ_" + id:
						tested.append(k)
	var field = db.champions.keys().filter(func(id): return id.begins_with("base:"))
	field.sort()
	var seen = {}     # card -> games it was in hand
	var played = {}   # card -> times played
	var owner = {}    # card -> champion
	var won = 0
	var total = 0
	var t0 = Time.get_ticks_msec()
	for n in range(tested.size()):
		if n % shard[1] != shard[0]:
			continue
		var champ = tested[n]
		var cw = 0
		for i in range(games):
			var other = field[(n * 5 + i * 7 + 1) % field.size()]
			var seat = i % 2
			var g = Combat.new(db, first_seed + n * 31 + i)
			var decks = [db.champions[champ]["starter_deck"], db.champions[other]["starter_deck"]]
			if seat == 1:
				decks.reverse()
			g.setup({"player": {"deck": decks[0], "nexus": 20}, "enemy": {"deck": decks[1], "nexus": 20}, "rules": Combat.RULES})
			var bots = [ai.new("auto", level), ai.new("auto", level)]
			var in_hand = {}
			var steps = 0
			while g.phase != "over" and g.error == "" and steps < 3000:
				steps += 1
				var p = g.priority
				if g.phase == "mulligan":
					p = 0 if not g.players[0]["mulligan_done"] else 1
				if g.phase == "main":
					for cid in g.players[seat]["hand"]:
						in_hand[g.db.base_of(g.db.strip_mods(cid))] = true
				if not g.apply(bots[p].choose(g, p)):
					print("  ILLEGAL %s: %s" % [champ, g.error])
					break
			for cid in in_hand:
				seen[cid] = int(seen.get(cid, 0)) + 1
				owner[cid] = champ
			for cid in g.players[seat].get("plays", {}):
				played[cid] = int(played.get(cid, 0)) + int(g.players[seat]["plays"][cid])
				owner[cid] = champ
			if g.phase == "over" and g.winner == seat:
				cw += 1
		won += cw
		total += games
		print("%s won %d/%d" % [champ, cw, games])
	var rows = []
	for cid in seen:
		if int(seen[cid]) < min_seen:
			continue
		var rate = float(played.get(cid, 0)) / float(seen[cid])
		rows.append([rate, cid])
	rows.sort()
	var lines = ["card,champion,games_in_hand,plays,plays_per_game,cost,type"]
	print("--- cards by plays per game in hand (lowest first) ---")
	for r in rows:
		var cid = r[1]
		var info = db.cards.get(cid, {})
		print("%5.2f  %-42s %3d games  %s %s  %s" % [r[0], cid, seen[cid], info.get("cost", "?"), info.get("type", "?"),
			str(info.get("text", "")).left(90)])
		lines.append("%s,%s,%d,%d,%.3f,%s,%s" % [cid, owner.get(cid, ""), seen[cid], played.get(cid, 0), r[0], info.get("cost", ""), info.get("type", "")])
	if csv != "":
		var f = FileAccess.open(csv, FileAccess.WRITE)
		f.store_string("\n".join(lines) + "\n")
	print("TOTAL won %d of %d (%.1f%%), %d s" % [won, total, 100.0 * won / max(1, total), (Time.get_ticks_msec() - t0) / 1000])
	quit()
