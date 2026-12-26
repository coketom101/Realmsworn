extends RefCounted
# Which cards work together: what one card asks for ("when you cast a spell", "your Soldiers", "for each Roar") and
# another one brings. The hand uses it to light up a picked-up card's partners (src/ui/drama/living_hand.gd).
#   brings(db, id) / asks(db, id)   tags such as "spell", "sub:soldier", "kw:barrier", "op:heal", "counter:roar",
#                                   "card:base:veyra", "dies"
#   fit(db, a, b)                   one brings what the other asks for
# Read from the cards' effect data, never from their text. What nearly every card brings (a unit) is no reason.
# Pure; worked out once a card (kept on the database).
const CardDB = preload("res://src/engine/card_db.gd")
const CardRefs = preload("res://src/ui/card_refs.gd")

# What has to happen for a trigger to go off, as tags any one of which will do.
const TRIGGER = {"spell_cast": ["spell"], "ally_equipped": ["equipment"], "ally_countdown_completes": ["landmark"], "landmark_destroyed": ["landmark"],
	"ally_dies": ["dies"], "ally_survives_damage": ["hurts"], "ally_summoned": ["op:summon", "op:revive", "op:create_copy", "op:recruit"], "card_discarded": ["op:discard"], "you_heal": ["op:heal", "op:drain", "kw:lifesteal", "kw:regeneration"],
	"nexus_overheals": ["op:heal", "op:drain", "kw:lifesteal"], "foreseen": ["op:foresee"], "enemy_frostbitten": ["op:frostbite"], "card_created": ["op:create", "op:conjure"],
	"ally_forged": ["op:forge"], "ally_grafted": ["op:graft"], "you_steal": ["op:steal_card", "op:steal_unit"], "you_capture": ["op:capture"],
	"ally_wins_duel": ["op:duel"], "ally_barrier_breaks": ["kw:barrier"], "ally_refuses_death": ["kw:deathless"], "balloon_pops": ["op:balloon"],
	"card_shuffled_in": ["op:shuffle_into_deck"], "enemy_discards": ["op:discard_enemy"], "ally_blocks": ["kw:challenger"], "ally_recurs": ["op:recur"],
	"snare_sprung": ["op:set_snare"], "you_invert": ["op:invert"], "hex_bursts": ["op:hex"], "ultimate_used": ["op:charge_ultimate"], "nexus_strikes_unit": ["op:arm_nexus"]}
# The engine's own counters: what makes them go up.
const COUNTER = {"spells_cast": ["spell"], "spells_cast_round": ["spell"], "countdowns_completed": ["landmark"], "allies_died": ["dies"], "cards_discarded": ["op:discard"],
	"grafts": ["op:graft"], "allies_equipped": ["equipment"], "units_captured": ["op:capture"], "duels_won": ["op:duel"], "cards_tossed": ["op:toss"],
	"cards_stolen": ["op:steal_card"], "units_stolen": ["op:steal_unit"], "cards_created": ["op:create", "op:conjure"], "allies_survived_damage": ["hurts"], "ultimates": ["op:charge_ultimate"]}
const OWN_SIDE = ["self", "all_allies", "other_allies", "all_units", "strongest_ally", "weakest_ally", "weakest_other_ally", "strongest_other_ally"]
# Effects that need something to work on.
const OP_ASKS = {"advance_countdown": ["landmark"], "revive": ["dies"], "copy_landmark": ["landmark"]}
const GONE_SOON = ["ephemeral", "last_breath", "fleeting"]

static func _bare(kw) -> String:
	return str(kw).get_slice(":", 1) if str(kw).begins_with("base:") else str(kw)

static func brings(db, id) -> Dictionary:
	return _read(db, id)["brings"]

static func asks(db, id) -> Dictionary:
	return _read(db, id)["asks"]

static func fit(db, a, b) -> bool:
	return _meet(brings(db, a), asks(db, b)) or _meet(brings(db, b), asks(db, a))

static func _meet(have: Dictionary, want: Dictionary) -> bool:
	for t in want:
		if have.has(t):
			return true
	return false

