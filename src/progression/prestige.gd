extends RefCounted
# Champion prestige (2026-12-07, Thomas: "start back at 0 star powers once all star powers are upgraded, become even
# more bonkers, bronze silver gold and diamond, four tiers of power making the ultimate champion"). Design doc:
# docs/designs/champion_prestige.md.
#
# A champion whose six stars and five bonus stars are all lit can prestige to the next tier (1 Bronze, 2 Silver,
# 3 Gold, 4 Diamond). The tier's star count starts at 0, but every power already earned stays on: a star that is not
# yet bought at the new tier keeps its previous tier's version. Buying it at the tier swaps in the tier version.
#
# Tier versions are derived content, built on demand like relic ranks: the id of a power or item plus "^<tier>"
# ("base:star_veyra_1^3"). Content ids cannot contain "^", so they never clash. A tier version is the champion's
# own star (or bonus star item, bonus power, Mark, signature item) with the tier's rule on top:
#   - numbers that help the player grow by the tier's "scale" (damage and drain aimed at enemies, heals and buffs on
#     your side, debuffs on enemies, stacks, Forge, Countdown, spell mana, gold, keyword rules, Nexus swell);
#   - triggered abilities go off "fires" times (each copy has its own use limits), except draws and cards made in
#     hand (Thomas's rules: triggered draws stay once a round, no hand clog) and one-off changes (transform, echo,
#     choices, win_game, gaining or losing powers);
#   - from Gold, summons and revives bring "extra_copies" more units;
#   - slot extras by star: 2-star Bronze +1 mana gem, Silver +1 spell mana each Round Start; 4-star Gold draws the
#     champion and makes it cost 1 less; 6-star Diamond starts the game with the champion on the board, levelled once.
# Numbers that could hurt the player (damage to your own units, costs, counters) are never scaled, so a tier version
# is never weaker than the star it comes from.
const Recruits = preload("res://src/adventure/recruits.gd")   # recruited elites' items share the "^" ids
const SEP = "^"
const NONE = 0
const MAX_TIER = 4
const KEYS = ["normal", "bronze", "silver", "gold", "diamond"]
const NAMES = ["Normal", "Bronze", "Silver", "Gold", "Diamond"]

const DEFAULT_RULES = {
	"scale": [1.0, 2.0, 3.0, 5.0, 6.0],
	"fires": [1, 1, 2, 2, 3],
	"extra_copies": [0, 0, 0, 1, 1],
	# star and bonus star prices at each tier: the node's normal price times this (rounded up)
	"cost_mult": [1.0, 1.5, 2.0, 3.0, 4.0],
	# Bounty Star: rerolls added per tier, shop discount added per tier (percent, capped)
	"bounty_rerolls": [0, 1, 2, 3, 4],
	"shop_discount_step": 10,
	"shop_discount_max": 65,
	# rewards of a prestige adventure: the normal win/loss rewards times this; plus nova crystals per Nightmare win
	"reward_mult": [1.0, 1.5, 2.0, 2.5, 3.0],
	"nightmare_nova": [0, 1, 1, 1, 1],
}

# Effect fields that grow with the tier, by op ("+" = only when the effect helps you; see _helps).
const SCALED = {
	"damage": ["amount"], "drain": ["amount"], "heal": ["amount"], "buff": ["power", "health"],
	"buff_hand": ["power", "health"], "add_stacks": ["amount"], "forge": ["amount"], "advance_countdown": ["amount"],
	"gain_spell_mana": ["amount"], "gain_gold": ["amount"], "keyword_rule": ["amount"], "swell": ["amount"],
	"tax": ["amount"], "volley": ["amount"], "arm_nexus": ["power"], "heal_throne": ["amount"],
}
# Abilities holding one of these ops go off once whatever the tier (draws once a round, no hand clog, one-off changes).
const NO_REPEAT = ["draw", "create", "create_copy", "copy_to_hand", "conjure", "foresee", "choose_one", "win_game", "transform",
	"echo", "gain_power", "lose_power", "discard", "steal_card", "knot", "gambit", "masquerade", "talisman", "outfit",
	"hone", "graft", "recruit", "mill", "shuffle_into_deck", "summon_copy", "toss", "saga", "iterate", "reflect",
	"duel", "capture", "steal_unit", "season", "din", "balloon", "inherit", "pass_equipment", "swap_stats", "set_stats", "distort",
	"steal_power", "herd", "rewrite", "boil_over", "second_throne", "overcharge", "change_throne"]
