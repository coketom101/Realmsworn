extends RefCounted
# Progression's base layer (src/progression/progression.gd is the entry point; progression_rewards.gd builds on this):
# the profile it works on, champion records and levels, currencies, constellations, prestige, unlocks, and
# duplicates and overflow. Works on the profile Dictionary; all numbers come from content.

# Champion levels, XP, unlocks, level rewards and relic loadouts. Works on the profile Dictionary;
# all numbers come from content (progression.json, champions.json), never from code.
const WinMarks = preload("res://src/progression/win_marks.gd")
const RunRecords = preload("res://src/progression/run_records.gd")
const IntroFeatures = preload("res://src/progression/intro_features.gd")
const RelicRanks = preload("res://src/progression/relic_ranks.gd")
const RelicForge = preload("res://src/progression/relic_forge.gd")
const TreasureLevels = preload("res://src/progression/treasure_levels.gd")
const World = preload("res://src/adventure/world.gd")
const Journeys = preload("res://src/progression/journeys.gd")
const Marks = preload("res://src/progression/marks.gd")
const RunExtras = preload("res://src/adventure/run_extras.gd")
const Ascent = preload("res://src/adventure/ascent.gd")
const StarEffects = preload("res://src/progression/star_effects.gd")
const Prestige = preload("res://src/progression/prestige.gd")
const GirlfriendMode = preload("res://src/progression/girlfriend_mode.gd")
const Pets = preload("res://src/progression/pets.gd")
const Stronghold = preload("res://src/progression/stronghold.gd")
const TeamBook = preload("res://src/progression/team_book.gd")
const GildedBook = preload("res://src/progression/gilded_book.gd")
const TestBench = preload("res://src/progression/test_bench.gd")
const StarSets = preload("res://src/progression/star_sets.gd")
const UnlockLadder = preload("res://src/progression/unlock_ladder.gd")
var db
var profile

# ---------- champion records ----------
func record(champ_id):
	var all = profile["champions"]
	if not all.has(champ_id):
		all[champ_id] = {"xp": 0, "adventures": {}}
	var r = all[champ_id]
	r["xp"] = int(r.get("xp", 0))
	if not r.has("adventures"):
		r["adventures"] = {}
	return r

func template(champ_id):
	return db.progression[db.champions[champ_id].get("progression", "base:default_levels")]

func max_level(champ_id):
	return int(template(champ_id).get("max_level", 50))

# Level reached with the given total XP. Level 1 needs 0 XP.
func level_for_xp(champ_id, xp):
	var steps = template(champ_id)["xp_to_next"]
	var top = max_level(champ_id)
	var level = 1
	var need = 0
	while level < top and level - 1 < steps.size():
		need += int(steps[level - 1])
		if xp < need:
			break
		level += 1
	return level

func level(champ_id):
	return level_for_xp(champ_id, record(champ_id)["xp"])

# Sandbox only: jump straight to a level.
func set_level(champ_id, lvl):
	if not profile.get("sandbox", false):
		return false
	record(champ_id)["xp"] = total_xp_for_level(champ_id, clamp(int(lvl), 1, max_level(champ_id)))
	return true

func total_xp_for_level(champ_id, lvl):
	var steps = template(champ_id)["xp_to_next"]
	var total = 0
	for i in range(min(lvl - 1, steps.size())):
		total += int(steps[i])
	return total

# Returns [xp into this level, xp needed for the next level]; needed is 0 at max level.
func xp_progress(champ_id):
	var lvl = level(champ_id)
	var xp = record(champ_id)["xp"]
	if lvl >= max_level(champ_id):
		return [0, 0]
	var start = total_xp_for_level(champ_id, lvl)
	return [xp - start, total_xp_for_level(champ_id, lvl + 1) - start]

# Level rewards may pay currencies once, when the level is reached (2026-12-12 engagement round 10: every level of
# the default track gives something; the levels with no run bonus pay gemstones, stardust, wild fragments...).
func _pay_level_currencies(champ_id, reward):
	var cur = reward.get("currencies", {})
	if typeof(cur) != TYPE_DICTIONARY:
		return
	for name in cur:
		if int(cur[name]) > 0:
			gain(champ_id, str(name), int(cur[name]))

