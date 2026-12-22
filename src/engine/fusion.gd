extends RefCounted
# Card fusion (Thomas, 2026-12-22): at the camp two cards of a run's deck become one stronger card with both effects.
# The camp's rules (which deck copies, how many, the stop it costs) are in src/adventure/camp_fusion.gd; this file is
# the fused card itself. No UI here; tests: tests/suites/card_fusion.gd.
#
# A fused card is a derived card like a card with items: the leading card's id plus one item "fused:<other card>",
# where the other card's own items are written with "&" instead of "@":
#   "base:recruit@base:item_whetstone@fused:base:bolt&base:item_quickened"
# So everything that already understands items (saves, decks, level-ups, recalls, revives, copies, frozen battles)
# carries a fused card along, and it still counts as its leading card. The item is built on demand (materialize) and
# never content: archetype "fused", never offered, takes none of a card's item places, one per card.
#
# What the fused card is (apply):
#   cost        the dearer card's cost: the cheaper one comes along for free (it has left the deck, and the camp is spent)
#   stats       both added up; keywords, stacks and subtypes of both
#   effects     both, the leading card's first. A spell inside a unit goes off when the unit is summoned, inside an
#               equipment when it is equipped, inside a landmark when it is placed; its targets are then picked by
#               themselves (ability field "aim", Combat.aim_targets).
#   two spells  one spell at the slower speed; picks of the same kind share one target, others are chosen in turn
# The leading card is the champion, else the unit, else the equipment or landmark, else the card named first.

const PREFIX = "fused:"
const INNER = "&"
const SEP = "@"           # CardDB.ITEM_SEP (card_db.gd preloads this file, so it cannot be named here)
const ARCHETYPE = "fused"
const MAX_PICKS = 3       # targets one spell may ask for
const SPEEDS = ["burst", "focus", "fast", "slow"]
const PICKS = ["chosen", "chosen2", "chosen3"]
const RANK = {"spell": 1, "landmark": 2, "equipment": 2, "unit": 3}
const RARITIES = ["common", "rare", "epic", "legendary"]
# Cards that work through a rule of their own (they are set, planted, drawn or come in face down) do not fuse.
const ODD = ["snare", "hex", "chime", "talisman", "balloon", "veil", "coalesce_into", "loot"]
# Card fields the other card brings along when the leading card has none of its own.
const CARRIED = ["move", "talisman_magnet", "talisman_bonus", "fickle_anchor", "clamour", "climb_growth"]
# What a spell does to the ally it picks that no unit wants done to itself: such a spell picks your weakest other ally.
const HARM = ["kill", "damage", "obliterate", "recall", "graft", "discard"]

# ---------- ids ----------
static func item_of(card_id) -> String:
	return PREFIX + str(card_id).get_slice("~", 0).replace(SEP, INNER)

static func is_item(item_id) -> bool:
	return str(item_id).begins_with(PREFIX)

# The card inside a fusion item ("" for any other item).
static func part_of(item_id) -> String:
	return str(item_id).substr(PREFIX.length()).replace(INNER, SEP) if is_item(item_id) else ""

static func is_fused(card_id) -> bool:
	return str(card_id).contains(SEP + PREFIX)

# The other card inside a fused card id ("" when it is not fused).
static func inner(card_id) -> String:
	for it in str(card_id).get_slice("~", 0).split(SEP):
		if is_item(it):
			return part_of(it)
	return ""

# ---------- which cards fuse ----------
static func rank(c) -> int:
	return 4 if c.get("champion", false) else int(RANK.get(str(c.get("type", "")), 0))

# [leading card, other card]: `a` leads unless `b` is the stronger kind.
static func ordered(db, a, b) -> Array:
	return [b, a] if rank(db.cards.get(b, {})) > rank(db.cards.get(a, {})) else [a, b]

# Why a card can never be fused, "" when it can.
static func why_not_card(db, id) -> String:
	if not db.materialize(id):
		return "Unknown card."
	var c = db.cards[id]
	if is_fused(id):
		return "%s is already fused." % c["name"]
	for k in ODD:
		if c.has(k):
			return "%s can't be fused." % c["name"]
	return ""

