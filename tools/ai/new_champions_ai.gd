extends SceneTree
# Measures how well an AI plays the 2.1 champions (Expansion 1 regional champions, Drake Clans, Hollow Carnival,
# Neon Verge, The Worldspine, the new Astralab champions): each new champion's starting deck, piloted by the AI
# under test, plays a base champion's starting deck piloted by a fixed opponent AI (Play local rules: 20 Nexus,
# seats swap every other game). Compare the AI under test with a frozen copy of the old AI (a control run).
# godot --headless --path . -s tools/ai/new_champions_ai.gd -- [ai=<script>] [vs=<script>] [games=N] [level=normal]
#   [style=auto] [seed=N] [only=a,b] [shard=i/n] [-v]
#   ai=  the AI that pilots the new champions (default src/ai/ai_player.gd)
#   vs=  the AI that pilots the base decks (default src/ai/ai_player.gd)
#   games= games per new champion (default 6; the opponents rotate through the base roster)
#   shard=i/n runs every n-th champion from i (run several processes side by side)
#   field=new: the opponents are the other 2.1 champions instead of the base roster (both sides play new cards,
#   so ai= against vs= compares how two AIs pilot them; 50% means no difference)
const CardDB = preload("res://src/engine/card_db.gd")
const Combat = preload("res://src/engine/combat.gd")
# Champion files of the champions added in 2.1 (content/packs/*/champions/<name>.json).
const NEW_FILES = ["champions63_", "worlds_neon", "worlds_spine"]

static func new_champion_ids(db):
	var out = []
	var dir = DirAccess.open("res://content/packs")
	for pack in dir.get_directories():
		var cdir = DirAccess.open("res://content/packs/%s/champions" % pack)
		if cdir == null:
			continue
		for f in cdir.get_files():
			if not f.ends_with(".json") or not NEW_FILES.any(func(n): return f.begins_with(n)):
				continue
			var data = JSON.parse_string(FileAccess.get_file_as_string("res://content/packs/%s/champions/%s" % [pack, f]))
			for ch in data.get("champions", []):
				if db.champions.has(ch["id"]):
					out.append(ch["id"])
	out.sort()
	return out

# One game: the new deck (piloted by make_a) against the base deck (make_b). Returns {won, rounds, illegal, error}.
static func play(db, deck_a, deck_b, make_a, make_b, seed, a_seat):
	var g = Combat.new(db, seed)
	var decks = [deck_a, deck_b] if a_seat == 0 else [deck_b, deck_a]
	g.setup({"player": {"deck": decks[0], "nexus": 20}, "enemy": {"deck": decks[1], "nexus": 20}, "rules": Combat.RULES})
	var bots = [null, null]
	bots[a_seat] = make_a.call()
	bots[1 - a_seat] = make_b.call()
	var steps = 0
	var out = {"won": 0, "draw": 0, "rounds": 0, "illegal": 0, "error": ""}
	while g.phase != "over" and g.error == "" and steps < 3000:
		steps += 1
		var p = g.priority
		if g.phase == "mulligan":
			p = 0 if not g.players[0]["mulligan_done"] else 1
		var action = bots[p].choose(g, p)
		if not g.apply(action):
			out["illegal"] += 1
			out["error"] = "%s: %s" % [str(action), g.error]
			break
	out["rounds"] = g.round_num
	if g.phase != "over" or g.winner == 2:
		out["draw"] = 1
	elif g.winner == a_seat:
		out["won"] = 1
	return out

func _initialize():
	var args = OS.get_cmdline_user_args()
	var ai_a = load("res://src/ai/ai_player.gd")
	var ai_b = load("res://src/ai/ai_player.gd")
	var games = 6
	var level = "normal"
	var style = "auto"
	var first_seed = 500
	var only = []
	var shard = [0, 1]
	var field_new = args.has("field=new")
	for a in args:
		if a.begins_with("ai="):
			ai_a = load(a.substr(3))
		elif a.begins_with("vs="):
			ai_b = load(a.substr(3))
		elif a.begins_with("games="):
			games = int(a.substr(6))
		elif a.begins_with("level="):
			level = a.substr(6)
		elif a.begins_with("style="):
			style = a.substr(6)
		elif a.begins_with("seed="):
			first_seed = int(a.substr(5))
		elif a.begins_with("only="):
			only = Array(a.substr(5).split(","))
		elif a.begins_with("shard="):
			var parts = a.substr(6).split("/")
			shard = [int(parts[0]), int(parts[1])]
	var db = CardDB.new()
	db.load_pack("res://content/base")
	for problem in load("res://src/packs/pack_manager.gd").new("user://sim_no_user_packs", "res://content/packs").load_into(db):
		print("pack problem: ", problem)
	var tested = new_champion_ids(db)
	if not only.is_empty():
		tested = tested.filter(func(id): return only.has(id) or only.has(id.get_slice(":", 1)))
	var field = db.champions.keys().filter(func(id): return id.begins_with("base:"))
	field.sort()
	if field_new:
		field = new_champion_ids(db)
	var total = {"won": 0, "games": 0, "draws": 0, "illegal": 0, "rounds": 0}
	var t0 = Time.get_ticks_msec()
	for n in range(tested.size()):
		if n % shard[1] != shard[0]:
			continue
		var champ = tested[n]
		var won = 0
		var draws = 0
		for i in range(games):
			var other = field[(n * 5 + i * 7 + 1) % field.size()]
			if other == champ:
				other = field[(n * 5 + i * 7 + 2) % field.size()]
			var r = play(db, db.champions[champ]["starter_deck"], db.champions[other]["starter_deck"],
				func(): return ai_a.new(style, level), func(): return ai_b.new(style, level), first_seed + n * 31 + i, i % 2)
			won += r["won"]
			draws += r["draw"]
			total["rounds"] += r["rounds"]
			total["illegal"] += r["illegal"]
			if r["illegal"] > 0:
				print("  ILLEGAL %s vs %s seed %d: %s" % [champ, other, first_seed + n * 31 + i, r["error"]])
		total["won"] += won
		total["games"] += games
		total["draws"] += draws
		print("%s %d/%d%s" % [champ, won, games, (" draws %d" % draws) if draws > 0 else ""])
	print("TOTAL new champions won %d of %d (%.1f%%), draws %d, illegal %d, avg rounds %.1f, %d s" % [total["won"], total["games"],
		100.0 * total["won"] / max(1, total["games"]), total["draws"], total["illegal"], float(total["rounds"]) / max(1, total["games"]),
		(Time.get_ticks_msec() - t0) / 1000])
	quit()
