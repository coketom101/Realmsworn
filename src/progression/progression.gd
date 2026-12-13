extends RefCounted
# Champion levels, XP, unlocks, level rewards and relic loadouts. Works on the profile Dictionary;
# all numbers come from content (progression.json, champions.json), never from code.
const WinMarks = preload("res://src/progression/win_marks.gd")
const RunRecords = preload("res://src/progression/run_records.gd")
const IntroFeatures = preload("res://src/progression/intro_features.gd")
const RelicRanks = preload("res://src/progression/relic_ranks.gd")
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
const TestBench = preload("res://src/progression/test_bench.gd")
const UnlockLadder = preload("res://src/progression/unlock_ladder.gd")
var db
var profile

func _init(card_db, profile_data):
	db = card_db
	profile = profile_data
	sync_relic_rules()
	sync_prestige_rules()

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

# Adds XP, applies any one-time rewards for new levels, and returns the levels reached.
func add_xp(champ_id, amount):
	var before = level(champ_id)
	_overflow_xp(champ_id, max(0, int(amount)))
	_mastery_xp(champ_id, max(0, int(amount)))
	record(champ_id)["xp"] += max(0, int(amount))
	var after = level(champ_id)
	var reached = []
	for lvl in range(before + 1, after + 1):
		reached.append(lvl)
		for entry in rewards_at(champ_id, lvl):
			for relic_id in entry["reward"].get("relics", []):
				grant_relic(relic_id)
			_pay_level_currencies(champ_id, entry["reward"])
	if not reached.is_empty():   # paid by play: pay_missed_level_currencies must not pay these levels again
		var paid = profile.get("level_currencies", {})
		if typeof(paid) != TYPE_DICTIONARY:
			paid = {}
		paid[champ_id] = max(int(paid.get(champ_id, 1)), after)
		profile["level_currencies"] = paid
	return reached

# Level rewards may pay currencies once, when the level is reached (2026-12-12 engagement round 10: every level of
# the default track gives something; the levels with no run bonus pay gemstones, stardust, wild fragments...).
func _pay_level_currencies(champ_id, reward):
	var cur = reward.get("currencies", {})
	if typeof(cur) != TYPE_DICTIONARY:
		return
	for name in cur:
		if int(cur[name]) > 0:
			gain(champ_id, str(name), int(cur[name]))

# Old saves: champions already past a level whose reward now pays currencies get them once (marker
# profile["level_currencies"] holds the levels paid per champion). Returns the total paid.
func pay_missed_level_currencies() -> Dictionary:
	var total = {}
	if profile.get("sandbox", false):
		return total
	var paid = profile.get("level_currencies", {})
	if typeof(paid) != TYPE_DICTIONARY:
		paid = {}
	for champ_id in profile.get("champions", {}).keys():
		if not db.champions.has(champ_id):
			continue
		var lvl = level(champ_id)
		var done = int(paid.get(champ_id, 1))
		if lvl <= done:
			continue
		for e in all_rewards(champ_id):
			var l = int(e["level"])
			if l <= done or l > lvl:
				continue
			var cur = e.get("reward", {}).get("currencies", {})
			if typeof(cur) == TYPE_DICTIONARY:
				for name in cur:
					total[name] = int(total.get(name, 0)) + int(cur[name])
			_pay_level_currencies(champ_id, e.get("reward", {}))
		paid[champ_id] = lvl
	profile["level_currencies"] = paid
	return total

# ---------- Mastery (past the last level) ----------
# A champion at the last level keeps a goal: every `xp` more XP is a Mastery rank that pays `rewards`, and every
# `nova_every`-th rank a nova crystal too (economy "mastery" overrides these numbers). record()["mastery"] = rank.
const MASTERY = {"xp": 2000, "rewards": {"gemstones": 40, "stardust": 40, "wild_fragments": 4}, "nova_every": 5}

func mastery_rules() -> Dictionary:
	var out = MASTERY.duplicate(true)
	var own = economy().get("mastery", {})
	if typeof(own) == TYPE_DICTIONARY:
		for k in own:
			if out.has(k) and typeof(own[k]) == typeof(out[k]):
				out[k] = own[k]
	return out

# "+40 gemstones, +40 stardust, +4 wild fragments" (and the nova crystal on every nova_every-th rank).
func mastery_text(rank: int) -> String:
	var rules = mastery_rules()
	var parts = []
	for name in rules["rewards"]:
		parts.append("+%d %s" % [int(rules["rewards"][name]), str(name).replace("_", " ")])
	var every = int(rules.get("nova_every", 0))
	if every > 0 and rank % every == 0:
		parts.append("+1 nova crystal")
	return ", ".join(PackedStringArray(parts))

func mastery(champ_id) -> int:
	return int(record(champ_id).get("mastery", 0))

# [XP into the next Mastery rank, XP the rank needs]; [0, 0] below the last level.
func mastery_progress(champ_id) -> Array:
	if level(champ_id) < max_level(champ_id):
		return [0, 0]
	return [int(record(champ_id).get("mastery_xp", 0)), int(mastery_rules()["xp"])]

# Called before the XP is added: the part past the last level fills Mastery ranks. Returns the ranks reached.
func _mastery_xp(champ_id, amount) -> Array:
	if amount <= 0 or not db.champions.has(champ_id):
		return []
	var r = record(champ_id)
	var cap = total_xp_for_level(champ_id, max_level(champ_id))
	var over = max(0, int(r["xp"]) + amount - max(cap, int(r["xp"])))
	var rules = mastery_rules()
	var per = int(rules["xp"])
	if over <= 0 or per <= 0:
		return []
	var pool = int(r.get("mastery_xp", 0)) + over
	var reached = []
	while pool >= per:
		pool -= per
		r["mastery"] = int(r.get("mastery", 0)) + 1
		reached.append(int(r["mastery"]))
		for name in rules["rewards"]:
			gain(champ_id, str(name), int(rules["rewards"][name]))
		var every = int(rules.get("nova_every", 0))
		if every > 0 and int(r["mastery"]) % every == 0:
			add_currency("nova_crystals", 1)
	r["mastery_xp"] = pool
	return reached

# Template rewards plus the champion's own; both are content data.
func all_rewards(champ_id):
	var out = []
	for e in template(champ_id).get("rewards", []):
		out.append(e)
	for e in db.champions[champ_id].get("level_rewards", []):
		out.append(e)
	out.sort_custom(func(a, b): return int(a["level"]) < int(b["level"]))
	return out

