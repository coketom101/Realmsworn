extends RefCounted
# Expeditions (2026-12-22, Thomas): champions you are not playing go out on missions for a few hours and come back with
# loot and a story. Data: assets/expeditions/expeditions.json (tools/expeditions.py); page: src/ui/expeditions_screen.gd.
#
# Time is real time, and playing makes it pass faster: every adventure you finish brings everyone "hurry_hours" nearer
# (after_run). Nobody ever gets hurt or lost: the worst a mission can end is with half the loot. A champion who is away
# can still be played: starting an adventure with one calls them home (recall), and the others carry on without them.
#
# profile["expeditions"] (made by the first visit to the page):
#   seed, made     every mission is a hash of the seed and its number, so a profile's boards are its own
#   board, stamp   the missions on offer: {id, kind, place, length, title, wants}, and the board's half-day
#   away           [{mission, party, back (unix), odds, roll}]; odds and roll are settled when they set out
#   done, seen     expeditions finished; champion id -> how often they went
#   paid           how many MILESTONES of different travellers were paid
#   keepsakes      place id -> [keepsake keys]
#   journal        the last stories, newest first: {title, place, party, outcome, text, loot, keepsake, at}
const ChampionFilters = preload("res://src/content/champion_filters.gd")
const WorldMaps = preload("res://src/content/world_maps.gd")
const EncroachingDark = preload("res://src/progression/encroaching_dark.gd")
const Rng = preload("res://src/engine/rng.gd")
const Stronghold = preload("res://src/progression/stronghold.gd")
const PATH = "res://assets/expeditions/expeditions.json"
const HOUR = 3600

static var _data = {}

static func data() -> Dictionary:
	if _data.is_empty():
		var f = FileAccess.open(PATH, FileAccess.READ)
		var parsed = JSON.parse_string(f.get_as_text()) if f != null else null
		_data = parsed if parsed is Dictionary else {"numbers": {}, "kinds": {}, "lengths": {}, "keepsakes": {}}
	return _data

static func num(key) -> int:
	return int(data()["numbers"].get(key, 0))

static func state(profile) -> Dictionary:
	var s = profile.get("expeditions", {})
	return s if typeof(s) == TYPE_DICTIONARY else {}

static func kind(id) -> Dictionary:
	return data()["kinds"].get(id, {})

static func length(id) -> Dictionary:
	return data()["lengths"].get(id, {})

# "" when expeditions are open, else what is missing.
static func why_closed(prog) -> String:
	var n = 0
	for id in prog.db.champions:
		if prog.is_unlocked(id):
			n += 1
			if n >= num("min_champions"):
				return ""
	return "Unlock %d champions first: some have to stay at home." % num("min_champions")

# ---------- the board ----------
static func _roll(s, salt, n) -> int:
	return abs(("%d|%s" % [int(s.get("seed", 0)), salt]).md5_text().substr(0, 7).hex_to_int()) % max(1, int(n))

static func _pick(s, salt, list) -> Variant:
	return null if list.is_empty() else list[_roll(s, salt, list.size())]

# Every place of the world map whose adventures are loaded (packs that are off have none).
static func places(db) -> Array:
	var g = WorldMaps.group(db.adventures, db.adventures.keys())
	g.erase(WorldMaps.OTHER)
	return data()["keepsakes"].keys().filter(func(p): return g.has(p))

# The board for now: made on the first visit, new every "board_hours", and topped up after a mission was taken.
# While the Dark holds a place, one mission is a lamp to carry there.
static func board(db, profile, now) -> Array:
	var s = state(profile)
	profile["expeditions"] = s
	var fresh = {"seed": absi(int(now) * 7919 + db.champions.size()) % 1000000, "made": 0, "board": [], "stamp": -1, "away": [], "done": 0,
		"seen": {}, "paid": 0, "keepsakes": {}, "journal": []}
	for k in fresh:   # (an imported save may lack a part)
		if not s.has(k) or (typeof(s[k]) != typeof(fresh[k]) and not (fresh[k] is int and s[k] is float)):
			s[k] = fresh[k]
	var stamp = int(now) / (num("board_hours") * HOUR)
	if int(s["stamp"]) != stamp:
		s["stamp"] = stamp
		s["board"] = []
	var open = places(db)
	var held = EncroachingDark.held(profile).filter(func(p): return open.has(p))
	var tries = 0
	while s["board"].size() < num("offers") and tries < 60 and not open.is_empty():
		tries += 1
		s["made"] = int(s["made"]) + 1
		var lamp = not held.is_empty() and not _has_kind(s, "lamp")
		var m = _mission(s, int(s["made"]), held if lamp else open, lamp)
		if not s["board"].any(func(o): return o["place"] == m["place"] or o["kind"] == m["kind"]):
			s["board"].append(m)
	return s["board"]

