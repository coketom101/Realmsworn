extends RefCounted
# Echoes (24 Dec 2026, Thomas: "decks you've won with come back as elite enemies, so you fight your own best builds").
# Every adventure you win leaves an Echo: the deck you finished with (its cards and the items on them), the signature
# relic you wore and the best powers you picked up. In a later run, with any champion, the Echo stands at one of the
# road's elite stops in place of its foe. Beat it and it fades, and on top of the elite's own reward you take back one of
# the powers that run was won with. Lose to it and it stays out there. No UI here; AdventureRun and main call it.
#
# The flow:
#   record(profile, db, run_state, adv) - main after a won run (setting echoes): its Echo, one per champion
#   from_history(profile, db, runs)     - main, once: Echoes of the won runs the run history still remembers
#   at_start(profile, run)              - main at a run's start: roll whether one comes, pick() it, place() it
#   won(run, n)                         - AdventureRun.finish_combat on a win there; prize() is the extra choice
#   settle(profile, run_state)          - main after the run: a beaten Echo is gone, one that beat you counts it
#
# An Echo (profile["echoes"], at most MAX): {champion, name, cards {base id: copies}, items [{card, item}], relic,
# powers [ids, best first], style, adventure, road, region, tier, at, wins}. Only plain content ids: treasures, Gilded
# foils, recruited captains and fused halves stay with the run they came from, so nothing derived is ever stored.
# On the map the stop has "echo" {champion, name, road, powers, at, wins} and an enemy of its own ("fixed", with every
# other special rule named "none": a battle has one twist, and this one is the deck).
# Every roll is an MD5 hash of the run seed, never the run's random stream; run codes never bring an Echo (main skips them).
const Foes = preload("res://src/adventure/foes.gd")
const Rng = preload("res://src/engine/rng.gd")
const Prestige = preload("res://src/progression/prestige.gd")
const RelicRanks = preload("res://src/progression/relic_ranks.gd")
const IntroFeatures = preload("res://src/progression/intro_features.gd")
const RunStory = preload("res://src/progression/run_story.gd")   # moments for the run's end page

const MAX = 12               # Echoes kept; a new one pushes out the oldest
const CHANCE = 40            # percent of fitting runs one comes in...
const SURE_AFTER = 2         # ...and surely after this many fitting runs without one
const TIER_ABOVE = 1         # it comes on roads at most this many tiers easier than the one it won...
const TIER_BELOW = 5         # ...and at most this many tiers harder (a first deck is no elite on a Nightmare)
const OTHER_WEIGHT = 3       # another champion's Echo comes up this many times as often as your own champion's
const MIN_WINS = 3           # battles a won run needs before its deck counts
const MIN_CARDS = 15         # cards that must still load (content packs can be switched off)
const MAX_POWERS = 4         # powers an Echo remembers; prize() offers PRIZE of them
const PRIZE = 3
const POOL = "echo"          # named reward pool (AdventureRun._pool)
# What it brings to the battle besides its deck, by the road's tier (Foes.tier_of): [up to this tier, how many]. The
# signature relic comes first, then its best powers.
const CARRIES = [[2, 1], [5, 2], [99, 3]]
static var nexus_percent := 100   # of the elite's own Nexus (sims try others with echo_nexus=)
# A finished player deck with its items is far stronger card for card than an elite's, so its units and effects get this
# percent of the strength the road gives an elite (docs/balance/echoes_2026-12-24.md; sims try others with echo_power=).
# By the road's tier: [up to this tier, percent].
const STRENGTH = [[3, 80], [99, 65]]
static var strength_percent := 0   # above 0: a sim's own number
const NOT_KEPT = ["gilded", "recruit", "fused", "rewrite", "burden"]   # item archetypes that stay with their run
const PERSONALITY = {"aggro": "aggressive", "tempo": "aggressive", "midrange": "midrange", "control": "control", "combo": "combo", "ramp": "midrange"}
const RARITY_RANK = {"common": 0, "rare": 1, "epic": 2, "legendary": 3}
const COLOR = Color("#74e6f0")   # the Echo's pale cyan on the map, the stop preview and the end page

