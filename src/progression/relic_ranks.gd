extends RefCounted
# Relic ranks (relic upgrades; players see them as levels). A relic you own can be raised from level 1 to the
# economy's "max_rank" (10) by spending
# currencies (economy.json "relic_upgrades"). An upgraded relic is a derived relic whose id is the relic id plus
# "+<rank>" ("base:relic_whetstone+2"). Content ids cannot contain "+", so derived ids never clash. Derived relics are
# built on demand (CardDB.ability_source -> materialize) from the base relic and the rank rules; they are never saved
# as content. A run stores the ranked ids it started with, so a run keeps its numbers even if the rules change.
#
# What a rank does (rules "scale", one multiplier per rank, rank 1 = 1.0): the numbers of the relic's effects that
# SCALED_FIELDS lists grow by the rank's multiplier (rounded, and always by at least 1). A relic with no such numbers
# gets the rank's "fallback" start bonus instead ({"max_nexus", "gold"}, added when the run starts). At "ascend_rank"
# (10) the relic is Ascended: each ability runs its effects twice every time it fires.
const SEP = "+"

const DEFAULT_RULES = {
	"max_rank": 10,
	# Level 10 relics are "Ascended": every ability's effects happen twice (Thomas, 2026-12-07: "silly powerful").
	"ascend_rank": 10,
	# A duplicate of a relic you own raises it one level for free up to this level; past it the copy turns into
	# currencies (economy "duplicates").
	"free_levels_to": 5,
	"scale": [1.0, 1.5, 2.0, 2.5, 3.0, 3.5, 4.0, 4.5, 5.0, 6.0],
	"fallback": [{}, {"max_nexus": 3}, {"max_nexus": 5, "gold": 15}, {"max_nexus": 7, "gold": 20}, {"max_nexus": 9, "gold": 25},
		{"max_nexus": 11, "gold": 30}, {"max_nexus": 13, "gold": 35}, {"max_nexus": 15, "gold": 40}, {"max_nexus": 17, "gold": 45},
		{"max_nexus": 20, "gold": 50}],
	"costs": {
		"common": [{"gemstones": 40, "stardust": 60}, {"gemstones": 80, "stardust": 120}, {"gemstones": 100, "stardust": 150},
			{"gemstones": 120, "stardust": 180, "star_crystals": 1}, {"gemstones": 140, "stardust": 210},
			{"gemstones": 160, "stardust": 240, "star_crystals": 1}, {"gemstones": 180, "stardust": 270},
			{"gemstones": 200, "stardust": 300, "nova_crystals": 1}, {"gemstones": 250, "stardust": 375, "nova_crystals": 1}],
		"rare": [{"gemstones": 60, "stardust": 90}, {"gemstones": 120, "stardust": 180}, {"gemstones": 150, "stardust": 225},
			{"gemstones": 180, "stardust": 270, "star_crystals": 1}, {"gemstones": 210, "stardust": 315},
			{"gemstones": 240, "stardust": 360, "star_crystals": 1}, {"gemstones": 270, "stardust": 405},
			{"gemstones": 300, "stardust": 450, "nova_crystals": 1}, {"gemstones": 375, "stardust": 565, "nova_crystals": 1}],
		"epic": [{"gemstones": 90, "stardust": 130, "star_crystals": 1}, {"gemstones": 180, "stardust": 260, "star_crystals": 2},
			{"gemstones": 225, "stardust": 340}, {"gemstones": 270, "stardust": 405, "star_crystals": 1}, {"gemstones": 315, "stardust": 475},
			{"gemstones": 360, "stardust": 540, "star_crystals": 1}, {"gemstones": 405, "stardust": 610},
			{"gemstones": 450, "stardust": 675, "nova_crystals": 1}, {"gemstones": 565, "stardust": 845, "nova_crystals": 1}],
		"legendary": [{"gemstones": 120, "stardust": 180, "star_crystals": 2}, {"gemstones": 240, "stardust": 360, "nova_crystals": 1},
			{"gemstones": 300, "stardust": 450}, {"gemstones": 360, "stardust": 540, "star_crystals": 1}, {"gemstones": 420, "stardust": 630},
			{"gemstones": 480, "stardust": 720, "star_crystals": 1}, {"gemstones": 540, "stardust": 810},
			{"gemstones": 600, "stardust": 900, "nova_crystals": 1}, {"gemstones": 750, "stardust": 1125, "nova_crystals": 1}],
	},
}

