extends RefCounted
# Turns ability and effect data into readable text for previews and generated card text.
const Vocab = preload("res://src/content/vocabulary.gd")

static func value(db, v) -> String:
	if typeof(v) in [TYPE_INT, TYPE_FLOAT]:
		return str(int(v))
	if typeof(v) != TYPE_DICTIONARY:
		return "?"
	if v.has("counter"):
		return "[%s%s]" % [v["counter"], " this adventure" if v.get("scope", "") == "adventure" else ""]
	if v.has("count"):
		return "[number of %s]" % str(v["count"]).replace("_", " ")
	if v.has("stat"):
		return "[%s of %s]" % [v["stat"], Vocab.TARGETS.get(v.get("of", "event_unit"), "?")]
	if v.has("subtype_count"):
		return "[number of %s %s]" % [_subtype_name(db, v["subtype_count"]), SUBTYPE_PLACES.get(str(v.get("in", "board")), "allies")]
	if v.has("region_count"):
		return "[number of %s cards %s]" % [str(v["region_count"]), SUBTYPE_PLACES.get(str(v.get("in", "board")), "allies")]
	if v.has("round"):
		return "[round number]"
	if v.has("countdown"):
		return "[my countdown]"
	if v.has("counter_steps"):
		return "[steps of %s %s passed]" % [str(v.get("every", 1)), str(v["counter_steps"]).replace("_", " ")]
	if v.has("hand_distinct"):
		return "[different %s in hand]" % _subtype_name(db, v["hand_distinct"])
	if v.has("stacks"):
		var kw = _kw_name(db, v["stacks"])
		return "[%s on %s]" % [kw, Vocab.TARGETS.get(v.get("of", "self"), "?")]
	if v.has("copies_in_deck"):
		return "[copies of %s in your deck]" % (db.cards[v["copies_in_deck"]]["name"] if db.cards.has(v["copies_in_deck"]) else _extra("cards", v["copies_in_deck"]))
	if v.has("nexus_power"):
		return "[your Nexus's Power]"
	if v.has("purse"):
		return "[gold in your purse]"
	if v.has("other_throne"):
		return "[your other throne's health]"
	if v.has("spent"):
		return "[N spent]"
	if v.has("event_cost"):
		return "[cost of that card]"
	if v.has("nexus"):
		return "[%s Nexus health]" % ("your" if v["nexus"] == "own" else "enemy")
	if v.has("nexus_max"):
		return "[%s Nexus maximum]" % ("your" if v["nexus_max"] == "own" else "enemy")
	if v.has("event_amount"):
		return "[that amount]"
	var symbols = {"add": " + ", "mul": " x ", "sub": " - ", "div": " / ", "mod": " mod "}
	for op in symbols:
		if v.has(op):
			var parts = []
			for x in v[op]:
				parts.append(value(db, x))
			return "(" + symbols[op].join(PackedStringArray(parts)) + ")"
	for op in ["min", "max", "random"]:
		if v.has(op):
			var parts = []
			for x in v[op]:
				parts.append(value(db, x))
			return "%s(%s)" % [{"min": "lowest of", "max": "highest of", "random": "random from"}[op], ", ".join(PackedStringArray(parts))]
	return "?"

# Names of entries the game has not loaded yet (the studio's unsaved cards, items and keywords): kind -> {id: name}.
# The studio refreshes it as it draws; anything the db knows wins.
static var extra_names = {}

static func _card_name(db, id):
	return db.cards[id]["name"] if db.cards.has(id) else _extra("cards", id)

static func _extra(kind, id) -> String:
	return str(extra_names.get(kind, {}).get(id, id))

static func _kw_name(db, id) -> String:
	return db.keywords[id]["name"] if db.keywords.has(id) else _extra("keywords", id)

# How a subtype count names its place (Effects.subtype_count "in").
const SUBTYPE_PLACES = {"board": "allies", "enemies": "enemies", "landmarks": "landmarks", "hand": "cards in hand", "deck": "cards in deck", "dead": "allies that died"}