# ---------- after a won run ----------
# The Echo of the run that just ended ({} for a lost one, a guided run, a hunt, or a deck too small to remember).
static func record(profile, db, run_state, adv, now = 0) -> Dictionary:
	if str(run_state.get("status", "")) != "won" or run_state.has("guided") or adv.has("hunt") \
			or int(run_state.get("stats", {}).get("wins", 0)) < MIN_WINS:
		return {}
	return _keep(profile, make(db, {"champion": run_state.get("champion_id", ""), "deck": run_state.get("deck", []), "relics": run_state.get("relics", []),
		"powers": run_state.get("powers", []).slice(int(run_state.get("start_powers", 0))), "adventure": run_state.get("adventure", ""),
		"road": adv.get("name", ""), "region": adv.get("region", ""), "tier": Foes.tier_of(adv), "at": now}))

# Once per profile, when Echoes are new to it: the won runs its history still remembers (run_history.gd; runs from 3.0 on
# keep their deck), oldest first so the newest of a champion stays.
static func from_history(profile, db, runs: Array) -> void:
	if typeof(profile.get("echoes")) == TYPE_ARRAY:
		return
	profile["echoes"] = []
	var old = runs.duplicate()
	old.reverse()
	for r in old:
		var adv = db.adventures.get(str(r.get("adventure", "")), {})
		if str(r.get("status", "")) != "won" or adv.is_empty() or typeof(r.get("deck")) != TYPE_ARRAY or int(r.get("stats", {}).get("wins", 0)) < MIN_WINS:
			continue
		var deck = []
		for c in r["deck"]:
			for i in range(int(c.get("n", 1))):
				deck.append(str(c.get("id", "")))
		_keep(profile, make(db, {"champion": r.get("champion", ""), "deck": deck, "relics": r.get("relics", []),
			"powers": r.get("powers", []).map(func(p): return str(p.get("id", ""))), "adventure": r["adventure"], "road": adv.get("name", ""),
			"region": adv.get("region", ""), "tier": Foes.tier_of(adv), "at": r.get("time", 0)}))

static func echoes(profile) -> Array:
	if typeof(profile.get("echoes")) != TYPE_ARRAY:
		profile["echoes"] = []
	return profile["echoes"]

# One Echo per champion: the newest win stays, unless the old one was won on a harder road.
static func _keep(profile, e: Dictionary) -> Dictionary:
	if e.is_empty():
		return {}
	var list = echoes(profile)
	for i in range(list.size()):
		if str(list[i].get("champion", "")) == e["champion"]:
			if int(list[i].get("tier", 1)) > e["tier"]:
				return {}
			list.remove_at(i)
			break
	list.append(e)
	while list.size() > MAX:
		list.pop_front()
	return e

# An Echo from what a run ended with: deck (ids as they stood, items included), relics worn, powers gained.
static func make(db, what: Dictionary) -> Dictionary:
	var champ = str(what["champion"])
	if not db.champions.has(champ):
		return {}
	var cards = {}
	var worn = {}   # "card|item" -> copies wearing it
	for raw in what["deck"]:
		var id = db.base_of(raw)
		var c = db.cards.get(id, {})
		if c.is_empty() or c.get("loot", false):
			continue
		cards[id] = int(cards.get(id, 0)) + 1
		for it in db.items_on(raw):
			var item = Prestige.base_of(it)
			if db.items.has(item) and not NOT_KEPT.has(str(db.items[item].get("archetype", ""))):
				worn["%s|%s" % [id, item]] = int(worn.get("%s|%s" % [id, item], 0)) + 1
	if not cards.has(str(db.champions[champ].get("card", ""))) or _count(cards) < MIN_CARDS:
		return {}
	var items = []
	for k in worn:   # an Echo's items go on every copy: only those at least half of the copies wore
		var card = k.get_slice("|", 0)
		if worn[k] * 2 >= cards[card]:
			items.append({"card": card, "item": k.get_slice("|", 1)})
	var powers = []
	for raw in what["powers"]:
		var id = Prestige.base_of(raw)
		if _carries(db.powers.get(id, {})) and not powers.has(id):
			powers.append(id)
	var order = powers.duplicate()   # rarest first, then the latest picked
	powers.sort_custom(func(a, b): return [_rank(db, a), order.find(a)] > [_rank(db, b), order.find(b)])
	return {"champion": champ, "name": name_of(db, champ), "cards": cards, "items": items, "relic": _relic(db, champ, what["relics"]),
		"powers": powers.slice(0, MAX_POWERS), "style": str(db.champions[champ].get("playstyle", "")), "adventure": str(what["adventure"]),
		"road": str(what["road"]), "region": str(what["region"]), "tier": int(what["tier"]), "at": int(what["at"]), "wins": 0}

