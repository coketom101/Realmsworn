extends "res://src/content/validator_adventure.gd"
# In-game content validator. Imported and studio-made content is untrusted: every entry is checked
# against the vocabulary and the loaded database before the game uses it. Returns readable errors.
# The shared checks and the rule language are in validator_rules.gd, the adventure checks in validator_adventure.gd;
# this file holds validate() and the cards, items, powers, champions, constellations, economy and quest checks.

const ChampionFilters = preload("res://src/content/champion_filters.gd")
const Synergies = preload("res://src/content/synergies.gd")
const StarEffects = preload("res://src/progression/star_effects.gd")
const IntroFeatures = preload("res://src/progression/intro_features.gd")
const LEVEL_CURRENCIES = ["fragments", "wild_fragments", "star_crystals", "nova_crystals", "gemstones", "stardust", "pet_treats"]

# `extra` holds entries from the pack being checked, so new entries can refer to each other.
func validate(kind, entry, extra = {}) -> Array:
	var guard = trap()
	var outer = guard.thread != -1   # a check run inside another one (the studio checks parts of an entry)
	var before = guard.count
	guard.thread = OS.get_thread_caller_id()
	var found = _validate(kind, entry, extra)
	if not outer:
		guard.thread = -1
	if guard.count != before:
		found.append("%s: could not be fully checked (a field has the wrong type); fix the entry" % where)
	return found

func _validate(kind, entry, extra) -> Array:
	errors = []
	where = str(kind)
	_extra = extra if typeof(extra) == TYPE_DICTIONARY else {}
	if typeof(entry) != TYPE_DICTIONARY:
		return ["%s is not an object" % kind]
	where = "%s %s" % [kind, str(entry.get("id", "?"))]
	if kind != "subtypes" and not valid_id(entry.get("id")):
		_err("id must look like pack:name using a-z, 0-9 and _")
	if typeof(entry.get("name", null)) != TYPE_STRING or entry.get("name", "") == "":
		_err("needs a name")
	match kind:
		"cards":
			_card(entry, extra)
		"items":
			_item(entry, extra)
			_image_field(entry)
		"economy":
			_economy(entry, extra)
		"quests":
			_quest(entry, extra)
		"powers", "relics":
			_power(entry, extra)
			_image_field(entry)
		"decks":
			_deck(entry, extra)
		"encounters":
			_encounter(entry, extra)
		"foes":
			_foe(entry, extra)
		"champions":
			_champion(entry, extra)
		"constellations":
			_constellation(entry, extra)
		"adventures":
			_adventure(entry, extra)
		"music":
			_music(entry)
		"stops":
			_stop(entry, extra)
		"relic_sets":
			_relic_set(entry, extra)
		"journeys":
			_journey(entry, extra)
		"curses":
			_curse(entry, extra)
		"duos":
			_duo(entry, extra)
		"marks":
			_mark(entry, extra)
		"synergies":
			for problem in Synergies.problems(entry):
				_err(problem)
		"subtypes":
			# unit subtypes: a plain lowercase id (shared by every pack), a name and a plural
			if typeof(entry.get("id")) != TYPE_STRING or not _subtype_name(entry["id"]):
				_err("a subtype id is a lowercase word (a-z, 0-9, _)")
			for key in ["name", "plural"]:
				if typeof(entry.get(key)) != TYPE_STRING or str(entry[key]).length() < 1 or str(entry[key]).length() > 30:
					_err("a subtype needs a %s of 1 to 30 characters" % key)
		"keywords":
			_image_field(entry)
			# Pack keywords: a name, rules text and optional abilities that every unit with the keyword has.
			if typeof(entry.get("text")) != TYPE_STRING:
				_err("needs text")
			for key in entry:
				if not key in KEYWORD_KEYS:
					_err("keywords only have " + ", ".join(PackedStringArray(KEYWORD_KEYS)))
			if entry.has("stat_per_stack") and typeof(entry["stat_per_stack"]) != TYPE_DICTIONARY:
				_err("stat_per_stack must be {power, health}")
			if entry.has("board_fx") and not preload("res://src/ui/keyword_fx.gd").LOOKS.has(str(entry["board_fx"])):
				_err("board_fx must be one of the board looks: " + ", ".join(PackedStringArray(preload("res://src/ui/keyword_fx.gd").ORDER)))
			if entry.has("stat_from_count") and (typeof(entry["stat_from_count"]) != TYPE_DICTIONARY or not Vocab.COUNTS.has(entry["stat_from_count"].get("count", ""))):
				_err("stat_from_count must be {count, minus, power, health} with a known count")
			if entry.has("abilities"):
				if typeof(entry["abilities"]) != TYPE_ARRAY:
					_err("abilities must be a list")
				else:
					_abilities(entry["abilities"], extra)
			if entry.has("abilities_before"):
				var old = entry["abilities_before"]
				if typeof(old) != TYPE_DICTIONARY or not old.has("rules") or typeof(old.get("abilities")) != TYPE_ARRAY:
					_err("abilities_before must be {rules, abilities}")
				else:
					_abilities(old["abilities"], extra)
		_:
			_err("this content type cannot be checked in game yet")
	return errors

# id, name, text, abilities; stacking (a count on the unit), harmful (Cleanse removes it),
# ai_value (how much the AI likes one, per stack; negative for curses), stat_per_stack ({power, health}),
# board_fx (the look a unit with it shows on the board, src/ui/keyword_fx.gd); abilities_before {rules, abilities}:
# the abilities it had before that rules version (Combat.keyword_abilities replays older battles with them).
const KEYWORD_KEYS = ["id", "name", "text", "abilities", "stacking", "harmful", "ai_value", "stat_per_stack", "stat_from_count", "board_fx", "image", "hand_growth", "abilities_before", "recur", "return_on_throw", "loss_counter", "plant_when_drawn", "antidote", "no_attack"]

