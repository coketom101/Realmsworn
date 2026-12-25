extends RefCounted
# Star sets (Thomas, 2026-12-24): every champion has three sets of six star powers and five bonus stars, each with its
# own changes to the starting deck. Set 1 is the constellation the champion always had; sets 2 and 3 are constellations
# written by tools/star_sets.py. A set's constellation carries:
#
#   set     2 or 3
#   shares  the constellation whose unlocked stars it uses: a star lit once is lit in all three sets
#   focus   the synergy bucket the set plays towards (rewards and shops lean to it)
#   text    one line about how it plays
#   deck    {"out": {card: copies}, "in": {card: copies}}: what it changes in the champion's starting deck
#
# Which set a champion plays is profile["active_constellation"] (ProgressionCore.active_constellation), chosen outside an
# adventure. Its battle effect is the painting "set_<pack>--<champion>_<set>", when there is one.

# The constellation whose record holds this one's unlocked stars.
static func home(db, const_id) -> String:
	return str(db.constellations.get(const_id, {}).get("shares", const_id))

# 1 for a champion's own constellation, 2 and 3 for its spare sets, 0 for any other variant (the studio's, Veyra's old one).
static func number(db, const_id) -> int:
	var c = db.constellations.get(const_id, {})
	return int(c.get("set", 1 if c.get("default", false) else 0))

# A champion's constellations in the order they are offered: its own, the spare sets, then other variants.
static func in_order(db, ids: Array) -> Array:
	var out = ids.duplicate()
	out.sort_custom(func(a, b): return [_place(db, a), str(a)] < [_place(db, b), str(b)])
	return out

static func _place(db, const_id) -> int:
	var n = number(db, const_id)
	return n if n > 0 else 99

# A deck list with a set's changes: the last copies of what it takes out go, its own cards come at the end.
static func change(cards: Array, deck: Dictionary) -> Array:
	var out = cards.duplicate()
	for id in deck.get("out", {}):
		for i in range(int(deck["out"][id])):
			var at = out.rfind(id)
			if at >= 0:
				out.remove_at(at)
	for id in deck.get("in", {}):
		for i in range(int(deck["in"][id])):
			out.append(id)
	return out

# The starting deck of a champion with this constellation ([] when it has none).
static func deck_list(db, champ_id, const_id) -> Array:
	var deck = str(db.champions.get(champ_id, {}).get("starter_deck", ""))
	if not db.decks.has(deck):
		return []
	var c = db.constellations.get(const_id, {})
	var list = db.deck_list(deck)
	return change(list, c["deck"]) if c.has("deck") and c.get("champion", "") == champ_id else list

# What a run keeps of the set it was started with (Progression.start_bonuses "star_set"), {} for the champion's own.
static func for_run(db, const_id) -> Dictionary:
	var c = db.constellations.get(const_id, {})
	return {"id": const_id, "set": int(c["set"]), "focus": str(c.get("focus", ""))} if c.has("set") else {}

# The battle effects a run's champions wear for their spare sets: {champion card: painted element}. "star_set2" is the
# second champion's (src/adventure/pair_run.gd).
static func worn(db, state) -> Dictionary:
	var out = {}
	for key in ["star_set", "star_set2"]:
		var c = db.constellations.get(str(state.get(key, {}).get("id", "")), {})
		if c.has("set"):
			var champ = str(c.get("champion", ""))
			out[str(db.champions.get(champ, {}).get("card", ""))] = effect_id(champ, int(c["set"]))
	return out

static func effect_id(champ_id, set) -> String:
	return "set_%s_%d" % [str(champ_id).replace(":champ_", "--"), set]

# [[card id, copies], ...] of one side of a set's deck change, content cards only.
static func moved(db, const_id, side: String) -> Array:
	var list = db.constellations.get(const_id, {}).get("deck", {}).get(side, {})
	return list.keys().filter(func(id): return db.cards.has(id)).map(func(id): return [id, int(list[id])])
