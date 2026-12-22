extends RefCounted
# Rewriting a card (Fennick Daub, 2026-12-22): an item with a "rewrite" rule changes the card's own effects and the words
# that name them, so a rewritten card reads and plays as what it now says. CardDB._apply_item calls apply().
#   {"numbers": 2}      every amount, Power and Health of its effects goes up by 2 (counts and draws by 1); -1 makes
#                       them smaller, never below 0
#   {"targets": "all"}  one ally becomes all allies, one enemy all enemies (a card that no longer aims takes no target)
#   {"again": true}     its effects happen twice
# Conditions, costs, level-ups and limits are never touched.
const SIZES = ["amount", "power", "health"]
const COUNTS = ["count", "times"]
# Ops whose amount is a number of cards, gems or moves: these grow by one step only.
const COUNTED_OPS = ["draw", "gain_gem", "gain_spell_mana", "refill_mana", "steal_card", "foresee", "mill", "toss", "discard", "add_counter",
	"advance_countdown", "reduce_cost", "tax", "shatter_gem", "copy_to_hand", "extra_moves", "batter", "climb"]
const ALLY = ["random_ally", "strongest_ally", "weakest_ally", "strongest_other_ally", "weakest_other_ally", "leftmost_ally", "rightmost_ally",
	"centre_ally", "strongest_ally_follower", "weakest_ally_follower"]
const ENEMY = ["random_enemy", "strongest_enemy", "weakest_enemy", "strongest_enemy_follower", "weakest_enemy_follower", "random_enemy_follower"]
# Effects that only make sense aimed at one unit.
const ONE_ONLY = ["steal_unit", "capture", "duel", "graft", "throw_equipment", "nexus_strike"]
const WORDS_ALLY = ["your strongest other ally", "your weakest other ally", "your strongest ally", "your weakest ally", "your strongest follower",
	"your weakest follower", "a random ally", "another ally", "an ally", "your leftmost ally", "your rightmost ally"]
const WORDS_ENEMY = ["the strongest enemy follower", "the weakest enemy follower", "a random enemy follower", "the strongest enemy", "the weakest enemy",
	"a random enemy", "an enemy follower", "an enemy"]

static func apply(c: Dictionary, rule: Dictionary):
	var lists = []
	for key in ["effects", "tumble"]:
		if c.has(key):
			c[key] = c[key].duplicate(true)
			lists.append(c[key])
	if c.has("abilities"):
		c["abilities"] = c["abilities"].duplicate(true)
		for a in c["abilities"]:
			lists.append(a.get("effects", []))
	var n = int(rule.get("numbers", 0))
	if n != 0:
		var changed = []
		for list in lists:
			_numbers(list, n, changed)
		c["text"] = _number_words(str(c.get("text", "")), changed)
	if str(rule.get("targets", "")) == "all":
		var sides = {}
		for list in lists:
			_targets(list, str(c.get("target", "")), sides)
		if sides.has("aimed"):
			c.erase("target")
		c["text"] = _target_words(str(c.get("text", "")), sides)
	if rule.get("again", false):
		for list in lists:
			list.append_array(list.duplicate(true))
		if not lists.is_empty():
			c["text"] = str(c.get("text", "")).strip_edges() + " Twice."

static func _inner(e: Dictionary) -> Array:
	var out = []
	for key in ["effects", "per_kill", "then", "otherwise", "on_win", "pay"]:
		if typeof(e.get(key)) == TYPE_ARRAY:
			out.append(e[key])
	for o in e.get("options", []):
		if typeof(o) == TYPE_ARRAY:
			out.append(o)
	return out

# changed: every number that moved, in reading order: [old, new].
static func _numbers(list: Array, n: int, changed: Array):
	for e in list:
		if typeof(e) != TYPE_DICTIONARY:
			continue
		var small = sign(n)
		for key in SIZES + COUNTS:
			var v = e.get(key)
			if (typeof(v) != TYPE_INT and typeof(v) != TYPE_FLOAT) or int(v) == 0:
				continue
			var by = small if COUNTS.has(key) or COUNTED_OPS.has(str(e.get("op", ""))) else n
			var size = abs(int(v))
			var next = max(1 if COUNTS.has(key) else 0, size + by)
			e[key] = next * sign(int(v))
			changed.append([size, next])
		for sub in _inner(e):
			_numbers(sub, n, changed)

# A "Level up:" line says what the champion counts, which no rewriting moves.
static func _parts(text: String) -> Array:
	var at = text.find("Level up:")
	return [text, ""] if at == -1 else [text.substr(0, at), text.substr(at)]

static func _number_words(text: String, changed: Array) -> String:
	var parts = _parts(text)
	var t = parts[0]
	var re = RegEx.create_from_string("\\d+")
	var from = 0
	for pair in changed:
		if pair[0] == pair[1]:
			continue
		var hit = _find_number(re, t, int(pair[0]), from)
		if hit == null and from > 0:
			hit = _find_number(re, t, int(pair[0]), 0)
		if hit == null:
			continue
		t = t.substr(0, hit.get_start()) + str(pair[1]) + t.substr(hit.get_end())
		from = hit.get_start() + str(pair[1]).length()
	return t + parts[1]

static func _find_number(re: RegEx, t: String, n: int, from: int) -> Variant:
	for m in re.search_all(t, from):
		if int(m.get_string()) == n:
			return m
	return null

static func _targets(list: Array, card_target: String, sides: Dictionary):
	for e in list:
		if typeof(e) != TYPE_DICTIONARY:
			continue
		var t = str(e.get("target", ""))
		if not ONE_ONLY.has(str(e.get("op", ""))):
			var to = ""
			if ALLY.has(t) or (t == "chosen" and card_target == "ally_unit"):
				to = "all_allies"
			elif ENEMY.has(t) or (t == "chosen" and card_target == "enemy_unit"):
				to = "all_enemies"
			if to != "":
				e["target"] = to
				sides["ally" if to == "all_allies" else "enemy"] = true
				if t == "chosen":
					sides["aimed"] = true
		for sub in _inner(e):
			_targets(sub, card_target, sides)

static func _target_words(text: String, sides: Dictionary) -> String:
	var t = text
	for side in sides:
		if side == "aimed":
			continue
		for w in (WORDS_ALLY if side == "ally" else WORDS_ENEMY):
			for form in [w, w.substr(0, 1).to_upper() + w.substr(1)]:
				var all = "all allies" if side == "ally" else "all enemies"
				t = t.replace(form, all if form == w else all.capitalize().replace(" A", " a").replace(" E", " e"))
	return t
