extends RefCounted
# Adventure run state and rules, with no UI. The whole run is one JSON-safe Dictionary (`state`),
# so it can be saved at any point and resumed. Randomness comes from a seeded Rng whose state is
# stored in the run, so the same seed and the same choices give the same adventure.
const Prestige = preload("res://src/progression/prestige.gd")
const Rng = preload("res://src/engine/rng.gd")
const MapGenerator = preload("res://src/adventure/map_generator.gd")
const CardLibrary = preload("res://src/content/card_library.gd")
const World = preload("res://src/adventure/world.gd")
const TreasureLevels = preload("res://src/progression/treasure_levels.gd")
const ItemRarity = preload("res://src/engine/item_rarity.gd")
const Wayfarers = preload("res://src/adventure/wayfarers.gd")
const RelicSets = preload("res://src/content/relic_sets.gd")
const DeckBonds = preload("res://src/content/deck_bonds.gd")
const Heroics = preload("res://src/engine/heroics.gd")
const TeamUlt = preload("res://src/engine/team_ult.gd")
const BossGuard = preload("res://src/engine/boss_guard.gd")
const RunExtras = preload("res://src/adventure/run_extras.gd")
const Ascent = preload("res://src/adventure/ascent.gd")
const Synergies = preload("res://src/content/synergies.gd")
const StarSets = preload("res://src/progression/star_sets.gd")
const PairRun = preload("res://src/adventure/pair_run.gd")   # two champions with both decks and star powers
const PersonalGoals = preload("res://src/adventure/personal_goals.gd")
const CombatRules = preload("res://src/engine/combat.gd")
const Foes = preload("res://src/adventure/foes.gd")
const RunPacing = preload("res://src/adventure/run_pacing.gd")
const RunPressure = preload("res://src/adventure/run_pressure.gd")
const IntroFeatures = preload("res://src/progression/intro_features.gd")
const StarEffects = preload("res://src/progression/star_effects.gd")
const Oaths = preload("res://src/adventure/oaths.gd")
const GuestStars = preload("res://src/adventure/guest_stars.gd")
const Stories = preload("res://src/adventure/stories.gd")
const Fusion = preload("res://src/engine/fusion.gd")   # cards fused at the camp (src/adventure/camp_fusion.gd)
const Gilded = preload("res://src/adventure/gilded.gd")   # gilded cards and golden foes
const Grudges = preload("res://src/adventure/grudges.gd")
const Echoes = preload("res://src/adventure/echoes.gd")
const RunStory = preload("res://src/progression/run_story.gd")   # moments for the run's end page: RunStory.note
const GirlfriendMode = preload("res://src/progression/girlfriend_mode.gd")
const RelicRanks = preload("res://src/progression/relic_ranks.gd")
const Portents = preload("res://src/adventure/portents.gd")
const Missions = preload("res://src/adventure/missions.gd")
const Recruits = preload("res://src/adventure/recruits.gd")
const RelicForge = preload("res://src/progression/relic_forge.gd")
const LivingGround = preload("res://src/adventure/living_ground.gd")
const Spotlight = preload("res://src/adventure/spotlight.gd")
const Tides = preload("res://src/adventure/tides.gd")
const Monsters = preload("res://src/adventure/monsters.gd")
const Battlefield = preload("res://src/engine/battlefield.gd")
const MapHunter = preload("res://src/adventure/map_hunter.gd")
const Giants = preload("res://src/adventure/giants.gd")
const Plans = preload("res://src/adventure/plans.gd")
const Bounties = preload("res://src/progression/bounties.gd")
const RoadRival = preload("res://src/adventure/road_rival.gd")
const RiskIt = preload("res://src/adventure/risk_it.gd")
const LairRun = preload("res://src/adventure/lair_run.gd")
const Heist = preload("res://src/adventure/heist.gd")
const DayNight = preload("res://src/adventure/day_night.gd")
const ShortRoad = preload("res://src/adventure/short_road.gd")   # the quick length of an adventure
const BossChoice = preload("res://src/adventure/boss_choice.gd")   # two final bosses to choose from
const VERSION = 1
const COMBAT_TYPES = ["encounter", "elite", "boss"]
const NODE_TYPES = ["encounter", "elite", "boss", "shop", "healer", "card", "power", "relic", "gold", "event", "item", "champion",
	"upgrade", "removal", "treasure", "trader"]
# A treasure stop with no "reward" of its own: some gold and a choice of rare-or-better powers.
const TREASURE = {"gold": 30, "choose": "power", "min_rarity": "rare"}
const RARITY_RANK = {"common": 0, "rare": 1, "epic": 2, "legendary": 3}
const MIN_DECK = 10   # removal stops never take the deck below this
const ITEM_PRICES = {"common": 25, "rare": 40, "epic": 60, "legendary": 80}

var db
var state = {}
var rng
var _library = null   # CardLibrary for card regions, built on first use

func _init(card_db, saved = null):
	db = card_db
	rng = Rng.new(1)
	if saved != null:
		state = saved
		rng.state = int(state["rng"])
		if LairRun.on(state):   # a run as a boss: its powers and cards are not content (src/adventure/lairs.gd)
			LairRun.Lairs.install(db)
			for id in state["lair"]["called"]:
				db.materialize(id)
		# Cards with items are derived cards; build them again (ids whose content is missing are kept as they are).
		for id in state.get("deck", []):
			db.materialize(id)
		# Upgraded relics ("<id>+<rank>") are derived relics; build them again too.
		for id in state.get("relics", []):
			db.ability_source(id)
		# Prestige tier versions ("<id>^<tier>") of star powers, Marks and items are derived too.
		if JSON.stringify(state).contains(Prestige.SEP):
			Prestige.materialize_in(db, state)
		# Saves from before maps were kept in the run: keep the map as it is now, so later content updates
		# that change an adventure's stops can't break this run.
		if not state.has("generated") and not state.has("map_nodes") and db.adventures.has(state.get("adventure", "")):
			state["map_nodes"] = db.adventures[state["adventure"]].get("nodes", [])
		BossChoice.mend(self)

# Stop tiers, traders and richer events (src/adventure/wayfarers.gd). Made on demand so no reference cycle is kept.
func wayfarers():
	return Wayfarers.new(self)

func stop_tier(n) -> String:
	return wayfarers().stop_tier(n)

# Comeback boon (economy "comeback", src/progression/progression.gd take_comeback): a free choice of `count` powers
# of `rarity` (rerolls keep the rarity), claimed from the map whenever the player likes, plus `rerolls` rerolls.
func offer_comeback(cfg) -> bool:
	if typeof(cfg) != TYPE_DICTIONARY or cfg.is_empty():
		return false
	state["rerolls"] = int(state.get("rerolls", 0)) + int(cfg.get("rerolls", 0))
	state["comeback"] = {"count": int(cfg.get("count", 3)), "rarity": str(cfg.get("rarity", "common"))}
	_log("Comeback boon waiting: a free power choice")
	return true

func can_claim_comeback() -> bool:
	return typeof(state.get("comeback")) == TYPE_DICTIONARY and state.get("status", "") == "map"

func claim_comeback() -> bool:
	if not can_claim_comeback():
		return false
	var cfg = state["comeback"]
	state.erase("comeback")
	state["stay"] = {"status": "map", "offer": {}}
	state["comeback_rarity"] = str(cfg.get("rarity", "common"))   # rerolls of this choice keep the rarity
	_grant({"choose": "power", "count": int(cfg.get("count", 3))})
	return state["status"] == "reward"

# ---------- setup ----------
# `who` is a champion id (uses its starter deck) or a deck id (tests, sandbox).
# `bonuses` comes from Progression.start_bonuses(); `relics` are the equipped relic ids.
# `adventure_id` can also be a generated adventure Dictionary (random maps and modes); it is kept in the save.
# `mode` names the game mode ("" for a normal adventure); `mode_opts` are the generator options for endless floors,
# "short": true takes a normal adventure at its quick length (src/adventure/short_road.gd),
# plus "second" (double champion: the second champion) and "picks"/"champion_copies" (draft). "pair": true beside "second"
# brings the whole second champion (src/adventure/pair_run.gd); its bonuses and relics are then joined into the two arguments.
# Any run (a mode or a normal adventure) can take "second" (a partner champion: duo bonus, src/adventure/run_extras.gd)
# and "curses" (curse ids picked before the run; their heat raises the rewards).
func start(adventure_id, who, seed_value, bonuses = {}, relics = [], mode = "", mode_opts = {}):
	var generated = null
	if typeof(adventure_id) == TYPE_DICTIONARY:
		generated = adventure_id
		adventure_id = generated["id"]
	var adv = generated if generated != null else db.adventures[adventure_id]
	rng = Rng.new(seed_value)
	var begin = adv.get("start", {})
	var champion_id = who if db.champions.has(who) else ""
	var deck_id = db.champions[who]["starter_deck"] if champion_id != "" else who
	var nexus = max(1, int(begin.get("nexus", 20)) + int(bonuses.get("max_nexus", 0)))
	var set = bonuses.get("star_set", {})
	var deck = StarSets.deck_list(db, champion_id, str(set["id"])) if champion_id != "" and not set.is_empty() else db.deck_list(deck_id)
	var champ_card = db.decks[deck_id].get("champion", "")
	var partner = str(mode_opts.get("second", ""))
	var sworn = bool(mode_opts.get("pair", false)) and champion_id != "" and db.champions.has(partner) and partner != champion_id
	if sworn:
		deck.append_array(StarSets.deck_list(db, partner, str(bonuses.get("star_set2", {}).get("id", ""))))
	elif mode == "double" or (partner != "" and db.champions.has(partner) and partner != champion_id):
		deck = _double_deck(deck, champion_id, partner)
	elif mode == "draft":
		deck = []
		for i in range(int(mode_opts.get("champion_copies", 3))):
			deck.append(champ_card)
	deck.append_array(bonuses.get("cards", []))
	# Starting items (champion levels, constellation stars) go on every copy of that card.
	for pair in bonuses.get("items", []):
		for i in range(deck.size()):
			if db.base_of(deck[i]) == pair.get("card", ""):
				var id = db.with_item(deck[i], pair.get("item", ""))
				if id != "":
					deck[i] = id
	# Two-half relics (tools/relic_halves.py): a relic's card half rides on every copy of its champion's card.
	for rid in relics:
		var half = db.relic_half(rid)
		var owner = str(db.items.get(half, {}).get("champion", ""))
		if half == "" or not db.champions.has(owner):
			continue
		var card = str(db.champions[owner].get("card", ""))
		for i in range(deck.size()):
			if db.base_of(deck[i]) == card:
				var id = db.with_item(deck[i], half)
				if id != "":
					deck[i] = id
	# The treasure carried into this adventure (Progression.chosen_treasure, src/progression/treasure_levels.gd):
	# one copy in the deck, drawn by Round 3 of every battle, never removed.
	var treasure = str(bonuses.get("treasure", ""))
	if treasure != "" and (not db.materialize(treasure) or not db.cards[treasure].get("loot", false)):
		treasure = ""
	if treasure != "":
		deck.append(treasure)
	var powers = begin.get("powers", []).duplicate()
	for pw in bonuses.get("powers", []):
		if not powers.has(pw):
			powers.append(pw)
	state = {"save_version": VERSION, "adventure": adventure_id, "deck_id": deck_id, "champion_id": champion_id,
		"champion": db.decks[deck_id].get("champion", ""), "seed": seed_value,
		"deck": deck, "nexus": nexus, "max_nexus": nexus, "relics": relics.duplicate(), "relics_found": [], "xp": 0,
		"heal_bonus": int(bonuses.get("heal_bonus", 0)), "persist": {"counters": {}, "uses": {}},
		"gold": max(0, int(begin.get("gold", 0)) + int(bonuses.get("start_gold", 0))), "powers": powers,
		"revives": max(0, int(begin.get("revives", 0)) + int(bonuses.get("revives", 0))),
		"rerolls": max(0, int(begin.get("rerolls", 0)) + int(bonuses.get("rerolls", 0))), "supports": [],
		"regen": max(0, int(begin.get("regen", 0)) + int(bonuses.get("regen", 0))), "start_relics": relics.size(),
		"start_powers": powers.size(),
		"vision": max(0, int(begin.get("vision", 0)) + int(bonuses.get("vision", 0))),
		"position": "", "completed": [], "status": "map", "node": "", "offer": {}, "combat": {},
		"log": [], "stats": {"wins": 0, "gold_earned": 0, "cards_added": 0, "cards_removed": 0,
		"powers_gained": 0, "damage_taken": 0}}
	if treasure != "":
		state["treasure"] = treasure
	if champion_id != "" and not set.is_empty():
		state["star_set"] = set.duplicate()
	if sworn:
		state["pair"] = true
		if not bonuses.get("star_set2", {}).is_empty():
			state["star_set2"] = bonuses["star_set2"].duplicate()
	# The pet you wore when the run started (src/progression/pets.gd) and its small perk, frozen for the whole run.
	var pet_power = str(bonuses.get("pet_power", ""))
	if pet_power != "" and db.powers.has(pet_power) and db.powers[pet_power].get("pet", false):
		state["pet"] = str(bonuses.get("pet", ""))
		state["pet_power"] = pet_power
		_power_bonus(db.powers[pet_power].get("on_gain", {}))   # a pet's start-of-run gift (gold, rerolls, Nexus, revives)
	if generated != null:
		state["generated"] = generated
	else:
		state["map_nodes"] = adv.get("nodes", [])   # the run keeps its own map (see adventure())
		if mode == "" and mode_opts.get("short", false):
			ShortRoad.cast(self, adv, seed_value)   # fewer of its stops
	cast_foes()
	_cast_boss_pool()
	GuestStars.place(self)   # one event stop may become the Wandering Star (guest stars)
	_relic_start_bonuses()
	if bonuses.get("champion_item", "") != "":
		_champion_gift(str(bonuses["champion_item"]))
	# Bonus-star run effects (src/progression/star_effects.gd): items on gained cards and support champions, perks.
	if not bonuses.get("acquire_items", []).is_empty():
		state["acquire_items"] = bonuses["acquire_items"].duplicate(true)
	if not bonuses.get("support_items", []).is_empty():
		state["support_items"] = bonuses["support_items"].duplicate()
	if not bonuses.get("perks", {}).is_empty():
		state["perks"] = bonuses["perks"].duplicate()
	if float(bonuses.get("keep", 0.0)) > 0.0:
		state["keep"] = float(bonuses["keep"])   # how much of your stronghold stands, 0 to 1 (keep_answer)
	if mode != "":
		state["mode"] = mode
		state["mode_opts"] = mode_opts.duplicate(true)
		state["floor"] = 1
	Heist.cast(self)   # a heist run's alarm and bag
	if mode == "world" and typeof(mode_opts.get("world")) == TYPE_DICTIONARY:
		state["world"] = mode_opts["world"].duplicate(true)
		state["mode_opts"].erase("world")
	if db.champions.has(partner) and partner != champion_id and champion_id != "":
		state["second_champion"] = partner
		state["supports"] = [partner]
		_apply_duo()
	if sworn:
		PairRun.arm(self)
		PairRun.dress(self)   # no support champion stops
	_apply_curses(mode_opts.get("curses", []))
	# Prestige adventure tier (1 Bronze .. 4 Diamond, up to the champion's own tier; main checks that): stronger enemies.
	var ptier = clamp(int(mode_opts.get("prestige", 0)), 0, Prestige.MAX_TIER)
	if ptier > 0:
		state["prestige"] = ptier
	if mode == "draft":
		state["status"] = "draft"
		state["draft"] = {"left": int(mode_opts.get("picks", 20)), "options": [], "picked": 0}
		_roll_draft()
	state["start_items"] = run_items()   # what you started with (RunPressure.held_percent)
	state["start_supports"] = state["supports"].size()
	_sync_rng()
	_log("Adventure started: %s with %s" % [adv["name"], db.decks[deck_id]["name"]])
	if state.has("world"):
		state["world"]["checkpoint"] = World.snapshot(state)

# Upgraded relics with no numbers to grow give a start bonus instead (src/progression/relic_ranks.gd "fallback").
func _relic_start_bonuses():
	for id in state["relics"]:
		var src = db.ability_source(id)
		if src == null:
			continue
		var b = src.get("start_bonus", {})
		if int(b.get("max_nexus", 0)) > 0:
			state["max_nexus"] += int(b["max_nexus"])
			state["nexus"] += int(b["max_nexus"])
		if int(b.get("gold", 0)) > 0:
			state["gold"] += int(b["gold"])
		# Run-shaping relics (relics_batch2): extra rerolls or revives for the whole run.
		if int(b.get("rerolls", 0)) > 0:
			state["rerolls"] = int(state.get("rerolls", 0)) + int(b["rerolls"])
		if int(b.get("revives", 0)) > 0:
			state["revives"] = int(state.get("revives", 0)) + int(b["revives"])

# ---------- double champion ----------
# The first champion's starter deck makes room for the second champion: 3 copies of its card and two copies of
# each of its support cards replace the most common other cards, so the deck keeps its size.
# ---------- duos and curses (src/adventure/run_extras.gd) ----------
# The duo bonus of the run's two champions: its powers and start changes.
func _apply_duo():
	var d = RunExtras.duo_for(db, state.get("champion_id", ""), state.get("second_champion", ""))
	if d == null:
		return
	state["duo"] = d["id"]
	for pw in d.get("powers", []):
		if db.ability_source(pw) != null and not state["powers"].has(pw):
			state["powers"].append(pw)
	_start_changes(d.get("start", {}))
	_log("Duo bonus: " + str(d.get("name", d["id"])))

func _apply_curses(ids):
	# Ascent levels (src/adventure/ascent.gd) go first, so a picked curse that repeats one of their rules is dropped.
	var ordered = ids.filter(func(id): return Ascent.is_level(db, id)) + ids.filter(func(id): return not Ascent.is_level(db, id))
	var valid = RunExtras.valid_curses(db, ordered)
	if valid.is_empty():
		return
	var rules = RunExtras.curse_rules(db, valid)
	state["curses"] = valid
	state["heat"] = RunExtras.heat(db, valid)
	var level = Ascent.level_of(db, valid)
	if level > 0:
		state["ascent"] = level
	state["curse_rules"] = {"mutators": rules["mutators"], "run": rules["run"]}
	state["curse_gold"] = curse_gold_per_win()
	_start_changes(rules["start"])
	_log("Curses taken: %d (heat %d)" % [valid.size(), state["heat"]])
	if level > 0:
		_log("Ascent %d" % level)

# Gold paid for every battle won under curses: the picked curses' heat at the economy's rate, the Ascent level at
# Ascent.GOLD_PER_LEVEL (pay: the economy's "curses" block).
func curse_gold_per_win(pay = {}) -> int:
	var cs = state.get("curses", [])
	return RunExtras.gold_per_win(max(0, heat() - Ascent.heat_of(db, cs)), pay) + ascent() * Ascent.GOLD_PER_LEVEL

# The run's Ascent level (0 = none).
func ascent() -> int:
	return int(state.get("ascent", 0))

# Takes one more curse during a run (a story event's pact): its heat, rules and gold per win join the run's, and
# its start changes happen now. A curse already taken (or unknown) does nothing.
func take_curse(id):
	var have = state.get("curses", [])
	if have.has(id) or not db.curses.has(id):
		return false
	var valid = RunExtras.valid_curses(db, have + [id])
	if not valid.has(id):
		return false
	var rules = RunExtras.curse_rules(db, valid)
	state["curses"] = valid
	state["heat"] = RunExtras.heat(db, valid)
	state["curse_rules"] = {"mutators": rules["mutators"], "run": rules["run"]}
	state["curse_gold"] = curse_gold_per_win()
	_start_changes(RunExtras.curse_rules(db, [id])["start"])
	_log("Pact: %s (heat %d)" % [db.curses[id].get("name", id), state["heat"]])
	return true

func _start_changes(start):
	for k in start:
		match k:
			"nexus":
				state["max_nexus"] = max(1, int(state["max_nexus"]) + int(start[k]))
				state["nexus"] = clamp(int(state["nexus"]) + int(start[k]), 1, state["max_nexus"])
			"gold", "rerolls", "revives":
				state[k] = max(0, int(state.get(k, 0)) + int(start[k]))

# The run's heat (0 without curses) and a curse rule for shops, healers and reward choices (0 when none).
func heat():
	return int(state.get("heat", 0))

func curse_run(key):
	return int(state.get("curse_rules", {}).get("run", {}).get(key, 0))

# A run rule from curses plus held powers (powers batch 3): power field "run" {price_percent, heal_percent,
# reward_options, gold_percent} adds to the curses' numbers, once per copy held.
const POWER_RUN_KEYS = ["price_percent", "heal_percent", "reward_options", "gold_percent"]
func run_rule(key):
	var n = curse_run(key)
	if state.get("girlfriend", false):   # Girlfriend mode: half-price shops, double gold, bigger heals
		n += int(GirlfriendMode.RUN_BONUS.get(key, 0))
	var sr = state.get("season", {}).get("run", {}) if typeof(state.get("season")) == TYPE_DICTIONARY else {}
	if typeof(sr) == TYPE_DICTIONARY:   # rule seasons (src/adventure/seasons.gd)
		n += int(sr.get(key, 0))
	n += int(dark().get("run", {}).get(key, 0))   # richer loot on a road the Dark holds
	var from_powers = 0
	for pw in state.get("powers", []) + pet_powers() + season_powers():
		var r = db.powers.get(pw, {}).get("run", {})
		if typeof(r) == TYPE_DICTIONARY:
			from_powers += int(r.get(key, 0))
	# Map relics (uniqueness direction 8): a relic's "run" block adds the same way.
	for rid in state.get("relics", []):
		var rr = db.relics.get(rid, {}).get("run", {})
		if typeof(rr) == TYPE_DICTIONARY:
			from_powers += int(rr.get(key, 0))
	# Power dials (run_bonus): the bonuses powers give the run shrink on the lower steps. A price change is a
	# bonus when it is negative (cheaper shops), so the size is scaled either way; curses and Girlfriend mode stay.
	var rb = dial_rule("run_bonus")
	if rb != null and from_powers != 0:
		from_powers = int(round(from_powers * float(rb)))
	return n + from_powers

# A power dial rule lever for the run (power_dials.gd "rules"): state["power_dials"] is the run's current dial
# block, kept in step with the settings by main (set_power_dials), so changes apply from the next reward or shop.
func dial_rule(key, default = null):
	var d = state.get("power_dials", {})
	var r = d.get("player", {}).get("rules") if typeof(d) == TYPE_DICTIONARY else null
	return r.get(key, default) if typeof(r) == TYPE_DICTIONARY else default

# The settings' dial block (main.power_dials()); {} = the classic settings.
func set_power_dials(block):
	if typeof(block) == TYPE_DICTIONARY and not block.is_empty():
		state["power_dials"] = block.duplicate(true)
	else:
		state.erase("power_dials")

# The run's pet perk (src/progression/pets.gd): a power held beside the others, never offered, never lost.
func pet_powers() -> Array:
	var pw = str(state.get("pet_power", ""))
	return [pw] if pw != "" and db.powers.has(pw) else []

# The powers a run plays under without holding them, for you or for every enemy: the rule season's
# (src/adventure/seasons.gd), your lasting perks (state["lasting"]: the dawn perks of src/progression/encroaching_dark.gd)
# the gift of a personal goal (src/adventure/personal_goals.gd)
# and the curses of a road the Dark holds. They never count as powers held.
func season_powers(side = "player_powers") -> Array:
	var s = state.get("season", {})
	var ids = s.get(side, []).filter(func(p): return db.powers.has(p)) if typeof(s) == TYPE_DICTIONARY else []
	var more = state.get("lasting", []) if side == "player_powers" else dark().get("curses", [])
	var gift = PersonalGoals.powers(state) if side == "player_powers" else []   # what your champion gave for its goal
	return ids + ((more if typeof(more) == TYPE_ARRAY else []) + gift).filter(func(p): return db.ability_source(p) != null)

# The Dark on this road ({} on every other): {place, level, curses, nexus, pay, run} (EncroachingDark.terms).
func dark() -> Dictionary:
	var d = state.get("dark", {})
	return d if typeof(d) == TYPE_DICTIONARY else {}

# Girlfriend mode (the setting, kept in step by main): its run rules and double XP follow state["girlfriend"].
# Story events (src/adventure/stories.gd): main turns them on from the "story_events" setting right after start().
func set_stories(on):
	if on:
		state["stories"] = true
		Stories.place(self)
	else:
		state.erase("stories")

# Portents (src/adventure/portents.gd): main turns them on from the "portents" setting right after start().
func set_portents(on):
	if on:
		state["portents"] = true
	else:
		state.erase("portents")