const NUMERALS = ["", "I", "II", "III", "IV"]

static func base_of(id) -> String:
	return str(id).get_slice(SEP, 0)

static func tier_of(id) -> int:
	var s = str(id)
	if not s.contains(SEP):
		return 0
	return clamp(int(s.get_slice(SEP, 1)), 0, MAX_TIER)

static func is_tiered(id) -> bool:
	return str(id).contains(SEP)

static func tiered_id(id, tier) -> String:
	var b = base_of(id)
	return b if int(tier) <= 0 else "%s%s%d" % [b, SEP, clamp(int(tier), 1, MAX_TIER)]

static func tier_name(tier) -> String:
	return NAMES[clamp(int(tier), 0, MAX_TIER)]

# The rules with any of the economy's "prestige" fields on top of the defaults.
static func rules_from(economy) -> Dictionary:
	var out = DEFAULT_RULES.duplicate(true)
	var own = economy.get("prestige", {}) if typeof(economy) == TYPE_DICTIONARY else {}
	if typeof(own) == TYPE_DICTIONARY:
		for k in own:
			if out.has(k) and typeof(own[k]) == typeof(out[k]):
				out[k] = own[k]
	return out

static func pick(rules, key, tier):
	var list = rules.get(key, DEFAULT_RULES.get(key, [0]))
	if typeof(list) != TYPE_ARRAY or list.is_empty():
		list = DEFAULT_RULES.get(key, [0])
	return list[clamp(int(tier), 0, list.size() - 1)]

static func _rules(db) -> Dictionary:
	var r = db.get("prestige_rules")
	return r if typeof(r) == TYPE_DICTIONARY and not r.is_empty() else DEFAULT_RULES

# ---------- derived content ----------
# Builds the tier version of a power or item into the db. False when the base is missing or the tier is out of range.
static func materialize(db, id) -> bool:
	var s = str(id)
	if db.powers.has(s) or db.items.has(s):
		return true
	if Recruits.is_recruit(s):   # the power a recruited elite carries ("<power id>^recruit", src/adventure/recruits.gd)
		var carried = Recruits.build(db, s)
		if not carried.is_empty():
			db.items[s] = carried
		return not carried.is_empty()
	var base = base_of(s)
	var tier = tier_of(s)
	if tier < 1 or s != tiered_id(base, tier):
		return false
	var rules = _rules(db)
	if db.powers.has(base):
		var champ_card = _champion_card(db, db.powers[base].get("champion", ""))
		db.powers[s] = build_power(db.powers[base], tier, rules, star_slot(db, base), champ_card, _level_form(db, champ_card))
		return true
	if db.items.has(base):
		db.items[s] = build_item(db.items[base], tier, rules)
		return true
	return false

static func materialize_all(db, ids) -> void:
	for id in ids:
		if is_tiered(id):
			materialize(db, id)

static func _champion_card(db, champ_id) -> String:
	if champ_id == "" or not db.champions.has(champ_id):
		return ""
	return str(db.champions[champ_id].get("card", ""))

static func _level_form(db, card_id) -> String:
	if card_id == "" or not db.cards.has(card_id):
		return ""
	var forms = db.level_forms(db.cards[card_id])
	for f in forms:
		if f != "" and db.cards.has(f):
			return f
	return ""

