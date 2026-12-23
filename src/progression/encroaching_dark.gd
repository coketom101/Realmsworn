extends RefCounted
# The Encroaching Dark (22 Dec 2026, Thomas picked it from the "spice" list): a slow campaign on the painted world map.
# Every few runs the Dark takes one more place of the map. Adventures there play under a Dark curse (an enemy power),
# with more enemy Nexus and better loot; three wins there free the place for good loot and a dawn perk: a power that
# place's champions keep in every run from then on. Free enough places and the road to the Heart of the Dark opens (a
# mode of kind "dark_heart"); breaking the Heart frees every place at once and ends the chapter, until the Dark wakes
# again a little stronger.
#
# No UI here: src/ui/dark_ui.gd draws it, main calls it. Numbers, curses, perks and story lines: assets/dark/dark.json,
# written by tools/encroaching_dark.py. Places are those of src/content/world_maps.gd.
#
# The profile keeps it all in profile["dark"] (plain JSON):
#   chapter    1.., the chapter being played (0 = the Dark has never woken)
#   runs       finished runs since it first woke; every "until" below is counted in these
#   tick       runs since the last spread
#   next       the place the Dark reaches for ("" = none); a win there first turns it away
#   held       {place: {wins, age (spreads lived through), curses [power ids], since}}
#   freed      {place: {times, rank, until}}: rank is the perk's (1-2), `until` the run its safety ends. Never emptied.
#   warded     {place: until}: turned away before it fell
#   broken     places freed in this chapter; at heart_after the Heart's road opens
#   hearts     how often the Heart was broken
#   rest       the run the Dark wakes again after the Heart was broken (0 = awake)
#   news       story moments the world map has not shown yet: [{t, place, ...}]
#   seed       makes this profile's Dark its own
# Rolls are hashes of the seed and the run count, so the same profile always sees the same Dark.
#
# A run on a dark road carries run.state["dark"] = {place, level, curses, nexus (percent; nexus_boosted on Power Fantasy
# and above, RunPressure.boosted), pay (percent), run (AdventureRun.run_rule keys)}; the perks a champion brings ride in
# run.state["lasting"] (power ids). Both work like the rule season's powers (AdventureRun.season_powers): never held, never
# counted for the enemy's growth.
const WorldMaps = preload("res://src/content/world_maps.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")
const Stronghold = preload("res://src/progression/stronghold.gd")
const PATH = "res://assets/dark/dark.json"
const NEWS_MAX = 12

static var _data = null

static func data() -> Dictionary:
	if _data == null:
		var f = FileAccess.open(PATH, FileAccess.READ)
		_data = JSON.parse_string(f.get_as_text()) if f != null else {}
		if typeof(_data) != TYPE_DICTIONARY:
			_data = {}
	return _data

static func num(key) -> int:
	return int(data().get(key, 0))

# ---------- the state ----------
# The profile's campaign as it is: {} while the Dark has never woken.
static func state(profile) -> Dictionary:
	var s = profile.get("dark", {}) if typeof(profile) == TYPE_DICTIONARY else {}
	return s if typeof(s) == TYPE_DICTIONARY else {}

# Finished runs between two spreads: the beacon fires of your stronghold hold it back.
static func spread_every(profile) -> int:
	return num("spread_every") + Stronghold.extra(profile, "dark_runs")

static func awake(profile) -> bool:
	return int(state(profile).get("chapter", 0)) > 0 and int(state(profile).get("rest", 0)) == 0

static func _fresh(seed_value) -> Dictionary:
	return {"chapter": 0, "runs": 0, "tick": 0, "next": "", "held": {}, "freed": {}, "warded": {}, "broken": 0, "hearts": 0,
		"rest": 0, "news": [], "seed": int(seed_value)}

static func held(profile) -> Array:
	return state(profile).get("held", {}).keys()

static func is_held(profile, place) -> bool:
	return state(profile).get("held", {}).has(place)

static func threatened(profile) -> String:
	return str(state(profile).get("next", ""))

# Finished runs until the next spread (0 when nothing is coming: it rests, or it holds all it can and is at its darkest).
static func runs_left(profile) -> int:
	return max(1, spread_every(profile) - int(state(profile).get("tick", 0))) if awake(profile) else 0