# ---------- currencies ----------
# Champion fragments are stored as "fragments:<champion id>"; other currencies by name.
func currency_key(champ_id, name):
	return "fragments:" + champ_id if name == "fragments" else name

func currency(key):
	if profile.get("sandbox", false):
		return 99999
	return int(profile["currencies"].get(key, 0))

func add_currency(key, amount):
	profile["currencies"][key] = max(0, currency(key) + int(amount))

func economy():
	var id = profile.get("settings", {}).get("economy", "base:economy_normal")
	if db.economy.has(id):
		return db.economy[id]
	return db.economy.values()[0] if not db.economy.is_empty() else {}

# ---------- constellations ----------
func constellations_for(champ_id):
	# an index by champion, rebuilt when the content (or its number of constellations) changes: walking every
	# constellation for each champion made screens and quest checks that visit all champions slow
	if not is_same(_by_champ_db, db) or _by_champ_n != db.constellations.size():
		_by_champ_db = db
		_by_champ_n = db.constellations.size()
		_by_champ = {}
		for id in db.constellations:
			var c = db.constellations[id]["champion"]
			if not _by_champ.has(c):
				_by_champ[c] = []
			_by_champ[c].append(id)
		for c in _by_champ:
			_by_champ[c] = StarSets.in_order(db, _by_champ[c])
	return _by_champ.get(champ_id, []).duplicate()

var _by_champ = {}
var _by_champ_db = null
var _by_champ_n = -1

func active_constellation(champ_id):
	var chosen = profile["active_constellation"].get(champ_id, "")
	if db.constellations.has(chosen) and db.constellations[chosen]["champion"] == champ_id:
		return chosen
	var options = constellations_for(champ_id)
	for id in options:
		if db.constellations[id].get("default", false):
			return id
	return options[0] if not options.is_empty() else ""

func set_active_constellation(champ_id, const_id):
	if not constellations_for(champ_id).has(const_id):
		return false
	profile["active_constellation"][champ_id] = const_id
	return true

# The cards the champion starts an adventure with, as its chosen star set changes them (src/progression/star_sets.gd).
func starting_deck(champ_id) -> Array:
	return StarSets.deck_list(db, champ_id, active_constellation(champ_id))

# The unlocked stars of a constellation at Normal (a spare star set uses the champion's own record).
func lit_nodes(const_id) -> Array:
	return profile["constellations"].get(StarSets.home(db, const_id), [])

func const_node(const_id, node_id) -> Variant:
	for n in db.constellations[const_id]["nodes"]:
		if n["id"] == node_id:
			return n
	return null

func all_stars_free():
	return profile.get("sandbox", false) or profile.get("settings", {}).get("all_stars", false)

# Whether a star is lit at the champion's current prestige tier (at Normal: the plain unlock). After a prestige, the
# tier's main and bonus stars start unlit and are bought again (their earlier versions stay on, see node_tier);
# other node kinds (regional, custom) keep their Normal unlock.
func node_unlocked(const_id, node_id):
	if all_stars_free():
		return not _bench_off(const_id, node_id)
	var champ = db.constellations[const_id]["champion"] if db.constellations.has(const_id) else ""
	var tier = prestige_tier(champ) if champ != "" else 0
	if tier > 0 and _prestige_node(const_id, node_id):
		return prestige_record(champ)["lit"].has(node_id)
	return lit_nodes(const_id).has(node_id)

# A star the sandbox test bench switched off for this constellation's champion (never off outside the sandbox).
func _bench_off(const_id, node_id) -> bool:
	if not TestBench.active(profile) or not db.constellations.has(const_id):
		return false
	return TestBench.is_off(profile, db.constellations[const_id]["champion"], node_id)

func _prestige_node(const_id, node_id) -> bool:
	var n = const_node(const_id, node_id)
	return n != null and str(n.get("kind", "")) in ["star", "bonus"]

