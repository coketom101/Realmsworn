extends SceneTree
# What the reward helper (src/adventure/reward_reasons.gd) says about real offers: every champion of the base game and
# the bundled packs starts a run, is offered cards, powers, relics, items and support champions a few times and takes
# one, and the report counts how often each kind of line comes up.
# godot --headless --path . -s tools/reward_reasons_report.gd -- [only=<part of a champion id>] [rounds=N] [show=N] [shard=i/n] [say=<words>]
#   rounds: how many times each kind is offered to each champion (default 4)
#   say: print every offer whose line holds these words, with the rules text of what was offered
#   show: print about N of the lines, spread over the whole roster (default 60)
const CardDB = preload("res://src/engine/card_db.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const Reasons = preload("res://src/adventure/reward_reasons.gd")
const KINDS = ["card", "power", "relic", "item", "champion"]

func _initialize():
	var opts = {"only": "", "rounds": "4", "show": "60", "shard": "1/1", "say": ""}
	for a in OS.get_cmdline_user_args():
		if a.contains("="):
			opts[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var db = CardDB.new()
	db.load_pack("res://content/base")
	preload("res://src/packs/pack_manager.gd").new("user://reasons_packs", "res://content/packs").load_into(db)
	var champs = db.champions.keys().filter(func(c): return opts["only"] == "" or str(c).contains(opts["only"]))
	champs.sort()
	var shard = opts["shard"].split("/")
	champs = range(int(shard[0]) - 1, champs.size(), int(shard[1])).map(func(i): return champs[i])
	var tones = {}
	var shapes = {}
	var lines = []
	var longest = ""
	var asked = 0
	var took = 0
	for i in range(champs.size()):
		var run = AdventureRun.new(db)
		run.start("base:adv_ember_road" if db.adventures.has("base:adv_ember_road") else db.adventures.keys()[0], champs[i], 1000 + i)
		for n in range(int(opts["rounds"])):
			for kind in KINDS:
				var options = run._roll_choices(kind, 3, "")
				for o in options:
					var t0 = Time.get_ticks_usec()
					var r = Reasons.of(run, kind, o, {"bonds": true, "copies": 2})
					took += Time.get_ticks_usec() - t0
					asked += 1
					if r.is_empty():
						continue
					var at = kind + " " + r["tone"]
					tones[at] = int(tones.get(at, 0)) + 1
					var shape = "%s | %s" % [r["tone"], _shape(r["text"])]
					shapes[shape] = int(shapes.get(shape, 0)) + 1
					if r["text"].length() > longest.length():
						longest = r["text"]
					lines.append("%-22s %-8s %-34s %-5s %s   (%d more)" % [str(champs[i]).get_slice(":", 1).left(22), kind, _name(db, o), r["tone"], r["text"], r["more"].size() - 1])
					if opts["say"] != "" and r["text"].contains(opts["say"]):
						print("%s\n      %s" % [lines[-1], _words(db, o)])
				if kind == "card" and not options.is_empty():
					run._add_card(options[0])
				elif kind == "power" and not options.is_empty():
					run.state["powers"].append(options[0])
	var step = max(1, int(lines.size() / max(1.0, float(opts["show"]))))
	for i in range(0, lines.size(), step):
		print(lines[i])
	print("\nTONES")
	var keys = tones.keys()
	keys.sort()
	for k in keys:
		print("  %-16s %d" % [k, tones[k]])
	print("\nLINES")
	keys = shapes.keys()
	keys.sort_custom(func(a, b): return shapes[a] > shapes[b])
	for k in keys.slice(0, 40):
		print("  %6d  %s" % [shapes[k], k])
	print("\nlongest (%d): %s\n%d offers, %.2f ms each" % [longest.length(), longest, asked, took / 1000.0 / max(1, asked)])
	quit()

func _name(db, o) -> String:
	if typeof(o) == TYPE_DICTIONARY:
		return "%s on %s" % [db.items[o["item"]]["name"], db.cards[db.base_of(o["card"])]["name"]]
	if db.champions.has(o):
		return db.champions[o]["name"]
	return db.cards[db.base_of(o)]["name"] if db.cards.has(db.base_of(o)) else str(db.ability_source(o).get("name", o))

func _words(db, o) -> String:
	if typeof(o) == TYPE_DICTIONARY:
		return db.items[o["item"]]["text"]
	return str(db.cards[db.base_of(o)].get("text", "")) if db.cards.has(db.base_of(o)) else ("" if db.champions.has(o) else str(db.ability_source(o).get("text", "")))

# A line without its names and numbers, to count how often each form is used.
static func _shape(text: String) -> String:
	for part in [" rewards ", "Builds on ", "Rewards your ", "Needs ", "Fits your plan", "Shares your plan", "Turns on ", "Brings its own ", "Brings ", "Made for ", "Helps ", "Another copy", "Rewards ", "Goes on ", "Suits ", "Only for ", "Plays another way", "Costs "]:
		if text.contains(part):
			return part.strip_edges()
	return text
