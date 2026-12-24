extends RefCounted
# Grudge foes (22 Dec 2026, Thomas picked them from the "spice" list): the elite or boss that ended a run keeps a
# grudge. In a later run (any champion) it comes back as a marked elite stop with a title it earned ("Rime Matron,
# Bane of Veyra", "..., Twice Victorious"), one of the powers it took from the run it beat, and lines that remember
# you. Beat it for a trophy relic (content/base/relics/grudge_trophies.json, "trophy": true, never offered anywhere
# else). No UI here; AdventureRun and main call it.
#
# The flow:
#   candidate(run, n)        - AdventureRun.finish_combat on a loss at an elite or boss: run.state["fell_to"]
#   record(profile, db, rs)  - main after a lost run (setting grudge_foes): a new grudge, or the old one grows
#   at_start(profile, run)   - main at a run's start: pick() the grudge, roll whether it comes back, place() it
#   place(run, g, trophy)    - turns one later normal battle stop of the run's own map copy into the grudge stop (on
#                              its own road, the stop where it stands anyway)
#   won(run, n)              - AdventureRun.finish_combat on a win there: the trophy joins relics_found
#   settle(profile, rs)      - main after the run: the grudge is gone, the trophy log keeps the story
#
# A grudge (profile["grudges"], at most MAX): {key, name, type, enemy, stolen [power ids], wins, beat [champion
# ids], tier, region, adventure, waited, since}. "enemy" is the stop's playable enemy block (deck or cards, AI,
# starting state, its own powers) with nothing tied to its old stop (loot, Nexus, effect, fallback). The Nexus comes
# from the stop it replaces (an elite there), plus NEXUS_PER_WIN percent for every win after the first.
# Rolls are hashes of the run seed, never the run's random stream, so seeds and run codes stay as they were (code
# runs never meet a grudge: main skips them).
const Foes = preload("res://src/adventure/foes.gd")
const IntroFeatures = preload("res://src/progression/intro_features.gd")
const Prestige = preload("res://src/progression/prestige.gd")

const MAX = 3                  # grudges kept; a new one pushes out the one with the fewest wins (then the oldest)
const MAX_STOLEN = 2           # powers a grudge can hold, one taken per run it ends
const SHOW_CHANCE = 50         # percent of fitting runs it comes back in...
const SURE_AFTER = 2           # ...and surely after this many fitting runs without it
const TIER_ABOVE = 1           # it comes back on roads at most this many tiers easier than the one it won on
const NEXUS_PER_WIN = 15       # percent more Nexus for every run it ended after the first
const STOP_TYPES = ["elite", "boss"]
const LOG_MAX = 30             # trophy log entries kept (profile["grudge_trophies"])
const COLOR = Color("#ff7a6a")   # the grudge red on the map, the stop preview and the end page
const RARITY_RANK = {"common": 0, "rare": 1, "epic": 2, "legendary": 3}
# Keys of a stop's enemy block that stay with the stop, not the grudge.
const STOP_KEYS = ["nexus", "effect", "loot", "fallback", "phase", "trial", "fixed", "foe_rolled", "grudge", "portent", "battlefield", "mission", "monster"]

# ---------- at a loss ----------
# The grudge a loss at stop n would make, or {} (normal battles, event fights and the guided adventure keep none).
static func candidate(run, n) -> Dictionary:
	if n == null or run.state.has("guided") or typeof(run.state.get("fight")) == TYPE_DICTIONARY:
		return {}
	if n.get("hunter", false) or n.get("rival", false):   # the map Hunter and the road rival (map_hunter.gd, road_rival.gd) keep their own stories
		return {}
	if n.has("echo"):   # your own old deck (src/adventure/echoes.gd) keeps count by itself
		return {}
	if n.get("enemy", {}).has("bounty"):   # a bounty monster (src/progression/bounties.gd) waits on its own poster
		return {}
	if n.get("enemy", {}).has("giant"):   # a giant (src/adventure/giants.gd) stays on its road: it is too big to follow you home
		return {}
	var g = n.get("grudge", {})
	if typeof(g) == TYPE_DICTIONARY and not g.is_empty():   # the grudge stop itself beat you again: it grows
		return {"key": str(g["key"]), "power": stolen_power(run.db, run.state, g.get("stolen", []))}
	if not STOP_TYPES.has(str(n.get("type", ""))) or typeof(n.get("enemy", null)) != TYPE_DICTIONARY:
		return {}
	var enemy = run.foes().playable(n["enemy"]).duplicate(true)
	for k in STOP_KEYS:
		enemy.erase(k)
	if not enemy.has("cards") and str(enemy.get("deck", "")) == "":
		return {}
	var adv = run.adventure()
	var name = str(n.get("name", "")).split(",")[0].strip_edges()
	if name == "":
		return {}
	return {"key": key_of(name, enemy), "name": name, "type": str(n["type"]), "enemy": enemy,
		"power": stolen_power(run.db, run.state, []), "tier": Foes.tier_of(adv), "region": str(adv.get("region", "")),
		"adventure": str(run.state.get("adventure", ""))}