func rewards_at(champ_id, lvl):
	var out = []
	for e in all_rewards(champ_id):
		if int(e["level"]) == lvl:
			out.append(e)
	return out

# Everything a champion's level gives at the start of an adventure.
# `fixed` (constellation trials, modes.json "level"/"stars"/"bonus_nodes") plays the champion at a set level and
# star count instead of what the profile has unlocked: {"level": 1-50, "stars": 0-6, "bonus_nodes": bool}.
func start_bonuses(champ_id, fixed = {}):
	var lvl = int(fixed["level"]) if fixed.has("level") else level(champ_id)
	var sources = []
	for e in all_rewards(champ_id):
		if int(e["level"]) <= lvl:
			sources.append(e["reward"])
	sources.append_array(constellation_effects(champ_id) if not fixed.has("stars") else fixed_constellation_effects(champ_id, int(fixed["stars"]), fixed.get("bonus_nodes", false)))
	# A bound Champion Mark (src/progression/marks.gd) adds its power; trials with fixed stars leave marks out.
	var marks = Marks.new(db, self).powers_for(champ_id) if not fixed.has("stars") else []
	if not marks.is_empty():
		# Champion Marks power up with the champion's prestige tier like its stars do
		sources.append(Prestige.tier_effect(db, {"powers": marks}, prestige_tier(champ_id)))
	var b = combine_bonuses(sources, int(template(champ_id).get("base_relic_slots", 1)))
	# The treasure the champion carries (one per adventure); trials with fixed stars leave it out like marks.
	var tr = chosen_treasure(champ_id) if not fixed.has("stars") else ""
	if tr != "":
		b["treasure"] = levelled_treasure(tr)
	# Sandbox test bench (src/progression/test_bench.gd): items put on starting cards for testing.
	if not fixed.has("stars"):
		for pair in TestBench.items(profile, champ_id):
			if db.items.has(pair["item"]) and db.cards.has(pair["card"]):
				b["items"].append(pair)
	return b

# Adds up level rewards and star effects (the studio's champion playtest uses this too).
static func combine_bonuses(sources, base_relic_slots = 1):
	var b = {"max_nexus": 0, "start_gold": 0, "heal_bonus": 0, "regen": 0, "vision": 0, "revives": 0, "rerolls": 0, "relic_slots": base_relic_slots,
		"powers": [], "cards": [], "items": [], "acquire_items": [], "support_items": [], "perks": {}}
	for r in sources:
		StarEffects.merge(b, r)
		for key in ["max_nexus", "start_gold", "heal_bonus", "regen", "vision", "relic_slots", "revives", "rerolls"]:
			b[key] += int(r.get(key, 0))
		for key in ["powers", "cards"]:
			for id in r.get(key, []):
				if key == "cards" or not b[key].has(id):
					b[key].append(id)
		for pair in r.get("items", []):
			if typeof(pair) == TYPE_DICTIONARY:
				b["items"].append(pair)
	b["relic_slots"] = min(b["relic_slots"], 3)
	return b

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
			_by_champ[c].sort()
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
	return profile["constellations"].get(const_id, []).has(node_id)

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
	var list = profile["constellations"].get(const_id, [])
	list.append(node_id)
	profile["constellations"][const_id] = list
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

# ---------- relics ----------
# A relic you already own is not kept twice: the copy raises it one level for free up to relic_upgrades
# "free_levels_to" (5), else it turns into currencies (economy "duplicates").
# Returns what the copy turned into ({} for a new relic; {"free_level": 1} for a free level).
func grant_relic(relic_id):
	var inv = profile["relics"]
	if int(inv.get(relic_id, 0)) >= 1 and db.relics.has(relic_id):
		var free_to = min(int(relic_rules().get("free_levels_to", 0)), max_relic_rank())
		if relic_rank(relic_id) < free_to:
			var ranks = profile.get("relic_ranks", {})
			ranks[relic_id] = relic_rank(relic_id) + 1
			profile["relic_ranks"] = ranks
			return {"free_level": 1}
		return _convert_duplicate(relic_id)
	inv[relic_id] = int(inv.get(relic_id, 0)) + 1
	return {}

func owned(relic_id):
	return int(profile["relics"].get(RelicRanks.base_of(relic_id), 0))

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
			if n.get("cost", {}).has("fragments") and not profile["constellations"].get(const_id, []).has(n["id"]):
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

# ---------- relic ranks (relic upgrades, economy "relic_upgrades") ----------
func relic_rules():
	return RelicRanks.rules_from(economy())

# Puts the active economy's rank rules on the content db; upgraded relics built with other rules are rebuilt.
func sync_relic_rules():
	sync_treasure_rules()
	var rules = relic_rules()
	if JSON.stringify(rules) == JSON.stringify(db.relic_rank_rules):
		return
	db.relic_rank_rules = rules
	for id in db.relics.keys():
		if str(id).contains(RelicRanks.SEP):
			db.relics.erase(id)

func relic_rank(relic_id):
	var ranks = profile.get("relic_ranks", {})
	return clamp(int(ranks.get(RelicRanks.base_of(relic_id), 1)), 1, max_relic_rank())

func max_relic_rank():
	return max(1, int(relic_rules().get("max_rank", RelicRanks.DEFAULT_RULES["max_rank"])))

# True when the relic is at its Ascended level (every effect happens twice).
func relic_ascended(relic_id) -> bool:
	return RelicRanks.is_ascended(relic_rules(), relic_rank(relic_id))

# The cost of raising the relic one rank ({} at max rank).
func relic_upgrade_cost(relic_id):
	var rank = relic_rank(relic_id)
	if rank >= max_relic_rank():
		return {}
	var rarity = db.relics.get(relic_id, {}).get("rarity", "common")
	var costs = relic_rules().get("costs", {})
	var list = costs.get(rarity, costs.get("common", []))
	if list.is_empty():
		return {}
	return list[clamp(rank - 1, 0, list.size() - 1)].duplicate()

