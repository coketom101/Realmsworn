extends SceneTree
# Champion puzzle generator (src/content/puzzles.gd): one "win this round" puzzle per champion, written to
# assets/puzzles/puzzles.json.
#
# For each champion it builds candidate boards from the champion's own cards (the champion on the board or in hand,
# units and spells from its starting deck, a few mana gems, spell mana) against an enemy with blockers from the base
# card pool and no playable cards. Each candidate gets random play-outs (your moves at random, the enemy's blocks by
# the puzzle AI) with the enemy Nexus at 99; the most damage any line dealt becomes the enemy's Nexus. That line is
# then replayed at that Nexus (the AI blocks differently when it faces lethal) and kept only if it still wins, and
# the candidate is refused when passing, or attacking with everything and playing nothing, also wins. Of the
# candidates left the generator keeps the one whose line uses the most of the champion's kit and that the fewest
# random lines found (difficulty 1-3 from that share).
#
#   godot --headless --path . -s tools/puzzle_gen.gd -- [only=a,b] [shard=i/n] [out=<file>] [tries=N] [runs=N]
#   godot --headless --path . -s tools/puzzle_gen.gd -- merge=<file>,<file>...   (writes assets/puzzles/puzzles.json)
#   godot --headless --path . -s tools/puzzle_gen.gd -- words   (re-writes every puzzle's steps from its moves, after
#                                                                  card renames; prints the puzzles that no longer win)
# A run without out= writes assets/puzzles/puzzles.json itself, keeping the puzzles of champions it did not make.
# The generator is deterministic: the same content makes the same puzzles.
const CardDB = preload("res://src/engine/card_db.gd")
const Combat = preload("res://src/engine/combat.gd")
const Puzzles = preload("res://src/content/puzzles.gd")

const SEARCH_NEXUS = 99
const MIN_DAMAGE = 4
const MAX_DAMAGE = 40
const MAX_STEPS = 40
const PLAYER_NEXUS = 10
const ENEMY_DECK_SIZE = 6
const TITLES = ["One Clean Swing", "The Last Push", "Through the Wall", "Breaking Point", "All In", "Turn the Tide",
	"No Tomorrow", "Final Stand", "Every Last Card", "Now or Never", "The Long Reach", "Open the Gate", "Last Light",
	"Before the Bell", "A Single Round", "Into the Breach", "Crack the Shield", "The Perfect Line", "Out of Time",
	"Strike as One", "The Hidden Path", "Nothing Held Back", "Sudden Ending", "Break the Line"]

var db
var rng = RandomNumberGenerator.new()
var runs = 100
var tries = 10
var enemy_pool = []
var enemy_deck_card = ""

func _initialize():
	var only = []
	var shard = [0, 1]
	var out = ""
	var merge = []
	var words = false
	for a in OS.get_cmdline_user_args():
		if a == "words":
			words = true
		if a.begins_with("only="):
			only = Array(a.substr(5).split(","))
		elif a.begins_with("shard="):
			shard = [int(a.substr(6).get_slice("/", 0)) - 1, int(a.substr(6).get_slice("/", 1))]
		elif a.begins_with("out="):
			out = a.substr(4)
		elif a.begins_with("runs="):
			runs = int(a.substr(5))
		elif a.begins_with("tries="):
			tries = int(a.substr(6))
		elif a.begins_with("merge="):
			merge = Array(a.substr(6).split(","))
	if not merge.is_empty():
		var found = []
		for f in merge:
			var data = JSON.parse_string(FileAccess.get_file_as_string(f))
			if typeof(data) == TYPE_DICTIONARY:
				found.append_array(data.get("puzzles", []))
		_write(found, true)
		quit()
		return
	db = CardDB.new()
	db.load_pack("res://content/base")
	load("res://src/packs/pack_manager.gd").new("user://sim_no_user_packs", "res://content/packs").load_into(db)
	_build_enemy_pool()
	if words:
		var list = Puzzles.all().duplicate(true)
		for pz in list:
			var g = Puzzles.start(db, pz)
			var ai = Puzzles.enemy_ai()
			Puzzles.enemy_moves(g, ai)
			var text = []
			for a in pz["solution"]:
				text.append(Puzzles.step_text(g, a) if g.phase != "over" else "")
				if not g.apply(a):
					break
				Puzzles.enemy_moves(g, ai)
			if not Puzzles.solved(g):
				print("NO LONGER WINS ", pz["id"])
			pz["steps"] = text
		_write(list, true)
		quit()
		return
	var ids = db.champions.keys()
	ids.sort()
	if not only.is_empty():
		ids = ids.filter(func(id): return only.has(id) or only.has(id.get_slice(":", 1)))
	var made = []
	var missed = []
	for n in range(ids.size()):
		if n % shard[1] != shard[0]:
			continue
		var t0 = Time.get_ticks_msec()
		var pz = make_puzzle(ids[n])
		if pz == null:
			missed.append(ids[n])
			print("NO PUZZLE ", ids[n])
		else:
			made.append(pz)
			print("%s  dmg %d  diff %d  plays %d  %d ms" % [ids[n], pz["enemy"]["nexus"], pz["difficulty"], pz["steps"].size(), Time.get_ticks_msec() - t0])
	print("made %d, missed %d %s" % [made.size(), missed.size(), str(missed)])
	if out != "":
		var f = FileAccess.open(out, FileAccess.WRITE)
		f.store_string(JSON.stringify({"puzzles": made}, " ", false))
		f.close()
	else:
		_write(made, false)
	quit()

