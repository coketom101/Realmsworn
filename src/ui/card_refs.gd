extends RefCounted
# What a power, star power, relic, Mark, item, treasure, enemy power or card points at: the cards its effects
# create, summon or transform into, and the keywords it grants or names (Thomas, 2026-12-07: "with powers is there a
# way to see the card if it says create a x card in hand", then "same for any of the powers that have keywords").
# Cards come from the effect data (any card id in its abilities, effects, options, on_gain...), never from the text;
# condition and requirement fields are skipped, so a power that only checks for a card does not list it. A Mark or a
# constellation node that names a power is followed into that power. Keywords come from the effect data (the
# keyword a grant/add_stacks/iterate op names, an item's printed keywords) and then from the text (CardText.glossary:
# keyword names and rules words it names). Pure: tests call it without a screen. The look is ref_peek.gd.
const CardText = preload("res://src/ui/card_text.gd")
const CardDB = preload("res://src/engine/card_db.gd")

const MAX_CARDS = 6
const MAX_KEYWORDS = 4
# Fields that never hold something the power makes: names, text, who may use it, what it checks for.
const SKIP_KEYS = ["id", "name", "text", "flavor", "subtitle", "art", "image", "icon", "rarity", "champion", "champions",
	"requires", "excludes", "synergy", "synergies", "archetype", "condition", "conditions", "region", "homeland",
	"support_of", "champion_spell_of", "loot", "subtypes", "unless_in_hand", "abilities_before", "look"]
# Effect params that name a keyword (src/content/vocabulary.gd param kind "keyword"), plus an item's own list.
const KEYWORD_KEYS = ["keyword", "keywords", "with_keyword", "without_keyword", "without", "grant", "gain"]
# Glossary rules words that only name when something happens: the panel has no room to explain those.
const TIMING_WORDS = ["Round Start", "Round End", "Game Start", "Level up"]

# The thing behind an id: a card, a power (prestige tier versions too), a relic (ranked ones too), an item or a
# Mark. {} when nothing has that id. A Dictionary passes through.
static func source(db, what) -> Dictionary:
	if typeof(what) == TYPE_DICTIONARY:
		return what
	var id = str(what)
	if id == "" or db == null:
		return {}
	if db.cards.has(id):
		return db.cards[id]
	if db.items.has(id):
		return db.items[id]
	if db.marks.has(id):
		return db.marks[id]
	var s = db.ability_source(id)
	if s != null:
		return s
	# a card with items or a level ("base:x@item", "base:x^2") or a knotted spell: built on first use
	if (id.contains("@") or id.contains("^") or id.begins_with("knot:")) and db.materialize(id) and db.cards.has(id):
		return db.cards[id]
	return {}

# Card ids `what` creates, summons, transforms into or otherwise names in its effects, in order, at most MAX_CARDS.
# `skip`: ids left out (a card's own id and forms).
static func cards(db, what, skip = []) -> Array:
	var src = source(db, what)
	if src.is_empty():
		return []
	var out = []
	var seen = {}
	var own = str(src.get("id", ""))
	if own != "":
		seen[own] = true
		seen[CardDB.base_of(own)] = true
	for s in skip:
		seen[str(s)] = true
	_walk(db, src, out, seen, {}, 0)
	# a card's items count too (an item that summons a Spiderling shows the Spiderling)
	if db.cards.has(own):
		for iid in CardDB.items_on(own):
			if db.items.has(iid):
				_walk(db, db.items[iid], out, seen, {}, 1)
	return out.slice(0, MAX_CARDS)

static func _walk(db, v, out, seen, followed, depth):
	if depth > 24 or out.size() >= MAX_CARDS:
		return
	match typeof(v):
		TYPE_DICTIONARY:
			for k in v:
				if SKIP_KEYS.has(str(k)):
					continue
				_walk(db, v[k], out, seen, followed, depth + 1)
		TYPE_ARRAY:
			for e in v:
				_walk(db, e, out, seen, followed, depth + 1)
		TYPE_STRING, TYPE_STRING_NAME:
			var s = str(v)
			if not s.contains(":"):
				return
			if db.cards.has(s):
				if not seen.has(s):
					seen[s] = true
					out.append(s)
			elif not followed.has(s) and (db.powers.has(s) or db.items.has(s)):
				# a Mark's power, a star node's power, a power that hands out an item: what that one makes
				followed[s] = true
				_walk(db, db.powers[s] if db.powers.has(s) else db.items[s], out, seen, followed, depth + 1)

# Keyword explanations for `what`: [{id?, name, text}] like CardZoom.keyword_entries, at most MAX_KEYWORDS.
# Keywords its effects name come first, then keywords and rules words its text names. `skip`: keyword ids left out.
static func keywords(db, what, skip = []) -> Array:
	var src = source(db, what)
	if src.is_empty():
		return []
	var ids = []
	var texts = [str(src.get("text", ""))]
	_keyword_walk(db, src, ids, {}, 0, texts)
	var out = []
	var seen = {}
	for s in skip:
		seen[str(s)] = true
	for kw in ids:
		if seen.has(kw) or not db.keywords.has(kw):
			continue
		seen[kw] = true
		var e = db.keywords[kw].duplicate()
		e["id"] = kw
		out.append(e)
	var terms = []
	for e in CardText.glossary("\n".join(PackedStringArray(texts)), db.keywords):
		var key = str(e.get("keyword_id", e.get("name", "")))
		if seen.has(key) or TIMING_WORDS.has(str(e.get("name", ""))):
			continue
		seen[key] = true
		var entry = e.duplicate()
		if e.has("keyword_id"):
			entry["id"] = e["keyword_id"]
			out.append(entry)
		else:
			terms.append(entry)   # rules words go after the keywords
	out.append_array(terms)
	return out.slice(0, MAX_KEYWORDS)

static func _keyword_walk(db, v, ids, followed, depth, texts):
	if depth > 24:
		return
	match typeof(v):
		TYPE_DICTIONARY:
			for k in v:
				var key = str(k)
				if SKIP_KEYS.has(key):
					continue
				if KEYWORD_KEYS.has(key):
					for kw in (v[k] if typeof(v[k]) == TYPE_ARRAY else [v[k]]):
						if typeof(kw) in [TYPE_STRING, TYPE_STRING_NAME] and db.keywords.has(str(kw)) and not ids.has(str(kw)):
							ids.append(str(kw))
					continue
				_keyword_walk(db, v[k], ids, followed, depth + 1, texts)
		TYPE_ARRAY:
			for e in v:
				_keyword_walk(db, e, ids, followed, depth + 1, texts)
		TYPE_STRING, TYPE_STRING_NAME:
			var s = str(v)
			if s.contains(":") and not followed.has(s) and (db.powers.has(s) or db.items.has(s)) and not db.cards.has(s):
				followed[s] = true
				var inner = db.powers[s] if db.powers.has(s) else db.items[s]
				texts.append(str(inner.get("text", "")))   # a Mark's own text is flavour: its power's text names the keywords
				_keyword_walk(db, inner, ids, followed, depth + 1, texts)

# Both at once: {"cards": [...], "keywords": [...]}; empty lists when `what` names nothing.
static func of(db, what, skip_cards = [], skip_keywords = []) -> Dictionary:
	return {"cards": cards(db, what, skip_cards), "keywords": keywords(db, what, skip_keywords)}

static func any(refs: Dictionary) -> bool:
	return not refs.get("cards", []).is_empty() or not refs.get("keywords", []).is_empty()