# Living battlefields (src/adventure/living_ground.gd): main turns them on from the "living_ground" setting after start().
func set_living_ground(on):
	if on:
		state["living_ground"] = true
	else:
		state.erase("living_ground")

# Battles with a mission (src/adventure/missions.gd): main turns them on from the "missions" setting after start().
func set_missions(on):
	if on:
		state["missions"] = true
	else:
		state.erase("missions")

# Wild monsters (src/adventure/monsters.gd): main turns them on from the "wild_monsters" setting after start().
func set_wild_monsters(on):
	if on:
		state["wild_monsters"] = true
	else:
		state.erase("wild_monsters")

# One extra per battle (src/adventure/spotlight.gd): main turns it on for every new run after start(). `chains`: the
# setting "Ultimates and Chains" is on.
func set_spotlight(on, chains = true):
	if on and not state.has("guided"):
		state["spotlight"] = {"chains": chains}
	else:
		state.erase("spotlight")

# Gilded cards and golden foes (src/adventure/gilded.gd): main turns them on from the "gilded" setting after start().
func set_gilded(on):
	if on and not state.has("guided"):
		state["gilded"] = true
	else:
		state.erase("gilded")

# A choice of final boss (src/adventure/boss_choice.gd): main turns it on from the "boss_choice" setting right after
# start(), before anything else is cast on the map.
func set_boss_choice(on):
	if on:
		BossChoice.cast(self)
	else:
		state.erase("boss_choice")

# Giant bosses (src/adventure/giants.gd): main turns them on from the "giant_bosses" setting right after start(), once
# a grudge foe has taken its place.
func set_giants(on):
	if on:
		state["giants"] = true
		Giants.place(self)
	else:
		state.erase("giants")

# Day and night (src/adventure/day_night.gd): main turns them on from the "day_night" setting, once grudge foes and
# giants have taken their stops.
func set_day_night(on):
	if on:
		state["day_night"] = true
		DayNight.cast(self)
	else:
		state.erase("day_night")
		state.erase("night")

# Who chases or races you on this road, as src/adventure/road_extras.gd dealt it (main, right after start()). With both
# on (a run or a run code from before that file) the rival's own roll picks one of them.
func set_chasers(rival, hunter):
	if hunter:
		state["hunt"] = true
	set_rival(rival)
	set_hunter(hunter)

# The Hunter (src/adventure/map_hunter.gd).
func set_hunter(on):
	if on:
		state["hunt"] = true
	else:
		state.erase("hunt")
	_cast_hunter()

# The road rival (src/adventure/road_rival.gd).
func set_rival(on):
	if on:
		state["race"] = true
		RoadRival.cast(self)
	else:
		state.erase("race")
		state.erase("rival")

# A road has a rival or the Hunter, never both.
func _cast_hunter():
	if state.get("hunt", false) and not RoadRival.active(state):
		MapHunter.cast(self)
	else:
		state.erase("hunter")

# Recruit your enemies (src/adventure/recruits.gd): main turns it on from the "recruit_elites" setting after start().
func set_recruiting(on):
	if on:
		state["recruiting"] = true
	else:
		state.erase("recruiting")

# Risk it for more (src/adventure/risk_it.gd): main turns it on from the "risk_battles" setting after start().
func set_risk(on):
	if on:
		state["risk"] = {"used": 0, "map": ""}
	else:
		state.erase("risk")

# A new map (an endless floor, a world chapter) starts a new day and a new race or a new hunt.
func _cast_chasers():
	if state.get("day_night", false):
		DayNight.cast(self)
	set_chasers(state.get("race", false), state.get("hunt", false))

func set_girlfriend(on):
	if on:
		state["girlfriend"] = true
	else:
		state.erase("girlfriend")

func curse_price_factor() -> float:
	return max(0.1, 1.0 + run_rule("price_percent") / 100.0)

# Mutators for every battle: the adventure's own (Nightmares, modes) plus the curses'.
func run_mutators():
	var mut = adventure().get("mutators", {})
	var extra = state.get("curse_rules", {}).get("mutators", {})
	if typeof(extra) != TYPE_DICTIONARY or extra.is_empty():
		return mut
	return RunExtras.merge_mutators(mut, extra)

func _double_deck(deck, first_id, second_id):
	if not db.champions.has(second_id) or second_id == first_id:
		return deck
	var c2 = db.champions[second_id]
	var add = [c2["card"], c2["card"], c2["card"]]
	for id in c2.get("support_cards", []):
		if db.cards.has(id):
			add.append_array([id, id])
	var counts = {}
	for id in deck:
		if not db.cards[id].get("champion", false):
			counts[id] = counts.get(id, 0) + 1
	var out = deck.duplicate()
	var removed = 0
	while removed < add.size() and not counts.is_empty():
		var ids = counts.keys()
		ids.sort_custom(func(a, b): return [-counts[a], a] < [-counts[b], b])
		for id in ids:
			if removed >= add.size():
				break
			out.erase(id)
			counts[id] -= 1
			if counts[id] <= 0:
				counts.erase(id)
			removed += 1
	out.append_array(add)
	return out

# ---------- draft ----------
# Draft mode: the deck starts with the champion only; the player picks one of three cards until the picks run out.
# Offers come from the adventure's card pool and the champion's own starter deck; at most 3 copies of a card.
func _draft_pool():
	var pool = {}
	for id in adventure().get("pools", {}).get("cards", []):
		pool[id] = true
	if state.get("deck_id", "") != "" and db.decks.has(state["deck_id"]):
		for id in db.decks[state["deck_id"]]["cards"]:
			pool[id] = true
	var out = []
	for id in pool:
		if db.cards.has(id) and not db.cards[id].get("token", false) and not db.cards[id].get("champion", false) and not db.cards[id].get("loot", false) and state["deck"].count(id) < 3:
			out.append(id)
	out.sort()
	return out

# Each offer holds, when it can, one card from the champion's own deck and support cards, one from the champion's
# region and one from anywhere in the pool, in random order, so every draft can follow the champion's plan.
func _roll_draft():
	var pool = _draft_pool()
	rng.shuffle(pool)
	var own = {}
	var champ = state.get("champion_id", "")
	if db.champions.has(champ):
		for id in db.champions[champ].get("support_cards", []):
			own[id] = true
	if state.get("deck_id", "") != "" and db.decks.has(state["deck_id"]):
		for id in db.decks[state["deck_id"]]["cards"]:
			own[id] = true
	var regions = run_regions()
	var offer = []
	for want in ["own", "region"]:
		for id in pool:
			if offer.has(id):
				continue
			if (want == "own" and own.has(id)) or (want == "region" and regions.has(region_of(id)) and not own.has(id)):
				offer.append(id)
				break
	for id in pool:
		if offer.size() >= 3:
			break
		if not offer.has(id):
			offer.append(id)
	rng.shuffle(offer)
	state["draft"]["options"] = offer

# Spends a reroll for a new draft offer.
func draft_reroll():
	if state["status"] != "draft" or int(state.get("rerolls", 0)) <= 0:
		return false
	state["rerolls"] = int(state["rerolls"]) - 1
	_roll_draft()
	_sync_rng()
	return true

# The offer a careful player would take (used by the simulator's bot and as a hint): the champion's own cards
# first, then the champion's region, then whatever fills the mana curve and keeps about 60% units.
func draft_suggest():
	var opts = state.get("draft", {}).get("options", [])
	if opts.is_empty():
		return -1
	var own = {}
	var champ = state.get("champion_id", "")
	if db.champions.has(champ):
		for id in db.champions[champ].get("support_cards", []):
			own[id] = 3.0
	if state.get("deck_id", "") != "" and db.decks.has(state["deck_id"]):
		for id in db.decks[state["deck_id"]]["cards"]:
			own[id] = max(own.get(id, 0.0), 2.0)
	var curve = {}
	var units = 0
	for id in state["deck"]:
		var c = db.cards.get(db.base_of(id), {})
		var cost = min(int(c.get("cost", 0)), 6)
		curve[cost] = curve.get(cost, 0) + 1
		if c.get("type", "") == "unit":
			units += 1
	var target = {0: 1, 1: 3, 2: 5, 3: 5, 4: 4, 5: 3, 6: 2}
	var unit_share = float(units) / max(1, state["deck"].size())
	var regions = run_regions()
	var best = 0
	var best_score = -999.0
	for i in range(opts.size()):
		var c = db.cards[opts[i]]
		var cost = min(int(c.get("cost", 0)), 6)
		var score = own.get(opts[i], 0.0)
		if regions.has(region_of(opts[i])):
			score += 1.5
		if card_fits_run(opts[i]):
			score += 1.0
		score += 0.5 * (target.get(cost, 1) - curve.get(cost, 0))
		if c.get("type", "") == "unit":
			score += 1.0 if unit_share < 0.6 else -0.5
		score += 0.3 * c.get("keywords", []).size()
		if score > best_score:
			best_score = score
			best = i
	return best

func draft_pick(index):
	if state["status"] != "draft" or index < 0 or index >= state["draft"]["options"].size():
		return false
	var id = state["draft"]["options"][index]
	_join_deck(id)
	state["draft"]["left"] = int(state["draft"]["left"]) - 1
	state["draft"]["picked"] = int(state["draft"].get("picked", 0)) + 1
	if state["draft"]["left"] <= 0 or _draft_pool().is_empty():
		state["status"] = "map"
		state["draft"]["options"] = []
		_log("Draft finished: %d cards" % state["deck"].size())
	else:
		_roll_draft()
	_sync_rng()
	return true

# The run's adventure. A fixed adventure's map (its stops and routes) is kept in the run as "map_nodes" when the
# run starts, so a content update that adds, removes or renames stops never breaks a run in progress: the run
# goes on with the map it started with, and everything else (pools, prices, names) comes from the content.
# While the content still holds the same map (the usual case, and every test) the content's own entry is used.
var _frozen_adv = null    # the content's adventure with this run's own map (built when the two differ)
var _frozen_from = null   # the content entry _frozen_adv was built from

func adventure():
	if state.has("generated"):
		return state["generated"]
	var adv = db.adventures[state["adventure"]]
	var nodes = state.get("map_nodes", null)
	if nodes == null or is_same(nodes, adv.get("nodes", null)):
		return adv
	if _frozen_adv != null and is_same(_frozen_from, adv) and is_same(_frozen_adv["nodes"], nodes):
		return _frozen_adv
	if nodes == adv.get("nodes", null):   # the same map (a loaded save, reloaded content): share the content's
		state["map_nodes"] = adv["nodes"]
		return adv
	_frozen_adv = adv.duplicate(false)
	_frozen_adv["nodes"] = nodes
	if ShortRoad.on(state):
		ShortRoad.dress(_frozen_adv, state)
	_frozen_from = adv
	return _frozen_adv

func node(node_id) -> Variant:
	if str(node_id) == MapHunter.ID:   # the Hunter's battle is a stop that is not on the map (src/adventure/map_hunter.gd)
		return state["hunter"]["stop"] if typeof(state.get("hunter")) == TYPE_DICTIONARY and state["hunter"].has("stop") else null
	if str(node_id) == RoadRival.ID:   # so is the rival's duel (src/adventure/road_rival.gd)
		return state["rival"]["stop"] if typeof(state.get("rival")) == TYPE_DICTIONARY else null
	if str(node_id) == RiskIt.ID:   # and the battle you risk a reward for (src/adventure/risk_it.gd)
		return state["risk"].get("stop") if typeof(state.get("risk")) == TYPE_DICTIONARY else null
	for n in adventure()["nodes"]:
		if n["id"] == node_id:
			return n
	return null

func current_node() -> Variant:
	return node(state["node"])

func is_over():
	return state["status"] in ["won", "lost"]

func available_nodes():
	if LairRun.on(state):
		return []   # nobody walks a lair (src/adventure/lair_run.gd)
	if state["status"] != "map":
		return []
	var out = adventure()["start"]["nodes"].duplicate() if state["position"] == "" else node(state["position"])["next"].duplicate()
	return out.filter(func(id): return node(id) != null and not is_hidden(node(id)))

# ---------- secret stops ----------
# A node with "secret": {conditions} stays hidden (not drawn, not reachable) until every condition holds:
# "elites" elite battles won, "gold" gold in hand, "powers" powers held, "nexus" Nexus health, "visited" node ids done,
# "flags" set by event options, "wins" battles won, "flawless" battles won without losing Nexus health,
# "heat" curse heat of the run, "duo" (1) a partner champion. A node with "secret_boss" marks a secret boss.
func is_hidden(n):
	return n.has("secret") and not secret_open(n)

func secret_open(n):
	var cond = n.get("secret", {})
	if typeof(cond) != TYPE_DICTIONARY:
		return true
	if cond.has("elites"):
		var won = 0
		for id in state["completed"]:
			var c = node(id)
			if c != null and c["type"] == "elite":
				won += 1
		if won < int(cond["elites"]):
			return false
	if cond.has("gold") and int(state["gold"]) < int(cond["gold"]):
		return false
	if cond.has("powers") and state["powers"].size() < int(cond["powers"]):
		return false
	if cond.has("nexus") and int(state["nexus"]) < int(cond["nexus"]):
		return false
	for id in cond.get("visited", []):
		if not state["completed"].has(id):
			return false
	for f in cond.get("flags", []):
		if not state.get("flags", []).has(str(f)):
			return false
	if cond.has("wins") and int(state.get("stats", {}).get("wins", 0)) < int(cond["wins"]):
		return false
	if cond.has("flawless") and int(state.get("stats", {}).get("flawless", 0)) < int(cond["flawless"]):
		return false
	if cond.has("heat") and heat() < int(cond["heat"]):
		return false
	if int(cond.get("duo", 0)) > 0 and not state.has("second_champion"):
		return false
	return true

# The reason a secret stop is still hidden, for hints ("" when it is open).
func secret_hint(n):
	var cond = n.get("secret", {})
	if typeof(cond) != TYPE_DICTIONARY or secret_open(n):
		return ""
	var bits = []
	if cond.has("elites"):
		bits.append("win %d elite battle%s" % [int(cond["elites"]), "" if int(cond["elites"]) == 1 else "s"])
	if cond.has("gold"):
		bits.append("hold %d gold" % int(cond["gold"]))
	if cond.has("powers"):
		bits.append("hold %d powers" % int(cond["powers"]))
	if cond.has("nexus"):
		bits.append("keep %d Nexus health" % int(cond["nexus"]))
	if not cond.get("visited", []).is_empty():
		bits.append("visit certain stops")
	if not cond.get("flags", []).is_empty():
		bits.append(str(cond.get("hint", "make a certain choice on the road")))
	if cond.has("wins"):
		bits.append("win %d battles" % int(cond["wins"]))
	if cond.has("flawless"):
		bits.append("win %d battle%s without losing Nexus health" % [int(cond["flawless"]), "" if int(cond["flawless"]) == 1 else "s"])
	if cond.has("heat"):
		bits.append("travel under curses of heat %d or more" % int(cond["heat"]))
	if int(cond.get("duo", 0)) > 0:
		bits.append("travel with a partner champion")
	return " and ".join(PackedStringArray(bits))

func _sync_rng():
	state["rng"] = rng.state

func _log(line):
	state["log"].append(line)

# ---------- moving on the map ----------
func enter(node_id):
	if str(node_id) == MapHunter.ID:   # turn and fight the Hunter (src/adventure/map_hunter.gd)
		if not MapHunter.can_fight(state):
			return false
		_hunter_fight("")
		return true
	if not available_nodes().has(node_id):
		return false
	var n = node(node_id)
	if RoadRival.bars(self, n):   # the rival waits in front of the last boss: the duel comes first
		RoadRival.begin_fight(self)
		_fight_off_map(RoadRival.ID)
		return true
	if Heist.on(state) and str(node_id) == Heist.EXIT:   # the way out of a heist: slip through while it is quiet
		return Heist.go_out(self)
	RoadRival.on_move(self, str(node_id))
	# The Hunter follows you; at a rest stop it may catch you, and you fight it before the stop opens.
	if MapHunter.on_move(state, n):
		_hunter_fight(str(node_id))
		return true
	return _open_stop(node_id)

func _hunter_fight(then):
	MapHunter.begin_fight(self, then)
	_fight_off_map(MapHunter.ID)

# A battle at a stop that is not on the map (the Hunter's, the rival's, the one you risk a reward for).
func _fight_off_map(id):
	state["node"] = id
	state["offer"] = {}
	for k in ["trial", "notice", "fight"]:
		state.erase(k)
	state["status"] = "combat"
	state["combat"] = {"seed": rng.next_int(0x7fffffff), "history": [], "rules": CombatRules.RULES}
	_sync_rng()

# Opens a stop you have moved to (enter() has checked it is open).
func _open_stop(node_id):
	BossChoice.settle(self, node_id)
	var n = node(node_id)
	state["node"] = node_id
	state["offer"] = {}
	if str(state.get("trial", {}).get("node", "")) != str(node_id):
		state.erase("trial")   # a trial taken for another stop lapses
	state.erase("notice")
	state.erase("fight")
	var w = wayfarers()
	match n["type"]:
		"encounter", "elite", "boss":
			state["status"] = "combat"
			state["combat"] = {"seed": rng.next_int(0x7fffffff), "history": [], "rules": CombatRules.RULES}   # frozen: a resumed battle replays under its own rules
			_log("Battle: " + n.get("name", n["type"]))
		"shop":
			state["status"] = "shop"
			var cfg = n.get("shop", {}).duplicate()
			cfg["cards"] = int(cfg.get("cards", 3)) + w.extra_options(n)
			state["offer"] = _make_shop(cfg, w.price_mult(n))
		"trader":
			state["status"] = "trader"
			state["offer"] = w.open_trader(n)
		"healer":
			state["status"] = "healer"
		"card", "power", "relic", "item", "champion":
			_grant(w.tiered_reward(n.get("reward", {"choose": n["type"]}), n))
		"gold":
			_grant(w.tiered_reward(n.get("reward", {}), n))
		"event":
			state["status"] = "event"
			Stories.arrive(self, n)   # a story stop deals its event from the story deck (src/adventure/stories.gd)
		"upgrade":
			_grant(w.tiered_reward(n.get("reward", {"choose": "upgrade", "count": 3}), n))
		"removal":
			state["status"] = "removal"
			state["offer"] = {"left": int(n.get("removals", 1)), "removed": 0}
		"treasure":
			_grant(w.tiered_reward(n.get("reward", TREASURE), n))
		_:
			return false
	_sync_rng()
	return true

# Gives fixed rewards, then opens a choice if the reward has one; otherwise finishes the node.
func _grant(reward):
	reward = PairRun.reward(self, reward) if reward.get("choose", "") == "champion" else reward   # (a pair takes nobody else along)
	var gold = int(reward.get("gold", 0))
	if gold > 0 and run_rule("gold_percent") != 0:
		gold = max(0, int(round(gold * (1.0 + run_rule("gold_percent") / 100.0))))
	if gold != 0:
		state["gold"] = max(0, state["gold"] + gold)
		if gold > 0:
			state["stats"]["gold_earned"] += gold
	if reward.has("heal"):
		heal_nexus(int(reward["heal"]))
	if reward.has("max_nexus"):
		state["max_nexus"] += int(reward["max_nexus"])
		state["nexus"] += int(reward["max_nexus"])
	for card_id in reward.get("cards", []):
		_add_card(card_id)
	for power_id in reward.get("powers", []):
		_add_power(power_id)
	for k in ["revives", "rerolls"]:   # story events: a revive token or rerolls
		if int(reward.get(k, 0)) > 0:
			state[k] = int(state.get(k, 0)) + int(reward[k])
	if str(reward.get("curse", "")) != "":
		take_curse(str(reward["curse"]))   # a pact: the curse's heat pays more at the end of the run
	var choose = reward.get("choose", "")
	if choose != "":
		var target = reward.get("target", "")
		_versions = int(reward.get("versions", UPGRADE_VERSIONS))
		var count = int(reward.get("count", 3))
		var rolled = bool(reward.get("rolled", false))   # a second one of an offer that has these already (RiskIt.win)
		if run_rule("reward_options") != 0 and count >= 2 and not rolled:
			count = max(2, count + run_rule("reward_options"))   # curse Narrow Roads, powers such as Wide Roads
		count += 0 if rolled else perk({"card": "card_options", "power": "power_options", "item": "item_options", "champion": "support_options"}.get(choose, ""))
		var options = _roll_choices(choose, count, reward.get("pool", ""), reward.get("without", []), reward.get("min_rarity", ""), target)
		# Guest stars: now and then the last slot of a normal power offer is another champion's star power.
		if choose == "power" and reward.get("pool", "") == "" and reward.get("min_rarity", "") == "" \
				and not options.is_empty() and not state.has("comeback_rarity"):
			var guest = GuestStars.offer_slot(self, options)
			if guest != "":
				options[options.size() - 1] = guest
		if not options.is_empty():
			state["status"] = "reward"
			state["offer"] = {"kind": choose, "options": options, "count": count,
				"pool": reward.get("pool", ""), "copies": int(reward.get("copies", 2))}
			if reward.has("min_rarity"):
				state["offer"]["min_rarity"] = reward["min_rarity"]
			if target != "":
				state["offer"]["target"] = target
			if choose == "upgrade":
				state["offer"]["versions"] = _versions
			if choose in ["card", "loot"]:
				state["offer"]["unit_items"] = _roll_unit_items(options, "reward")
			if choose == "card":
				state["offer"]["gilded"] = Gilded.roll_offer(self, options, "reward")
			if choose == "champion":
				state["offer"]["items_per_card"] = int(reward.get("support_items", SUPPORT_ITEMS)) + (0 if rolled else perk("support_item_bonus"))
				state["offer"]["support_items"] = _roll_support_items(options, state["offer"]["items_per_card"])
			if typeof(reward.get("then")) == TYPE_DICTIONARY:
				state["offer"]["then"] = reward["then"].duplicate(true)
			if reward.has("doubled"):
				state["offer"]["doubled"] = reward["doubled"]
			_sync_rng()
			return
	if typeof(reward.get("then")) == TYPE_DICTIONARY:
		_grant(reward["then"])
		return
	# "remove": N free card removals (the removal screen; leaving it finishes the stop). Always the chain's last step.
	if int(reward.get("remove", 0)) > 0 and state["deck"].size() > MIN_DECK:
		state["status"] = "removal"
		state["offer"] = {"left": int(reward["remove"]), "removed": 0}
		_sync_rng()
		return
	_finish_node()

func _finish_node():
	# A trader's choice (a power or an item) comes back to the trader afterwards.
	state.erase("comeback_rarity")
	if typeof(state.get("stay")) == TYPE_DICTIONARY:
		var stay = state["stay"]
		state.erase("stay")
		state["status"] = stay["status"]
		state["offer"] = stay["offer"]
		_sync_rng()
		return
	state.erase("story_now")
	var id = state["node"]
	if id == MapHunter.ID:   # the Hunter is beaten: back where you stood, and on into the stop it caught you at
		var then = MapHunter.finish(state)
		state["node"] = ""
		state["offer"] = {}
		state["combat"] = {}
		state["status"] = "map"
		_sync_rng()
		if then != "":
			_open_stop(then)
		return
	if id == RoadRival.ID:   # the rival is beaten: back where you stood, the last boss is next
		state["node"] = ""
		state["offer"] = {}
		state["combat"] = {}
		state["status"] = "map"
		RoadRival.finish(self)
		_sync_rng()
		return
	if id == RiskIt.ID:   # the risk paid off: the reward opens again, and one more like it
		RiskIt.win(self)
		_sync_rng()
		return
	if not state["completed"].has(id):
		state["completed"].append(id)
	Bounties.after_stop(state, id)   # fresh tracks here: a clue (src/progression/bounties.gd)
	state["position"] = id
	state["offer"] = {}
	state["combat"] = {}
	if node(id)["next"].is_empty() and state.get("mode", "") == "endless":
		_next_floor()
	elif node(id)["next"].is_empty() and state.has("world") and not World.is_last_chapter(state["world"]):
		_chapter_done()
	elif node(id)["next"].is_empty():
		state["status"] = "won"
		state["xp"] += int(round(int(adventure().get("xp", {}).get("completion", 0)) * Heist.xp_share(state)))
		_log("Adventure complete!")
	else:
		state["status"] = "map"
		RoadRival.after_stop(self)   # the rival picks up what you left and looks for the next stop
		Stories.after_stop(self, node(id))   # a road moment may follow a normal battle win
	_sync_rng()