func _card(c, extra):
	var t = c.get("type", "")
	if not Vocab.CARD_TYPES.has(t):
		_err("type must be one of " + str(Vocab.CARD_TYPES))
		return
	if not _is_int(c.get("cost")) or int(c.get("cost", -1)) < 0 or int(c.get("cost", 0)) > 100:
		_err("cost must be a whole number from 0 to 100")
	if t in ["unit", "equipment"]:
		for stat in ["power", "health"]:
			if not _is_int(c.get(stat)) or int(c.get(stat, -1)) < 0 or int(c.get(stat, 0)) > 99:
				_err("%s must be a whole number from 0 to 99" % stat)
		if t == "unit" and _is_int(c.get("health")) and int(c.get("health", 0)) < 1:
			_err("a unit needs at least 1 health")
	if t == "spell":
		if not Vocab.SPEEDS.has(c.get("speed", "")):
			_err("a spell needs a speed")
		if typeof(c.get("effects")) != TYPE_ARRAY or c["effects"].is_empty():
			_err("a spell needs at least one effect")
		else:
			var many = c.get("targets", [])
			_picks = many.size() if typeof(many) == TYPE_ARRAY else 0
			var first = many[0] if _picks > 0 else c.get("target", "")
			_effects(c["effects"], extra, 0, str(first))
			_picks = 0
		if c.has("target") and not Vocab.CARD_TARGETS.has(c["target"]):
			_err("unknown spell target " + str(c["target"]))
		if c.has("targets"):
			if typeof(c["targets"]) != TYPE_ARRAY or c["targets"].size() < 2 or c["targets"].size() > 3:
				_err("targets lists 2 or 3 target kinds")
			elif c["targets"].any(func(x): return not Vocab.CARD_TARGETS.has(x)):
				_err("unknown spell target in " + str(c["targets"]))
		if c.has("champion_spell_of"):
			var champ = db.cards.get(c["champion_spell_of"], extra.get("cards", {}).get(c["champion_spell_of"], {}))
			if not champ.get("champion", false):
				_err("champion_spell_of must name a champion card")
	elif c.has("effects") or c.has("speed") or c.has("targets") or c.has("champion_spell_of"):
		_err("only spells have speed, effects, targets and champion_spell_of")
	if t == "landmark" and c.has("countdown") and (not _is_int(c["countdown"]) or int(c["countdown"]) < 1):
		_err("countdown must be 1 or more")
	for kw in _list_of(c, "keywords"):
		if not _is_keyword(kw, extra):
			_err("unknown keyword " + str(kw))
	if c.has("art"):
		var look = c["art"]
		if typeof(look) != TYPE_DICTIONARY:
			_err("art must be an object with motif and hue")
		else:
			for key in look:
				if not key in ["motif", "hue", "image"]:
					_err("unknown art field " + str(key))
			if look.has("image") and not valid_image_path(look["image"]):
				_err("art image must be a .png, .jpg or .webp file inside the pack's images folder")
			if look.has("motif") and not Vocab.ART_MOTIFS.has(look["motif"]):
				_err("unknown art motif " + str(look["motif"]))
			if look.has("hue") and (not _is_int(look["hue"]) or int(look["hue"]) < 0 or int(look["hue"]) > 359):
				_err("art hue must be a whole number from 0 to 359")
	if c.has("rarity") and not Vocab.RARITIES.has(c["rarity"]):
		_err("rarity must be one of " + str(Vocab.RARITIES))
	for key in [["region", 40], ["flavor", 300]]:
		if c.has(key[0]) and (typeof(c[key[0]]) != TYPE_STRING or str(c[key[0]]).length() > key[1]):
			_err("%s must be text of up to %d characters" % [key[0], key[1]])
	if c.has("subtypes"):
		var subs = c["subtypes"]
		if typeof(subs) != TYPE_ARRAY or subs.size() > 4:
			_err("subtypes must be a list of up to 4 words")
		else:
			for st in subs:
				if typeof(st) != TYPE_STRING or not _subtype_name(st):
					_err("subtype %s must be a lowercase word (a-z, 0-9, _)" % str(st))
	if c.has("target_subtype") and (typeof(c["target_subtype"]) != TYPE_STRING or not _subtype_name(c["target_subtype"])):
		_err("target_subtype must be a subtype (a lowercase word)")
	_abilities(c.get("abilities", []), extra)
	# The eight small lands (src/engine/small_lands.gd).
	if c.has("tumble"):
		if typeof(c["tumble"]) != TYPE_ARRAY or c["tumble"].is_empty():
			_err("tumble must be a list of effects")
		else:
			_effects(c["tumble"], extra, 0, "")
	for key in ["bribe", "climbs", "thrones"]:
		if c.has(key) and (not _is_int(c[key]) or int(c[key]) < 1 or int(c[key]) > 99):
			_err("%s must be a whole number from 1 to 99" % key)
	if c.has("climbs") and t != "unit":
		_err("only units climb the deck")
	if c.has("calms") and typeof(c["calms"]) != TYPE_DICTIONARY:
		_err("calms must be {power, health}")
	if c.has("level_up") and typeof(c["level_up"]) != TYPE_DICTIONARY:
		_err("level_up must be {counter, at_least, into}")
	elif c.has("level_up"):
		var lu = c["level_up"]
		var counter = str(lu.get("counter", ""))
		if not Vocab.LEVEL_COUNTERS.has(counter) and not _counter_name(counter):
			_err("level-up counter must be a built-in counter or a custom counter name (a-z, 0-9, _)")
		if not _is_int(lu.get("at_least")) or int(lu.get("at_least", 0)) < 1:
			_err("level-up needs at_least 1 or more")
		_card_ref(lu.get("into", ""), extra, true)
	if c.has("level_paths"):
		_level_paths(c, extra)

# Branching level-ups: each path is a level_up rule with an id, plus an optional power or conditions that open it.
func _level_paths(c, extra):
	var list = c["level_paths"]
	if c.has("level_up"):
		_err("use level_up or level_paths, not both")
	if typeof(list) != TYPE_ARRAY or list.is_empty() or list.size() > 6:
		_err("level_paths must be a list of 1 to 6 paths")
		return
	var seen = {}
	for path in list:
		if typeof(path) != TYPE_DICTIONARY:
			_err("each level path must be an object")
			continue
		var pid = str(path.get("id", ""))
		if not _counter_name(pid):
			_err("level path id must be a lowercase word (a-z, 0-9, _)")
		elif seen.has(pid):
			_err("level path %s is listed twice" % pid)
		seen[pid] = true
		var counter = str(path.get("counter", ""))
		if not Vocab.LEVEL_COUNTERS.has(counter) and not _counter_name(counter):
			_err("level path %s: counter must be a built-in counter or a custom counter name" % pid)
		if not _is_int(path.get("at_least")) or int(path.get("at_least", 0)) < 1:
			_err("level path %s needs at_least 1 or more" % pid)
		_card_ref(path.get("into", ""), extra, true)
		if str(path.get("requires_power", "")) != "" and not _is_power(path["requires_power"], extra):
			_err("level path %s requires unknown power %s" % [pid, path["requires_power"]])
		if path.has("conditions"):
			if typeof(path["conditions"]) != TYPE_ARRAY:
				_err("level path %s: conditions must be a list" % pid)
			else:
				_conditions(path["conditions"], extra, 1)
		for k in path:
			if not ["id", "name", "text", "counter", "at_least", "into", "requires_power", "conditions"].has(k):
				_err("level path %s does not use %s" % [pid, k])

