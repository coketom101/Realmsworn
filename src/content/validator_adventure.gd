extends "res://src/content/validator_rules.gd"
# Adventure content checks of the content validator (src/content/validator.gd is the entry point): adventures
# and their stops, encounters, foes, events, traders, rewards, music, curses and duos.

const Foes = preload("res://src/adventure/foes.gd")

func _encounter(e, extra):
	var first = e.get("first", 0)
	if not (str(first) == "random" or (_is_int(first) and int(first) in [0, 1])):
		_err("first must be 0 (you), 1 (the enemy) or \"random\"")
	for side in ["player", "enemy"]:
		var s = e.get(side, {})
		if typeof(s) != TYPE_DICTIONARY:
			_err("needs a %s section" % side)
			continue
		if not _has(null, s.get("deck", ""), extra, "decks"):
			_err("%s needs a known deck" % side)
		if not _is_int(s.get("nexus", 20)) or int(s.get("nexus", 20)) < 1 or int(s.get("nexus", 20)) > 200:
			_err("%s Nexus must be 1 to 200" % side)
		for pw in _list_of(s, "powers", side + " powers"):
			if not _has(null, pw, extra, "powers") and not _has(null, pw, extra, "relics"):
				_err("unknown power " + str(pw))
		if s.has("gems") and (not _is_int(s["gems"]) or int(s["gems"]) < 0 or int(s["gems"]) > 10):
			_err("%s starting mana gems must be 0 to 10" % side)
		if s.has("spell_mana") and (not _is_int(s["spell_mana"]) or int(s["spell_mana"]) < 0 or int(s["spell_mana"]) > 3):
			_err("%s starting spell mana must be 0 to 3" % side)
		_card_items(s.get("items", []), side, extra)
		for key in ["hand", "board"]:
			if typeof(s.get(key, [])) != TYPE_ARRAY:
				_err("%s %s must be a list of cards" % [side, key])
				continue
			if s.get(key, []).size() > (10 if key == "hand" else 6):
				_err("%s starting %s is too big" % [side, key])
			for cid in s.get(key, []):
				_card_ref(cid, extra)
				if key == "board" and _has(null, cid, extra, "cards"):
					var t = db.cards.get(cid, extra.get("cards", {}).get(cid, {})).get("type", "")
					if not t in ["unit", "landmark"]:
						_err("%s can only start on the board as a unit or landmark" % cid)
	if e.has("music"):
		_music_ref(e["music"], "music", extra)
	var foe = e.get("enemy", {})
	if typeof(foe) == TYPE_DICTIONARY:   # a missing or wrong enemy section is reported above
		if not Vocab.AI_LEVELS.has(foe.get("ai_level", "normal")):
			_err("ai_level must be easy, normal or hard")
		if not Vocab.PERSONALITIES.has(foe.get("personality", "midrange")):
			_err("unknown AI personality")
		_ai_weights(foe, "enemy")

# Archetype foes (src/adventure/foes.gd) that normal and elite battle stops roll from.
func _foe(f, extra):
	if not Foes.ARCHETYPES.has(str(f.get("archetype", ""))):
		_err("archetype must be one of " + ", ".join(PackedStringArray(Foes.ARCHETYPES.keys())))
	if f.has("style") and (typeof(f["style"]) != TYPE_STRING or str(f["style"]).length() > 120):
		_err("style must be text of at most 120 characters")
	var t = f.get("tiers", null)
	if typeof(t) != TYPE_ARRAY or t.size() != 2 or not _int_range(t[0], 0, 20) or not _int_range(t[1], 0, 20) or int(t[0]) > int(t[1]):
		_err("tiers must be [lowest, highest] adventure difficulty, 0 to 20")
	var stops = _ids_list(f.get("stops", []), "stops")
	if stops.is_empty() or stops.any(func(x): return not Foes.STOP_TYPES.has(x)):
		_err("stops must list encounter and/or elite")
	if typeof(f.get("cards")) == TYPE_ARRAY:
		if f["cards"].size() < 12 or f["cards"].size() > 40:
			_err("a foe deck needs 12 to 40 cards")
		for cid in f["cards"]:
			_card_ref(cid, extra)
	elif not _has(null, f.get("deck", ""), extra, "decks"):
		_err("needs a card list or a known deck")
	for pw in _ids_list(f.get("powers", []), "powers"):
		if not _is_power(pw, extra):
			_err("unknown power " + str(pw))
	if not Vocab.PERSONALITIES.has(f.get("personality", "midrange")):
		_err("unknown AI personality")
	if not Vocab.AI_LEVELS.has(f.get("ai_level", "normal")):
		_err("ai_level must be easy, normal or hard")
	_ai_weights(f, "foe")
	if not _int_range(f.get("weight", 1), 0, 20):
		_err("weight must be 0 to 20")
	if f.has("gems") and not _int_range(f["gems"], 1, 10):
		_err("gems must be 1 to 10")
	for key in ["hand", "board"]:
		var ids = _ids_list(f.get(key, []), key)
		if ids.size() > (10 if key == "hand" else 6):
			_err("starting %s is too big" % key)
		for cid in ids:
			_card_ref(cid, extra)