func why_cannot_unlock(const_id, node_id):
	var n = const_node(const_id, node_id)
	if n == null:
		return "No such star."
	if node_unlocked(const_id, node_id):
		return "Already unlocked."
	for req in n.get("requires", []):
		if not node_unlocked(const_id, req):
			return "Unlock %s first." % const_node(const_id, req)["name"]
	var champ = db.constellations[const_id]["champion"]
	var cost = node_cost(const_id, node_id)
	for name in cost:
		var need = int(cost[name])
		var have = currency(currency_key(champ, name))
		if name == "fragments" and economy().get("wild_fragment_substitute", true):
			have += currency("wild_fragments")
		if have < need:
			return "Not enough %s (%d / %d)." % [name.replace("_", " "), have, need]
	return ""

func unlock_node(const_id, node_id):
	if why_cannot_unlock(const_id, node_id) != "":
		return false
	var champ = db.constellations[const_id]["champion"]
	var cost = node_cost(const_id, node_id)
	for name in cost:
		var need = int(cost[name])
		var key = currency_key(champ, name)
		var own = min(need, currency(key))
		add_currency(key, -own)
		if need > own:
			add_currency("wild_fragments", -(need - own))
	if prestige_tier(champ) > 0 and _prestige_node(const_id, node_id):
		var rec = prestige_record(champ)
		rec["lit"].append(node_id)
		return true
	var list = lit_nodes(const_id)
	list.append(node_id)
	profile["constellations"][StarSets.home(db, const_id)] = list
	return true

# A node's price at the champion's prestige tier (its normal price times the tier's cost multiplier).
func node_cost(const_id, node_id) -> Dictionary:
	var n = const_node(const_id, node_id)
	if n == null:
		return {}
	var champ = db.constellations[const_id]["champion"]
	var tier = prestige_tier(champ)
	if tier > 0 and _prestige_node(const_id, node_id):
		return Prestige.tier_cost(n.get("cost", {}), tier, prestige_rules())
	return n.get("cost", {})

# Effects of the unlocked stars in the champion's active constellation.
# A star that `replaces` another (e.g. 3-star power replacing the 1-star) hides the replaced star's effect.
func constellation_effects(champ_id):
	var const_id = active_constellation(champ_id)
	if const_id == "":
		return []
	var tier = prestige_tier(champ_id)
	var on = {}
	for n in db.constellations[const_id]["nodes"]:
		# after a prestige every main and bonus star stays on (at its tier, see node_tier)
		if node_unlocked(const_id, n["id"]) or (tier > 0 and _prestige_node(const_id, n["id"]) and not _bench_off(const_id, n["id"])):
			on[n["id"]] = true
	var replaced = {}
	for n in db.constellations[const_id]["nodes"]:
		if n.has("replaces") and on.has(n["id"]):
			replaced[n["replaces"]] = true
	var out = []
	for n in db.constellations[const_id]["nodes"]:
		if on.has(n["id"]) and not replaced.has(n["id"]):
			out.append(Prestige.tier_effect(db, n.get("effect", {}), node_tier(champ_id, const_id, n["id"])))
	return out

# The effects of the active constellation with every star up to `star_count` (and, if asked, every bonus node),
# whatever the profile has unlocked. Higher stars that replace lower ones still replace them.
func fixed_constellation_effects(champ_id, star_count, bonus_nodes = false):
	var const_id = active_constellation(champ_id)
	if const_id == "":
		return []
	var on = {}
	for n in db.constellations[const_id]["nodes"]:
		if n["kind"] == "star":
			if int(n.get("star", 0)) <= star_count:
				on[n["id"]] = true
		elif bonus_nodes:
			on[n["id"]] = true
	var replaced = {}
	for n in db.constellations[const_id]["nodes"]:
		if n.has("replaces") and on.has(n["id"]):
			replaced[n["replaces"]] = true
	var out = []
	for n in db.constellations[const_id]["nodes"]:
		if on.has(n["id"]) and not replaced.has(n["id"]):
			out.append(n.get("effect", {}))
	return out