static func _count(cards: Dictionary) -> int:
	return cards.values().reduce(func(sum, n): return sum + int(n), 0)

# A power any side can carry: always on, its own rules only, and not tied to a champion.
static func _carries(p: Dictionary) -> bool:
	return p.get("universal", false) and not p.get("abilities", []).is_empty() and not p.get("pet", false) and not p.has("oath") \
		and not p.has("vow_of") and not p.has("champions") and str(p.get("champion", "")) == "" and not p.has("requires")

static func _rank(db, id) -> int:
	return int(RARITY_RANK.get(str(db.powers[id].get("rarity", "common")), 0))

# The champion's signature relic if the run wore it, else the first other relic a battle side can carry ("" for none).
static func _relic(db, champ: String, worn: Array) -> String:
	var ids = worn.map(func(id): return RelicRanks.base_of(id)).filter(func(id): return db.relics.has(id) and not db.relics[id].get("abilities", []).is_empty())
	var own = str(db.champions[champ].get("signature_relic", ""))
	if ids.has(own):
		return own
	for id in ids:
		if db.relics[id].get("universal", false):
			return id
	return ""

# "Kaito, the Iron Fist" -> "Kaito".
static func name_of(db, champ: String) -> String:
	var c = db.champions.get(champ, {})
	return str(db.cards.get(str(c.get("card", "")), {}).get("name", c.get("name", "Champion"))).get_slice(",", 0).strip_edges()

# ---------- at a run's start ----------
static func _dice(run, what: String) -> Rng:
	var key = "echo|%s|%d|%s" % [what, int(run.state.get("seed", 0)), str(run.state.get("adventure", ""))]
	return Rng.new(key.md5_text().substr(0, 7).hex_to_int() | 1)   # MD5, not hash(): neighbouring seeds roll alike with that one

# At a new run's start (main, setting echoes, once a grudge foe has its stop). Returns the stop id, "" when none came.
static func at_start(profile, run) -> String:
	var s = run.state
	if s.has("guided") or s.has("world") or s.has("heist") or run.adventure().has("hunt") or not IntroFeatures.open_in(s, "echoes"):
		return ""
	var e = pick(profile, run)
	if e.is_empty() or spots(run).is_empty():
		return ""
	if int(profile.get("echo_wait", 0)) < SURE_AFTER and _dice(run, "comes").next_int(100) >= CHANCE:
		profile["echo_wait"] = int(profile.get("echo_wait", 0)) + 1
		return ""
	profile["echo_wait"] = 0
	return place(run, e)

static func fits(e, adv) -> bool:
	var road = Foes.tier_of(adv)
	return int(e.get("tier", 1)) <= road + TIER_ABOVE and road <= int(e.get("tier", 1)) + TIER_BELOW

# Its deck still loads (content packs can be switched off).
static func playable(db, e) -> bool:
	if typeof(e.get("cards")) != TYPE_DICTIONARY or not db.champions.has(str(e.get("champion", ""))):
		return false
	var here = {}
	for id in e["cards"]:
		if db.cards.has(id):
			here[id] = e["cards"][id]
	return here.has(str(db.champions[e["champion"]].get("card", ""))) and _count(here) >= MIN_CARDS

# The Echo that may come in this run ({} = none fits the road).
static func pick(profile, run) -> Dictionary:
	var adv = run.adventure()
	var bag = []
	for e in echoes(profile):
		if typeof(e) == TYPE_DICTIONARY and fits(e, adv) and playable(run.db, e):
			for i in range(1 if run.run_champions().has(str(e["champion"])) else OTHER_WEIGHT):
				bag.append(e)
	return bag[_dice(run, "who").next_int(bag.size())] if not bag.is_empty() else {}