# "ai_weights": {weight name: number from 0 to 6} tunes the enemy's personality (Vocab.AI_WEIGHTS).
func _ai_weights(foe, where):
	if not foe.has("ai_weights"):
		return
	var aw = foe["ai_weights"]
	if typeof(aw) != TYPE_DICTIONARY:
		_err(where + ": ai_weights must be an object")
		return
	for k in aw:
		if not Vocab.AI_WEIGHTS.has(k):
			_err("%s: unknown AI weight %s" % [where, k])
		elif not (typeof(aw[k]) == TYPE_INT or typeof(aw[k]) == TYPE_FLOAT) or aw[k] < 0 or aw[k] > 6:
			_err("%s: AI weight %s must be a number from 0 to 6" % [where, k])

func _music(m):
	if not valid_music_path(m.get("file")):
		_err("file must be a relative path to an .ogg file, like music/theme.ogg")
	for key in ["author", "license"]:
		if typeof(m.get(key, "")) != TYPE_STRING or m.get(key, "") == "":
			_err("needs %s (who made it and under which licence)" % key)
	for slot in _ids_list(m.get("slots", []), "slots"):
		if not Vocab.MUSIC_SLOTS.has(slot):
			_err("unknown music slot %s (one of %s)" % [slot, Vocab.MUSIC_SLOTS])
	_ids_list(m.get("regions", []), "regions")
	_ids_list(m.get("adventures", []), "adventures")
	for use in _ids_list(m.get("region_slots", []), "region_slots"):
		if not use in ["map", "battle", "boss"]:
			_err("unknown region slot %s (map, battle or boss)" % str(use))
	_ids_list(m.get("replaces", []), "replaces")
	if m.has("loop") and typeof(m["loop"]) != TYPE_BOOL:
		_err("loop must be true or false")
	if m.has("loop_offset") and (not typeof(m["loop_offset"]) in [TYPE_INT, TYPE_FLOAT] or float(m["loop_offset"]) < 0.0 or float(m["loop_offset"]) > 3600.0):
		_err("loop_offset must be 0 to 3600 seconds")
	for k in ["start", "loop_end"]:
		if m.has(k) and (not typeof(m[k]) in [TYPE_INT, TYPE_FLOAT] or float(m[k]) < 0.0 or float(m[k]) > 3600.0):
			_err("%s must be 0 to 3600 seconds" % k)
	if m.has("volume_db") and (not typeof(m["volume_db"]) in [TYPE_INT, TYPE_FLOAT] or abs(float(m["volume_db"])) > 24.0):
		_err("volume_db must be -24 to 24")
	for key in m:
		if not key in ["id", "name", "author", "license", "source_url", "file", "slots", "regions", "adventures", "region_slots", "replaces", "loop", "loop_offset", "start", "loop_end", "volume_db", "notes"]:
			_err("unknown field " + str(key))

# An encounter, map node or adventure slot picks music by track id or by slot name ("boss" uses the boss pool).
func _music_ref(v, w, extra):
	if typeof(v) != TYPE_STRING or not (Vocab.MUSIC_SLOTS.has(v) or _has(null, v, extra, "music")):
		_err("%s: unknown music %s (a track id or one of %s)" % [w, str(v), Vocab.MUSIC_SLOTS])

func _adventure_music(am, extra):
	if typeof(am) != TYPE_DICTIONARY:
		_err("music must be an object of slot: track")
		return
	for slot in am:
		if slot == "region":
			if typeof(am[slot]) != TYPE_STRING:
				_err("music region must be text")
		elif not Vocab.MUSIC_SLOTS.has(slot):
			_err("unknown music slot " + str(slot))
		else:
			var list = am[slot] if typeof(am[slot]) == TYPE_ARRAY else [am[slot]]
			for id in list:
				_music_ref(id, "music " + slot, extra)

