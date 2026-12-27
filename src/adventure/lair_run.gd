extends RefCounted
# A run in your own lair (src/adventure/lairs.gd): you are the boss, and six heroes come one after another, each sent
# because of how you beat the one before. Your Nexus health carries over. Between two fights you corrupt the beaten hero
# (they fight for you from then on) or feast (health back), take one of three changes to the lair, and hear who is next.
#
# It is an AdventureRun so that saving, resuming and undoing a battle work as everywhere, on a "generated" road of
# six stops nobody walks. What makes it a lair is state["lair"]:
#   {"boss", "set" (1..3), "stars", "rank" (1..5), "beaten", "step": "ready" (the next hero waits, FACE THEM) | "spoils" |
#    "upgrade", "hero": who comes next, "heroes": [those beaten, each with "how" and "taken"], "upgrades": [ids],
#    "options": [ids], "called": [corrupted cards]}
# a hero {"champion", "name", "card", "fight" (0..5), "stars", "reason", "why", "power", "last" (their second phase), "nexus"}.
# Every roll is worked out from the run's seed (MD5), never from the run's own random numbers.
# What makes heroes strong is TUNE only; the numbers were set with tools/lair_sim.gd.
const Lairs = preload("res://src/adventure/lairs.gd")
const Plans = preload("res://src/adventure/plans.gd")
const Missions = preload("res://src/adventure/missions.gd")
const Recruits = preload("res://src/adventure/recruits.gd")
const Heroics = preload("res://src/engine/heroics.gd")
const Rng = preload("res://src/engine/rng.gd")
const MODE = "lair"
const FIGHTS = Lairs.FIGHTS
const REST = 15          # percent of your Nexus health that comes back after every fight
const FEAST = 40         # and what a feast adds
const SPARE_DECK = 10
const CORRUPTED = "lair:item_corrupted"
const COPIES = 2         # of a corrupted hero in your deck
# Per fight of a run: the hero's lit stars, Nexus, strength in percent of what is printed. `rank` is added for every
# siege after the first. `ultimate`: from this fight on they have one (a fight sooner each siege).
static var TUNE = {
	"nexus": 50, "stars": [0, 0, 1, 2, 3, 6], "hero_nexus": [30, 38, 46, 54, 62, 80], "strength": [85, 90, 95, 100, 105, 110],
	"rank": {"stars": 1, "hero_nexus": 4, "strength": 4}, "ultimate": 3, "gems": [0, 0, 0, 0, 0, 1],
	"schemes": {"first": 2, "every": 2, "bluff": 2, "vulnerable": 25, "slack": 10, "tier": 2}}
# Who is sent against what: the playstyles that go first, by the reason they are sent for.
const SENT = {"big": ["control", "tempo"], "swarm": ["control", "midrange"], "spells": ["aggro", "tempo"], "fast": ["control", "midrange"],
	"slow": ["ramp", "combo"], "schemes": ["tempo", "aggro"], "ruthless": ["midrange", "aggro"], "plain": []}

static func on(state) -> bool:
	return typeof(state) == TYPE_DICTIONARY and state.has("lair")

static func boss_of(state) -> Dictionary:
	return Lairs.boss(state["lair"]["boss"])

static func _dice(state, what: String) -> Rng:
	var r = Rng.new(("lair|%d|%s" % [int(state["seed"]), what]).md5_text().substr(0, 7).hex_to_int() | 1)
	r.next_int(7)
	return r

# ---------- the start ----------
# Turns this AdventureRun into a run in the lair of `boss_id`, with `stars` of its set `set` lit, against siege `rank`.
static func begin(run, boss_id: String, set: int, stars: int, rank: int, seed_value: int):
	var db = run.db
	Lairs.install(db)
	var b = Lairs.boss(boss_id)
	var nodes = []
	for i in range(FIGHTS):
		nodes.append({"id": "hero_%d" % (i + 1), "type": "boss" if i == FIGHTS - 1 else "encounter", "name": "A hero", "enemy": {"cards": []},
			"next": ["hero_%d" % (i + 2)] if i < FIGHTS - 1 else [], "x": i, "y": 0})
	var any_deck = db.decks.keys()[0]
	run.start({"id": "lair:" + boss_id, "name": "%s's Lair" % str(b["name"]).trim_prefix("The "), "region": b["region"], "nodes": nodes, "foes": false, "node_effects": false,
		"trials": false, "plans": false, "hunter": false}, any_deck, seed_value, {}, [], MODE, {})
	var s = run.state
	var look = b["sets"][set - 1]
	var deck = []
	for id in look["deck"]:
		for k in range(int(look["deck"][id])):
			deck.append(id)
	s["deck"] = deck
	s["champion"] = b["card"]
	s["powers"] = [b["signature"], b["phase"]] + look["stars"].slice(0, clampi(stars, 1, Lairs.STARS))
	s["relics"] = []
	s["nexus"] = int(b.get("health", TUNE["nexus"]))
	s["max_nexus"] = s["nexus"]
	s["revives"] = 0
	s["status"] = "map"
	s["lair"] = {"boss": boss_id, "set": set, "stars": clampi(stars, 1, Lairs.STARS), "rank": clampi(rank, 1, Lairs.RANKS.size()), "beaten": 0, "step": "ready",
		"hero": {}, "heroes": [], "upgrades": [], "options": [], "called": []}
	_send(run, "plain")
	run._sync_rng()