# Which main star (1-6) a power belongs to, from the constellations (0 when it is not a main star power).
static var _slots = {}
static var _slots_key = ""
static func star_slot(db, power_id) -> int:
	var key = "%d:%d" % [db.get_instance_id(), db.constellations.size()]
	if key != _slots_key:
		_slots_key = key
		_slots = {}
		for cid in db.constellations:
			for n in db.constellations[cid].get("nodes", []):
				if n.get("kind", "") != "star":
					continue
				for pw in n.get("effect", {}).get("powers", []):
					_slots[pw] = int(n.get("star", 0))
	return int(_slots.get(power_id, 0))

# The tier version of a power (pure data). `slot` is its main star number (0 for none), `champ_card` and `level_form`
# the champion's card and first levelled form (for the Gold and Diamond extras).
static func build_power(power, tier, rules, slot = 0, champ_card = "", level_form = "") -> Dictionary:
	var p = power.duplicate(true)
	var changes = []
	_all_helps = power.get("dawn", false) or power.get("gift", false)   # a dawn perk only ever names your own units, so all its numbers grow
	var abilities = _tier_abilities(p.get("abilities", []), tier, rules, changes)
	_all_helps = false
	var extras = slot_extras(slot, tier, champ_card, level_form)
	abilities.append_array(extras["abilities"])
	p["abilities"] = abilities
	p["id"] = tiered_id(power["id"], tier)
	p["base_power"] = power["id"]
	# a tier version is never rolled or offered by itself: it only comes from the champion's own stars and Marks
	for k in ["universal", "node_effect", "boss_offer", "after_win", "after_elite", "after_boss", "synergy"]:
		p.erase(k)
	p["weight"] = 0
	p["prestige"] = int(tier)
	p["name"] = "%s (%s)" % [power.get("name", power["id"]), tier_name(tier)]
	# Adventure powers only reach tier 1, as their escalating "II" version (AdventureRun.power_ii).
	if (power.get("universal", false) or power.get("gift", false)) and tier == 1:   # (gift: a personal goal's, for a feat)
		p["name"] = "%s II" % power.get("name", power["id"])
		p["power_ii"] = true
	# A dawn perk's second rank (src/progression/encroaching_dark.gd) is this version too.
	if power.get("dawn", false) and tier == 1:
		p["name"] = "%s II" % power.get("name", power["id"])
		if str(p.get("text", "")).contains("Forge your strongest ally."):   # (its number is not in the words)
			p["text"] = str(p["text"]).replace("Forge your strongest ally.", "Forge your strongest ally twice.")
			return p
	p["text"] = _tier_text(power.get("text", ""), changes, _fires_for(power.get("abilities", []), tier, rules), tier, _repeats_self_harm(power.get("abilities", []))) + extras["text"]
	return p

# The tier version of a card item: stat bonuses and ability numbers scale; its triggers go off more often.
static func build_item(item, tier, rules) -> Dictionary:
	var it = item.duplicate(true)
	var mult = float(pick(rules, "scale", tier))
	var changes = []
	for k in ["power", "health"]:
		if typeof(it.get(k)) in [TYPE_INT, TYPE_FLOAT] and int(it[k]) > 0:
			var n = scaled(it[k], mult)
			changes.append([int(it[k]), n])
			it[k] = n
	if it.has("abilities"):
		it["abilities"] = _tier_abilities(it["abilities"], tier, rules, changes)
	if it.has("effects"):   # spell items add effects to the spell
		var ch = []
		it["effects"] = _scale(it["effects"], mult, int(pick(rules, "extra_copies", tier)), ch)
		changes.append_array(ch)
	it["id"] = tiered_id(item["id"], tier)
	it["base_item"] = item["id"]
	it["weight"] = 0   # never offered by itself
	it.erase("ladder")
	it["prestige"] = int(tier)
	it["name"] = "%s (%s)" % [item.get("name", item["id"]), tier_name(tier)]
	it["text"] = _tier_text(item.get("text", ""), changes, _fires_for(item.get("abilities", []), tier, rules), tier, _repeats_self_harm(item.get("abilities", [])))
	return it

static func scaled(v, mult) -> int:
	var n = int(v)
	if n <= 0 or mult <= 1.0:
		return n
	return max(n + 1, int(round(n * mult)))