func stars(champ_id):
	var const_id = active_constellation(champ_id)
	var count = 0
	if const_id == "":
		return 0
	if prestige_tier(champ_id) > 0 and TestBench.peek(profile, champ_id).get("off", []).is_empty():
		return 6   # a prestiged champion keeps every star power (and what needs stars, such as Mark slots)
	for n in db.constellations[const_id]["nodes"]:
		if n["kind"] == "star" and node_unlocked(const_id, n["id"]):
			count = max(count, int(n.get("star", 0)))
	return count

# ---------- prestige (src/progression/prestige.gd) ----------
# profile["prestige"][champion] = {"tier": 0-4, "lit": [main and bonus star node ids bought at that tier]}.
func prestige_rules():
	return Prestige.rules_from(economy())

# Puts the active economy's prestige rules on the content db; tier versions built with other rules are rebuilt.
func sync_prestige_rules():
	var rules = prestige_rules()
	if JSON.stringify(rules) == JSON.stringify(db.prestige_rules):
		return
	db.prestige_rules = rules
	for kind in [db.powers, db.items]:
		for id in kind.keys():
			if str(id).contains(Prestige.SEP):
				kind.erase(id)

func prestige_record(champ_id) -> Dictionary:
	if typeof(profile.get("prestige")) != TYPE_DICTIONARY:
		profile["prestige"] = {}
	var all = profile["prestige"]
	if typeof(all.get(champ_id)) != TYPE_DICTIONARY:
		all[champ_id] = {"tier": 0, "lit": []}
	var r = all[champ_id]
	r["tier"] = clamp(int(r.get("tier", 0)), 0, Prestige.MAX_TIER)
	if typeof(r.get("lit")) != TYPE_ARRAY:
		r["lit"] = []
	return r

# The champion's prestige tier (0 Normal .. 4 Diamond). With every star free (sandbox, "all stars" setting) the
# setting "prestige_test_tier" picks the tier to test.
func prestige_tier(champ_id) -> int:
	var bench = TestBench.tier(profile, champ_id)
	if bench >= 0:
		return clamp(bench, 0, Prestige.MAX_TIER)
	if all_stars_free():
		var t = int(profile.get("settings", {}).get("prestige_test_tier", 0))
		if t > 0:
			return clamp(t, 0, Prestige.MAX_TIER)
	var all = profile.get("prestige", {})
	if typeof(all) != TYPE_DICTIONARY or typeof(all.get(champ_id)) != TYPE_DICTIONARY:
		return 0
	return clamp(int(all[champ_id].get("tier", 0)), 0, Prestige.MAX_TIER)

# The tier a node's effect plays at: the champion's tier when the node is lit there, else the tier below (every
# main and bonus star was lit at the tier below before the prestige). Normal for other node kinds.
func node_tier(champ_id, const_id, node_id) -> int:
	var tier = prestige_tier(champ_id)
	if tier <= 0 or not _prestige_node(const_id, node_id):
		return 0
	return tier if node_unlocked(const_id, node_id) else tier - 1

# Main stars lit at the current tier (0-6), for the star row after a prestige.
func prestige_stars(champ_id) -> int:
	var const_id = active_constellation(champ_id)
	if const_id == "":
		return 0
	var count = 0
	for n in db.constellations[const_id]["nodes"]:
		if n["kind"] == "star" and node_unlocked(const_id, n["id"]):
			count = max(count, int(n.get("star", 0)))
	return count

# "" when the champion can prestige now: every main and bonus star of its active constellation lit at its tier.
func why_cannot_prestige(champ_id) -> String:
	if not db.champions.has(champ_id):
		return "No such champion."
	var tier = prestige_tier(champ_id)
	if tier >= Prestige.MAX_TIER:
		return "Already at Diamond, the highest tier."
	if all_stars_free():
		return "Prestige is for real progress: turn off free stars (sandbox or the all-stars setting) first."
	var const_id = active_constellation(champ_id)
	if const_id == "":
		return "This champion has no constellation."
	var missing = 0
	for n in db.constellations[const_id]["nodes"]:
		if str(n.get("kind", "")) in ["star", "bonus"] and not node_unlocked(const_id, n["id"]):
			missing += 1
	if missing > 0:
		return "Light every star and bonus star first (%d to go)." % missing
	return ""

