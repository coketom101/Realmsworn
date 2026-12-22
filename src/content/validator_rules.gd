extends RefCounted
# The content validator's shared checks (src/content/validator.gd is the entry point; validator_adventure.gd
# adds the adventure checks on top). Here: the checker's state, error wording, ids and references, and the rule
# language every ability uses (triggers, conditions, effects, parameters, value expressions).
const Vocab = preload("res://src/content/vocabulary.gd")
const MAX_DEPTH = 8

var db
var errors = []
var where = ""
var keyword_ids = {}
var _extra = {}   # the pack's own entries while validate() runs (value expressions can name a pack keyword)

func _init(card_db):
	db = card_db
	for k in db.keywords:
		keyword_ids[k] = true

# Fail closed: a script error while an entry is checked (a field of a type no check expected) would stop that check
# half way and could pass the entry. ScriptTrap counts engine errors raised on the checking thread; validate()
# refuses the entry when the count moved (tests/suites/validator_fuzz.gd keeps the count at 0 for wrong types).
class ScriptTrap extends Logger:
	var count = 0
	var thread = -1
	func _log_error(_function, _file, _line, _code, _rationale, _editor_notify, _error_type, _backtraces):
		if thread != -1 and OS.get_thread_caller_id() == thread:
			count += 1
	func _log_message(_message, _error):
		pass

static var _trap = null

static func trap() -> ScriptTrap:
	if _trap == null:
		_trap = ScriptTrap.new()
		OS.add_logger(_trap)
	return _trap

func _err(msg):
	errors.append("%s: %s" % [where, msg])

# Type-safe reads for untrusted entries (the checks below read many optional fields; a field of the wrong type is
# an error, never a script error that would stop the check half way and pass the entry).
func _list_of(e, key, label = "") -> Array:
	if typeof(e) != TYPE_DICTIONARY or not e.has(key):
		return []
	if typeof(e[key]) != TYPE_ARRAY:
		_err("%s must be a list" % (label if label != "" else key))
		return []
	return e[key]

func _dict_of(e, key, label = "") -> Dictionary:
	if typeof(e) != TYPE_DICTIONARY or not e.has(key):
		return {}
	if typeof(e[key]) != TYPE_DICTIONARY:
		_err("%s must be an object" % (label if label != "" else key))
		return {}
	return e[key]

func _text_of(e, key, label = "") -> String:
	if typeof(e) != TYPE_DICTIONARY or not e.has(key) or e[key] == null:
		return ""
	if typeof(e[key]) != TYPE_STRING and typeof(e[key]) != TYPE_STRING_NAME:
		_err("%s must be text" % (label if label != "" else key))
		return ""
	return str(e[key])