func why_cannot_upgrade_relic(relic_id):
	if not db.relics.has(relic_id) or str(relic_id).contains(RelicRanks.SEP):
		return "Unknown relic."
	if owned(relic_id) <= 0 and not profile.get("sandbox", false):
		return "You don't own that relic."
	if relic_rank(relic_id) >= max_relic_rank():
		return "Already at the highest level."
	var cost = relic_upgrade_cost(relic_id)
	for name in cost:
		if currency(name) < int(cost[name]):
			return "Not enough %s (%d / %d)." % [str(name).replace("_", " "), currency(name), int(cost[name])]
	return ""

func upgrade_relic(relic_id):
	if why_cannot_upgrade_relic(relic_id) != "":
		return false
	var cost = relic_upgrade_cost(relic_id)
	for name in cost:
		add_currency(name, -int(cost[name]))
	var ranks = profile.get("relic_ranks", {})
	ranks[relic_id] = relic_rank(relic_id) + 1
	profile["relic_ranks"] = ranks
	return true

# The relic as it plays at your rank (the ranked id, built on demand).
func ranked_relic(relic_id):
	var id = RelicRanks.ranked_id(relic_id, relic_rank(relic_id))
	return id if db.ability_source(id) != null else relic_id

func loadout(champ_id):
	var slots = start_bonuses(champ_id)["relic_slots"]
	var saved = profile["loadouts"].get(champ_id, [])
	var sig = signature_relic(champ_id)
	var out = []
	for i in range(slots):
		var id = saved[i] if i < saved.size() else ""
		# A relic from a disabled pack shows as an empty slot; the save keeps it for when the pack returns.
		# The signature relic has its own slot now: an old save that put it in a free slot shows that slot empty.
		out.append(id if id == "" or (db.relics.has(id) and id != sig) else "")
	return out

# ---------- the Treasure Vault (boss loot; src/progression/treasure_levels.gd) ----------
# Treasures you have won (AdventureRun "boss loot"), kept for good like relics. profile["treasury"] = [card ids] in
# the order won, profile["treasure_levels"] = {card id: level} (missing = 1), profile["treasure_pick"] =
# {champion id: card id}: the one treasure that champion carries into its adventures.
func treasury() -> Array:
	if profile.get("sandbox", false):   # the sandbox owns every treasure
		return all_treasures()
	var t = profile.get("treasury", [])
	return t.filter(func(id): return db.cards.has(id) and db.cards[id].get("loot", false)) if typeof(t) == TYPE_ARRAY else []

func owns_treasure(card_id) -> bool:
	# no full treasury() copy here: screens ask this for every treasure, inside sorts too
	var t = profile.get("treasury", [])
	var id = TreasureLevels.strip(card_id)
	if profile.get("sandbox", false):
		return db.cards.get(id, {}).get("loot", false)
	return typeof(t) == TYPE_ARRAY and t.has(id) and db.cards.get(id, {}).get("loot", false)

# Every treasure in the loaded content (the sandbox's Vault), by name.
func all_treasures() -> Array:
	var out = []
	for id in db.cards:
		if db.cards[id].get("loot", false) and not str(id).contains(TreasureLevels.SEP) and db.base_of(id) == id:
			out.append(id)
	out.sort_custom(func(a, b): return str(db.cards[a]["name"]) < str(db.cards[b]["name"]))
	return out

func add_to_treasury(card_id) -> bool:
	if typeof(profile.get("treasury")) != TYPE_ARRAY:
		profile["treasury"] = []
	if profile["treasury"].has(card_id) or not db.cards.get(card_id, {}).get("loot", false):
		return false
	profile["treasury"].append(card_id)
	return true

# A treasure won: new ones join the Vault; one you own already gets a free level up to "free_levels_to", past it it
# turns into the "duplicate" currencies. Returns {"new": true}, {"free_level": 1} or the currencies.
func win_treasure(card_id) -> Dictionary:
	if add_to_treasury(card_id):
		return {"new": true}
	if not owns_treasure(card_id):
		return {}
	var rules = treasure_rules()
	if treasure_level(card_id) < min(int(rules.get("free_levels_to", 0)), max_treasure_level()):
		_set_treasure_level(card_id, treasure_level(card_id) + 1)
		return {"free_level": 1}
	var gains = rules.get("duplicate", {}).duplicate()
	for name in gains:
		add_currency(name, int(gains[name]))
	return gains

func treasure_rules() -> Dictionary:
	return TreasureLevels.rules_from(economy())

func sync_treasure_rules():
	var rules = treasure_rules()
	if JSON.stringify(rules) == JSON.stringify(db.treasure_rules):
		return
	db.treasure_rules = rules
	for id in db.cards.keys():
		if str(id).contains(TreasureLevels.SEP):
			db.cards.erase(id)

func max_treasure_level() -> int:
	return max(1, int(treasure_rules().get("max_level", 10)))

func treasure_level(card_id) -> int:
	var lv = profile.get("treasure_levels", {})
	return clamp(int(lv.get(TreasureLevels.strip(card_id), 1)), 1, max_treasure_level()) if typeof(lv) == TYPE_DICTIONARY else 1

func _set_treasure_level(card_id, level):
	if typeof(profile.get("treasure_levels")) != TYPE_DICTIONARY:
		profile["treasure_levels"] = {}
	profile["treasure_levels"][TreasureLevels.strip(card_id)] = int(level)

# The cost of raising the treasure one level ({} at the top).
func treasure_upgrade_cost(card_id) -> Dictionary:
	var lv = treasure_level(card_id)
	if lv >= max_treasure_level():
		return {}
	var list = treasure_rules().get("costs", [])
	if list.is_empty():
		return {}
	return list[clamp(lv - 1, 0, list.size() - 1)].duplicate()

func why_cannot_upgrade_treasure(card_id) -> String:
	if not owns_treasure(card_id) and not profile.get("sandbox", false):
		return "You don't own that treasure."
	if treasure_level(card_id) >= max_treasure_level():
		return "Already at the highest level."
	var cost = treasure_upgrade_cost(card_id)
	for name in cost:
		if currency(name) < int(cost[name]):
			return "Not enough %s (%d / %d)." % [str(name).replace("_", " "), currency(name), int(cost[name])]
	return ""

func upgrade_treasure(card_id) -> bool:
	if why_cannot_upgrade_treasure(card_id) != "":
		return false
	var cost = treasure_upgrade_cost(card_id)
	for name in cost:
		add_currency(name, -int(cost[name]))
	_set_treasure_level(card_id, treasure_level(card_id) + 1)
	return true