# "" when a run with this champion may start at that prestige adventure tier (up to the champion's own tier).
func why_no_prestige_run(champ_id, tier) -> String:
	if int(tier) <= 0:
		return ""
	if int(tier) > Prestige.MAX_TIER:
		return "No such tier."
	if int(tier) > prestige_tier(champ_id):
		return "%s adventures open when this champion reaches %s." % [Prestige.tier_name(tier), Prestige.tier_name(tier)]
	return ""

# Moves the champion to the next tier: the tier's star count starts at 0, every power earned stays on.
func prestige(champ_id) -> bool:
	if why_cannot_prestige(champ_id) != "":
		return false
	var rec = prestige_record(champ_id)
	rec["tier"] = int(rec["tier"]) + 1
	rec["lit"] = []
	return true

# ---------- unlocks ----------
func why_locked(champ_id):
	var req = db.champions[champ_id].get("unlock", {})
	if req.is_empty() or profile.get("sandbox", false):
		return ""
	var adv = profile["adventures"]
	var need = unlock_wins(champ_id)
	if adv["won"] < need and not profile.get("unlock_kept", []).has(champ_id):
		return "Win %d adventure(s) to unlock." % need
	for champ in req.get("champion_level", {}):
		if level(champ) < int(req["champion_level"][champ]):
			return "Reach level %d with %s to unlock." % [int(req["champion_level"][champ]), db.champions[champ]["name"]]
	return ""

func is_unlocked(champ_id):
	return why_locked(champ_id) == ""

# Adventures won that open a champion: its own "adventures_won", or under the unlock ladder (engagement round 12,
# src/progression/unlock_ladder.gd) its region or set's step when its own unlock asks for wins only.
func unlock_wins(champ_id) -> int:
	var champ = db.champions.get(champ_id, {})
	var req = champ.get("unlock", {})
	if typeof(req) != TYPE_DICTIONARY:
		return 0
	var own = int(req.get("adventures_won", 0))
	if not ladder_on() or req.keys() != ["adventures_won"]:
		return own
	var step = UnlockLadder.wins_for(champ)
	return own if step < 0 else max(own, step)

func ladder_on() -> bool:
	return str(profile.get("unlock_ladder", "")) == "on" and not profile.get("sandbox", false)

# Called once at load: profiles that have won 2 or more adventures keep the old rules (everything already open);
# newer ones climb the ladder, and champions they could already pick stay open (profile "unlock_kept").
func start_ladder() -> void:
	IntroFeatures.begin(profile)   # the newer features one at a time (src/progression/intro_features.gd)
	if profile.has("unlock_ladder") or profile.get("sandbox", false):
		return
	var won = int(profile.get("adventures", {}).get("won", 0))
	if won >= 2:
		profile["unlock_ladder"] = "old"
		return
	var kept = []
	if won > 0:
		for id in db.champions:
			if is_unlocked(id):
				kept.append(id)
	profile["unlock_ladder"] = "on"
	var own = kept.filter(func(id): return unlock_wins(id) > won)
	if not own.is_empty():
		profile["unlock_kept"] = own

# Champions opened by wins that the player has not looked at yet (the NEW mark); seen_champion clears one.
func new_champions() -> Array:
	var list = profile.get("new_champions", [])
	return list if typeof(list) == TYPE_ARRAY else []

func seen_champion(champ_id) -> void:
	var list = new_champions()
	if list.has(champ_id):
		list.erase(champ_id)
		profile["new_champions"] = list

# Adventures can need wins or finished adventures: "unlock": {"adventures_won": n, "completed": [adventure ids]}.
func why_adventure_locked(adv_id):
	var adv = db.adventures.get(adv_id, {})
	var req = adv.get("unlock", {})
	if req.is_empty() or profile.get("sandbox", false):
		return ""
	if profile["adventures"]["won"] < int(req.get("adventures_won", 0)):
		return "Win %d adventure(s) to unlock." % int(req["adventures_won"])
	for other in req.get("completed", []):
		if int(profile["adventures"]["completed"].get(other, 0)) <= 0:
			return "Finish %s to unlock." % db.adventures.get(other, {}).get("name", other)
	return ""

