extends RefCounted
# Deck Bonds (content kind "deck_bonds", content/base/deck_bonds.json from tools/deck_bonds.py; 2026-12-10, Thomas:
# small run-wide bonuses for building a deck around one keyword or subtype). A bond counts the cards of the run deck
# (copies count; a card's keywords include the ones its items give) that carry its "keyword", or, for a bond with
# "subtype": "*" (Kinship), the cards of each subtype separately. Every tier whose "count" is met is on (like relic
# sets). Tiers hold their abilities inline; the power for a tier is built on demand by CardDB.ability_source through
# materialize(): "<bond id>=<tier 1..>" for a keyword bond, "<bond id>=<tier>=<subtype>" for Kinship, whose texts and
# abilities fill in {subtype}, {name}, {plural} and {a_name}. Built powers carry "bond": true and weight 0.
# No state: everything is worked out from the deck. AdventureRun.encounter_config adds bonus_powers() to your powers
# when the battle froze "bonds" on (main.start_run_battle, setting "deck_bonds").

const SEP = "="
const TIER_NAMES = ["I", "II", "III", "IV", "V"]
const TIER_RARITY = ["common", "rare", "epic", "legendary", "legendary"]
const CACHE = "deck_bond_tags"
const SHOW_FROM = 2   # the run panel lists a bond once this many cards count toward it

static func _sorted_ids(db) -> Array:
	var ids = db.deck_bonds.keys()
	ids.sort()
	return ids

static func is_kin(bond) -> bool:
	return str(bond.get("subtype", "")) == "*"

# Keywords and subtypes of a deck card (items included), cached per card id.
static func tags_of(db, card_id) -> Dictionary:
	var cache = db.get_meta(CACHE) if db.has_meta(CACHE) else {}
	if cache.has(card_id):
		return cache[card_id]
	var c = {}
	if db.materialize(card_id):
		c = db.cards.get(card_id, {})
	else:
		c = db.cards.get(db.base_of(card_id), {})
	var kws = []
	for k in c.get("keywords", []):
		if not kws.has(str(k)):
			kws.append(str(k))
	var subs = []
	for s in c.get("subtypes", []):
		var sid = str(s).to_lower()
		if not subs.has(sid):
			subs.append(sid)
	var out = {"keywords": kws, "subtypes": subs}
	cache[card_id] = out
	db.set_meta(CACHE, cache)
	return out

# {"keywords": {kw: n}, "subtypes": {sub: n}} over the deck (one per copy).
static func counts(db, deck: Array) -> Dictionary:
	var kw = {}
	var sub = {}
	for id in deck:
		var t = tags_of(db, str(id))
		for k in t["keywords"]:
			kw[k] = int(kw.get(k, 0)) + 1
		for s in t["subtypes"]:
			sub[s] = int(sub.get(s, 0)) + 1
	return {"keywords": kw, "subtypes": sub}

static func power_id(bond_id, tier: int, subtype = "") -> String:
	return "%s%s%d" % [bond_id, SEP, tier] + (SEP + str(subtype) if str(subtype) != "" else "")

static func tier_name(tier: int) -> String:
	return TIER_NAMES[clamp(tier - 1, 0, TIER_NAMES.size() - 1)]

static func _subtype_words(db, sid) -> Dictionary:
	var st = db.subtypes.get(sid, {})
	var name = str(st.get("name", str(sid).capitalize()))
	var plural = str(st.get("plural", name + "s"))
	var article = "an" if "aeiou".contains(name.substr(0, 1).to_lower()) else "a"
	return {"subtype": str(sid), "name": name, "plural": plural, "a_name": "%s %s" % [article, name]}

# Every bond the deck works toward (count >= `from`): [{id, bond, name, kind ("keyword"/"subtype"), match, have,
# tier (highest tier on, 0 none), next (count of the next tier, 0 when all are on), tiers: [{count, text, power,
# active}]}], highest tier first, then most cards.
static func progress(db, deck: Array, from := 1) -> Array:
	var cnt = counts(db, deck)
	var out = []
	for bid in _sorted_ids(db):
		var b = db.deck_bonds[bid]
		if is_kin(b):
			var subs = cnt["subtypes"].keys()
			subs.sort()
			for sid in subs:
				if not db.subtypes.has(sid):
					continue
				var words = _subtype_words(db, sid)
				out.append(_entry(db, bid, b, "subtype", sid, "%s %s" % [words["name"], b.get("name", "Kinship")], int(cnt["subtypes"][sid]), words))
		else:
			var kw = str(b.get("keyword", ""))
			out.append(_entry(db, bid, b, "keyword", kw, str(b.get("name", bid)), int(cnt["keywords"].get(kw, 0)), {}))
	out = out.filter(func(e): return e["have"] >= max(1, from))
	out.sort_custom(func(a, b): return a["tier"] > b["tier"] or (a["tier"] == b["tier"] and (a["have"] > b["have"] or (a["have"] == b["have"] and a["name"] < b["name"]))))
	return out