# Endless: the last boss of a floor leads to a new, harder floor instead of ending the run.
func _next_floor():
	state["floor"] = int(state.get("floor", 1)) + 1
	var opts = state.get("mode_opts", {}).duplicate(true)
	var f = int(state["floor"])
	opts["difficulty"] = min(5, int(opts.get("difficulty", 1)) + (f - 1) / 2)
	opts["enemy_nexus"] = int(opts.get("enemy_nexus", 0)) + 2 * (f - 1)
	opts["name"] = "%s - Floor %d" % [state.get("mode_opts", {}).get("name", "Endless Road"), f]
	opts["id"] = state["adventure"]
	opts["opening"] = false   # the opening (power, battle, support) is only for the first floor
	state["generated"] = MapGenerator.new(db).generate(rng.next_int(0x7fffffff), opts)
	cast_foes()
	PairRun.dress(self)
	Stories.place(self)
	Giants.place(self)
	state["xp"] += int(adventure().get("xp", {}).get("completion", 0))
	state["position"] = ""
	state["completed"] = []
	state["node"] = ""
	state["status"] = "map"
	_cast_chasers()
	heal_nexus(int(adventure().get("healer_amount", 8)))
	_log("Floor %d begins." % f)

# ---------- world adventures (src/adventure/world.gd) ----------
# A chapter's last stop banks the chapter reward and waits on the "chapter" screen; next_chapter() opens the next map.
func _chapter_done():
	var w = state["world"]
	var reward = World.chapter_reward(w, int(w["chapter"]))
	World.bank(w, reward)
	w["last_reward"] = reward
	state["xp"] += int(adventure().get("xp", {}).get("completion", 0))
	state["status"] = "chapter"
	_log("Chapter %d complete!" % (int(w["chapter"]) + 1))

func next_chapter():
	if state["status"] != "chapter" or not state.has("world"):
		return false
	var w = state["world"]
	var adv = World.chapter_adventure(db, w, int(w["chapter"]) + 1)
	if adv == null:
		return false
	w["chapter"] = int(w["chapter"]) + 1
	w.erase("last_reward")
	state["generated"] = adv
	cast_foes()
	PairRun.dress(self)
	Stories.place(self)
	state["floor"] = int(w["chapter"]) + 1
	Giants.place(self)
	state["position"] = ""
	state["completed"] = []
	state["node"] = ""
	state["offer"] = {}
	state["combat"] = {}
	state["status"] = "map"
	_cast_chasers()
	heal_nexus(int(w.get("heal", World.DEFAULT_HEAL)))
	_log("Chapter %d begins: %s" % [int(w["chapter"]) + 1, adv["name"]])
	_sync_rng()
	w["checkpoint"] = World.snapshot(state)
	return true

func checkpoints_left():
	return int(state.get("world", {}).get("checkpoints", 0)) if state.has("world") else 0

func can_restore_checkpoint():
	return state["status"] == "defeated" and checkpoints_left() > 0 and typeof(state["world"].get("checkpoint")) == TYPE_DICTIONARY

# Goes back to the start of the chapter the run fell in (the deck, Nexus and gold it had then). The bank and the
# log stay; the map's rolls are reseeded so the chapter does not replay the same way.
func restore_checkpoint():
	if not can_restore_checkpoint():
		return false
	var w = state["world"]
	var log = state["log"]
	var snap = w["checkpoint"].duplicate(true)
	if state.has("last_stand"):   # spent for the whole adventure, whichever chapter starts again
		snap["last_stand"] = state["last_stand"]
		snap["last_stand"]["told"] = true
	w["checkpoints"] = int(w["checkpoints"]) - 1
	w["restored"] = int(w.get("restored", 0)) + 1
	state = snap
	state["world"] = w
	state["log"] = log
	for id in state.get("deck", []):
		db.materialize(id)
	rng = Rng.new(abs(hash("%d:checkpoint:%d" % [int(state.get("seed", 0)), int(w["restored"])])) % 0x7fffffff + 1)
	_sync_rng()
	w["checkpoint"] = World.snapshot(state)
	_log("Back to the checkpoint: chapter %d (%d checkpoint%s left)" % [int(w["chapter"]) + 1, int(w["checkpoints"]), "" if int(w["checkpoints"]) == 1 else "s"])
	return true

# ---------- foes (src/adventure/foes.gd) ----------
func foes():
	return Foes.new(db)

# Rolls the run's normal and elite stops from the archetype foes, once, into the run's own copy of the map.
func cast_foes():
	var adv = adventure()
	var foes = Foes.new(db)
	var nodes = adv.get("nodes", [])
	if db.foes.is_empty() or not nodes.any(func(n): return foes.rollable(adv, n)):
		return
	var copy = nodes.duplicate(true)
	var seed_text = "%d|%d|%s" % [int(state.get("seed", 0)), int(state.get("floor", 1)), str(state.get("adventure", ""))]
	if foes.cast(adv, copy, seed_text) == 0:
		return
	keep_map(copy)

# Gives the run its own changed copy of the map's stops.
func keep_map(copy: Array):
	if state.has("generated"):
		var g = state["generated"].duplicate(false)
		g["nodes"] = copy
		state["generated"] = g
	else:
		state["map_nodes"] = copy

# Mid-boss pools (src/adventure/run_pacing.gd): a content adventure's mid-bosses may be swapped, from the run seed,
# for the mid-boss in the same place of a road of about the same difficulty. Once, at run start.
func _cast_boss_pool():
	if state.has("generated") or not db.adventures.has(str(state.get("adventure", ""))):
		return
	var adv = adventure()
	var copy = adv.get("nodes", []).duplicate(true)
	var seed_text = "%d|%s" % [int(state.get("seed", 0)), str(state.get("adventure", ""))]
	if RunPacing.cast(db, adv, copy, seed_text) > 0:
		state["map_nodes"] = copy

# ---------- combat ----------
# Builds the Combat.setup() config for the current battle node.
func encounter_config():
	# A battle that has started keeps its set-up (src/save/battle_freeze.gd, kept by main.start_run_battle).
	if typeof(state.get("combat", {}).get("config")) == TYPE_DICTIONARY:
		return state["combat"]["config"].duplicate(true)
	if LairRun.on(state):   # you are the boss (src/adventure/lair_run.gd)
		return LairRun.config(self)
	var n = current_node()
	# An event's optional fight (src/adventure/wayfarers.gd) brings its own enemy.
	var fight = state.get("fight", {})
	var foe = fight["enemy"] if typeof(fight) == TYPE_DICTIONARY and fight.has("enemy") else foes().playable(n["enemy"])
	var adv = adventure()
	# Adventure mutators (Nightmare and others): extra enemy powers, Nexus and card items; player curses.
	var mut = run_mutators()
	var enemy_powers = foe.get("powers", []).duplicate()
	for pw in adv.get("enemy_powers", []) + mut.get("enemy_powers", []) + season_powers("enemy_powers"):
		if not enemy_powers.has(pw):
			enemy_powers.append(pw)
	# The stop's enemy effect (authored or rolled) and the Nexus the enemy gains from the player's strength.
	var effect = node_effect(n)
	if effect != "" and not enemy_powers.has(effect):
		enemy_powers.append(effect)
	var is_event_fight = typeof(fight) == TYPE_DICTIONARY and fight.has("enemy")
	var night_effect = DayNight.effect(self, n) if not is_event_fight else ""
	for pw in prestige_enemy_powers(n, fight) + extra_enemy_effects(n, fight) + ([night_effect] if night_effect != "" else []):
		if not enemy_powers.has(pw):
			enemy_powers.append(pw)
	var phase = boss_phase(n, fight)
	if phase != "" and not enemy_powers.has(phase):
		enemy_powers.append(phase)
	var trial = str(state["trial"]["power"]) if trial_taken(n) and not (typeof(fight) == TYPE_DICTIONARY and fight.has("enemy")) else ""
	if trial != "" and not enemy_powers.has(trial):
		enemy_powers.append(trial)
	# The stop's portent (src/adventure/portents.gd): one rule both sides play under, given to each side.
	var portent = portent_for(n) if not (typeof(fight) == TYPE_DICTIONARY and fight.has("enemy")) else ""
	if portent != "" and not enemy_powers.has(portent):
		enemy_powers.append(portent)
	var mission = mission_for(n) if not (typeof(fight) == TYPE_DICTIONARY and fight.has("enemy")) else {}
	var nexus = enemy_base_nexus(n, foe)
	var grown = enemy_nexus_bonus(nexus)
	var ptier = prestige_tier()
	if ptier > 0:   # prestige adventures: the whole enemy Nexus (with its growth) times the tier's multiplier
		var total = int(round(float(nexus + grown) * float(Prestige.pick(prestige_enemy(), "nexus", ptier))))
		grown = total - nexus
	# Percent mutators (Ascent levels): the enemy's whole Nexus, then its unit/champion stats and effect numbers.
	var nexus_pct = int(mut.get("enemy_nexus_percent", 0)) + int(dark().get("nexus_boosted" if RunPressure.boosted(self) else "nexus", 0))   # a road the Dark holds
	var answer = heroics_answer()   # tougher enemies where you have an Ultimate and chains
	var walls = keep_answer()   # and the more of your stronghold stands
	var lit = stars_answer()   # and the more stars your champion has
	var two = PairRun.answer(self)   # and a second champion beside it (src/adventure/pair_run.gd)
	for k in answer:
		answer[k] = int(round((100.0 + answer[k]) * (100.0 + walls[k]) * (100.0 + lit[k]) * (100.0 + two[k]) / 1000000.0)) - 100
	if not (typeof(fight) == TYPE_DICTIONARY and fight.has("enemy")):   # softer ones on living ground for a new champion
		var ease = LivingGround.ease(self, n)
		var dark = DayNight.harder(self, n)   # and tougher ones at night (src/adventure/day_night.gd)
		var brief = ShortRoad.harder(self)   # and on a quick Nightmare
		var risk = RiskIt.harder(self, n)   # and when a reward is at stake (src/adventure/risk_it.gd)
		for k in answer:
			answer[k] = int(round((100.0 + answer[k]) * (100.0 - ease[k]) * (100.0 + dark[k]) * (100.0 + brief[k]) * (100.0 + risk[k]) / 100000000.0)) - 100
		answer["nexus"] = int(round((100.0 + answer["nexus"]) * (100.0 + Plans.harder(self, n)) / 100.0)) - 100   # a boss whose plans you can stop
		answer["nexus"] = int(round((100.0 + answer["nexus"]) * (100.0 + PersonalGoals.harder(self)) / 100.0)) - 100   # and with a gift for a goal
	if answer["nexus"] != 0:
		nexus_pct = int(round((1.0 + nexus_pct / 100.0) * (1.0 + answer["nexus"] / 100.0) * 100.0)) - 100
	if nexus_pct != 0:
		grown = max(1, int(round(float(nexus + grown) * (1.0 + nexus_pct / 100.0)))) - nexus
	if Heist.percent(state) > 0:   # a heist's alarm (src/adventure/heist.gd)
		grown = max(1, int(round(float(nexus + grown) * (1.0 + Heist.percent(state) / 100.0)))) - nexus
	if is_scouted(n) and not (typeof(fight) == TYPE_DICTIONARY and fight.has("enemy")):   # you know its weak spots (the camp)
		grown = max(1, int(round(float(nexus + grown) * (1.0 - SCOUT_PERCENT / 100.0)))) - nexus
	if not mission.is_empty():   # another way to win, so its Nexus is the long way round
		grown = int(round(float(nexus + grown) * (1.0 + float(mission.get("nexus_percent", 0)) / 100.0))) - nexus
	var enemy = {"nexus": nexus + grown, "powers": enemy_powers,
		"personality": foe.get("personality", "midrange"), "items": foe.get("items", []) + mut.get("enemy_items", [])}
	if foe.has("cards"):
		enemy["cards"] = foe["cards"].duplicate()
	else:
		enemy["deck"] = foe["deck"]
	# Boss loot: the boss guards its legendary treasure at the bottom of its deck (steal it, or win it after).
	var loot = boss_loot_card(n) if typeof(fight) != TYPE_DICTIONARY or not fight.has("enemy") else ""
	if loot != "":
		enemy["bottom"] = [loot]
	# Encounter starting state: mana gems, spell mana, a fixed hand and a starting board.
	if foe.has("ai_level") or mut.has("ai_level"):
		enemy["ai_level"] = foe.get("ai_level", mut.get("ai_level", "normal"))
	for key in ["gems", "spell_mana", "hand", "board", "ai_weights"]:
		if foe.has(key):
			enemy[key] = foe[key].duplicate() if typeof(foe[key]) == TYPE_ARRAY else foe[key]
	# Gentle openings (src/adventure/run_pacing.gd, enemy rules 7): early enemies on 1- and 2-star roads open with
	# fewer cards. Event fights, guided runs and enemies with a hand of their own keep the normal four.
	var is_fight = typeof(fight) == TYPE_DICTIONARY and fight.has("enemy")
	if enemy_tuning() >= RunPacing.OPENING_TUNING and not is_fight and not foe.has("hand") and not state.has("guided"):
		var open = RunPacing.opening_cards(adv, str(n.get("type", "")), int(state["stats"].get("wins", 0)))
		if open < RunPacing.NORMAL_HAND:
			enemy["open_cards"] = open
	if RunPacing.enemy_open_play(self, str(n.get("type", ""))) and not foe.has("hand"):
		enemy["open_play"] = true
	# Enemy stats, effects and starting gems that grow with the powers you hold (off unless the adventure sets it).
	var growth = enemy_power_growth()
	if growth > 0.0:
		enemy["power_mult"] = enemy_power_mult(growth)
		var extra_gems = enemy_extra_gems(growth)
		if extra_gems > 0 and not foe.has("gems"):
			enemy["gems"] = 1 + extra_gems
	if ptier > 0:
		var pe = prestige_enemy()
		var pm = enemy.get("power_mult", {"unit_stats": 1.0, "champion_stats": 1.0, "effects": 1.0})
		var st = float(Prestige.pick(pe, "stats", ptier))
		pm["unit_stats"] = float(pm["unit_stats"]) * st
		pm["champion_stats"] = float(pm["champion_stats"]) * st
		pm["effects"] = float(pm["effects"]) * float(Prestige.pick(pe, "effects", ptier))
		enemy["power_mult"] = pm
		var pg = int(Prestige.pick(pe, "gems", ptier))
		if pg > 0:
			enemy["gems"] = min(10, int(enemy.get("gems", 1)) + pg)
	var power_pct = int(mut.get("enemy_power_percent", 0))
	if answer["power"] != 0:
		power_pct = int(round((1.0 + power_pct / 100.0) * (1.0 + answer["power"] / 100.0) * 100.0)) - 100
	if power_pct != 0:
		var pm2 = enemy.get("power_mult", {"unit_stats": 1.0, "champion_stats": 1.0, "effects": 1.0})
		for k in ["unit_stats", "champion_stats", "effects"]:
			pm2[k] = float(pm2.get(k, 1.0)) * (1.0 + power_pct / 100.0)
		enemy["power_mult"] = pm2
	if n.has("echo") and not is_fight:   # a finished deck needs less of the road's strength (src/adventure/echoes.gd)
		enemy["power_mult"] = Echoes.eased(self, enemy.get("power_mult", {}))
	# Enemy pressure (src/adventure/run_pressure.gd, enemy rules 8): smarter elites/bosses, growth past the threat top.
	RunPressure.apply(self, enemy, "encounter" if is_fight else ("rival" if n.get("rival", false) else str(n.get("type", "encounter"))))
	Heist.dress_enemy(self, enemy)   # and what its stages bring: a guard, a gem
	if n.get("hunter", false) and not bool(state["hunter"].get("early", false)):   # it caught you: it strikes first
		enemy["gems"] = min(10, int(enemy.get("gems", 1)) + MapHunter.CAUGHT_GEMS)
	var player_powers = state["powers"] + state.get("relics", [])
	# Relic sets (src/content/relic_sets.gd): matching relics turn on their set bonuses.
	for pw in RelicSets.bonus_powers(db, state.get("relics", [])):
		if not player_powers.has(pw):
			player_powers.append(pw)
	for pw in mut.get("player_powers", []) + pet_powers() + season_powers() + ([portent] if portent != "" else []):
		if not player_powers.has(pw):
			player_powers.append(pw)
	# Deck Bonds (src/content/deck_bonds.gd): only in a battle that froze them on (main.start_run_battle, setting
	# "deck_bonds"), so battles saved before them and sims that never set it replay as they were.
	if bool(state.get("combat", {}).get("bonds", false)):
		for pw in DeckBonds.bonus_powers(db, state["deck"]):
			if not player_powers.has(pw):
				player_powers.append(pw)
	# Power Fantasy: the level frozen into this battle when it started (main.start_run_battle), else the run's.
	var level = state.get("combat", {}).get("power_fantasy", state.get("power_fantasy", ""))
	# Enemy strength: frozen per battle the same way (main.start_run_battle); 1.0 = as printed.
	var strength = float(state.get("combat", {}).get("enemy_strength", state.get("enemy_strength", 1.0)))
	# Power dials (src/engine/power_dials.gd): frozen per battle the same way; a battle without them (saved before
	# the dials, or the classic settings) keeps its Power Fantasy level.
	# Only a battle not started yet (no frozen Power Fantasy level) may take the run's current dials.
	var dials = state.get("combat", {}).get("power_dials", {} if state.get("combat", {}).has("power_fantasy") else state.get("power_dials", {}))
	# Rules version: frozen per battle the same way (main.start_run_battle); missing = 1 for a battle saved part-way
	# before versioning, the current rules for one not started yet (sims drive runs without main).
	var cmb = state.get("combat", {})
	var rules_now = int(cmb.get("rules", 1 if not cmb.get("history", []).is_empty() else CombatRules.RULES))
	var player_extra = {}
	# Ultimates and chains (src/engine/heroics.gd): only in a battle that froze them on (main.start_run_battle, setting
	# "heroics"). You have both; the enemy chains its cards where you can, and bosses have an Ultimate of their own.
	if bool(cmb.get("heroics", false)):
		player_extra = {"ultimate": my_ultimate()}
		if bool(cmb.get("team", false)):   # a second champion can combine with it (src/engine/team_ult.gd)
			var team = my_team()
			if not team.is_empty():
				player_extra["team"] = team
		var chained = Spotlight.chains(self, n, is_fight)   # (one extra per battle, src/adventure/spotlight.gd)
		if chained:
			player_extra["chains"] = Heroics.chains()
			enemy["chains"] = Heroics.chains()
		if n.get("rival", false):   # a champion like you: their own Ultimate, but no boss guard
			enemy["ultimate"] = Heroics.ultimate_for(db.champions.get(str(state["rival"]["champion"]), {}))
		if n.has("echo") and not is_fight:   # so has an Echo of your winning deck (src/adventure/echoes.gd)
			enemy["ultimate"] = Heroics.ultimate_for(db.champions.get(str(n["echo"]["champion"]), {}))
		if str(n.get("type", "")) == "boss" and not is_fight:
			enemy["ultimate"] = Heroics.ultimate_of_enemy(db, enemy, str(n.get("name", "")), str(adv.get("region", "")))
			enemy["guard"] = BossGuard.config(Heroics.data().get("guard", {}), not is_midboss(n), chained)   # break the boss
	if Plans.on(self) and not is_fight:   # a boss announces its big moves (src/adventure/plans.gd)
		var plans = Plans.config(self, n, foe)
		if not plans.is_empty():
			enemy["plans"] = plans
	if bool(cmb.get("last_stand", false)):   # one final round instead of losing (src/engine/last_stand.gd)
		player_extra["last_stand"] = Heroics.data().get("last_stand", {}).duplicate()
	if Tides.on(self) and Tides.fits(self, n, is_fight):   # a comeback goal when you are badly behind (src/engine/turn_tide.gd)
		player_extra["tide"] = Tides.config()
	var giant = Giants.of_enemy(foe)
	if not giant.is_empty():
		enemy["giant"] = Giants.config(giant)
	var out = {"rules": rules_now, "enemy_strength": strength, "power_dials": dials if typeof(dials) == TYPE_DICTIONARY else {}, "name": fight.get("name", n.get("name", "Battle")) if typeof(fight) == TYPE_DICTIONARY else n.get("name", "Battle"), "description": n.get("description", ""), "power_fantasy": level,
		"node_effect": effect, "trial": trial, "portent": portent, "enemy_nexus_bonus": grown, "enemy_power_growth": growth,
		"player": {"cards": state["deck"].duplicate(), "nexus": state["nexus"], "lead": lead_cards(),
			"max_nexus": state["max_nexus"], "powers": player_powers, "treasure": str(state.get("treasure", "")),
			"heart_shield": GirlfriendMode.HEART_SHIELDS if cmb.get("girlfriend", false) else 0,
			"spare_deck": SPARE_DECK if rules_now >= CombatRules.SPARE_RULES else 0,   # rules 7 and 8: once a battle
			"top_up": TOP_UP if rules_now >= CombatRules.TOP_UP_RULES else 0,   # since rules 9: every time
			"open_play": RunPacing.playable_open(self),
			"persist": state.get("persist", {"counters": {}, "uses": {}}).duplicate(true)},
		"enemy": enemy}
	if PairRun.on(state):   # one of the two is always in the opening hand
		out["player"]["open_champion"] = PairRun.champions(state).map(func(c): return str(db.champions[c]["card"]))
	out["player"].merge(player_extra)
	var ground = battlefield_for(n) if not is_fight else ""   # lanes that burn, freeze or flood (src/engine/battlefield.gd)
	if ground != "":
		out["battlefield"] = Battlefield.config(ground)
	if not is_fight and DayNight.is_night(self, n):   # shown by the battle (its effect's id)
		out["night"] = night_effect if night_effect != "" else "night"
	if not mission.is_empty():
		out["mission"] = mission
	var beast = monster_for(n) if not is_fight else ""   # a wild monster attacks both sides (src/engine/monster.gd)
	if beast != "":
		out["monster"] = Monsters.config(beast)
	Gilded.golden_config(self, n, out, fight)   # a golden foe flees after Round 3 (src/adventure/gilded.gd)
	if not is_fight:
		Bounties.arm(self, n, out)   # a bounty hunt: your tool, and the hide it takes away
		RiskIt.dress(n, out)   # a reward at stake: more mana for both sides
	if PersonalGoals.running(state):   # what the champion's goal counts (src/engine/goal_watch.gd)
		out["player"]["goal"] = PersonalGoals.watch(db, str(state.get("champion_id", "")))
	out["player"]["purse"] = max(0, int(state["gold"]))   # what Bribes are paid from (src/engine/small_lands.gd)
	return out

# ---------- enemy effects on battle stops ----------
# Every battle stop gives its enemy one extra power, its "effect", shown on the map before you choose the stop.
# A stop can name one (enemy "effect": a power id, or "none" for no effect); otherwise one is rolled from the
# effect pool: the adventure's "node_effect_pool", else every power with a "node_effect" block whose "nodes" list
# has the stop's type. The roll comes from the run seed, the floor and the stop id, so it never changes during a
# run and needs nothing saved. An adventure with "node_effects": false rolls none (named effects still apply).
const NO_EFFECT = "none"

# The pool is worked out once per stop type and kept (_effect_pools): the map asks for every stop on every redraw,
# and walking all powers took ~2 ms a stop (game feel 2026-12-18: a fifth of the time to open the map).
var _effect_pools = {}

func node_effect_pool(node_type):
	var ids = adventure().get("node_effect_pool", [])
	var key = "%s|%d|%s|%d|%d|%d" % [node_type, enemy_tuning(), adventure().get("nightmare", false), ids.hash(), db.powers.size(), db.get_instance_id()]
	if not _effect_pools.has(key):
		_effect_pools[key] = _node_effect_pool(node_type, ids)
	return _effect_pools[key].duplicate()

func _node_effect_pool(node_type, ids):
	var out = []
	if not ids.is_empty():
		out = ids.filter(func(id): return db.powers.has(id))
	else:
		# "only": "nightmare" effects are rolled only in Nightmare adventures (from ENEMY_TUNING 2 on), and there
		# they are the only ones rolled when any fits the stop.
		# "since": n effects join the pools from ENEMY_TUNING n on (a battle saved before keeps its old roll).
		var tuning = enemy_tuning()
		var nightmare = adventure().get("nightmare", false) and tuning >= 2
		var special = []
		for id in db.powers:
			var ne = db.powers[id].get("node_effect")
			if typeof(ne) == TYPE_DICTIONARY and ne.get("nodes", COMBAT_TYPES).has(node_type) and int(ne.get("since", 1)) <= tuning:
				var only = str(ne.get("only", ""))
				if only == "":
					out.append(id)
				elif only == "nightmare" and nightmare:
					special.append(id)
		if not special.is_empty():
			out = special
	out.sort()
	return out

