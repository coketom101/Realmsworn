extends RefCounted
# Power dials (Thomas, 2026-12-09): one power setting per part of the game, from Balanced (fair fights that need
# proactive play) through Power Fantasy (the game as it played before the dials) up to Heroic and Mythic.
# Content kind "power_dials" (content/base/power_dials.json) holds two sorts of entries:
#   dials:   {id, name, order, description, side ("player" default, or "enemy"), steps: [{id, name, order,
#            description, player|enemy: {...side numbers...}, strength (enemy dials)}]}
#   presets: {id, name, order, description, preset: {dial id: step id}, reward_bonus}
# A step's side block uses the Power Fantasy keys (power_fantasy.gd: unit_stats, champion_stats, effects, nexus,
# level_up_needed, level_up, keyword_rules) plus per-source keys for the player side:
#   effects_star, effects_power, effects_relic, effects_item   effect numbers from star powers (and items stars give),
#                                                              adventure powers (Marks, pets...), relics, card items
#   stats_item, stats_star_item                                 the Power/Health card items add (relative to unit stats)
# A side block may hold "rules": rule levers that change how things work rather than their numbers (Phase 2; read by
# Combat.dial_rule in battle and AdventureRun.dial_rule in the run). Only steps below Power Fantasy carry rules:
#   gems_round_star, gems_round_power  mana gems a star power (or an adventure power / relic) gives before this round
#                                      arrive at its Round Start instead
#   wake_round_star, wake_round_power  star powers (or adventure powers and relics) sleep until this round; their Game
#                                      Start abilities go off at its Round Start (Combat._fire_powers)
#   awake_powers                       (Powers) power ids that never sleep under wake_round_power (Champion's Call)
#   alt_win_round                      (Champions) an alternative win (op win_game) before this round waits and lands
#                                      at its Round Start, unless the battle ends first
#   nexus_win_round                    (Champions) before this round the enemy Nexus holds at 1 instead of falling
#                                      (Combat.damage_nexus), so a burst of damage can't win a Balanced battle by then
#   deck_refill                        (Cards) the first time the deck runs dry, this many cards from the starting deck
#                                      are shuffled back in once (Combat.draw_card), instead of losing to an empty deck
#   counters_star                      multiplier on the counts star powers add (the 1-/3-star level-up head starts)
#   run_bonus                          multiplier on the shop price, healing, gold and reward-choice bonuses that
#                                      adventure powers and relics give the run (AdventureRun.run_rule)
#   unit_item_rarity                   reward and shop units arrive with an item only from this rarity up
#   star_cards_round                   star powers draw or create at most this many cards a round
#   relic_ascended (false)             Ascended relics play at the rank below (their effects fire once)
#   legendary_weight                   multiplier on how often legendary adventure powers are offered
#   rarity_sheet                       a power_dials entry with "rarities" {power id: rarity}: powers are offered at
#                                      that rarity (AdventureRun.power_rarity; tools/rarity_check.py writes it)
#   items_per_card, item_scope         reward items: at most this many on a card; "card" = only on the copy picked
#   ai_level (Enemies dial)            the lowest AI level the dial's battles play at (main.ai_level)
# resolve() folds the chosen steps into one frozen block per side; a battle takes it as config "power_dials"
# (Combat.setup), and it is frozen per battle in run.state.combat like the Power Fantasy level, so changing the
# dials (any time) applies from the next battle and saved battles replay with their own numbers. Battles saved
# before the dials have no "power_dials" and keep their Power Fantasy level.
# The Power Fantasy preset must resolve to exactly today's Story level with Weaker enemies (tests/suites/power_dials.gd).
# A step may carry "tier_ramp" {tier id: level} (2026-12-18, gameplay round 4): its own numbers for that tier grow in
# with the champion's level, nothing at level 1 and in full from that level (resolve's champion_level; -1 = unknown =
# in full). Balanced's first roads use it so a fresh champion meets the plain Balanced enemy and a levelled one the
# tougher tier (level 1 on the Ashen Road won 35% with the tier in full, 69% without).

const PowerFantasy = preload("res://src/engine/power_fantasy.gd")