static func _entry(db, bid, b, kind, match, name, have, words) -> Dictionary:
	var tiers = []
	var top = 0
	var next = 0
	var i = 0
	for t in b.get("tiers", []):
		i += 1
		var need = int(t.get("count", 0))
		var on = have >= need
		if on:
			top = i
		elif next == 0:
			next = need
		tiers.append({"count": need, "text": _fill(str(t.get("text", "")), words), "active": on,
			"power": power_id(bid, i, match if kind == "subtype" else "")})
	return {"id": bid if kind == "keyword" else "%s%s%s" % [bid, SEP, match], "bond": bid, "name": name, "kind": kind,
		"match": match, "have": have, "tier": top, "next": next, "tiers": tiers}

# Power ids of every tier the deck turns on.
static func bonus_powers(db, deck: Array) -> Array:
	var out = []
	for e in progress(db, deck):
		for t in e["tiers"]:
			if t["active"]:
				out.append(t["power"])
	return out

# The bonds an offered card would feed if `copies` of it joined the deck: [{name, have, after, tier_text}], where
# tier_text names the tier it would turn on ("" when it only adds to the count).
static func feeds(db, deck: Array, card_id, copies := 1) -> Array:
	var before = {}
	for e in progress(db, deck):
		before[e["id"]] = e
	var more = deck.duplicate()
	for i in range(max(1, int(copies))):
		more.append(str(card_id))
	var out = []
	for e in progress(db, more):
		var was = before.get(e["id"], {})
		var had = int(was.get("have", 0))
		if e["have"] <= had:
			continue
		var gained = ""
		if e["tier"] > int(was.get("tier", 0)):
			gained = "%s %s" % [e["name"], tier_name(e["tier"])]
		out.append({"id": e["id"], "name": e["name"], "have": had, "after": e["have"], "next": e["next"], "tier_text": gained})
	return out

# One line for the run panel: "Elusive Bond  5/7  (I)"; the hover lists every tier.
static func line(e) -> String:
	var goal = ("%d/%d" % [e["have"], e["next"]]) if e["next"] > 0 else "%d (all on)" % e["have"]
	return "%s  %s%s" % [e["name"], goal, ("  -  " + tier_name(e["tier"])) if e["tier"] > 0 else ""]

static func hover(e) -> String:
	var rows = []
	var i = 0
	for t in e["tiers"]:
		i += 1
		rows.append("%s %s (%d cards): %s" % ["ON " if t["active"] else "   ", tier_name(i), t["count"], t["text"]])
	return "%s: %d cards in your deck.\n%s" % [e["name"], e["have"], "\n".join(PackedStringArray(rows))]

# Builds the power for a bond tier id into db.powers. False for an id that names no bond tier.
static func materialize(db, id) -> bool:
	var s = str(id)
	if db.powers.has(s):
		return true
	var parts = s.split(SEP)
	if parts.size() < 2 or parts.size() > 3 or not db.deck_bonds.has(parts[0]) or not parts[1].is_valid_int():
		return false
	var b = db.deck_bonds[parts[0]]
	var tier = int(parts[1])
	var tiers = b.get("tiers", [])
	if tier < 1 or tier > tiers.size():
		return false
	var words = {}
	var name = str(b.get("name", parts[0]))
	if is_kin(b):
		if parts.size() != 3 or not db.subtypes.has(parts[2]):
			return false
		words = _subtype_words(db, parts[2])
		name = "%s %s" % [words["name"], name]
	elif parts.size() != 2:
		return false
	var t = tiers[tier - 1]
	db.powers[s] = {"id": s, "name": "%s %s" % [name, tier_name(tier)], "text": _fill(str(t.get("text", "")), words),
		"rarity": TIER_RARITY[clamp(tier - 1, 0, TIER_RARITY.size() - 1)], "abilities": _fill_any(t.get("abilities", []), words),
		"bond": true, "weight": 0}
	return true

static func _fill(text: String, words: Dictionary) -> String:
	for k in words:
		text = text.replace("{%s}" % k, str(words[k]))
	return text

static func _fill_any(v, words: Dictionary):
	if typeof(v) == TYPE_STRING:
		return _fill(v, words)
	if typeof(v) == TYPE_ARRAY:
		var a = []
		for x in v:
			a.append(_fill_any(x, words))
		return a
	if typeof(v) == TYPE_DICTIONARY:
		var d = {}
		for k in v:
			d[k] = _fill_any(v[k], words)
		return d
	return v
