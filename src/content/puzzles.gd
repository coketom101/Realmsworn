extends RefCounted
# Champion puzzles (2026-12-10, Thomas: "win this turn" boards for each champion).
# A puzzle is a set board: your champion and some of its own cards on the board and in hand, a fixed number of mana
# gems, and an enemy with blockers and a Nexus that falls to exactly the best line the generator found. You win by
# bringing the enemy Nexus to 0 before this round ends (Combat config "round_limit" 1: Round End with no winner is
# a loss). The enemy has no cards it can play: it only blocks, picked by the normal AI, which is deterministic, so
# the same moves always meet the same blocks.
#
# Puzzles live in assets/puzzles/puzzles.json, written by tools/puzzle_gen.gd (random play-outs over candidate boards
# built from each champion's starting deck; see its header). Each entry stores the winning line ("solution", engine
# actions) and the same line in words ("steps"); tests/suites/puzzles.gd replays every solution against the real
# engine and AI, so a rules or AI change that breaks a puzzle fails the tests (re-run the generator for it).
# Each puzzle stores the rules version it was made under ("rules"), so a later rules change does not alter it.
#
# Progress: profile["puzzles"][id] = {"solved": bool, "tries": int, "hints": int}.
const Combat = preload("res://src/engine/combat.gd")
const AIPlayer = preload("res://src/ai/ai_player.gd")

const PATH = "res://assets/puzzles/puzzles.json"
const ENEMY_STYLE = "defensive"
const ENEMY_LEVEL = "normal"
const DIFFICULTY_NAMES = {1: "Easy", 2: "Tricky", 3: "Hard"}
const STEP_GUARD = 200

static var _cache = null

static func all() -> Array:
	if _cache == null:
		_cache = []
		if FileAccess.file_exists(PATH):
			var data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
			if typeof(data) == TYPE_DICTIONARY and typeof(data.get("puzzles")) == TYPE_ARRAY:
				_cache = _ints(data["puzzles"])
	return _cache

# JSON numbers load as floats: whole ones become ints again (hand indices, uids, gems).
static func _ints(v):
	if typeof(v) == TYPE_FLOAT and v == floor(v):
		return int(v)
	if typeof(v) == TYPE_ARRAY:
		return v.map(func(x): return _ints(x))
	if typeof(v) == TYPE_DICTIONARY:
		var out = {}
		for k in v:
			out[k] = _ints(v[k])
		return out
	return v

# Tests and the generator swap the list (null reloads the file).
static func use_list(list):
	_cache = list

# Every card the puzzle names (both boards, both hands and decks): a puzzle whose pack is turned off is hidden.
static func cards_of(pz) -> Array:
	var out = []
	for side in ["player", "enemy"]:
		var s = pz.get(side, {})
		for key in ["board", "hand", "cards"]:
			for id in s.get(key, []):
				if not out.has(id):
					out.append(id)
	return out

static func playable(db, pz) -> bool:
	if not db.champions.has(pz.get("champion", "")):
		return false
	for id in cards_of(pz):
		if not db.materialize(id):
			return false
	return true

# The puzzles this content can play, in champion name order.
static func available(db) -> Array:
	var out = all().filter(func(pz): return playable(db, pz))
	out.sort_custom(func(a, b): return _champ_name(db, a) < _champ_name(db, b))
	return out

static func _champ_name(db, pz) -> String:
	var c = db.champions.get(pz.get("champion", ""), {})
	return str(c.get("name", pz.get("champion", "")))

static func find(id) -> Variant:
	for pz in all():
		if pz.get("id", "") == id:
			return pz
	return null

static func for_champion(champ) -> Variant:
	for pz in all():
		if pz.get("champion", "") == champ:
			return pz
	return null

# The battle config (an encounter-shaped dictionary for main.start_config and Combat.setup).
static func config(pz) -> Dictionary:
	var player = pz["player"].duplicate(true)
	var enemy = pz["enemy"].duplicate(true)
	for s in [player, enemy]:
		s["no_shuffle"] = true
		s["hand_exact"] = true
		s["draw_safe"] = true
		if not s.has("cards"):
			s["cards"] = []
	enemy["personality"] = ENEMY_STYLE
	enemy["ai_level"] = ENEMY_LEVEL
	return {"name": pz.get("name", "Puzzle"), "puzzle": pz.get("id", ""), "rules": int(pz.get("rules", Combat.RULES)),
		"round_limit": 1, "first": 0, "auto_keep": true, "power_fantasy": "", "enemy_strength": 1.0,
		"player": player, "enemy": enemy}

# A fresh battle at the puzzle's start (mulligans kept, Round 1 begun).
static func start(db, pz, nexus_override = -1):
	var cfg = config(pz)
	if nexus_override > 0:
		cfg["enemy"]["nexus"] = nexus_override
	var g = Combat.new(db, int(pz.get("seed", 1)))
	g.setup(cfg)
	for side in range(2):
		g.apply({"type": "mulligan", "player": side, "indices": []})
	return g