# One foe keeps one grudge, whichever stop it stood on: its name and its deck.
static func key_of(name, enemy) -> String:
	var deck = str(enemy.get("deck", "")) if not enemy.has("cards") else ",".join(PackedStringArray(enemy["cards"]))
	return "%s|%d" % [name, abs(hash(deck)) % 100000]

# The power the foe takes from the run it beat: the rarest universal power gained during the run (the latest of
# those), never a star power, a Mark, a pet perk or one it already holds. "" when the run has none.
static func stolen_power(db, run_state, already) -> String:
	var gained = run_state.get("powers", []).slice(int(run_state.get("start_powers", 0)))
	var best = ""
	var best_rank = -1
	for raw in gained:
		var id = Prestige.base_of(str(raw))
		var p = db.powers.get(id, {})
		if p.is_empty() or not p.get("universal", false) or p.get("abilities", []).is_empty() or already.has(id):
			continue
		if p.get("pet", false) or p.has("oath") or p.has("vow_of") or p.has("champions") or p.has("requires"):
			continue
		var rank = int(RARITY_RANK.get(str(p.get("rarity", "common")), 0))
		if rank >= best_rank:
			best = id
			best_rank = rank
	return best

# ---------- after a lost run ----------
# Writes the run's "fell_to" into the profile. Returns the grudge as it stands now ({} when none).
static func record(profile, db, run_state, now = 0) -> Dictionary:
	var c = run_state.get("fell_to", {})
	if typeof(c) != TYPE_DICTIONARY or c.is_empty() or str(run_state.get("status", "")) != "lost":
		return {}
	var list = grudges(profile)
	var champ = str(run_state.get("champion_id", ""))
	for g in list:
		if str(g["key"]) == str(c["key"]):
			g["wins"] = int(g.get("wins", 1)) + 1
			_take(g, str(c.get("power", "")))
			if champ != "" and not g["beat"].has(champ):
				g["beat"].append(champ)
			g["waited"] = 0
			return g
	if not c.has("enemy"):   # it grew from a grudge stop whose grudge is gone (settled elsewhere): nothing to grow
		return {}
	var g = {"key": str(c["key"]), "name": str(c["name"]), "type": str(c.get("type", "elite")), "enemy": c["enemy"].duplicate(true),
		"stolen": [], "wins": 1, "beat": [champ] if champ != "" else [], "tier": int(c.get("tier", 1)),
		"region": str(c.get("region", "")), "adventure": str(c.get("adventure", "")), "waited": 0, "since": int(now)}
	_take(g, str(c.get("power", "")))
	list.append(g)
	while list.size() > MAX:
		var weakest = 0
		for i in range(list.size() - 1):   # never the new one
			if [int(list[i]["wins"]), -int(list[i].get("since", 0))] < [int(list[weakest]["wins"]), -int(list[weakest].get("since", 0))]:
				weakest = i
		list.remove_at(weakest)
	return g

static func _take(g, power):
	if power != "" and not g["stolen"].has(power):
		g["stolen"].append(power)
		while g["stolen"].size() > MAX_STOLEN:
			g["stolen"].pop_front()

static func grudges(profile) -> Array:
	if typeof(profile.get("grudges")) != TYPE_ARRAY:
		profile["grudges"] = []
	return profile["grudges"]