# The treasure as it plays at your level (the level id, built on demand).
func levelled_treasure(card_id) -> String:
	var id = TreasureLevels.level_id(card_id, treasure_level(card_id))
	return id if db.materialize(id) else TreasureLevels.strip(card_id)

# The treasure the champion carries ("" for none, or when it is no longer owned or loaded).
func chosen_treasure(champ_id) -> String:
	var picks = profile.get("treasure_pick", {})
	var id = str(picks.get(champ_id, "")) if typeof(picks) == TYPE_DICTIONARY else ""
	return id if id != "" and owns_treasure(id) else ""

func choose_treasure(champ_id, card_id) -> bool:
	if card_id != "" and not owns_treasure(card_id):
		return false
	if typeof(profile.get("treasure_pick")) != TYPE_DICTIONARY:
		profile["treasure_pick"] = {}
	if card_id == "":
		profile["treasure_pick"].erase(champ_id)
	else:
		profile["treasure_pick"][champ_id] = TreasureLevels.strip(card_id)
	return true

# ---------- the signature slot ----------
# Every champion has a fourth relic slot that holds only its own signature relic (champions.json
# "signature_relic"). It fills itself once the relic is owned (champion levels give it) and the player may switch it
# off; profile["signature_off"][champion] = true remembers that. The three free slots never take the signature relic.
func signature_relic(champ_id) -> String:
	var id = str(db.champions.get(champ_id, {}).get("signature_relic", ""))
	return id if db.relics.has(id) else ""

func signature_owned(champ_id) -> bool:
	var id = signature_relic(champ_id)
	return id != "" and (owned(id) > 0 or profile.get("sandbox", false))

func signature_on(champ_id) -> bool:
	var off = profile.get("signature_off", {})
	return signature_owned(champ_id) and not (typeof(off) == TYPE_DICTIONARY and off.get(champ_id, false))

func set_signature_on(champ_id, on) -> bool:
	if not signature_owned(champ_id):
		return false
	if typeof(profile.get("signature_off")) != TYPE_DICTIONARY:
		profile["signature_off"] = {}
	if on:
		profile["signature_off"].erase(champ_id)
	else:
		profile["signature_off"][champ_id] = true
	return true

# Old saves (before the signature slot) may hold a signature relic in a free slot or a saved build: it moves to its
# own slot, which frees the old one. Runs once per load (main.gd, beside convert_old_duplicates). Returns how many
# slots it freed.
func move_signatures_to_slot() -> int:
	var freed = 0
	for champ_id in profile.get("loadouts", {}).keys():
		var sig = signature_relic(champ_id)
		var saved = profile["loadouts"][champ_id]
		if sig == "" or typeof(saved) != TYPE_ARRAY:
			continue
		for i in range(saved.size()):
			if str(saved[i]) == sig:
				saved[i] = ""
				freed += 1
	var builds = profile.get("relic_builds", {})
	if typeof(builds) == TYPE_DICTIONARY:
		for champ_id in builds:
			var sig = signature_relic(champ_id)
			for b in builds[champ_id]:
				if sig != "" and typeof(b) == TYPE_DICTIONARY and typeof(b.get("relics")) == TYPE_ARRAY:
					b["relics"] = b["relics"].map(func(r): return "" if str(r) == sig else r)
	return freed

# A level reward's line for the champion page; the reward that gives the signature relic says it opens its slot.
func reward_text(champ_id, entry) -> String:
	var sig = signature_relic(champ_id)
	if sig != "" and entry.get("reward", {}).get("relics", []).has(sig):
		return "Signature slot: %s (your fourth relic slot)" % db.relics[sig]["name"]
	return str(entry.get("text", str(entry.get("reward", {}))))

# Why the signature slot is empty ("" when it holds the relic).
func why_no_signature(champ_id) -> String:
	if signature_relic(champ_id) == "":
		return "This champion has no signature relic."
	if not signature_owned(champ_id):
		return "Unlocks with the signature relic (a champion level reward)."
	if not signature_on(champ_id):
		return "Switched off."
	return ""

func why_cannot_equip(champ_id, slot, relic_id):
	var current = loadout(champ_id)
	if slot < 0 or slot >= current.size():
		return "That relic slot is locked."
	if relic_id == "":
		return ""
	if not db.relics.has(relic_id):
		return "Unknown relic."
	if owned(relic_id) <= 0 and not profile.get("sandbox", false):
		return "You don't own that relic."
	if relic_id == signature_relic(champ_id):
		return "It sits in its own signature slot."
	var only = db.relics[relic_id].get("champion", "")
	if only != "" and only != champ_id:
		return "Only %s can use that relic." % db.champions[only]["name"]
	for i in range(current.size()):
		if i != slot and current[i] == relic_id and not db.relics[relic_id].get("stackable", false):
			return "That relic is already equipped."
	if is_legendary_relic(relic_id):
		for i in range(current.size()):
			if i != slot and is_legendary_relic(current[i]):
				return "Only one legendary relic per champion."
		if signature_on(champ_id) and is_legendary_relic(signature_relic(champ_id)):
			return "Only one legendary relic per champion."
	return ""

# One legendary relic per champion (overhaul, Thomas 2026-12-06): legendaries are game-breaking, so a champion carries
# at most one, the signature slot included. Sandbox profiles may stack them.
func is_legendary_relic(relic_id) -> bool:
	if profile.get("sandbox", false):
		return false
	return db.relics.has(relic_id) and str(db.relics[relic_id].get("rarity", "")) == "legendary"

func equip_relic(champ_id, slot, relic_id):
	if why_cannot_equip(champ_id, slot, relic_id) != "":
		return false
	var current = loadout(champ_id)
	# Slots holding a relic from a disabled pack keep it in the save.
	var saved = profile["loadouts"].get(champ_id, [])
	for i in range(current.size()):
		if i != slot and current[i] == "" and i < saved.size() and str(saved[i]) != "" and not db.relics.has(saved[i]):
			current[i] = saved[i]
	current[slot] = relic_id
	profile["loadouts"][champ_id] = current
	return true

# ---------- saved relic builds ----------
# Named sets of relics per champion, kept on the profile ("relic_builds"). A build only stores ids;
# applying it equips what is allowed now and reports what could not be equipped.
const MAX_BUILDS = 8

func relic_builds(champ_id):
	if typeof(profile.get("relic_builds")) != TYPE_DICTIONARY:
		profile["relic_builds"] = {}
	return profile["relic_builds"].get(champ_id, [])