# Adventure: champions, start, nodes (type, position, routes), enemies, rewards, events and pools.
# Every stop must be reachable from a start and routes must not loop.
func _adventure(a, extra):
	if not _int_range(a.get("difficulty", 1), 0, 10):
		_err("difficulty must be 0 to 10")
	if a.has("foes") and typeof(a["foes"]) != TYPE_BOOL and str(a["foes"]) != "region":
		_err("foes must be true, false or \"region\" (only foes of the adventure's region or pack)")
	var req = a.get("unlock", {})
	if typeof(req) != TYPE_DICTIONARY:
		_err("unlock must be an object")
	else:
		if req.has("adventures_won") and not _int_range(req["adventures_won"], 0, 99):
			_err("unlock adventures_won must be 0 to 99")
		for other in _ids_list(req.get("completed", []), "unlock completed"):
			if typeof(other) != TYPE_STRING:
				_err("unlock completed must list adventure ids")
			elif not _has(null, other, extra, "adventures") and other != a.get("id", ""):
				_err("unlock needs unknown adventure " + str(other))
	if a.has("rewards"):
		if typeof(a["rewards"]) != TYPE_DICTIONARY:
			_err("rewards must be an object")
		else:
			_outcomes(a["rewards"], "rewards", extra)
	if a.has("music"):
		_adventure_music(a["music"], extra)
	for n in a.get("nodes", []) if typeof(a.get("nodes")) == TYPE_ARRAY else []:
		if typeof(n) == TYPE_DICTIONARY and n.has("music"):
			_music_ref(n["music"], "node %s music" % str(n.get("id", "?")), extra)
	for pw in _ids_list(a.get("node_effect_pool", []), "node_effect_pool"):
		if not _is_power(pw, extra):
			_err("node_effect_pool: unknown power " + str(pw))
	if a.has("node_effects") and typeof(a["node_effects"]) != TYPE_BOOL:
		_err("node_effects must be true or false")
	if a.has("stop_tiers") and typeof(a["stop_tiers"]) != TYPE_BOOL:
		_err("stop_tiers must be true or false")
	_check_scaling(a.get("enemy_scaling", {}), "enemy_scaling")
	# "enemy_scaling_from": {"<enemy rules version>": {same keys}} (AdventureRun.enemy_scaling)
	var later = a.get("enemy_scaling_from", {})
	if typeof(later) != TYPE_DICTIONARY:
		_err("enemy_scaling_from must be an object")
	else:
		for v in later:
			if not str(v).is_valid_int():
				_err("enemy_scaling_from keys must be enemy rules versions such as \"4\"")
			else:
				var block = later[v]
				if typeof(block) == TYPE_DICTIONARY and block.has("prestige"):
					# "prestige": false keeps the block out of prestige runs (AdventureRun.enemy_scaling)
					if typeof(block["prestige"]) != TYPE_BOOL:
						_err("enemy_scaling_from %s prestige must be true or false" % str(v))
					block = block.duplicate()
					block.erase("prestige")
				_check_scaling(block, "enemy_scaling_from " + str(v))
	var mut = a.get("mutators", {})
	if typeof(mut) != TYPE_DICTIONARY:
		_err("mutators must be an object")
	else:
		for key in ["enemy_powers", "player_powers"]:
			for pw in _ids_list(mut.get(key, []), "mutators " + key):
				if not _is_power(pw, extra):
					_err("mutators: unknown power " + str(pw))
		if mut.has("enemy_nexus") and not _int_range(mut["enemy_nexus"], -50, 100):
			_err("mutators enemy_nexus must be -50 to 100")
		_card_items(mut.get("enemy_items", []), "mutators", extra)
	var champs = a.get("champions", [])
	if a.has("any_champion") and typeof(a["any_champion"]) != TYPE_BOOL:
		_err("any_champion must be true or false")
	if typeof(champs) != TYPE_ARRAY or (champs.is_empty() and not a.get("any_champion", false)):
		_err("needs at least one champion (or any_champion)")
		champs = []
	for ch in champs:
		if not _has(null, ch, extra, "champions") and not _has(null, ch, extra, "decks"):
			_err("unknown champion " + str(ch))
	var pools = a.get("pools", {})
	if typeof(pools) != TYPE_DICTIONARY:
		_err("pools must be an object")
		pools = {}
	for name in pools:
		for id in _ids_list(pools[name], "pool " + name):
			if name == "items":
				if not _has(null, id, extra, "items"):
					_err("item pool has unknown item " + str(id))
			elif name == "champions":
				if not _has(null, id, extra, "champions"):
					_err("champion pool has unknown champion " + str(id))
			elif _has(null, id, extra, "cards"):
				if db.cards.get(id, extra.get("cards", {}).get(id, {})).get("token", false):
					_err("pool %s contains token %s" % [name, id])
			elif not _is_power(id, extra):
				_err("pool %s has unknown id %s" % [name, id])
	var list = a.get("nodes")
	if typeof(list) != TYPE_ARRAY or list.is_empty():
		_err("needs at least one stop")
		return
	if list.size() > 80:
		_err("at most 80 stops")
	var nodes = {}
	for n in list:
		if typeof(n) != TYPE_DICTIONARY or typeof(n.get("id")) != TYPE_STRING or n["id"] == "":
			_err("every stop needs an id")
			return
		if nodes.has(n["id"]):
			_err("two stops are called " + n["id"])
		nodes[n["id"]] = n
	for n in list:
		var w = "stop " + n["id"]
		var t = n.get("type", "")
		if not Vocab.MAP_NODE_TYPES.has(t):
			_err("%s: type must be one of %s" % [w, Vocab.MAP_NODE_TYPES])
			continue
		if not _int_range(n.get("x", 0), 0, 60) or not _int_range(n.get("y", 0), 0, 20):
			_err(w + ": position out of range (x 0-60, y 0-20)")
		for x in _ids_list(n.get("next", []), w + " next"):
			if not nodes.has(x):
				_err("%s links to unknown stop %s" % [w, x])
		if Vocab.COMBAT_NODE_TYPES.has(t):
			var foe = n.get("enemy", {})
			if typeof(foe) != TYPE_DICTIONARY:
				_err(w + ": enemy must be an object")
				continue
			if typeof(foe.get("cards")) == TYPE_ARRAY:
				for cid in foe["cards"]:
					_card_ref(cid, extra)
			elif not _has(null, foe.get("deck", ""), extra, "decks"):
				_err(w + ": enemy needs a known deck")
			if not _int_range(foe.get("nexus", 20), 1, 200):
				_err(w + ": enemy Nexus must be 1 to 200")
			for pw in _ids_list(foe.get("powers", []), w + " powers"):
				if not _is_power(pw, extra):
					_err("%s: unknown power %s" % [w, pw])
			var fx = str(foe.get("effect", "none"))
			if fx != "none" and not _is_power(fx, extra):
				_err("%s: unknown enemy effect %s" % [w, fx])
			if not Vocab.PERSONALITIES.has(foe.get("personality", "midrange")):
				_err(w + ": unknown AI personality")
			_ai_weights(foe, w)
			if not Vocab.AI_LEVELS.has(foe.get("ai_level", "normal")):
				_err(w + ": ai_level must be easy, normal or hard")
			_card_items(foe.get("items", []), w, extra)
			if foe.has("gems") and not _int_range(foe["gems"], 1, 10):
				_err(w + ": enemy gems must be 1 to 10")
			if foe.has("spell_mana") and not _int_range(foe["spell_mana"], 0, 3):
				_err(w + ": enemy spell mana must be 0 to 3")
			for key in ["hand", "board"]:
				var ids = _ids_list(foe.get(key, []), w + " " + key)
				if ids.size() > (10 if key == "hand" else 6):
					_err("%s: enemy %s is too big" % [w, key])
				for cid in ids:
					_card_ref(cid, extra)
		if n.has("reward"):
			_reward(n["reward"], w, extra, pools)
		if t == "healer" and not _int_range(n.get("heal", 0), 0, 200):
			_err(w + ": heal must be 0 to 200")
		if t == "removal" and not _int_range(n.get("removals", 1), 1, 5):
			_err(w + ": removals must be 1 to 5")
		if n.has("tier") and not Vocab.STOP_TIERS.has(str(n["tier"])):
			_err(w + ": tier must be common, rare or epic")
		if t == "trader":
			if n.has("trader") and not _has(null, str(n["trader"]), extra, "stops"):
				_err("%s: unknown trader %s" % [w, str(n["trader"])])
			if n.has("services"):
				_services(n["services"], w, extra)
		if n.has("secret"):
			var sc = n["secret"]
			if typeof(sc) != TYPE_DICTIONARY or sc.is_empty():
				_err(w + ": secret must be an object of conditions")
			else:
				for k in sc:
					if not Vocab.SECRET_KEYS.has(k):
						_err("%s: unknown secret condition %s" % [w, k])
					elif k == "visited":
						for x in _ids_list(sc[k], w + " secret visited"):
							if not nodes.has(x):
								_err("%s: secret needs unknown stop %s" % [w, x])
					elif k == "flags":
						_ids_list(sc[k], w + " secret flags")
					elif k == "hint":
						if typeof(sc[k]) != TYPE_STRING:
							_err(w + ": secret hint must be text")
					elif not _int_range(sc[k], 0, 999):
						_err("%s: secret %s must be 0 to 999" % [w, k])
		if t == "event":
			var opts = n.get("event", {}).get("options", []) if typeof(n.get("event")) == TYPE_DICTIONARY else []
			if typeof(n.get("event")) == TYPE_DICTIONARY and n["event"].has("art") and typeof(n["event"]["art"]) != TYPE_STRING:
				_err(w + ": an event's art must be a scene picture name")
			if typeof(opts) != TYPE_ARRAY or opts.is_empty():
				_err(w + ": an event needs options")
			else:
				for i in range(opts.size()):
					var o = opts[i]
					if typeof(o) != TYPE_DICTIONARY:
						_err("%s option %d is not an object" % [w, i + 1])
						continue
					_event_option(o, "%s option %d" % [w, i + 1], extra, pools)
	var start = a.get("start", {})
	var starts = start.get("nodes", []) if typeof(start) == TYPE_DICTIONARY else []
	if typeof(starts) != TYPE_ARRAY or starts.is_empty():
		_err("needs a start stop")
		return
	for sid in starts:
		if not nodes.has(sid):
			_err("unknown start stop " + str(sid))
	if not _int_range(start.get("nexus", 20), 1, 200):
		_err("starting Nexus must be 1 to 200")
	var state = {}
	for sid in starts:
		if _loops(sid, nodes, "next", state):
			_err("a route loops back on itself")
			break
	var seen = {}
	var stack = starts.duplicate()
	while not stack.is_empty():
		var id = stack.pop_back()
		if seen.has(id) or not nodes.has(id):
			continue
		seen[id] = true
		var links = nodes[id].get("next", []) if typeof(nodes[id]) == TYPE_DICTIONARY else []
		if typeof(links) == TYPE_ARRAY:
			stack.append_array(links)
	for id in nodes:
		if not seen.has(id):
			_err("stop %s cannot be reached from the start" % id)