# How dark a held place is: 0 Dusk, 1 Night, 2 Midnight (-1 = not held).
static func level_of(profile, place) -> int:
	if not is_held(profile, place):
		return -1
	return level_at(int(state(profile)["held"][place].get("age", 0)))

static func level_at(age) -> int:
	return clamp(int(age) / max(1, num("deepen_every")), 0, data().get("levels", [{}]).size() - 1)

static func level_info(level) -> Dictionary:
	var list = data().get("levels", [])
	return list[clamp(int(level), 0, list.size() - 1)] if not list.is_empty() else {}

static func wins_at(profile, place) -> int:
	return int(state(profile).get("held", {}).get(place, {}).get("wins", 0))

# The curses a held place's enemies fight under now (Midnight has two).
static func curses_at(db, profile, place) -> Array:
	var h = state(profile).get("held", {}).get(place, {})
	var n = int(level_info(level_of(profile, place)).get("curses", 1))
	return h.get("curses", []).filter(func(c): return db.powers.has(c)).slice(0, n)

# A freed place's safety left in runs (0 = the Dark may come back).
static func safe_left(profile, place) -> int:
	var s = state(profile)
	return max(0, int(s.get("freed", {}).get(place, {}).get("until", 0)) - int(s.get("runs", 0)))

# ---------- the map ----------
static func all_places() -> Array:
	var out = []
	for m in WorldMaps.maps():
		for p in m.get("places", []):
			out.append(p)
	return out

static func place_info(place) -> Dictionary:
	for p in all_places():
		if p["id"] == place:
			return p
	return {}

static func place_name(place) -> String:
	return str(place_info(place).get("name", place))

static func story(place, key) -> String:
	return str(data().get("places", {}).get(place, {}).get(key, ""))

# The places whose roads can be walked now: {place: [adventure ids]}. `locked`: Callable(adventure id) -> "" when open.
static func open_places(db, locked: Callable) -> Dictionary:
	var ids = db.adventures.keys().filter(func(a): return not db.adventures[a].get("generated", false) and str(locked.call(a)) == "")
	var g = WorldMaps.group(db.adventures, ids)
	g.erase(WorldMaps.OTHER)
	return g

static func _roll(s, salt, n) -> int:
	return abs(("%d|%s|%d" % [int(s.get("seed", 0)), salt, int(s.get("runs", 0))]).md5_text().substr(0, 7).hex_to_int()) % max(1, int(n))

# Where the Dark can go next, nearest to what it already holds first: an open place it doesn't hold, that isn't
# protected (the first roads of the game), safe or warded.
static func candidates(s, open) -> Array:
	var out = []
	var known = data().get("places", {})
	for p in open:
		if s["held"].has(p) or not known.has(p) or data().get("protected", []).has(p):
			continue
		if int(s["freed"].get(p, {}).get("until", 0)) > int(s["runs"]) or int(s["warded"].get(p, 0)) > int(s["runs"]):
			continue
		out.append(p)
	var where = {}   # place -> [map, position]
	for m in WorldMaps.maps():
		for p in m.get("places", []):
			where[p["id"]] = [m["id"], Vector2(float(p.get("x", 0.5)), float(p.get("y", 0.5)))]
	var far = {}
	for p in out:
		var best = 9.0   # another map
		for h in s["held"]:
			if where.has(h) and where[h][0] == where[p][0]:
				best = min(best, where[h][1].distance_to(where[p][1]))
		far[p] = best
	out.sort_custom(func(a, b): return [far[a], a] < [far[b], b])
	return out

# One of the three nearest (it creeps, but nobody can be sure where to).
static func _pick(s, open, salt) -> String:
	var list = candidates(s, open)
	if list.is_empty():
		return ""
	return list[_roll(s, salt, min(3, list.size()))] if not s["held"].is_empty() else list[_roll(s, salt, list.size())]

static func _news(s, entry):
	s["news"].append(entry)
	while s["news"].size() > NEWS_MAX:
		s["news"].pop_front()

static func _fall(db, s, place):
	var pool = data().get("curses", []).filter(func(c): return db.powers.has(c))
	var first = _roll(s, "curse|" + place, pool.size()) if not pool.is_empty() else 0
	var curses = [pool[first], pool[(first + 1 + _roll(s, "second|" + place, pool.size() - 1)) % pool.size()]] if pool.size() > 1 else pool.duplicate()
	s["held"][place] = {"wins": 0, "age": 0, "curses": curses, "since": int(s["runs"])}
	s["warded"].erase(place)