# Every enemy power a battle stop's enemy will have, as encounter_config() builds them (the foe's own, the
# adventure's and its mutators', then the stop's enemy effect), for the map's stop preview: [[id, "power"|"effect"]].
func stop_enemy_powers(n) -> Array:
	var out = []
	if n == null or not COMBAT_TYPES.has(n.get("type", "")):
		return out
	var foe = foes().playable(n.get("enemy", {}))
	var mut = run_mutators()
	var stolen = n.get("grudge", {}).get("stolen", []) if typeof(n.get("grudge")) == TYPE_DICTIONARY else []
	for pw in foe.get("powers", []) + adventure().get("enemy_powers", []) + mut.get("enemy_powers", []) + season_powers("enemy_powers"):
		if db.ability_source(pw) != null and not out.any(func(e): return e[0] == pw):
			var kind = "stolen" if stolen.has(pw) else ("part" if db.powers.get(pw, {}).has("giant_part") else "power")
			if db.powers.get(pw, {}).get("bounty", {}).get("part", "") == "hide":
				kind = "hide"   # a monster's hide: the right hunting tool takes it away
				if bool(state.get("bounty_hunt", {}).get("proven", false)):
					continue
			out.append([str(pw), kind])   # "stolen": a grudge foe took it from you; "part": gone once that part of the giant breaks
	var effect = node_effect(n)
	for pw in ([effect] if effect != "" else []) + extra_enemy_effects(n):
		if not out.any(func(e): return e[0] == pw):
			out.append([pw, "effect"])
	var night_effect = DayNight.effect(self, n)
	if night_effect != "" and not out.any(func(e): return e[0] == night_effect):
		out.append([night_effect, "night"])
	var phase = boss_phase(n)
	if phase != "" and not out.any(func(e): return e[0] == phase):
		out.append([phase, "phase"])
	if trial_taken(n):
		var tp = str(state["trial"]["power"])
		if not out.any(func(e): return e[0] == tp):
			out.append([tp, "trial"])
	var portent = portent_for(n)
	if portent != "" and not out.any(func(e): return e[0] == portent):
		out.append([portent, "portent"])
	return out

# The portent of a battle stop: a rule both sides play under (src/adventure/portents.gd); "" when none.
func portent_for(n) -> String:
	return Portents.for_stop(self, n)

# The living battlefield of a battle stop (src/engine/battlefield.gd "id"); "" when its ground is plain.
func battlefield_for(n) -> String:
	return LivingGround.for_stop(self, n)

# The mission of a battle stop as its battle config (src/adventure/missions.gd); {} when it has none.
func mission_for(n) -> Dictionary:
	return Missions.for_stop(self, n)

# The wild monster that joins a battle stop (src/adventure/monsters.gd "id"); "" when none does.
func monster_for(n) -> String:
	return Monsters.for_stop(self, n)

# ---------- boss phases ----------
# Every final boss (the boss that ends a map: fixed, generated, secret or an endless floor's) turns into a second
# phase the first time its Nexus falls to half (2026-12-10, Thomas): it gets a "phase" power ("phase": 2, written by
# tools/boss_phases.py) that sleeps until then (Combat._fire_powers) and changes the boss's rules for the rest of the
# battle. Which one: the stop's enemy "phase" (a power id, or "none"), else the phase power whose "phase_bosses" names
# the stop, else one from the "phase_pool" powers picked by the boss's name (the same boss always gets the same one).
# Enemy rules 6 (ENEMY_TUNING): a battle saved part-way before it keeps its old powers.
const PHASE_TUNING = 6
var _phase_index = null

func is_final_boss(n) -> bool:
	return n != null and n.get("type", "") == "boss" and n.get("next", []).is_empty() and not state.has("guided")

func boss_phase(n, fight = {}) -> String:
	if not is_final_boss(n) or enemy_tuning() < PHASE_TUNING:
		return ""
	if typeof(fight) == TYPE_DICTIONARY and fight.has("enemy"):
		return ""
	var named = str(n.get("enemy", {}).get("phase", ""))
	if named == NO_EFFECT:
		return ""
	if named != "":
		return named if db.ability_source(named) != null else ""
	var idx = phase_index()
	var name = str(n.get("name", ""))
	for key in [name, name.split(",")[0].strip_edges()]:
		if idx["bosses"].has(key):
			return idx["bosses"][key]
	var pool = idx["pool"]
	if pool.is_empty() or name == "":
		return ""
	return pool[abs(hash("phase|" + name)) % pool.size()]

# {"bosses": {stop name: power id}, "pool": [power ids]} over the loaded phase powers.
func phase_index() -> Dictionary:
	if _phase_index == null:
		_phase_index = {"bosses": {}, "pool": []}
		var ids = db.powers.keys()
		ids.sort()
		for id in ids:
			var p = db.powers[id]
			if int(p.get("phase", 1)) < 2 or str(id).contains("^"):
				continue
			for b in p.get("phase_bosses", []):
				if not _phase_index["bosses"].has(str(b)):
					_phase_index["bosses"][str(b)] = id
			if p.get("phase_pool", false):
				_phase_index["pool"].append(id)
	return _phase_index

func node_effect(n) -> String:
	if n == null or not COMBAT_TYPES.has(n.get("type", "")):
		return ""
	var named = str(n.get("enemy", {}).get("effect", ""))
	if named == NO_EFFECT:
		return ""
	if named != "":
		return named if db.ability_source(named) != null else ""
	if not adventure().get("node_effects", true):
		return ""
	var pool = node_effect_pool(n["type"])
	if pool.is_empty():
		return ""
	var roll = Rng.new(hash("%d|%d|%s|%s" % [int(state.get("seed", 0)), int(state.get("floor", 1)), str(state.get("adventure", "")), n["id"]]) & 0x7fffffff | 1)
	roll.next_int(7)
	var total = 0
	for id in pool:
		total += _effect_weight(id)
	var pick = roll.next_int(max(1, total))
	for id in pool:
		pick -= _effect_weight(id)
		if pick < 0:
			return id
	return pool[0]

func _effect_weight(id):
	return max(0, int(db.powers[id].get("node_effect", {}).get("weight", 1)))

# ---------- battle trials ----------
# Battle trials (2026-12-08, Thomas picked them from the "what similar card games do well" research): some battle
# stops offer an optional trial, one more enemy effect from the stop's effect pool that you can take on for extra gold
# when you win. The offer is rolled from the run seed, the floor and the stop id (it never changes and needs nothing
# saved); taking it is state["trial"] = {"node", "power", "gold"}, kept until that battle is won (a revive retries
# it with the trial) and dropped when you enter another stop. Never in guided runs, event fights or adventures with
# "trials": false.
const TRIAL_GOLD = {"encounter": 30, "elite": 50}
const TRIAL_CHANCE = 40   # percent of encounter and elite stops that offer one

func trial_for(n) -> String:
	if n == null or not TRIAL_GOLD.has(str(n.get("type", ""))) or state.has("guided") or not adventure().get("trials", true):
		return ""
	if not IntroFeatures.open_in(state, "trials"):   # a new player meets trials after a few wins (src/progression/intro_features.gd)
		return ""
	if n.get("enemy", {}).has("trial"):   # a stop can name its own trial power, or "none"
		var named = str(n["enemy"]["trial"])
		return named if named != NO_EFFECT and db.ability_source(named) != null else ""
	var roll = Rng.new(hash("trial|%d|%d|%s|%s" % [int(state.get("seed", 0)), int(state.get("floor", 1)), str(state.get("adventure", "")), str(n.get("id", ""))]) & 0x7fffffff | 1)
	roll.next_int(7)
	if roll.next_int(100) >= TRIAL_CHANCE:
		return ""
	var pool = node_effect_pool(str(n["type"])).duplicate()
	pool.erase(node_effect(n))
	pool = pool.filter(func(id): return db.ability_source(id) != null)
	if pool.is_empty():
		return ""
	return str(pool[roll.next_int(pool.size())])

func trial_gold(n) -> int:
	return int(TRIAL_GOLD.get(str(n.get("type", "")), 0)) if n != null else 0

# Take the trial of an open stop on the map (true when there is one to take).
func take_trial(node_id) -> bool:
	var n = node(node_id)
	var pid = trial_for(n)
	if pid == "" or state.get("status", "") != "map" or not available_nodes().has(node_id):
		return false
	state["trial"] = {"node": str(node_id), "power": pid, "gold": trial_gold(n)}
	return true

func drop_trial():
	state.erase("trial")

func trial_taken(n) -> bool:
	var t = state.get("trial", {})
	return n != null and typeof(t) == TYPE_DICTIONARY and str(t.get("node", "")) == str(n.get("id", "")) and db.ability_source(str(t.get("power", ""))) != null

# Who leads the run, as an entry of db.champions (a run without one is led by its deck's first champion card).
func champion_entry() -> Dictionary:
	if db.champions.has(state.get("champion_id", "")):
		return db.champions[state["champion_id"]]
	return Heroics.champion_of(db, Heroics.lead_card(db, {"cards": state["deck"]}), str(state.get("deck_id", "-")))

# The run's Ultimate with every upgrade it has gathered.
func my_ultimate() -> Dictionary:
	return Heroics.grown(Heroics.ultimate_for(champion_entry()), state.get("ult_ups", []))

# The Team Ultimates the run's deck can make: {} until a second champion has joined it.
func my_team() -> Dictionary:
	return TeamUlt.config(db, champion_entry(), state["deck"], state.get("ult_ups", []), str(state["second_champion"]) if PairRun.on(state) else "")

# A boss stop with more stops after it is a mid-boss (the last boss ends the adventure).
func is_midboss(n):
	return n != null and n.get("type", "") == "boss" and not n.get("next", []).is_empty()

# ---------- enemy Nexus and strength grow with the player's strength ----------
# The stronger your run (powers held, star powers included, support champions, card items), the more Nexus health
# enemies get, so battles stay real fights while your deck feels powerful. Percent of the enemy's Nexus, per thing
# you hold, capped at "max". An adventure can change any of these with "enemy_scaling" ({"max": 0} turns it off).
# Enemy rules version 2 (2026-12-06, Thomas: "health increased in all areas so fights last 2 to 5 minutes", "too
# easy to go through a Nightmare with any champion"): higher Nexus per stop type (NEXUS_MULT), more growth per thing
# held, and enemy strength from powers held (THREAT) in every adventure, a harder one (NIGHTMARE_THREAT) in
# Nightmares. Battles that started before it (saved mid-battle) keep version 1: state combat "enemy_tuning".
# Version 7 (2026-12-11, run pacing): gentle enemy openings on 1- and 2-star roads (RunPacing.OPENINGS).
# Version 8 (2026-12-12, engagement): enemy pressure (src/adventure/run_pressure.gd: AI floors for elites/bosses,
# threat growth past its top). Version 9: your opening hand always has a round-1 play (RunPacing.playable_open).
# Version 10: so does the enemy's (RunPacing.enemy_open_play). Version 11: battle trials bite (RunPressure.TRIAL).
# Version 12: enemy Nexus grows with wins, not with the supports and items you take (RunPressure.held_percent).
# Version 13: Nightmare enemies hit harder after the ramp (RunPressure.NIGHTMARE_LEAD_BIAS).
# Version 14: longer max-star fights past the threat top (RunPressure.LONGER_NEXUS).
# Version 15: shorter boss and elite fights on a new player's first road (RunPressure.FIRST_ROAD_NEXUS).
# Version 16: your-champion-first draws (lead_cards) only for boosted player power, not Balanced.
# Version 17: star powers no longer count as enemy threat on Balanced (RunPressure.balanced_star_discount).
# Version 18: the enemies answer the stronger star powers of 24 Dec 2026 (STARS_ANSWER).
const ENEMY_TUNING = 18
const BALANCED_LEAD_OFF = 16
const ENEMY_SCALING_V1 = {"per_power": 4, "per_support": 6, "per_item": 2, "max": 60}
const ENEMY_SCALING_V2 = {"per_power": 8, "per_support": 6, "per_item": 2, "max": 150}
# Version 3 (Phase 3 balance pass, 2026-12-06, docs/balance/balance_pass_2026-12-06.md): outside the Nightmares the
# enemy Nexus grows faster with your strength (max-star fights ended by round 3 in 35-60% of battles), and the
# Nightmares keep version 2's growth.
const ENEMY_SCALING = {"per_power": 18, "per_support": 6, "per_item": 2, "max": 200}
const NIGHTMARE_SCALING = {"per_power": 8, "per_support": 6, "per_item": 2, "max": 150}
# Enemy Nexus by stop type: the stop's authored Nexus times this. An adventure can override any of them with
# enemy_scaling {"nexus": {"boss": 2.0}}.
const NEXUS_MULT = {"encounter": 1.5, "elite": 1.6, "boss": 1.7}
# "stats_from_powers": with x = clamp((powers held - start) / per, 0, max), enemy unit and champion stats are
# multiplied by 1 + stats * x, enemy effect numbers by 1 + effects * x, and the enemy starts with round(gems *
# min(x, 1)) extra mana gems unless the foe sets its own. It multiplies the Power Fantasy enemy numbers (Combat setup
# side "power_mult"), so Story stays easier than Normal. An adventure can override any field with enemy_scaling
# {"threat": {...}} (version 2 on) or {"stats_from_powers": {...}} (version 1 battles only).
# Version 1 (Nightmares only; star powers thread, 2026-12-04: start 3.5 kept max-star Nightmare runs near 14 of 20).
const STATS_FROM_POWERS = {"start": 3.5, "per": 4.0, "max": 1.1, "stats": 0.9, "effects": 0.45, "gems": 2}
# Version 2: every adventure, and a harder curve for Nightmares (tuned with tools/simulate_adventure.gd rounds).
const THREAT = {"start": 3.0, "per": 5.0, "max": 1.0, "stats": 0.6, "effects": 0.4, "gems": 2}
const NIGHTMARE_THREAT_V2 = {"start": 1.0, "per": 3.0, "max": 1.5, "stats": 1.0, "effects": 0.6, "gems": 3}
# Version 3: star powers and level powers count as powers held, so a max-star champion (9 powers at the start) met
# version 2's top Nightmare threat (enemy stats x2.5, 4 gems) from the first stop and won only 10-25% of max-star
# Nightmare runs in the sims (target about 14 of 20). Now the top is enemy stats x1.7, effects x1.5, 2 extra gems:
# Nightmare Ashen Road about 72% (tools/balance_sweep.py). Still grows faster than THREAT.
const NIGHTMARE_THREAT = {"start": 2.0, "per": 5.0, "max": 1.2, "stats": 0.58, "effects": 0.42, "gems": 2}
# Version 4 (feel pass, 2026-12-08, docs/balance/feel_pass_2026-12-08.md): no new constants. After the star rewrite,
# Everywhere buffs and champion buffs, max-star champions won the Nightmare Crown of Ash 79% and Nightmare Ashen Road
# 76% of runs (Gauntlet 50%, Hollowfen 62%), so those two adventures raise their enemies from version 4 on through
# "enemy_scaling_from" {"4": ...} in their content (Crown 62%, Ashen 68%), outside prestige runs ("prestige": false:
# with it Bronze and Silver own-tier Crown fell from about 65% to 47%). Keep enemy effect numbers ("effects")
# under the next rounding step: at 1.75x a printed 2 becomes 4 and Crown fell from 72% to 33% in one step.
# Version 5 (10 Dec 2026, docs/balance/nightmare_opening_2026-12-10.md): in a Nightmare the Nexus growth from your
# strength comes in over your first wins. The first battle is fought with the bare 20-card starting deck, but a
# max-star champion's star and level powers already grew that enemy's Nexus by 120-150%, so slower decks ran out of
# cards there (Nightmare Ashen Road: 157 of 188 deck-out losses at its first stop). The growth is capped at
# "ramp_start" percent before your first win and "ramp_per_win" more per win after it, until the normal "max".
# Enemy stats, effects, gems and powers stay as they were (the Nightmare threat is all there from the first stop).
# An adventure can change both numbers (enemy_scaling or enemy_scaling_from); prestige runs keep their old tuning.
# Version 6 (10 Dec 2026): final bosses get their second-phase power (boss_phase, PHASE_TUNING).
# Spare deck (Combat rules 7, 2026-12-10, Thomas: smooth first fights): in every adventure battle, the first time your
# deck runs dry, this many cards of the deck you started the battle with are shuffled back in once. A 20-card starting
# deck with a 6-8 cost unit in it ran out in long or draw-heavy first fights and lost them at full health.
const SPARE_DECK = 10
# Topped-up deck (Combat rules 9, 2026-12-27, Thomas: boss fights outlast the deck of champions with no way to fill it):
# now it happens every time your deck runs dry, so you never lose by running out of cards. Enemies get nothing: theirs
# still run out. Ten and not the whole deck, because cards that count a thin deck (Deep, Sigrun) must keep working.
const TOP_UP = 10
const NIGHTMARE_RAMP = {"ramp_start": 50, "ramp_per_win": 50}

# What the enemies get for your Ultimate and chains (Thomas, 2026-12-22: raise the enemies, never lower the player):
# their Nexus and their stats and effect numbers, in percent, in battles that have them on. Normal adventures and
# Nightmares apart, and Balanced apart from boosted player power (Power Fantasy and up, RunPressure.boosted): there the
# enemies already grow with RunPressure, and their own chains and boss Ultimates hit with that growth. Tuned with
# tools/balance_recheck.py (docs/balance/after_overhaul_2026-12-22.md). "nightmare_top" is Nightmares of difficulty 9
# and 10, which Balanced plays with stronger enemies to begin with; without it they use "nightmare". "easy" is roads of
# 1 and 2 stars, in the same way ("normal" without it). A static var so the sims can try numbers.
static var HEROICS_ANSWER = {
	"boosted": {"normal": {"nexus": 35, "power": 0}, "nightmare": {"nexus": 35, "power": 0}},
	"balanced": {"easy": {"nexus": 20, "power": 48}, "normal": {"nexus": 20, "power": 24}, "nightmare": {"nexus": 20, "power": 45}, "nightmare_top": {"nexus": 20, "power": 18}}}

# The answer grows with the powers that count (RunPressure.counted_powers): a champion with all its stars has nearly
# all of it from the first battle, a brand-new one (no powers yet) meets the same enemies as before and the tougher
# ones only later in the run.
const HEROICS_FULL_AT = 6.0

# The row of the answer tables this road reads (a table without the narrow rows uses "nightmare" or "normal").
func answer_row() -> String:
	var stars = int(adventure().get("difficulty", 1))
	if adventure().get("nightmare", false):
		return "nightmare_top" if stars >= 9 else "nightmare"
	return "easy" if stars <= 2 else "normal"

func heroics_answer() -> Dictionary:
	var out = {"nexus": 0, "power": 0}
	var row = "nightmare" if adventure().get("nightmare", false) else "normal"
	var own = answer_row()
	var power = "boosted" if RunPressure.boosted(self) else "balanced"
	var share = clampf(RunPressure.counted_powers(self) / HEROICS_FULL_AT, 0.0, 1.0)
	if bool(state.get("combat", {}).get("heroics", false)):
		for k in out:
			out[k] = int(round(HEROICS_ANSWER[power].get(own, HEROICS_ANSWER[power][row])[k] * share))
	return out

# What the enemies get for your stronghold (src/progression/stronghold.gd): percent with every room at its top level,
# less for what is still a ruin. Its perks (a revive, better offers, a rare item from the start) won a max-star champion
# up to 11 more runs in 100 (docs/balance/final_recheck_2026-12-23.md). state["keep"] is what stood when the run set out.
static var KEEP_ANSWER = {"boosted": {"nexus": 60, "power": 0}, "balanced": {"nexus": 70, "power": 0}}

func keep_answer() -> Dictionary:
	var row = KEEP_ANSWER["boosted" if RunPressure.boosted(self) else "balanced"]
	var share = clampf(float(state.get("keep", 0.0)), 0.0, 1.0)
	return {"nexus": int(round(row["nexus"] * share)), "power": int(round(row["power"] * share))}

# What the enemies get for the stronger star powers and bonus stars (Thomas, 24 Dec 2026: every star buffed; the
# enemies grow, never the player shrinks): percent with all six stars lit, less with fewer, so a champion without stars
# meets the same enemies as before. Rows as in HEROICS_ANSWER. Tuned with tools/balance_recheck.py
# (docs/balance/dynamic_stars_2026-12-24.md). Lowered on 25 Dec 2026, when tapping in fights went away: with these a
# champion wins as many runs as it did with middling taps (docs/balance/no_taps_2026-12-25.md).
const STARS_TUNING = 18
static var STARS_ANSWER = {
	"boosted": {"normal": {"nexus": 40, "power": 0}, "nightmare": {"nexus": 25, "power": 0}},
	"balanced": {"normal": {"nexus": 35, "power": 0}, "nightmare": {"nexus": 25, "power": 0}, "nightmare_top": {"nexus": 40, "power": 0}}}

# On top of that for a run with one of a champion's two spare star sets (state["star_set"]), whose decks and cards are
# built around their stars: percent more enemy Power and Health with all six lit. More Nexus changed nothing here
# (docs/balance/star_sets_2026-12-24.md). Balanced's was 16 before the spare sets were raised above 8.
static var SPARE_SET_ANSWER = {"boosted": {"normal": 0, "nightmare": 6}, "balanced": {"normal": 0, "nightmare": 44}}

# And on top of it for a run with the champion's own six stars, since every champion was raised, first above a rating of 7
# and then with all three star sets above 8 (Thomas, 27 Dec 2026, docs/balance/above_eight_2026-12-28.md): percent more
# enemy Power and Health with all six lit. Only on Balanced, whose roads had become too easy; Power Fantasy, on which the
# ratings are measured, has none. Never answered with more Nexus: Thomas finds the bosses' health too much already.
static var OWN_SET_ANSWER = {"boosted": {"normal": 0, "nightmare": 0}, "balanced": {"normal": 24, "nightmare": 48}}

func stars_answer() -> Dictionary:
	var out = {"nexus": 0, "power": 0}
	if enemy_tuning() < STARS_TUNING:
		return out
	var lit = 0
	for id in state.get("powers", []):
		if db.power_kind(id) == "star":
			lit += 1
	var setting = "boosted" if RunPressure.boosted(self) else "balanced"
	var plain = "nightmare" if adventure().get("nightmare", false) else "normal"
	var rows = STARS_ANSWER[setting]
	var row = rows.get(answer_row(), rows[plain])
	var share = clampf(lit / 6.0, 0.0, 1.0)
	for k in out:
		out[k] = int(round(row[k] * share))
	if not state.get("star_set", {}).is_empty() or not state.get("star_set2", {}).is_empty():
		out["power"] += int(round(SPARE_SET_ANSWER[setting][plain] * share))
	else:
		out["power"] += int(round(OWN_SET_ANSWER[setting][plain] * share))
	return out

func enemy_scaling():
	var tuning = enemy_tuning()
	var v2 = tuning >= 2
	var adv = adventure()
	var nightmare = adv.get("nightmare", false)
	var out = (ENEMY_SCALING_V1 if not v2 else ENEMY_SCALING_V2 if tuning < 3 else NIGHTMARE_SCALING if nightmare else ENEMY_SCALING).duplicate()
	out["nexus"] = NEXUS_MULT.duplicate() if v2 else {}
	if v2:
		out["stats_from_powers"] = ((NIGHTMARE_THREAT if tuning >= 3 else NIGHTMARE_THREAT_V2) if nightmare else THREAT).duplicate()
	elif nightmare:
		out["stats_from_powers"] = STATS_FROM_POWERS.duplicate()
	if nightmare and tuning >= 5 and prestige_tier() <= 0:
		out.merge(NIGHTMARE_RAMP)
	_merge_scaling(out, adv.get("enemy_scaling", {}), v2)
	# "enemy_scaling_from": {"<tuning>": {...}} changes that apply only from that enemy rules version on, so a battle
	# saved before the change replays with the numbers it started with (feel pass, ENEMY_TUNING 4).
	var later = adv.get("enemy_scaling_from", {})
	if typeof(later) == TYPE_DICTIONARY:
		var versions = later.keys()
		versions.sort_custom(func(a, b): return int(a) < int(b))
		for k in versions:
			# "prestige": false keeps a block out of prestige runs, whose own enemy table (PRESTIGE_ENEMY) was tuned
			# on the numbers before it.
			if tuning >= int(k) and typeof(later[k]) == TYPE_DICTIONARY and (later[k].get("prestige", true) or prestige_tier() <= 0):
				_merge_scaling(out, later[k], v2)
	return out

static func _merge_scaling(out, own, v2):
	if typeof(own) == TYPE_DICTIONARY:
		for k in own:
			if k == "nexus":
				if typeof(own[k]) == TYPE_DICTIONARY:
					for t in own[k]:
						out["nexus"][t] = float(own[k][t])
			elif out.has(k) and not k in ["stats_from_powers", "threat"]:
				out[k] = own[k]
		# Version 1 battles read the adventure's "stats_from_powers"; version 2 reads its "threat" (same fields).
		var sfp = own.get("threat" if v2 else "stats_from_powers", null)
		if typeof(sfp) == TYPE_DICTIONARY:
			var full = out.get("stats_from_powers", STATS_FROM_POWERS).duplicate()
			for k in sfp:
				if full.has(k):
					full[k] = float(sfp[k])
			out["stats_from_powers"] = full