# Why these two cards (deck ids, items included) can't become one, "" when they can.
static func why_not(db, a, b) -> String:
	for id in [a, b]:
		var why = why_not_card(db, id)
		if why != "":
			return why
	var pair = ordered(db, a, b)
	var lead = db.cards[pair[0]]
	var part = db.cards[pair[1]]
	if part.get("champion", false):
		return "Two champions can't be fused."
	var lt = str(lead["type"])
	var pt = str(part["type"])
	if (lt == "landmark") != (pt == "landmark") and pt != "spell":
		return "A landmark only fuses with a landmark or a spell."
	if pt == "spell":
		if lt == "spell":
			return str(_merge_picks(lead, part).get("why", ""))
		if part.has("target_subtype") or _specs(part).any(func(s): return not s in ["any_unit", "ally_unit", "enemy_unit"]):
			return "%s needs a target you choose, so it only fuses with a spell." % part["name"]
	return ""

# The fused card's id, built ("" when the two can't be fused).
static func fuse(db, a, b) -> String:
	if why_not(db, a, b) != "":
		return ""
	var pair = ordered(db, a, b)
	var id = str(pair[0]).get_slice("~", 0) + SEP + item_of(pair[1])
	return id if db.materialize(id) else ""

# ---------- the item ----------
static func materialize(db, item_id) -> bool:
	if db.items.has(item_id):
		return true
	if not is_item(item_id):
		return false
	var part = part_of(item_id)
	var item = {"id": item_id, "name": "Fused", "archetype": ARCHETYPE, "weight": 0, "rarity": "common", "part": "",
		"applies_to": ["unit", "champion", "spell", "equipment", "landmark"], "text": "The card fused into this one is gone from the game."}
	if db.materialize(part):   # (a card an update or a pack took away leaves the leading card as it was)
		var c = db.cards[part]
		item["part"] = part
		item["name"] = "Fused with %s" % c["name"]
		item["text"] = str(c.get("text", "")) if str(c.get("text", "")) != "" else "Its stats and keywords are part of this card."
	db.items[item_id] = item
	return true

# Puts the fused card's other half into `c` (a copy of the leading card; CardDB._apply_item).
static func apply(db, c, item):
	var part_id = str(item.get("part", ""))
	if part_id == "" or not db.cards.has(part_id):
		return
	var o = db.cards[part_id]
	c["cost"] = max(int(c["cost"]), int(o["cost"]))
	c["fused"] = part_id
	if not c.get("champion", false):
		c["name"] = fused_name(str(c["name"]), str(o["name"]))
	if RARITIES.find(str(o.get("rarity", ""))) > RARITIES.find(str(c.get("rarity", ""))):
		c["rarity"] = o["rarity"]
	var words = part_text(c, o)
	if words != "":
		c["text"] = (str(c.get("text", "")) + "\n" + words).strip_edges()
	c["subtypes"] = _union(c.get("subtypes", []), o.get("subtypes", []))
	if c["subtypes"].is_empty():
		c.erase("subtypes")
	for k in CARRIED:
		if o.has(k) and not c.has(k):
			c[k] = o[k]
	for k in ["surge", "shoulder", "climbs"]:
		if o.has(k):
			c[k] = max(int(c.get(k, 0)), int(o[k]))
	if o.has("bribe"):   # one Bribe, the bigger, pays for both
		var gold = max(int(c.get("bribe", 0)), int(o["bribe"]))
		for was in [int(c.get("bribe", gold)), int(o["bribe"])]:
			c["text"] = str(c.get("text", "")).replace("Bribe %d:" % was, "Bribe %d:" % gold)
		c["bribe"] = gold
	if o.has("tumble"):   # both dominoes fall
		c["tumble"] = c.get("tumble", []) + o["tumble"].duplicate(true)
	if o["type"] == "spell":
		_add_spell(c, o, part_id)
	else:
		_add_body(c, o, part_id)

# A unit, equipment or landmark inside another card.
static func _add_body(c, o, part_id):
	if c.has("power") and o.has("power"):
		c["power"] = max(0, int(c["power"]) + int(o["power"]))
	if c.has("health") and o.has("health"):
		c["health"] = max(0 if c["type"] == "equipment" else 1, int(c["health"]) + int(o["health"]))
	# what the other card's items add stays item stats (power dials: Combat.base_stat)
	if o.has("item_stats"):
		var stats = c.get("item_stats", {}).duplicate()
		for iid in o["item_stats"]:
			var was = stats.get(iid, [0, 0])
			stats[iid] = [int(was[0]) + int(o["item_stats"][iid][0]), int(was[1]) + int(o["item_stats"][iid][1])]
		c["item_stats"] = stats
	if o.has("countdown"):   # one landmark, one countdown: the shorter
		var n = min(int(c["countdown"]), int(o["countdown"])) if c.has("countdown") else int(o["countdown"])
		for was in [int(c.get("countdown", n)), int(o["countdown"])]:
			c["text"] = str(c.get("text", "")).replace("Countdown %d:" % was, "Countdown %d:" % n)
		c["countdown"] = n
	_add_stacks(c, o)
	c["keywords"] = _union(c.get("keywords", []), o.get("keywords", []))
	var added = o.get("abilities", []).duplicate(true)
	for a in added:
		a["fused"] = part_id
		if o["type"] == "equipment" and c["type"] == "unit" and a.get("trigger", "") == "on_equip":
			a["trigger"] = "on_summon"
	c["abilities"] = c.get("abilities", []) + added