# ---------- at a run's start ----------
# A grudge comes back on a road of its own difficulty tier or harder, or at most TIER_ABOVE tiers easier (a Nightmare
# boss never walks into a 1-star road).
static func fits(g, adv) -> bool:
	return int(g.get("tier", 1)) <= Foes.tier_of(adv) + TIER_ABOVE

# At a new run's start (main, setting grudge_foes): the grudge that comes back, placed on the map with the trophy it
# pays (`owned` tells which relics the profile has). Returns the stop id, "" when none came back.
static func at_start(profile, run, owned: Callable) -> String:
	if run.state.has("guided") or run.state.has("world") or run.adventure().has("hunt") or not run.db.champions.has(str(run.state.get("champion_id", ""))):
		return ""
	if not IntroFeatures.open_in(run.state, "grudges"):   # the first hours stay gentle (src/progression/intro_features.gd)
		return ""
	var g = pick(profile, run.db, run.adventure())
	if g.is_empty():
		return ""
	var shown = int(g.get("waited", 0)) >= SURE_AFTER or abs(hash("%d|grudge|%s" % [int(run.state.get("seed", 0)), g["key"]])) % 100 < SHOW_CHANCE
	var stop = place(run, g, trophy_for(run.db, g, owned)) if shown else ""
	if stop != "":
		g["waited"] = 0
	elif not shown:
		g["waited"] = int(g.get("waited", 0)) + 1
	return stop

# The grudge that may come back in a run of `adv`, or {}: the best fitting one (same region first, then the most
# wins, then the oldest). at_start rolls whether it does.
static func pick(profile, db, adv) -> Dictionary:
	var best = {}
	var best_key = []
	for g in grudges(profile):
		if not fits(g, adv) or not playable(db, g):
			continue
		var key = [1 if str(g.get("region", "")) == str(adv.get("region", "")) else 0, int(g.get("wins", 1)), -int(g.get("since", 0))]
		if best.is_empty() or key > best_key:
			best = g
			best_key = key
	return best

# Its deck still loads (content packs can be switched off).
static func playable(db, g) -> bool:
	var e = g.get("enemy", {})
	if typeof(e) != TYPE_DICTIONARY:
		return false
	if e.has("cards"):
		return not e["cards"].is_empty() and e["cards"].all(func(id): return db.cards.has(db.base_of(str(id))))
	return db.decks.has(str(e.get("deck", "")))

# Turns one normal battle stop (not an opening one, not secret) of the run's own map copy into the grudge stop. On a
# road where the foe stands anyway (its own elite or boss stop), that stop carries the grudge instead, so you never
# meet the same foe twice; a boss stays a boss there, with its guard and Ultimate.
# Returns the stop id ("" when the map has no room for it).
static func place(run, g, trophy) -> String:
	if g.is_empty() or run.state.has("guided") or run.state.has("world") or not playable(run.db, g):
		return ""
	var adv = run.adventure()
	var nodes = adv.get("nodes", [])
	var home = home_stop(nodes, g)
	var at = home
	if at < 0:
		var opening = Foes.opening_stops(adv, nodes)
		var spots = []
		for i in range(nodes.size()):
			var n = nodes[i]
			if str(n.get("type", "")) == "encounter" and not n.has("secret") and not opening.has(n.get("id", "")) \
					and typeof(n.get("enemy", null)) == TYPE_DICTIONARY and not n.get("next", []).is_empty():
				spots.append(i)
		if spots.is_empty():
			return ""
		at = spots[abs(hash("%d|grudge_stop|%s" % [int(run.state.get("seed", 0)), g["key"]])) % spots.size()]
	var copy = nodes.duplicate(true)
	var n = copy[at]
	var enemy = n["enemy"] if home >= 0 else g["enemy"].duplicate(true)
	var wins = int(g.get("wins", 1))
	enemy["nexus"] = max(1, int(round(float(n["enemy"].get("nexus", 20)) * (1.0 + NEXUS_PER_WIN * (wins - 1) / 100.0))))
	var powers = enemy.get("powers", []).filter(func(pw): return run.db.ability_source(pw) != null)
	for pw in g.get("stolen", []):
		if run.db.powers.has(pw) and not powers.has(pw):
			powers.append(pw)
	enemy["powers"] = powers
	for k in ["effect", "portent", "battlefield", "monster"]:   # what belongs to the place stays with it
		if n["enemy"].has(k):
			enemy[k] = n["enemy"][k]
	enemy["fixed"] = true
	enemy["grudge"] = true
	n["enemy"] = enemy
	if home < 0:
		n["type"] = "elite"
		n.erase("reward")   # an elite's reward
		n["description"] = "It followed you here."
	else:
		var phase = run.boss_phase(n)   # found by the stop's old name
		if phase != "":
			enemy["phase"] = phase
	n["name"] = title(run.db, g)
	n["grudge"] = {"key": str(g["key"]), "name": str(g["name"]), "wins": wins, "stolen": g.get("stolen", []).duplicate(),
		"beat": g.get("beat", []).duplicate(), "trophy": trophy}
	if run.state.has("generated"):
		var gen = run.state["generated"].duplicate(false)
		gen["nodes"] = copy
		run.state["generated"] = gen
	else:
		run.state["map_nodes"] = copy
	run.state["grudge"] = {"key": str(g["key"]), "stop": str(n.get("id", "")), "title": n["name"]}
	return str(n.get("id", ""))