# x in the stats_from_powers rule (0 when the adventure does not use it).
func enemy_power_growth() -> float:
	var sfp = enemy_scaling().get("stats_from_powers", null)
	if sfp == null or float(sfp["per"]) <= 0.0:
		return 0.0
	var held = RunPressure.counted_powers(self)   # rules 8 (boosted power): powers met, not powers taken
	return clamp((held - float(sfp["start"])) / float(sfp["per"]), 0.0, max(0.0, float(sfp["max"])))

func enemy_power_mult(growth) -> Dictionary:
	var sfp = enemy_scaling().get("stats_from_powers", STATS_FROM_POWERS)
	var stats = 1.0 + float(sfp["stats"]) * growth
	return {"unit_stats": stats, "champion_stats": stats, "effects": 1.0 + float(sfp["effects"]) * growth}

func enemy_extra_gems(growth) -> int:
	var sfp = enemy_scaling().get("stats_from_powers", STATS_FROM_POWERS)
	return int(round(float(sfp["gems"]) * min(growth, 1.0)))

# The champions your deck is built around (Combat "lead"): from enemy rules 12 (engagement round 24) draws of "a
# champion" pick these before support champions. Empty for battles saved under older rules (they replay as before).
func lead_cards() -> Array:
	if enemy_tuning() < RunPressure.HELD_TUNING:
		return []
	# From enemy rules 16 only for boosted player power (Power Fantasy and up): under Balanced it lifted the hardest
	# Nightmare from 55.1% to 64.1% of runs won (target 50-60), and Balanced is tuned on its own (tools/balance_loop.py).
	if enemy_tuning() >= BALANCED_LEAD_OFF and not RunPressure.applies(self):
		return []
	var out = []
	for cid in [state.get("champion_id", ""), state.get("second_champion", "")]:
		if db.champions.has(cid):
			out.append(str(db.champions[cid]["card"]))
	return out

func run_items():
	var n = 0
	for id in state.get("deck", []):
		n += str(id).count("@")
	return n

func enemy_scaling_percent():
	var sc = enemy_scaling()
	var held = RunPressure.held_percent(self, sc)   # enemy rules 12: grows with wins, not with what you take
	if held < 0.0:
		held = float(sc["per_support"]) * state.get("supports", []).size() + float(sc["per_item"]) * run_items()
	var pct = float(sc["per_power"]) * RunPressure.counted_powers(self) + held
	var top = max(0.0, float(sc["max"]))
	if sc.has("ramp_start"):   # Nightmares from enemy rules 5: the growth comes in over your first wins
		top = min(top, max(0.0, float(sc["ramp_start"]) + float(sc.get("ramp_per_win", 0)) * int(state.get("stats", {}).get("wins", 0))))
	return clamp(pct, 0.0, top)

# The enemy's Nexus at a stop before the growth from your strength: the authored Nexus (plus a mutator's), times the
# stop type's multiplier. `foe` is the enemy block in use (an event fight's own enemy counts as an encounter).
func enemy_base_nexus(n, foe = null) -> int:
	if foe == null:
		foe = n.get("enemy", {}) if n != null else {}
	var extra = int(run_mutators().get("enemy_nexus", 0))   # curses and mutators add their own amount on top
	var nexus = int(foe.get("nexus", 20))
	if enemy_tuning() < 2:   # version 1: the authored Nexus only
		return nexus + extra
	var t = str(n.get("type", "encounter")) if n != null and n.get("enemy", null) == foe else "encounter"
	var mult = float(enemy_scaling()["nexus"].get(t, 1.0))
	return max(1, int(round(float(nexus) * mult)) + extra)

# ---------- prestige adventures (src/progression/prestige.gd) ----------
# A run started at a prestige tier (state "prestige", 1 Bronze .. 4 Diamond) meets stronger enemies: Nexus, unit and
# champion stats, effect numbers, starting mana gems and extra enemy powers rolled from the stop's own enemy effect
# pool, all by tier. These sit on top of the normal enemy rules (ENEMY_TUNING, threat). An adventure can change any
# field with "prestige_enemy" {field: [Normal, Bronze, Silver, Gold, Diamond]}.
const PRESTIGE_ENEMY = {
	"nexus": [1.0, 1.5, 2.5, 3.0, 4.0],
	"stats": [1.0, 1.4, 2.0, 2.35, 3.2],
	"effects": [1.0, 1.3, 1.8, 2.0, 2.6],
	"gems": [0, 1, 2, 3, 4],
	"encounter_powers": [0, 0, 0, 1, 2],
	"elite_powers": [0, 0, 1, 1, 2],
	"boss_powers": [0, 1, 1, 2, 2],
}

func prestige_tier() -> int:
	return clamp(int(state.get("prestige", 0)), 0, Prestige.MAX_TIER)

func prestige_enemy() -> Dictionary:
	var out = PRESTIGE_ENEMY.duplicate(true)
	var own = adventure().get("prestige_enemy", {})
	if typeof(own) == TYPE_DICTIONARY:
		for k in own:
			if out.has(k) and typeof(own[k]) == TYPE_ARRAY and own[k].size() == 5:
				out[k] = own[k]
	return out

# The extra enemy powers a prestige tier adds at a battle stop: rolled (seeded by the run and stop) from the stop
# type's enemy effect pool, never the stop's own effect twice. An event fight counts as an encounter.
func prestige_enemy_powers(n, fight = {}) -> Array:
	var tier = prestige_tier()
	if tier <= 0 or n == null:
		return []
	var t = str(n.get("type", "encounter"))
	if typeof(fight) == TYPE_DICTIONARY and fight.has("enemy"):
		t = "encounter"
	if not COMBAT_TYPES.has(t):
		t = "encounter"
	var count = int(Prestige.pick(prestige_enemy(), t + "_powers", tier))
	if count <= 0:
		return []
	var pool = node_effect_pool(t).duplicate()
	pool.erase(node_effect(n))
	pool.sort()
	var roll = Rng.new(hash("prestige|%d|%d|%s|%s|%d" % [int(state.get("seed", 0)), int(state.get("floor", 1)), str(state.get("adventure", "")), str(n.get("id", "")), tier]) & 0x7fffffff | 1)
	var out = []
	while out.size() < count and not pool.is_empty():
		out.append(pool.pop_at(roll.next_int(pool.size())))
	return out

# Extra enemy effects from curse mutators ("<stop type>_effects": n, the Ascent's Seasoned Elites and Crowned Bosses):
# n more effects rolled from the stop type's effect pool, never the stop's own effect or a prestige one. The roll
# comes from the run seed, floor and stop like node_effect, so it never changes during a run.
func extra_enemy_effects(n, fight = {}) -> Array:
	if n == null:
		return []
	var t = str(n.get("type", "encounter"))
	if (typeof(fight) == TYPE_DICTIONARY and fight.has("enemy")) or not COMBAT_TYPES.has(t):
		return []
	var count = int(run_mutators().get(t + "_effects", 0))
	if is_final_boss(n):   # "final_effects": more for the boss that ends the map (Ascent 19)
		count += int(run_mutators().get("final_effects", 0))
	if count <= 0:
		return []
	var pool = node_effect_pool(t).duplicate()
	pool.erase(node_effect(n))
	for pw in prestige_enemy_powers(n, fight):
		pool.erase(pw)
	pool.sort()
	var roll = Rng.new(hash("extra|%d|%d|%s|%s" % [int(state.get("seed", 0)), int(state.get("floor", 1)), str(state.get("adventure", "")), str(n.get("id", ""))]) & 0x7fffffff | 1)
	var out = []
	while out.size() < count and not pool.is_empty():
		out.append(pool.pop_at(roll.next_int(pool.size())))
	return out

# Which enemy rules a battle uses. A battle in progress keeps the rules it started with (a save from before
# ENEMY_TUNING has none, so 1); a new battle takes ENEMY_TUNING the first time its config is built.
func enemy_tuning() -> int:
	var c = state.get("combat", {})
	if state.get("status", "") != "combat" or typeof(c) != TYPE_DICTIONARY:
		return ENEMY_TUNING
	if not c.has("enemy_tuning"):
		if not c.get("history", []).is_empty():
			return 1
		c["enemy_tuning"] = ENEMY_TUNING
	return int(c["enemy_tuning"])

func enemy_nexus_bonus(nexus):
	return int(round(float(nexus) * enemy_scaling_percent() / 100.0))

func record_combat(history):
	if state["status"] == "combat":
		state["combat"]["history"] = history.duplicate(true)

# winner: 0 = player, 1 = enemy, 2 = draw (counts as a loss).
# `persist` is the player's adventure-wide counters and uses after the battle (Combat.players[0]["persist"]).
# flawless_gold: paid on a win when your Nexus took no damage in the battle (economy "flawless", main.flawless_gold).
func finish_combat(winner, nexus_left, persist = null, flawless_gold = 0):
	if state["status"] != "combat":
		return false
	if persist != null:
		state["persist"] = persist.duplicate(true)
	if LairRun.on(state):
		LairRun.finish(self, winner, nexus_left)
		_sync_rng()
		return true
	if not state.has("persist"):
		state["persist"] = {"counters": {}, "uses": {}}
	# Power dials: a preset's reward_bonus (Balanced +25%) adds to the gold this win pays and to the run's XP
	# (stats "dial_bonus": the bonuses of the battles won, Progression.apply_run averages it over the wins).
	var dial_bonus = 0.0
	var frozen = state.get("combat", {}).get("power_dials", {})
	var gold_mult = 1.0   # a difficulty tier's "Battle gold" number (power_dials.gd TIER_INFO)
	if typeof(frozen) == TYPE_DICTIONARY:
		dial_bonus = max(0.0, float(frozen.get("reward_bonus", 0.0)))
		gold_mult = float(frozen.get("gold_mult", 1.0))
	# Gold won in battle (op gain_gold) is paid only for a win.
	var gold_won = int(state["persist"]["counters"].get("gold_won", 0))
	state["persist"]["counters"].erase("gold_won")
	var purse_left = state["persist"].get("purse_left", null)   # gold after this battle's Bribes; a lost battle gives it back
	var stolen = state["persist"].get("powers_stolen", [])
	var stood = bool(state["persist"].get("last_stand", false))   # it came to a last stand (src/engine/last_stand.gd)
	state["persist"].erase("last_stand")
	if stood:
		state["last_stand"] = {"at": str(state.get("node", "")), "name": current_node().get("name", "a battle") if current_node() != null else "a battle", "won": winner == 0}
		_log("Last stand at %s: %s" % [state["last_stand"]["name"], "won" if winner == 0 else "fell"])
	state["persist"].erase("purse_left")
	state["persist"].erase("powers_stolen")
	if winner != 0 and RiskIt.fighting(self):   # only the reward at stake is lost, never the run (src/adventure/risk_it.gd)
		RiskIt.lose(self)
		_sync_rng()
		return true
	if winner != 0:
		state["combat"] = {}
		# Grudge foes (src/adventure/grudges.gd): an elite or boss that ends the run keeps a grudge (main records it).
		var fell = Grudges.candidate(self, current_node())
		Bounties.lost(self, current_node())   # a wrong hunting tool shows itself either way
		if fell.is_empty():
			state.erase("fell_to")
		else:
			state["fell_to"] = fell
		Oaths.on_loss(self)   # a sworn Oath breaks: its harm stays (src/adventure/oaths.gd)
		# A revive token restarts this battle (new shuffle, same Nexus as before it) instead of ending the run;
		# in a world adventure a checkpoint can take the run back to the start of the chapter.
		if int(state.get("revives", 0)) > 0 or can_restore_checkpoint_after_loss():
			state["status"] = "defeated"
			_log("Defeated at %s (a revive can retry it)" % current_node().get("name", "a battle"))
			return true
		state["status"] = "lost"
		_log("Defeated at " + current_node().get("name", "a battle"))
		return true
	var gold_before = int(state["gold"])
	state["stats"]["damage_taken"] += max(0, state["nexus"] - nexus_left)
	# Flawless: won without the Nexus ending lower than it started (secret conditions and scores count these).
	var was_flawless = nexus_left >= int(state["nexus"]) and not stood
	if was_flawless:
		state["stats"]["flawless"] = int(state["stats"].get("flawless", 0)) + 1
	var won_node = current_node()
	if won_node != null and typeof(state.get("fight")) != TYPE_DICTIONARY:
		if won_node.get("type", "") == "boss":   # (a power stolen from a boss is yours for the adventure)
			for id in stolen:
				if db.powers.has(id) and state["powers"].count(id) == 0:
					state["powers"].append(id)
					_log("Stolen from the boss: %s" % db.powers[id]["name"])
		match won_node.get("type", ""):
			"elite":
				state["stats"]["elites_won"] = int(state["stats"].get("elites_won", 0)) + 1
			"boss":
				state["stats"]["bosses_won"] = int(state["stats"].get("bosses_won", 0)) + 1
				if won_node.has("secret"):
					state["secret_bosses"] = state.get("secret_bosses", []) + [won_node["id"]]
					RunStory.note(state, "secret_boss")
	state["nexus"] = clamp(nexus_left, 1, state["max_nexus"])
	if stood:   # the Nexus that held at 1 is mended as a revive would mend it: a last stand is never worse than falling
		state["nexus"] = max(int(state["nexus"]), int(ceil(float(state["max_nexus"]) * RunPressure.SECOND_WIND_NEXUS)))
		RunStory.note(state, "last_stand")
	state["stats"]["wins"] += 1
	if purse_left != null:
		state["gold"] = min(int(state["gold"]), int(purse_left))
	Missions.after_win(self)   # the mission's own pay (src/adventure/missions.gd)
	Gilded.after_win(self)   # a golden foe beaten before it fled (src/adventure/gilded.gd)
	state.erase("fell_to")   # a loss before a revive no longer counts
	if Grudges.won(self, won_node):
		_log("Grudge settled: " + str(won_node.get("name", "")))
		RunStory.note(state, "grudge")
	if Echoes.won(self, won_node):
		_log("Echo beaten: " + str(won_node.get("name", "")))
	if typeof(state.get("fight")) != TYPE_DICTIONARY:
		RelicForge.after_win(self, won_node)   # bosses carry materials for the Relic Forge
		BossChoice.won(self, won_node)   # the prize of the final boss you chose
	Bounties.won(self, won_node)   # the monster of a hunt got away, or it is slain
	MapHunter.on_win(state, won_node)   # an elite or boss win gains you a stop on the Hunter
	Heist.on_win(self, won_node)   # a heist's alarm goes up
	Oaths.on_win(self)   # a sworn Oath counts the win and turns into its Vow at the last one
	_quest_relics(was_flawless, won_node.get("type", "") if won_node != null and typeof(state.get("fight")) != TYPE_DICTIONARY else "")
	# Curses pay extra gold for every battle won (economy "curses" gold_per_win_per_heat; main sets it).
	if int(state.get("curse_gold", 0)) > 0:
		state["gold"] += int(state["curse_gold"])
		state["stats"]["gold_earned"] += int(state["curse_gold"])
	var counters = state["persist"]["counters"]
	counters["encounters_won"] = int(counters.get("encounters_won", 0)) + 1
	state["xp"] += int(adventure().get("xp", {}).get("per_win", 0))
	if gold_won > 0:
		state["gold"] += gold_won
		state["stats"]["gold_earned"] += gold_won
		_log("Bounties paid: %d gold" % gold_won)
	if won_node != null and trial_taken(won_node) and typeof(state.get("fight")) != TYPE_DICTIONARY:
		var tg = int(state["trial"].get("gold", 0))
		state["gold"] += tg
		state["stats"]["gold_earned"] += tg
		state["stats"]["trials_won"] = int(state["stats"].get("trials_won", 0)) + 1
		_log("Trial won: %d gold" % tg)
		RunStory.note(state, "trial")
		state.erase("trial")
	var after_dark = DayNight.gold(self, won_node) if won_node != null and typeof(state.get("fight")) != TYPE_DICTIONARY else 0
	if after_dark > 0:   # nights pay better (src/adventure/day_night.gd)
		state["gold"] += after_dark
		state["stats"]["gold_earned"] += after_dark
		state["stats"]["nights_won"] = int(state["stats"].get("nights_won", 0)) + 1
		_log("Night pay: %d gold" % after_dark)
	if int(flawless_gold) > 0:
		state["gold"] += int(flawless_gold)
		state["stats"]["gold_earned"] += int(flawless_gold)
		_log("Flawless victory: %d gold" % int(flawless_gold))
	var heroic = bool(state["combat"].get("heroics", false))
	state["combat"] = {}
	_log("Victory: " + current_node().get("name", "battle"))
	_recover(won_node if typeof(state.get("fight")) != TYPE_DICTIONARY else null)
	var won_type = won_node.get("type", "") if won_node != null and typeof(state.get("fight")) != TYPE_DICTIONARY else ""
	for pw in state["powers"] + pet_powers() + season_powers():
		if db.powers.has(pw):
			_power_bonus(db.powers[pw].get("after_win", {}))
			# after_elite / after_boss: paid only for those wins (powers batch 3)
			if won_type in ["elite", "boss"]:
				_power_bonus(db.powers[pw].get("after_" + won_type, {}))
	# Relics may pay after a win too (run-shaping relics: gold, healing, rerolls).
	for rid in state.get("relics", []):
		if db.relics.has(rid):
			_power_bonus(db.relics[rid].get("after_win", {}))
			# map relics (uniqueness direction 8, 2026-12-10): after_elite / after_boss work as on powers
			if won_type in ["elite", "boss"]:
				_power_bonus(db.relics[rid].get("after_" + won_type, {}))
	# Outfit (Gilda): the best ladder item each card wore stays on one copy of it for the rest of the adventure.
	var kept = state["persist"].get("outfit", {})
	for base_id in kept:
		if db.items.has(kept[base_id]) and ItemRarity.keep_in_deck(db, state["deck"], base_id, kept[base_id]) != -1:
			_log("Kept: %s on %s" % [db.items[kept[base_id]]["name"], db.cards.get(base_id, {}).get("name", base_id)])
	state["persist"]["outfit"] = {}
	var reward = current_node().get("reward", {})
	var event_fight = typeof(state.get("fight")) == TYPE_DICTIONARY
	if event_fight:
		reward = state["fight"].get("reward", {})
		state.erase("fight")
	else:
		reward = DayNight.reward(self, current_node(), reward)
	# Boss loot stolen during the battle (steal_card) is kept: it joins your Treasure Vault (treasures are only
	# collected, never added to a run's deck; Thomas, 2026-12-07).
	for id in state["persist"].get("loot_stolen", []):
		if db.cards.has(db.base_of(id)):
			_claim_loot(db.base_of(id))
			_log("Stolen treasure kept: " + db.cards[db.base_of(id)]["name"])
	state["persist"].erase("loot_stolen")
	if not event_fight and current_node().get("type", "") == "boss" and boss_loot_on():
		reward = _with_loot_choice(reward)
	if not event_fight and legendary_relic_stop(current_node()):
		reward = _with_tail(reward, {"choose": "relic", "min_rarity": "legendary", "count": LEGENDARY_OFFER})
	if not event_fight and not BossChoice.tail(current_node()).is_empty():
		reward = _with_tail(reward, BossChoice.tail(current_node()))
	# Oaths: after an elite or a boss that is not the last stop, you may swear one (or skip).
	if not event_fight and Oaths.offer_here(self, current_node()):
		reward = _with_tail(reward, {"choose": "power", "pool": Oaths.POOL, "count": Oaths.OFFER})
	if not event_fight and not Echoes.prize(self, current_node()).is_empty():   # one of the powers your old run was won with
		reward = _with_tail(reward, Echoes.prize(self, current_node()))
	# Your Ultimate grows after a mid-boss: one of two upgrades (src/engine/heroics.gd).
	if not event_fight and is_midboss(current_node()) and heroic:
		reward = _with_tail(reward, {"choose": "ultimate", "count": 2})
	if not event_fight and Heist.offers_at(self, current_node()):   # what a heist is for: one piece of loot, or none
		reward = _with_tail(reward, {"choose": Heist.OFFER})
	var recruit = Recruits.of_stop(self, won_node) if not event_fight else {}   # or have the elite join you (recruits.gd)
	_grant(reward)
	Recruits.attach(self, recruit, reward)
	# PoC's reward page says "You also receive +N gold": everything this win paid (stop reward, bounties, trials,
	# flawless, curses, powers), kept on the first choice it offers
	var won_gold = int(state["gold"]) - gold_before
	if not is_equal_approx(gold_mult, 1.0) and won_gold > 0:
		var change = int(round(won_gold * (gold_mult - 1.0)))
		state["gold"] = max(0, int(state["gold"]) + change)
		state["stats"]["gold_earned"] += change
		won_gold += change
		_log("Difficulty settings: %+d gold" % change)
	if dial_bonus > 0.0:
		state["stats"]["dial_bonus"] = float(state["stats"].get("dial_bonus", 0.0)) + dial_bonus
		var extra = int(round(won_gold * dial_bonus))
		if extra > 0:
			state["gold"] += extra
			state["stats"]["gold_earned"] += extra
			won_gold += extra
			_log("Power settings bonus: %d gold" % extra)
	won_gold += RiskIt.pay(self)   # a risk that paid off: the first win's gold once more
	RiskIt.attach(self, won_node if not event_fight else null, reward)
	if won_gold > 0 and typeof(state.get("offer")) == TYPE_DICTIONARY and not state["offer"].is_empty():
		state["offer"]["gold_won"] = won_gold
	return true

# ---------- legendary relics (overhaul Phase 2, Thomas 2026-12-06) ----------
# Universal legendary relics are never offered by ordinary relic stops or rewards. They drop only from a Nightmare
# adventure's final boss, from secret bosses (both add a legendary relic choice at the end of their reward) and from
# the Weekly Cache's legendary tier (src/progression/vault.gd). A champion equips one legendary at a time.
const LEGENDARY_OFFER = 3

func legendary_relic_stop(n) -> bool:
	if n == null or n.get("type", "") != "boss" or state.get("guided", false):
		return false
	if n.get("secret_boss", false):
		return true
	return adventure().get("nightmare", false) and n.get("next", []).is_empty() and not ShortRoad.on(state)   # not at quick length

func is_legendary_relic(id) -> bool:
	return str(db.relics.get(id, {}).get("rarity", "")) == "legendary" and str(db.relics.get(id, {}).get("champion", "")) == ""

# Every universal legendary relic (sorted ids; upgraded copies left out).
func legendary_relics() -> Array:
	var out = db.relics.keys().filter(func(id): return not str(id).contains("+") and not RelicForge.is_forged(id) and is_legendary_relic(id))
	out.sort()
	return out

# Adds a choice at the end of a reward's chain.
func _with_tail(reward, choice) -> Dictionary:
	var out = reward.duplicate(true)
	var tail = out
	while typeof(tail.get("then")) == TYPE_DICTIONARY:
		tail = tail["then"]
	if tail.get("choose", "") == "":
		for k in choice:
			tail[k] = choice[k]
	else:
		tail["then"] = choice.duplicate(true)
	return out

# ---------- boss loot ----------
# Legendary cards marked "loot": true are treasures (src/progression/treasure_levels.gd). They are never in card
# pools: a boss fights with one at the bottom of its deck (the node's enemy "loot", else one picked from the run seed,
# favouring the adventure's region or set). Win the battle and a "loot" choice follows the boss's own reward: its
# treasure first, then one that fits your champion's playstyle, then any other. The pick (or a treasure stolen during
# the fight with steal_card "loot") is recorded in state["loot_claimed"] and Progression.apply_run puts it in the
# Treasure Vault for good; it never joins the run's deck. You carry one treasure per run (state "treasure").
const LOOT_OFFER = 3
const TREASURY_CHANCE = 0   # was 20; treasures are carried one per run now, never offered as cards (2026-12-07)

# Off when the adventure sets "boss_loot": false (or the run state does, e.g. balance sims comparing without it).
func boss_loot_on() -> bool:
	return state.get("boss_loot", true) and adventure().get("boss_loot", true) and not loot_pool().is_empty()

# Every loot card (sorted ids).
func loot_pool() -> Array:
	var out = db.content_card_ids().filter(func(id): return db.cards[id].get("loot", false))
	out.sort()
	return out

# The boss stop's treasure ("" for other stops and when loot is off).
func boss_loot_card(n) -> String:
	if n == null or n.get("type", "") != "boss" or not boss_loot_on():
		return ""
	var named = str(n.get("enemy", {}).get("loot", ""))
	if named != "":
		return named if db.cards.has(named) and db.cards[named].get("loot", false) else ""
	var pool = loot_pool()
	var region = CardLibrary.clean_region(str(adventure().get("region", "")))
	var home = pool.filter(func(id): return CardLibrary.clean_region(str(db.cards[id].get("region", ""))) == region)
	if not home.is_empty():
		pool = home
	var roll = abs(hash("%d|%d|%s|%s|loot" % [int(state.get("seed", 0)), int(state.get("floor", 1)), str(state.get("adventure", "")), str(n.get("id", ""))]))
	return pool[roll % pool.size()]

