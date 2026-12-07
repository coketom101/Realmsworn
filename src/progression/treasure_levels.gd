extends RefCounted
# Treasure levels (Thomas, 2026-12-07: treasures are collected like relics, one is carried into each adventure, and
# each levels up to 10, "silly powerful" at the top). A treasure is a legendary card marked "loot": true. A levelled
# treasure is a derived card "<card id>^<level>" ("base:loot_still_sea_shard^5"), built on demand by
# CardDB.materialize from the card and these rules, never saved as content. A trailing "c" ("^10c") marks the copy
# that Echo makes: it is the same card without Echo, so copies never chain.
#
# What a level does (economy "treasure_upgrades", on top of DEFAULT_RULES):
# - units and equipment gain "stat_per_level" Power and Health for every level above 1;
# - the numbers of the card's effects that RelicRanks.SCALED_FIELDS lists grow by the level's "scale" multiplier;
# - "cost_cut" {level: cut} lowers the cost from that level on (largest level reached wins), never below 0;
# - from "echo_level" the first play puts a copy in your hand (Echo).
const RelicRanks = preload("res://src/progression/relic_ranks.gd")

const SEP = "^"
const COPY_MARK = "c"

const DEFAULT_RULES = {
	"max_level": 10,
	"stat_per_level": 1,
	"scale": [1.0, 1.5, 2.0, 2.5, 3.0, 3.5, 4.0, 4.5, 5.0, 6.0],
	"cost_cut": {"5": 1, "10": 2},
	"echo_level": 10,
	# A treasure you win again gives it a free level up to this level; past it the copy turns into "duplicate".
	"free_levels_to": 5,
	"duplicate": {"gemstones": 60, "wild_fragments": 20},
	# Prices per level (level 2 .. 10): the epic relic prices.
	"costs": [{"gemstones": 90, "stardust": 130, "star_crystals": 1}, {"gemstones": 180, "stardust": 260, "star_crystals": 2},
		{"gemstones": 225, "stardust": 340}, {"gemstones": 270, "stardust": 405, "star_crystals": 1}, {"gemstones": 315, "stardust": 475},
		{"gemstones": 360, "stardust": 540, "star_crystals": 1}, {"gemstones": 405, "stardust": 610},
		{"gemstones": 450, "stardust": 675, "nova_crystals": 1}, {"gemstones": 565, "stardust": 845, "nova_crystals": 1}],
}