static func _read(db, id) -> Dictionary:
	var base = db.base_of(str(id))
	var kept = db.get_meta("partner_tags") if db.has_meta("partner_tags") else {}
	if kept.has(base):
		return kept[base]
	var c = db.cards.get(base, {})
	var out = {"brings": {}, "asks": {}}
	if not c.is_empty():
		_own(db, base, c, out["brings"])
		for made in CardRefs.cards(db, c):   # what it makes comes with it
			_own(db, made, db.cards[made], out["brings"])
		_walk(db, c.get("abilities", []), out)
		_walk(db, c.get("effects", []), out)
		_walk(db, c.get("level_up", {}), out)
		for key in ["champion_spell_of", "support_of"]:   # a champion's own cards
			var champ = db.champions.get(str(c.get(key, "")), {})
			if not champ.is_empty():
				out["asks"]["card:" + db.champion_root(champ["card"])] = true
	kept[base] = out
	db.set_meta("partner_tags", kept)
	return out

# The same for a power (a star power): what it asks for and what it brings.
static func of_power(db, power_id) -> Dictionary:
	var out = {"brings": {}, "asks": {}}
	var pw = db.powers.get(str(power_id), {})
	if not pw.is_empty():
		for made in CardRefs.cards(db, pw):
			_own(db, made, db.cards[made], out["brings"])
		_walk(db, pw.get("abilities", []), out)
	return out

static func _own(db, id: String, c: Dictionary, tags: Dictionary):
	tags["card:" + (db.champion_root(id) if c.get("champion", false) else id)] = true
	if c.get("type", "") != "unit":
		tags[str(c.get("type", ""))] = true
	for s in c.get("subtypes", []):
		tags["sub:" + str(s)] = true
	for k in c.get("keywords", []):
		tags["kw:" + _bare(k)] = true
		if GONE_SOON.has(_bare(k)):
			tags["dies"] = true
	for a in c.get("abilities", []):
		if a is Dictionary and str(a.get("trigger", "")) == "on_death":
			tags["dies"] = true

static func _count(counter, want: Dictionary):
	for t in COUNTER.get(str(counter), ["counter:" + str(counter)]):
		want[t] = true

static func _walk(db, x, out):
	if x is Array:
		for y in x:
			_walk(db, y, out)
		return
	if not x is Dictionary:
		return
	var want = out["asks"]
	for t in TRIGGER.get(str(x.get("trigger", "")), []):
		want[t] = true
	var what = str(x.get("type", ""))
	match what:
		"event_card_subtype", "event_unit_subtype": want["sub:" + str(x.get("subtype", ""))] = true
		"event_unit_has_keyword", "event_unit_has_stacks": want["kw:" + _bare(x.get("keyword", ""))] = true
		"event_card_type":
			if str(x.get("card_type", "")) != "unit":
				want[str(x.get("card_type", ""))] = true
		"event_card_is", "champion_on_board":
			var id = str(x.get("card", ""))
			if db.cards.has(id):
				want["card:" + (db.champion_root(id) if db.cards[id].get("champion", false) else id)] = true
		"counter_at_least": _count(x.get("counter", ""), want)
	if x.has("op") and not what in ["compare"]:
		var op = str(x["op"])
		var tags = out["brings"]
		tags["op:" + op + ("_enemy" if op == "discard" and str(x.get("side", "")) == "enemy" else "")] = true
		if op == "damage" and OWN_SIDE.has(str(x.get("target", ""))):
			tags["hurts"] = true
		if x.has("count_as"):
			tags["counter:" + str(x["count_as"])] = true
		if op == "add_counter":
			tags["counter:" + str(x.get("counter", ""))] = true
		elif op in ["grant_keyword", "add_stacks"] and x.has("keyword"):
			tags["kw:" + _bare(x["keyword"])] = true
		for t in OP_ASKS.get(op, []):
			want[t] = true
	elif x.has("counter") and what == "":   # a number read from a counter
		_count(x["counter"], want)
	if x.has("with_subtype"):
		want["sub:" + str(x["with_subtype"])] = true
	if x.has("with_keyword"):
		want["kw:" + _bare(x["with_keyword"])] = true
	for k in x:
		if x[k] is Dictionary or x[k] is Array:
			_walk(db, x[k], out)
