extends RefCounted
# Every form of a card in level order, for the full card view (src/ui/card_zoom.gd): a champion's base card, each
# level-up form (one per level path) and its final forms. Pure data (tested in tests/suites/card_zoom.gd).
#   chain(db, any form id) -> [{"id", "level", "path", "how"}]
#     level  1 for the card you play, 2 after one level-up, 3 for the final form
#     path   the level path's name when the form is one branch of a choice ("" otherwise)
#     how    what the form before must do to become this one ("Kills by this unit reaches 2."), "" for level 1
# A card that never levels (and is no form of one) gives a chain of one entry.
const CardDB = preload("res://src/engine/card_db.gd")
const CardView = preload("res://src/ui/card_view.gd")
const ChampionGuide = preload("res://src/content/champion_guide.gd")

const MAX_FORMS = 12

# The card a player plays (the first form) for any form id; ids with items or hand changes use their base card.
static func root_of(db, card_id) -> String:
	var id = plain_id(db, card_id)
	var parents = _parents(db)
	var seen = {}
	while parents.has(id) and not seen.has(id):
		seen[id] = true
		id = parents[id]
	return id

# "base:kael@whetstone~c,p,h" -> "base:kael" (when the base card exists).
static func plain_id(db, card_id) -> String:
	var id = str(card_id)
	if db.has_method("strip_mods"):
		id = str(db.strip_mods(id))
	if db.has_method("base_of"):
		id = str(db.base_of(id))
	return id

static func chain(db, card_id) -> Array:
	var root = root_of(db, card_id)
	if not db.cards.has(root):
		return []
	var out = [{"id": root, "level": 1, "path": "", "how": ""}]
	var seen = {root: true}
	var at = 0
	while at < out.size() and out.size() < MAX_FORMS:
		var from = out[at]
		var card = db.cards[from["id"]]
		var rule = card.get("level_up", {})
		var into = str(rule.get("into", "")) if typeof(rule) == TYPE_DICTIONARY else ""
		if into != "" and db.cards.has(into) and not seen.has(into):
			seen[into] = true
			out.append({"id": into, "level": int(from["level"]) + 1, "path": from["path"], "how": ChampionGuide.level_up_text(card)})
		for path in card.get("level_paths", []):
			var f = str(path.get("into", ""))
			if f == "" or not db.cards.has(f) or seen.has(f):
				continue
			seen[f] = true
			var words = CardView.counter_text(str(path.get("counter", "")))
			var how = "%s: %d." % [words.left(1).to_upper() + words.substr(1), int(path.get("at_least", 1))]
			if str(path.get("requires_power", "")) != "":
				var pw = db.powers.get(path["requires_power"], {})
				how += " Needs %s." % str(pw.get("name", path["requires_power"]))
			out.append({"id": f, "level": int(from["level"]) + 1, "path": CardView.path_name(path), "how": how})
		at += 1
	return out

# The forms of `card_id`'s chain sorted by level (a branch's own forms stay together within a level).
static func by_level(list: Array) -> Array:
	var out = list.duplicate()
	out.sort_custom(func(a, b): return int(a["level"]) < int(b["level"]))
	return out

# A short heading for a form: "LEVEL 1", "LEVEL 2 · Apex Hunter".
static func label(form) -> String:
	var t = "LEVEL %d" % int(form.get("level", 1))
	if str(form.get("path", "")) != "":
		t += " · " + str(form["path"])
	return t

# form id -> the form it levels up from (built once per database).
static var _parent_cache = {}
static var _parent_db = null
static var _parent_size = -1

static func _parents(db) -> Dictionary:
	if is_same(_parent_db, db) and _parent_size == db.cards.size():
		return _parent_cache
	var parent = {}
	# Forms reached from a champion's own card belong to that chain first (Oren's masks and Rosalind's stances
	# share forms that other cards also turn into).
	for champ in db.champions:
		var start = str(db.champions[champ].get("card", ""))
		var queue = [start]
		var at = 0
		while at < queue.size() and at < 50:
			var c = db.cards.get(queue[at], {})
			for form in CardDB.level_forms(c):
				if form != "" and form != start and not parent.has(form) and db.cards.has(form):
					parent[form] = queue[at]
					queue.append(form)
			at += 1
	for id in db.cards:
		var c = db.cards[id]
		if not c.has("level_up") and not c.has("level_paths"):
			continue
		for form in CardDB.level_forms(c):
			if form != "" and form != id and not parent.has(form):
				parent[form] = id
	_parent_db = db
	_parent_size = db.cards.size()
	_parent_cache = parent
	return parent