const DEFAULT_PRESET = "base:preset_power_fantasy"
const BALANCED_PRESET = "base:preset_balanced"
const CUSTOM = "custom"     # setting power_preset: the per-dial steps in setting power_dials
const CLASSIC = "classic"   # setting power_preset: the old Power Fantasy level + Enemy strength settings, no dials
# Advanced numbers (phase 4): the numbers of a dial's steps that the Settings page lets you set yourself.
# key -> [label, min, max, step]. "strength" is the enemy dial's own strength number.
const NUMBER_INFO = {
	"champion_stats": ["Champion stats", 0.5, 3.0, 0.05], "unit_stats": ["Follower stats", 0.5, 3.0, 0.05],
	"nexus": ["Nexus health", 0.5, 3.0, 0.05], "level_up_needed": ["Level-up target", 0.5, 2.0, 0.05],
	"effects": ["Card effects", 0.25, 3.0, 0.05], "effects_star": ["Star power effects", 0.25, 3.0, 0.05],
	"effects_power": ["Adventure power effects", 0.25, 3.0, 0.05], "effects_relic": ["Relic effects", 0.25, 3.0, 0.05],
	"effects_item": ["Item effects", 0.25, 3.0, 0.05], "stats_item": ["Item stats", 0.25, 3.0, 0.05],
	"stats_star_item": ["Star item stats", 0.25, 3.0, 0.05], "sheet_weight": ["Balanced card sheet", 0.0, 1.0, 0.25],
	"strength": ["Enemy strength", 0.5, 2.0, 0.05]}
# Difficulty tier panels (phase 4, Thomas: "choose multiplier of health, starting mana, keywords, power, extra"):
# settings power_tiers {tier id: {key: value}} on top of the dials for adventures of that tier.
#   key -> [label, min, max, step, default]
const TIER_INFO = {
	"enemy_nexus": ["Enemy Nexus health", 0.5, 3.0, 0.1, 1.0], "enemy_stats": ["Enemy unit stats", 0.5, 3.0, 0.1, 1.0],
	"enemy_effects": ["Enemy effects", 0.25, 3.0, 0.1, 1.0], "enemy_gems": ["Enemy starting mana", 0, 3, 1, 0],
	"enemy_keywords": ["Enemy keyword boosts", 0, 2, 1, 0], "player_nexus": ["Your Nexus health", 0.5, 3.0, 0.1, 1.0],
	"player_stats": ["Your unit stats", 0.5, 3.0, 0.1, 1.0], "player_effects": ["Your effects", 0.25, 3.0, 0.1, 1.0],
	"player_gems": ["Your starting mana", 0, 3, 1, 0], "player_keywords": ["Your keyword boosts", 0, 2, 1, 0],
	"gold": ["Battle gold", 0.5, 3.0, 0.1, 1.0]}
# Keyword boosts: each point adds 1 to these keyword rules (the Story level's three).
const BOOST_RULES = ["impact.damage", "lifesteal.extra", "overwhelm.extra"]
const EFFECT_KEYS = {"effects_star": "star", "effects_power": "power", "effects_relic": "relic", "effects_item": "item"}
const STAT_KEYS = {"stats_item": "item", "stats_star_item": "star"}

static func is_dial(entry) -> bool:
	return typeof(entry) == TYPE_DICTIONARY and entry.has("steps")

static func is_preset(entry) -> bool:
	return typeof(entry) == TYPE_DICTIONARY and entry.has("preset")

static func _ordered(db, want_dials: bool) -> Array:
	var out = []
	for id in db.power_dials:
		var e = db.power_dials[id]
		if (is_dial(e) if want_dials else is_preset(e)):
			out.append(e)
	out.sort_custom(func(a, b):
		var oa = int(a.get("order", 0))
		var ob = int(b.get("order", 0))
		return oa < ob if oa != ob else str(a["id"]) < str(b["id"]))
	return out

# The dials in display order.
static func dials(db) -> Array:
	return _ordered(db, true)

# The presets in display order.
static func presets(db) -> Array:
	return _ordered(db, false)

# A dial's steps in order.
static func steps(dial) -> Array:
	var out = dial.get("steps", []).duplicate()
	out.sort_custom(func(a, b): return int(a.get("order", 0)) < int(b.get("order", 0)))
	return out

static func step(dial, step_id) -> Variant:
	for s in dial.get("steps", []):
		if str(s.get("id", "")) == str(step_id):
			return s
	return null

