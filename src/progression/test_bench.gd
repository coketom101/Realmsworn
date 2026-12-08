extends RefCounted
# Champion test bench (Thomas, 2026-12-08: "a section where I can unlock everything for champions but I can control
# the level of prestige or star powers each one has, for testing"). Lives only in the sandbox profile (a separate
# save: profile["sandbox"] true, see main.use_profile), so normal progression never changes. Per champion it keeps:
#   profile["test_bench"][champion] = {"tier": -1..4, "off": [constellation node ids switched off],
#                                       "items": [{"card": base card id, "item": item id}]}
# tier -1 (or no entry) = the sandbox's usual tier (setting prestige_test_tier, else Normal); "off" empty = every
# star on, as the sandbox always had. Items go on every copy of that card in the starting deck, like level and star
# items (Progression.start_bonuses "items"). Levels, relic levels and treasure levels are set directly on the
# sandbox profile (Progression.set_level, set_relic_rank, set_treasure_level). Marks, relics and treasures are all
# owned in the sandbox, so the normal Mark and Relics tabs pick them. No UI here: src/ui/test_bench_tab.gd draws it.
const KEY = "test_bench"
const MAX_ITEMS = 24

static func active(profile) -> bool:
	return profile != null and profile.get("sandbox", false)

# The champion's entry without creating one ({} when there is none or this is not the sandbox profile).
static func peek(profile, champ) -> Dictionary:
	if not active(profile):
		return {}
	var all = profile.get(KEY, {})
	if typeof(all) != TYPE_DICTIONARY or typeof(all.get(champ)) != TYPE_DICTIONARY:
		return {}
	return all[champ]

# The champion's entry, made (and repaired) on demand.
static func entry(profile, champ) -> Dictionary:
	if typeof(profile.get(KEY)) != TYPE_DICTIONARY:
		profile[KEY] = {}
	var all = profile[KEY]
	if typeof(all.get(champ)) != TYPE_DICTIONARY:
		all[champ] = {}
	var e = all[champ]
	e["tier"] = clamp(int(e.get("tier", -1)), -1, 4)
	if typeof(e.get("off")) != TYPE_ARRAY:
		e["off"] = []
	if typeof(e.get("items")) != TYPE_ARRAY:
		e["items"] = []
	return e

static func is_off(profile, champ, node_id) -> bool:
	var e = peek(profile, champ)
	return not e.is_empty() and typeof(e.get("off")) == TYPE_ARRAY and e["off"].has(node_id)

# The tier the bench sets for the champion, -1 when it sets none.
static func tier(profile, champ) -> int:
	var e = peek(profile, champ)
	return clamp(int(e.get("tier", -1)), -1, 4) if not e.is_empty() else -1

static func items(profile, champ) -> Array:
	var e = peek(profile, champ)
	var out = []
	for pair in e.get("items", []):
		if typeof(pair) == TYPE_DICTIONARY and str(pair.get("card", "")) != "" and str(pair.get("item", "")) != "":
			out.append({"card": str(pair["card"]), "item": str(pair["item"])})
	return out

static func reset(profile, champ):
	if typeof(profile.get(KEY)) == TYPE_DICTIONARY:
		profile[KEY].erase(champ)