static func enemy_ai():
	return AIPlayer.new(ENEMY_STYLE, ENEMY_LEVEL)

# Lets the enemy act until it is your move or the battle is over. Returns false if the AI made an illegal move.
static func enemy_moves(g, ai) -> bool:
	var guard = 0
	while g.phase != "over" and guard < STEP_GUARD:
		guard += 1
		if not g.choices.is_empty():
			if g.choices[0]["player"] != 1:
				return true
		elif g.priority != 1:
			return true
		if not g.apply(ai.choose(g, 1)):
			return false
	return true

# Plays a list of your moves from the puzzle's start, the enemy answering in between. Returns the battle.
static func replay(db, pz, actions = null, nexus_override = -1):
	var g = start(db, pz, nexus_override)
	var ai = enemy_ai()
	enemy_moves(g, ai)
	for a in (pz.get("solution", []) if actions == null else actions):
		if g.phase == "over":
			break
		if not g.apply(a):
			g.error = "puzzle move refused: " + str(a)
			return g
		enemy_moves(g, ai)
	return g

static func solved(g) -> bool:
	return g != null and g.phase == "over" and g.winner == 0

# ---------- words ----------
static func target_text(g, t) -> String:
	if typeof(t) == TYPE_STRING:
		return t.replace("_", " ")   # a named pick (a position or an option), not a unit
	if Combat.is_nexus_pick(t):
		return "the enemy Nexus" if Combat.nexus_target(t) == 1 else "your Nexus"
	var u = g.find_unit(t)
	if u == null:
		u = g.find_landmark(t)
	if u == null:
		return "?"
	var whose = "your" if u.get("owner", 0) == 0 else "the enemy's"
	return "%s %s" % [whose, g.card(u["card"])["name"]]

# One of your moves in words, read on the battle state just before it is made.
static func step_text(g, a) -> String:
	match a.get("type", ""):
		"play":
			if int(a.get("index", -1)) < 0 or int(a.get("index", -1)) >= g.players[0]["hand"].size():
				return "?"
			var id = g.players[0]["hand"][a["index"]]
			var t = "Play " + str(g.card(id)["name"])
			var picks = a.get("targets", [])
			if picks.is_empty() and a.get("target", -1) != -1:
				picks = [a["target"]]
			if not picks.is_empty():
				var names = []
				for x in picks:
					names.append(target_text(g, x))
				t += " on " + " and ".join(PackedStringArray(names))
			return t
		"attack":
			var names = []
			for e in a.get("attackers", []):
				var u = g.find_unit(e["attacker"])
				var n = str(g.card(u["card"])["name"]) if u != null else "?"
				if int(e.get("challenge", -1)) != -1:
					n += " (challenging %s)" % target_text(g, e["challenge"])
				names.append(n)
			return "Attack with " + ", ".join(PackedStringArray(names))
		"choose":
			var opts = g.choices[0]["options"] if not g.choices.is_empty() else []
			var opt = opts[a["index"]] if int(a.get("index", -1)) >= 0 and int(a.get("index", -1)) < opts.size() else ""
			var name = str(opt)
			if typeof(opt) == TYPE_STRING and g.db.materialize(opt):
				name = str(g.card(opt)["name"])
			if not g.choices.is_empty() and g.choices[0].get("kind", "") == "mode":
				name = name.get_slice(":", 0)
			return "Choose " + name
		"move":
			return "Use your champion's Signature Move"
		"throne":
			return "Sit on your other throne"
		"pass":
			return "Pass to let it resolve" if not g.stack.is_empty() or g.phase == "combat_response" else "Pass"
	return str(a)

# ---------- progress ----------
static func record(profile) -> Dictionary:
	if typeof(profile.get("puzzles")) != TYPE_DICTIONARY:
		profile["puzzles"] = {}
	return profile["puzzles"]

static func entry(profile, id) -> Dictionary:
	var r = record(profile)
	if typeof(r.get(id)) != TYPE_DICTIONARY:
		r[id] = {"solved": false, "tries": 0, "hints": 0}
	return r[id]

static func is_solved(profile, id) -> bool:
	return typeof(profile.get("puzzles")) == TYPE_DICTIONARY and typeof(profile["puzzles"].get(id)) == TYPE_DICTIONARY \
		and bool(profile["puzzles"][id].get("solved", false))

static func note_try(profile, id, won):
	var e = entry(profile, id)
	e["tries"] = int(e.get("tries", 0)) + 1
	if won:
		e["solved"] = true

static func note_hint(profile, id) -> int:
	var e = entry(profile, id)
	e["hints"] = int(e.get("hints", 0)) + 1
	return e["hints"]

static func solved_count(profile, list) -> int:
	return list.filter(func(pz): return is_solved(profile, pz.get("id", ""))).size()