# Effect fields a rank scales, by op. Card draw, mana gems, summon counts and cost changes stay as they are:
# they change the shape of a game more than its size.
const SCALED_FIELDS = {
	"buff": ["power", "health"],
	"damage": ["amount"],
	"heal": ["amount"],
	"drain": ["amount"],
	"add_stacks": ["amount"],
	"forge": ["amount"],
	"advance_countdown": ["amount"],
	"foresee": ["amount"],
	"gain_spell_mana": ["amount"],
	"buff_hand": ["power", "health"],
}

const NUMERALS = ["", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"]

static func base_of(id) -> String:
	return str(id).get_slice(SEP, 0)

static func rank_of(id) -> int:
	var s = str(id)
	if not s.contains(SEP):
		return 1
	return max(1, int(s.get_slice(SEP, 1)))

static func ranked_id(id, rank) -> String:
	var base = base_of(id)
	return base if int(rank) <= 1 else "%s%s%d" % [base, SEP, int(rank)]

static func numeral(rank) -> String:
	return NUMERALS[int(rank)] if int(rank) >= 0 and int(rank) < NUMERALS.size() else str(rank)

# The rules with any of the economy's "relic_upgrades" fields on top of the defaults.
static func rules_from(economy) -> Dictionary:
	var out = DEFAULT_RULES.duplicate(true)
	var own = economy.get("relic_upgrades", {}) if typeof(economy) == TYPE_DICTIONARY else {}
	if typeof(own) == TYPE_DICTIONARY:
		for k in own:
			if k == "costs" and typeof(own[k]) == TYPE_DICTIONARY:
				for r in own[k]:
					out["costs"][r] = own[k][r]
			else:
				out[k] = own[k]
	return out

static func scale_for(rules, rank) -> float:
	var list = rules.get("scale", [1.0])
	if list.is_empty():
		return 1.0
	return float(list[clamp(int(rank) - 1, 0, list.size() - 1)])

# Builds the derived relic for a ranked id into db.relics. Returns false when the base relic is missing or the
# rank is out of range.
static func materialize(db, id) -> bool:
	if db.relics.has(id):
		return true
	var base = base_of(id)
	var rank = rank_of(id)
	if not db.relics.has(base) or rank < 2:
		return false
	var rules = db.relic_rank_rules if not db.relic_rank_rules.is_empty() else DEFAULT_RULES
	if rank > int(rules.get("max_rank", DEFAULT_RULES["max_rank"])):
		return false
	db.relics[id] = build(db.relics[base], rank, rules)
	db.relics[id]["id"] = id
	return true

# The relic at `rank` (pure data; `relic` is the rank 1 relic).
static func build(relic, rank, rules) -> Dictionary:
	var r = relic.duplicate(true)
	r["rank"] = int(rank)
	r["base_relic"] = relic["id"]
	r["name"] = "%s %s" % [relic["name"], numeral(rank)]
	var mult = scale_for(rules, rank)
	var changes = []
	var seq = []
	r["abilities"] = _scale(r.get("abilities", []), mult, changes, seq)
	if changes.is_empty():
		var fb = rules.get("fallback", [])
		var bonus = fb[clamp(int(rank) - 1, 0, fb.size() - 1)] if not fb.is_empty() else {}
		# A relic that already has a start bonus (run-shaping relics) keeps it and adds the rank's bonus.
		var sb = relic.get("start_bonus", {}).duplicate(true)
		for k in bonus:
			sb[k] = int(sb.get(k, 0)) + int(bonus[k])
		r["start_bonus"] = sb
		r["text"] = relic.get("text", "") + _bonus_text(bonus)
	else:
		r["text"] = _rewrite_text(relic.get("text", ""), changes, seq)
	if is_ascended(rules, rank):
		r["ascended"] = true
		r["name"] = "Ascended " + relic["name"]
		var twice = 0
		for a in r["abilities"]:
			if typeof(a) == TYPE_DICTIONARY and typeof(a.get("effects")) == TYPE_ARRAY and not a["effects"].is_empty() \
					and not _has_op(a["effects"], ASCEND_ONCE):
				a["effects"] = a["effects"] + a["effects"].duplicate(true)
				twice += 1
		if twice > 0:
			r["text"] = str(r["text"]) + "\nAscended: its effects happen twice."
	return r

# Abilities with any of these ops stay single when Ascended: draws, cards made in hand and other one-off or
# chain-prone effects (the same list as the prestige tiers' NO_REPEAT, src/progression/prestige.gd, so both rules
# agree; Thomas's draw rule keeps draws to once).
const ASCEND_ONCE = ["draw", "create", "create_copy", "copy_to_hand", "conjure", "foresee", "win_game", "transform",
	"echo", "gain_power", "lose_power", "discard", "steal_card", "knot", "gambit", "masquerade", "talisman", "outfit",
	"hone", "graft", "recruit", "mill", "shuffle_into_deck", "summon_copy", "toss", "saga", "iterate", "reflect",
	"duel", "capture", "steal_unit", "season", "din", "balloon", "inherit", "pass_equipment", "swap_stats", "set_stats"]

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

static func is_ascended(rules, rank) -> bool:
	var at = int(rules.get("ascend_rank", DEFAULT_RULES["ascend_rank"]))
	return at > 1 and int(rank) >= at

static func _bonus_text(bonus) -> String:
	var parts = []
	if int(bonus.get("max_nexus", 0)) > 0:
		parts.append("+%d max Nexus health" % int(bonus["max_nexus"]))
	if int(bonus.get("gold", 0)) > 0:
		parts.append("+%d gold" % int(bonus["gold"]))
	return "" if parts.is_empty() else "\nAdventure start: " + ", ".join(PackedStringArray(parts)) + "."

static func scaled_number(v, mult) -> int:
	var n = int(v)
	if n <= 0 or mult <= 1.0:
		return n
	return max(n + 1, int(round(n * mult)))

# Walks abilities/effects and scales the listed fields; records [old, new] pairs in `changes`.
# Numbers a rules text can show, kept in effect order (with `seq`) so the text can be matched number by number.
const SHOWN_FIELDS = ["amount", "power", "health", "count", "times", "max_power"]

static func _scale(x, mult, changes, seq = null):
	if typeof(x) == TYPE_ARRAY:
		var out = []
		for v in x:
			out.append(_scale(v, mult, changes, seq))
		return out
	if typeof(x) != TYPE_DICTIONARY:
		return x
	var d = {}
	var fields = SCALED_FIELDS.get(x.get("op", ""), []) if x.has("op") else []
	for k in x:
		if fields.has(k) and typeof(x[k]) in [TYPE_INT, TYPE_FLOAT]:
			var n = scaled_number(x[k], mult)
			if n != int(x[k]):
				changes.append([int(x[k]), n])
			if seq != null:
				seq.append([int(x[k]), n])
			d[k] = n
		else:
			if seq != null and x.has("op") and SHOWN_FIELDS.has(k) and typeof(x[k]) in [TYPE_INT, TYPE_FLOAT]:
				seq.append([int(x[k]), int(x[k])])
			d[k] = _scale(x[k], mult, changes, seq)
	return d

# Puts the new numbers into the rules text where each old number maps to one new number; otherwise lists them.
static func _rewrite_text(text, changes, seq = []) -> String:
	if not changes.is_empty() and not seq.is_empty():
		var lined = _rewrite_in_order(text, seq)
		if lined != "":
			return lined
	var map = {}
	var clash = false
	for pair in changes:
		if map.has(pair[0]) and map[pair[0]] != pair[1]:
			clash = true
		map[pair[0]] = pair[1]
	var re = RegEx.new()
	re.compile("(?<![\\d])(\\d+)(?![\\d])")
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
		return text + "\nUpgraded: " + ", ".join(PackedStringArray(bits)) + "."
	var out = ""
	var last = 0
	for m in re.search_all(text):
		var n = int(m.get_string(1))
		out += text.substr(last, m.get_start(1) - last)
		out += str(map.get(n, n))
		last = m.get_end(1)
	return out + text.substr(last)

# Walks the text's numbers and the effects' numbers (old, new) side by side: a text number equal to the next effect
# number takes its new value, any other text number (a countdown, a cost) stays. "" when the effects' numbers are not
# all found in that order (then the caller maps by value).
static func _rewrite_in_order(text, seq) -> String:
	var re = RegEx.new()
	re.compile("(?<![\\d])(\\d+)(?![\\d])")
	var out = ""
	var last = 0
	var j = 0
	for m in re.search_all(text):
		var n = int(m.get_string(1))
		out += text.substr(last, m.get_start(1) - last)
		if j < seq.size() and n == int(seq[j][0]):
			out += str(seq[j][1])
			j += 1
		else:
			out += str(n)
		last = m.get_end(1)
	if j < seq.size():
		return ""
	return out + text.substr(last)