# ---------- the heroes ----------
# The next hero, chosen for how the last one lost.
static func _send(run, reason: String):
	var s = run.state
	var lair = s["lair"]
	var i = int(lair["beaten"])
	var champ = _pick(run, reason)
	var entry = run.db.champions[champ]
	var last = i == FIGHTS - 1
	var before = lair["heroes"].back() if not lair["heroes"].is_empty() else {}
	var answer = Lairs.data()["answers"][reason]
	var name = str(run.db.cards[entry["card"]]["name"])
	var rank = int(lair["rank"]) - 1
	lair["hero"] = {"champion": champ, "name": name, "card": entry["card"], "fight": i, "reason": reason,
		"why": str(answer["why"]).replace("{hero}", str(before["name"])) if not before.is_empty() else "The first to hear about you, and the first through the door.",
		"power": answer["power"] if not before.is_empty() else "",
		"last": str(Lairs.data()["last"].get(str(entry.get("playstyle", "")), Lairs.data()["last"]["midrange"])) if last else "",
		"stars": Lairs.STARS if last else mini(Lairs.STARS, int(TUNE["stars"][i]) + rank * int(TUNE["rank"]["stars"])),
		"nexus": int(TUNE["hero_nexus"][i]) + rank * int(TUNE["rank"]["hero_nexus"])}
	var node = s["generated"]["nodes"][i]
	node["name"] = name
	s["node"] = node["id"]

static func _pick(run, reason: String) -> String:
	var db = run.db
	var gone = run.state["lair"]["heroes"].map(func(h): return h["champion"])
	var ids = db.champions.keys().filter(func(id): return not gone.has(id) and fit(db, id))
	ids.sort()
	var liked = SENT[reason]
	var first = ids.filter(func(id): return liked.has(str(db.champions[id].get("playstyle", ""))))
	if not first.is_empty():
		ids = first
	return ids[_dice(run.state, "hero|%d" % int(run.state["lair"]["beaten"])).next_int(ids.size())]

# A champion that can be sent: one with a deck and stars of its own.
static func fit(db, id: String) -> bool:
	var c = db.champions[id]
	return db.decks.has(str(c.get("starter_deck", ""))) and db.cards.has(str(c.get("card", ""))) and not stars_of(db, id, 1)["powers"].is_empty()

# The powers and card items of a champion's first `n` stars.
static func stars_of(db, champ: String, n: int) -> Dictionary:
	var out = {"powers": [], "items": []}
	for id in db.constellations:
		var con = db.constellations[id]
		if str(con.get("champion", "")) != champ or not con.get("default", false):
			continue
		var gone = {}
		for node in con["nodes"]:
			if node.has("star") and int(node["star"]) <= n:
				for old in (node["replaces"] if typeof(node.get("replaces")) == TYPE_ARRAY else [node.get("replaces", "")]):
					gone[old] = true
		for node in con["nodes"]:
			if node.has("star") and int(node["star"]) <= n and not gone.has(node["id"]):
				out["powers"].append_array(node["effect"].get("powers", []))
				out["items"].append_array(node["effect"].get("items", []))
		break
	return out