static func _fires_for(abilities, tier, rules) -> int:
	var fires = int(pick(rules, "fires", tier))
	if fires <= 1:
		return 1
	for a in abilities:
		if typeof(a) == TYPE_DICTIONARY and repeatable(a):
			return fires
	return 1

static func _tier_abilities(abilities, tier, rules, changes) -> Array:
	var mult = float(pick(rules, "scale", tier))
	var extra = int(pick(rules, "extra_copies", tier))
	var fires = int(pick(rules, "fires", tier))
	var out = []
	for a in abilities:
		out.append(_scale(a, mult, extra, changes))
	if fires > 1:
		var copies = []
		for a in out:
			if typeof(a) == TYPE_DICTIONARY and repeatable(a):
				var c = _without_self_harm(a)
				if not c.get("effects", []).is_empty():
					copies.append(c)
		for i in range(fires - 1):
			for a in copies:
				out.append(a.duplicate(true))
	return out

# A repeat copy keeps only what helps: damage, kills and the like on your own side go off once (Veyra's
# "Deal 1 to all allies, then grant them +1|+0" deals 1 once and grants three times at Diamond).
const SELF_HARM = ["damage", "kill", "obliterate", "destroy", "sacrifice"]
static func _without_self_harm(ability) -> Dictionary:
	var c = ability.duplicate(true)
	var kept = []
	for e in c.get("effects", []):
		if typeof(e) == TYPE_DICTIONARY and SELF_HARM.has(str(e.get("op", ""))) and not _aims_at_enemy(e):
			continue
		kept.append(e)
	c["effects"] = kept
	return c

static func _repeats_self_harm(abilities) -> bool:
	for a in abilities:
		if typeof(a) == TYPE_DICTIONARY and repeatable(a) and _without_self_harm(a)["effects"].size() < a.get("effects", []).size():
			return true
	return false

# True when an ability may go off more than once a trigger at a tier: none of its effects (nested ones included)
# is a draw, a card made in hand or a one-off change.
static func repeatable(ability) -> bool:
	return not _has_op(ability.get("effects", []), NO_REPEAT)

static func _has_op(x, ops) -> bool:
	if typeof(x) == TYPE_ARRAY:
		for v in x:
			if _has_op(v, ops):
				return true
		return false
	if typeof(x) != TYPE_DICTIONARY:
		return false
	if ops.has(str(x.get("op", ""))):
		return true
	for k in x:
		if typeof(x[k]) in [TYPE_ARRAY, TYPE_DICTIONARY] and _has_op(x[k], ops):
			return true
	return false

static func _aims_at_enemy(effect) -> bool:
	return str(effect.get("target", "")).contains("enem")

static func _aims_at_both(effect) -> bool:
	return str(effect.get("target", "")) in ["all_units", "chosen", "chosen2", "chosen3", "all_chosen", "event_unit",
		"event_neighbours", "chosen_neighbours"]

# Whether scaling this number helps the player (only those numbers grow).
static var _all_helps = false
static func _helps(effect, field, v) -> bool:
	var op = str(effect.get("op", ""))
	if _all_helps:
		return true
	if _aims_at_both(effect):
		return false
	match op:
		"damage", "drain":
			return _aims_at_enemy(effect)
		"heal":
			return not _aims_at_enemy(effect)
		"buff", "buff_hand":
			return (v > 0 and not _aims_at_enemy(effect)) or (v < 0 and _aims_at_enemy(effect))
		"add_stacks":
			return true
	return true