static func _has_kind(s, k) -> bool:
	return s["board"].any(func(m): return m["kind"] == k) or s["away"].any(func(a): return a["mission"]["kind"] == k)

static func _mission(s, id, from, lamp) -> Dictionary:
	var salt = "m%d" % id
	var kinds = data()["kinds"].keys().filter(func(k): return bool(kind(k).get("dark", false)) == lamp)
	var k = _pick(s, salt + "k", kinds)
	var wishes = kind(k)["wants"].duplicate()
	var wants = []
	for i in range(2):
		wants.append(wishes.pop_at(_roll(s, salt + "w%d" % i, wishes.size())))
	return {"id": id, "kind": k, "place": _pick(s, salt + "p", from), "length": ["short", "medium", "medium", "long", "long"][_roll(s, salt + "l", 5)],
		"title": _pick(s, salt + "t", kind(k)["names"]), "wants": wants}

static func mission(profile, id) -> Dictionary:
	for m in state(profile).get("board", []):
		if int(m["id"]) == int(id):
			return m
	return {}

static func want_text(want) -> String:
	return ChampionFilters.label_of(str(want).get_slice(":", 1))

static func want_hint(want) -> String:
	return ChampionFilters.hint_of(str(want).get_slice(":", 1))

static func hook(m) -> String:
	return _sentences(str(kind(m["kind"]).get("hook", "")).replace("{place}", say_place(m["place"])))

# ---------- who goes ----------
static func meets(db, champ, want) -> bool:
	var v = str(want).get_slice(":", 1)
	return ChampionFilters.themes(db, champ).has(v) if str(want).begins_with("theme:") else ChampionFilters.playstyle(db, champ) == v

static func is_local(db, champ, place) -> bool:
	var c = db.champions.get(champ, {})
	var regions = EncroachingDark.place_info(place).get("regions", [])
	return regions.has(c.get("region", "")) or regions.has(c.get("homeland", ""))

# How well a party suits a mission, 0 to 1: its two wishes and someone from the place are two thirds of it, the
# party's levels against what the length asks the rest.
static func fit(prog, m, party) -> float:
	if party.is_empty():
		return 0.0
	var met = 0
	for w in m["wants"]:
		met += 1 if party.any(func(c): return meets(prog.db, c, w)) else 0
	met += 1 if party.any(func(c): return is_local(prog.db, c, m["place"])) else 0
	var levels = 0
	for c in party:
		levels += prog.level(c)
	var len = length(m["length"])
	var strong = clamp(float(levels) / (float(len["level"]) * float(len["size"])), 0.0, 1.0)
	return 0.66 * met / float(m["wants"].size() + 1) + 0.34 * strong

# {hard, good, great} in percent.
static func odds(prog, m, party) -> Dictionary:
	var f = fit(prog, m, party)
	var great = int(round(5.0 + 55.0 * f * f))
	var hard = int(round(55.0 * (1.0 - f)))
	return {"hard": hard, "good": 100 - hard - great, "great": great}

static func away_of(profile, champ) -> Dictionary:
	for a in state(profile).get("away", []):
		if a["party"].has(champ):
			return a
	return {}

# The champions who could go now: unlocked, at home and not in the adventure under way (busy: one champion or a list).
static func at_home(prog, profile, busy = []) -> Array:
	var off = busy if busy is Array else [busy]
	return prog.db.champions.keys().filter(func(c): return not off.has(c) and prog.is_unlocked(c) and away_of(profile, c).is_empty())