# How this battle was won, as the reason the next hero is sent for: what stood out most, but never the same twice running.
static func how(c, last := "") -> String:
	var me = c.players[0]
	var spells = 0
	var units = 0
	for id in me.get("plays", {}):
		var n = int(me["plays"][id])
		if str(c.db.cards.get(id, {}).get("type", "")) == "spell":
			spells += n
		else:
			units += n
	var landed = me.get("plans", {}).get("ends", []).filter(func(e): return e[2] in ["full", "half"]).size()
	var seen = {"schemes": landed / 2.0, "spells": spells / max(4.0, units * 0.8), "big": int(c.players[1].get("biggest_hit", 0)) / 14.0,
		"swarm": me["board"].size() / 5.0, "fast": 5.0 / max(1, c.round_num), "slow": c.round_num / 11.0, "ruthless": c.tale.total(0, "kills") / 9.0 if c.tale != null else 0.0}
	var best = "plain"
	for k in seen:
		if k != last and seen[k] >= 1.0 and (best == "plain" or seen[k] > seen[best]):
			best = k
	return best

# ---------- a battle ----------
# What an adventure's battle asks the settings for stays out of a lair: the same fight for everybody.
const PLAIN = {"power_dials": {}, "power_fantasy": "", "enemy_strength": 1.0, "girlfriend": false, "bonds": false, "heroics": false, "team": false,
	"plans": false, "last_stand": false, "tide": false}

static func can_face(run) -> bool:
	return run.state["status"] == "map" and run.state["lair"]["step"] == "ready"

static func face(run) -> bool:
	if not can_face(run):
		return false
	var s = run.state
	s["status"] = "combat"
	s["combat"] = {"seed": 1 + _dice(s, "battle|%d" % int(s["lair"]["beaten"])).next_int(0x7ffffffe), "history": [], "rules": load("res://src/engine/combat.gd").RULES}
	s["combat"].merge(PLAIN)
	run._log("%s comes through the door." % s["lair"]["hero"]["name"])
	return true

# Percent of what is printed that this hero's cards and effects are worth.
static func strength(lair) -> int:
	return int(TUNE["strength"][int(lair["hero"]["fight"])]) + (int(lair["rank"]) - 1) * int(TUNE["rank"]["strength"])

# The whole set-up of the battle (AdventureRun.encounter_config asks here and nothing of an adventure is added).
static func config(run) -> Dictionary:
	var s = run.state
	var db = run.db
	var lair = s["lair"]
	var hero = lair["hero"]
	var i = int(hero["fight"])
	var entry = db.champions[hero["champion"]]
	var ups = lair["upgrades"].map(func(id): return Lairs.upgrade(id))
	var b = boss_of(s)
	var stars = stars_of(db, hero["champion"], int(hero["stars"]))
	var foe_powers = stars["powers"].duplicate()
	for id in [hero["power"], hero["last"]]:
		if id != "":
			foe_powers.append(id)
	var mult = strength(lair) / 100.0
	var foe = {"nexus": int(hero["nexus"]), "powers": foe_powers, "items": stars["items"].duplicate(true), "cards": db.deck_list(str(entry["starter_deck"])),
		"personality": _style(entry), "ai_level": "normal", "spare_deck": SPARE_DECK, "lead": [entry["card"]],
		"power_mult": {"unit_stats": mult, "champion_stats": mult, "effects": mult}}
	if int(TUNE["gems"][i]) > 0:
		foe["gems"] = 1 + int(TUNE["gems"][i])
	if i >= int(TUNE["ultimate"]) - (int(lair["rank"]) - 1):
		foe["ultimate"] = Heroics.ultimate_for(entry)
	var mine = s["deck"] + [b["card"]]
	for id in lair["called"]:
		for k in range(COPIES):
			mine.append(id)
	return {"rules": int(s["combat"].get("rules", 1)), "enemy_strength": 1.0, "power_dials": {}, "power_fantasy": "", "name": hero["name"], "description": "Hero %d of %d" % [i + 1, FIGHTS],
		"player": {"cards": mine, "nexus": int(s["nexus"]), "max_nexus": int(s["max_nexus"]), "spare_deck": SPARE_DECK, "top_up": SPARE_DECK, "open_play": true,
			"powers": s["powers"] + ups.filter(func(u): return u.has("power")).map(func(u): return u["power"]), "plans": schemes(run, mine, ups),
			"called": lair["called"] + [b["card"]], "persist": s.get("persist", {}).duplicate(true)},
		"enemy": foe}

static func _style(entry) -> String:
	return str({"aggro": "aggressive", "control": "control", "combo": "combo"}.get(str(entry.get("playstyle", "")), "midrange"))