func save_relic_build(champ_id, build_name):
	var name = str(build_name).strip_edges()
	if name == "":
		return "Give the build a name."
	var builds = relic_builds(champ_id).duplicate(true)
	var entry = {"name": name.substr(0, 30), "relics": loadout(champ_id)}
	for i in range(builds.size()):
		if builds[i]["name"] == entry["name"]:
			builds[i] = entry
			profile["relic_builds"][champ_id] = builds
			return ""
	if builds.size() >= MAX_BUILDS:
		return "At most %d builds per champion." % MAX_BUILDS
	builds.append(entry)
	profile["relic_builds"][champ_id] = builds
	return ""

# Returns the problems (relics that could not be equipped); an empty list means the build applied fully.
func apply_relic_build(champ_id, index):
	var builds = relic_builds(champ_id)
	if index < 0 or index >= builds.size():
		return ["No such build."]
	var problems = []
	var want = builds[index]["relics"]
	var slots = loadout(champ_id).size()
	# Empty every slot first, so a relic can move to another slot.
	profile["loadouts"][champ_id] = []
	for i in range(slots):
		var rid = str(want[i]) if i < want.size() else ""
		if rid == "":
			continue
		var why = why_cannot_equip(champ_id, i, rid)
		if why == "":
			equip_relic(champ_id, i, rid)
		else:
			problems.append("%s: %s" % [db.relics.get(rid, {}).get("name", rid), why])
	for i in range(slots, want.size()):
		if str(want[i]) != "":
			problems.append("%s: that relic slot is locked." % db.relics.get(want[i], {}).get("name", want[i]))
	return problems

func delete_relic_build(champ_id, index):
	var builds = relic_builds(champ_id).duplicate(true)
	if index < 0 or index >= builds.size():
		return false
	builds.remove_at(index)
	profile["relic_builds"][champ_id] = builds
	return true

# The equipped relics at their ranks (upgraded relics are "<id>+<rank>").
func equipped_relics(champ_id):
	var out = []
	# An old save may hold two legendaries: only the first one goes along (one legendary relic per champion).
	var legendary = signature_on(champ_id) and is_legendary_relic(signature_relic(champ_id))
	for id in loadout(champ_id):
		if id != "" and why_cannot_equip(champ_id, 0, "") == "" and db.relics.has(id):
			if is_legendary_relic(id):
				if legendary:
					continue
				legendary = true
			out.append(ranked_relic(id))
	# The signature slot comes on top of the free slots (4 relics at most).
	if signature_on(champ_id):
		out.append(ranked_relic(signature_relic(champ_id)))
	return out

