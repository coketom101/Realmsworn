extends "res://src/progression/progression_core.gd"
# Progression's reward layer (src/progression/progression.gd is the entry point): champion XP, Mastery and the
# start bonuses a champion takes into a run, relics and relic ranks, the Treasure Vault, the signature slot and
# saved relic builds.

func _init(card_db, profile_data):
	db = card_db
	profile = profile_data
	sync_relic_rules()
	sync_prestige_rules()
	RelicForge.sync(db, profile)

# ---------- champion XP (champion records that need Mastery and level rewards) ----------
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
	if not fixed.has("stars"):   # what you built at home (src/progression/stronghold.gd)
		sources.append_array(Stronghold.bonuses(profile))
	var b = combine_bonuses(sources, int(template(champ_id).get("base_relic_slots", 1)))
	# The star set the champion plays (src/progression/star_sets.gd): its deck changes and what it plays towards.
	var set = StarSets.for_run(db, active_constellation(champ_id))
	if not set.is_empty():
		b["star_set"] = set
	# The treasure the champion carries (one per adventure); trials with fixed stars leave it out like marks.
	var tr = chosen_treasure(champ_id) if not fixed.has("stars") else ""
	if tr != "":
		b["treasure"] = levelled_treasure(tr)
	# Sandbox test bench (src/progression/test_bench.gd): items put on starting cards for testing.
	if not fixed.has("stars"):
		for pair in TestBench.items(profile, champ_id):
			if db.items.has(pair["item"]) and db.cards.has(pair["card"]):
				b["items"].append(pair)
		if Stronghold.extra(profile, "champion_item") > 0:
			b["champion_item"] = "rare"
		if Stronghold.levels(profile) > 0:   # the enemies answer it (AdventureRun.KEEP_ANSWER)
			b["keep"] = Stronghold.levels(profile) / float(Stronghold.MAX_LEVEL * Stronghold.rooms().size())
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
	var cost = list[clamp(rank - 1, 0, list.size() - 1)].duplicate()
	var less = Stronghold.extra(profile, "relic_cost_percent")   # the deep anvil of your forge
	for k in cost if less > 0 else {}:
		cost[k] = int(ceil(int(cost[k]) * (100 - less) / 100.0))
	return cost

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
		return "Only %s can use that relic." % db.champions.get(only, {}).get("name", "another champion")   # (its pack may be off)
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