# Reward profiles (economy.json): what adventures pay out in currencies and relics.
func _economy(e, extra):
	if e.has("multiplier") and not _int_range(e["multiplier"], 1, 100):
		_err("multiplier must be 1 to 100")
	if e.has("xp_multiplier") and not _int_range(e["xp_multiplier"], 1, 100):
		_err("xp_multiplier must be 1 to 100")
	if e.has("wild_fragment_substitute") and typeof(e["wild_fragment_substitute"]) != TYPE_BOOL:
		_err("wild_fragment_substitute must be true or false")
	_bundle(e.get("per_battle_win", {}), "per battle win", extra, false)
	var d = e.get("default_rewards", {})
	if typeof(d) != TYPE_DICTIONARY:
		_err("default_rewards must be an object")
	else:
		_outcomes(d, "default", extra)
	for key in ["relic_upgrades", "treasure_upgrades", "duplicates", "vault", "first_win", "comeback", "curses", "prestige", "surprise"]:
		if e.has(key) and typeof(e[key]) != TYPE_DICTIONARY:
			_err(key + " must be an object")
	# What curse heat pays (RunExtras.DEFAULT_PAY) and the duo partner's XP share.
	if typeof(e.get("curses", {})) == TYPE_DICTIONARY:
		for k in _dict_of(e, "curses"):
			if not k in ["reward_percent_per_heat", "max_reward_percent", "gold_per_win_per_heat", "partner_xp_percent"]:
				_err("curses has reward_percent_per_heat, max_reward_percent, gold_per_win_per_heat and partner_xp_percent")
			elif not _int_range(e["curses"][k], 0, 1000):
				_err("curses %s must be 0 to 1000" % k)
	# Flawless victories (no Nexus damage taken in a won adventure battle) pay adventure gold (main.flawless_gold).
	if e.has("flawless"):
		var fl = e["flawless"]
		if typeof(fl) != TYPE_DICTIONARY:
			_err("flawless must be an object")
		else:
			for k in fl:
				if k != "gold":
					_err("flawless has only gold")
				elif not _int_range(fl[k], 0, 1000):
					_err("flawless gold must be 0 to 1000")
	if e.has("revive_full_health") and typeof(e["revive_full_health"]) != TYPE_BOOL:
		_err("revive_full_health must be true or false")
	if e.has("item_scope") and not e["item_scope"] in ["card", "all_copies"]:
		_err("item_scope must be card or all_copies")
	# First victory per champion and adventure, and the comeback boon after an early loss (progression.gd).
	if typeof(e.get("first_win", {})) == TYPE_DICTIONARY:
		for k in _dict_of(e, "first_win"):
			if k in ["rewards", "per_difficulty"]:
				_bundle(e["first_win"][k], "first_win " + k, extra, false)
			else:
				_err("first_win has rewards and per_difficulty")
	# Reward slots per adventure (progression.gd _reward_slot): the first `count` champions to win it pay `rewards`.
	if e.has("reward_slots"):
		var rs = e["reward_slots"]
		if typeof(rs) != TYPE_DICTIONARY:
			_err("reward_slots must be an object")
		else:
			for k in rs:
				if k == "count":
					if not _int_range(rs[k], 0, 100):
						_err("reward_slots count must be 0 to 100")
				elif k == "rewards":
					_bundle(rs[k], "reward_slots rewards", extra, false)
				else:
					_err("reward_slots has count and rewards")
	# What playing a "Surprise me" pick pays (src/progression/surprise.gd).
	if typeof(e.get("surprise", {})) == TYPE_DICTIONARY:
		for k in _dict_of(e, "surprise"):
			if not k in ["gold", "xp_percent"]:
				_err("surprise has gold and xp_percent")
			elif not _int_range(e["surprise"][k], 0, 1000):
				_err("surprise %s must be 0 to 1000" % k)
	if typeof(e.get("comeback", {})) == TYPE_DICTIONARY:
		var cb = e.get("comeback", {})
		for k in cb:
			if k in ["max_wins", "count", "rerolls"]:
				if not _int_range(cb[k], 0, 10):
					_err("comeback %s must be 0 to 10" % k)
			elif k == "rarity":
				if not cb[k] in ["common", "rare", "epic", "legendary"]:
					_err("comeback rarity must be common, rare, epic or legendary")
			else:
				_err("comeback has max_wins, count, rarity and rerolls")
	if typeof(e.get("vault", {})) == TYPE_DICTIONARY:
		var last = -1
		for t in _list_of(e.get("vault", {}), "tiers", "vault tiers"):
			if typeof(t) != TYPE_DICTIONARY or not _int_range(t.get("points"), last + 1, 100000):
				_err("vault tiers need points that rise from tier to tier")
				break
			last = int(t["points"])
			_bundle(t.get("rewards", {}), "vault tier", extra, false)
	if typeof(e.get("relic_upgrades", {})) == TYPE_DICTIONARY and e.get("relic_upgrades", {}).has("max_rank") \
			and not _int_range(e["relic_upgrades"]["max_rank"], 1, 10):
		_err("relic_upgrades max_rank must be 1 to 10")
	for k in ["ascend_rank", "free_levels_to"]:
		if typeof(e.get("relic_upgrades", {})) == TYPE_DICTIONARY and e.get("relic_upgrades", {}).has(k) \
				and not _int_range(e["relic_upgrades"][k], 0, 10):
			_err("relic_upgrades %s must be 0 to 10" % k)
	if typeof(e.get("relic_upgrades", {})) == TYPE_DICTIONARY and e.get("relic_upgrades", {}).has("scale"):
		var scale = e["relic_upgrades"]["scale"]
		if typeof(scale) != TYPE_ARRAY or scale.is_empty() or scale.any(func(x): return not typeof(x) in [TYPE_INT, TYPE_FLOAT] or x < 1 or x > 10):
			_err("relic_upgrades scale must be a list of numbers from 1 to 10")
	var tu = e.get("treasure_upgrades", {})
	if typeof(tu) == TYPE_DICTIONARY:
		for k in tu:
			if not k in ["max_level", "stat_per_level", "scale", "cost_cut", "echo_level", "free_levels_to", "duplicate", "costs"]:
				_err("treasure_upgrades unknown field " + str(k))
		for k in ["max_level", "echo_level", "free_levels_to"]:
			if tu.has(k) and not _int_range(tu[k], 0, 10):
				_err("treasure_upgrades %s must be 0 to 10" % k)
		if tu.has("costs") and typeof(tu["costs"]) != TYPE_ARRAY:
			_err("treasure_upgrades costs must be a list")
		elif tu.has("costs"):
			for c in tu["costs"]:
				_bundle(c, "treasure_upgrades cost", extra, false)
	var per = e.get("adventure_rewards", {})
	if typeof(per) != TYPE_DICTIONARY:
		_err("adventure_rewards must be an object")
		return
	for adv in per:
		if not _has(null, adv, extra, "adventures"):
			_err("unknown adventure " + str(adv))
		if typeof(per[adv]) != TYPE_DICTIONARY:
			_err(str(adv) + ": rewards must be an object")
		else:
			_outcomes(per[adv], str(adv), extra)
	for key in e:
		if not key in ["id", "name", "multiplier", "wild_fragment_substitute", "per_battle_win", "default_rewards", "adventure_rewards",
				"relic_upgrades", "treasure_upgrades", "duplicates", "vault", "first_win", "comeback", "item_scope", "revive_full_health", "flawless", "curses",
				"prestige", "reward_slots", "surprise"]:
			_err("unknown field " + str(key))