# Adds the loot choice at the end of a reward's chain.
func _with_loot_choice(reward) -> Dictionary:
	var out = reward.duplicate(true)
	var tail = out
	while typeof(tail.get("then")) == TYPE_DICTIONARY:
		tail = tail["then"]
	var loot = {"choose": "loot", "count": LOOT_OFFER, "copies": 1}
	if tail.get("choose", "") == "":
		for k in loot:
			tail[k] = loot[k]
	else:
		tail["then"] = loot
	return out

# Loot options: the boss's own treasure first, then one of your champion's playstyles, then any other; treasures you
# do not own yet (state "treasury", copied from the profile at run start) come before ones you do.
func _roll_loot(count, exclude) -> Array:
	var own = boss_loot_card(current_node())
	var out = []
	if own != "" and not exclude.has(own):
		out.append(own)
	var owned = state.get("treasury", [])
	var claimed = state.get("loot_claimed", [])
	if claimed.has(own):
		out.clear()
	var rest = loot_pool().filter(func(id): return id != own and not exclude.has(id) and not claimed.has(id))
	rng.shuffle(rest)
	var fresh = rest.filter(func(id): return not owned.has(id))
	var known = rest.filter(func(id): return owned.has(id))
	var ordered = fresh + known
	var styles = champion_treasure_styles()
	for id in ordered:
		if out.size() >= min(count, 2):
			break
		if styles.has(str(db.cards[id].get("treasure_style", ""))) and not out.has(id):
			out.append(id)
	for id in ordered:
		if out.size() >= count:
			break
		if not out.has(id):
			out.append(id)
	return out

# The treasure playstyles that fit the run's champion (its synergy buckets, TreasureLevels.STYLES).
func champion_treasure_styles() -> Array:
	var buckets = db.champions.get(state.get("champion_id", ""), {}).get("synergies", [])
	var out = []
	for st in TreasureLevels.STYLES:
		for b in TreasureLevels.STYLES[st]["buckets"]:
			if buckets.has(b) and not out.has(st):
				out.append(st)
	return out

# True for the treasure carried into this run (any copy of its card, with or without items).
func is_treasure(card_id) -> bool:
	var tr = str(state.get("treasure", ""))
	return tr != "" and db.base_of(card_id) == db.base_of(tr)

func _claim_loot(id):
	var claimed = state.get("loot_claimed", [])
	if not claimed.has(id):
		claimed.append(id)
		RunStory.note(state, "treasure", {"name": str(db.cards.get(id, {}).get("name", id))}, "card:" + str(id))
	state["loot_claimed"] = claimed

# Treasury cards (state "treasury", copied from the profile at run start) sometimes take the last slot of a card offer.
func _treasury_pick(exclude) -> String:
	var known = state.get("treasury", []).filter(func(id): return db.cards.has(id) and not exclude.has(id) and not state["deck"].has(id))
	if known.is_empty() or rng.next_int(100) >= int(adventure().get("treasury_chance", TREASURY_CHANCE)):
		return ""
	known.sort()
	return known[rng.next_int(known.size())]

func can_restore_checkpoint_after_loss():
	return checkpoints_left() > 0 and typeof(state.get("world", {}).get("checkpoint")) == TYPE_DICTIONARY

# ---------- revive tokens ----------
func use_revive():
	if state["status"] != "defeated" or int(state.get("revives", 0)) <= 0:
		return false
	state["revives"] = int(state["revives"]) - 1
	state["stats"]["revives_used"] = int(state["stats"].get("revives_used", 0)) + 1
	if state.has("last_stand"):
		state["last_stand"]["told"] = true   # (the defeat page has said it)
	Heist.on_revive(self)   # a heist: you get away, but drop the best piece in your bag
	state["second_wind"] = str(state.get("node", ""))   # the retry is fought without rules 8's pressure (RunPressure.second_wind)
	if RunPressure.applies(self):   # ... and from at least half your Nexus
		state["nexus"] = max(int(state["nexus"]), int(ceil(float(state["max_nexus"]) * RunPressure.SECOND_WIND_NEXUS)))
	# Reward profile "revive_full_health" (main copies it into the run): the retry starts at full Nexus health.
	if state.get("revive_full", false):
		state["nexus"] = state["max_nexus"]
	state["status"] = "combat"
	state["combat"] = {"seed": rng.next_int(0x7fffffff), "history": [], "rules": CombatRules.RULES}   # frozen: a resumed battle replays under its own rules
	_log("Revived: retrying " + current_node().get("name", "the battle"))
	RunStory.note(state, "revive")
	_sync_rng()
	return true

# A last stand (src/engine/last_stand.gd) is left: one an adventure, none in the guided one.
func can_last_stand() -> bool:
	return not state.has("last_stand") and not state.has("guided") and not RiskIt.fighting(self)

func give_up():
	if state["status"] != "defeated":
		return false
	state["status"] = "lost"
	_log("Adventure ended at " + current_node().get("name", "a battle"))
	return true

# ---------- rerolls ----------
func why_cannot_reroll():
	if state["status"] != "reward":
		return "There is nothing to reroll."
	if int(state.get("rerolls", 0)) <= 0:
		return "No rerolls left."
	if state["offer"].get("kind", "") == Heist.OFFER:
		return "This is all there is to lift here."
	if state["offer"].get("kind", "") == "ultimate":
		return "These two are all there is this time."
	return ""

# Spends a reroll for new options. Options just shown are left out when there are enough others.
func reroll():
	if why_cannot_reroll() != "":
		return false
	var offer = state["offer"]
	var old = offer["options"]
	var target = offer.get("target", "")
	_versions = int(offer.get("versions", UPGRADE_VERSIONS))
	var fresh = _roll_choices(offer["kind"], int(offer.get("count", old.size())), offer.get("pool", ""), old, offer.get("min_rarity", ""), target)
	if fresh.size() < old.size():
		fresh = _roll_choices(offer["kind"], int(offer.get("count", old.size())), offer.get("pool", ""), [], offer.get("min_rarity", ""), target)
	if fresh.is_empty():
		return false
	offer["options"] = fresh
	if offer["kind"] in ["card", "loot"]:
		offer["unit_items"] = _roll_unit_items(fresh, "reroll%d" % int(state["stats"].get("rerolls_used", 0)))
	if offer["kind"] == "card":
		offer["gilded"] = Gilded.roll_offer(self, fresh, "reroll%d" % int(state["stats"].get("rerolls_used", 0)))
	if offer["kind"] == "champion":
		offer["support_items"] = _roll_support_items(fresh, int(offer.get("items_per_card", 0)))
	state["rerolls"] = int(state["rerolls"]) - 1
	state["stats"]["rerolls_used"] = int(state["stats"].get("rerolls_used", 0)) + 1
	_log("Rerolled the reward")
	_sync_rng()
	return true

# ---------- support champions ----------
# A support champion adds `copies` of its champion card and its support cards (champions.json "support_cards").
func support_cards(champ_id, copies = 2):
	var c = db.champions[champ_id]
	var out = []
	for i in range(copies):
		out.append(c["card"])
	for id in c.get("support_cards", []):
		if db.cards.has(id):
			out.append(id)
	return out

func _support_candidates(pool_name):
	var pools = adventure().get("pools", {})
	var ids = pools.get(pool_name if pool_name != "" else "champions", [])
	if ids.is_empty():
		ids = db.champions.keys()
		ids.sort()
	var in_deck = {}
	for id in state["deck"]:
		in_deck[db.base_of(id)] = true
	var out = []
	for id in ids:
		# A champion that costs more than a full mana bar (an alternate-win card) is never offered as support.
		if db.champions.has(id) and id != state.get("champion_id", "") and not in_deck.has(db.champions[id]["card"]) \
				and int(db.cards.get(db.champions[id]["card"], {}).get("cost", 0)) <= 10:
			out.append(id)
	return out

# `items`: [[card id, item id], ...] rolled with the offer (_roll_support_items); each goes on one added copy.
func _add_support(champ_id, copies, items = []):
	var todo = items.duplicate(true)
	var champ_card = db.champions[champ_id]["card"]
	for id in support_cards(champ_id, copies):
		if id == champ_card:
			for it in state.get("support_items", []):
				var with_star = db.with_item(id, it)
				if with_star != "":
					id = with_star
					state["stats"]["items_added"] = int(state["stats"].get("items_added", 0)) + 1
		for i in range(todo.size()):
			if todo[i][0] == id:
				var with = db.with_item(id, todo[i][1])
				if with != "":
					id = with
					state["stats"]["items_added"] = int(state["stats"].get("items_added", 0)) + 1
				todo.remove_at(i)
				break
		_join_deck(id)
	state["supports"] = state.get("supports", []) + [champ_id]
	RunStory.note(state, "support", {"name": str(db.champions[champ_id].get("name", ""))}, "card:" + str(champ_card))
	_log("Support champion joined: " + db.champions[champ_id]["name"])

# Support champions arrive armed: `per_card` random items (from the item pool, by rarity weight) on each of their
# support cards (the units and spells that come with them, not the champion card). Rolled with the offer so the
# reward screen can show them: {champion id: [[card id, item id], ...]}.
const SUPPORT_ITEMS = 1
func _roll_support_items(champ_ids, per_card):
	var out = {}
	if per_card <= 0:
		return out
	var weights = adventure().get("power_weights", {"common": 6, "rare": 3, "epic": 1, "legendary": 1})
	var pool = _pool("item", "").filter(func(i): return db.items.has(i))
	for cid in champ_ids:
		var pairs = []
		for card in db.champions[cid].get("support_cards", []):
			if not db.cards.has(card):
				continue
			var fits = pool.filter(func(i): return db.why_no_item(card, i) == "" and why_no_item_offer(i) == "")
			for k in range(per_card):
				if fits.is_empty():
					break
				var item = _weighted_item(fits, weights)
				fits.erase(item)
				pairs.append([card, item])
		out[cid] = pairs
	return out

func _weighted_item(ids, weights):
	var total = 0
	for id in ids:
		total += item_weight(id, weights)
	var roll = rng.next_int(max(1, total))
	for id in ids:
		roll -= item_weight(id, weights)
		if roll < 0:
			return id
	return ids[0]

# ---------- item offer rules (items batch 2) ----------
# Archetypes never offered as random items (rewards, shops, support items): upgrade stops' items, trader burdens,
# bonus-star items and the 5-star signature items. An item with "weight": 0 is never offered either.
const ITEM_NOT_OFFERED = ["upgrade", "burden", "bonus_star", "star_signature", "relic_half", "gilded", "recruit", "fused"]
func item_offered(id) -> bool:
	var it = db.items.get(id, {})
	return not it.is_empty() and not ITEM_NOT_OFFERED.has(str(it.get("archetype", ""))) and float(it.get("weight", 1.0)) > 0.0

# Items take the power offer rules: champions [ids] (only offered when one is your champion, the second or a
# support), requires [{deck: tag, at_least}] and synergy {deck, at_least, times} (weight bonus). "" = can be offered.
func why_no_item_offer(id) -> String:
	var it = db.items.get(id, {})
	var champs = it.get("champions", [])
	if not champs.is_empty():
		var mine = run_champions()
		if not champs.any(func(c): return mine.has(c)):
			return "for another champion"
	for r in it.get("requires", []):
		if r.has("deck") and deck_tag_count(r["deck"]) < int(r.get("at_least", 1)):
			return "needs %d %s cards in your deck" % [int(r.get("at_least", 1)), r["deck"]]
	return ""

# Offer weight of an item: rarity weight x weight x synergy bonus (whole numbers, hundredths).
func item_weight(id, weights) -> int:
	var it = db.items.get(id, {})
	var w = float(weights.get(it.get("rarity", "common"), 1)) * float(it.get("weight", 1.0))
	var syn = it.get("synergy", {})
	if not syn.is_empty() and deck_tag_count(syn.get("deck", "")) >= int(syn.get("at_least", 1)):
		w *= float(syn.get("times", 2))
	return 0 if w <= 0.0 else max(1, int(round(w * 100.0)))

# ---------- rewards ----------
func _pool(kind, pool_name):
	var pools = adventure().get("pools", {})
	var key = pool_name if pool_name != "" else {"card": "cards", "power": "powers", "relic": "relics", "item": "items", "upgrade": "upgrades"}[kind]
	if kind in ["item", "upgrade"] and not pools.has(key):
		# by default upgrade stops use the items marked "archetype": "upgrade", and item rewards everything else
		# bonus-star items (archetype "bonus_star") only come from bonus stars, signature star items
		# (archetype "star_signature", tools/star_rewrite.py) only from 5-stars; ITEM_NOT_OFFERED and weight 0 never
		var all = db.items.keys().filter(func(id): return (db.items[id].get("archetype", "") == "upgrade") == (kind == "upgrade") \
			and not db.items[id].get("archetype", "") in ["bonus_star", "star_signature"])
		if kind == "item":
			all = all.filter(func(id): return item_offered(id))
		all.sort()
		return all
	if kind == "relic" and pool_name == "":
		# Relics marked "universal" join every adventure's relic pool (packs' relics too).
		var rout = pools.get(key, []).duplicate()
		var rextra = []
		for id in db.relics:
			if db.relics[id].get("universal", false) and not rout.has(id) and not str(id).contains("+"):
				rextra.append(id)
		rextra.sort()
		rout.append_array(rextra)
		return rout
	if kind == "card" and pool_name == "" and adventure().get("open_card_pool", true) and not state.has("guided"):
		# Cards marked "reward_pool" (packs' general cards) join every adventure's card pool, and a champion's own
		# cards ("support_of") join while that champion is in the run (main, second or support).
		var out = pools.get(key, []).duplicate()
		var seen = {}
		for id in out:
			seen[id] = true
		var mine = run_champions()
		for id in _open_cards():
			var of = str(db.cards[id].get("support_of", ""))
			if not seen.has(id) and (of == "" or mine.has(of)):
				out.append(id)
				seen[id] = true
		# cards cut from a champion's starting deck ("reward_cards", tools/smaller_decks.py) come back as its rewards
		for id in _champion_reward_cards():
			if not seen.has(id):
				out.append(id)
				seen[id] = true
		return out
	if kind == "power" and pool_name == Oaths.POOL:
		return Oaths.pool(self)
	if kind == "power" and pool_name == RoadRival.POOL:
		return RoadRival.pool(self)
	if kind == "power" and pool_name == Echoes.POOL:
		return Echoes.pool(self, current_node())
	if kind == "power" and pool_name == GuestStars.POOL:
		return GuestStars.pool(self)
	if kind == "power" and pool_name == "" and adventure().get("universal_powers", true):
		# Powers marked "universal" join every adventure's power pool (packs' powers too).
		var out = pools.get(key, []).duplicate()
		var extra = []
		for id in db.powers:
			if db.powers[id].get("universal", false) and not out.has(id):
				extra.append(id)
		extra.sort()
		out.append_array(extra)
		return out
	return pools.get(key, [])

# Every card of the loaded content that may join card pools on its own: "reward_pool" cards and champions' own
# cards ("support_of"), sorted so rolls stay reproducible.
var _open_card_ids = null
func _open_cards() -> Array:
	if _open_card_ids == null:
		var ids = []
		# Only content cards: derived copies (items, cost changes, knots) made during an earlier run keep the
		# base card's fields, and would otherwise join the pool of every later run in the same session.
		for id in db.content_card_ids():
			var c = db.cards[id]
			if (c.get("reward_pool", false) or c.has("support_of")) and not c.get("loot", false) and not c.get("token", false):
				ids.append(id)
		ids.sort()
		_open_card_ids = ids
	return _open_card_ids

# The run champions' own cards ("support_of", and the "reward_cards" cut from their starting decks) among offer
# candidates.
func champion_cards_in(ids) -> Array:
	var mine = run_champions()
	var cut = _champion_reward_cards()
	return ids.filter(func(id): return db.cards.has(id) and (mine.has(str(db.cards[id].get("support_of", ""))) or cut.has(id)))

# Cards cut from the run champions' starting decks (champion field "reward_cards").
func _champion_reward_cards() -> Array:
	var out = []
	for champ in run_champions():
		if db.champions.has(champ):
			for id in db.champions[champ].get("reward_cards", []):
				if db.cards.has(id) and not out.has(id):
					out.append(id)
	return out

# ---------- power rules: champion powers, prerequisites, exclusions, weights, stacking ----------
# Power fields (all optional): champion / champions (only offered when one of them is your champion or a support),
# requires [{power} | {any_power: [...]} | {deck: tag, at_least} | {powers_at_least}], excludes [ids] (both ways),
# weight (times the rarity weight; 0 = never offered at random), synergy {deck: tag, at_least, times} (weight bonus),
# stack (how many copies you may hold, default 1), on_gain and after_win ({gold, heal, max_nexus, rerolls, revives}).
func power_copies(id):
	return state["powers"].count(id)

# Champions whose powers can be offered: yours, the double-mode second and the support champions.
func run_champions():
	var out = [state.get("champion_id", "")]
	if state.has("second_champion"):
		out.append(state["second_champion"])
	out.append_array(state.get("supports", []))
	return out

# Why a power can't be offered or added right now ("" = it can).
func why_no_power(id):
	var p = db.powers.get(id)
	if p == null:
		return "unknown power"
	if power_copies(id) >= max(1, int(p.get("stack", 1))):
		return "already held"
	if not Prestige.is_tiered(id) and state["powers"].has(Prestige.tiered_id(id, POWER_II_TIER)):
		return "already held as II"
	var champs = p.get("champions", [])
	if p.has("champion"):
		champs = champs + [p["champion"]]
	if not champs.is_empty():
		var mine = run_champions()
		if not champs.any(func(c): return mine.has(c)) and not GuestStars.is_portable_id(db, id):
			return "for another champion"   # portable stars arrive only through the guest-star pool
	for x in p.get("excludes", []):
		if holds_power(x):
			return "excluded by " + db.powers.get(x, {}).get("name", x)
	for held in state["powers"]:
		if db.powers.get(held, {}).get("excludes", []).has(id):
			return "excluded by " + db.powers[held]["name"]
	for r in p.get("requires", []):
		if r.has("power") and not holds_power(r["power"]):
			return "needs " + db.powers.get(r["power"], {}).get("name", r["power"])
		if r.has("any_power") and not r["any_power"].any(func(x): return holds_power(x)):
			return "needs a related power"
		if r.has("deck") and deck_tag_count(r["deck"]) < int(r.get("at_least", 1)):
			return "needs %d %s cards in your deck" % [int(r.get("at_least", 1)), r["deck"]]
		if r.has("powers_at_least") and state["powers"].size() < int(r["powers_at_least"]):
			return "needs %d powers" % int(r["powers_at_least"])
	return ""

# Whether the run holds a power, or its II version.
func holds_power(id) -> bool:
	return state["powers"].has(id) or state["powers"].has(Prestige.tiered_id(id, POWER_II_TIER))

# Offer weight of a power, in hundredths: rarity weight x weight x synergy bonus x bucket bonus x boss offer.
# "synergies" [bucket ids] (powers batch 3): x BUCKET_TIMES when one is a bucket of the run's champions, and
# x BUCKET_MAIN_TIMES when one is a champion's main bucket (Synergies, content/base/synergies.json).
# "boss_offer": true (game-breaking legendaries): x BOSS_OFFER_TIMES on the reward of a boss fight or of a Nightmare
# elite, x BOSS_OFFER_ELSEWHERE on every other offer, so they come mainly after boss and Nightmare fights.
const BUCKET_TIMES = 2.0
const BUCKET_MAIN_TIMES = 3.0
const BOSS_OFFER_TIMES = 4.0
const BOSS_OFFER_ELSEWHERE = 0.15
func power_weight(id, weights):
	if is_power_ii(id):
		return int(round(power_weight(Prestige.base_of(id), weights) * POWER_II_TIMES))
	var p = db.ability_source(id)
	var w = float(weights.get(power_rarity(id), 1)) * float(p.get("weight", 1.0))
	var syn = p.get("synergy", {})
	if not syn.is_empty() and deck_tag_count(syn.get("deck", "")) >= int(syn.get("at_least", 1)):
		w *= float(syn.get("times", 2))
	var buckets = p.get("synergies", [])
	if typeof(buckets) == TYPE_ARRAY and not buckets.is_empty():
		if buckets.any(func(b): return run_main_synergies().has(b)):
			w *= BUCKET_MAIN_TIMES
		elif buckets.any(func(b): return run_synergies().has(b)):
			w *= BUCKET_TIMES
	if p.get("boss_offer", false):
		w *= BOSS_OFFER_TIMES if boss_offer_now() else BOSS_OFFER_ELSEWHERE
	# Power dials (legendary_weight): legendary powers come up less often on the lower steps.
	var lw = dial_rule("legendary_weight")
	if lw != null and power_rarity(id) == "legendary":
		w *= float(lw)
	if w <= 0.0:
		return 0
	return max(1, int(round(w * 100.0)))

# The rarity a power is offered at. Power dials (rarity_sheet, the rarity check of 2026-12-10): on the lower steps
# of the Adventure powers dial a sheet (a power_dials entry with "rarities", written by tools/rarity_check.py from
# tools/power_sim.gd) moves powers that win far more or less than their rarity into another one, for offer weights,
# "rare or better" offers, comeback offers and shop prices. Power Fantasy has no sheet: the printed rarity.
func power_rarity(id) -> String:
	var r = str(db.ability_source(id).get("rarity", "common"))
	var sid = dial_rule("rarity_sheet")
	if sid == null:
		return r
	return str(db.power_dials.get(str(sid), {}).get("rarities", {}).get(str(id), r))

# Is this the reward of a boss fight (any adventure) or of an elite fight in a Nightmare? Boss-offer powers come
# here mostly.
func boss_offer_now() -> bool:
	var n = current_node()
	if n == null or typeof(state.get("fight")) == TYPE_DICTIONARY:
		return false
	var t = n.get("type", "")
	return t == "boss" or n.get("hunter", false) or n.get("rival", false) or (t == "elite" and adventure().get("nightmare", false))

# How many deck cards carry a tag: card type, keyword (or keyword stacks), subtype, or a word its abilities use
# (an op such as "frostbite", a keyword it grants, a card it makes).
func deck_tag_count(tag):
	if tag == "":
		return 0
	var n = 0
	var cache = {}
	for id in state["deck"]:
		if not cache.has(id):
			cache[id] = _card_has_tag(db.cards.get(id, db.cards.get(db.base_of(id), {})), tag)
		if cache[id]:
			n += 1
	return n

func _card_has_tag(c, tag):
	if c.is_empty():
		return false
	if c.get("type", "") == tag or c.get("keywords", []).has(tag) or c.get("stacks", {}).has(tag):
		return true
	for s in c.get("subtypes", []):
		if str(s).to_lower() == tag:
			return true
	var quoted = "\"" + tag + "\""
	return JSON.stringify(c.get("abilities", [])).contains(quoted) or JSON.stringify(c.get("effects", [])).contains(quoted)

# Quest relics (uniqueness report direction 11, 2026-12-10): a relic with "quest" {goal, count, becomes} counts the
# wins that meet its goal (wins, flawless: the Nexus ended no lower, elite, boss) in state["quests"] and turns into
# its finished version (`becomes`, a relic never offered at random) for the rest of the run at the last one.
const QUEST_GOALS = ["wins", "flawless", "elite", "boss"]

func _quest_relics(flawless, won_type):
	var relics = state.get("relics", [])
	for i in range(relics.size()):
		var src = db.ability_source(relics[i])
		var q = src.get("quest", {}) if src != null else {}
		if typeof(q) != TYPE_DICTIONARY or q.is_empty():
			continue
		var goal = str(q.get("goal", "wins"))
		var met = goal == "wins" or (goal == "flawless" and flawless) or (goal == won_type)
		if not met:
			continue
		if typeof(state.get("quests")) != TYPE_DICTIONARY:
			state["quests"] = {}
		var n = int(state["quests"].get(relics[i], 0)) + 1
		state["quests"][relics[i]] = n
		var into = str(q.get("becomes", ""))
		if n >= int(q.get("count", 1)) and db.relics.has(into):
			# A levelled quest relic keeps its level on the finished version.
			if RelicRanks.rank_of(relics[i]) > 1:
				into = RelicRanks.ranked_id(into, RelicRanks.rank_of(relics[i]))
			_log("Quest done: %s becomes %s" % [src["name"], db.relics[RelicRanks.base_of(into)]["name"]])
			state["quests"].erase(relics[i])
			relics[i] = into

