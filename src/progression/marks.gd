extends RefCounted
# Champion Marks, with no UI (docs/designs/poc_gap_list.md row 9): perks you buy once for the whole account
# (content/base/marks.json: cost in currencies) and bind to a champion's mark slot. A champion's slot opens at the
# mark's "stars" (3 for most, 6 for great marks); one mark per champion, changed freely outside an adventure.
# A bound mark adds its "power" to the champion's adventure start bonuses (Progression.start_bonuses).
# Since 2026-12-05 every champion has a mark of its own (a mark with "champion": id, tools/champion_marks.py), which
# only that champion can carry. The twelve old shared marks (no "champion") are no longer sold; a profile that
# bought one keeps it and can still bind it to any champion.
# Two slots (overhaul, Thomas 2026-12-06): every champion has a 3-star slot and a 6-star slot, each with a mark of its
# own ("stars": 3 or 6; the 6-star one stronger and pricier). slot_of(mark) says which; the old shared marks always
# go in the 3-star slot, and a save's old binding stays there.
# Profile: profile["marks"] = {"owned": [ids], "bound": {champion: id}, "bound6": {champion: id}} (JSON-safe).
const SLOTS = [3, 6]

var db
var prog   # Progression

func _init(card_db, progression):
	db = card_db
	prog = progression

func data() -> Dictionary:
	if typeof(prog.profile.get("marks")) != TYPE_DICTIONARY:
		prog.profile["marks"] = {"owned": [], "bound": {}}
	var m = prog.profile["marks"]
	if typeof(m.get("owned")) != TYPE_ARRAY:
		m["owned"] = []
	if typeof(m.get("bound")) != TYPE_DICTIONARY:
		m["bound"] = {}
	if typeof(m.get("bound6")) != TYPE_DICTIONARY:
		m["bound6"] = {}
	return m

# Which slot a mark goes in: 6 for a champion's own 6-star mark, else 3 (shared marks included).
func slot_of(id) -> int:
	if not db.marks.has(id):
		return 3
	return 6 if str(db.marks[id].get("champion", "")) != "" and int(db.marks[id].get("stars", 3)) >= 6 else 3

func _book(slot) -> Dictionary:
	return data()["bound6"] if int(slot) == 6 else data()["bound"]

# The list and the champions' own marks are worked out once per content (every champion card on a list asks, and
# sorting 500 marks each time made the Marks tab and the champion lists slow, 2026-12-08).
static var _index_for = [null, -1, null, -1, [], {}]   # [marks, size, powers, size, ids, "champ|slot" -> own mark]

func _index():
	if not is_same(_index_for[0], db.marks) or _index_for[1] != db.marks.size() or not is_same(_index_for[2], db.powers) or _index_for[3] != db.powers.size():
		var keyed = []
		for id in db.marks:
			if db.powers.has(db.marks[id].get("power", "")):
				keyed.append([int(db.marks[id].get("stars", 3)), str(db.marks[id]["name"]), id])
		keyed.sort()
		var list = keyed.map(func(k): return k[2])
		var own = {}
		for id in list:
			var key = "%s|%d" % [str(db.marks[id].get("champion", "")), slot_of(id)]
			if not own.has(key):
				own[key] = id
		_index_for = [db.marks, db.marks.size(), db.powers, db.powers.size(), list, own]
	return _index_for

func ids() -> Array:
	return _index()[4].duplicate()

# The champion's own mark for a slot ("" when it has none).
func own_mark(champ_id, slot = 3) -> String:
	if str(champ_id) == "":
		for id in ids():
			if str(db.marks[id].get("champion", "")) == champ_id and slot_of(id) == int(slot):
				return id
		return ""
	return str(_index()[5].get("%s|%d" % [champ_id, int(slot)], ""))

# Shared marks are sold no more: only the ones this profile already owns are listed.
func is_shared(id) -> bool:
	return db.marks.has(id) and str(db.marks[id].get("champion", "")) == ""

# The marks a champion can choose from for a slot: its own first, then (3-star slot) shared marks bought before.
func ids_for(champ_id, slot = 3) -> Array:
	var out = []
	var own = own_mark(champ_id, slot)
	if own != "":
		out.append(own)
	if int(slot) == 3 and not data()["owned"].is_empty():
		for id in ids():
			if is_shared(id) and data()["owned"].has(id):
				out.append(id)
	return out

func owned(id) -> bool:
	return prog.profile.get("sandbox", false) or data()["owned"].has(id)

func bound(champ_id, slot = 3) -> String:
	var id = str(_book(slot).get(champ_id, ""))
	return id if db.marks.has(id) else ""

# The lowest star count any of the champion's marks for a slot needs (any mark when no champion is named): below it
# the champion has no such slot yet. The 6-star slot opens at 6 stars.
func slot_stars(champ_id = "", slot = 3) -> int:
	if int(slot) == 6:
		return 6
	var lo = 99
	for id in (ids_for(champ_id) if champ_id != "" else ids().filter(func(x): return slot_of(x) == 3)):
		lo = min(lo, int(db.marks[id].get("stars", 3)))
	return lo if lo < 99 else 3

func why_cannot_buy(id) -> String:
	if not db.marks.has(id):
		return "No such mark."
	if owned(id):
		return "Already yours."
	if is_shared(id):
		return "Shared marks are no longer sold."
	var cost = db.marks[id].get("cost", {})
	for k in cost:
		if prog.currency(k) < int(cost[k]):
			return "Not enough %s." % k.replace("_", " ")
	return ""

func buy(id) -> bool:
	if why_cannot_buy(id) != "":
		return false
	var cost = db.marks[id].get("cost", {})
	for k in cost:
		prog.add_currency(k, -int(cost[k]))
	data()["owned"].append(id)
	return true

func why_cannot_bind(champ_id, id) -> String:
	if not db.marks.has(id):
		return "No such mark."
	if not owned(id):
		return "Buy this mark first."
	var only = str(db.marks[id].get("champion", ""))
	if only != "" and only != champ_id:
		return "Only %s can carry this mark." % db.champions.get(only, {}).get("name", "its champion")
	var need = int(db.marks[id].get("stars", 3))
	if prog.stars(champ_id) < need:
		return "Needs %d stars." % need
	return ""

func bind(champ_id, id) -> bool:
	if why_cannot_bind(champ_id, id) != "":
		return false
	_book(slot_of(id))[champ_id] = id
	return true

# Like why_cannot_bind, for a mark already bound (stars dropped, or a champion mark on someone else's slot).
func why_cannot_bind_owned(champ_id, id) -> String:
	var only = str(db.marks[id].get("champion", ""))
	if only != "" and only != champ_id:
		return "not this champion's mark"
	if prog.stars(champ_id) < int(db.marks[id].get("stars", 3)):
		return "needs stars"
	return ""

func unbind(champ_id, slot = 3):
	_book(slot).erase(champ_id)

# The power a champion's mark in a slot adds to its adventures ("" when none, or the champion lost the stars for it).
func power_for(champ_id, slot = 3) -> String:
	var id = bound(champ_id, slot)
	if id == "" or why_cannot_bind_owned(champ_id, id) != "":
		return ""
	if int(slot) == 6 and slot_of(id) != 6:
		return ""
	return str(db.marks[id]["power"])

# Every mark power a champion carries into an adventure (3-star slot, then 6-star slot).
func powers_for(champ_id) -> Array:
	var out = []
	for slot in SLOTS:
		var pw = power_for(champ_id, slot)
		if pw != "" and not out.has(pw):
			out.append(pw)
	return out