# ---------- it wakes, it spreads ----------
# Called when the world map opens (and after every run): wakes the Dark once the profile has won enough adventures, and
# again when its rest after the Heart is over. True when it woke now.
static func wake(db, profile, open, seed_value = 1) -> bool:
	var s = state(profile)
	if s.is_empty():
		if int(profile.get("adventures", {}).get("won", 0)) < num("wake_wins"):
			return false
		s = _fresh(seed_value)
	elif int(s["chapter"]) > 0 and (int(s["rest"]) == 0 or int(s["runs"]) < int(s["rest"])):
		return false
	for i in range(num("wake_places")):
		var p = _pick(s, open, "wake%d" % i)
		if p != "":
			_fall(db, s, p)
	if s["held"].is_empty():   # nothing it could take: it sleeps on
		return false
	s["chapter"] = int(s["chapter"]) + 1
	s["rest"] = 0
	s["tick"] = 0
	s["broken"] = 0
	s["next"] = _pick(s, open, "next")
	profile["dark"] = s
	_news(s, {"t": "woke", "place": s["held"].keys()[0], "places": s["held"].keys(), "chapter": s["chapter"]})
	return true

# One spread: every held place grows older, then the place it reached for falls (while there is room).
static func _spread(db, s, open) -> Dictionary:
	var out = {"fell": "", "darker": []}
	s["tick"] = 0
	for p in s["held"]:
		var before = level_at(s["held"][p]["age"])
		s["held"][p]["age"] = int(s["held"][p]["age"]) + 1
		if level_at(s["held"][p]["age"]) > before:
			out["darker"].append(p)
	if s["held"].size() < num("max_held"):
		var p = str(s["next"])
		if p == "" or not candidates(s, open).has(p):
			p = _pick(s, open, "next")
		if p != "":
			_fall(db, s, p)
			out["fell"] = p
			_news(s, {"t": "fell", "place": p})
	if not out["darker"].is_empty():
		_news(s, {"t": "darker", "place": out["darker"][0], "places": out["darker"]})
	s["next"] = _pick(s, open, "next") if s["held"].size() < num("max_held") else ""
	return out

# ---------- a run ----------
# At a new run's start: the Dark on an adventure's own road ({} anywhere else). Never on modes, generated maps or guided
# runs, and main skips shared run codes.
static func at_start(db, profile, run) -> Dictionary:
	var aid = str(run.state.get("adventure", ""))
	if not awake(profile) or not db.adventures.has(aid) or run.state.has("generated") or run.state.has("guided"):
		return {}
	var place = WorldMaps.place_of(aid, db.adventures[aid])["place"]
	if not is_held(profile, place):
		return {}
	var d = terms(db, profile, place)
	run.state["dark"] = d
	return d

# What a road in a held place plays by.
static func terms(db, profile, place) -> Dictionary:
	var level = level_of(profile, place)
	var info = level_info(level)
	return {"place": place, "level": level, "curses": curses_at(db, profile, place),
		"nexus": int(info.get("nexus", 0)) + chapter_nexus(profile), "nexus_boosted": int(info.get("nexus_boosted", 0)) + chapter_nexus(profile), "pay": int(info.get("pay", 0)),
		"run": {"reward_options": int(info.get("reward_options", 0)), "gold_percent": int(info.get("gold_percent", 0))}}

static func chapter_nexus(profile) -> int:
	return min(num("chapter_nexus_max"), max(0, int(state(profile).get("chapter", 1)) - 1) * num("chapter_nexus"))