const NUMERALS = ["", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"]

# The eight playstyles a treasure belongs to (card field "treasure_style") and the synergy buckets each covers.
const STYLES = {
	"aggro": {"name": "Aggro", "buckets": ["base:syn_assault", "base:syn_empower"]},
	"swarm": {"name": "Swarm", "buckets": ["base:syn_swarm"]},
	"giants": {"name": "Giants", "buckets": ["base:syn_giants"]},
	"spells": {"name": "Spells", "buckets": ["base:syn_spells", "base:syn_engine"]},
	"control": {"name": "Control", "buckets": ["base:syn_removal", "base:syn_lockdown", "base:syn_thievery"]},
	"defence": {"name": "Defence", "buckets": ["base:syn_bulwark", "base:syn_healing"]},
	"gear": {"name": "Gear", "buckets": ["base:syn_equipment"]},
	"schemes": {"name": "Schemes", "buckets": ["base:syn_death", "base:syn_discard", "base:syn_landmarks", "base:syn_evasion"]},
}
const STYLE_ORDER = ["aggro", "swarm", "giants", "spells", "control", "defence", "gear", "schemes"]

static func is_level_id(id) -> bool:
	return str(id).contains(SEP)

# "base:loot_x^7@item~c-1" -> "base:loot_x" (callers strip items and hand changes first; this only drops the level).
static func strip(id) -> String:
	return str(id).get_slice(SEP, 0)

static func level_of(id) -> int:
	var s = str(id)
	if not s.contains(SEP):
		return 1
	var tail = s.get_slice(SEP, 1).get_slice("@", 0).get_slice("~", 0)
	if tail.ends_with(COPY_MARK):
		tail = tail.left(tail.length() - 1)
	return max(1, int(tail)) if tail.is_valid_int() else 1

static func is_copy(id) -> bool:
	return str(id).get_slice(SEP, 1).get_slice("@", 0).get_slice("~", 0).ends_with(COPY_MARK)

static func level_id(id, level, copy = false) -> String:
	var base = strip(id)
	if int(level) <= 1 and not copy:
		return base
	return "%s%s%d%s" % [base, SEP, max(1, int(level)), COPY_MARK if copy else ""]

static func numeral(level) -> String:
	return NUMERALS[int(level)] if int(level) >= 0 and int(level) < NUMERALS.size() else str(level)

# The rules with any of the economy's "treasure_upgrades" fields on top of the defaults.
static func rules_from(economy) -> Dictionary:
	var out = DEFAULT_RULES.duplicate(true)
	var own = economy.get("treasure_upgrades", {}) if typeof(economy) == TYPE_DICTIONARY else {}
	if typeof(own) == TYPE_DICTIONARY:
		for k in own:
			out[k] = own[k]
	return out

static func scale_for(rules, level) -> float:
	var list = rules.get("scale", [1.0])
	if list.is_empty():
		return 1.0
	return float(list[clamp(int(level) - 1, 0, list.size() - 1)])

static func cost_cut(rules, level) -> int:
	var cut = 0
	var best = 0
	var table = rules.get("cost_cut", {})
	for k in table:
		if str(k).is_valid_int() and int(k) <= int(level) and int(k) >= best:
			best = int(k)
			cut = int(table[k])
	return cut

static func has_echo(rules, level) -> bool:
	var at = int(rules.get("echo_level", 0))
	return at > 1 and int(level) >= at

# The card at `level` (pure data; `card` is the level 1 card). `copy` builds Echo's copy (no Echo of its own).
static func build(card, level, rules, copy = false) -> Dictionary:
	var c = card.duplicate(true)
	var id = level_id(card["id"], level, copy)
	c["id"] = id
	c["treasure_level"] = int(level)
	c["base_card"] = card["id"]
	c["name"] = "%s %s" % [card["name"], numeral(level)] if int(level) > 1 else str(card["name"])
	var mult = scale_for(rules, level)
	var changes = []
	var seq = []
	if c.has("countdown") and str(card.get("text", "")).begins_with("Countdown"):
		seq.append([int(c["countdown"]), int(c["countdown"])])   # "Countdown N:" leads the text and never changes
	if c.has("effects"):
		c["effects"] = RelicRanks._scale(c["effects"], mult, changes, seq)
	if c.has("abilities"):
		c["abilities"] = RelicRanks._scale(c["abilities"], mult, changes, seq)
	var text = str(card.get("text", ""))
	if not changes.is_empty():
		text = RelicRanks._rewrite_text(text, changes, seq)
	var plus = int(rules.get("stat_per_level", 1)) * (int(level) - 1)
	if plus > 0 and c.get("type", "") in ["unit", "equipment"]:
		c["power"] = int(c.get("power", 0)) + plus
		c["health"] = int(c.get("health", 0)) + plus
	var cut = cost_cut(rules, level)
	if cut > 0:
		c["cost"] = max(0, int(c.get("cost", 0)) - cut)
	if has_echo(rules, level) and not copy:
		var make = {"op": "create", "card": level_id(card["id"], level, true)}
		match str(c.get("type", "")):
			"spell":
				c["effects"] = c.get("effects", []) + [make]
			"equipment":
				c["abilities"] = c.get("abilities", []) + [{"trigger": "on_equip", "effects": [make]}]
			_:
				c["abilities"] = c.get("abilities", []) + [{"trigger": "on_play", "effects": [make]}]
		c["echo"] = true
		text += ("\n" if text != "" else "") + "Echo: when played, put a copy in your hand."
	c["text"] = text
	return c