# The party that suits a mission best, one champion at a time. Between equals someone who never went goes first.
static func best_party(prog, profile, m, busy = []) -> Array:
	var party = []
	var free_ones = at_home(prog, profile, busy)
	var seen = state(profile).get("seen", {})
	for i in range(int(length(m["length"])["size"])):
		var best = ""
		var top = -1.0
		for c in free_ones:
			if party.has(c):
				continue
			var v = fit(prog, m, party + [c]) - min(9, int(seen.get(c, 0))) * 0.004
			if v > top:
				top = v
				best = c
		if best != "":
			party.append(best)
	return party

# ---------- out and back ----------
static func slots(profile) -> int:
	var done = int(state(profile).get("done", 0))
	return data()["numbers"]["slots"].filter(func(n): return done >= int(n)).size() + Stronghold.extra(profile, "expedition_slots")

static func why_not(prog, profile, id, party, busy = []) -> String:
	var m = mission(profile, id)
	if m.is_empty():
		return "That mission is gone."
	if state(profile)["away"].size() >= slots(profile):
		return "Every expedition is out. Wait for one to come back."
	if party.is_empty():
		return "Choose who goes."
	if party.size() > int(length(m["length"])["size"]):
		return "Too many for this mission."
	var home = at_home(prog, profile, busy)
	for c in party:
		if not home.has(c):
			return "%s can't go now." % short_name(prog.db, c)
	return ""

static func send(prog, profile, id, party, now, busy = []) -> bool:
	if why_not(prog, profile, id, party, busy) != "":
		return false
	var s = state(profile)
	var m = mission(profile, id)
	s["board"].erase(m)
	s["away"].append({"mission": m, "party": party.duplicate(), "sent": int(now), "back": int(now) + int(length(m["length"])["hours"]) * HOUR,
		"odds": odds(prog, m, party), "roll": _roll(s, "o%d" % int(m["id"]), 100)})
	return true

# An adventure begins with this champion: they come home at once, with nothing. Returns true when they were away.
static func recall(profile, champ) -> bool:
	var a = away_of(profile, champ)
	if a.is_empty():
		return false
	a["party"].erase(champ)
	if a["party"].is_empty():
		state(profile)["away"].erase(a)
	return true

# The hours a finished adventure takes off everyone's way.
static func hurry(profile) -> int:
	return num("hurry_hours") + Stronghold.extra(profile, "expedition_hours")

# A finished adventure brings everyone nearer.
static func after_run(profile):
	for a in state(profile).get("away", []):
		a["back"] = int(a["back"]) - hurry(profile) * HOUR

static func seconds_left(a, now) -> int:
	# a clock set back must not strand anyone: nobody is ever further away than their mission is long
	return clampi(int(a["back"]) - int(now), 0, int(length(a["mission"]["length"]).get("hours", 0)) * HOUR)

static func waiting(profile, now) -> Array:
	return state(profile).get("away", []).filter(func(a): return seconds_left(a, now) == 0)

static func time_text(seconds) -> String:
	var m = int(ceil(seconds / 60.0))
	if m <= 0:
		return "Back"
	return "%d min" % m if m < 60 else ("%d h" % (m / 60) if m % 60 == 0 else "%d h %d min" % [m / 60, m % 60])

static func outcome(a) -> String:
	var roll = int(a["roll"])
	if roll < int(a["odds"]["hard"]):
		return "hard"
	return "great" if roll >= 100 - int(a["odds"]["great"]) else "good"

# What a mission can bring: {currency: amount at a good end}, for the page and for collect.
static func loot(m, percent = 100) -> Dictionary:
	var out = {}
	var units = float(length(m["length"])["units"])
	var table = kind(m["kind"])["loot"]
	for k in table:
		if k == "star":
			continue
		var n = int(round(units * float(table[k]) * percent / 100.0))
		if n > 0:
			out[k] = n
	return out

static func xp(m) -> int:
	return int(length(m["length"])["xp"]) * int(kind(m["kind"]).get("xp_percent", 100)) / 100