# Writes assets/puzzles/puzzles.json; without `replace` the champions not made this run keep their old puzzle.
func _write(made, replace):
	var keep = []
	if not replace:
		var old = Puzzles.all()
		var mine = made.map(func(p): return p["champion"])
		keep = old.filter(func(p): return not mine.has(p.get("champion", "")))
	var list = keep + made
	list.sort_custom(func(a, b): return a["id"] < b["id"])
	var f = FileAccess.open(Puzzles.PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify({"schema_version": 1, "note": "Written by tools/puzzle_gen.gd; do not edit by hand.",
		"puzzles": list}, "\t", false) + "\n")
	f.close()
	print("wrote %d puzzles" % list.size())

# Blockers: base units without abilities of their own (keywords are fine), costing 1-6; the enemy's deck holds
# copies of a big base unit it can never pay for (it has 1 mana).
func _build_enemy_pool():
	var ids = db.cards.keys()
	ids.sort()
	var best_big = ""
	for id in ids:
		if not str(id).begins_with("base:"):
			continue
		var c = db.cards[id]
		if c.get("type", "") != "unit" or c.get("champion", false) or c.get("token", false) or c.get("loot", false):
			continue
		if not c.get("abilities", []).is_empty() or c.has("level_up") or c.has("champion_spell_of"):
			continue
		var cost = int(c.get("cost", 0))
		if cost >= 1 and cost <= 6 and int(c.get("power", 0)) >= 1:
			enemy_pool.append(id)
		if cost >= 7 and (best_big == "" or cost > int(db.cards[best_big]["cost"])):
			best_big = id
	enemy_deck_card = best_big

func _unique(list) -> Array:
	var out = []
	for id in list:
		if db.materialize(id) and not out.has(id):
			out.append(id)
	return out

func make_puzzle(champ) -> Variant:
	var info = db.champions[champ]
	var champ_card = str(info.get("card", ""))
	if not db.materialize(champ_card):
		return null
	rng.seed = hash(champ)
	var deck = _unique(db.deck_list(info["starter_deck"])) if db.decks.has(info.get("starter_deck", "")) else []
	var units = []
	var others = []
	for id in deck:
		var c = db.cards[id]
		if db.champion_root(id) != "":
			continue
		if c["type"] == "unit":
			units.append(id)
		elif c["type"] in ["spell", "equipment", "landmark"]:
			others.append(id)
	var spell = db.champion_spell_for(champ_card)
	var forms = CardDB.level_forms(db.cards[champ_card]).filter(func(f): return db.materialize(f))
	var best = null
	for t in range(tries):
		var cand = _candidate(champ, champ_card, forms, units, others, spell, t)
		var res = _evaluate(cand, champ_card, spell)
		if res == null:
			continue
		if best == null or res["score"] > best["score"]:
			best = res
	if best == null:
		return null
	return best["puzzle"]

func _pick(list, n) -> Array:
	var pool = list.duplicate()
	var out = []
	while out.size() < n and not pool.is_empty():
		out.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	return out