# Pack images: "images/<name>.<png|jpg|jpeg|webp>", lowercase letters, digits, _ and -; nothing outside the pack.
static func valid_image_path(path):
	if typeof(path) != TYPE_STRING or not path.begins_with("images/") or path.length() > 80:
		return false
	var name = path.substr(7)
	var ext = name.get_extension()
	if not ext in ["png", "jpg", "jpeg", "webp"] or name.get_basename() == "":
		return false
	for ch in name.get_basename():
		if not ((ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") or ch == "_" or ch == "-"):
			return false
	return true

# Music files: a relative path to an .ogg, at most one folder deep ("music/theme.ogg" in a pack,
# "core/menu_main.ogg" in the base game), lowercase letters, digits, _ and -; nothing outside the folder.
static func valid_music_path(path):
	if typeof(path) != TYPE_STRING or path.length() > 80 or path.get_extension() != "ogg":
		return false
	var parts = path.get_basename().split("/")
	if parts.size() > 2:
		return false
	for part in parts:
		if part == "":
			return false
		for ch in part:
			if not ((ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") or ch == "_" or ch == "-"):
				return false
	return true

static func valid_id(id):
	if typeof(id) != TYPE_STRING:
		return false
	var parts = id.split(":")
	if parts.size() != 2 or parts[0] == "" or parts[1] == "":
		return false
	for part in parts:
		for ch in part:
			if not (ch >= "a" and ch <= "z") and not (ch >= "0" and ch <= "9") and ch != "_":
				return false
	return true

static func _subtype_name(s):
	return _counter_name(s) and s.length() <= 30

static func _counter_name(s):
	if s == "" or s.length() > 40 or not (s[0] >= "a" and s[0] <= "z"):
		return false
	for ch in s:
		if not ((ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") or ch == "_"):
			return false
	return true

func _is_int(v):
	return typeof(v) == TYPE_INT or (typeof(v) == TYPE_FLOAT and v == floor(v))

func _is_keyword(kw, extra):
	return keyword_ids.has(kw) or db.keywords.has(kw) or extra.get("keywords", {}).has(kw)

func _has(table, id, extra, kind):
	return db.get(kind).has(id) or extra.get(kind, {}).has(id)

func _card_ref(id, extra, unit_only = false, board_only = false):
	if not _has(null, id, extra, "cards"):
		_err("unknown card " + str(id))
		return
	var c = db.cards.get(id, extra.get("cards", {}).get(id, {}))
	if unit_only and c.get("type", "") != "unit":
		_err("%s must be a unit" % id)
	if board_only and not c.get("type", "") in ["unit", "landmark"]:
		_err("%s must be a unit or a landmark" % id)

# A list of {card, item} pairs (level rewards, stars, enemy decks): both must exist and the item must fit the card.
func _card_items(list, w, extra):
	if typeof(list) != TYPE_ARRAY:
		_err(w + ": items must be a list of {card, item}")
		return
	for p in list:
		if typeof(p) != TYPE_DICTIONARY:
			_err(w + ": each item entry needs a card and an item")
			continue
		var cid = p.get("card", "")
		var iid = p.get("item", "")
		if not _has(null, cid, extra, "cards"):
			_err("%s: unknown card %s" % [w, cid])
		elif not _has(null, iid, extra, "items"):
			_err("%s: unknown item %s" % [w, iid])
		else:
			var c = db.cards.get(cid, extra.get("cards", {}).get(cid, {}))
			var it = db.items.get(iid, extra.get("items", {}).get(iid, {}))
			var slot = "champion" if c.get("type", "") == "unit" and c.get("champion", false) else c.get("type", "")
			if not it.get("applies_to", []).has(slot):
				_err("%s: %s cannot go on %s" % [w, it.get("name", iid), c.get("name", cid)])

func _outcomes(t, w, extra):
	for k in t:
		if not k in ["win", "loss"]:
			_err("%s: outcome must be win or loss, not %s" % [w, k])
		else:
			_bundle(t[k], "%s %s" % [w, k], extra, k == "win")

# A payout: currency amounts, plus relic ids on a win.
func _bundle(b, w, extra, relics_ok):
	if typeof(b) != TYPE_DICTIONARY:
		_err(w + ": must be an object")
		return
	for k in b:
		if k == "relics" and relics_ok:
			for rid in _ids_list(b[k], w + " relics"):
				if not _has(null, rid, extra, "relics"):
					_err("%s: unknown relic %s" % [w, rid])
		elif not Vocab.CURRENCIES.has(k):
			_err("%s: unknown currency %s" % [w, k])
		elif not _int_range(b[k], 0, 100000):
			_err("%s: %s must be 0 to 100000" % [w, k])

# Relics, powers, card items and keywords may name a picture in the pack: "image": "images/<name>.png".
func _image_field(e):
	if e.has("image") and not valid_image_path(e["image"]):
		_err("image must be a .png, .jpg or .webp file inside the pack's images folder")

func _is_power(id, extra):
	return _has(null, id, extra, "powers") or _has(null, id, extra, "relics")

func _int_range(v, lo, hi):
	return _is_int(v) and int(v) >= lo and int(v) <= hi

func _ids_list(v, label):
	if typeof(v) != TYPE_ARRAY:
		_err(label + " must be a list")
		return []
	return v

# Depth-first search for a cycle through `key` links. state: 1 = on the current path, 2 = done.
func _loops(id, nodes, key, state):
	if state.get(id, 0) == 1:
		return true
	if state.get(id, 0) == 2 or not nodes.has(id):
		return false
	state[id] = 1
	var links = nodes[id].get(key, []) if typeof(nodes[id]) == TYPE_DICTIONARY else []
	for nxt in links if typeof(links) == TYPE_ARRAY else []:
		if _loops(nxt, nodes, key, state):
			return true
	state[id] = 2
	return false

func _abilities(list, extra):
	if typeof(list) != TYPE_ARRAY:
		_err("abilities must be a list")
		return
	for a in list:
		if typeof(a) != TYPE_DICTIONARY:
			_err("an ability must be an object")
			continue
		if not Vocab.TRIGGERS.has(a.get("trigger", "")):
			_err("unknown trigger " + str(a.get("trigger")))
		_conditions(a.get("conditions", []), extra, 0)
		for key in _dict_of(a, "restriction"):
			if not Vocab.RESTRICTIONS.has(key) or not _is_int(a["restriction"][key]) or int(a["restriction"][key]) < 1:
				_err("bad restriction " + str(key))
		if typeof(a.get("effects")) != TYPE_ARRAY or a["effects"].is_empty():
			_err("an ability needs at least one effect")
		else:
			_effects(a["effects"], extra, 0, "")

var _picks = 0  # how many targets the spell being checked picks (chosen2, chosen3, all_chosen need them)

func _effects(list, extra, depth, card_target):
	if depth > MAX_DEPTH:
		_err("effects nested too deeply")
		return
	if typeof(list) != TYPE_ARRAY:
		_err("effects must be a list")
		return
	for e in list:
		if typeof(e) != TYPE_DICTIONARY or not Vocab.OPS.has(e.get("op", "")):
			_err("unknown effect " + str(e.get("op") if typeof(e) == TYPE_DICTIONARY else e))
			continue
		var spec = Vocab.OPS[e["op"]]
		for name in spec["required"]:
			if not e.has(name):
				_err("%s needs %s" % [e["op"], name])
		for name in e:
			if name in ["op", "conditions"]:
				continue
			if not spec["params"].has(name):
				_err("%s does not use %s" % [e["op"], name])
				continue
			_param(spec["params"][name], e[name], extra, depth)
		for key in ["target", "holder"]:
			var aim = e.get(key, "")
			if typeof(aim) != TYPE_STRING:
				continue   # _param already reported a target that is not a word
			if aim == "chosen" and card_target == "":
				_err("'chosen' needs a spell with a target")
			elif aim in ["chosen2", "chosen3", "all_chosen"] and _picks < {"chosen2": 2, "chosen3": 3, "all_chosen": 2}[aim]:
				_err("'%s' needs a spell with that many targets" % aim)
		if e["op"] == "keyword_rule":
			var rules = Vocab.KEYWORD_RULES.get(str(e.get("keyword", "")), [])
			if not rules.has(str(e.get("rule", ""))) and not (str(e.get("rule", "")) == "stacks" and _is_keyword(e.get("keyword", ""), extra)):
				_err("%s has no keyword rule %s" % [str(e.get("keyword", "")), str(e.get("rule", ""))])
		_conditions(e.get("conditions", []), extra, depth)

func _conditions(list, extra, depth):
	if depth > MAX_DEPTH:
		_err("conditions nested too deeply")
		return
	if typeof(list) != TYPE_ARRAY:
		_err("conditions must be a list")
		return
	for c in list:
		if typeof(c) != TYPE_DICTIONARY or not Vocab.CONDITIONS.has(c.get("type", "")):
			_err("unknown condition " + str(c))
			continue
		var spec = Vocab.CONDITIONS[c["type"]]
		for name in spec["required"]:
			if not c.has(name):
				_err("%s needs %s" % [c["type"], name])
		for name in c:
			if name == "type":
				continue
			if not spec["params"].has(name):
				_err("%s does not use %s" % [c["type"], name])
				continue
			_param(spec["params"][name], c[name], extra, depth + 1)

func _param(kind, v, extra, depth):
	match kind:
		"value":
			_value(v, depth)
		"int", "percent":
			if not _is_int(v):
				_err("expected a whole number, got " + str(v))
		"target":
			if not Vocab.TARGETS.has(v):
				_err("unknown target " + str(v))
		"keyword":
			if not _is_keyword(v, extra):
				_err("unknown keyword " + str(v))
		"card":
			_card_ref(v, extra)
		"card_list":
			if typeof(v) != TYPE_ARRAY or v.is_empty():
				_err("needs a list of cards")
			else:
				for one in v:
					_card_ref(one, extra)
		"unit_card":
			_card_ref(v, extra, true)
		"board_card":
			_card_ref(v, extra, false, true)
		"duration":
			if not v in ["round", "permanent"]:
				_err("duration must be round or permanent")
		"counter":
			if typeof(v) != TYPE_STRING or v == "" or not valid_id("x:" + v):
				_err("counter names use a-z, 0-9 and _")
		"scope":
			if not v in ["game", "adventure"]:
				_err("scope must be game or adventure")
		"side":
			if not v in ["enemy", "own"]:
				_err("side must be enemy or own")
		"card_type":
			if not Vocab.CARD_TYPES.has(v):
				_err("unknown card type")
		"compare":
			if not Vocab.COMPARE_OPS.has(v):
				_err("unknown comparison " + str(v))
		"effects":
			if typeof(v) != TYPE_ARRAY or v.is_empty():
				_err("needs a list of effects")
			else:
				_effects(v, extra, depth + 1, "x")
		"options":
			if typeof(v) != TYPE_ARRAY or v.is_empty():
				_err("needs a list of options")
			else:
				for option in v:
					_effects(option, extra, depth + 1, "x")
		"condition":
			_conditions([v], extra, depth + 1)
		"conditions":
			_conditions(v if typeof(v) == TYPE_ARRAY else [v], extra, depth + 1)
		"string":
			if typeof(v) != TYPE_STRING:
				_err("expected text")
		"rule_keyword":
			if not Vocab.KEYWORD_RULES.has(v) and not _is_keyword(v, extra):
				_err("unknown keyword " + str(v))
		"trigger":
			if not Vocab.TRIGGERS.has(v):
				_err("unknown trigger " + str(v))
		"rule_side":
			if not v in ["allies", "enemies"]:
				_err("on must be allies or enemies")
		"subtype":
			if typeof(v) != TYPE_STRING or not _subtype_name(v):
				_err("subtype %s must be a lowercase word (a-z, 0-9, _)" % str(v))
		"hand":
			if typeof(v) == TYPE_STRING and v.begins_with("hand_subtype:") and _subtype_name(v.get_slice(":", 1)):
				pass
			elif not Vocab.HAND_CARDS.has(v):
				_err("unknown hand cards " + str(v))
		"pick":
			if not Vocab.PICKS.has(v):
				_err("pick must be one of " + str(Vocab.PICKS.keys()))
		"zone":
			if not Vocab.ZONES.has(v):
				_err("from must be one of " + str(Vocab.ZONES.keys()))
		"season":
			if not Vocab.SEASON_NAMES.has(v):
				_err("season must be one of " + str(Vocab.SEASON_NAMES))
		"knot_pick":
			if not Vocab.KNOT_PICKS.has(v):
				_err("pick must be one of " + str(Vocab.KNOT_PICKS.keys()))
		"equip_pick":
			if not Vocab.EQUIP_PICKS.has(v):
				_err("pick must be one of " + str(Vocab.EQUIP_PICKS.keys()))
		"rewrite":
			if not Vocab.REWRITES.has(v):
				_err("rewrite must be one of " + str(Vocab.REWRITES.keys()))
		"until":
			if v != "round_end":
				_err("until must be round_end")
		"unequip_into":
			if not Vocab.UNEQUIP_INTO.has(v):
				_err("into must be one of " + str(Vocab.UNEQUIP_INTO.keys()))
		"summon_side":
			if not Vocab.SUMMON_SIDES.has(v):
				_err("side must be one of " + str(Vocab.SUMMON_SIDES.keys()))
		"rarity":
			if not Vocab.RARITIES.has(v):
				_err("rarity must be one of " + str(Vocab.RARITIES))
		"item":
			if not _has(null, v, extra, "items"):
				_err("unknown item " + str(v))
		"bool":
			if typeof(v) != TYPE_BOOL:
				_err("expected true or false")
		"power":
			if not _is_power(v, extra):
				_err("unknown power or relic " + str(v))

const VALUE_KEYS = ["counter", "count", "stat", "round", "nexus", "random", "add", "mul", "min", "max", "sub", "div", "stacks", "spent", "event_cost", "nexus_max", "event_amount", "mod", "subtype_count", "region_count", "countdown", "hand_distinct", "counter_steps",
	"copies_in_deck", "nexus_power", "purse", "other_throne"]

func _value(v, depth):
	if _is_int(v):
		return
	if typeof(v) != TYPE_DICTIONARY or depth > MAX_DEPTH:
		_err("expected a number or a value expression")
		return
	var key = ""
	for k in v:
		if VALUE_KEYS.has(k):
			key = k
	if key == "":
		_err("unknown value expression " + JSON.stringify(v))
		return
	match key:
		"count":
			if not Vocab.COUNTS.has(v["count"]):
				_err("unknown count " + str(v["count"]))
		"stat":
			if not v["stat"] in ["power", "health", "cost", "equipped"]:
				_err("stat must be power, health, cost or equipped")
		"stacks":
			if not _is_keyword(v["stacks"], _extra):
				_err("unknown keyword " + str(v["stacks"]))
		"subtype_count":
			if typeof(v["subtype_count"]) != TYPE_STRING or not _subtype_name(v["subtype_count"]):
				_err("subtype_count needs a subtype (a lowercase word)")
			if v.has("in") and not v["in"] in ["board", "enemies", "landmarks", "hand", "deck", "dead"]:
				_err("subtype_count in must be board, enemies, landmarks, hand, deck or dead")
		"region_count":
			if typeof(v["region_count"]) != TYPE_STRING or str(v["region_count"]) == "":
				_err("region_count needs a region name")
			if v.has("in") and not v["in"] in ["board", "hand", "deck", "dead"]:
				_err("region_count in must be board, hand, deck or dead")
		"countdown":
			if str(v["countdown"]) != "self":
				_err("countdown must be self")
		"copies_in_deck":
			_card_ref(v["copies_in_deck"], _extra)
		"nexus_power", "purse", "other_throne":
			if typeof(v[key]) != TYPE_BOOL or not v[key]:
				_err("%s must be true" % key)
		"hand_distinct":
			if typeof(v["hand_distinct"]) != TYPE_STRING or not _subtype_name(v["hand_distinct"]):
				_err("hand_distinct needs a subtype (a lowercase word)")
		"counter_steps":
			if typeof(v["counter_steps"]) != TYPE_STRING or str(v["counter_steps"]) == "":
				_err("counter_steps needs a counter name")
			if v.has("every"):
				_value(v["every"], depth + 1)
		"nexus", "nexus_max":
			if not v[key] in ["own", "enemy"]:
				_err("%s must be own or enemy" % key)
		"add", "mul", "min", "max", "sub", "div", "random", "mod":
			if typeof(v[key]) != TYPE_ARRAY or v[key].is_empty():
				_err("%s needs a list" % key)
			else:
				for x in v[key]:
					_value(x, depth + 1)
