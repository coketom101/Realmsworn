extends RefCounted
# What champions say to each other in battle (2026-12-24, Thomas: written lines, no audio). Built by
# tools/banter_lines.py into assets/dialogue/banter.json: for every champion a hail and an answer for allies, a
# challenge and two retorts for enemies, and "bonds", exchanges between champions who know each other. Pure data: nothing
# here touches a battle.
# An exchange is two lines, [{"who": champion id, "side": 0 yours / 1 the enemy's, "text"}, ...], the second one the
# answer. `said` ({key: true}, kept with the run) remembers what was said, so no line comes twice in one adventure.

const PATH = "res://assets/dialogue/banter.json"
const ChampionLines = preload("res://src/content/champion_lines.gd")
# The same champion on both sides (an Echo, a rival, a foe's own deck).
const MIRROR = [["That's my face. Give it back.", "I was about to say the same."], ["One of us is the reflection.", "Then let's see which one breaks."],
	["I'd know that stance anywhere.", "You should. You taught it to me."]]

static var _data = null

static func data() -> Dictionary:
	if _data == null:
		_data = {"champions": {}, "bonds": {}}
		if FileAccess.file_exists(PATH):
			var parsed = JSON.parse_string(FileAccess.get_file_as_string(PATH))
			if parsed is Dictionary:
				_data = parsed
	return _data

# The champion a card is, in any of its forms ("" when it is none, or has no lines).
static func champion_of(db, card_id: String) -> String:
	return str(ChampionLines.entry(db, card_id).get("champion", ""))

static func words(id: String) -> Dictionary:
	return data().get("champions", {}).get(id, {})

# What others call a champion ("Rhoswen").
static func call_name(id: String) -> String:
	return str(words(id).get("call", ""))

static func _to(line: String, other: String) -> String:
	return line.replace("{name}", call_name(other))

# The words of two champions who know each other, for the first exchange not said yet: {"key", "lines"}, {} when none.
static func bond(a: String, side_a: int, b: String, side_b: int, said: Dictionary) -> Dictionary:
	var pair = [a, b]
	pair.sort()
	var key = "|".join(PackedStringArray(pair))
	var all = data().get("bonds", {}).get(key, [])
	for i in range(all.size()):
		var e = all[i]
		if str(e["side"]) != "any" and (str(e["side"]) == "ally") != (side_a == side_b):
			continue
		var k = "bond:%s:%d" % [key, i]
		if said.has(k):
			continue
		var a_first = str(e["a"]) == a
		var first = {"who": a if a_first else b, "side": side_a if a_first else side_b, "text": str(e["lines"][0])}
		var second = {"who": b if a_first else a, "side": side_b if a_first else side_a, "text": str(e["lines"][1])}
		return {"keys": [k], "lines": [first, second]}
	return {}

# A champion's next retort: {"key", "text"}, {} when both have been said. `last` adds its challenge in front, which is
# kept for the boss that ends the road, and then always finds something to say.
static func retort(id: String, said: Dictionary, last := false) -> Dictionary:
	var w = words(id)
	if w.is_empty():
		return {}
	var all = [["retort0:" + id, w["retort"][0]], ["retort1:" + id, w["retort"][1]]]
	if last:
		all.push_front(["challenge:" + id, w["challenge"]])
	for r in all:
		if not said.has(r[0]):
			return {"key": r[0], "text": str(r[1])}
	return {"key": all[0][0], "text": str(all[0][1])} if last else {}

# The two allies `a` and `b`: `a` hails, `b` answers ({} when either line was said before).
static func _hail(a: String, b: String, side: int, said: Dictionary) -> Dictionary:
	if words(a).is_empty() or words(b).is_empty() or said.has("hail:" + a) or said.has("answer:" + b):
		return {}
	return {"keys": ["hail:" + a, "answer:" + b], "lines": [{"who": a, "side": side, "text": _to(str(words(a)["hail"]), b)},
		{"who": b, "side": side, "text": _to(str(words(b)["answer"]), a)}]}

static func _challenge(a: String, side_a: int, b: String, said: Dictionary) -> Dictionary:
	var back = retort(b, said)
	if words(a).is_empty() or back.is_empty() or said.has("challenge:" + a):
		return {}
	return {"keys": ["challenge:" + a, back["key"]], "lines": [{"who": a, "side": side_a, "text": _to(str(words(a)["challenge"]), b)},
		{"who": b, "side": 1 - side_a, "text": _to(back["text"], a)}]}

# Champion `id` has just been played on `side`; `mates` and `foes` are the champions already on the board on its own and
# on the other side. What is said: enemies first, those who know each other before anyone else. {} when nothing is new.
static func on_arrival(id: String, side: int, mates: Array, foes: Array, said: Dictionary, salt = 0) -> Dictionary:
	if words(id).is_empty():
		return {}
	for f in foes:
		if f == id:
			if said.has("mirror:" + id):
				continue
			var m = MIRROR[abs(hash("%s|%s" % [id, str(salt)])) % MIRROR.size()]
			return {"keys": ["mirror:" + id], "lines": [{"who": id, "side": side, "text": m[0]}, {"who": id, "side": 1 - side, "text": m[1]}]}
		var e = bond(id, side, f, 1 - side, said)
		if not e.is_empty():
			return e
	for m in mates:
		var e = bond(id, side, m, side, said) if m != id else {}
		if not e.is_empty():
			return e
	for f in foes:
		var e = {} if f == id else _challenge(id, side, f, said)
		if e.is_empty() and f != id:
			e = _challenge(f, 1 - side, id, said)
		if not e.is_empty():
			return e
	for m in mates:
		var e = {} if m == id else _hail(m, id, side, said)
		if e.is_empty() and m != id:
			e = _hail(id, m, side, said)
		if not e.is_empty():
			return e
	return {}

static func note(said: Dictionary, exchange: Dictionary):
	for k in exchange.get("keys", []):
		said[k] = true