func _quest(q, extra):
	if typeof(q.get("text")) != TYPE_STRING:
		_err("needs text")
	if not Vocab.QUEST_PERIODS.has(q.get("period", "")):
		_err("period must be one of %s" % [Vocab.QUEST_PERIODS])
	if not Vocab.GOAL_STATS.has(q.get("stat", "")):
		_err("unknown stat " + str(q.get("stat")))
	if not _int_range(q.get("target", 0), 1, 100000):
		_err("target must be 1 to 100000")
	if _text_of(q, "champion") != "" and not _has(null, q["champion"], extra, "champions"):
		_err("unknown champion " + str(q["champion"]))
	if _text_of(q, "adventure") != "" and not _has(null, q["adventure"], extra, "adventures"):
		_err("unknown adventure " + str(q["adventure"]))
	if _text_of(q, "mode") != "" and not db.modes.has(q["mode"]):
		_err("unknown mode " + str(q["mode"]))
	if q.has("region") and typeof(q["region"]) != TYPE_STRING:
		_err("region must be text")
	var period = str(q["period"]) if typeof(q.get("period")) == TYPE_STRING else ""
	if Vocab.STATE_GOAL_STATS.has(q.get("stat", "")) and period != "achievement":
		_err("%s can only be counted by an achievement" % q["stat"])
	if (_text_of(q, "region") != "" or _text_of(q, "mode") != "") and (_text_of(q, "champion") != "" or _text_of(q, "adventure") != ""):
		_err("region and mode can't be combined with a champion or adventure")
	if _text_of(q, "region") != "" and _text_of(q, "mode") != "":
		_err("use region or mode, not both")
	if q.has("each_champion"):
		if typeof(q["each_champion"]) != TYPE_BOOL:
			_err("each_champion must be true or false")
		elif q["each_champion"] and (period != "achievement" or _text_of(q, "champion") != ""):
			_err("each_champion is for achievements without a champion")
	if q.has("pick"):
		if not Vocab.QUEST_PICKS.has(q["pick"]):
			_err("pick must be one of %s" % [Vocab.QUEST_PICKS])
		elif period == "achievement":
			_err("pick is for daily, weekly and monthly quests")
		elif q.get(q["pick"], "") != "":
			_err("pick %s and a fixed %s can't be used together" % [q["pick"], q["pick"]])
		elif q["pick"] == "region" and _text_of(q, "mode") != "" or q["pick"] != "region" and (_text_of(q, "region") != "" or _text_of(q, "mode") != ""):
			_err("pick can't be combined with a region or mode")
	if q.has("feature") and IntroFeatures.entry(str(q["feature"])).is_empty():
		_err("unknown feature " + str(q["feature"]))
	if q.has("group") and (str(q["group"]) != "features" or period != "achievement" or _text_of(q, "champion") != ""):
		_err("group is \"features\", for achievements without a champion")
	if q.has("weight") and not _int_range(q["weight"], 1, 100):
		_err("weight must be 1 to 100")
	if q.has("weekdays"):
		if period != "daily" or typeof(q["weekdays"]) != TYPE_ARRAY or q["weekdays"].is_empty() or q["weekdays"].any(func(d): return not Vocab.WEEKDAYS.has(d)):
			_err("weekdays: a daily quest's list of %s" % [Vocab.WEEKDAYS])
	var rw = q.get("reward", {})
	if typeof(rw) != TYPE_DICTIONARY:
		_err("reward must be an object")
	else:
		if rw.has("legend_xp") and not _int_range(rw["legend_xp"], 0, 100000):
			_err("legend_xp must be 0 to 100000")
		var rest = rw.duplicate()
		rest.erase("legend_xp")
		_bundle(rest, "reward", extra, true)
	for key in q:
		if not key in ["id", "name", "text", "period", "stat", "target", "champion", "adventure", "region", "mode", "each_champion", "pick", "weight", "weekdays", "reward", "order", "feature", "group"]:
			_err("unknown field " + str(key))