# Someone is back: pays the loot and XP, writes the story in the journal and returns it as a report (journal entry +
# {xp, levels, relic, first, set, light, milestones}).
static func collect(prog, profile, a, now) -> Dictionary:
	var s = state(profile)
	if not s.get("away", []).has(a) or seconds_left(a, now) > 0:
		return {}
	s["away"].erase(a)
	var m = a["mission"]
	var how = outcome(a)
	var salt = "c%d" % int(m["id"])
	var r = {"title": m["title"], "kind": m["kind"], "place": m["place"], "party": a["party"].duplicate(), "outcome": how, "at": int(now), "keepsake": "", "loot": {}}
	var extra = {"xp": int(round(xp(m) * (100 + Stronghold.extra(profile, "champion_xp_percent")) / 100.0)), "levels": {}, "relic": "", "first": [], "set": false, "light": 0, "milestones": []}
	r["text"] = _story(prog.db, s, a, how, salt)
	var pays = loot(m, int(data()["numbers"]["loot_percent"][how]))
	if how == "great" and kind(m["kind"])["loot"].has("star") and m["length"] != "short":
		pays["star_crystals"] = int(kind(m["kind"])["loot"]["star"])
	for c in a["party"]:
		extra["levels"][c] = prog.add_xp(c, extra["xp"])
		if int(s["seen"].get(c, 0)) == 0:
			extra["first"].append(c)
			for k in data()["numbers"]["first_trip"]:
				pays[k] = int(pays.get(k, 0)) + int(data()["numbers"]["first_trip"][k])
		s["seen"][c] = int(s["seen"].get(c, 0)) + 1
	if kind(m["kind"]).get("relic", false) and _roll(s, salt + "r", 100) < int(data()["numbers"]["relic_percent"][how]):
		extra["relic"] = _relic(prog, s, salt)
	if _roll(s, salt + "s", 100) < int(data()["numbers"]["keepsake_percent"][how]):
		r["keepsake"] = _find_keepsake(s, m["place"], salt)
		if r["keepsake"] != "" and missing(profile, m["place"]).is_empty():
			extra["set"] = true
			_add(pays, data()["numbers"]["set_reward"])
	if kind(m["kind"]).get("dark", false) and how != "hard":
		extra["light"] = EncroachingDark.lamp(profile, m["place"])
	extra["milestones"] = _milestones(s, pays)
	for k in pays:
		if k == "fragments":   # the travellers' own, shared out
			for c in a["party"]:
				var got = prog.gain(c, k, max(1, int(pays[k]) / a["party"].size()))
				_add(r["loot"], {got["key"]: got["amount"]})
		else:
			prog.add_currency(k, int(pays[k]))
			_add(r["loot"], {k: int(pays[k])})
	var stone = Stronghold.trip_stone(m["length"])   # for the walls at home
	Stronghold.add_stone(profile, stone)
	_add(r["loot"], {"stone": stone})
	s["done"] = int(s["done"]) + 1
	s["journal"].push_front(r)
	while s["journal"].size() > num("journal_max"):
		s["journal"].pop_back()
	return r.merged(extra)

static func _add(to: Dictionary, more: Dictionary):
	for k in more:
		to[k] = int(to.get(k, 0)) + int(more[k])

# Rewards for how many different champions have been out, each paid once.
static func _milestones(s, pays) -> Array:
	var out = []
	var list = data()["milestones"]
	while int(s["paid"]) < list.size() and s["seen"].size() >= int(list[int(s["paid"])][0]):
		_add(pays, list[int(s["paid"])][1])
		out.append(int(list[int(s["paid"])][0]))
		s["paid"] = int(s["paid"]) + 1
	return out

# The next milestone as [travellers needed, reward], [] when all are paid.
static func next_milestone(profile) -> Array:
	var i = int(state(profile).get("paid", 0))
	return data()["milestones"][i] if i < data()["milestones"].size() else []