# ---------- duplicates and overflow (economy "duplicates") ----------
# {"relic": {rarity: {currency: amount}}, "fragment_overflow": "wild_fragments" (or "" to keep fragments),
#  "max_level_xp": {"per": xp, "wild_fragments": n}}: every `per` XP a max-level champion earns pays n.
const DEFAULT_DUPLICATES = {
	"relic": {"common": {"wild_fragments": 3, "gemstones": 10}, "rare": {"wild_fragments": 6, "gemstones": 20},
		"epic": {"wild_fragments": 10, "gemstones": 35}, "legendary": {"wild_fragments": 20, "gemstones": 60}},
	"fragment_overflow": "wild_fragments",
	"max_level_xp": {"per": 200, "wild_fragments": 1},
}

func duplicate_rules():
	var out = DEFAULT_DUPLICATES.duplicate(true)
	var own = economy().get("duplicates", {})
	if typeof(own) == TYPE_DICTIONARY:
		for k in own:
			out[k] = own[k]
	return out

# What a duplicate of this relic turns into.
func duplicate_value(relic_id):
	var rarity = db.relics.get(relic_id, {}).get("rarity", "common")
	var table = duplicate_rules().get("relic", {})
	return table.get(rarity, table.get("common", {})).duplicate()

func _convert_duplicate(relic_id):
	var gains = duplicate_value(relic_id)
	for name in gains:
		add_currency(name, int(gains[name]))
	var log = profile.get("duplicates", {})
	log[relic_id] = int(log.get(relic_id, 0)) + 1
	profile["duplicates"] = log
	return gains

# Old saves kept extra copies of relics; each extra copy is converted once. Returns the total gained.
func convert_old_duplicates():
	var total = {}
	for id in profile.get("relics", {}).keys():
		var extra = int(profile["relics"][id]) - 1
		if extra <= 0 or not db.relics.has(id):
			continue
		profile["relics"][id] = 1
		for i in range(extra):
			var g = _convert_duplicate(id)
			for name in g:
				total[name] = int(total.get(name, 0)) + int(g[name])
	return total

# True while some star of the champion's constellations that costs champion fragments is still locked.
func needs_fragments(champ_id):
	for const_id in constellations_for(champ_id):
		for n in db.constellations[const_id]["nodes"]:
			if n.get("cost", {}).has("fragments") and not lit_nodes(const_id).has(n["id"]):
				return true
	return false

# Adds a reward currency for a champion: "fragments" go to that champion, or to wild fragments once every
# fragment star is bought (economy "fragment_overflow"). Returns {"key", "amount"} as paid.
func gain(champ_id, name, amount):
	var key = currency_key(champ_id, name) if champ_id != "" else ("wild_fragments" if name == "fragments" else name)
	var to = str(duplicate_rules().get("fragment_overflow", "wild_fragments"))
	if name == "fragments" and champ_id != "" and to != "" and db.champions.has(champ_id) and not needs_fragments(champ_id):
		key = to
	add_currency(key, amount)
	return {"key": key, "amount": int(amount)}

# XP past the last level pays wild fragments (economy "max_level_xp"); the remainder is kept for next time.
func _overflow_xp(champ_id, amount):
	if amount <= 0 or not db.champions.has(champ_id):
		return 0
	var r = record(champ_id)
	var cap = total_xp_for_level(champ_id, max_level(champ_id))
	var over = max(0, int(r["xp"]) + amount - max(cap, int(r["xp"])))
	var rule = duplicate_rules().get("max_level_xp", {})
	var per = int(rule.get("per", 0))
	if over <= 0 or per <= 0:
		return 0
	var pool = int(r.get("overflow_xp", 0)) + over
	var paid = pool / per
	r["overflow_xp"] = pool % per
	var each = int(rule.get("wild_fragments", 1))
	if paid > 0 and each > 0:
		add_currency("wild_fragments", paid * each)
	return paid * each