# Elite stops an Echo can stand at (their ids), nearest to the road's end first: an authored foe that is nobody else's,
# not secret, never the first battle.
static func spots(run) -> Array:
	var adv = run.adventure()
	var nodes = adv.get("nodes", [])
	var opening = Foes.opening_stops(adv, nodes)
	var deep = depths(adv)
	var out = nodes.filter(func(n): return str(n.get("type", "")) == "elite" and typeof(n.get("enemy")) == TYPE_DICTIONARY and not n.get("next", []).is_empty() \
		and not ["secret", "grudge", "echo"].any(func(k): return n.has(k)) and not n["enemy"].get("fixed", false) and not opening.has(n["id"]) and deep.has(str(n["id"])))
	out.sort_custom(func(a, b): return [-deep[str(a["id"])], str(a["id"])] < [-deep[str(b["id"])], str(b["id"])])
	return out.map(func(n): return str(n["id"]))

# Stop id -> steps from the start of the map (the shortest way).
static func depths(adv) -> Dictionary:
	var by_id = {}
	for n in adv.get("nodes", []):
		by_id[str(n["id"])] = n
	var out = {}
	var todo = adv.get("start", {}).get("nodes", []).map(func(id): return str(id))
	for id in todo:
		out[id] = 1
	while not todo.is_empty():
		var id = todo.pop_front()
		for to in by_id.get(id, {}).get("next", []):
			if not out.has(str(to)):
				out[str(to)] = out[id] + 1
				todo.append(str(to))
	return out

# Puts the Echo on an elite stop of the run's own map copy, in the later half of them: it fights with a finished deck.
static func place(run, e: Dictionary) -> String:
	var free = spots(run)
	if e.is_empty() or free.is_empty() or not playable(run.db, e):
		return ""
	var stop = free[_dice(run, "stop").next_int(int(ceil(free.size() / 2.0)))]
	var copy = run.adventure()["nodes"].duplicate(true)
	for n in copy:
		if str(n["id"]) == stop:
			become(run, n, e)
	if run.state.has("generated"):
		var gen = run.state["generated"].duplicate(false)
		gen["nodes"] = copy
		run.state["generated"] = gen
	else:
		run.state["map_nodes"] = copy
	return stop

static func become(run, n: Dictionary, e: Dictionary) -> void:
	var db = run.db
	var cards = []
	for id in e["cards"]:
		if db.cards.has(id):
			for i in range(int(e["cards"][id])):
				cards.append(id)
	cards.sort()
	var none = run.NO_EFFECT
	n["enemy"] = {"nexus": max(1, int(round(int(n["enemy"].get("nexus", 20)) * nexus_percent / 100.0))), "cards": cards,
		"items": e.get("items", []).filter(func(p): return db.items.has(p["item"]) and db.cards.has(p["card"])), "powers": carried(run, e),
		"personality": PERSONALITY.get(str(e.get("style", "")), "midrange"), "fixed": true, "effect": none, "trial": none, "portent": none,
		"battlefield": none, "mission": none, "monster": none}
	n["name"] = "Echo of " + str(e["name"])
	n["description"] = ""   # brief() says it all
	n["echo"] = {"champion": str(e["champion"]), "name": str(e["name"]), "road": str(e.get("road", "")), "at": int(e.get("at", 0)),
		"powers": e.get("powers", []).filter(func(id): return db.powers.has(id)), "wins": int(e.get("wins", 0))}

# What it brings besides its deck on this road.
static func carried(run, e: Dictionary) -> Array:
	return ([str(e.get("relic", ""))] + e.get("powers", [])).filter(func(id): return id != "" and run.db.ability_source(id) != null).slice(0, by_tier(run, CARRIES))

# The enemy side's strength (battle config "power_mult") as an Echo gets it.
static func eased(run, mult: Dictionary) -> Dictionary:
	var percent = strength_percent if strength_percent > 0 else by_tier(run, STRENGTH)
	var out = {}
	for k in ["unit_stats", "champion_stats", "effects"]:
		out[k] = float(mult.get(k, 1.0)) * percent / 100.0
	return out

static func by_tier(run, rows: Array) -> int:
	for row in rows:
		if Foes.tier_of(run.adventure()) <= int(row[0]):
			return int(row[1])
	return 0

static func of_stop(n) -> Dictionary:
	return n["echo"] if n != null and typeof(n.get("echo")) == TYPE_DICTIONARY else {}

# ---------- at a win, after the run ----------
# A win at the Echo's stop (AdventureRun.finish_combat). Returns true when it was one.
static func won(run, n) -> bool:
	var e = of_stop(n)
	if e.is_empty() or typeof(run.state.get("fight")) == TYPE_DICTIONARY:
		return false
	run.state["echo_won"] = {"champion": str(e["champion"]), "name": str(e["name"]), "at": int(e["at"])}
	RunStory.note(run.state, "echo", {"how": "Your own deck, the one that won %s. You know better now." % road(e)}, "card:" + str(run.db.champions.get(e["champion"], {}).get("card", "")))
	return true