# ---------- adventure results ----------
# Applies a finished run to the profile: XP, relics found, records. Returns {xp, levels}.
func apply_run(run_state):
	var champ = run_state.get("champion_id", "")
	var won = run_state["status"] == "won"
	var open_before = unlocked_now()
	var adv = profile["adventures"]
	var won_before = int(adv["won"])
	if won:
		adv["won"] += 1
		adv["completed"][run_state["adventure"]] = int(adv["completed"].get(run_state["adventure"], 0)) + 1
	else:
		adv["lost"] += 1
	var eco = economy()
	# Curses: the run's heat adds a percentage to the XP and currencies it pays (economy "curses").
	var bonus = RunExtras.reward_percent(int(run_state.get("heat", 0)), eco.get("curses", {}))
	var result = {"xp": int(run_state.get("xp", 0)) * (100 + bonus) / 100, "levels": [], "currencies": {}, "converted": {}}
	var xtier = clamp(int(run_state.get("prestige", 0)), 0, Prestige.MAX_TIER)
	if xtier > 0:   # prestige adventures pay more XP too
		result["xp"] = int(round(float(result["xp"]) * float(Prestige.pick(prestige_rules(), "reward_mult", xtier))))
	result["xp"] *= max(1, int(eco.get("xp_multiplier", 1)))   # economy "xp_multiplier" (Testing x50)
	# Power dials: the battles won on a preset with a reward_bonus (Balanced +25%) raise the run's XP by their average
	# bonus over all wins (AdventureRun.finish_combat adds up stats "dial_bonus").
	var dial_bonus = float(run_state.get("stats", {}).get("dial_bonus", 0.0))
	var dial_wins = int(run_state.get("stats", {}).get("wins", 0))
	if dial_bonus > 0.0 and dial_wins > 0:
		result["xp"] = int(round(float(result["xp"]) * (1.0 + dial_bonus / dial_wins)))
		result["dial_bonus"] = dial_bonus / dial_wins
	if run_state.get("girlfriend", false):   # Girlfriend mode doubles champion XP (src/progression/girlfriend_mode.gd)
		result["xp"] *= GirlfriendMode.XP_MULT
	if bonus > 0:
		result["curse_bonus"] = bonus
	for relic_id in run_state.get("relics_found", []):
		_note_conversion(result, grant_relic(relic_id))
	# Treasures won in the run (boss rewards or stolen) join the Treasure Vault for good, win or lose.
	for card_id in run_state.get("loot_claimed", []):
		var got = win_treasure(card_id)
		if got.get("new", false):
			result["treasury"] = result.get("treasury", []) + [card_id]
		elif got.has("free_level"):
			result["treasure_levels"] = result.get("treasure_levels", []) + [card_id]
		else:
			_note_conversion(result, got)
	if not eco.is_empty():
		# Economy entry first, then the adventure's own "rewards" (pack adventures: base economy can't name them).
		var own = db.adventures.get(run_state["adventure"], {}).get("rewards", {})
		if typeof(run_state.get("generated")) == TYPE_DICTIONARY and typeof(run_state["generated"].get("rewards")) == TYPE_DICTIONARY:
			own = run_state["generated"]["rewards"]   # a mode's own rewards (modes.json "rewards", e.g. quick runs)
		var fallback = own if typeof(own) == TYPE_DICTIONARY and not own.is_empty() else eco.get("default_rewards", {})
		var table = eco.get("adventure_rewards", {}).get(run_state["adventure"], fallback)
		var gains = table.get("win" if won else "loss", {}).duplicate()
		# World adventures pay their chapter bank, plus the world's own win reward (src/adventure/world.gd).
		if typeof(run_state.get("world")) == TYPE_DICTIONARY:
			gains = World.payout(run_state["world"], won)
		var wins = int(run_state.get("stats", {}).get("wins", 0))
		for name in eco.get("per_battle_win", {}):
			gains[name] = int(gains.get(name, 0)) + wins * int(eco["per_battle_win"][name])
		for relic_id in gains.get("relics", []):
			if db.relics.has(relic_id):
				_note_conversion(result, grant_relic(relic_id))
				result["relics"] = result.get("relics", []) + [relic_id]
		gains.erase("relics")
		# Prestige adventures pay more (economy "prestige" reward_mult) and a won prestige Nightmare adds nova crystals.
		var ptier = clamp(int(run_state.get("prestige", 0)), 0, Prestige.MAX_TIER)
		var pmult = float(Prestige.pick(prestige_rules(), "reward_mult", ptier))
		if ptier > 0:
			result["prestige"] = ptier
			if won and db.adventures.get(run_state["adventure"], {}).get("nightmare", false):
				gains["nova_crystals"] = int(gains.get("nova_crystals", 0)) + int(Prestige.pick(prestige_rules(), "nightmare_nova", ptier))
		for name in gains:
			var amount = int(round(float(int(gains[name]) * int(eco.get("multiplier", 1)) * (100 + bonus) / 100) * pmult))
			if amount <= 0:
				continue
			var paid = gain(champ, name, amount)
			var shown = "wild_fragments" if name == "fragments" and paid["key"] == "wild_fragments" else name
			result["currencies"][shown] = int(result["currencies"].get(shown, 0)) + amount
	# Pet Treats for adopting pets (src/progression/pets.gd), win or lose.
	var treats = Pets.treats_for(run_state, won, db.adventures.get(run_state.get("adventure", ""), {}))
	if treats > 0:
		add_currency(Pets.TREATS, treats)
		result["currencies"][Pets.TREATS] = int(result["currencies"].get(Pets.TREATS, 0)) + treats
	if champ != "" and db.champions.has(champ):
		var wild_before = currency("wild_fragments")
		var mastery_before = mastery(champ)
		result["levels"] = add_xp(champ, result["xp"])
		if mastery(champ) > mastery_before:   # Mastery ranks past the last level (the experience page lists them)
			result["mastery"] = range(mastery_before + 1, mastery(champ) + 1)
		if currency("wild_fragments") > wild_before:
			result["converted"]["wild_fragments"] = int(result["converted"].get("wild_fragments", 0)) + currency("wild_fragments") - wild_before
		var hist = record(champ)["adventures"]
		var h = hist.get(run_state["adventure"], {"won": 0, "lost": 0})
		# First victory with this champion in this adventure (economy "first_win"; not for modes or random maps).
		if won and int(h.get("won", 0)) == 0 and not run_state.has("generated") and not eco.get("first_win", {}).is_empty():
			result["first_win"] = _first_win(champ, run_state, eco)
		# Reward slots (2026-12-10): the first `count` different champions to win an adventure each fill one of its
		# slots and are paid the slot reward on top of the first-win reward (economy "reward_slots").
		if won and int(h.get("won", 0)) == 0 and not run_state.has("generated"):
			var slot = _reward_slot(champ, run_state["adventure"], eco)
			if not slot.is_empty():
				result["reward_slot"] = slot
		# Comeback boon: a run lost before winning more than max_wins battles gives the next run a free power choice.
		var cb = eco.get("comeback", {})
		if not won and not cb.is_empty() and int(run_state.get("stats", {}).get("wins", 0)) <= int(cb.get("max_wins", 0)):
			record(champ)["comeback"] = true
		var paid = Journeys.new(db, self).complete(run_state)
		if not paid.is_empty():
			result["journey"] = paid
		if won:   # the champion's win mark on this adventure (src/progression/win_marks.gd)
			WinMarks.note_win(h, run_state)
		h["won" if won else "lost"] = int(h.get("won" if won else "lost", 0)) + 1
		hist[run_state["adventure"]] = h
		# Duo: the partner champion earns a share of the XP (economy "curses" partner_xp_percent, default 50).
		var partner = str(run_state.get("second_champion", ""))
		var share = int(eco.get("curses", {}).get("partner_xp_percent", 50))
		if partner != "" and partner != champ and db.champions.has(partner) and share > 0 and result["xp"] > 0:
			result["partner"] = {"champion": partner, "xp": result["xp"] * share / 100}
			result["partner"]["levels"] = add_xp(partner, result["partner"]["xp"])
	_record_extras(run_state, won)
	# The Ascent (src/adventure/ascent.gd): a counted win opens the next level; a level's first clear pays its reward.
	var climb = Ascent.note_run(db, profile, run_state, won)
	if not climb.is_empty():
		var paid = {}
		for name in climb.get("rewards", {}):
			var amount = int(climb["rewards"][name]) * int(eco.get("multiplier", 1)) if not eco.is_empty() else int(climb["rewards"][name])
			if amount > 0:
				gain(champ, name, amount)
				paid[name] = amount
		climb["rewards"] = paid
		result["ascent"] = climb
	# Run records (src/progression/run_records.gd): fastest clear, fewest rounds and feats; a feat first earned on
	# an adventure pays a small reward.
	var rr = RunRecords.note_run(profile, run_state, won)
	if not rr.is_empty():
		var diff = int(db.adventures.get(run_state["adventure"], {}).get("difficulty", 1))
		var paid = {}
		var feat_pay = RunRecords.feat_reward(rr["new_feats"], diff, eco.get("feat_reward", RunRecords.FEAT_REWARD))
		for name in feat_pay:
			var amount = int(feat_pay[name]) * int(eco.get("multiplier", 1))
			if amount > 0 and champ != "":
				gain(champ, name, amount)
				paid[name] = amount
		rr["rewards"] = paid
		result["records"] = rr
	# What this run opened (champions and adventures that need wins), and the next thing more wins open (engagement
	# round 12: unlocks used to happen with no word on the results page).
	var open_after = unlocked_now()
	var opened = {}
	for kind in open_after:
		var fresh = open_after[kind].filter(func(id): return not open_before[kind].has(id))
		if not fresh.is_empty():
			opened[kind] = fresh
	if not opened.is_empty():
		result["unlocked"] = opened
		var fresh_list = new_champions()
		for id in opened.get("champions", []):
			if not fresh_list.has(id):
				fresh_list.append(id)
		profile["new_champions"] = fresh_list
	var next = next_unlock()
	if not next.is_empty():
		result["next_unlock"] = next
	if intro_wins() >= 0:   # road features a new player meets one at a time (src/progression/intro_features.gd)
		var features = IntroFeatures.opened(won_before, int(adv["won"]))
		if not features.is_empty():
			result["features"] = features
	return result