# How far a quest relic has come: [done, needed], or [] for a relic with no quest.
func quest_progress(relic_id):
	var src = db.ability_source(relic_id)
	var q = src.get("quest", {}) if src != null else {}
	if typeof(q) != TYPE_DICTIONARY or q.is_empty():
		return []
	var done = int(state.get("quests", {}).get(relic_id, 0)) if typeof(state.get("quests")) == TYPE_DICTIONARY else 0
	return [done, int(q.get("count", 1))]

# Pick-time and after-battle bonuses of powers ({gold, heal, max_nexus, rerolls, revives, regen, vision}).
func _power_bonus(b):
	var gold = int(b.get("gold", 0))
	if gold > 0:
		state["gold"] += gold
		state["stats"]["gold_earned"] += gold
	if b.has("max_nexus"):
		state["max_nexus"] += int(b["max_nexus"])
		state["nexus"] += int(b["max_nexus"])
	if b.has("heal"):
		heal_nexus(int(b["heal"]))
	if b.has("rerolls"):
		state["rerolls"] = int(state.get("rerolls", 0)) + int(b["rerolls"])
	if b.has("revives"):
		state["revives"] = int(state.get("revives", 0)) + int(b["revives"])
	if b.has("regen"):   # run pacing: Nexus health healed after every battle won
		state["regen"] = max(0, int(state.get("regen", 0)) + int(b["regen"]))
	if b.has("vision"):   # map fog: how many more steps ahead you see (src/adventure/map_fog.gd)
		state["vision"] = max(0, int(state.get("vision", 0)) + int(b["vision"]))

# ---------- upgrade stops ----------
# Up to `count` different cards from the deck, each with `versions` different upgrade items that fit it
# ({"item": the first version, "items": every version, "index", "card"}). The player picks a card and one of its
# versions (choose_upgrade); choose_reward(i) takes the first version. An upgrade reward or shop can set "versions"
# (1 to 3; default UPGRADE_VERSIONS). A card with fewer fitting upgrades offers what it has.
const UPGRADE_VERSIONS = 2

func _roll_upgrade_offers(count, pool_name, versions = UPGRADE_VERSIONS):
	var ups = _pool("upgrade", pool_name).filter(func(id): return db.items.has(id))
	var cards = []
	var seen = {}
	for i in range(state["deck"].size()):
		var id = state["deck"][i]
		if seen.has(db.base_of(id)):
			continue
		var fits = ups.filter(func(u): return db.why_no_item(id, u) == "" and not (int(db.items[u].get("cost", 0)) < 0 and int(db.cards[db.base_of(id)]["cost"]) <= 0))
		if fits.is_empty():
			continue
		seen[db.base_of(id)] = true
		cards.append({"index": i, "fits": fits})
	rng.shuffle(cards)
	var out = []
	for c in cards.slice(0, count):
		var fits = c["fits"].duplicate()
		var picks = []
		for k in range(clamp(int(versions), 1, 3)):
			if fits.is_empty():
				break
			var item = fits[rng.next_int(fits.size())]
			fits.erase(item)
			picks.append(item)
		out.append({"item": picks[0], "items": picks, "index": c["index"], "card": state["deck"][c["index"]]})
	return out

# The versions an upgrade offer holds (old saves have only "item").
static func upgrade_versions(offer) -> Array:
	return offer.get("items", [offer.get("item", "")])

# Picks the card of upgrade option `index` with its version `version` (0 = first).
func choose_upgrade(index, version):
	if state["status"] != "reward" or state["offer"].get("kind", "") != "upgrade":
		return false
	var opts = state["offer"]["options"]
	if index < 0 or index >= opts.size():
		return false
	var versions = upgrade_versions(opts[index])
	if version < 0 or version >= versions.size():
		return false
	opts[index]["item"] = versions[version]
	return choose_reward(index)

# ---------- card removal stops ----------
# The card of a champion the run is about: it never leaves the deck.
func is_lead_card(id) -> bool:
	var base = db.base_of(id)
	return base == state["champion"] or PairRun.champions(state).any(func(c): return str(db.champions[c]["card"]) == base)

# Removes cards from the deck for free (the node's "removals", default 1). The champion cannot be removed and
# the deck keeps at least MIN_DECK cards.
func why_cannot_purge(deck_index):
	if state["status"] != "removal":
		return "You are not at a removal stop."
	if int(state["offer"].get("left", 0)) <= 0:
		return "No removals left here."
	if deck_index < 0 or deck_index >= state["deck"].size():
		return "No such card."
	if is_lead_card(state["deck"][deck_index]):
		return "Your champion cannot be removed."
	if is_treasure(state["deck"][deck_index]):
		return "Your treasure stays with you all adventure."
	if state["deck"].size() <= MIN_DECK:
		return "Your deck must keep at least %d cards." % MIN_DECK
	return ""

func purge_card(deck_index):
	if why_cannot_purge(deck_index) != "":
		return false
	_log("Removed card: " + db.cards[state["deck"][deck_index]]["name"])
	state["deck"].remove_at(deck_index)
	state["stats"]["cards_removed"] += 1
	state["offer"]["left"] = int(state["offer"]["left"]) - 1
	state["offer"]["removed"] = int(state["offer"].get("removed", 0)) + 1
	if int(state["offer"]["left"]) <= 0:
		_finish_node()
	return true

func _rarity(kind, id):
	if kind == "item":
		return db.items[id].get("rarity", "common")
	return db.ability_source(id).get("rarity", "common")

# Item offers are pairs: an item and the deck card it would go on ({"item", "index", "card"}).
# Each offer picks a different card where it can (an item that fits only cards already offered is passed over while
# another item fits a fresh card), and only items that fit some card in the deck.
# target "champion" offers only items for the run's champion cards (yours and your supports'); the first offer goes on
# your own champion whenever an item fits it (2026-12-09, Thomas: these stops nearly always offered the support's card;
# a random card of 1 + supports champions gave the main champion 1 offer in 2-3, and none once its card was full).
# With a pair of champions the second offer goes on the second one in the same way.
func _roll_item_offers(count, pool_name, target = ""):
	var weights = adventure().get("power_weights", {"common": 6, "rare": 3, "epic": 1, "legendary": 1})
	var candidates = []
	for id in _pool("item", pool_name):
		if db.items.has(id) and item_offered(id) and why_no_item_offer(id) == "" and not item_targets(id, target).is_empty():
			candidates.append(id)
	var out = []
	var used_cards = []
	var own_cards = [str(state.get("champion", ""))] if target == "champion" else []
	if target == "champion" and PairRun.on(state):
		own_cards = PairRun.champions(state).map(func(c): return str(db.champions[c]["card"]))
	while out.size() < count and not candidates.is_empty():
		var main_card = own_cards[out.size()] if out.size() < own_cards.size() else ""
		var lean = main_card != ""
		var on_main = candidates.filter(func(id): return _main_target(id, target, main_card) >= 0) if lean else []
		var pick = _weighted_item(on_main if not on_main.is_empty() else candidates, weights)
		candidates.erase(pick)
		var targets = item_targets(pick, target)
		var fresh = targets.filter(func(i): return not used_cards.has(db.base_of(state["deck"][i])))
		if fresh.is_empty() and on_main.is_empty() and candidates.any(func(id): return _has_fresh_target(id, target, used_cards)):
			continue   # it fits only cards already offered (an item for big cards and one big card): offer another item
		var pool = fresh if not fresh.is_empty() else targets
		var index = _main_target(pick, target, main_card) if not on_main.is_empty() else pool[rng.next_int(pool.size())]
		used_cards.append(db.base_of(state["deck"][index]))
		out.append({"item": pick, "index": index, "card": state["deck"][index]})
	return out

func _has_fresh_target(item_id, target, used_cards) -> bool:
	for i in item_targets(item_id, target):
		if not used_cards.has(db.base_of(state["deck"][i])):
			return true
	return false

# The deck position of the main champion's card among the item's targets (-1 when it cannot take the item).
func _main_target(item_id, target, main_card) -> int:
	for i in item_targets(item_id, target):
		if db.base_of(state["deck"][i]) == main_card:
			return i
	return -1

# Deck positions that can take this item (one per distinct card, first copy).
func item_targets(item_id, target = ""):
	var out = []
	var seen = {}
	for i in range(state["deck"].size()):
		var id = state["deck"][i]
		if seen.has(id):
			continue
		seen[id] = true
		if target == "champion" and not db.cards.get(db.base_of(id), {}).get("champion", false):
			continue
		# Power dials (items_per_card): on the lower steps a card takes at most this many items.
		var cap = dial_rule("items_per_card")
		if cap != null and db.counted_items(id).size() >= int(cap):
			continue
		if db.why_no_item(id, item_id) == "":
			out.append(i)
	return out

# Puts an item on the card at deck_index. `expected` guards against the deck having changed since the offer.
# The smith of your stronghold (start bonus "champion_item" = a rarity): the champion sets out with a random item of that
# rarity, the same for the same run seed.
func _champion_gift(rarity):
	var at = deck_index_of(state["champion"])
	if at < 0:
		return
	var fits = _pool("item", "").filter(func(i): return db.items.has(i) and str(db.items[i].get("rarity", "")) == rarity and item_offered(i) \
		and why_no_item_offer(i) == "" and db.why_no_item(state["deck"][at], i) == "")
	if fits.is_empty():
		return
	fits.sort()
	var item = fits[Rng.new(hash("%d|smith" % int(state["seed"])) & 0x7fffffff | 1).next_int(fits.size())]
	if _apply_item(at, item):
		state["smith_item"] = item

func _apply_item(deck_index, item_id, expected = ""):
	if expected != "" and (deck_index >= state["deck"].size() or state["deck"][deck_index] != expected):
		deck_index = deck_index_of(expected)
	if deck_index < 0 or deck_index >= state["deck"].size():
		return false
	var old = state["deck"][deck_index]
	var id = db.with_item(old, item_id)
	if id == "":
		return false
	state["deck"][deck_index] = id
	# Items go on every copy of that card (reward profile "item_scope", "all_copies" by default since 2026-12-06,
	# Thomas: "every copy of same card in your deck should get the items"); "card" keeps them on one copy.
	if items_on_all_copies():
		_spread_items(deck_index)
	state["stats"]["items_added"] = int(state["stats"].get("items_added", 0)) + 1
	_log("Item: %s on %s" % [db.items[item_id]["name"], db.cards[id]["name"]])
	return true

var _versions = UPGRADE_VERSIONS   # upgrade versions for the roll in progress (reward/offer "versions")

func _roll_choices(kind, count, pool_name, exclude = [], min_rarity = "", target = ""):
	if kind == "upgrade":
		var seen_cards = exclude.map(func(o): return o["card"])
		var ups = _roll_upgrade_offers(count + exclude.size(), pool_name, _versions)
		var fresh = ups.filter(func(o): return not seen_cards.has(o["card"]))
		return fresh.slice(0, count)
	if kind == "loot":
		return _roll_loot(count, exclude)
	if kind == Heist.OFFER:
		return Heist.offer(self)
	if kind == "ultimate":
		return Heroics.upgrade_offer(champion_entry(), state.get("ult_ups", []), int(state.get("seed", 0)))
	if kind == "item":
		var offers = _roll_item_offers(count + exclude.size(), pool_name, target)
		var seen = exclude.map(func(o): return o["item"])
		var kept = offers.filter(func(o): return not seen.has(o["item"]))
		return kept.slice(0, count)
	var candidates = []
	var source = _support_candidates(pool_name) if kind == "champion" else _pool(kind, pool_name)
	# A legendary relic offer draws from every universal legendary; other relic offers never hold one.
	var legendary_offer = kind == "relic" and min_rarity == "legendary"
	if legendary_offer:
		source = legendary_relics()
	for id in source:
		if exclude.has(id):
			continue
		if kind == "power" and db.powers.has(id) and why_no_power(id) == "already held":
			# Escalating versions (power direction 5): a held power comes back as its stronger II version.
			var ii = power_ii(id)
			if ii != "" and not exclude.has(ii) and why_no_power(ii) == "":
				id = ii
		if kind == "power" and (not db.powers.has(id) or why_no_power(id) != ""):
			continue
		if kind == "relic" and (not db.relics.has(id) or state["relics_found"].has(id) or why_no_relic(id) != ""):
			continue
		if kind == "relic" and not legendary_offer and is_legendary_relic(id):
			continue
		if min_rarity != "" and kind in ["power", "relic"] and RARITY_RANK.get(power_rarity(id) if kind == "power" else db.ability_source(id).get("rarity", "common"), 0) < RARITY_RANK.get(min_rarity, 0):
			continue
		if kind == "power" and state.has("comeback_rarity") and power_rarity(id) != state["comeback_rarity"]:
			continue
		candidates.append(id)
	var out = []
	if kind in ["power", "relic"]:
		# Rarity weights let rarer powers and relics appear less often.
		var weights = adventure().get("power_weights", {"common": 6, "rare": 3, "epic": 1, "legendary": 1})
		candidates = candidates.filter(func(id): return power_weight(id, weights) > 0)
		var leans = power_leans(candidates, count) if kind == "power" else []
		while out.size() < count and not candidates.is_empty():
			var pool = candidates
			if out.size() < leans.size() and leans[out.size()] != "":
				var lean = leans[out.size()]
				var narrowed = candidates.filter(func(id): return power_fits(id, lean))
				if not narrowed.is_empty():
					pool = narrowed
			var total = 0
			for id in pool:
				total += _offer_weight(kind, id, weights)
			var roll = rng.next_int(max(1, total))
			for id in pool:
				roll -= _offer_weight(kind, id, weights)
				if roll < 0:
					out.append(id)
					candidates.erase(id)
					break
	else:
		rng.shuffle(candidates)
		out = candidates.slice(0, count)
		if kind == "champion":
			out = _favour_support_synergy(candidates, count)
		if kind == "card":
			out = _favour_regions(candidates, count)
			# A champion's own cards: with `champion_card_chance` percent (adventure setting, default 50) one card of
			# the offer is one of them, when the offer has none yet.
			var own = champion_cards_in(candidates)
			if not own.is_empty() and not out.is_empty() and champion_cards_in(out).is_empty() \
					and rng.next_int(100) < int(adventure().get("champion_card_chance", 50)):
				out[out.size() - 1] = own[rng.next_int(own.size())]
			# A Treasury card (boss loot claimed in an earlier run) may take the last slot.
			var t = _treasury_pick(exclude + out) if not state.get("treasury", []).is_empty() else ""
			if t != "" and not out.is_empty():
				out[out.size() - 1] = t
	return out

# ---------- regions ----------
# The regions of the run's champions (the main champion and its supports), as the card library names them.
func run_regions():
	var out = []
	var ids = [state.get("champion_id", "")]
	ids.append_array(state.get("supports", []))
	for cid in ids:
		if db.champions.has(cid):
			var r = CardLibrary.clean_region(db.champions[cid].get("region", ""))
			if r != "" and not out.has(r):
				out.append(r)
	return out

func region_of(card_id):
	if _library == null:
		_library = CardLibrary.new(db)
	return _library.region_of(card_id)

# Card offers favour the run's regions and synergy buckets. Up to `regional_offers` cards of each offer (adventure
# setting, default 2) come from the champions' regions and up to `synergy_offers` (default 2) fit one of the run's
# synergy buckets (run_synergies); cards that do both come first, so a 3-card offer usually holds 2 fitting cards
# from home and one wild card. When the two quotas don't both fit, the regional one is kept. `shuffled` is
# already in random order.
func _favour_regions(shuffled, count):
	var want_region = int(adventure().get("regional_offers", 2))
	var regions = run_regions()
	if regions.is_empty():
		want_region = 0
	var want_syn = int(adventure().get("synergy_offers", 2))
	var buckets = run_synergies()
	if buckets.is_empty():
		want_syn = 0
	want_region = clampi(want_region, 0, count)
	want_syn = clampi(want_syn, 0, count)
	if want_region == 0 and want_syn == 0:
		return shuffled.slice(0, count)
	var home = {}
	var fit = {}
	var mains = run_main_synergies()
	for id in shuffled:
		home[id] = want_region > 0 and regions.has(region_of(id))
		fit[id] = want_syn > 0 and Synergies.fits(db, id, buckets)
	# The first fitting card is one that fits a champion's main bucket when there is one; the next may fit any.
	var main_fit = {}
	for id in shuffled:
		main_fit[id] = fit[id] and Synergies.fits(db, id, mains)
	var out = []
	var tally = func(table): return out.filter(func(x): return table[x]).size()
	var picks = func(need_home):
		var wants_main = tally.call(main_fit) == 0
		var order = []
		for pass_main in ([true, false] if wants_main else [false]):
			for id in shuffled:
				if fit[id] and (main_fit[id] or not pass_main) and (home[id] or not need_home) and not out.has(id) and not order.has(id):
					order.append(id)
		return order
	# 1. cards that are from home and fit the run's synergies
	while tally.call(fit) < want_syn and tally.call(home) < want_region:
		var next = picks.call(true)
		if next.is_empty():
			break
		out.append(next[0])
	# 2. more fitting cards, leaving room for the regional quota
	while tally.call(fit) < want_syn and count - out.size() > max(0, want_region - tally.call(home)):
		var next = picks.call(false)
		if next.is_empty():
			break
		out.append(next[0])
	# 3. the rest of the regional quota, then anything
	for id in shuffled:
		if tally.call(home) >= want_region or out.size() >= count:
			break
		if home[id] and not out.has(id):
			out.append(id)
	for id in shuffled:
		if out.size() >= count:
			break
		if not out.has(id):
			out.append(id)
	return out

# ---------- synergy buckets ----------
# What the run's star set plays towards ("" for a champion's own set): it leads the run's buckets.
func set_focus() -> String:
	var focus = str(state.get("star_set", {}).get("focus", ""))
	return focus if db.synergies.has(focus) else ""

# The synergy buckets of the run's champion (and the double-mode second champion), main bucket first.
func run_synergies():
	var out = [set_focus()] if set_focus() != "" else []
	var other = str(state.get("star_set2", {}).get("focus", ""))   # what a second champion's star set plays towards
	if db.synergies.has(other) and not out.has(other):
		out.append(other)
	for cid in [state.get("champion_id", ""), state.get("second_champion", "")]:
		if cid != "" and db.champions.has(cid):
			for sid in Synergies.of_champion(db, cid):
				if not out.has(sid):
					out.append(sid)
	return out

# The main (first) bucket of the run's champion and of the double-mode second champion.
func run_main_synergies():
	var out = [set_focus()] if set_focus() != "" else []
	for cid in [state.get("champion_id", "") if out.is_empty() else "", state.get("second_champion", "")]:
		if cid != "" and db.champions.has(cid):
			var own = Synergies.of_champion(db, cid)
			if not own.is_empty() and not out.has(own[0]):
				out.append(own[0])
	return out

# Does an offered card fit the run's synergy buckets? (reward and shop screens mark it)
func card_fits_run(card_id):
	return Synergies.fits(db, card_id, run_synergies())

# The run's buckets a support champion shares (reward screen shows them).
func support_fit(champ_id):
	var mine = run_synergies()
	return Synergies.of_champion(db, champ_id).filter(func(s): return mine.has(s))

# Support champion offers favour champions that share a synergy bucket with the run's champion: up to
# `support_synergy_offers` (adventure setting, default 2) of each offer, the rest from anyone. Champions whose
# main bucket is one of the run's buckets go first.
func _favour_support_synergy(shuffled, count):
	var wanted = clampi(int(adventure().get("support_synergy_offers", 2)), 0, count)
	if wanted == 0 or run_synergies().is_empty():
		return shuffled.slice(0, count)
	var mine = run_synergies()
	var out = []
	for main_only in [true, false]:
		for id in shuffled:
			if out.size() >= wanted:
				break
			var theirs = Synergies.of_champion(db, id)
			if out.has(id) or theirs.is_empty():
				continue
			if (main_only and mine.has(theirs[0])) or (not main_only and not support_fit(id).is_empty()):
				out.append(id)
	for id in shuffled:
		if out.size() >= count:
			break
		if not out.has(id):
			out.append(id)
	return out

# ---------- champion-fit power offers ----------
# Thomas (2026-12-07): powers sorted around each champion, with a random chance of "rubbish" ones, and a setting
# for the odds. Each power offer leans its first slot towards a "plan" power (one that names the champion's own
# tokens, counters, subtypes, special keywords or triggers: tools/power_fit.py -> assets/power_fit.json), its
# second slot towards a "style" power (one of the run's synergy buckets), and leaves the rest to the normal weighted
# roll. A lean that finds nothing falls back to the roll. Setting power_offers (main sets offer_style):
# "wild" leans rarely, "mixed" (default) half the time, "focused" mostly.
const OFFER_STYLES = {"wild": [25, 25], "mixed": [50, 50], "focused": [85, 70]}
const PLAN_MIN = 3        # fewer plan powers than this on offer: the plan slot takes main-bucket powers too
const POWER_FIT_FILE = "res://assets/power_fit.json"
static var _power_fit = null
var offer_style = "mixed"

# The lean of each slot of a power offer ("plan", "style" or "" for an open roll); rolls use the run's rng.
func power_leans(candidates, count) -> Array:
	var odds = OFFER_STYLES.get(offer_style, OFFER_STYLES["mixed"])
	var out = []
	for i in range(count):
		if i < odds.size():
			var lean = ["plan", "style"][i]
			out.append(lean if rng.next_int(100) < int(odds[i]) else "")
		else:
			out.append("")
	if out.has("plan") and candidates.filter(func(id): return plan_powers().has(id)).size() < PLAN_MIN:
		out[out.find("plan")] = "plan+"
	return out

func power_fits(id, lean) -> bool:
	if lean == "plan":
		return plan_powers().has(id)
	if lean == "plan+":
		return plan_powers().has(id) or _power_in(id, run_main_synergies())
	if lean == "style":
		return _power_in(id, run_synergies()) or _power_synergy_met(id)
	return true

func _power_in(id, buckets) -> bool:
	var own = db.ability_source(id).get("synergies", [])
	return typeof(own) == TYPE_ARRAY and own.any(func(b): return buckets.has(b))

func _power_synergy_met(id) -> bool:
	var syn = db.ability_source(id).get("synergy", {})
	return not syn.is_empty() and deck_tag_count(syn.get("deck", "")) >= int(syn.get("at_least", 1))

# Universal powers that fit the plan of the run's champions (main, double-mode second and supports).
var _plan_cache = {}
func plan_powers() -> Dictionary:
	var key = ",".join(PackedStringArray(run_champions()))
	if not _plan_cache.has(key):
		var table = power_fit_table()
		var out = {}
		for cid in run_champions():
			for pid in table.get(cid, []):
				out[pid] = true
		_plan_cache = {key: out}
	return _plan_cache[key]

static func power_fit_table() -> Dictionary:
	if _power_fit == null:
		_power_fit = {}
		var f = FileAccess.open(POWER_FIT_FILE, FileAccess.READ)
		if f != null:
			var data = JSON.parse_string(f.get_as_text())
			if typeof(data) == TYPE_DICTIONARY and typeof(data.get("plan")) == TYPE_DICTIONARY:
				_power_fit = data["plan"]
	return _power_fit

# Relics keep plain rarity weights; powers add their own weight and synergy (scaled the same way).
func _offer_weight(kind, id, weights):
	if kind in ["power", "relic"]:
		return power_weight(id, weights)
	return int(weights.get(db.ability_source(id).get("rarity", "common"), 1)) * 100

# Relic offer rules (the same fields as powers): "champions"/"champion" (only for those champions), "requires"
# [{deck: tag, at_least}] (the deck must hold enough cards with the tag, e.g. a pack keyword), "weight" and "synergy"
# {deck: tag, at_least, times} (offered more often when the deck fits). Returns "" when the relic may be offered.
func why_no_relic(id):
	var r = db.relics.get(id)
	if r == null:
		return "unknown relic"
	var champs = r.get("champions", [])
	if r.has("champion") and str(r["champion"]) != "":
		champs = champs + [r["champion"]]
	if not champs.is_empty():
		var mine = run_champions()
		if not champs.any(func(c): return mine.has(c)):
			return "for another champion"
	for q in r.get("requires", []):
		if q.has("deck") and deck_tag_count(q["deck"]) < int(q.get("at_least", 1)):
			return "needs %d %s cards in your deck" % [int(q.get("at_least", 1)), q["deck"]]
	return ""