static func _subtype_name(db, sub) -> String:
	var e = db.subtypes.get(str(sub), {}) if db != null else {}
	return str(e.get("name", str(sub).replace("_", " ")))

# Which hand cards an effect changes: Vocab.HAND_CARDS, or "hand_subtype:<id>" (the cards of that subtype).
static func hand(db, v) -> String:
	if str(v).begins_with("hand_subtype:"):
		return "the %s cards in your hand" % _subtype_name(db, str(v).get_slice(":", 1))
	return Vocab.HAND_CARDS.get(v, "?")

static func effect(db, e) -> String:
	if not Vocab.OPS.has(e.get("op", "")):
		return "(unknown effect)"
	var text = Vocab.OPS[e["op"]]["text"]
	var params = Vocab.OPS[e["op"]]["params"]
	for name in params:
		var kind = params[name]
		var shown = ""
		var v = e.get(name, null)
		match kind:
			"value":
				shown = value(db, v if v != null else (1 if name in ["count", "times"] else 0))
				if name == "count" and v == null:
					shown = "a"
			"target":
				shown = Vocab.TARGETS.get(v, "?")
				var only = str(e.get("with_keyword", ""))
				if only != "":
					shown += " with " + _kw_name(db, only)
			"keyword":
				shown = _kw_name(db, v)
			"card", "unit_card", "board_card":
				shown = _card_name(db, v)
			"hand":
				shown = hand(db, v)
			"pick":
				shown = Vocab.PICKS.get(v if v != null else "cheapest", "?")
			"zone":
				shown = Vocab.ZONES.get(v if v != null else "deck", "?")
			"rarity":
				shown = str(v if v != null else "common")
			"season":
				shown = str(v if v != null else "spring").capitalize()
			"knot_pick":
				shown = Vocab.KNOT_PICKS.get(v if v != null else "cheapest", "?")
			"equip_pick":
				shown = Vocab.EQUIP_PICKS.get(v if v != null else "costliest", "?")
			"rewrite":
				shown = Vocab.REWRITES.get(v if v != null else "any", "?")
			"unequip_into":
				shown = Vocab.UNEQUIP_INTO.get(v if v != null else "hand", "?")
			"summon_side":
				shown = "" if v == null or v == "own" else "for " + Vocab.SUMMON_SIDES.get(v, "?")
			"item":
				shown = (db.items[v]["name"] if db.items.has(v) else _extra("items", v))
			"power":
				var src = db.ability_source(v) if v != null else null
				shown = src["name"] if src != null else str(v)
			"bool":
				shown = ""
			"duration":
				shown = "this round" if v == "round" or (v == null and e["op"] == "buff") else ""
			"side":
				shown = "your" if v == "own" or (v == null and e["op"] in ["draw", "discard", "shuffle_into_deck"]) else "the enemy's"
			"until":
				shown = "until Round End" if v == "round_end" else ""
			"effects":
				shown = effects(db, v if v != null else [])
			"options":
				var opts = []
				for o in (v if v != null else []):
					opts.append(effects(db, o))
				shown = " OR ".join(PackedStringArray(opts))
			_:
				shown = str(v) if v != null else ""
		text = text.replace("{%s}" % name, shown)
	if e["op"] == "draw":
		var n = value(db, e.get("amount", 1))
		if e.has("card"):
			text = "Draw %s %s from %s deck" % [n, _card_name(db, e["card"]), "the enemy's" if e.get("side", "own") == "enemy" else "your"]
		elif e.get("side", "own") == "enemy":
			text = "Your opponent draws %s" % n
		elif e.get("champion", false):
			text = "Draw %s champion%s from your deck" % [n, "" if n == "1" else "s"]
		else:
			text = "Draw %s" % n
	if e["op"] == "reduce_cost":
		if e.has("card"):
			text = "Reduce the cost of %s in your hand by %s" % [_card_name(db, e["card"]), value(db, e.get("amount", 1))]
		if e.get("deck", false):
			text += " (and in your deck)"
	if e.get("everywhere", false) and e["op"] in ["buff", "grant_keyword", "add_stacks"]:
		text += " Everywhere" + (" for the rest of the adventure" if e.get("scope", "game") == "adventure" else "")
	if e["op"] == "conjure" and e.has("max_cost"):
		text = text.replace(" cards to", " cards costing %s or less to" % value(db, e["max_cost"]))
	while text.contains("  "):
		text = text.replace("  ", " ")
	text = text.strip_edges()
	var conds = e.get("conditions", [])
	if not conds.is_empty():
		text = "If %s: %s" % [conditions(db, conds), text]
	return text