# After a finished run (win or lose, any road): counts it, frees or loses ground. {} while the Dark is off or asleep,
# else {place, wins, need, freed, perk, reward, turned, fell, darker, woke, left} for the result page.
static func after_run(db, profile, run_state, open) -> Dictionary:
	var s = state(profile)
	if s.is_empty() or run_state.has("guided"):
		return {}
	s["runs"] = int(s["runs"]) + 1
	if not awake(profile):
		return {"woke": true} if wake(db, profile, open) else {}
	var out = {"place": "", "freed": false, "turned": false, "fell": "", "darker": []}
	var won = str(run_state.get("status", "")) == "won"
	if won and str(run_state.get("mode_id", "")) == str(data().get("mode", "?")):
		return {"heart": true, "places": break_heart(profile)}
	var dark = run_state.get("dark", {}) if typeof(run_state.get("dark")) == TYPE_DICTIONARY else {}
	var place = str(dark.get("place", ""))
	var aid = str(run_state.get("adventure", ""))
	if place != "" and is_held(profile, place):
		out["place"] = place
		out["need"] = num("wins_to_free")
		if won:
			var h = s["held"][place]
			h["wins"] = int(h["wins"]) + (num("nightmare_wins") if db.adventures.get(aid, {}).get("nightmare", false) else 1)
			out["wins"] = min(out["need"], h["wins"])
			if h["wins"] >= out["need"]:
				out.merge(release(s, place), true)
			out["left"] = runs_left(profile)
			return out   # a win on a dark road holds the Dark back: this run doesn't bring it nearer
		out["wins"] = wins_at(profile, place)
	elif won and s["next"] != "" and not run_state.has("generated") and db.adventures.has(aid) \
			and WorldMaps.place_of(aid, db.adventures[aid])["place"] == s["next"]:
		out["place"] = s["next"]
		out["turned"] = true
		s["warded"][s["next"]] = int(s["runs"]) + num("ward_runs")
		s["tick"] = 0
		s["next"] = _pick(s, open, "next")
		out["left"] = runs_left(profile)
		return out
	s["tick"] = int(s["tick"]) + 1
	if s["tick"] >= spread_every(profile):
		out.merge(_spread(db, s, open), true)
	out["left"] = runs_left(profile)
	return out

# A lamp an expedition carried into a held place (src/progression/expeditions.gd) counts as one win there, but never as
# the last: that one is yours. Returns the wins there now (0: nothing changed).
static func lamp(profile, place) -> int:
	if not is_held(profile, place) or wins_at(profile, place) >= num("wins_to_free") - 1:
		return 0
	state(profile)["held"][place]["wins"] = wins_at(profile, place) + 1
	return wins_at(profile, place)

# A held place goes free: its perk (a rank higher when it was freed before) and the reward main pays.
static func release(s, place, by_heart = false) -> Dictionary:
	s["held"].erase(place)
	var f = s["freed"].get(place, {"times": 0, "rank": 0, "until": 0})
	f["times"] = int(f["times"]) + 1
	f["rank"] = min(num("max_rank"), int(f["rank"]) + 1)
	f["until"] = int(s["runs"]) + num("safe_runs")
	s["freed"][place] = f
	s["broken"] = int(s["broken"]) + 1
	if str(s["next"]) == place:
		s["next"] = ""
	if not by_heart:
		_news(s, {"t": "freed", "place": place, "rank": f["rank"], "heart": int(s["broken"]) == num("heart_after")})
	return {"freed": true, "rank": f["rank"], "perk": perk_id(place, f["rank"]), "reward": data().get("free_reward", {}).duplicate()}

# ---------- the Heart ----------
# "" when the road to the Heart is open, else what is missing.
static func why_no_heart(profile) -> String:
	var s = state(profile)
	if s.is_empty():
		return "The Dark has not woken yet."
	if int(s["rest"]) > 0:
		return "The Heart is broken. The Dark is asleep."
	var need = num("heart_after") - int(s["broken"])
	return "" if need <= 0 else "Free %d more place%s from the Dark to find the way." % [need, "" if need == 1 else "s"]

# The Heart is broken: every held place goes free with its perk, and the chapter ends. Returns the places freed.
static func break_heart(profile) -> Array:
	var s = state(profile)
	if s.is_empty() or int(s["rest"]) > 0:
		return []
	var out = s["held"].keys()
	for p in out:
		release(s, p, true)
	s["hearts"] = int(s["hearts"]) + 1
	s["rest"] = int(s["runs"]) + num("rest_runs")
	s["next"] = ""
	s["tick"] = 0
	s["broken"] = 0
	_news(s, {"t": "dawn", "place": "heart", "places": out, "chapter": int(s["chapter"])})
	return out