static func _scale(x, mult, extra, changes):
	if typeof(x) == TYPE_ARRAY:
		var out = []
		for v in x:
			out.append(_scale(v, mult, extra, changes))
		return out
	if typeof(x) != TYPE_DICTIONARY:
		return x
	var d = {}
	var op = str(x.get("op", "")) if x.has("op") else ""
	var fields = SCALED.get(op, [])
	for k in x:
		var v = x[k]
		if fields.has(k) and typeof(v) in [TYPE_INT, TYPE_FLOAT] and _helps(x, k, int(v)):
			var n = scaled(abs(int(v)), mult) * (1 if int(v) >= 0 else -1)
			if n != int(v):
				changes.append([abs(int(v)), abs(n)])
			d[k] = n
		elif fields.has(k) and typeof(v) in [TYPE_INT, TYPE_FLOAT]:
			changes.append([abs(int(v)), abs(int(v))])   # a number that stays (it would hurt you): the words keep it
			d[k] = v
		elif fields.has(k) and typeof(v) == TYPE_DICTIONARY and _helps(x, k, 1) and mult > 1.0:
			d[k] = {"mul": [v.duplicate(true), int(round(mult))]}
		else:
			d[k] = _scale(v, mult, extra, changes)
	if op == "choose_one" and x.has("labels"):
		# each option's own words get that option's numbers
		var words = str(x["labels"]).split("\n")
		for i in range(min(words.size(), x["options"].size())):
			var own = []
			_scale(x["options"][i], mult, extra, own)
			words[i] = _rewrite_numbers(words[i], own).replace("\n", " ")
		d["labels"] = "\n".join(words)
	if extra > 0 and op in ["summon", "revive"] and str(x.get("side", "own")) == "own":
		var c = x.get("count", 1)
		if typeof(c) in [TYPE_INT, TYPE_FLOAT]:
			d["count"] = int(c) + extra
	return d

# The extra abilities a main star gains at a tier (all tiers up to it), with their text.
static func slot_extras(slot, tier, champ_card = "", level_form = "") -> Dictionary:
	var abilities = []
	var lines = []
	if slot == 2 and tier >= 1:
		abilities.append({"trigger": "game_start", "effects": [{"op": "gain_gem", "amount": 1}]})
		lines.append("Bronze: Game Start: Gain 1 more mana gem.")
	if slot == 2 and tier >= 2:
		abilities.append({"trigger": "round_start", "effects": [{"op": "gain_spell_mana", "amount": 1}]})
		lines.append("Silver: Round Start: Gain 1 spell mana.")
	if slot == 4 and tier >= 3 and champ_card != "":
		abilities.append({"trigger": "game_start", "effects": [
			{"op": "draw", "amount": 1, "card": champ_card, "unless_in_hand": true},
			{"op": "reduce_cost", "cards": "hand", "card": champ_card, "deck": true, "amount": 1}]})
		lines.append("Gold: Game Start: Draw your champion. Your champion costs 1 less.")
	if slot == 6 and tier >= 4 and level_form != "":
		abilities.append({"trigger": "game_start", "effects": [{"op": "summon", "card": level_form, "count": 1}]})
		lines.append("Diamond: Game Start: Summon your champion, already levelled up.")
	var text = ""
	if not lines.is_empty():
		text = "\n" + "\n".join(PackedStringArray(lines))
	return {"abilities": abilities, "text": text}

# The rules text with the tier's numbers in place (like a relic rank) and how often it goes off.
static func _tier_text(text, changes, fires, tier, self_harm = false) -> String:
	var out = _rewrite_numbers(str(text), changes, tier)
	var times = {2: "twice", 3: "three times"}
	if fires > 1:
		out += "\n%s: goes off %s%s." % [tier_name(tier), times.get(fires, "%d times" % fires), " (damage to your own side only once)" if self_harm else ""]
	return out