# One event option: label, cost, reward, and the wayfarer extras (requires, outcomes, fight, flags, text).
func _event_option(o, w, extra, pools):
	_reward(o.get("reward", {}), w, extra, pools)
	_cost(o.get("cost", {}), w)
	var req = o.get("requires", {})
	if typeof(req) != TYPE_DICTIONARY:
		_err(w + ": requires must be an object")
	else:
		for k in req:
			if not Vocab.EVENT_REQUIRES.has(k):
				_err("%s: unknown requirement %s" % [w, k])
			elif k in ["gold", "powers", "nexus", "wins", "hurt", "deck"] and not _int_range(req[k], 0, 999):
				_err("%s: requires %s must be 0 to 999" % [w, k])
			elif k == "champion" and not _has(null, str(req[k]), extra, "champions"):
				_err("%s: requires unknown champion %s" % [w, str(req[k])])
			elif k == "relic" and not _has(null, str(req[k]), extra, "relics"):
				_err("%s: requires unknown relic %s" % [w, str(req[k])])
	_ids_list(o.get("flags", []), w + " flags")
	if o.has("outcomes"):
		if typeof(o["outcomes"]) != TYPE_ARRAY or o["outcomes"].is_empty():
			_err(w + ": outcomes must be a list")
		else:
			for j in range(o["outcomes"].size()):
				var oc = o["outcomes"][j]
				var ow = "%s outcome %d" % [w, j + 1]
				if typeof(oc) != TYPE_DICTIONARY:
					_err(ow + " is not an object")
					continue
				if not _int_range(oc.get("weight", 1), 0, 1000):
					_err(ow + ": weight must be 0 to 1000")
				_reward(oc.get("reward", {}), ow, extra, pools)
				_cost(oc.get("cost", {}), ow)
				_ids_list(oc.get("flags", []), ow + " flags")
	if o.has("fight"):
		var f = o["fight"]
		var foe = f.get("enemy", {}) if typeof(f) == TYPE_DICTIONARY else null
		if typeof(foe) != TYPE_DICTIONARY:
			_err(w + ": fight needs an enemy")
		else:
			if typeof(foe.get("cards")) == TYPE_ARRAY:
				for cid in foe["cards"]:
					_card_ref(cid, extra)
			elif not _has(null, foe.get("deck", ""), extra, "decks"):
				_err(w + ": the fight's enemy needs a known deck")
			if not _int_range(foe.get("nexus", 20), 1, 200):
				_err(w + ": the fight's enemy Nexus must be 1 to 200")
			for pw in _ids_list(foe.get("powers", []), w + " fight powers"):
				if not _is_power(pw, extra):
					_err("%s: unknown power %s" % [w, pw])
			_reward(f.get("reward", {}), w + " fight", extra, pools)

