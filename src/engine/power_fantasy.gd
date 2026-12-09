extends RefCounted
# Power Fantasy: a battle-wide power level (content power_levels.json) that scales each side's numbers.
# It is a layer on top of the card data, so it reaches every champion and card, including pack and future ones,
# without changing any card. A level has a "player" and an "enemy" block; every key is optional:
#   unit_stats       multiplies the printed Power and Health of that side's followers when they are summoned
#   champion_stats   the same for champions (also applied to the stat change of a level-up or transform)
#   effects          multiplies damage, healing, drain, forge and stat-buff numbers in that side's effects
#   power_effects    a further multiplier for effects that come from powers and relics (star powers, relics)
#   nexus            multiplies starting and maximum Nexus health (an adventure keeps the unscaled value)
#   level_up_needed  multiplies champion level-up thresholds (0.5 = level up in half the time; never below 1)
#   level_up         {power, health, keywords, heal}: an extra payoff each time a champion levels up
#   keyword_rules    {"<keyword>.<rule>": n}: keyword rules for that side's units (Vocabulary.KEYWORD_RULES, the same
#                    numbers relics add with op keyword_rule), e.g. {"impact.damage": 1}; from rules version 4 (Combat.KW_RULES)
# Combat.setup takes config "power_fantasy": a level id; a side's own "power" block overrides keys of its side,
# and its "power_mult" block multiplies them (adventure enemy growth, AdventureRun.enemy_power_mult).

const NORMAL = "base:power_normal"
const DEFAULT = "base:power_story"   # what a new profile plays at (Thomas asked for an easier game, 2026-12-04)
const DEFAULT_AI = "easy"
const NUMBERS = {"unit_stats": 1.0, "champion_stats": 1.0, "effects": 1.0, "power_effects": 1.0, "nexus": 1.0,
	"level_up_needed": 1.0}
const LIMITS = [0.1, 10.0]   # every multiplier is clamped to this range
# Enemy strength (setting "enemy_strength", Thomas 2026-12-05: enemy cards weaker): a modifier on the enemy side's
# unit and champion stats and effect numbers, on top of the Power Fantasy level. Combat config "enemy_strength".
const ENEMY_STRENGTH = {"much_weaker": 0.7, "weaker": 0.85, "printed": 1.0}
const ENEMY_STRENGTH_DEFAULT = "weaker"

static func enemy_strength(key) -> float:
	return float(ENEMY_STRENGTH.get(str(key), ENEMY_STRENGTH[ENEMY_STRENGTH_DEFAULT]))

# A side's power_mult with the enemy strength folded in (stats and effects; Nexus and level-ups are left alone).
static func with_strength(mult, strength: float) -> Dictionary:
	var out = mult.duplicate() if typeof(mult) == TYPE_DICTIONARY else {}
	if is_equal_approx(strength, 1.0):
		return out
	for k in ["unit_stats", "champion_stats", "effects"]:
		out[k] = float(out.get(k, 1.0)) * strength
	return out

# The resolved block for one side ("player" or "enemy"): every number present, plus the level id.
static func side(db, level_id, side_name, override = {}, mult = {}) -> Dictionary:
	var lvl = {}
	if typeof(level_id) == TYPE_STRING and level_id != "" and db != null and db.power_levels.has(level_id):
		lvl = db.power_levels[level_id]
	return side_from(lvl.get("id", ""), lvl.get("name", ""), lvl.get(side_name, {}), override, mult)