const ITEM_FITS = ["enemy_target", "ally_target", "damage"]
func _item(it, extra):
	if not Vocab.RARITIES.has(it.get("rarity", "")):
		_err("unknown rarity")
	if typeof(it.get("text")) != TYPE_STRING:
		_err("needs text")
	var slots = it.get("applies_to", [])
	if typeof(slots) != TYPE_ARRAY or slots.is_empty():
		_err("needs at least one card kind it can go on")
		slots = []
	for slot in slots:
		if not Vocab.ITEM_SLOTS.has(slot):
			_err("unknown card kind " + str(slot))
	for key in ["power", "health", "cost", "countdown"]:
		if it.has(key) and (not _is_int(it[key]) or abs(int(it[key])) > 9):
			_err("%s must be a whole number from -9 to 9" % key)
	if it.has("upgrades_to") and not _has(null, it["upgrades_to"], extra, "items"):
		_err("upgrades_to: unknown item " + str(it["upgrades_to"]))
	if it.has("countdown") and slots != ["landmark"]:
		_err("countdown changes fit landmark items only")
	for kw in _list_of(it, "keywords"):
		if not _is_keyword(kw, extra):   # pack keywords too (items batch 2 hands them out)
			_err("unknown keyword " + str(kw))
	var spell_only = slots == ["spell"]
	if it.has("effects") or it.get("cast_again", false):
		if not spell_only:
			_err("spell effects only fit items that go on spells only")
		elif it.has("effects"):
			# an item that only fits targeted spells (fits enemy_target / ally_target) may name "chosen"
			var fits = it.get("fits", []) if typeof(it.get("fits", [])) == TYPE_ARRAY else []
			_effects(it["effects"], extra, 0, "any_unit" if fits.has("enemy_target") or fits.has("ally_target") else "")
	if it.has("abilities"):
		if slots.has("spell"):
			_err("abilities do not fit spells")
		else:
			_abilities(it["abilities"], extra)
	if it.has("champion") and not _has(null, it["champion"], extra, "champions"):
		_err("unknown champion " + str(it["champion"]))
	# Offer rules (items batch 2): the power rules' champions, requires (deck only), synergy and weight.
	_power_rules(it, extra)
	for r in _list_of(it, "requires"):
		if typeof(r) == TYPE_DICTIONARY and not r.has("deck"):
			_err("item requirements take {deck, at_least} only")
	if typeof(it.get("subtypes", [])) != TYPE_ARRAY or typeof(it.get("fits", [])) != TYPE_ARRAY:
		_err("subtypes and fits must be lists")
	else:
		for f in _list_of(it, "fits"):
			if not f in ITEM_FITS:
				_err("unknown fit %s (one of %s)" % [str(f), ", ".join(PackedStringArray(ITEM_FITS))])
		if not it.get("subtypes", []).is_empty() and not (slots.has("unit") or slots.has("champion")):
			_err("subtypes fit unit or champion items only")
	for key in it:
		if not key in ["id", "name", "rarity", "text", "applies_to", "champion", "power", "health", "cost", "countdown", "keywords", "abilities", "effects", "cast_again", "archetype", "ladder", "upgrades_to", "image",
				"subtypes", "fits", "champions", "requires", "synergy", "weight", "min_cost", "max_cost", "adds_subtypes", "half_of", "rewrite"]:
			_err("unknown field " + str(key))
	if it.has("rewrite") and typeof(it["rewrite"]) != TYPE_DICTIONARY:
		_err("rewrite must be {numbers, targets, again}")
	if typeof(it.get("adds_subtypes", [])) != TYPE_ARRAY:
		_err("adds_subtypes must be a list")
	elif not it.get("adds_subtypes", []).is_empty() and not (slots.has("unit") or slots.has("champion")):
		_err("adds_subtypes fits unit or champion items only")
	if _is_int(it.get("min_cost", 0)) and _is_int(it.get("max_cost", 99)) and int(it.get("min_cost", 0)) > int(it.get("max_cost", 99)):
		_err("min_cost is more than max_cost")
	# A relic's card half (tools/relic_halves.py) names its relic and rides on its champion's card.
	if it.has("half_of") and (typeof(it["half_of"]) != TYPE_STRING or str(it.get("champion", "")) == ""):
		_err("half_of needs a relic id and the item's champion")

func _power(p, extra):
	if not Vocab.RARITIES.has(p.get("rarity", "common")):
		_err("unknown rarity")
	# A power with only adventure bonuses (on_gain / after_win) may have no abilities.
	var bonus_only = p.has("on_gain") or p.has("after_win") or p.has("start_bonus") or p.has("after_elite") or p.has("after_boss") or p.has("run")
	if typeof(p.get("abilities", [])) != TYPE_ARRAY or (p.get("abilities", []).is_empty() and not bonus_only):
		_err("needs at least one ability")
		return
	_abilities(p.get("abilities", []), extra)
	if p.has("champion") and not _has(null, p["champion"], extra, "champions"):
		_err("unknown champion " + str(p["champion"]))
	_power_rules(p, extra)
	# An enemy effect for battle stops: {"nodes": [stop types], "weight": n} (AdventureRun.node_effect).
	if p.has("node_effect"):
		var ne = p["node_effect"]
		if typeof(ne) != TYPE_DICTIONARY:
			_err("node_effect must be an object")
		else:
			for t in _ids_list(ne.get("nodes", []), "node_effect nodes"):
				if not Vocab.COMBAT_NODE_TYPES.has(t):
					_err("node_effect nodes must be encounter, elite or boss")
			if ne.has("weight") and not _int_range(ne["weight"], 0, 100):
				_err("node_effect weight must be 0 to 100")
			if ne.has("only") and not ["nightmare", "night"].has(str(ne["only"])):
				_err("node_effect only must be \"nightmare\" or \"night\"")
			if ne.has("tiers") and not (typeof(ne["tiers"]) == TYPE_ARRAY and ne["tiers"].size() == 2 and _int_range(ne["tiers"][0], 0, 20) and _int_range(ne["tiers"][1], 0, 20)):
				_err("node_effect tiers must be [lowest, highest] adventure difficulty")
			if ne.has("since") and not _int_range(ne["since"], 1, 99):
				_err("node_effect since must be 1 to 99")