func _candidate(champ, champ_card, forms, units, others, spell, t) -> Dictionary:
	var gems = rng.randi_range(4, 9)
	var board = []
	var hand = []
	var on_board = rng.randf() < 0.7
	if on_board:
		board.append(forms[rng.randi_range(0, forms.size() - 1)] if not forms.is_empty() and rng.randf() < 0.3 else champ_card)
	else:
		hand.append(champ_card)
	board.append_array(_pick(units, rng.randi_range(0 if on_board else 1, 3)))
	var n_hand = rng.randi_range(2, 4)
	var spells = others.duplicate()
	if spell != "" and rng.randf() < 0.6:
		hand.append(spell)
		spells.erase(spell)
	var picks = _pick(spells, rng.randi_range(1, n_hand))
	picks.append_array(_pick(units.filter(func(u): return not board.has(u)), n_hand - picks.size()))
	hand.append_array(picks)
	while hand.size() > 6:
		hand.pop_back()
	var foes = _pick(enemy_pool, rng.randi_range(1, 4))
	var deck_cards = []
	for i in range(ENEMY_DECK_SIZE):
		deck_cards.append(enemy_deck_card)
	var short = str(db.champions[champ].get("name", "")).get_slice(",", 0).strip_edges()
	return {"id": "puzzle_" + champ.replace(":", "_"), "champion": champ,
		"name": "%s: %s" % [short, TITLES[absi(hash(champ)) % TITLES.size()]],
		"seed": 1000 + t, "rules": Combat.RULES,
		"player": {"gems": gems, "spell_mana": rng.randi_range(0, 2), "nexus": PLAYER_NEXUS, "board": board, "hand": hand, "cards": []},
		"enemy": {"gems": 1, "nexus": SEARCH_NEXUS, "board": foes, "cards": deck_cards}}

# ---------- play-outs ----------
func _random_attack(g) -> Variant:
	if not g.can_attack(0):
		return null
	var able = g.players[0]["board"].filter(func(u): return g.can_be_attacker(u))
	if able.is_empty():
		return null
	var chosen = able.duplicate()
	if rng.randf() < 0.5:
		chosen = _pick(able, rng.randi_range(1, able.size()))
	elif rng.randf() < 0.5:
		chosen.shuffle()
	var list = []
	var pulled = []
	for u in chosen:
		var e = {"attacker": u["uid"]}
		if g.has_kw(u, "challenger") and rng.randf() < 0.6:
			var targets = g.players[1]["board"].filter(func(d): return g.can_be_pulled(d) and not pulled.has(d["uid"]))
			if not targets.is_empty():
				var d = targets[rng.randi_range(0, targets.size() - 1)]
				e["challenge"] = d["uid"]
				pulled.append(d["uid"])
		list.append(e)
	return {"type": "attack", "player": 0, "attackers": list}

func _random_move(g) -> Dictionary:
	var legal = g.legal_actions(0)
	if not g.choices.is_empty():
		return legal[rng.randi_range(0, legal.size() - 1)]
	var plays = legal.filter(func(a): return a["type"] == "play" or a["type"] == "move")
	var passes = legal.filter(func(a): return a["type"] == "pass")
	var attack = _random_attack(g) if g.phase == "main" and g.stack.is_empty() else null
	var r = rng.randf()
	if attack != null and (plays.is_empty() or r < 0.3):
		return attack
	if not plays.is_empty() and (r < 0.85 or (passes.is_empty() and attack == null)):
		return plays[rng.randi_range(0, plays.size() - 1)]
	if attack != null:
		return attack
	if not passes.is_empty():
		return passes[0]
	return legal[0]

# One random line from the start. Returns {damage, actions, alt}.
func _playout(cand) -> Dictionary:
	var g = Puzzles.start(db, cand)
	var ai = Puzzles.enemy_ai()
	Puzzles.enemy_moves(g, ai)
	var actions = []
	var steps = 0
	while g.phase != "over" and g.round_num <= 1 and steps < MAX_STEPS:
		steps += 1
		var a = _random_move(g)
		if not g.apply(a):
			break
		actions.append(a)
		if not Puzzles.enemy_moves(g, ai):
			break
	var alt = g.phase == "over" and g.winner == 0 and g.players[1]["nexus"] > 0
	var lost_self = g.players[0]["nexus"] <= 0
	return {"damage": SEARCH_NEXUS - g.players[1]["nexus"] if not lost_self else -1, "actions": actions, "alt": alt}

# Passes for you until the round (and the puzzle) is over.
func _finish(g, ai):
	var guard = 0
	while g.phase != "over" and guard < 60:
		guard += 1
		if not g.choices.is_empty() and g.choices[0]["player"] == 0:
			g.apply({"type": "choose", "player": 0, "index": 0})
		elif g.priority == 0:
			var legal = g.legal_actions(0)
			var p = legal.filter(func(a): return a["type"] == "pass" or a["type"] == "block")
			if p.is_empty() or not g.apply(p[0]):
				return
		Puzzles.enemy_moves(g, ai)

func _trivial_wins(cand, nexus) -> bool:
	var ai = Puzzles.enemy_ai()
	var g = Puzzles.start(db, cand, nexus)
	Puzzles.enemy_moves(g, ai)
	_finish(g, ai)
	if Puzzles.solved(g):
		return true
	g = Puzzles.start(db, cand, nexus)
	Puzzles.enemy_moves(g, ai)
	var able = g.players[0]["board"].filter(func(u): return g.can_be_attacker(u))
	if not able.is_empty() and g.can_attack(0):
		g.apply({"type": "attack", "player": 0, "attackers": able.map(func(u): return {"attacker": u["uid"]})})
		Puzzles.enemy_moves(g, ai)
		_finish(g, ai)
		if Puzzles.solved(g):
			return true
	return false