# The grudge foe's own elite or boss stop on this map (its index), or -1. Secret stops don't count: you may never see them.
static func home_stop(nodes, g) -> int:
	for i in range(nodes.size()):
		var n = nodes[i]
		if STOP_TYPES.has(str(n.get("type", ""))) and not n.has("secret") and not n.has("echo") and typeof(n.get("enemy", null)) == TYPE_DICTIONARY \
				and str(n.get("name", "")).split(",")[0].strip_edges() == str(g.get("name", "")):
			return i
	return -1

# The trophy this grudge pays: one you don't own yet first (picked by its key), else any.
static func trophy_for(db, g, owned: Callable) -> String:
	var all = trophies(db)
	if all.is_empty():
		return ""
	var fresh = all.filter(func(id): return not owned.call(id))
	var pool = fresh if not fresh.is_empty() else all
	return pool[abs(hash(str(g.get("key", "")))) % pool.size()]

static func trophies(db) -> Array:
	var out = db.relics.keys().filter(func(id): return db.relics[id].get("trophy", false) and not db.relics[id].has("bounty") and not str(id).contains("+"))
	out.sort()
	return out

static func is_trophy(db, id) -> bool:
	return bool(db.relics.get(id, {}).get("trophy", false))

# ---------- names and lines ----------
const COUNT_WORDS = ["", "Once", "Twice", "Thrice"]

# "Rime Matron, Bane of Veyra" (one win), "Rime Matron, Twice Victorious", "..., the Unbeaten" (four or more).
static func title(db, g) -> String:
	var wins = int(g.get("wins", 1))
	var name = str(g.get("name", "The Foe"))
	if wins >= COUNT_WORDS.size():
		return name + ", the Unbeaten"
	if wins >= 2:
		return "%s, %s Victorious" % [name, COUNT_WORDS[wins]]
	var beat = g.get("beat", [])
	var who = champion_name(db, str(beat[0])) if not beat.is_empty() else ""
	return name + (", Bane of " + first_name(who) if who != "" else ", the Victor")

static func champion_name(db, champ) -> String:
	if not db.champions.has(champ):
		return ""
	var card = str(db.champions[champ].get("card", ""))
	return str(db.cards.get(card, {}).get("name", db.champions[champ].get("name", "")))

# "Veyra, the Red Vow" -> "Veyra".
static func first_name(name: String) -> String:
	return name.get_slice(",", 0).strip_edges().get_slice(" ", 0)

const LINES = {
	"intro": ["{champion}. I hoped you would come back.", "Last time ended well for me. Shall we do it again?",
		"I kept count, {champion}. {wins} to nothing.", "You remember me. Good. I remember you."],
	"intro_power": ["I still carry your {power}. Come and take it back.", "Your {power} suits me better, don't you think?"],
	"phase": ["You've grown since last time. So have I.", "Not like last time... no matter."],
	"defeat": ["So the grudge is settled. Take your trophy.", "Remember this, {champion}. I will not."],
	"win": ["Again, {champion}. Always again.", "Another mark for my title."],
}