# A new player's adventures won for IntroFeatures (run state "intro_wins"), or -1 when the profile has every road
# feature (older profiles that were past the new-player ladder, sandbox).
func intro_wins() -> int:
	if str(profile.get("unlock_ladder", "")) != "on" or profile.get("sandbox", false):
		return -1
	return int(profile.get("adventures", {}).get("won", 0))

# Champions and adventures open now: {"champions": [ids], "adventures": [ids]} (sandbox profiles: everything).
func unlocked_now() -> Dictionary:
	var out = {"champions": [], "adventures": []}
	for id in db.champions:
		if is_unlocked(id):
			out["champions"].append(id)
	for id in db.adventures:
		if why_adventure_locked(id) == "":
			out["adventures"].append(id)
	return out

# The next step of the win ladder: {"wins": adventures still to win, "champions": [ids], "adventures": [ids]} opened
# by the smallest adventures_won requirement above what the profile has won ({} when nothing is left to open that
# way). Adventures that also need another one finished count only when that one is done.
func next_unlock() -> Dictionary:
	if profile.get("sandbox", false):
		return {}
	var won = int(profile["adventures"]["won"])
	var best = -1
	var found = {"champions": [], "adventures": []}
	for kind in ["champions", "adventures"]:
		var table = db.champions if kind == "champions" else db.adventures
		for id in table:
			var req = table[id].get("unlock", {})
			if typeof(req) != TYPE_DICTIONARY:
				continue
			var need = unlock_wins(id) if kind == "champions" else int(req.get("adventures_won", 0))
			if kind == "champions" and profile.get("unlock_kept", []).has(id):
				continue
			if need <= won or not req.get("champion_level", {}).is_empty():
				continue
			if kind == "adventures" and req.get("completed", []).any(func(o): return int(profile["adventures"]["completed"].get(o, 0)) <= 0):
				continue
			if best == -1 or need < best:
				best = need
				found = {"champions": [], "adventures": []}
			if need == best:
				found[kind].append(id)
	if best == -1:
		return {}
	return {"wins": best - won, "champions": found["champions"], "adventures": found["adventures"]}

# What a champion can do next, most pressing first (engagement round 16, for the home page and champion page):
# [{kind, text, ...}] with kinds "star" (a star or bonus star the player can light now, "node"), "prestige" (ready to
# rise a tier), "level" (the next level reward, "xp" [have, need]) and "unlock" (next_unlock: "wins"). At most `limit`.
func next_goals(champ_id, limit = 3) -> Array:
	var out = []
	if not db.champions.has(champ_id) or profile.get("sandbox", false):
		return out
	var const_id = active_constellation(champ_id)
	if const_id != "":
		for n in db.constellations[const_id]["nodes"]:
			if str(n.get("kind", "")) in ["star", "bonus"] and why_cannot_unlock(const_id, n["id"]) == "":
				out.append({"kind": "star", "node": n["id"], "text": "You can light %s now." % str(n.get("name", "a star"))})
				break
	if why_cannot_prestige(champ_id) == "":
		out.append({"kind": "prestige", "text": "Every star is lit: %s can rise to %s." % [_short_name(champ_id), Prestige.tier_name(prestige_tier(champ_id) + 1)]})
	var lvl = level(champ_id)
	if lvl < max_level(champ_id):
		for e in all_rewards(champ_id):
			if int(e["level"]) == lvl + 1 and str(e.get("text", "")) != "":
				var xp = xp_progress(champ_id)
				out.append({"kind": "level", "level": lvl + 1, "xp": xp, "text": "Level %d: %s (%d XP to go)." % [lvl + 1, e["text"], int(xp[1]) - int(xp[0])]})
				break
	var next = next_unlock()
	if not next.is_empty():
		var champs = next.get("champions", []).size()
		var what = ("%d new champions" % champs) if champs > 0 else "a new adventure"
		out.append({"kind": "unlock", "wins": int(next["wins"]), "text": "Win %d more adventure%s to unlock %s." % [int(next["wins"]), "" if int(next["wins"]) == 1 else "s", what]})
	return out.slice(0, limit)

func _short_name(champ_id) -> String:
	var full = str(db.champions.get(champ_id, {}).get("name", champ_id))
	return full.split(",")[0].split(" the ")[0]

# Records secret bosses beaten (profile "secrets") and the highest curse heat won per adventure or mode (profile "heat").
func _record_extras(run_state, won):
	var key = str(run_state.get("mode_id", run_state.get("adventure", "")))
	if not run_state.get("secret_bosses", []).is_empty():
		if typeof(profile.get("secrets")) != TYPE_DICTIONARY:
			profile["secrets"] = {}
		var list = profile["secrets"].get(key, [])
		for id in run_state["secret_bosses"]:
			if not list.has(id):
				list.append(id)
		profile["secrets"][key] = list
	if won and int(run_state.get("heat", 0)) > 0:
		if typeof(profile.get("heat")) != TYPE_DICTIONARY:
			profile["heat"] = {}
		profile["heat"][key] = max(int(profile["heat"].get(key, 0)), int(run_state["heat"]))

func best_heat(key):
	return int(profile.get("heat", {}).get(key, 0)) if typeof(profile.get("heat")) == TYPE_DICTIONARY else 0

func secrets_beaten(key):
	return profile.get("secrets", {}).get(key, []) if typeof(profile.get("secrets")) == TYPE_DICTIONARY else []

func _first_win(champ, run_state, eco) -> Dictionary:
	var fw = eco["first_win"]
	var diff = int(db.adventures.get(run_state["adventure"], {}).get("difficulty", 1))
	var gains = {}
	for name in fw.get("rewards", {}):
		gains[name] = int(gains.get(name, 0)) + int(fw["rewards"][name])
	for name in fw.get("per_difficulty", {}):
		gains[name] = int(gains.get(name, 0)) + int(fw["per_difficulty"][name]) * diff
	var out = {}
	for name in gains:
		var amount = int(gains[name]) * int(eco.get("multiplier", 1))
		if amount > 0:
			gain(champ, name, amount)
			out[name] = amount
	return out