# Stacking keywords add up: a printed one with no number brings one stack.
static func _add_stacks(c, o):
	var mine = c.get("stacks", {})
	var theirs = o.get("stacks", {})
	var both = c.get("keywords", []).filter(func(k): return o.get("keywords", []).has(k))
	if theirs.is_empty() and both.is_empty():
		return
	var out = mine.duplicate()
	for k in _union(theirs.keys(), both):
		out[k] = int(mine.get(k, 1 if c.get("keywords", []).has(k) else 0)) + int(theirs.get(k, 1))
	c["stacks"] = out   # (Combat._card_keywords reads the stacking ones only)

static func _add_spell(c, o, part_id):
	var effects = o.get("effects", []).duplicate(true)
	for e in effects:
		if typeof(e) == TYPE_DICTIONARY:
			e["fused"] = part_id
	if c["type"] != "spell":
		var a = {"trigger": "on_equip" if c["type"] == "equipment" else "on_summon", "effects": effects, "fused": part_id, "spell": true}
		var aim = aims(c, o)
		if not aim.is_empty():
			a["aim"] = aim
		c["abilities"] = c.get("abilities", []) + [a]
		return
	var m = _merge_picks(c, o)
	_rename_picks(effects, m["map"])
	c["effects"] = c["effects"] + effects
	c.erase("target")
	c.erase("targets")
	if m["specs"].size() == 1:
		c["target"] = m["specs"][0]
	elif m["specs"].size() > 1:
		c["targets"] = m["specs"]
	if o.has("target_subtype"):
		c["target_subtype"] = o["target_subtype"]
	c["speed"] = SPEEDS[max(SPEEDS.find(str(c.get("speed", "slow"))), SPEEDS.find(str(o.get("speed", "slow"))))]
	c["keywords"] = _union(c.get("keywords", []), o.get("keywords", []))
	if o.has("champion_spell_of") and not c.has("champion_spell_of"):
		c["champion_spell_of"] = o["champion_spell_of"]

# ---------- targets ----------
static func _specs(c) -> Array:
	var many = c.get("targets", [])
	if typeof(many) == TYPE_ARRAY and not many.is_empty():
		return many
	return [c["target"]] if str(c.get("target", "")) != "" else []

# Two spells' target picks as one list: {"specs", "map": where each pick of `o` went} or {"why"}.
static func _merge_picks(c, o) -> Dictionary:
	var specs = _specs(c).duplicate()
	var own = specs.size()
	var theirs = _specs(o)
	if not theirs.is_empty() and own > 0 and str(c.get("target_subtype", "")) != str(o.get("target_subtype", "")):
		return {"why": "%s and %s aim at different things." % [c["name"], o["name"]]}
	var map = []
	for s in theirs:
		var at = -1
		for i in range(own):
			if map.has(i):
				continue
			var pair = [specs[i], s]
			if specs[i] == s or pair == ["any_unit", "enemy_unit"] or pair == ["enemy_unit", "any_unit"]:
				at = i
				if specs[i] != s:
					specs[i] = "enemy_unit"
				break
		if at < 0:
			at = specs.size()
			specs.append(s)
		map.append(at)
	if specs.size() > MAX_PICKS:
		return {"why": "Together they would need too many targets."}
	# "every chosen target" and "the units beside the chosen one" only read right while the picks stay as they were
	var mine = JSON.stringify(c.get("effects", []))
	var other = JSON.stringify(o.get("effects", []))
	if (mine.contains("\"all_chosen\"") and specs.size() != own) or (other.contains("\"all_chosen\"") and specs.size() != theirs.size()) \
			or (other.contains("\"chosen_neighbours\"") and map[0] != 0):
		return {"why": "%s and %s aim at different things." % [c["name"], o["name"]]}
	return {"specs": specs, "map": map}