# Your schemes for this battle (src/engine/enemy_plans.gd), with what the lair's changes do to them.
static func schemes(run, deck: Array, ups: Array) -> Dictionary:
	var t = TUNE["schemes"]
	var out = Plans.setup_of(boss_of(run.state)["schemes"], int(t["tier"]))
	out["chosen"] = true
	out["first"] = int(t["first"])
	for k in ["every", "bluff", "vulnerable", "slack"]:
		out[k] = int(t[k])
		for u in ups:
			out[k] += int(u.get(k, 0))
		out[k] = max(1 if k == "every" else 0, out[k])
	var own = {"cards": deck.filter(func(id): return not str(id).contains(CORRUPTED) and not str(id).begins_with(Lairs.PREFIX))}
	var waves = {}
	for id in Missions.followers(run.db, own):
		waves[id] = true
	out["waves"] = waves.keys()
	out["waves"].sort()
	out["giant"] = Recruits.captain(run.db, own)
	return out

# The battle is over (AdventureRun.finish_combat). `reason`: how(), noted by whoever drove the battle.
static func finish(run, winner: int, nexus_left: int):
	var s = run.state
	var lair = s["lair"]
	var reason = str(s["combat"].get("how", "plain"))
	var rounds = int(s["combat"].get("rounds", 0))
	s["combat"] = {}
	s["nexus"] = clampi(nexus_left, 0, int(s["max_nexus"]))
	if winner != 0:
		s["status"] = "lost"
		run._log("%s ends it." % lair["hero"]["name"])
		return
	var h = lair["hero"].duplicate()
	h["how"] = reason
	h["rounds"] = rounds
	h["taken"] = false
	lair["heroes"].append(h)
	lair["beaten"] += 1
	s["stats"]["wins"] = int(s["stats"].get("wins", 0)) + 1
	s["completed"].append(s["node"])
	run._log("%s falls (%s)." % [h["name"], reason])
	if int(lair["beaten"]) >= FIGHTS:
		s["status"] = "won"
		return
	lair["heroes"].back()["rest"] = _heal(s, REST)
	s["status"] = "map"
	lair["step"] = "spoils"

static func _heal(s, percent: int) -> int:
	var before = int(s["nexus"])
	s["nexus"] = mini(int(s["max_nexus"]), before + int(ceil(int(s["max_nexus"]) * percent / 100.0)))
	return int(s["nexus"]) - before

# ---------- between two fights ----------
# The card a beaten hero becomes: their levelled form, twisted to your side.
static func corrupted_card(db, h: Dictionary) -> String:
	Lairs.install(db)
	var forms = db.level_forms(db.cards.get(h["card"], {})).filter(func(id): return db.cards.has(id))
	return db.with_item(forms[0] if not forms.is_empty() else h["card"], CORRUPTED)

static func feast_heals(s) -> int:
	return mini(int(s["max_nexus"]) - int(s["nexus"]), int(ceil(int(s["max_nexus"]) * FEAST / 100.0)))

# "corrupt" the hero you just beat, or "feast".
static func spoils(run, what: String) -> bool:
	var s = run.state
	var lair = s["lair"]
	if s["status"] != "map" or lair["step"] != "spoils" or not what in ["corrupt", "feast"]:
		return false
	var h = lair["heroes"].back()
	if what == "corrupt":
		h["taken"] = true
		lair["called"].append(corrupted_card(run.db, h))
		run._log("%s serves you now." % h["name"])
	else:
		run._log("The hall feasts: %d health back." % _heal(s, FEAST))
	lair["options"] = _options(run)
	lair["step"] = "upgrade"
	return true

# One trap, one guard and one power the lair doesn't have yet.
static func _options(run) -> Array:
	var lair = run.state["lair"]
	var dice = _dice(run.state, "upgrades|%d" % int(lair["beaten"]))
	var out = []
	for kind in ["trap", "guard", "power"]:
		var ids = Lairs.data()["upgrades"].filter(func(u): return u["kind"] == kind and not lair["upgrades"].has(u["id"])).map(func(u): return u["id"])
		if not ids.is_empty():
			out.append(ids[dice.next_int(ids.size())])
	return out

static func take(run, id: String) -> bool:
	var s = run.state
	var lair = s["lair"]
	if s["status"] != "map" or lair["step"] != "upgrade" or not lair["options"].has(id):
		return false
	var u = Lairs.upgrade(id)
	lair["upgrades"].append(id)
	s["max_nexus"] = int(s["max_nexus"]) + int(u.get("nexus", 0))
	s["nexus"] = mini(int(s["max_nexus"]), int(s["nexus"]) + int(u.get("heal", 0)))
	lair["options"] = []
	lair["step"] = "ready"
	_send(run, str(lair["heroes"].back()["how"]))
	return true