# A common or rare relic anyone can wear, one you don't own first.
static func _relic(prog, s, salt) -> String:
	var ids = prog.db.relics.keys().filter(func(id):
		var r = prog.db.relics[id]
		return not str(id).contains("+") and r.get("champion", "") == "" and not r.get("trophy", false) and ["common", "rare"].has(r.get("rarity", "common")))
	ids.sort()
	var fresh = ids.filter(func(id): return prog.owned(id) == 0)
	var id = _pick(s, salt + "relic", fresh if not fresh.is_empty() else ids)
	if id == null:
		return ""
	prog.grant_relic(id)
	return id

# ---------- keepsakes ----------
static func missing(profile, place) -> Array:
	var have = state(profile).get("keepsakes", {}).get(place, [])
	return data()["keepsakes"].get(place, []).filter(func(k): return not have.has(k["key"]))

static func keepsake(place, key) -> Dictionary:
	for k in data()["keepsakes"].get(place, []):
		if k["key"] == key:
			return k
	return {}

static func keepsake_count(profile) -> int:
	var n = 0
	for p in state(profile).get("keepsakes", {}):
		n += state(profile)["keepsakes"][p].size()
	return n

static func _find_keepsake(s, place, salt) -> String:
	var k = _pick(s, salt + "keep", missing({"expeditions": s}, place))
	if k == null:
		return ""
	if not s["keepsakes"].has(place):
		s["keepsakes"][place] = []
	s["keepsakes"][place].append(k["key"])
	return k["key"]

# ---------- the story ----------
const TITLES = ["The", "Old", "Specimen", "Mother", "Sister", "Brother", "Father", "Sir", "Ser", "Lady", "Queen", "King", "Saint", "Captain", "Madame", "Dr."]

# A champion's name without what comes after it: "Wynn Harrow", "Mother Morel".
static func short_name(db, champ) -> String:
	var n = str(db.champions.get(champ, {}).get("name", "Someone")).split(",")[0]
	for cut in [" the ", " of ", " and "]:
		n = n.get_slice(cut, 0)
	return n

# What the others call them: the first name, or a title with its name.
static func call_name(db, champ) -> String:
	var words = short_name(db, champ).split(" ")
	return words[0] if words.size() == 1 or not TITLES.has(words[0]) else words[0] + " " + words[1]

# A place inside a sentence: "the Rift", "Frostmere".
static func say_place(place) -> String:
	var own = str(data().get("say", {}).get(place, ""))
	if own != "":
		return own
	var n = EncroachingDark.place_name(place)
	return "the " + n.substr(4) if n.begins_with("The ") else n

# Capitals where a name put at the start of a sentence lost them.
static func _sentences(text: String) -> String:
	var out = text
	for stop in ["", ". ", "? ", "! "]:
		var at = 0 if stop == "" else out.find(stop)
		while at >= 0:
			var i = at + stop.length()
			if i < out.length():
				out = out.substr(0, i) + out[i].to_upper() + out.substr(i + 1)
			at = out.find(stop, i) if stop != "" else -1
	return out

# The story is about the leader: how it went, a line about them, and one about who came along.
static func _story(db, s, a, how, salt) -> String:
	var m = a["mission"]
	var party = a["party"]
	var lead = party[0]
	var others = party.slice(1)
	var lines = [_pick(s, salt + "o", kind(m["kind"])[how])]
	if int(s["seen"].get(lead, 0)) == 0 and _roll(s, salt + "f", 2) == 0:
		lines.append(_pick(s, salt + "first", data()["first"]))
	elif is_local(db, lead, m["place"]):
		lines.append(_pick(s, salt + "home", data()["home"]))
	else:
		lines.append(_pick(s, salt + "style", data()["styles"][ChampionFilters.playstyle(db, lead)]))
	if not others.is_empty():
		lines.append(_pick(s, salt + "duo", data()["duos"]))
	var text = " ".join(PackedStringArray(lines))
	var first = text.find("{a}")   # the whole name once, then the one friends use
	if first >= 0:
		text = text.substr(0, first) + short_name(db, lead) + text.substr(first + 3)
	text = text.replace("{a}", call_name(db, lead)).replace("{place}", say_place(m["place"]))
	return _sentences(text.replace("{b}", call_name(db, others[_roll(s, salt + "b", others.size())]) if not others.is_empty() else ""))