func _cost(c, w):
	if typeof(c) != TYPE_DICTIONARY:
		_err(w + ": cost must be an object")
		return
	for k in c:
		if not k in ["gold", "nexus", "max_nexus"] or not _int_range(c[k], 0, 999):
			_err("%s: bad cost %s" % [w, k])

# Trader services (src/adventure/wayfarers.gd).
func _services(list, w, extra):
	if typeof(list) != TYPE_ARRAY or list.is_empty():
		_err(w + ": services must be a non-empty list")
		return
	for i in range(list.size()):
		var sv = list[i]
		var sw = "%s service %d" % [w, i + 1]
		if typeof(sv) != TYPE_DICTIONARY or not Vocab.TRADER_SERVICES.has(sv.get("service", "")):
			_err("%s: service must be one of %s" % [sw, Vocab.TRADER_SERVICES])
			continue
		_cost(sv.get("price", {}), sw + " price")
		var growth = sv.get("growth", 1.0)
		if not (typeof(growth) in [TYPE_INT, TYPE_FLOAT]) or growth < 1.0 or growth > 5.0:
			_err(sw + ": growth must be 1 to 5")
		for k in ["limit", "amount", "count", "percent", "pays", "pays_per_cost"]:
			if sv.has(k) and not _int_range(sv[k], 0, 999):
				_err("%s: %s must be 0 to 999" % [sw, k])
		if sv.has("min_rarity") and not sv["min_rarity"] in ["common", "rare", "epic", "legendary"]:
			_err(sw + ": min_rarity must be common, rare, epic or legendary")
		if sv.has("target") and not Vocab.REWARD_TARGETS.has(sv["target"]):
			_err(sw + ": unknown target")

