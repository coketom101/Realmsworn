extends RefCounted
# Play-style counters (Thomas, 2026-12-08: "can counter be placed for other champions too if that's their play
# style"): the numbers your champions play around, shown under your deck pile in battle (main._deck_pile).
# For each of your champions (in deck, hand, board or graveyard): the counters its cards and forms keep (Worship,
# Bombs gone off, Wyrm feasts...), with their values now. The level-up counter each portrait of the champion
# tracker (src/ui/champion_tracker.gd) already rings is left out.
#   items(game, p) -> [{"text", "counter", "value"}...]   (pure, tested)
#   line(game, p)  -> "Worship 2  Calm 1" ("" when there is nothing to track)
const CardView = preload("res://src/ui/card_view.gd")
const MAX_ITEMS = 3
# counters the engine keeps for its own book-keeping: never worth a place on the screen
const SKIP_PREFIX = ["chord", "gf_", "key_change", "din_restart", "_"]

static func champions_of(game, p) -> Array:
	var db = game.db
	var out = []
	var ids = _cards_of(game, p)
	ids.append_array(game.players[p].get("dead", []))
	for id in ids:
		var base = db.base_of(db.strip_mods(str(id)))
		var c = db.cards.get(base, {})
		if c.get("champion", false) and not out.has(base):
			out.append(base)
	return out

static func _skip(name) -> bool:
	for pre in SKIP_PREFIX:
		if str(name).begins_with(pre):
			return true
	return false

# The counters a champion's cards read or add to: its own level-up rules, then the abilities of every form.
static func counters_of(db, champ) -> Array:
	var cards = [champ]
	var todo = [champ]
	while not todo.is_empty() and cards.size() < 12:
		for form in db.level_forms(db.cards.get(todo.pop_back(), {})):
			if form != "" and db.cards.has(form) and not cards.has(form):
				cards.append(form)
				todo.append(form)
	var out = []
	var re = RegEx.create_from_string('"counter":\\s*"([a-z0-9_]+)"')
	# a later form's own level-up counters mean nothing yet (Hinako's next Trials), though its abilities count them
	var later = {}
	for id in cards:
		if id != champ:
			for m in re.search_all(JSON.stringify([db.cards[id].get("level_up", {}), db.cards[id].get("level_paths", [])])):
				later[m.get_string(1)] = true
	for id in cards:
		var c = db.cards[id]
		# level-up rules only of the form it is now, abilities of every form
		var parts = [c.get("abilities", [])]
		if id == champ:
			parts += [c.get("level_up", {}), c.get("level_paths", [])]
		for m in re.search_all(JSON.stringify(parts)):
			var name = m.get_string(1)
			if not out.has(name) and not _skip(name) and name != "self_kills" and (not later.has(name) or id == champ):
				out.append(name)
	return out

static func items(game, p) -> Array:
	var out = []
	var shown = {"self_kills": true}
	# the counters the champion tracker's rings already show
	for cid in _cards_of(game, p):
		if game.db.cards.get(cid, {}).get("champion", false):
			var prog = game.level_progress(p, cid)
			if prog != null:
				shown[str(prog["counter"])] = true
	for champ in champions_of(game, p):
		for name in counters_of(game.db, champ):
			if shown.has(name):
				continue
			shown[name] = true
			var v = int(game.players[p]["counters"].get(name, 0))
			out.append({"text": "%s %d" % [_short(name, champ), v], "counter": name, "value": v})
	# numbers already moving first (stable: each champion's own order otherwise)
	var moving = out.filter(func(it): return it["value"] != 0)
	moving.append_array(out.filter(func(it): return it["value"] == 0))
	# star power meters fill the places left, and always get one: the meter nearest to going off
	var bars = meters(game, p).filter(func(it): return not shown.has(it["counter"]))
	if bars.is_empty():
		return moving.slice(0, MAX_ITEMS)
	var list = moving.slice(0, MAX_ITEMS - 1)
	list.append_array(bars.slice(0, MAX_ITEMS - list.size()))
	return list

# The meters of the star powers you hold ("every 5th equip ...", tools/star_dynamic): how far each is on its way,
# "Masterwork 3/5", the ones nearest to going off first.
static func meters(game, p) -> Array:
	var out = []
	var seen = {}
	for id in game.players[p].get("powers", []):
		var src = game.db.ability_source(str(id).get_slice("#", 0))
		if src == null or not ["star_power", "bonus_star"].has(str(src.get("kind", ""))):
			continue
		for a in src.get("abilities", []):
			if not str(a.get("trigger", "")) in ["counter_added", "count_raised"]:
				continue
			for c in a.get("conditions", []):
				var left = c.get("left") if typeof(c) == TYPE_DICTIONARY else null
				if typeof(left) != TYPE_DICTIONARY or typeof(left.get("counter_steps")) != TYPE_STRING or seen.has(left["counter_steps"]):
					continue
				var name = left["counter_steps"]
				var goal = int(left.get("every", 1)) if typeof(left.get("every", 1)) != TYPE_DICTIONARY else 1
				if goal < 2 or _skip(name):
					continue
				seen[name] = true
				var v = posmod(int(game.players[p]["counters"].get(name, 0)), goal)
				out.append({"text": "%s %d/%d" % [_short(name, _owner(src)), v, goal], "counter": name, "value": v, "goal": goal})
	var order = range(out.size())
	order.sort_custom(func(a, b):
		var x = out[a]["goal"] - out[a]["value"]
		var y = out[b]["goal"] - out[b]["value"]
		return x < y if x != y else a < b)
	return order.map(func(i): return out[i])

# The word a meter's counter starts with and the screen leaves out ("orla_masterwork" reads "Masterwork").
static func _owner(src) -> String:
	return "bonus" if src.get("kind", "") == "bonus_star" else str(src.get("champion", "")).get_slice("champ_", 1)


static func _cards_of(game, p) -> Array:
	var pl = game.players[p]
	var ids = []
	for u in pl["board"]:
		ids.append(u["card"])
	ids.append_array(pl["hand"])
	ids.append_array(pl["deck"])
	return ids

# A counter's name, short enough for the pile ("spells cast" -> "Spells cast").
static func _short(name, champ = "") -> String:
	# "hinako_worship" on Hinako's own cards reads "Worship"
	var own = str(champ).get_slice(":", str(champ).get_slice_count(":") - 1).get_slice("_", 0) + "_"
	if champ != "" and str(name).begins_with(own) and str(name).length() > own.length():
		name = str(name).substr(own.length())
	var t = str(CardView.counter_text(name))
	if t.length() > 18:
		t = str(name).replace("_", " ")
	return t.substr(0, 1).to_upper() + t.substr(1)

static func parts(game, p) -> Array:
	var out = []
	for it in items(game, p):
		out.append(it["text"])
	return out

static func line(game, p) -> String:
	return "  ".join(PackedStringArray(parts(game, p)))