# The bosses on the way to the Heart: the last stops of roads in freed places (Array of map nodes, at most n).
static func heart_bosses(db, profile, n, seed_value) -> Array:
	var freed = state(profile).get("freed", {})
	var list = []
	var ids = db.adventures.keys()
	ids.sort()
	for a in ids:
		var adv = db.adventures[a]
		if adv.get("generated", false) or not freed.has(WorldMaps.place_of(a, adv)["place"]):
			continue
		for node in adv.get("nodes", []):
			if node.get("type", "") == "boss" and node.get("next", []).is_empty() and not node.has("secret") and node.has("enemy"):
				list.append(node)
	var out = []
	while out.size() < n and not list.is_empty():
		out.append(list.pop_at(("%d|heart|%d" % [int(seed_value), out.size()]).md5_text().substr(0, 7).hex_to_int() % list.size()))
	return out

# Turns a generated boss road into the road to the Heart: bosses of the freed lands, then the king. Every enemy plays
# under one curse; the king keeps a full boss's Nexus.
static func build_heart(db, profile, adv, seed_value) -> void:
	var bosses = adv["nodes"].filter(func(n): return n["type"] == "boss")
	var final = bosses.filter(func(n): return n.get("next", []).is_empty())
	var way = bosses.filter(func(n): return not n.get("next", []).is_empty())
	var from = heart_bosses(db, profile, way.size(), seed_value)
	for i in range(from.size()):
		var nexus = int(way[i]["enemy"].get("nexus", 20))
		way[i]["enemy"] = from[i]["enemy"].duplicate(true)
		way[i]["enemy"]["nexus"] = min(nexus, int(way[i]["enemy"].get("nexus", nexus)))
		way[i]["enemy"]["phase"] = "none"   # only the king changes shape
		way[i]["enemy"].erase("loot")
		way[i]["name"] = "%s, Hollowed" % str(from[i].get("name", "The Lost")).get_slice(",", 0)
	var king = data().get("king", {})
	for n in final:
		for k in king:
			n[k] = king[k].duplicate(true) if typeof(king[k]) in [TYPE_DICTIONARY, TYPE_ARRAY] else king[k]
	var pool = data().get("curses", []).filter(func(c): return db.powers.has(c))
	if not pool.is_empty():
		var mut = adv.get("mutators", {}).duplicate(true)
		mut["enemy_powers"] = mut.get("enemy_powers", []) + [pool[("%d|heart curse" % int(seed_value)).md5_text().substr(0, 7).hex_to_int() % pool.size()]]
		var more = chapter_nexus(profile)
		if more > 0:
			mut["enemy_nexus_percent"] = int(mut.get("enemy_nexus_percent", 0)) + more
		adv["mutators"] = mut
	adv["region"] = "The Dark"
	adv["dark_heart"] = true

# ---------- dawn perks ----------
static func perk_id(place, rank) -> String:
	var base = str(data().get("places", {}).get(place, {}).get("perk", ""))
	return base if int(rank) <= 1 or base == "" else "%s^%d" % [base, int(rank) - 1]   # rank II = the "^1" version (Prestige)

# Whether a place's perk works for a champion of this region.
static func perk_fits(place, region) -> bool:
	var row = data().get("places", {}).get(place, {})
	return bool(row.get("everyone", false)) or region in place_info(place).get("regions", []) or region in row.get("also", [])

# Who a place's perk is for, in words.
static func perk_for(place) -> String:
	if data().get("places", {}).get(place, {}).get("everyone", false):
		return "every champion"
	return "%s champions" % ", ".join(PackedStringArray(place_info(place).get("regions", [place]).map(func(r): return str(r).trim_prefix("The "))))

# The perks a champion brings to a run.
static func perks_of(db, profile, champions) -> Array:
	var out = []
	var freed = state(profile).get("freed", {})
	for place in freed:
		var id = perk_id(place, freed[place].get("rank", 1))
		if db.ability_source(id) == null or out.has(id):
			continue
		if champions.any(func(c): return db.champions.has(c) and perk_fits(place, str(db.champions[c].get("region", "")))):
			out.append(id)
	return out

# The painting a run plays before: its place as the Dark left it, the Heart on the road there, "" on any other road.
static func painting(run_state) -> String:
	if str(run_state.get("mode_id", "")) == str(data().get("mode", "?")):
		return ArtFolder.find("dark", "heart")
	var d = run_state.get("dark", {})
	return ArtFolder.find("dark", str(d["place"])) if typeof(d) == TYPE_DICTIONARY and d.has("place") else ""

# ---------- story moments ----------
static func take_news(profile) -> Array:
	var s = state(profile)
	var out = s.get("news", [])
	if not s.is_empty():
		s["news"] = []
	return out