# Curses and duos (src/adventure/run_extras.gd).
func _curse(c, extra):
	for k in c:
		if not Vocab.CURSE_FIELDS.has(k):
			_err("unknown field " + str(k))
	if typeof(c.get("text")) != TYPE_STRING or c.get("text", "") == "":
		_err("needs text")
	if not _int_range(c.get("heat"), 1, 5):
		_err("heat must be 1 to 5")
	var mut = c.get("mutators", {})
	if typeof(mut) != TYPE_DICTIONARY:
		_err("mutators must be an object")
		mut = {}
	for k in mut:
		if not Vocab.CURSE_MUTATORS.has(k):
			_err("unknown mutator " + str(k))
	for k in ["enemy_powers", "player_powers"]:
		for id in _ids_list(mut.get(k, []), k):
			if not _has(null, id, extra, "powers") and not _has(null, id, extra, "relics"):
				_err("unknown power " + str(id))
	if not Vocab.AI_LEVELS.has(mut.get("ai_level", "normal")):
		_err("ai_level must be easy, normal or hard")
	if not _int_range(mut.get("enemy_nexus", 0), -20, 50):
		_err("enemy_nexus must be -20 to 50")
	for k in ["enemy_nexus_percent", "enemy_power_percent"]:
		if not _int_range(mut.get(k, 0), -50, 200):
			_err(k + " must be -50 to 200")
	for part in ["start", "run"]:
		var keys = Vocab.CURSE_START if part == "start" else Vocab.CURSE_RUN
		var d = c.get(part, {})
		if typeof(d) != TYPE_DICTIONARY:
			_err(part + " must be an object")
			continue
		for k in d:
			if not keys.has(k):
				_err("unknown %s change %s" % [part, k])
			elif not _int_range(d[k], -999 if part == "start" else -100, 999 if part == "start" else 500):
				_err("%s %s is out of range" % [part, k])
	if c.has("unlock") and typeof(c["unlock"]) != TYPE_DICTIONARY:
		_err("unlock must be {adventures_won}")
	for k in _dict_of(c, "unlock"):
		if k != "adventures_won" or not _int_range(c["unlock"][k], 0, 999):
			_err("unlock only knows adventures_won (0-999)")
	if _dict_of(c, "mutators").is_empty() and _dict_of(c, "start").is_empty() and _dict_of(c, "run").is_empty():
		_err("a curse needs mutators, start or run changes")
	for k in ["encounter_effects", "elite_effects", "boss_effects", "final_effects"]:
		if not _int_range(mut.get(k, 0), 0, 5):
			_err(k + " must be 0 to 5")
	# Ascent levels (src/adventure/ascent.gd).
	if c.has("ascent") and not _int_range(c["ascent"], 1, 99):
		_err("ascent must be a level from 1 to 99")
	if c.has("replaces") and (not c.has("ascent") or not _has(null, str(c["replaces"]), extra, "curses")):
		_err("replaces needs an ascent level and names a known curse")
	if c.has("first_clear"):
		_bundle(c["first_clear"], "first_clear", extra, false)