# The step a preset puts each dial at (dials a preset does not name sit at the default preset's step).
static func preset_steps(db, preset_id) -> Dictionary:
	var out = {}
	var fallback = db.power_dials.get(DEFAULT_PRESET, {}).get("preset", {})
	var mine = db.power_dials.get(str(preset_id), {}).get("preset", {})
	for d in dials(db):
		var sid = str(mine.get(d["id"], fallback.get(d["id"], "")))
		if step(d, sid) == null:
			sid = str(fallback.get(d["id"], ""))
		if step(d, sid) == null:
			var all = steps(d)
			sid = str(all[0]["id"]) if not all.is_empty() else ""
		out[d["id"]] = sid
	return out

# What the settings ask for: {"preset": preset id | "custom" | "classic", "steps": {dial id: step id}}.
# settings: profile["settings"] (power_preset, power_dials).
static func choice(db, settings) -> Dictionary:
	var s = settings if typeof(settings) == TYPE_DICTIONARY else {}
	var preset = str(s["power_preset"]) if s.has("power_preset") else legacy_preset(s)
	if preset == CLASSIC:
		return {"preset": CLASSIC, "steps": {}}
	var tiers = s.get("power_tiers", {})
	if preset != CUSTOM and not (db.power_dials.has(preset) and is_preset(db.power_dials[preset])):
		preset = DEFAULT_PRESET
	var picked = preset_steps(db, DEFAULT_PRESET if preset == CUSTOM else preset)
	if preset == CUSTOM:
		var mine = s.get("power_dials", {})
		if typeof(mine) == TYPE_DICTIONARY:
			for d in dials(db):
				if mine.has(d["id"]) and step(d, mine[d["id"]]) != null:
					picked[d["id"]] = str(mine[d["id"]])
	var out = {"preset": preset, "steps": picked}
	# Advanced numbers belong to the custom choice only; tier panels go with any preset.
	var over = s.get("power_overrides", {})
	if preset == CUSTOM and typeof(over) == TYPE_DICTIONARY and not over.is_empty():
		out["overrides"] = over.duplicate(true)
	if typeof(tiers) == TYPE_DICTIONARY and not tiers.is_empty():
		out["tiers"] = tiers.duplicate(true)
	return out

# The preset whose steps equal these (so a custom choice that matches a preset is shown as that preset), else "custom".
static func matching_preset(db, picked) -> String:
	for p in presets(db):
		if preset_steps(db, p["id"]) == picked:
			return p["id"]
	return CUSTOM