# ---------- reward slots (economy "reward_slots": {count, rewards}) ----------
# The champions that have won this adventure (the ones who filled its slots, and any after), by name order.
func adventure_winners(adv_id) -> Array:
	var out = []
	for champ in profile.get("champions", {}):
		var h = profile["champions"][champ].get("adventures", {}).get(adv_id, {}) if typeof(profile["champions"][champ]) == TYPE_DICTIONARY else {}
		if typeof(h) == TYPE_DICTIONARY and int(h.get("won", 0)) > 0 and db.champions.has(champ):
			out.append(champ)
	out.sort_custom(func(a, b): return str(db.champions[a]["name"]) < str(db.champions[b]["name"]))
	return out

# {"used", "count"} of an adventure's reward slots ({"used": n, "count": 0} when the reward profile has none).
func reward_slots(adv_id) -> Dictionary:
	var count = int(economy().get("reward_slots", {}).get("count", 0))
	return {"used": min(adventure_winners(adv_id).size(), count) if count > 0 else adventure_winners(adv_id).size(), "count": count}

# Pays a slot when one is still free (call before this champion's win is recorded).
func _reward_slot(champ, adv_id, eco) -> Dictionary:
	var rs = eco.get("reward_slots", {})
	var count = int(rs.get("count", 0))
	var used = adventure_winners(adv_id).filter(func(c): return c != champ).size()
	if count <= 0 or used >= count:
		return {}
	var paid = {}
	for name in rs.get("rewards", {}):
		var amount = int(rs["rewards"][name]) * int(eco.get("multiplier", 1))
		if amount > 0:
			gain(champ, name, amount)
			paid[name] = amount
	return {"slot": used + 1, "count": count, "rewards": paid}

# Takes the champion's comeback boon if it has one (main.start_adventure offers it once): the economy's
# "comeback" block, or {} when there is none.
func take_comeback(champ) -> Dictionary:
	if not profile["champions"].get(champ, {}).get("comeback", false):
		return {}
	profile["champions"][champ].erase("comeback")
	return economy().get("comeback", {})

func _note_conversion(result, gains):
	for name in gains:
		result["converted"][name] = int(result["converted"].get(name, 0)) + int(gains[name])

# ---------- champion test bench (sandbox profile only; src/progression/test_bench.gd) ----------
# Every setter returns false (and changes nothing) outside the sandbox profile.
func bench_set_tier(champ_id, tier) -> bool:
	if not TestBench.active(profile) or not db.champions.has(champ_id):
		return false
	TestBench.entry(profile, champ_id)["tier"] = clamp(int(tier), -1, Prestige.MAX_TIER)
	return true

# Switches one star (main or bonus) of the champion's constellations on or off.
func bench_set_star(champ_id, node_id, on) -> bool:
	if not TestBench.active(profile) or not db.champions.has(champ_id):
		return false
	var off = TestBench.entry(profile, champ_id)["off"]
	if on:
		off.erase(node_id)
	elif not off.has(node_id):
		off.append(node_id)
	return true

# Main stars 1..count on and the rest off; bonus stars on or off together.
func bench_set_stars(champ_id, count, bonus = true) -> bool:
	var const_id = active_constellation(champ_id)
	if not TestBench.active(profile) or const_id == "":
		return false
	for n in db.constellations[const_id]["nodes"]:
		var kind = str(n.get("kind", ""))
		if kind == "star":
			bench_set_star(champ_id, n["id"], int(n.get("star", 0)) <= int(count))
		elif kind == "bonus":
			bench_set_star(champ_id, n["id"], bonus)
	return true

# Whether every bonus star of the active constellation is on.
func bench_bonus_on(champ_id) -> bool:
	var const_id = active_constellation(champ_id)
	if const_id == "":
		return false
	for n in db.constellations[const_id]["nodes"]:
		if str(n.get("kind", "")) == "bonus" and not node_unlocked(const_id, n["id"]):
			return false
	return true

# "" when the item can go on that card of the champion's starting deck.
func why_no_bench_item(champ_id, card_id, item_id) -> String:
	if not TestBench.active(profile):
		return "Test items are for the testing profile."
	if not db.items.has(item_id) or str(item_id).contains(Prestige.SEP):
		return "Unknown item."
	if not db.cards.has(card_id):
		return "Unknown card."
	var on = TestBench.items(profile, champ_id).filter(func(p): return p["card"] == card_id)
	var id = card_id
	for p in on:
		if p["item"] == item_id:
			return "That card already has it."
		var next = db.with_item(id, p["item"])
		if next != "":
			id = next
	var why = db.why_no_item(id, item_id)
	if why != "":
		return why.substr(0, 1).to_upper() + why.substr(1) + "."
	if TestBench.items(profile, champ_id).size() >= TestBench.MAX_ITEMS:
		return "At most %d test items." % TestBench.MAX_ITEMS
	return ""

func bench_add_item(champ_id, card_id, item_id) -> bool:
	if why_no_bench_item(champ_id, card_id, item_id) != "":
		return false
	TestBench.entry(profile, champ_id)["items"].append({"card": card_id, "item": item_id})
	return true

func bench_remove_item(champ_id, index) -> bool:
	if not TestBench.active(profile):
		return false
	var list = TestBench.entry(profile, champ_id)["items"]
	if index < 0 or index >= list.size():
		return false
	list.remove_at(index)
	return true

# Back to the sandbox's usual champion: every star on, the usual tier, no test items (level and relics stay).
func bench_reset(champ_id) -> bool:
	if not TestBench.active(profile):
		return false
	TestBench.reset(profile, champ_id)
	return true

# Sandbox only: set a relic's or a treasure's level straight away (up or down).
func set_relic_rank(relic_id, rank) -> bool:
	if not TestBench.active(profile) or not db.relics.has(relic_id) or str(relic_id).contains(RelicRanks.SEP):
		return false
	var ranks = profile.get("relic_ranks", {})
	ranks[relic_id] = clamp(int(rank), 1, max_relic_rank())
	profile["relic_ranks"] = ranks
	return true

func set_treasure_level(card_id, lvl) -> bool:
	if not TestBench.active(profile) or not db.cards.get(TreasureLevels.strip(card_id), {}).get("loot", false):
		return false
	_set_treasure_level(card_id, clamp(int(lvl), 1, max_treasure_level()))
	return true
