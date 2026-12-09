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
#   counters_star                      multiplier on the counts star powers add (the 1-/3-star level-up head starts)
#   run_bonus                          multiplier on the shop price, healing, gold and reward-choice bonuses that
#                                      adventure powers and relics give the run (AdventureRun.run_rule)
#   unit_item_rarity                   reward and shop units arrive with an item only from this rarity up
#   star_cards_round                   star powers draw or create at most this many cards a round
#   relic_ascended (false)             Ascended relics play at the rank below (their effects fire once)
#   legendary_weight                   multiplier on how often legendary adventure powers are offered
#   items_per_card, item_scope         reward items: at most this many on a card; "card" = only on the copy picked
#   ai_level (Enemies dial)            the lowest AI level the dial's battles play at (main.ai_level)
# resolve() folds the chosen steps into one frozen block per side; a battle takes it as config "power_dials"
# (Combat.setup), and it is frozen per battle in run.state.combat like the Power Fantasy level, so changing the
# dials (any time) applies from the next battle and saved battles replay with their own numbers. Battles saved
# before the dials have no "power_dials" and keep their Power Fantasy level.
# The Power Fantasy preset must resolve to exactly today's Story level with Weaker enemies (tests/suites/power_dials.gd).

const PowerFantasy = preload("res://src/engine/power_fantasy.gd")

const DEFAULT_PRESET = "base:preset_power_fantasy"
const BALANCED_PRESET = "base:preset_balanced"
const CUSTOM = "custom"     # setting power_preset: the per-dial steps in setting power_dials
const CLASSIC = "classic"   # setting power_preset: the old Power Fantasy level + Enemy strength settings, no dials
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
	if preset != CUSTOM and not (db.power_dials.has(preset) and is_preset(db.power_dials[preset])):
		preset = DEFAULT_PRESET
	var picked = preset_steps(db, DEFAULT_PRESET if preset == CUSTOM else preset)
	if preset == CUSTOM:
		var mine = s.get("power_dials", {})
		if typeof(mine) == TYPE_DICTIONARY:
			for d in dials(db):
				if mine.has(d["id"]) and step(d, mine[d["id"]]) != null:
					picked[d["id"]] = str(mine[d["id"]])
	return {"preset": preset, "steps": picked}

# The preset whose steps equal these (so a custom choice that matches a preset is shown as that preset), else "custom".
static func matching_preset(db, picked) -> String:
	for p in presets(db):
		if preset_steps(db, p["id"]) == picked:
			return p["id"]
	return CUSTOM

# The frozen battle block for a choice (see the header): {"preset", "name", "steps", "player", "enemy",
# "strength", "reward_bonus"}. JSON-safe. Returns {} for the classic choice (no dials).
static func resolve(db, picked_choice) -> Dictionary:
	if typeof(picked_choice) != TYPE_DICTIONARY or str(picked_choice.get("preset", "")) == CLASSIC:
		return {}
	var picked = picked_choice.get("steps", {})
	var src = {"player": {}, "enemy": {}}
	var rules = {"player": {}, "enemy": {}}
	var strength = 1.0
	for d in dials(db):
		var st = step(d, picked.get(d["id"], ""))
		if st == null:
			continue
		var side_name = str(d.get("side", "player"))
		var block = st.get(side_name, {})
		if typeof(block) == TYPE_DICTIONARY:
			var b = block.duplicate(true)
			# Rule levers (Phase 2): each dial owns its own rule keys, so they add up instead of replacing each other.
			if typeof(b.get("rules")) == TYPE_DICTIONARY:
				rules[side_name].merge(b["rules"], true)
			b.erase("rules")
			src[side_name].merge(b, true)
		if side_name == "enemy":
			strength = float(st.get("strength", 1.0))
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
	return {"preset": preset, "name": str(entry.get("name", "Custom")), "steps": picked.duplicate(),
		"player": player, "enemy": src["enemy"], "strength": strength,
		"reward_bonus": float(entry.get("reward_bonus", 0.0))}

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

# The name of a dial's step with its place on the dial, e.g. "Legend (5 of 7)".
static func step_label(dial, step_id) -> String:
	var all = steps(dial)
	for i in range(all.size()):
		if str(all[i]["id"]) == str(step_id):
			return "%s (%d of %d)" % [all[i].get("name", step_id), i + 1, all.size()]
	return str(step_id)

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