# Adventure power rules (src/adventure/adventure_run.gd "power rules").
const POWER_BONUS_KEYS = ["gold", "heal", "max_nexus", "rerolls", "revives", "regen", "vision"]
func _power_rules(p, extra):
	for c in _ids_list(p.get("champions", []), "champions"):
		if not _has(null, c, extra, "champions"):
			_err("unknown champion " + str(c))
	for x in _ids_list(p.get("excludes", []), "excludes"):
		if not _has(null, x, extra, "powers"):
			_err("excludes unknown power " + str(x))
	if typeof(p.get("requires", [])) != TYPE_ARRAY:
		_err("requires must be a list")
	else:
		for r in _list_of(p, "requires"):
			if typeof(r) != TYPE_DICTIONARY or r.is_empty():
				_err("each requirement is an object")
				continue
			for k in r:
				if not k in ["power", "any_power", "deck", "at_least", "powers_at_least"]:
					_err("unknown requirement " + str(k))
			if r.has("power") and not _has(null, r["power"], extra, "powers"):
				_err("requires unknown power " + str(r["power"]))
			for x in _ids_list(r.get("any_power", []), "any_power"):
				if not _has(null, x, extra, "powers"):
					_err("requires unknown power " + str(x))
	for key in ["weight", "stack"]:
		if p.has(key) and not (typeof(p[key]) in [TYPE_INT, TYPE_FLOAT] and float(p[key]) >= 0):
			_err(key + " must be a number of 0 or more")
	if p.has("synergy") and (typeof(p["synergy"]) != TYPE_DICTIONARY or typeof(p["synergy"].get("deck")) != TYPE_STRING):
		_err("synergy needs {deck, at_least, times}")
	if p.has("run"):
		if typeof(p["run"]) != TYPE_DICTIONARY:
			_err("run must be an object")
		else:
			for k in p["run"]:
				if not k in ["price_percent", "heal_percent", "reward_options", "gold_percent"] or not _is_int(p["run"][k]):
					_err("run: %s is not one of price_percent, heal_percent, reward_options, gold_percent with a whole number" % k)
	if p.has("synergies"):
		if typeof(p["synergies"]) != TYPE_ARRAY:
			_err("synergies must be a list of synergy bucket ids")
		else:
			for b in p["synergies"]:
				if not _has(null, b, extra, "synergies"):
					_err("unknown synergy bucket " + str(b))
	if p.has("boss_offer") and typeof(p["boss_offer"]) != TYPE_BOOL:
		_err("boss_offer must be true or false")
	# Boss phases (tools/boss_phases.py): "phase": 2 sleeps until the side's Nexus first falls to half; "phase_bosses"
	# names the final boss stops it belongs to, "phase_pool" puts it in the shared pool (AdventureRun.boss_phase).
	if p.has("phase") and (not _is_int(p["phase"]) or int(p["phase"]) != 2):
		_err("phase must be 2 (a boss's second phase)")
	if p.has("phase_bosses") and (typeof(p["phase_bosses"]) != TYPE_ARRAY or p["phase_bosses"].any(func(b): return typeof(b) != TYPE_STRING)):
		_err("phase_bosses must be a list of boss stop names")
	if p.has("phase_pool") and typeof(p["phase_pool"]) != TYPE_BOOL:
		_err("phase_pool must be true or false")
	# Oaths (src/adventure/oaths.gd): {"becomes": <power id>, "wins": 1-9}; a Vow names its Oath in vow_of.
	if p.has("oath"):
		var o = p["oath"]
		if typeof(o) != TYPE_DICTIONARY or not _has(null, o.get("becomes", ""), extra, "powers") or not _int_range(o.get("wins", 3), 1, 9):
			_err("oath needs {becomes: a known power, wins: 1 to 9}")
	if p.has("vow_of") and not _has(null, p["vow_of"], extra, "powers"):
		_err("vow_of names an unknown power")
	# Quest relics (AdventureRun._quest_relics): {"goal": wins/flawless/elite/boss, "count": 1-9, "becomes": <relic id>}.
	if p.has("quest"):
		var q = p["quest"]
		if typeof(q) != TYPE_DICTIONARY or not str(q.get("goal", "wins")) in ["wins", "flawless", "elite", "boss"] or not _int_range(q.get("count", 1), 1, 9) or not _has(null, q.get("becomes", ""), extra, "relics"):
			_err("quest needs {goal: wins, flawless, elite or boss, count: 1 to 9, becomes: a known relic}")
	for key in ["on_gain", "after_win", "start_bonus", "after_elite", "after_boss"]:
		if p.has(key):
			if typeof(p[key]) != TYPE_DICTIONARY:
				_err(key + " must be an object")
				continue
			for k in p[key]:
				if not k in POWER_BONUS_KEYS or not _is_int(p[key][k]):
					_err("%s: %s is not one of %s with a whole number" % [key, k, ", ".join(PackedStringArray(POWER_BONUS_KEYS))])

func _deck(d, extra):
	var cards = d.get("cards", {})
	if typeof(cards) != TYPE_DICTIONARY or cards.is_empty():
		_err("a deck needs cards")
		return
	var total = 0
	for id in cards:
		_card_ref(id, extra)
		if not _is_int(cards[id]) or int(cards[id]) < 1 or int(cards[id]) > 6:
			_err("copies of %s must be 1 to 6" % id)
			continue
		total += int(cards[id])
	if total < 10 or total > 60:
		_err("a deck needs 10 to 60 cards (has %d)" % total)
	if _text_of(d, "champion") != "" and not cards.has(d["champion"]):
		_err("the champion card must be in the deck")