# The other spell's effects name their picks anew ("chosen" may now be the second pick).
static func _rename_picks(x, map):
	match typeof(x):
		TYPE_ARRAY:
			for v in x:
				_rename_picks(v, map)
		TYPE_DICTIONARY:
			for k in x:
				if typeof(x[k]) == TYPE_STRING:
					var at = PICKS.find(x[k])
					if at >= 0 and at < map.size():
						x[k] = PICKS[map[at]]
				else:
					_rename_picks(x[k], map)

# What a spell inside a unit, equipment or landmark aims at by itself, one target word per pick.
static func aims(c, o) -> Array:
	var out = []
	var specs = _specs(o)
	for i in range(specs.size()):
		if specs[i] == "ally_unit":
			if _hurts_pick(o.get("effects", []), PICKS[i]):
				out.append("weakest_ally" if c["type"] == "landmark" else "weakest_other_ally")
			elif c["type"] == "landmark" or out.has("self"):
				out.append("strongest_ally" if c["type"] == "landmark" else "strongest_other_ally")
			else:
				out.append("self")
		else:
			out.append("strongest_enemy_follower" if str(o.get("text", "")).to_lower().contains("an enemy follower") else "strongest_enemy")
	return out

static func _hurts_pick(x, pick) -> bool:
	match typeof(x):
		TYPE_ARRAY:
			return x.any(func(v): return _hurts_pick(v, pick))
		TYPE_DICTIONARY:
			if str(x.get("op", "")) in HARM and str(x.get("target", "chosen")) == pick:
				return true
			return x.values().any(func(v): return typeof(v) in [TYPE_ARRAY, TYPE_DICTIONARY] and _hurts_pick(v, pick))
	return false

# ---------- words ----------
const AIM_WORDS = {"self": "this unit", "weakest_other_ally": "your weakest other ally", "weakest_ally": "your weakest ally",
	"strongest_ally": "your strongest ally", "strongest_other_ally": "your strongest other ally", "strongest_enemy": "the strongest enemy",
	"strongest_enemy_follower": "the strongest enemy follower"}

# The other card's rules text as the fused card says it.
static func part_text(c, o) -> String:
	var text = str(o.get("text", ""))
	if o["type"] == "equipment" and c["type"] == "unit":
		return text.replace("When equipped:", "When summoned:").replace("Equip to an ally.", "").replace("the equipped ally", "this unit").replace("the wearer", "this unit").strip_edges()
	if o["type"] != "spell" or c["type"] == "spell" or text == "":
		return text
	var used = 0
	for a in aims(c, o):
		var re = RegEx.create_from_string("\\b([Aa]n? enemy( unit| follower)?|[Aa] unit)\\b" if a.contains("enemy") else "\\b[Aa]n? (ally|allied \\w+)( follower| unit)?\\b")
		var m = re.search(text, used if a.contains("enemy") and used > 0 and aims(c, o).count(a) > 1 else 0)
		if m == null:
			continue
		var w = AIM_WORDS[a]
		if m.get_string(0)[0] == "A":
			w = w[0].to_upper() + w.substr(1)
		text = text.substr(0, m.get_start()) + w + text.substr(m.get_end())
		used = m.get_start() + w.length()
	return ("When equipped: " if c["type"] == "equipment" else "When summoned: ") + text

const SMALL_WORDS = ["to", "the", "in", "and", "a", "an", "for", "from", "on", "with", "at", "by"]

# "Ember Hound" and "Frost Warden" make an "Ember Warden"; "Ember Hound" and "Song of Ash" an "Ember of Ash".
static func fused_name(a: String, b: String) -> String:
	if a == b:
		return "Twin " + a.trim_prefix("The ")
	var head = Array(a.trim_prefix("The ").get_slice(" of ", 0).get_slice(",", 0).split(" ", false))
	if head.size() > 1:
		head.pop_back()
	while head.size() > 1 and SMALL_WORDS.has(head.back()):
		head.pop_back()
	var of = b.find(" of ")
	var words = b.get_slice(",", 0).split(" ", false)
	var tail = b.substr(of + 1) if of > 0 else words[words.size() - 1]
	var out = "%s %s" % [" ".join(PackedStringArray(head)), tail]
	if out == a or out == b or head.back() == tail:
		return "%s %s" % [a, tail] if not a.ends_with(tail) else "%s %s" % [words[0], a]
	return out

static func _union(a, b) -> Array:
	var out = Array(a).duplicate()
	for x in b:
		if not out.has(x):
			out.append(x)
	return out