func _duo(d, extra):
	for k in d:
		if not Vocab.DUO_FIELDS.has(k):
			_err("unknown field " + str(k))
	var has_pair = d.has("champions")
	if has_pair == d.has("match"):
		_err("needs either champions (a pair) or match (a rule)")
	if has_pair:
		var pair = d["champions"]
		if typeof(pair) != TYPE_ARRAY or pair.size() != 2 or typeof(pair[0]) != TYPE_STRING or typeof(pair[1]) != TYPE_STRING or pair[0] == pair[1]:
			_err("champions must be two different champions")
		else:
			for id in pair:
				if not _has(null, id, extra, "champions"):
					_err("unknown champion " + str(id))
	if d.has("match"):
		var m = d["match"]
		var ok = false
		if typeof(m) == TYPE_DICTIONARY and m.size() == 1:
			ok = ["region", "playstyle"].has(m.get("same", "")) or (typeof(m.get("any")) == TYPE_BOOL and m["any"]) \
				or (typeof(m.get("styles")) == TYPE_ARRAY and m["styles"].size() == 2)
		if not ok:
			_err("match must be {same: region|playstyle}, {styles: [a, b]} or {any: true}")
	for id in _ids_list(d.get("powers", []), "powers"):
		if not _has(null, id, extra, "powers") and not _has(null, id, extra, "relics"):
			_err("unknown power " + str(id))
	for k in _dict_of(d, "start"):
		if not Vocab.CURSE_START.has(k) or not _int_range(d["start"][k], -50, 200):
			_err("start %s must be nexus, gold, rerolls or revives, -50 to 200" % k)
	if not _int_range(d.get("priority", 0), 0, 1000):
		_err("priority must be 0 to 1000")

# Stops library (stops.json): the tier table, traders and library events.
func _stop(e, extra):
	var kind = e.get("kind", "")
	if not Vocab.STOP_KINDS.has(kind):
		_err("kind must be one of %s" % [Vocab.STOP_KINDS])
		return
	match kind:
		"tiers":
			var tiers = e.get("tiers", {})
			if typeof(tiers) != TYPE_DICTIONARY:
				_err("tiers must be an object")
				return
			for t in tiers:
				if not Vocab.STOP_TIERS.has(t) or typeof(tiers[t]) != TYPE_DICTIONARY:
					_err("tiers are common, rare and epic objects")
					continue
				for k in tiers[t]:
					if k == "min_rarity":
						if not tiers[t][k] in ["common", "rare", "epic", "legendary"]:
							_err("tier %s: bad min_rarity" % t)
					elif k == "price_mult":
						if not (typeof(tiers[t][k]) in [TYPE_INT, TYPE_FLOAT]) or tiers[t][k] < 0.1 or tiers[t][k] > 3.0:
							_err("tier %s: price_mult must be 0.1 to 3" % t)
					elif k in ["weight", "extra_options", "bonus_gold", "heal_bonus"]:
						if not _int_range(tiers[t][k], 0, 999):
							_err("tier %s: %s must be 0 to 999" % [t, k])
					else:
						_err("tier %s: unknown field %s" % [t, k])
			for t in _ids_list(e.get("types", []), "types"):
				if not Vocab.MAP_NODE_TYPES.has(t):
					_err("types: unknown stop type " + str(t))
		"trader":
			_services(e.get("services", []), "trader", extra)
			if e.has("weight") and not _int_range(e["weight"], 0, 1000):
				_err("weight must be 0 to 1000")
		"event":
			# Story deck fields (src/adventure/stories.gd).
			if e.has("weight") and not _int_range(e["weight"], 0, 1000):
				_err("weight must be 0 to 1000")
			if e.has("min_wins") and not _int_range(e["min_wins"], 0, 99):
				_err("min_wins must be 0 to 99")
			for k in ["road", "road_only", "story"]:
				if e.has(k) and typeof(e[k]) != TYPE_BOOL:
					_err(k + " must be true or false")
			if e.has("after") and typeof(e["after"]) != TYPE_STRING:
				_err("after must be a flag name")
			if e.get("road_only", false) and not e.get("road", false):
				_err("a road_only event needs road: true")
			var ev = e.get("event", {})
			var opts = ev.get("options", []) if typeof(ev) == TYPE_DICTIONARY else []
			if typeof(opts) != TYPE_ARRAY or opts.is_empty():
				_err("an event needs options")
				return
			for i in range(opts.size()):
				if typeof(opts[i]) != TYPE_DICTIONARY or typeof(opts[i].get("label")) != TYPE_STRING:
					_err("option %d needs a label" % (i + 1))
					continue
				_event_option(opts[i], "option %d" % (i + 1), extra, {})