func _champion(c, extra):
	_card_ref(c.get("card", ""), extra, true)
	if not _has(null, c.get("starter_deck", ""), extra, "decks"):
		_err("needs a known starter deck")
	if not db.progression.has(c.get("progression", "base:default_levels")):
		_err("unknown progression template")
	if _text_of(c, "signature_relic") != "" and not _has(null, c["signature_relic"], extra, "relics"):
		_err("unknown signature relic")
	var support = _ids_list(c.get("support_cards", []), "support cards")
	if support.size() > 6:
		_err("at most 6 support cards")
	for cid in support:
		_card_ref(cid, extra)
	# Studio champion fields: the champion spell and extra forms (stances, transformations) beyond level-ups.
	if str(c.get("champion_spell", "")) != "":
		_card_ref(c["champion_spell"], extra)
		var sp = db.cards.get(c["champion_spell"], extra.get("cards", {}).get(c["champion_spell"], {}))
		if not sp.is_empty() and sp.get("type", "") != "spell":
			_err("the champion spell must be a spell")
	var forms = _ids_list(c.get("forms", []), "forms")
	if forms.size() > 8:
		_err("at most 8 extra forms")
	for cid in forms:
		_card_ref(cid, extra, true)
	for key in ["region", "homeland", "description"]:
		if c.has(key) and (typeof(c[key]) != TYPE_STRING or c[key].length() > 300):
			_err(key + " must be text (up to 300 letters)")
	# Playstyle category, themes and skill level (src/content/champion_filters.gd).
	if c.has("playstyle") and not ChampionFilters.ids_of(ChampionFilters.CATEGORIES).has(c["playstyle"]):
		_err("playstyle must be one of " + ", ".join(PackedStringArray(ChampionFilters.ids_of(ChampionFilters.CATEGORIES))))
	if c.has("difficulty") and not ChampionFilters.ids_of(ChampionFilters.DIFFICULTIES).has(c["difficulty"]):
		_err("difficulty must be beginner, intermediate or expert")
	if c.has("themes"):
		if typeof(c["themes"]) != TYPE_ARRAY:
			_err("themes must be a list")
		else:
			for t in c["themes"]:
				if not ChampionFilters.ids_of(ChampionFilters.THEMES).has(t):
					_err("unknown theme " + str(t))
	# Synergy buckets (src/content/synergies.gd): 1 to 3 known bucket ids, main one first.
	if c.has("synergies"):
		var syn = c["synergies"]
		if typeof(syn) != TYPE_ARRAY or syn.is_empty() or syn.size() > Synergies.MAX_BUCKETS:
			_err("synergies must be a list of 1 to 3 buckets")
		else:
			for sid in syn:
				if not _has(null, sid, extra, "synergies"):
					_err("unknown synergy " + str(sid))
	var unlock = c.get("unlock", {})
	if typeof(unlock) != TYPE_DICTIONARY:
		_err("unlock must be an object")
	else:
		for k in unlock:
			if not k in ["adventures_won", "champion_level"]:
				_err("unknown unlock rule " + str(k))
		if unlock.has("adventures_won") and not _int_range(unlock["adventures_won"], 0, 999):
			_err("unlock adventures_won must be 0 to 999")
		var need = unlock.get("champion_level", {})
		if typeof(need) != TYPE_DICTIONARY:
			_err("unlock champion_level must be {champion id: level}")
		else:
			for other in need:
				if other == c.get("id", "") or not _has(null, other, extra, "champions"):
					_err("unlock needs an unknown champion " + str(other))
				elif not _int_range(need[other], 1, 50):
					_err("unlock champion level must be 1 to 50")
	var rewards = c.get("level_rewards", [])
	for r in _ids_list(rewards, "level rewards"):
		if typeof(r) != TYPE_DICTIONARY or typeof(r.get("reward")) != TYPE_DICTIONARY:
			_err("each level reward needs a level and a reward")
			continue
		var w = "level %s reward" % str(r.get("level", "?"))
		# Level 1 is the champion's own engine, held from the start (Celandine's Chimes); others start at 2.
		if not _int_range(r.get("level", 0), 1, 50):
			_err(w + ": level must be 1 to 50")
		var effect = r["reward"]
		if effect.has("currencies"):   # paid once when the level is reached (Progression._pay_level_currencies)
			var cur = effect["currencies"]
			if typeof(cur) != TYPE_DICTIONARY:
				_err(w + ": currencies must be an object")
			else:
				for k in cur:
					if not LEVEL_CURRENCIES.has(k) or not _is_int(cur[k]) or int(cur[k]) <= 0:
						_err("%s: unknown or bad currency %s" % [w, str(k)])
			effect = effect.duplicate()
			effect.erase("currencies")
		_star_effect(effect, w, extra)

# Constellation: nodes with ids, kind, position, prerequisites, cost and effect. Prerequisites must not loop.
func _constellation(c, extra):
	if not _has(null, c.get("champion", ""), extra, "champions"):
		_err("unknown champion " + str(c.get("champion", "")))
	_star_set(c, extra)
	var list = c.get("nodes")
	if typeof(list) != TYPE_ARRAY or list.is_empty():
		_err("needs at least one node")
		return
	if list.size() > 60:
		_err("at most 60 nodes")
	var nodes = {}
	for n in list:
		if typeof(n) != TYPE_DICTIONARY or typeof(n.get("id")) != TYPE_STRING or n["id"] == "":
			_err("every node needs an id")
			return
		if nodes.has(n["id"]):
			_err("two nodes are called " + n["id"])
		nodes[n["id"]] = n
	for n in list:
		var w = "node " + n["id"]
		if not Vocab.STAR_NODE_KINDS.has(n.get("kind", "")):
			_err("%s: kind must be one of %s" % [w, Vocab.STAR_NODE_KINDS])
			continue
		if n.get("kind", "") == "star" and not _int_range(n.get("star", 0), 1, 6):
			_err("%s: a star node needs a star number from 1 to 6" % w)
		if not _int_range(n.get("x", 0), 0, 40) or not _int_range(n.get("y", 0), 0, 20):
			_err("%s: position out of range (x 0-40, y 0-20)" % w)
		for r in _ids_list(n.get("requires", []), w + " requires"):
			if not nodes.has(r):
				_err("%s requires unknown node %s" % [w, r])
			elif r == n["id"]:
				_err("%s requires itself" % w)
		if _text_of(n, "replaces") != "" and not nodes.has(n["replaces"]):
			_err("%s replaces unknown node %s" % [w, n["replaces"]])
		var cost = n.get("cost", {})
		if typeof(cost) != TYPE_DICTIONARY:
			_err(w + ": cost must be an object")
		else:
			for k in cost:
				if not Vocab.CURRENCIES.has(k):
					_err("%s: unknown currency %s" % [w, k])
				elif not _int_range(cost[k], 0, 100000):
					_err("%s: cost of %s must be 0 to 100000" % [w, k])
		_star_effect(n.get("effect", {}), w, extra)
	var state = {}
	for id in nodes:
		if _loops(id, nodes, "requires", state):
			_err("prerequisites loop back at node " + id)
			break