# The frozen battle block for a choice (see the header): {"preset", "name", "steps", "player", "enemy",
# "strength", "reward_bonus"}. JSON-safe. Returns {} for the classic choice (no dials).
static func resolve(db, picked_choice, tier_id = "", champion_level = -1) -> Dictionary:
	if typeof(picked_choice) != TYPE_DICTIONARY or str(picked_choice.get("preset", "")) == CLASSIC:
		return {}
	var picked = picked_choice.get("steps", {})
	var overrides = picked_choice.get("overrides", {})
	var src = {"player": {}, "enemy": {}}
	var rules = {"player": {}, "enemy": {}}
	var strength = 1.0
	var step_tier = {}
	for d in dials(db):
		var st = step(d, picked.get(d["id"], ""))
		if st == null:
			continue
		# A step's own numbers for this difficulty tier ("tiers": {tier id: {TIER_INFO key: n}}; phase 5 tuning).
		if str(tier_id) != "" and typeof(st.get("tiers")) == TYPE_DICTIONARY and typeof(st["tiers"].get(tier_id)) == TYPE_DICTIONARY:
			step_tier = merge_tier(step_tier, ramped(st, tier_id, champion_level))
		var side_name = str(d.get("side", "player"))
		var block = st.get(side_name, {})
		# Advanced numbers: your own values for this dial's numbers replace the step's.
		var mine = overrides.get(d["id"], {}) if typeof(overrides) == TYPE_DICTIONARY else {}
		if typeof(mine) == TYPE_DICTIONARY and not mine.is_empty() and typeof(block) == TYPE_DICTIONARY:
			block = block.duplicate(true)
			for k in mine:
				if NUMBER_INFO.has(k) and k != "strength":
					block[k] = clamp(float(mine[k]), float(NUMBER_INFO[k][1]), float(NUMBER_INFO[k][2]))
		if typeof(block) == TYPE_DICTIONARY:
			var b = block.duplicate(true)
			# Rule levers (Phase 2): each dial owns its own rule keys, so they add up instead of replacing each other.
			if typeof(b.get("rules")) == TYPE_DICTIONARY:
				rules[side_name].merge(b["rules"], true)
			b.erase("rules")
			src[side_name].merge(b, true)
		if side_name == "enemy":
			strength = float(st.get("strength", 1.0))
			if typeof(mine) == TYPE_DICTIONARY and mine.has("strength"):
				strength = clamp(float(mine["strength"]), float(NUMBER_INFO["strength"][1]), float(NUMBER_INFO["strength"][2]))
	# A difficulty tier's own panel goes on top of the dials (multipliers, starting mana, keyword boosts).
	var tier = merge_tier(step_tier, _tier_numbers(picked_choice, tier_id))
	_apply_tier(src, rules, tier)
	# Per-source effect and item-stat numbers become "by" and "stats_by" (Combat.effect_amount, Combat.base_stat).
	var player = src["player"]
	var by = {"card": float(player.get("effects", 1.0))}
	for k in EFFECT_KEYS:
		by[EFFECT_KEYS[k]] = float(player.get(k, by["card"]))
		player.erase(k)
	player["by"] = by
	var stats_by = {}
	for k in STAT_KEYS:
		if player.has(k):
			stats_by[STAT_KEYS[k]] = float(player[k])
			player.erase(k)
	if not stats_by.is_empty():
		player["stats_by"] = stats_by
	for side_name in rules:
		if not rules[side_name].is_empty():
			src[side_name]["rules"] = rules[side_name]
	var preset = str(picked_choice.get("preset", CUSTOM))
	var entry = db.power_dials.get(preset, {})
	var out = {"preset": preset, "name": str(entry.get("name", "Custom")), "steps": picked.duplicate(),
		"player": player, "enemy": src["enemy"], "strength": strength,
		"reward_bonus": float(entry.get("reward_bonus", 0.0))}
	if not tier.is_empty():
		out["tier"] = str(tier_id)
		if not is_equal_approx(float(tier.get("gold", 1.0)), 1.0):
			out["gold_mult"] = float(tier["gold"])
	return out

# A step's numbers for a tier, eased toward no change while the champion is below the step's tier_ramp level:
# multipliers move toward 1 and added gems or keyword boosts toward 0, in a straight line from level 1 (none) to the
# ramp level (all of it).
static func ramped(st, tier_id, champion_level) -> Dictionary:
	var nums = st["tiers"][tier_id]
	var ramp = st.get("tier_ramp", {})
	var full = int(ramp.get(tier_id, 0)) if typeof(ramp) == TYPE_DICTIONARY else 0
	if full <= 1 or champion_level < 1 or champion_level >= full:
		return nums
	var f = float(champion_level - 1) / float(full - 1)
	var out = {}
	for k in nums:
		var adds = str(k).ends_with("_gems") or str(k).ends_with("_keywords")
		out[k] = round(float(nums[k]) * f) if adds else 1.0 + (float(nums[k]) - 1.0) * f
	return out

# The difficulty tiers (content entry with "tiers": [{id, name, min, max, nightmare}]) in order.
static func tiers(db) -> Array:
	for id in db.power_dials:
		var e = db.power_dials[id]
		if typeof(e) == TYPE_DICTIONARY and typeof(e.get("tiers")) == TYPE_ARRAY:
			return e["tiers"]
	return []

# The tier an adventure belongs to ("" when none fits: encounters, modes without a difficulty).
static func tier_for(db, adventure) -> String:
	if typeof(adventure) != TYPE_DICTIONARY or not adventure.has("difficulty"):
		return ""
	var d = int(adventure.get("difficulty", 0))
	var nm = bool(adventure.get("nightmare", false))
	for t in tiers(db):
		if bool(t.get("nightmare", false)) == nm and d >= int(t.get("min", 0)) and d <= int(t.get("max", 99)):
			return str(t["id"])
	return ""