static func effects(db, list) -> String:
	var out = []
	for e in list:
		out.append(effect(db, e))
	return ". ".join(PackedStringArray(out))

static func condition(db, c) -> String:
	if not Vocab.CONDITIONS.has(c.get("type", "")):
		return "(unknown condition)"
	var text = Vocab.CONDITIONS[c["type"]]["text"]
	for name in Vocab.CONDITIONS[c["type"]]["params"]:
		var kind = Vocab.CONDITIONS[c["type"]]["params"][name]
		var v = c.get(name, null)
		var shown = str(v) if v != null else ""
		match kind:
			"value":
				shown = value(db, v)
			"keyword":
				shown = _kw_name(db, v)
			"card":
				shown = _card_name(db, v) if v != null else "any"
			"compare":
				shown = str(v) if v != null else ">="
			"condition":
				shown = condition(db, v if v != null else {})
			"conditions":
				var parts = []
				for sub in (v if v != null else []):
					parts.append(condition(db, sub))
				shown = " or ".join(PackedStringArray(parts))
		text = text.replace("{%s}" % name, shown)
	return text

static func conditions(db, list) -> String:
	var out = []
	for c in list:
		out.append(condition(db, c))
	return " and ".join(PackedStringArray(out))

static func ability(db, a) -> String:
	var text = Vocab.TRIGGERS.get(a.get("trigger", ""), "?")
	if not a.get("conditions", []).is_empty():
		text += ", if " + conditions(db, a["conditions"])
	text += ": " + effects(db, a.get("effects", [])) + "."
	var limits = []
	for key in a.get("restriction", {}):
		limits.append("%d %s" % [int(a["restriction"][key]), Vocab.RESTRICTIONS.get(key, key)])
	if not limits.is_empty():
		text += " (" + ", ".join(PackedStringArray(limits)) + ")"
	return text

# Rules text for a whole card or power: abilities and spell effects.
static func entry_text(db, entry) -> String:
	if entry.has("applies_to"):
		return item_text(db, entry)
	var lines = []
	if entry.has("effects"):
		lines.append(effects(db, entry["effects"]) + ".")
	for a in entry.get("abilities", []):
		lines.append(ability(db, a))
	return "\n".join(PackedStringArray(lines))

# Rules text for a card item: stat changes, keywords, then extra effects and abilities.
static func item_text(db, it) -> String:
	var parts = []
	var p = int(it.get("power", 0))
	var h = int(it.get("health", 0))
	if p != 0 or h != 0:
		parts.append("%s%d|%s%d." % ["+" if p >= 0 else "", p, "+" if h >= 0 else "", h])
	var cost = int(it.get("cost", 0))
	if cost != 0:
		parts.append("Costs %d %s." % [abs(cost), "less" if cost < 0 else "more"])
	var cd = int(it.get("countdown", 0))
	if cd != 0:
		parts.append("Countdown %d %s." % [abs(cd), "less" if cd < 0 else "more"])
	var kws = []
	for kw in it.get("keywords", []):
		kws.append(_kw_name(db, kw))
	if not kws.is_empty():
		parts.append(", ".join(PackedStringArray(kws)) + ".")
	if it.get("cast_again", false):
		parts.append("The spell happens twice.")
	if it.has("effects") and not it["effects"].is_empty():
		parts.append("Also: " + effects(db, it["effects"]) + ".")
	for a in it.get("abilities", []):
		parts.append(ability(db, a))
	return " ".join(PackedStringArray(parts))