# The fields of a spare star set (src/progression/star_sets.gd).
func _star_set(c, extra):
	if c.has("set") and not _int_range(c["set"], 2, 9):
		_err("set must be a number from 2 to 9")
	if c.has("shares"):
		var from = extra.get("constellations", {}).get(c["shares"], db.constellations.get(c["shares"])) if typeof(c["shares"]) == TYPE_STRING else null
		if from == null or from.get("champion", "") != c.get("champion", "") or from.has("shares"):
			_err("shares must name the same champion's own constellation")
	if c.has("focus") and not _has(null, str(c["focus"]), extra, "synergies"):
		_err("unknown focus " + str(c["focus"]))
	if not c.has("deck"):
		return
	if typeof(c["deck"]) != TYPE_DICTIONARY:
		_err("deck must be an object with in and out")
		return
	for side in c["deck"]:
		if not side in ["in", "out"] or typeof(c["deck"][side]) != TYPE_DICTIONARY:
			_err("deck holds only in and out, each {card id: copies}")
			continue
		for id in c["deck"][side]:
			if not _has(null, id, extra, "cards"):
				_err("deck %s: unknown card %s" % [side, id])
			elif not _int_range(c["deck"][side][id], 1, 20):
				_err("deck %s: copies of %s must be 1 to 20" % [side, id])

func _star_effect(e, w, extra):
	if typeof(e) != TYPE_DICTIONARY:
		_err(w + ": effect must be an object")
		return
	for k in e:
		if not Vocab.STAR_EFFECT_KEYS.has(k):
			_err("%s: unknown effect %s" % [w, k])
		elif k == "items":
			_card_items(e[k], w, extra)
		elif k == "acquire_items":
			if typeof(e[k]) != TYPE_ARRAY:
				_err(w + ": acquire_items must be a list")
				continue
			for a in e[k]:
				if typeof(a) != TYPE_DICTIONARY or not _has(null, str(a.get("item", "")), extra, "items"):
					_err("%s: acquire_items needs a known item" % w)
				elif str(a.get("bucket", "")) != "" and not _has(null, str(a["bucket"]), extra, "synergies"):
					_err("%s: unknown synergy bucket %s" % [w, a["bucket"]])
		elif k == "support_items":
			for id in _ids_list(e[k], w + " support_items"):
				if not _has(null, id, extra, "items"):
					_err("%s: unknown item %s" % [w, id])
		elif k == "perks":
			if typeof(e[k]) != TYPE_DICTIONARY:
				_err(w + ": perks must be an object")
				continue
			for pk in e[k]:
				if not StarEffects.PERKS.has(pk):
					_err("%s: unknown perk %s" % [w, pk])
				elif not _int_range(e[k][pk], 0, int(StarEffects.PERKS[pk][1])):
					_err("%s: perk %s must be 0 to %d" % [w, pk, int(StarEffects.PERKS[pk][1])])
		elif k in ["powers", "cards", "relics"]:
			for id in _ids_list(e[k], w + " " + k):
				if k == "cards":
					_card_ref(id, extra)
				elif k == "relics" and not _has(null, id, extra, "relics"):
					_err("%s: unknown relic %s" % [w, id])
				elif k == "powers" and not _is_power(id, extra):
					_err("%s: unknown power %s" % [w, id])
		elif not _int_range(e[k], -100, 100):
			_err("%s: %s must be a whole number" % [w, k])

# Champion Marks (src/progression/marks.gd): {id, name, power, stars?, cost?, text?, champion?}.
func _mark(m, extra):
	for k in m:
		if not ["id", "name", "power", "stars", "cost", "text", "champion"].has(k):
			_err("unknown field " + str(k))
	if not _has(null, str(m.get("power", "")), extra, "powers"):
		_err("unknown power " + str(m.get("power", "")))
	if m.has("champion") and not _has(null, str(m["champion"]), extra, "champions"):
		_err("unknown champion " + str(m["champion"]))
	if not _int_range(m.get("stars", 3), 0, 6):
		_err("stars must be 0 to 6")
	var cost = m.get("cost", {})
	if typeof(cost) != TYPE_DICTIONARY:
		_err("cost must be {currency: amount}")
	else:
		for k in cost:
			if not Vocab.CURRENCIES.has(k) or not _int_range(cost[k], 0, 100000):
				_err("cost: unknown currency or bad amount " + str(k))

# Relic sets (src/content/relic_sets.gd): 2 to 6 known relics and bonuses {count 2..size, power}.
func _relic_set(e, extra):
	var relics = _ids_list(e.get("relics", []), "relics")
	if relics.size() < 2 or relics.size() > 6:
		_err("a set needs 2 to 6 relics")
	for r in relics:
		if not _has(null, r, extra, "relics"):
			_err("unknown relic " + str(r))
	if typeof(e.get("bonuses")) != TYPE_ARRAY or e["bonuses"].is_empty():
		_err("needs bonuses")
		return
	for b in e["bonuses"]:
		if typeof(b) != TYPE_DICTIONARY or not _int_range(b.get("count"), 2, max(2, relics.size())):
			_err("each bonus needs a count from 2 to the number of relics")
			continue
		if not _has(null, str(b.get("power", "")), extra, "powers"):
			_err("bonus has an unknown power " + str(b.get("power", "")))

# Champion journeys (src/progression/journeys.gd). A pack's journeys tell a champion's story over the default legs:
# {champion, story: [{name?, intro, outro}]}; their own "legs" follow the base format.
func _journey(e, extra):
	if e.has("champion") and not _has(null, str(e["champion"]), extra, "champions"):
		_err("unknown champion " + str(e["champion"]))
	if e.get("default", false):
		_err("only the base game has the default journey")
	var story = e.get("story", [])
	if typeof(story) != TYPE_ARRAY:
		_err("story must be a list")
		return
	for part in story:
		if typeof(part) != TYPE_DICTIONARY or typeof(part.get("intro", "")) != TYPE_STRING or typeof(part.get("outro", "")) != TYPE_STRING:
			_err("each story part is {name, intro, outro} with text")
	if story.is_empty() and typeof(e.get("legs")) != TYPE_ARRAY:
		_err("needs a story or legs")
	for leg in _list_of(e, "legs"):
		if typeof(leg) != TYPE_DICTIONARY or (leg.has("adventure") and not _has(db.adventures, str(leg["adventure"]), extra, "adventures")):
			_err("a leg names an unknown adventure")