# One line for a moment (intro, phase, defeat, win), picked by a stable hash like the bosses' lines.
static func line(db, grudge, moment, champ, salt) -> String:
	var pool = LINES.get(moment, []).duplicate()
	var stolen = grudge.get("stolen", [])
	var power = ""
	if moment == "intro" and not stolen.is_empty() and db.powers.has(str(stolen[-1])):
		power = str(db.powers[str(stolen[-1])]["name"])
		pool = LINES["intro_power"] + pool
	if pool.is_empty():
		return ""
	var who = champion_name(db, champ)
	var text = str(pool[abs(hash("%s|%s|%s" % [grudge.get("key", ""), moment, str(salt)])) % pool.size()])
	return text.replace("{champion}", first_name(who) if who != "" else "Champion").replace("{power}", power) \
		.replace("{wins}", str(int(grudge.get("wins", 1))))

# The stop preview's line: who it beat and what it took.
static func brief(db, grudge) -> String:
	var wins = int(grudge.get("wins", 1))
	var out = "Grudge: it ended %s of your runs" % ("one" if wins == 1 else str(wins))
	var names = []
	for pw in grudge.get("stolen", []):
		if db.powers.has(pw):
			names.append(str(db.powers[pw]["name"]))
	if not names.is_empty():
		out += " and took %s" % " and ".join(PackedStringArray(names))
	out += "."
	var trophy = str(grudge.get("trophy", ""))
	if db.relics.has(trophy):
		out += " Beat it for a trophy relic: %s." % db.relics[trophy]["name"]
	return out

# ---------- at a win, after the run ----------
# A win at the grudge stop: its trophy joins the relics you take home. Returns true when it was one.
static func won(run, n) -> bool:
	var g = n.get("grudge", {}) if n != null else {}
	if typeof(g) != TYPE_DICTIONARY or g.is_empty() or typeof(run.state.get("fight")) == TYPE_DICTIONARY:
		return false
	run.state["grudge_won"] = {"key": str(g["key"]), "title": str(n.get("name", "")), "trophy": str(g.get("trophy", ""))}
	var trophy = str(g.get("trophy", ""))
	if run.db.relics.has(trophy) and not run.state["relics_found"].has(trophy):
		run.state["relics_found"].append(trophy)
	return true

# After a run that beat its grudge: the grudge is gone and the trophy log keeps the story. Returns the log entry.
static func settle(profile, run_state, now = 0) -> Dictionary:
	var w = run_state.get("grudge_won", {})
	if typeof(w) != TYPE_DICTIONARY or w.is_empty():
		return {}
	var list = grudges(profile)
	for i in range(list.size() - 1, -1, -1):
		if str(list[i]["key"]) == str(w["key"]):
			list.remove_at(i)
	if typeof(profile.get("grudge_trophies")) != TYPE_ARRAY:
		profile["grudge_trophies"] = []
	var entry = {"title": str(w.get("title", "")), "trophy": str(w.get("trophy", "")), "champion": str(run_state.get("champion_id", "")),
		"adventure": str(run_state.get("adventure", "")), "at": int(now)}
	profile["grudge_trophies"].append(entry)
	while profile["grudge_trophies"].size() > LOG_MAX:
		profile["grudge_trophies"].pop_front()
	return entry

# What the end page needs of a grudge (the full one holds the enemy's deck).
static func summary(g) -> Dictionary:
	return {"name": str(g.get("name", "")), "wins": int(g.get("wins", 1)), "beat": g.get("beat", []).duplicate(), "stolen": g.get("stolen", []).duplicate()}

# How many grudges a champion has settled (its Record tab).
static func settled_by(profile, champ) -> int:
	var log = profile.get("grudge_trophies", [])
	if typeof(log) != TYPE_ARRAY:
		return 0
	return log.filter(func(e): return typeof(e) == TYPE_DICTIONARY and str(e.get("champion", "")) == champ).size()