# The extra choice after the elite's own reward: one of the powers that run was won with ({} when you can hold none).
static func prize(run, n) -> Dictionary:
	return {"choose": "power", "pool": POOL, "count": PRIZE} if not of_stop(n).is_empty() and not pool(run, n).is_empty() else {}

static func pool(run, n) -> Array:
	return of_stop(n).get("powers", []).filter(func(id): return run.why_no_power(id) == "")

# After the run: a beaten Echo fades, one that ended the run counts it. {name, won} for the end page ({} = none met).
static func settle(profile, run_state, last_stop) -> Dictionary:
	var beaten = run_state.get("echo_won", {})
	var list = echoes(profile)
	if not beaten.is_empty():
		for i in range(list.size() - 1, -1, -1):
			if str(list[i].get("champion", "")) == beaten["champion"] and int(list[i].get("at", 0)) == int(beaten["at"]):
				list.remove_at(i)
		var by = str(run_state.get("champion_id", ""))
		if typeof(profile.get("echoes_beaten")) != TYPE_DICTIONARY:
			profile["echoes_beaten"] = {}
		profile["echoes_beaten"][by] = beaten_by(profile, by) + 1
		return {"name": beaten["name"], "won": true}
	var e = of_stop(last_stop)
	if e.is_empty() or str(run_state.get("status", "")) != "lost" or typeof(run_state.get("fight")) == TYPE_DICTIONARY:
		return {}
	for mine in list:
		if str(mine.get("champion", "")) == str(e["champion"]):
			mine["wins"] = int(mine.get("wins", 0)) + 1
	return {"name": str(e["name"]), "won": false}

# How many Echoes a champion has beaten (its Record tab).
static func beaten_by(profile, champ) -> int:
	var all = profile.get("echoes_beaten", {})
	return int(all.get(champ, 0)) if typeof(all) == TYPE_DICTIONARY else 0

# ---------- words ----------
# "The Ashen Road" as it reads inside a sentence.
static func road(e: Dictionary) -> String:
	return str(e.get("road", "")) if str(e.get("road", "")) != "" else "an earlier road"

# Under its name in battle.
static func title(e: Dictionary) -> String:
	return "WON " + road(e).to_upper()

# The stop preview's line.
static func brief(db, e: Dictionary) -> String:
	var out = "Echo: this is your own deck, the one that won %s." % road(e)
	var wins = int(e.get("wins", 0))
	if wins > 0:
		out += " It has beaten you %s since." % ("once" if wins == 1 else "%d times" % wins)
	var names = e.get("powers", []).slice(0, PRIZE).filter(func(id): return db.powers.has(id)).map(func(id): return str(db.powers[id]["name"]))
	if not names.is_empty():
		out += " Beat it to take back one of its powers: %s." % ", ".join(PackedStringArray(names))
	return out

const LINES = {
	"intro": ["You built me well, {you}. Let's see what you built since.", "I know every card in this deck. So do you.",
		"I won {road} for you. Remember?", "One of us is the better idea, {you}."],
	"intro_same": ["Two of us, {you}. One road.", "I am you, the day you won {road}."],
	"intro_again": ["I beat you before. I only had to be you.", "Still using the old tricks, {you}? They are my tricks."],
	"defeat": ["Good. You outgrew me.", "Take it back, {you}. I was only keeping it warm."],
	"win": ["You already knew how this ends.", "Your best day was mine, {you}."],
}

# One line for a moment of the battle (intro, defeat, win), picked by a stable hash like the bosses' lines.
static func line(db, e: Dictionary, moment: String, you: String, salt) -> String:
	var from = LINES.get(moment, [])
	if moment == "intro":
		from = LINES["intro_again"] if int(e.get("wins", 0)) > 0 else (LINES["intro_same"] if you == str(e["champion"]) else LINES["intro"])
	if from.is_empty():
		return ""
	var text = str(from[abs(hash("%s|%s|%s" % [e["champion"], moment, str(salt)])) % from.size()])
	return text.replace("{you}", name_of(db, you)).replace("{road}", road(e))