# A tier's numbers from the choice, each clamped to its range; {} when the tier has none set.
static func _tier_numbers(picked_choice, tier_id) -> Dictionary:
	var all = picked_choice.get("tiers", {})
	if str(tier_id) == "" or typeof(all) != TYPE_DICTIONARY or typeof(all.get(tier_id)) != TYPE_DICTIONARY:
		return {}
	var out = {}
	for k in all[tier_id]:
		if TIER_INFO.has(k):
			var v = clamp(float(all[tier_id][k]), float(TIER_INFO[k][1]), float(TIER_INFO[k][2]))
			if not is_equal_approx(v, float(TIER_INFO[k][4])):
				out[k] = v
	return out

# Folds a tier panel into the side blocks: multipliers on stats, effects and Nexus, starting mana gems, keyword boosts.
# Two sets of tier numbers on top of each other: multipliers multiply, starting gems and keyword boosts add up
# (each clamped to its TIER_INFO range).
static func merge_tier(a, b) -> Dictionary:
	var out = {}
	for k in TIER_INFO:
		if not (a.has(k) or b.has(k)):
			continue
		var adds = k.ends_with("_gems") or k.ends_with("_keywords")
		var v = (float(a.get(k, 0)) + float(b.get(k, 0))) if adds else float(a.get(k, 1.0)) * float(b.get(k, 1.0))
		out[k] = clamp(v, float(TIER_INFO[k][1]), float(TIER_INFO[k][2]))
	return out

static func _apply_tier(src, rules, tier):
	if tier.is_empty():
		return
	for side_name in ["player", "enemy"]:
		var b = src[side_name]
		var pre = side_name + "_"
		if tier.has(pre + "nexus"):
			b["nexus"] = float(b.get("nexus", 1.0)) * tier[pre + "nexus"]
		if tier.has(pre + "stats"):
			for k in ["unit_stats", "champion_stats"]:
				b[k] = float(b.get(k, 1.0)) * tier[pre + "stats"]
		if tier.has(pre + "effects"):
			# player effects scale every source; per-source keys are folded in resolve() after this
			for k in ["effects"] + (EFFECT_KEYS.keys() if side_name == "player" else []):
				if k == "effects" or b.has(k):
					b[k] = float(b.get(k, 1.0)) * tier[pre + "effects"]
		if tier.has(pre + "gems"):
			b["start_gems"] = int(tier[pre + "gems"])
		if tier.has(pre + "keywords"):
			var kr = b.get("keyword_rules", {}).duplicate()
			for r in BOOST_RULES:
				kr[r] = int(kr.get(r, 0)) + int(tier[pre + "keywords"])
			b["keyword_rules"] = kr

# The resolved Power Fantasy side block (power_fantasy.gd side()) for a frozen dial block.
static func side(frozen, side_name, override = {}, mult = {}) -> Dictionary:
	var m = mult
	if side_name == "enemy":
		m = PowerFantasy.with_strength(mult, float(frozen.get("strength", 1.0)))
	return PowerFantasy.side_from("dials", str(frozen.get("name", "")), frozen.get(side_name, {}), override, m)

# "Champions: Legend, Star powers: Radiant, ..." for buttons and the battle log.
static func describe(db, picked) -> String:
	var parts = []
	for d in dials(db):
		var st = step(d, picked.get(d["id"], ""))
		if st != null:
			parts.append("%s: %s" % [d.get("name", d["id"]), st.get("name", st["id"])])
	return ", ".join(PackedStringArray(parts))

# Settings changes. Each returns the settings dictionary it changed.
static func set_preset(settings, preset_id):
	settings["power_preset"] = str(preset_id)
	return settings

# Moves one dial: the choice becomes custom unless the new steps equal a preset.
static func set_dial(db, settings, dial_id, step_id):
	var now = choice(db, settings)
	var picked = now["steps"].duplicate() if now["preset"] != CLASSIC else preset_steps(db, DEFAULT_PRESET)
	picked[str(dial_id)] = str(step_id)
	var match_id = matching_preset(db, picked)
	settings["power_preset"] = match_id
	if match_id == CUSTOM:
		settings["power_dials"] = picked
	return settings