func _reward(r, w, extra, pools):
	if typeof(r) != TYPE_DICTIONARY:
		_err(w + ": reward must be an object")
		return
	for k in r:
		if not Vocab.REWARD_KEYS.has(k):
			_err("%s: unknown reward %s" % [w, k])
	for cid in _ids_list(r.get("cards", []), w + " cards"):
		_card_ref(cid, extra)
	for pid in _ids_list(r.get("powers", []), w + " powers"):
		if not _is_power(pid, extra):
			_err("%s: unknown power %s" % [w, pid])
	if not Vocab.REWARD_CHOICES.has(r.get("choose", "")):
		_err(w + ": choose must be card, power, relic, item, champion or upgrade")
	if r.has("min_rarity") and not ["common", "rare", "epic", "legendary"].has(r["min_rarity"]):
		_err(w + ": min_rarity must be common, rare, epic or legendary")
	if r.has("copies") and not _int_range(r["copies"], 1, 3):
		_err(w + ": copies must be 1 to 3")
	if _text_of(r, "pool") != "" and not pools.has(r["pool"]) and r["pool"] != "guest_stars":   # built-in pool (guest_stars.gd)
		_err("%s: unknown pool %s" % [w, r["pool"]])
	if not Vocab.REWARD_TARGETS.has(r.get("target", "")):
		_err(w + ": target must be champion")
	if r.has("support_items") and not _int_range(r["support_items"], 0, 3):
		_err(w + ": support_items must be 0 to 3")
	if r.has("versions") and not _int_range(r["versions"], 1, 3):
		_err(w + ": versions must be 1 to 3")
	if r.has("then"):
		if typeof(r["then"]) != TYPE_DICTIONARY:
			_err(w + ": then must be a reward object")
		else:
			_reward(r["then"], w + " then", extra, pools)
	for k in ["gold", "heal", "max_nexus", "count", "revives", "rerolls"]:
		if r.has(k) and not _int_range(r[k], 0, 999):
			_err("%s: %s must be 0 to 999" % [w, k])
	if r.has("remove") and (not _int_range(r["remove"], 1, 5) or r.has("then")):
		_err(w + ": remove must be 1 to 5 and the last step (no then)")
	if r.has("curse") and not _has(null, str(r["curse"]), extra, "curses"):
		_err("%s: unknown curse %s" % [w, str(r["curse"])])

# One enemy_scaling block (also each enemy_scaling_from version block).
func _check_scaling(scaling, label):
	if typeof(scaling) != TYPE_DICTIONARY:
		_err(label + " must be an object")
	else:
		for k in scaling:
			if k == "nexus":
				var nm = scaling[k]
				if typeof(nm) != TYPE_DICTIONARY:
					_err(label + " nexus must be an object")
					continue
				for t in nm:
					if not Vocab.COMBAT_NODE_TYPES.has(t) or not typeof(nm[t]) in [TYPE_INT, TYPE_FLOAT] or float(nm[t]) < 0.1 or float(nm[t]) > 10:
						_err(label + " nexus %s must be encounter, elite or boss, 0.1 to 10" % str(t))
				continue
			if k == "stats_from_powers" or k == "threat":
				var sfp = scaling[k]
				if typeof(sfp) != TYPE_DICTIONARY:
					_err(label + " %s must be an object" % k)
					continue
				for k2 in sfp:
					if not Vocab.STATS_FROM_POWERS_KEYS.has(k2) or not typeof(sfp[k2]) in [TYPE_INT, TYPE_FLOAT] or float(sfp[k2]) < 0 or float(sfp[k2]) > 20:
						_err(label + " %s %s must be one of %s, 0 to 20" % [k, str(k2), Vocab.STATS_FROM_POWERS_KEYS])
				continue
			if not Vocab.ENEMY_SCALING_KEYS.has(k) or not typeof(scaling[k]) in [TYPE_INT, TYPE_FLOAT] or float(scaling[k]) < 0 or float(scaling[k]) > 200:
				_err(label + " %s must be one of %s, 0 to 200" % [str(k), Vocab.ENEMY_SCALING_KEYS])