# A first try anyone would make: play cards left to right on their first target while you can, then attack with
# everything. When it wins, the puzzle is Easy.
func _greedy_wins(cand, nexus) -> bool:
	var ai = Puzzles.enemy_ai()
	var g = Puzzles.start(db, cand, nexus)
	Puzzles.enemy_moves(g, ai)
	var guard = 0
	while g.phase != "over" and guard < MAX_STEPS:
		guard += 1
		if not g.choices.is_empty() and g.choices[0]["player"] == 0:
			g.apply({"type": "choose", "player": 0, "index": 0})
		elif g.priority == 0 and g.phase == "main":
			var plays = g.legal_actions(0).filter(func(a): return a["type"] == "play")
			if not plays.is_empty():
				if not g.apply(plays[0]):
					break
			else:
				break
		else:
			break
		Puzzles.enemy_moves(g, ai)
	if g.phase != "over" and g.can_attack(0) and g.priority == 0:
		var able = g.players[0]["board"].filter(func(u): return g.can_be_attacker(u))
		if not able.is_empty():
			g.apply({"type": "attack", "player": 0, "attackers": able.map(func(u): return {"attacker": u["uid"]})})
			Puzzles.enemy_moves(g, ai)
	_finish(g, ai)
	return Puzzles.solved(g)

# Replays a line at the real Nexus: the moves that were made and their words, or null if it does not win.
func _verify(cand, actions, nexus) -> Variant:
	var g = Puzzles.start(db, cand, nexus)
	var ai = Puzzles.enemy_ai()
	Puzzles.enemy_moves(g, ai)
	var used = []
	var words = []
	for a in actions:
		if g.phase == "over":
			break
		var text = Puzzles.step_text(g, a)
		if not g.apply(a):
			return null
		used.append(a)
		words.append(text)
		Puzzles.enemy_moves(g, ai)
	if not Puzzles.solved(g):
		return null
	# Trailing passes in words are noise: keep "Pass to let it resolve" only where it mattered (before the last move).
	return {"actions": used, "steps": words}

func _uses_kit(cand, actions, champ_card, spell) -> int:
	var g = Puzzles.start(db, cand)
	var ai = Puzzles.enemy_ai()
	Puzzles.enemy_moves(g, ai)
	var root = db.champion_root(champ_card)
	var score = 0
	for a in actions:
		if a["type"] == "play":
			var id = g.players[0]["hand"][a["index"]]
			if db.champion_root(id) == root:
				score += 3
			elif spell != "" and db.base_of(id) == spell:
				score += 2
			else:
				score += 1
		elif a["type"] == "attack":
			for e in a["attackers"]:
				var u = g.find_unit(e["attacker"])
				if u != null and db.champion_root(u["card"]) == root:
					score += 2
		elif a["type"] == "move":
			score += 2
		if not g.apply(a):
			break
		Puzzles.enemy_moves(g, ai)
	return score

func _evaluate(cand, champ_card, spell) -> Variant:
	var lines = []
	var best = -1
	for i in range(runs):
		var r = _playout(cand)
		if r["alt"]:
			return null   # a win that is not about the Nexus: no fixed number to aim at
		lines.append(r)
		best = max(best, r["damage"])
	if best < MIN_DAMAGE:
		return null
	for nexus in range(min(best, MAX_DAMAGE), MIN_DAMAGE - 1, -1):
		var reach = lines.filter(func(r): return r["damage"] >= nexus)
		reach.sort_custom(func(a, b): return a["actions"].size() < b["actions"].size())
		for r in reach.slice(0, 6):
			var ok = _verify(cand, r["actions"], nexus)
			if ok == null:
				continue
			if _trivial_wins(cand, nexus):
				return null
			var plays = ok["actions"].filter(func(a): return a["type"] == "play").size()
			if plays < 1:
				continue
			var share = float(reach.size()) / float(runs)
			var difficulty = 1 if share > 0.15 or _greedy_wins(cand, nexus) else (2 if share > 0.04 else 3)
			var pz = cand.duplicate(true)
			pz["enemy"]["nexus"] = nexus
			pz["difficulty"] = difficulty
			pz["solution"] = ok["actions"]
			pz["steps"] = ok["steps"]
			var kit = _uses_kit(cand, ok["actions"], champ_card, spell)
			var score = kit * 1.5 + min(plays, 4) + (1.0 - share) * 4.0 + min(nexus, 15) * 0.1
			return {"score": score, "puzzle": pz}
	return null