# The numbers a dial's Advanced panel shows: [key, value now] for every NUMBER_INFO key its steps use, the value from
# your own number or the chosen step (missing keys read 1.0, the enemy strength the step's strength).
static func dial_numbers(db, settings, dial) -> Array:
	var now = choice(db, settings)
	var side_name = str(dial.get("side", "player"))
	var keys = []
	for st in dial.get("steps", []):
		for k in st.get(side_name, {}):
			if NUMBER_INFO.has(k) and not keys.has(k):
				keys.append(k)
		if side_name == "enemy" and st.has("strength") and not keys.has("strength"):
			keys.append("strength")
	var st_now = step(dial, now["steps"].get(dial["id"], ""))
	var mine = now.get("overrides", {}).get(dial["id"], {})
	var out = []
	for k in keys:
		var v = 1.0
		if st_now != null:
			v = float(st_now.get("strength", 1.0)) if k == "strength" else float(st_now.get(side_name, {}).get(k, 0.0 if k == "sheet_weight" else 1.0))
		if mine.has(k):
			v = float(mine[k])
		out.append([k, v])
	return out

# Sets one of a dial's numbers yourself: the choice becomes custom (keeping the current steps).
static func set_number(db, settings, dial_id, key, value):
	var now = choice(db, settings)
	if now["preset"] != CUSTOM:
		settings["power_dials"] = (now["steps"] if now["preset"] != CLASSIC else preset_steps(db, DEFAULT_PRESET)).duplicate()
		settings["power_preset"] = CUSTOM
		settings["power_overrides"] = {}
	var over = settings.get("power_overrides", {})
	var mine = over.get(str(dial_id), {})
	var info = NUMBER_INFO.get(str(key), [str(key), 0.1, 10.0, 0.05])
	mine[str(key)] = snappedf(clamp(float(value), float(info[1]), float(info[2])), 0.01)
	over[str(dial_id)] = mine
	settings["power_overrides"] = over
	return settings

# Drops your own numbers of one dial (back to its step's).
static func reset_numbers(settings, dial_id):
	var over = settings.get("power_overrides", {})
	if typeof(over) == TYPE_DICTIONARY:
		over.erase(str(dial_id))
	return settings

# A tier panel's numbers: [key, value] for every TIER_INFO key.
static func tier_numbers(settings, tier_id) -> Array:
	var mine = settings.get("power_tiers", {}).get(str(tier_id), {}) if typeof(settings.get("power_tiers", {})) == TYPE_DICTIONARY else {}
	var out = []
	for k in TIER_INFO:
		out.append([k, float(mine.get(k, TIER_INFO[k][4]))])
	return out

# Sets one number of a tier panel (the default value removes it).
static func set_tier_number(settings, tier_id, key, value):
	if not TIER_INFO.has(str(key)):
		return settings
	var info = TIER_INFO[str(key)]
	var v = snappedf(clamp(float(value), float(info[1]), float(info[2])), 0.01)
	var all = settings.get("power_tiers", {})
	var mine = all.get(str(tier_id), {})
	if is_equal_approx(v, float(info[4])):
		mine.erase(str(key))
	else:
		mine[str(key)] = v
	if mine.is_empty():
		all.erase(str(tier_id))
	else:
		all[str(tier_id)] = mine
	settings["power_tiers"] = all
	return settings

# The quick switch (battle menu, adventure pages): Balanced <-> Power Fantasy.
static func toggle_balanced(db, settings):
	var now = str(choice(db, settings)["preset"])
	return set_preset(settings, DEFAULT_PRESET if now == BALANCED_PRESET else BALANCED_PRESET)

# Old saves (before the dials) chose a Power Fantasy level and an Enemy strength. The default pair (Story, Weaker)
# is the Power Fantasy preset; Heroic or Mythic with Weaker enemies are those presets; anything else stays on the
# classic settings, so nobody's game changes.
static func migrate(settings):
	if typeof(settings) != TYPE_DICTIONARY or settings.has("power_preset"):
		return settings
	settings["power_preset"] = legacy_preset(settings)
	return settings

# The preset that plays exactly like a profile's old Power Fantasy level and Enemy strength (see migrate).
static func legacy_preset(settings) -> String:
	var level = str(settings.get("power_fantasy", PowerFantasy.DEFAULT))
	var strength = str(settings.get("enemy_strength", PowerFantasy.ENEMY_STRENGTH_DEFAULT))
	var map = {"base:power_story": DEFAULT_PRESET, "base:power_heroic": "base:preset_heroic", "base:power_mythic": "base:preset_mythic"}
	return map[level] if map.has(level) and strength == PowerFantasy.ENEMY_STRENGTH_DEFAULT else CLASSIC