# The same from a side block itself (power dials, src/engine/power_dials.gd, freeze their blocks into battles).
# Dial blocks may also carry "by" {source kind: effect multiplier} and "stats_by" {item kind: stat multiplier}
# (Combat.effect_amount, Combat.base_stat); "by" follows the side's effects multiplier like "effects" does.
static func side_from(level_id, level_name, block, override = {}, mult = {}) -> Dictionary:
	var src = block.duplicate(true) if typeof(block) == TYPE_DICTIONARY else {}
	if typeof(override) == TYPE_DICTIONARY:
		src.merge(override, true)
	var out = {"level": level_id, "name": level_name}
	var by = src.get("by")
	if typeof(by) == TYPE_DICTIONARY:
		var me = float(mult.get("effects", 1.0)) if typeof(mult) == TYPE_DICTIONARY else 1.0
		var scaled = {}
		for k in by:
			scaled[str(k)] = clamp(float(by[k]) * me, LIMITS[0], LIMITS[1])
		out["by"] = scaled
	var sb = src.get("stats_by")
	if typeof(sb) == TYPE_DICTIONARY:
		var stats_by = {}
		for k in sb:
			stats_by[str(k)] = clamp(float(sb[k]), LIMITS[0], LIMITS[1])
		out["stats_by"] = stats_by
	for k in NUMBERS:
		var m = float(mult.get(k, 1.0)) if typeof(mult) == TYPE_DICTIONARY else 1.0
		out[k] = clamp(float(src.get(k, NUMBERS[k])) * m, LIMITS[0], LIMITS[1])
	var lu = src.get("level_up", {})
	out["level_up"] = {"power": int(lu.get("power", 0)), "health": int(lu.get("health", 0)),
		"keywords": lu.get("keywords", []).duplicate(), "heal": bool(lu.get("heal", false))}
	var kr = {}
	var raw = src.get("keyword_rules", {})
	if typeof(raw) == TYPE_DICTIONARY:
		for key in raw:
			if int(raw[key]) != 0:
				kr[str(key)] = int(raw[key])
	out["keyword_rules"] = kr
	# Power dials difficulty tier: mana gems this side starts with (Combat.setup).
	if int(src.get("start_gems", 0)) > 0:
		out["start_gems"] = clamp(int(src["start_gems"]), 0, 3)
	# Power dials card sheet (Combat.sheet_entry): the sheet's id and how far to apply it.
	if str(src.get("card_sheet", "")) != "":
		out["card_sheet"] = str(src["card_sheet"])
		out["sheet_weight"] = clamp(float(src.get("sheet_weight", 1.0)), 0.0, 1.0)
	# Power dial rule levers (power_dials.gd), read by Combat.dial_rule.
	if typeof(src.get("rules")) == TYPE_DICTIONARY and not src["rules"].is_empty():
		out["rules"] = src["rules"].duplicate(true)
	return out

static func plain() -> Dictionary:
	return side(null, "", "player")

# A number scaled by a multiplier, rounded half away from zero; the sign is kept and 0 stays 0.
static func scale(n: int, mult: float) -> int:
	if n == 0 or is_equal_approx(mult, 1.0):
		return n
	var v = int(round(abs(n) * mult))
	return v if n > 0 else -v

# The levels in display order (field "order", then id).
static func ordered(db) -> Array:
	var ids = db.power_levels.keys()
	ids.sort_custom(func(a, b):
		var oa = int(db.power_levels[a].get("order", 0))
		var ob = int(db.power_levels[b].get("order", 0))
		return oa < ob if oa != ob else a < b)
	return ids

# "Units x2, champions x3, effects x2 ..." for the settings screen.
static func summary(db, level_id) -> String:
	var parts = []
	for who in ["player", "enemy"]:
		var s = side(db, level_id, who)
		var bits = []
		if s["champion_stats"] != 1.0:
			bits.append("champions x%s" % _num(s["champion_stats"]))
		if s["unit_stats"] != 1.0:
			bits.append("units x%s" % _num(s["unit_stats"]))
		if s["effects"] != 1.0:
			bits.append("effects x%s" % _num(s["effects"]))
		if s["power_effects"] != 1.0:
			bits.append("star powers x%s" % _num(s["effects"] * s["power_effects"]))
		if s["nexus"] != 1.0:
			bits.append("Nexus x%s" % _num(s["nexus"]))
		if s["level_up_needed"] != 1.0:
			bits.append("level up x%s faster" % _num(1.0 / s["level_up_needed"]))
		var lu = s["level_up"]
		if lu["power"] != 0 or lu["health"] != 0:
			bits.append("level-up +%d|+%d" % [lu["power"], lu["health"]])
		if not s["keyword_rules"].is_empty():
			bits.append("stronger keywords (%s)" % ", ".join(PackedStringArray(s["keyword_rules"].keys().map(func(k): return _rule_name(k)))))
		if not bits.is_empty():
			parts.append(("You: " if who == "player" else "Enemies: ") + ", ".join(PackedStringArray(bits)))
	return "No changes" if parts.is_empty() else "\n".join(PackedStringArray(parts))

# "impact.damage" -> "Impact"
static func _rule_name(key) -> String:
	return str(key).get_slice(".", 0).replace("_", " ").capitalize()

static func _num(f):
	return str(snapped(f, 0.01)).trim_suffix(".0")