# Puts the tier's numbers into the words. When one number in the words stands for both a value that grows and one
# that stays (Veyra's "Deal 1 to all allies, then grant them +1|+0"), or a number is not in the words, the words stay
# and a line lists what grows.
static func _rewrite_numbers(text, changes, tier = 0) -> String:
	var map = {}
	var clash = false
	var stays = {}
	for pair in changes:
		if pair[0] == pair[1]:
			stays[pair[0]] = true
			continue
		if map.has(pair[0]) and map[pair[0]] != pair[1]:
			clash = true
		map[pair[0]] = pair[1]
	for old in map:
		if stays.has(old):
			clash = true
	if map.is_empty():
		return text
	var re = RegEx.new()
	# "every 4th", "6 or more": goals, which no tier moves
	re.compile("(?<![\\d])(\\d+)(?![\\d]|st\\b|nd\\b|rd\\b|th\\b| or more| or fewer| or less)")
	var found = {}
	for m in re.search_all(text):
		found[int(m.get_string(1))] = true
	var all_found = true
	for old in map:
		if not found.has(old):
			all_found = false
	if clash or not all_found:
		var bits = []
		for old in map:
			bits.append("%d -> %d" % [old, map[old]])
		var head = (tier_name(tier) + ":") if int(tier) > 0 else "Prestige:"
		return text + "\n%s the numbers that help you grow (%s); numbers that hit your own side stay." % [head, ", ".join(PackedStringArray(bits))]
	var out = ""
	var last = 0
	for m in re.search_all(text):
		var n = int(m.get_string(1))
		out += text.substr(last, m.get_start(1) - last)
		out += str(map.get(n, n))
		last = m.get_end(1)
	return out + text.substr(last)

# ---------- star effects at a tier ----------
# A constellation node's effect at a tier: powers and items become their tier versions, Nexus and gold bonuses grow,
# the Bounty Star gains rerolls and a bigger shop discount. Pure data apart from building the derived content.
static func tier_effect(db, effect, tier) -> Dictionary:
	if int(tier) <= 0 or typeof(effect) != TYPE_DICTIONARY:
		return effect
	var rules = _rules(db)
	var mult = float(pick(rules, "scale", tier))
	var out = effect.duplicate(true)
	for k in ["max_nexus", "start_gold", "heal_bonus"]:
		if out.has(k):
			out[k] = scaled(out[k], mult)
	if out.has("rerolls"):
		out["rerolls"] = int(out["rerolls"]) + int(pick(rules, "bounty_rerolls", tier))
	if typeof(out.get("perks")) == TYPE_DICTIONARY and out["perks"].has("shop_discount"):
		var step = int(rules.get("shop_discount_step", 10))
		out["perks"]["shop_discount"] = min(int(rules.get("shop_discount_max", 65)), int(out["perks"]["shop_discount"]) + step * int(tier))
	if out.has("powers"):
		var list = []
		for pw in out["powers"]:
			list.append(_tiered(db, pw, tier))
		out["powers"] = list
	for key in ["items", "acquire_items"]:
		if typeof(out.get(key)) == TYPE_ARRAY:
			for pair in out[key]:
				if typeof(pair) == TYPE_DICTIONARY and pair.has("item"):
					pair["item"] = _tiered(db, pair["item"], tier)
	if typeof(out.get("support_items")) == TYPE_ARRAY:
		var list = []
		for it in out["support_items"]:
			list.append(_tiered(db, it, tier))
		out["support_items"] = list
	return out

# The tier version of a power or item id, built now; the plain id when it cannot be built.
static func _tiered(db, id, tier) -> String:
	var t = tiered_id(id, tier)
	return t if materialize(db, t) else str(id)

# The price of a node at a tier: its normal price times the tier's multiplier, rounded up.
static func tier_cost(cost, tier, rules) -> Dictionary:
	var mult = float(pick(rules, "cost_mult", tier))
	var out = {}
	for name in cost:
		out[name] = int(ceil(float(cost[name]) * mult))
	return out

# Builds every tier version named anywhere in saved data (a run's state: powers, card ids with items, run perks), so
# screens that look powers and items up by id find them after a load.
static func materialize_in(db, x, depth = 0) -> void:
	if depth > 12:
		return
	match typeof(x):
		TYPE_STRING, TYPE_STRING_NAME:
			var s = str(x)
			if s.contains(SEP):
				for part in s.split("@"):
					if part.contains(SEP):
						materialize(db, part.get_slice("~", 0))
		TYPE_ARRAY:
			for v in x:
				materialize_in(db, v, depth + 1)
		TYPE_DICTIONARY:
			for k in x:
				materialize_in(db, x[k], depth + 1)