# index -1 skips the reward.
func choose_reward(index):
	if state["status"] != "reward":
		return false
	var offer = state["offer"]
	if index >= offer["options"].size():
		return false
	_count_power_offer(offer)
	RoadRival.left_behind(state, RoadRival.others(offer, index))
	if index >= 0:
		var id = offer["options"][index]
		if offer["kind"] == "card":
			for copy in range(card_copies(id)):
				# a Gilded offer (src/adventure/gilded.gd) makes the first copy the gold one
				_add_card(id, [offer_unit_item(id)] + ([Gilded.offer_item(self, id)] if copy == 0 else []))
			if db.cards[id].get("loot", false):
				_claim_loot(id)
		elif offer["kind"] == "loot":
			_claim_loot(id)   # into the Treasure Vault for good (Progression.apply_run), not into this run's deck
			_log("Treasure won: " + db.cards[id]["name"])
		elif offer["kind"] == Heist.OFFER:
			Heist.take(self, id)
		elif offer["kind"] == "ultimate":
			state["ult_ups"] = state.get("ult_ups", []) + [id]
			_log("Ultimate grown: " + str(Heroics.upgrade(id).get("name", id)))
		elif offer["kind"] == "champion":
			_add_support(id, int(offer.get("copies", 2)), offer.get("support_items", {}).get(id, []))
		elif offer["kind"] in ["item", "upgrade"]:
			_apply_item(int(id["index"]), id["item"], id["card"])
		elif offer["kind"] == "relic":
			state["relics_found"].append(id)
			_log("Found relic: " + db.relics[id]["name"])
			RunStory.note(state, "relic", {"name": db.relics[id]["name"], "text": str(db.relics[id].get("text", ""))}, "relic:" + str(id))
		else:
			_add_power(id)
	_after_offer(offer)
	return true

# Power offers met, taken or not (enemy rules 8 grows enemies on these, never on the rewards you took).
# An elite's spoils count less (engagement round 11: RunPressure.elite_offer_count).
func _count_power_offer(offer):
	if offer.get("kind", "") == "power" and str(offer.get("pool", "")) != Oaths.POOL:
		var elite = current_node() != null and str(current_node().get("type", "")) == "elite"
		var add = RunPressure.elite_offer_count(self) if elite else 1.0
		state["stats"]["power_offers"] = float(state["stats"].get("power_offers", 0)) + add

# A chained reward ("then") opens the next choice of the same stop; without one the stop is done.
func _after_offer(offer):
	if typeof(offer.get("then")) == TYPE_DICTIONARY:
		_grant(offer["then"])
		return
	_finish_node()

# ---------- recruit your enemies (src/adventure/recruits.gd) ----------
# The beaten elite joins your deck in place of the loot on offer.
func recruit_elite() -> bool:
	var r = Recruits.offered(self)
	if r.is_empty() or not db.materialize(r["card"]):
		return false
	var offer = state["offer"]
	_count_power_offer(offer)
	RoadRival.left_behind(state, RoadRival.others(offer, -1))   # the rival may pick up its loot (src/adventure/road_rival.gd)
	var id = _join_deck(r["card"])
	state["stats"]["cards_added"] += 1
	state["stats"]["recruited"] = int(state["stats"].get("recruited", 0)) + 1
	state["recruits"] = state.get("recruits", []) + [{"unit": r["unit"], "card": id, "name": r["name"], "power": r["power"]}]
	RunStory.note(state, "recruit", {"name": db.cards[id]["name"]}, "card:" + str(r["unit"]))
	_log("Recruited: %s of %s" % [db.cards[id]["name"], r["name"]])
	_after_offer(offer)
	return true

# Its loot instead: the reward choice goes on as usual.
func leave_recruit():
	state.get("offer", {}).erase("recruit")

# Card rewards and shop cards add this many copies (Thomas, 2026-12-06: the 20-card starting decks ran out of cards in
# long fights, "try adding more cards ... like 2 copies"). Boss loot stays a single legendary copy.
const CARD_COPIES = 2

func card_copies(card_id) -> int:
	return 1 if db.cards.get(card_id, {}).get("loot", false) else CARD_COPIES

# `extra_items`: items the card arrives with (a unit's reward item, see roll_unit_item).
func _add_card(card_id, extra_items = []):
	_join_deck(card_id, extra_items)
	state["stats"]["cards_added"] += 1
	_log("Added card: " + db.cards[db.base_of(card_id)]["name"])

# Puts a card into the deck as it arrives (arriving_card) and, with items on every copy, gives the copies already
# there the items it brought. Returns the deck id it joined as.
func _join_deck(card_id, extra_items = []):
	var inherited = deck_items(db.base_of(card_id)).size() if items_on_all_copies() else 0
	var id = arriving_card(card_id, extra_items)
	var gained = db.items_on(id).size() - db.items_on(card_id).size() - inherited
	if gained > 0:
		state["stats"]["items_added"] = int(state["stats"].get("items_added", 0)) + gained
	state["deck"].append(id)
	if items_on_all_copies():
		_spread_items(state["deck"].size() - 1)
	return id

# A card as it joins the deck: with items on every copy it first takes the items its copies already wear (the
# starting deck's level and star items, items found earlier), then `extra_items` (the reward item of a unit) and the
# items the run's bonus stars put on cards of their bucket (state "acquire_items"). Items that do not fit are skipped.
func arriving_card(card_id, extra_items = []) -> String:
	var id = card_id
	if items_on_all_copies():
		for it in deck_items(db.base_of(card_id)):
			id = _with_item_or_same(id, it)
	for it in extra_items:
		if str(it) != "":
			id = _with_item_or_same(id, str(it))
	return _star_item_card(id)

func _with_item_or_same(card_id, item_id):
	if not db.items.has(item_id) or db.why_no_item(card_id, item_id) != "":
		return card_id
	var with = db.with_item(card_id, item_id)
	return with if with != "" else card_id

# A gained card with the items the run's bonus stars put on cards of their bucket (state "acquire_items").
func _star_item_card(card_id):
	var entries = state.get("acquire_items", [])
	if entries.is_empty():
		return card_id
	return StarEffects.on_acquire(db, card_id, entries)

# Items on one card go on every copy (reward profile "item_scope"; the default is "all_copies").
func items_on_all_copies() -> bool:
	# Power dials (item_scope "card"): on the lowest step a new item goes on the one copy you picked.
	return str(dial_rule("item_scope", state.get("item_scope", "all_copies"))) == "all_copies"

# The items the deck's copies of a card wear: those of the copy with the most items (first such copy). Trader
# burdens stay on the copy that came with one.
func deck_items(base_id) -> Array:
	var best = []
	for id in state.get("deck", []):
		if db.base_of(id) != base_id:
			continue
		var list = db.items_on(id).filter(func(it): return _follows_copies(it, base_id))
		if list.size() > best.size():
			best = list
	return best

func _follows_copies(item_id, base_id = "") -> bool:
	# A card fused in at the camp stays with the copies that were fused; a champion's later copies take it too.
	if Fusion.is_item(item_id):
		return db.cards.get(base_id, {}).get("champion", false)
	# Trader burdens, the Gilded foil (src/adventure/gilded.gd) and a recruited elite's power stay on their own copy.
	if Recruits.is_recruit(item_id):
		return false
	return not str(db.items.get(item_id, {}).get("archetype", "")) in ["burden", Gilded.ARCHETYPE]

# Gives every other copy of the card at deck_index the items it wears that they lack (where they fit).
func _spread_items(deck_index):
	var deck = state["deck"]
	var source = deck[deck_index]
	var base = db.base_of(source)
	for i in range(deck.size()):
		if i == deck_index or db.base_of(deck[i]) != base or deck[i] == source:
			continue
		var id = deck[i]
		for it in db.items_on(source):
			if not db.items_on(id).has(it) and _follows_copies(it, base):
				id = _with_item_or_same(id, it)
		deck[i] = id

# Where a card sits in the deck: the exact id, else (items on every copy) a copy of the same card, else -1.
func deck_index_of(card_id) -> int:
	var at = state["deck"].find(card_id)
	if at >= 0 or not items_on_all_copies():
		return at
	var base = db.base_of(card_id)
	for i in range(state["deck"].size()):
		if db.base_of(state["deck"][i]) == base:
			return i
	return -1

# ---------- reward units come armed (Thomas, 2026-12-06) ----------
# A unit offered as a card reward, boss loot or a shop ware arrives with one random card item of its own rarity
# (common card -> common item, rare -> rare, ...; the nearest rarity below, then above, when none of its own fits).
# Items follow the item offer rules (never upgrade/burden/bonus-star/signature items, champion-only items only in
# that champion's runs, synergy weights). Rolled from a hash of the run seed, the stop and the card, so offers keep
# the run's own random stream untouched. "" when the card is not a unit or no item fits.
func roll_unit_item(card_id, salt = "") -> String:
	var c = db.cards.get(card_id, {})
	if c.get("type", "") != "unit" or c.get("champion", false):
		return ""
	var fits = []
	# A champion can name the items its runs' units arrive with (champion field unit_items: Hinako's Devotee's Charm).
	var gifts = db.champions.get(str(state.get("champion_id", "")), {}).get("unit_items", [])
	if gifts.is_empty() and PairRun.on(state):
		gifts = db.champions.get(str(state["second_champion"]), {}).get("unit_items", [])
	for i in gifts:
		if db.items.has(i) and db.why_no_item(card_id, i) == "":
			fits.append(i)
	if fits.is_empty():
		for i in _pool("item", ""):
			if db.items.has(i) and item_offered(i) and why_no_item_offer(i) == "" and db.why_no_item(card_id, i) == "":
				fits.append(i)
	if fits.is_empty():
		return ""
	var want = int(RARITY_RANK.get(str(c.get("rarity", "common")), 0))
	# Power dials (unit_item_rarity): on the lower steps only units of this rarity or above arrive with an item.
	var floor_rarity = dial_rule("unit_item_rarity")
	if floor_rarity != null and want < int(RARITY_RANK.get(str(floor_rarity), 0)):
		return ""
	var order = [want]
	for r in range(want - 1, -1, -1):
		order.append(r)
	for r in range(want + 1, RARITY_RANK.size()):
		order.append(r)
	var roll = Rng.new(hash("%d|%d|%s|%s|%s|unit_item" % [int(state.get("seed", 0)), int(state.get("floor", 1)),
		str(state.get("node", "")), str(salt), str(card_id)]) & 0x7fffffff | 1)
	var flat = {"common": 1, "rare": 1, "epic": 1, "legendary": 1}
	for r in order:
		var tier = fits.filter(func(i): return int(RARITY_RANK.get(str(db.items[i].get("rarity", "common")), 0)) == r)
		if tier.is_empty():
			continue
		var total = 0
		for i in tier:
			total += item_weight(i, flat)
		var pick = roll.next_int(max(1, total))
		for i in tier:
			pick -= item_weight(i, flat)
			if pick < 0:
				return i
		return tier[0]
	return ""

# {card id: item id} for the units among offered cards.
func _roll_unit_items(card_ids, salt = "") -> Dictionary:
	var out = {}
	for id in card_ids:
		var it = roll_unit_item(id, salt)
		if it != "":
			out[id] = it
	return out

# The item an offered card of the open reward arrives with ("" when none).
func offer_unit_item(card_id) -> String:
	return str(state.get("offer", {}).get("unit_items", {}).get(card_id, ""))

func perk(name) -> int:
	return StarEffects.perk(state.get("perks", {}), name)

# ---------- escalating versions (2026-12-07, Thomas's power direction 5) ----------
# A universal power you already hold (one copy allowed) can be offered again as its II version: the Bronze prestige
# build of it (Prestige.build_power, tier POWER_II_TIER: numbers that help you doubled, draws and made cards kept),
# named "<name> II". Taking it replaces the held power. Powers whose II would be the same (no number to grow) have none.
const POWER_II_TIER = 1
const POWER_II_TIMES = 0.5   # offer weight of a II version against its base power's
func is_power_ii(id) -> bool:
	return Prestige.is_tiered(id) and Prestige.tier_of(id) == POWER_II_TIER and db.powers.has(Prestige.base_of(id)) \
		and db.powers[Prestige.base_of(id)].get("universal", false)

func power_ii(id) -> String:
	var base = db.powers.get(id)
	if base == null or not base.get("universal", false) or int(base.get("stack", 1)) > 1 or Prestige.is_tiered(id):
		return ""
	var ii = Prestige.tiered_id(id, POWER_II_TIER)
	if not Prestige.materialize(db, ii) or not db.powers.has(ii):
		return ""
	if JSON.stringify(db.powers[ii].get("abilities", [])) == JSON.stringify(base.get("abilities", [])) \
			and JSON.stringify(db.powers[ii].get("run", {})) == JSON.stringify(base.get("run", {})):
		return ""
	return ii

func _add_power(power_id):
	var p = db.powers.get(power_id, {})
	if is_power_ii(power_id):
		var at = state["powers"].find(Prestige.base_of(power_id))
		if at >= 0 and power_copies(power_id) == 0:
			state["powers"][at] = power_id
			state["stats"]["powers_gained"] += 1
			_log("Power grew: " + p.get("name", power_id))
		return
	if power_copies(power_id) >= max(1, int(p.get("stack", 1))):
		return
	state["powers"].append(power_id)
	state["stats"]["powers_gained"] += 1
	var copies = power_copies(power_id)
	_log("Gained power: " + p.get("name", power_id) + ("" if copies < 2 else " (x%d)" % copies))
	if str(p.get("rarity", "")) == "legendary" and copies < 2:
		RunStory.note(state, "power", {"name": str(p.get("name", power_id)), "text": str(p.get("text", ""))}, "power:" + str(power_id))
	_power_bonus(p.get("on_gain", {}))
	Oaths.swear(self, power_id)   # only Oaths (src/adventure/oaths.gd)

# ---------- shop ----------
func _make_shop(cfg, mult = 1.0):
	var items = []
	mult *= 1.0 - perk("shop_discount") / 100.0   # bonus-star perk
	var prices = adventure().get("prices", {}).duplicate()
	if mult != 1.0:
		for k in prices:
			prices[k] = max(1, int(round(float(prices[k]) * mult)))
	for id in _roll_choices("card", int(cfg.get("cards", 3)), cfg.get("card_pool", "")):
		var ware = {"kind": "card", "id": id, "price": _card_price(id, prices), "sold": false}
		var unit_item = roll_unit_item(id, "shop")
		if unit_item != "":
			ware["unit_item"] = unit_item   # units come with an item of their rarity
		var gild = Gilded.roll_offer(self, [id], "shop%d" % items.size())
		if gild.has(id):
			ware["gilded"] = gild[id]   # its first copy comes Gilded (src/adventure/gilded.gd)
		items.append(ware)
	for id in _roll_choices("power", int(cfg.get("powers", 1)), cfg.get("power_pool", "")):
		var rarity = power_rarity(id)
		items.append({"kind": "power", "id": id, "price": int(prices.get("power_" + rarity, 40)), "sold": false})
	if RunPressure.showpiece(self):   # engagement round 29: one big-ticket epic-or-better power (RunPressure.SHOWPIECE_*)
		var shown = items.filter(func(w): return w["kind"] == "power").map(func(w): return w["id"])
		for id in _roll_choices("power", 1, cfg.get("power_pool", ""), shown, "epic"):
			var base = int(prices.get("power_" + power_rarity(id), prices.get("power_epic", 60)))
			items.append({"kind": "power", "id": id, "price": int(round(base * RunPressure.SHOWPIECE_PRICE)), "sold": false, "showpiece": true})
	for offer in _roll_item_offers(int(cfg.get("items", 1)), cfg.get("item_pool", "")):
		var r = _rarity("item", offer["item"])
		items.append({"kind": "item", "id": offer["item"], "index": offer["index"], "card": offer["card"],
			"price": int(prices.get("item_" + r, ITEM_PRICES.get(r, 40))), "sold": false})
	# Upgrade wares (shop "upgrades", default 1): a card from your deck with two upgraded versions to choose from.
	for offer in _roll_upgrade_offers(int(cfg.get("upgrades", 1)), cfg.get("upgrade_pool", ""), int(cfg.get("versions", UPGRADE_VERSIONS))):
		var r = _rarity("item", offer["item"])
		items.append({"kind": "upgrade", "id": offer["item"], "items": offer["items"], "index": offer["index"], "card": offer["card"],
			"price": int(prices.get("upgrade_" + r, int(prices.get("item_" + r, ITEM_PRICES.get(r, 40))) - 5)), "sold": false})
	return {"items": items, "removal_price": int(prices.get("removal", 25)), "removed": false}

func _card_price(card_id, prices):
	return int(prices.get("card_base", 10)) + int(prices.get("card_per_mana", 3)) * int(db.cards[card_id]["cost"])

func why_cannot_buy(index):
	if state["status"] != "shop":
		return "You are not in a shop."
	var items = state["offer"]["items"]
	if index < 0 or index >= items.size():
		return "No such item."
	if items[index]["sold"]:
		return "Already bought."
	if items[index]["kind"] in ["item", "upgrade"] and deck_index_of(items[index]["card"]) < 0:
		return "That card is no longer in your deck."
	if state["gold"] < items[index]["price"]:
		return "Not enough gold."
	return ""

# `version` picks which upgraded version an upgrade ware gives (0 = first).
func buy(index, version = 0):
	if why_cannot_buy(index) != "":
		return false
	var item = state["offer"]["items"][index]
	if item["kind"] == "upgrade" and (version < 0 or version >= upgrade_versions(item).size()):
		return false
	state["gold"] -= item["price"]
	item["sold"] = true
	if item["kind"] == "card":
		for copy in range(card_copies(item["id"])):
			_add_card(item["id"], [str(item.get("unit_item", ""))] + ([str(item.get("gilded", ""))] if copy == 0 else []))
	elif item["kind"] == "item":
		_apply_item(int(item["index"]), item["id"], item["card"])
	elif item["kind"] == "upgrade":
		item["id"] = upgrade_versions(item)[version]
		_apply_item(int(item["index"]), item["id"], item["card"])
	else:
		_add_power(item["id"])
		if item.get("showpiece", false):   # the enemy grows as for a power reward (RunPressure.SHOWPIECE_COUNTS)
			state["stats"]["power_offers"] = float(state["stats"].get("power_offers", 0)) + RunPressure.SHOWPIECE_COUNTS
	return true

# Removes one card from the deck for gold, once per shop. The champion cannot be removed.
func why_cannot_remove(deck_index):
	if state["status"] != "shop":
		return "You are not in a shop."
	if state["offer"]["removed"]:
		return "You already removed a card here."
	if deck_index < 0 or deck_index >= state["deck"].size():
		return "No such card."
	if is_lead_card(state["deck"][deck_index]):
		return "Your champion cannot be removed."
	if is_treasure(state["deck"][deck_index]):
		return "Your treasure stays with you all adventure."
	if state["gold"] < state["offer"]["removal_price"]:
		return "Not enough gold."
	return ""

func remove_card(deck_index):
	if why_cannot_remove(deck_index) != "":
		return false
	state["gold"] -= state["offer"]["removal_price"]
	state["offer"]["removed"] = true
	_log("Removed card: " + db.cards[state["deck"][deck_index]]["name"])
	state["deck"].remove_at(deck_index)
	state["stats"]["cards_removed"] += 1
	return true

func leave():
	if state["status"] not in ["shop", "healer", "removal", "trader"]:
		return false
	if state["status"] == "shop":
		RoadRival.left_behind(state, RoadRival.unsold(state["offer"]))
	_finish_node()
	return true

# ---------- healer ----------
func heal_amount():
	var n = current_node()
	if n == null:
		return 0
	var amount = int(n.get("heal", adventure().get("healer_amount", 8))) + int(state.get("heal_bonus", 0)) + wayfarers().heal_bonus(n)
	# Curse "heal_percent" (Cold Hearths): healers heal less; powers with run heal_percent heal more.
	return max(0, int(round(amount * max(0.0, 1.0 + run_rule("heal_percent") / 100.0))))

# Run pacing (src/adventure/run_pacing.gd): Regen heals after every battle won (not an event's fight), and a
# mid-boss win gives back a share of the Nexus health lost, by the road's star level. Healing rules from curses and
# powers (run heal_percent) apply to both.
func _recover(won_node):
	if won_node == null:
		return
	var scale = max(0.0, 1.0 + run_rule("heal_percent") / 100.0)
	var regen = int(round(int(state.get("regen", 0)) * scale))
	if regen > 0:
		var got = heal_nexus(regen)
		if got > 0:
			_log("Regen: +%d Nexus health" % got)
	if is_midboss(won_node) and not won_node.has("secret"):
		var back = int(round(RunPacing.recovery_amount(adventure(), int(state["nexus"]), int(state["max_nexus"])) * scale))
		var got = heal_nexus(back)
		if got > 0:
			_log("Recovered %d Nexus health after the boss" % got)

func heal_nexus(amount):
	var before = state["nexus"]
	state["nexus"] = min(state["max_nexus"], state["nexus"] + max(0, amount))
	return state["nexus"] - before

# Healer blessing (engagement round 23): runs reached the final boss holding about 85 gold with nothing left to buy,
# and the stop before most final bosses is a healer. A healer also sells one blessing: BLESSING_MAX more max Nexus
# health (healed at once) for blessing_price() gold, so gold kept past the last shop still matters, and a healer
# mid-road weighs a shop's wares against a sturdier Nexus. Not in guided runs.
const BLESSING_MAX = 4
func blessing_price() -> int:
	return 40 + 10 * int(adventure().get("difficulty", 1))

func can_bless() -> bool:
	return state.get("status", "") == "healer" and not state.has("guided") and str(state.get("blessed", "")) != str(state.get("node", "")) \
		and int(state.get("gold", 0)) >= blessing_price()

func buy_blessing() -> bool:
	if not can_bless():
		return false
	var price = blessing_price()
	state["gold"] = int(state["gold"]) - price
	state["max_nexus"] = int(state["max_nexus"]) + BLESSING_MAX
	state["nexus"] = int(state["nexus"]) + BLESSING_MAX
	state["blessed"] = str(state.get("node", ""))
	_log("Blessing: +%d max Nexus for %d gold" % [BLESSING_MAX, price])
	return true

# Train (engagement round 32): with boosted player power you healed most damage back inside the battle (Lifesteal
# and heals), so you reached a healer already at full Nexus 57-86% of the time and the stop asked nothing. A healer
# also lets you TRAIN instead of resting: choose one of TRAIN_OPTIONS card upgrades (like an upgrade stop) and leave
# your Nexus as it is. Hurt, resting and training weigh against each other; full, training is the pick. (Balanced runs
# had no training until the camp of 2026-12-22, when Thomas asked for the choice at every healer.)
const TRAIN_OPTIONS = 2
func can_train() -> bool:
	return state.get("status", "") == "healer" and not state.has("guided")

func train() -> bool:
	if not can_train():
		return false
	_log("Trained instead of resting")
	state["stats"]["trained"] = int(state["stats"].get("trained", 0)) + 1
	_grant({"choose": "upgrade", "count": TRAIN_OPTIONS})
	return true

# Scout (the camp, 2026-12-22): instead of resting, look at the next boss on the road. Its fight starts with
# SCOUT_PERCENT less enemy Nexus health, and the road up to it is out of the fog (MapFog). One boss at a time.
const SCOUT_PERCENT = 20
func scout_target() -> Variant:
	var seen = {}
	var queue = [str(state.get("node", ""))]
	while not queue.is_empty():
		var n = node(queue.pop_front())
		if n == null or seen.has(n["id"]) or is_hidden(n):
			continue
		seen[n["id"]] = true
		if n.get("type", "") == "boss" and not state["completed"].has(n["id"]):
			return n
		queue.append_array(n.get("next", []))
	return null

func can_scout() -> bool:
	if state.get("status", "") != "healer" or state.has("guided"):
		return false
	var boss = scout_target()
	return boss != null and str(state.get("scouted", "")) != str(boss["id"])

func scout() -> bool:
	if not can_scout():
		return false
	var boss = scout_target()
	state["scouted"] = str(boss["id"])
	state["stats"]["scouted"] = int(state["stats"].get("scouted", 0)) + 1
	_log("Scouted %s" % boss.get("name", "the boss"))
	_finish_node()
	return true

func is_scouted(n) -> bool:
	return n != null and str(state.get("scouted", "")) == str(n["id"])

func use_healer():
	if state["status"] != "healer":
		return false
	_log("Healed %d" % heal_nexus(heal_amount()))
	if DayNight.can_sleep(self):   # sleep until dawn
		DayNight.sleep(self)
		_log("Slept until dawn")
	_finish_node()
	return true

# ---------- events ----------
func event_options():
	if state["status"] != "event":
		return []
	return current_event().get("event", {}).get("options", []).map(func(o): return PairRun.option(self, o))

# The event on screen: {name, description, event, road} of a dealt story or road moment, else the stop's own.
func current_event() -> Dictionary:
	return Stories.current(self)

func why_cannot_pick(index):
	var options = event_options()
	if index < 0 or index >= options.size():
		return "No such option."
	return wayfarers().why_not_option(options[index])

func pick_event(index):
	if state["status"] != "event" or why_cannot_pick(index) != "":
		return false
	return wayfarers().pick(event_options()[index])
