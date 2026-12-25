extends RefCounted
# The road rival (2026-12-22, Thomas: "another champion races you along the map, takes the rewards you skip, and fights
# you before the boss with everything they collected"). One rule to play by: before each of your moves the rival has set
# their eye on one of the stops you can go to next, and their token stands on it.
#   - Go somewhere else and they take that stop whole: a power, a card, an item ..., and a little Nexus health.
#   - Get there first and you win FIRST_GOLD, and they only pick up one of the things you leave there (an option you did
#     not choose).
# In front of the road's last boss they bar the way: a duel against their own champion's deck with every power, card and
# item they picked up. Beat them and one of their powers is yours, with the gold they carried and some Nexus health back.
#
# Not the Hunter (src/adventure/map_hunter.gd): that one follows behind you and punishes rest, this one runs ahead and
# makes you choose what to give away. A road never has both: where a rival races, the Hunter stays away
# (AdventureRun.set_chasers). How often one comes is src/adventure/road_extras.gd. A rival never sets their eye on a grudge foe's stop, an Echo's, a secret stop or the last boss, nor
# on a stop you could still reach another way.
#
# The duel is an elite battle at a stop that is not on the map: AdventureRun.node(ID) returns state["rival"]["stop"].
# Every roll is an MD5 hash of the run seed, floor and place, never the run's random stream, so seeds and run codes stay
# as they were. Setting "road_rival" (on by default) and main.rival_on(): only the real game (or a test/tool that sets
# main.rival_live) turns it on; sims take "rival".
# Run state: "race" (true: one comes in this run), "rival" {champion, name, stop, base, eye, haul [find], gone {stop id: words},
# gold, nexus, left {stop, options}, met, beaten}. A find: {kind, id, on (an item's card), from (stop id), words}.
const Foes = preload("res://src/adventure/foes.gd")
const IntroFeatures = preload("res://src/progression/intro_features.gd")
const MapHunter = preload("res://src/adventure/map_hunter.gd")
const Oaths = preload("res://src/adventure/oaths.gd")
const Rng = preload("res://src/engine/rng.gd")
const RunStory = preload("res://src/progression/run_story.gd")   # moments for the run's end page

const ID = "~rival"
const POOL = "rival_haul"      # named reward pool: the powers they carry (AdventureRun._pool)
const MIN_STARS = 2            # 2-star roads and harder (Nightmares always)
const MIN_ROAD = 8             # stops on the shortest walk to the end, as for the Hunter
const NO_MODES = ["ladder", "boss_rush", "heist"]
const CHANCE = 50              # percent, on a road where the Hunter could come instead (runs and codes from before road_extras.gd)
const MAX_COST = 10            # their champion card must be playable in a normal battle
const REGION_WEIGHT = 3        # champions of the road's own region come up this many times as often
# How much they want each kind of stop. Elites are low: racing for each of them was a harder road than most runs can take.
const WANTS = {"power": 5, "treasure": 5, "relic": 5, "champion": 4, "item": 4, "upgrade": 3, "gold": 3, "card": 3, "shop": 3,
	"trader": 2, "event": 2, "boss": 2, "elite": 2, "healer": 2, "encounter": 1, "removal": 1}
# Powers and relics they can hold, by the road's difficulty tier (Foes.tier_of): [up to this tier, how many].
const POWER_CAPS = [[5, 3], [99, 4]]
const MAX_CARDS = 5            # card finds they can shuffle in (two copies each)
const CARD_COPIES = 2
const ITEMS_PER_CARD = 2
const MAX_ITEMS = 4            # item finds they can wear
# Their Nexus: this share of the road's strongest elite, plus a share for every stop they took whole and every camp.
const NEXUS_SHARE = 0.55
const NEXUS_PER_STOP = 0.03
const NEXUS_PER_CAMP = 0.08
const SPARE_GOLD = 8           # a find they have no room for is sold
const FIRST_GOLD = 10          # yours for beating them to a stop
const STOP_GOLD = 20           # a gold, treasure or event stop they took
const BASE_GOLD = 25           # paid for beating them, on top of what they carried
const MAX_GOLD = 120
const HEAL_PERCENT = 25        # of your max Nexus, after the duel: the last boss is next
const PERSONALITY = {"aggro": "aggressive", "tempo": "aggressive", "midrange": "midrange", "control": "control", "combo": "combo", "ramp": "midrange"}
const COLOR = Color("#4f7dff")   # the rival blue on the map, the run bar and the previews
const SOFT = Color("#a9c2ff")
const RARITY_WEIGHT = {"common": 3, "rare": 5, "epic": 3, "legendary": 0}

# ---------- does a rival race on this road? ----------
static func fits(run) -> bool:
	var s = run.state
	if s.has("guided") or NO_MODES.has(str(s.get("mode", ""))) or not IntroFeatures.open_in(s, "rival"):
		return false
	var adv = run.adventure()
	if not adv.get("nightmare", false) and int(adv.get("difficulty", 1)) < MIN_STARS:
		return false
	return bool(adv.get("rival", true)) and MapHunter.road_length(adv) >= MIN_ROAD   # an adventure may say "rival": false

# MD5, not hash(): neighbouring stop ids roll alike with that one.
static func _dice(run, what: String) -> Rng:
	var key = "rival|%s|%d|%d|%s" % [what, int(run.state.get("seed", 0)), int(run.state.get("floor", 1)), str(run.state.get("adventure", ""))]
	return Rng.new(key.md5_text().substr(0, 7).hex_to_int() | 1)

# One of `list` by weight ("" when nothing weighs anything).
static func _weighted(r, list: Array, weigh: Callable) -> Variant:
	var total = 0
	for x in list:
		total += int(weigh.call(x))
	if total <= 0:
		return null
	var roll = r.next_int(total)
	for x in list:
		roll -= int(weigh.call(x))
		if roll < 0:
			return x
	return null

# Starts a race on the run's current map (a fresh run, an endless floor, a world chapter). Drops any old one.
static func cast(run):
	run.state.erase("rival")
	if not fits(run) or (run.state.get("hunt", false) and _dice(run, "comes").next_int(100) >= CHANCE):
		return
	begin(run)

# A race whatever the roll says (cast, tests and screenshots). `champ`: who races ("" = rolled).
static func begin(run, champ := "") -> bool:
	if champ == "":
		champ = pick_champion(run)
	var base = _elite_nexus(run.adventure())
	if champ == "" or base <= 0:
		return false
	var name = _card_name(run.db, str(run.db.champions[champ]["card"]))
	run.state["rival"] = {"champion": champ, "name": name, "base": max(1, int(round(base * NEXUS_SHARE))), "eye": "", "haul": [], "gone": {},
		"gold": 0, "nexus": 0, "met": false, "beaten": false}
	_dress(run)
	look_ahead(run)
	if str(run.state.get("notice", "")) == "":
		run.state["notice"] = "%s races you to the end of this road. Tap their mark to see how the race works." % first_name(name)
	return true

static func pick_champion(run) -> String:
	var db = run.db
	var mine = run.run_champions()
	var region = str(run.adventure().get("region", ""))
	var ids = db.champions.keys().filter(func(id): return not mine.has(id) and _can_race(db, db.champions[id]))
	ids.sort()
	var got = _weighted(_dice(run, "who"), ids, func(id): return REGION_WEIGHT if region != "" and str(db.champions[id].get("region", "")) == region else 1)
	return str(got) if got != null else ""

static func _can_race(db, champ) -> bool:
	var card = db.cards.get(str(champ.get("card", "")), {})
	return not card.is_empty() and int(card.get("cost", 99)) <= MAX_COST and db.decks.has(_deck_of(db, champ))

# The enemy copy of their starting deck where one exists (content/base/decks/enemy_decks.json), else the deck itself.
static func _deck_of(db, champ) -> String:
	var own = str(champ.get("starter_deck", ""))
	var foe = own.replace(":starter_", ":foe_starter_")
	return foe if db.decks.has(foe) else own

# The Nexus of the road's strongest elite (0 on a map without one). A grudge foe has extra Nexus of its own.
static func _elite_nexus(adv) -> int:
	var best = 0
	for n in adv.get("nodes", []):
		if str(n.get("type", "")) == "elite" and typeof(n.get("enemy")) == TYPE_DICTIONARY and not n.has("secret") and not n.has("grudge") and not n.has("echo"):
			best = max(best, int(n["enemy"].get("nexus", 20)))
	return best

# ---------- the race ----------
static func active(state) -> bool:
	return typeof(state.get("rival")) == TYPE_DICTIONARY and not bool(state["rival"].get("beaten", false))

static func eye(state) -> String:
	return str(state["rival"].get("eye", "")) if active(state) else ""

# How many things they have picked up.
static func taken(state) -> int:
	return state["rival"]["haul"].size() if active(state) else 0

# The stop they set their eye on next, among the ones you can go to from where you stand.
static func look_ahead(run):
	if not active(run.state):
		return
	var state = run.state
	var from = str(state.get("position", ""))
	var here = run.node(from) if from != "" else null
	var ids = (here["next"] if here != null else run.adventure().get("start", {}).get("nodes", [])).filter(func(id): return run.node(id) != null)
	var open = ids.filter(func(id): return _wants(run, run.node(id)) and not ids.any(func(other): return other != id and _leads_to(run, other, id)))
	var got = _weighted(_dice(run, "eye|" + from), open, func(id): return int(WANTS.get(str(run.node(id)["type"]), 0)))
	state["rival"]["eye"] = str(got) if got != null else ""

static func _wants(run, n) -> bool:
	return not n.has("secret") and not n.has("grudge") and not n.has("echo") and not n.get("next", []).is_empty() and WANTS.has(str(n.get("type", "")))

static func _leads_to(run, from, to) -> bool:
	var seen = {}
	var todo = [from]
	while not todo.is_empty():
		var id = todo.pop_back()
		if id == to:
			return true
		if seen.has(id):
			continue
		seen[id] = true
		var n = run.node(id)
		if n != null:
			todo.append_array(n.get("next", []))
	return false

# You move to stop `id`: the stop they had their eye on is theirs, unless it is this one.
static func on_move(run, id: String):
	var want = eye(run.state)
	if want == "":
		return
	var rv = run.state["rival"]
	rv["eye"] = ""
	rv.erase("left")
	if want == id:
		rv["left"] = {"stop": id, "options": []}
		run.state["gold"] += FIRST_GOLD
		run.state["stats"]["gold_earned"] += FIRST_GOLD
		rv["news"] = "You got there first: +%d gold." % FIRST_GOLD
		return
	var find = _whole_find(run, run.node(want))
	find["from"] = want
	rv["nexus"] = int(rv["nexus"]) + _part(rv, NEXUS_PER_STOP)
	_keep(run, find)
	rv["gone"][want] = find["words"]
	rv["news"] = "%s took the stop you left: %s." % [first_name(rv["name"]), find["words"]]
	_dress(run)

static func _part(rv, share: float) -> int:
	return max(1, int(round(float(rv["base"]) * share)))

# Things you turned down at the stop you beat them to: [{kind, id}] (AdventureRun.choose_reward and leave).
static func left_behind(state, list: Array):
	if active(state) and typeof(state["rival"].get("left")) == TYPE_DICTIONARY:
		state["rival"]["left"]["options"].append_array(list)

# What an open reward offer holds besides option `taken_index`, as finds.
static func others(offer, taken_index: int) -> Array:
	var out = []
	var kind = str(offer.get("kind", ""))
	if not kind in ["card", "power", "relic", "item", "upgrade", "champion"] or str(offer.get("pool", "")) == Oaths.POOL:
		return out   # (an Oath you do not swear is nobody's)
	for i in range(offer["options"].size()):
		if i != taken_index:
			var o = offer["options"][i]
			out.append({"kind": "item" if kind == "upgrade" else kind, "id": str(o["item"]) if typeof(o) == TYPE_DICTIONARY else str(o)})
	return out

# The wares nobody bought.
static func unsold(offer) -> Array:
	return offer.get("items", []).filter(func(w): return not w["sold"]).map(func(w): return {"kind": "item" if w["kind"] == "upgrade" else w["kind"], "id": str(w["id"])})

# A stop is done and you are back on the map: they pick up one thing you left there, then look for the next stop.
static func after_stop(run):
	if not active(run.state):
		return
	var rv = run.state["rival"]
	var left = rv.get("left", {})
	rv.erase("left")
	if not left.is_empty() and str(left["stop"]) == str(run.state.get("position", "")):
		var pool = left["options"].filter(func(o): return _useful(run, o))
		if not pool.is_empty():
			var find = pool[_dice(run, "left|" + str(left["stop"])).next_int(pool.size())].duplicate()
			find["from"] = str(left["stop"])
			_keep(run, find)
			rv["news"] = str(rv.get("news", "")) + " %s picked up what you left: %s." % [first_name(rv["name"]), find["words"]]
			_dress(run)
	look_ahead(run)
	if rv.has("news"):
		if str(run.state.get("notice", "")) == "":
			run.state["notice"] = rv["news"]
		run._log(rv["news"])
		rv.erase("news")

# ---------- what they pick up ----------
# A power or relic a battle side can carry: always on, its own rules only, and not tied to a champion.
static func _carries(p) -> bool:
	return typeof(p) == TYPE_DICTIONARY and not p.get("abilities", []).is_empty() and not p.get("pet", false) and not p.has("oath") \
		and not p.has("vow_of") and not p.has("champions") and str(p.get("champion", "")) == "" and not p.has("requires") and not p.get("trophy", false)

static func _held(rv, id) -> bool:
	return rv["haul"].any(func(f): return str(f.get("id", "")) == id)

static func _useful(run, find) -> bool:
	var db = run.db
	var id = str(find["id"])
	if _held(run.state["rival"], id):
		return false
	match str(find["kind"]):
		"power", "relic":
			return _carries(db.ability_source(id))
		"card":
			return db.cards.has(id)
		"champion":
			return db.champions.has(id) and db.cards.has(str(db.champions[id].get("card", "")))
		"item":
			return _card_for(run, id) != ""
	return false

# Where an item goes: their champion first, else the first card of their deck that can wear it ("" = none).
static func _card_for(run, item_id: String) -> String:
	var rv = run.state["rival"]
	var db = run.db
	var champ = db.champions[rv["champion"]]
	var cards = [str(champ["card"])]
	for id in db.decks[_deck_of(db, champ)]["cards"].keys() + rv["haul"].filter(func(f): return f["kind"] == "card").map(func(f): return f["id"]):
		if not cards.has(str(id)):
			cards.append(str(id))
	for id in cards:
		if rv["haul"].filter(func(f): return str(f.get("on", "")) == id).size() < ITEMS_PER_CARD and db.why_no_item(id, item_id) == "":
			return id
	return ""

# What a whole stop gives them.
static func _whole_find(run, n) -> Dictionary:
	var rv = run.state["rival"]
	var kind = str(n["type"])
	var r = _dice(run, "whole|" + str(n["id"]))
	if kind in ["treasure", "gold", "event"]:
		rv["gold"] = min(MAX_GOLD, int(rv["gold"]) + STOP_GOLD)
	match kind:
		"gold", "event":
			return {"kind": "gold", "id": "", "words": "%d gold" % STOP_GOLD}
		"healer", "removal":
			rv["nexus"] = int(rv["nexus"]) + _part(rv, NEXUS_PER_CAMP)
			return {"kind": "nexus", "id": "", "words": "a rest (+%d Nexus health)" % (_part(rv, NEXUS_PER_CAMP) + _part(rv, NEXUS_PER_STOP))}
	var got = null
	match kind:
		"relic":
			got = _pick(run, r, "relic", run.db.relics.keys().filter(func(id): return run.db.relics[id].get("universal", false) and not str(id).contains("+")))
		"item", "upgrade", "shop", "trader":
			got = _pick(run, r, "item", run.db.items.keys().filter(func(id): return run.item_offered(id)))
		"card", "encounter", "champion":
			got = _pick(run, r, "card", own_cards(run.db, rv["champion"]))
		_:
			got = _pick(run, r, "power", run.db.powers.keys().filter(func(id): return run.db.powers[id].get("universal", false) and not str(id).contains("^")))
	if got == null:
		rv["gold"] = min(MAX_GOLD, int(rv["gold"]) + STOP_GOLD)
		return {"kind": "gold", "id": "", "words": "%d gold" % STOP_GOLD}
	return got

static func _pick(run, r, kind: String, ids: Array) -> Variant:
	var pool = ids.map(func(id): return {"kind": kind, "id": str(id)}).filter(func(f): return _useful(run, f))
	pool.sort_custom(func(a, b): return a["id"] < b["id"])
	return _weighted(r, pool, func(f): return RARITY_WEIGHT.get(_rarity(run, f), 3))

static func _rarity(run, find) -> String:
	match str(find["kind"]):
		"power":
			return run.power_rarity(find["id"])
		"relic":
			return str(run.db.relics.get(find["id"], {}).get("rarity", "common"))
		"item":
			return str(run.db.items.get(find["id"], {}).get("rarity", "common"))
	return "common"

# The rival's own support and reward cards: what they shuffle in on the road.
static func own_cards(db, champ: String) -> Array:
	var out = []
	var c = db.champions[champ]
	for id in c.get("support_cards", []) + c.get("reward_cards", []):
		if db.cards.has(id) and not out.has(id) and int(db.cards[id].get("cost", 99)) <= MAX_COST:
			out.append(id)
	return out

static func power_cap(run) -> int:
	for row in POWER_CAPS:
		if Foes.tier_of(run.adventure()) <= int(row[0]):
			return int(row[1])
	return 0

# Puts a find into the haul; what they have no room for is sold.
static func _keep(run, find: Dictionary):
	var rv = run.state["rival"]
	var kind = str(find["kind"])
	find["words"] = find.get("words", _words(run.db, find))
	var full = false
	if kind in ["power", "relic"]:
		full = rv["haul"].filter(func(f): return f["kind"] in ["power", "relic"]).size() >= power_cap(run)
	elif kind in ["card", "champion"]:
		full = rv["haul"].filter(func(f): return f["kind"] in ["card", "champion"]).size() >= MAX_CARDS
	elif kind == "item":
		full = haul_of(run.state, ["item"]).size() >= MAX_ITEMS
		find["on"] = _card_for(run, find["id"])
		find["words"] = "%s on %s" % [find["words"], _card_name(run.db, find["on"])]
	if full:
		rv["gold"] = min(MAX_GOLD, int(rv["gold"]) + SPARE_GOLD)
		find["words"] += " (sold for %d gold)" % SPARE_GOLD
		find["kind"] = "gold"
	rv["haul"].append(find)

static func _words(db, find) -> String:
	var id = str(find["id"])
	match str(find["kind"]):
		"power", "relic":
			return str(db.ability_source(id).get("name", id))
		"item":
			return str(db.items.get(id, {}).get("name", id))
		"card":
			return "%d %s" % [CARD_COPIES, _card_name(db, id)]
		"champion":
			return _card_name(db, str(db.champions[id]["card"]))
	return id

static func _card_name(db, id: String) -> String:
	return str(db.cards.get(db.base_of(id), {}).get("name", id))

# "Kaito, the Iron Fist" -> "Kaito".
static func first_name(name: String) -> String:
	return name.get_slice(",", 0).strip_edges()

# ---------- the duel ----------
static func haul_of(state, kinds: Array) -> Array:
	return state["rival"]["haul"].filter(func(f): return kinds.has(str(f["kind"]))) if typeof(state.get("rival")) == TYPE_DICTIONARY else []

# Builds the duel's stop from what they hold now, so its preview is always up to date.
static func _dress(run):
	var rv = run.state["rival"]
	var db = run.db
	var champ = db.champions[rv["champion"]]
	var cards = db.deck_list(_deck_of(db, champ))
	for f in haul_of(run.state, ["card"]):
		for i in range(CARD_COPIES):
			cards.append(f["id"])
	for f in haul_of(run.state, ["champion"]):
		cards.append(str(db.champions[f["id"]]["card"]))
	var enemy = {"nexus": int(rv["base"]) + int(rv["nexus"]), "cards": cards, "personality": PERSONALITY.get(str(champ.get("playstyle", "")), "midrange"),
		"powers": haul_of(run.state, ["power", "relic"]).map(func(f): return f["id"]),
		"items": haul_of(run.state, ["item"]).map(func(f): return {"card": f["on"], "item": f["id"]}),
		"effect": run.NO_EFFECT, "trial": run.NO_EFFECT, "portent": run.NO_EFFECT, "battlefield": run.NO_EFFECT, "mission": run.NO_EFFECT, "monster": run.NO_EFFECT, "fixed": true}   # their finds are the twist
	rv["stop"] = {"id": ID, "type": "elite", "rival": true, "name": rv["name"], "description": "Your rival on this road.",
		"next": [], "enemy": enemy, "reward": reward_for(run)}

# Their powers to choose from (any rare or better one while they hold none you could use), and their gold.
static func reward_for(run) -> Dictionary:
	var out = {"gold": BASE_GOLD + int(run.state["rival"]["gold"]), "choose": "power", "count": 3}
	if pool(run).is_empty():
		out["min_rarity"] = "rare"
	else:
		out["pool"] = POOL
	return out

static func pool(run) -> Array:
	return haul_of(run.state, ["power"]).map(func(f): return f["id"]).filter(func(id): return run.why_no_power(id) == "")

# Do they bar the way to stop `n`? (the boss that ends the road, or the secret one that ends it another way)
static func bars(run, n) -> bool:
	return active(run.state) and run.is_final_boss(n)

static func begin_fight(run):
	var rv = run.state["rival"]
	rv["met"] = true
	_dress(run)
	run._log("%s bars your way to the boss." % rv["name"])

# The duel and its reward are done: back on the map, with the last boss next.
static func finish(run):
	var state = run.state
	var carried = state["rival"]["haul"].size()
	RunStory.note(state, "rival", {"foe": str(state["rival"]["name"]), "how": "Raced you down the whole road and lost the duel at its end." if carried < 2 else
		"Took %d things from this road, brought them all to the duel, and lost." % carried})
	state["rival"]["beaten"] = true
	state["rivals_beaten"] = state.get("rivals_beaten", []) + [str(state["rival"]["champion"])]
	var got = run.heal_nexus(int(ceil(float(state["max_nexus"]) * HEAL_PERCENT / 100.0)))
	state["notice"] = "%s is beaten%s. The way to the boss is open." % [first_name(state["rival"]["name"]), (" and you catch your breath (+%d Nexus health)" % got) if got > 0 else ""]

# ---------- head to head (profile["rivals"]: {champion id: {beat, lost}}) ----------
# main, once a run is over. Returns {name, won, beat, lost} for the end page ({} when no duel was fought).
static func record(profile, state) -> Dictionary:
	if typeof(profile.get("rivals")) != TYPE_DICTIONARY:
		profile["rivals"] = {}
	var out = {}
	for champ in state.get("rivals_beaten", []):
		out = _note(profile, champ, "beat")
	if active(state) and str(state.get("node", "")) == ID and str(state.get("status", "")) == "lost":
		out = _note(profile, str(state["rival"]["champion"]), "lost")
	if not out.is_empty() and typeof(state.get("rival")) == TYPE_DICTIONARY:
		out["name"] = str(state["rival"]["name"])
	return out

static func _note(profile, champ, what) -> Dictionary:
	var row = profile["rivals"].get(champ, {})
	row[what] = int(row.get(what, 0)) + 1
	profile["rivals"][champ] = row
	return {"champion": champ, "won": what == "beat", "beat": int(row.get("beat", 0)), "lost": int(row.get("lost", 0))}

# "You beat them 2 times and lost once." ("" before the first duel)
static func record_text(profile, champ: String) -> String:
	var all = profile.get("rivals", {}) if profile != null else {}
	var row = all.get(champ, {}) if typeof(all) == TYPE_DICTIONARY else {}
	if typeof(row) != TYPE_DICTIONARY or row.is_empty():
		return ""
	return "Duels before this one: %d won, %d lost." % [int(row.get("beat", 0)), int(row.get("lost", 0))]

# ---------- words ----------
static func chip_text(state) -> String:
	return "RIVAL: %s, %d TAKEN" % [first_name(state["rival"]["name"]).to_upper(), taken(state)] if active(state) else ""

static func rules_text() -> String:
	return "\n".join(PackedStringArray([
		"They race you for the stop their mark stands on. Go elsewhere and they take it whole.",
		"Get there first and you win %d gold, and they only pick up one thing you leave there." % FIRST_GOLD,
		"They wait in front of the last boss with everything they took. Beat them to win one of their powers and their gold."]))

# What a stop preview says about the race: how it works and what they carry on their own page (`record`: your duels so
# far), what the stop means on any other.
static func preview_text(run, n, record: String) -> String:
	if not n.get("rival", false):
		return stop_text(run, n)
	var carried = haul_text(run)
	return "\n".join(PackedStringArray([rules_text(), ("They carry: %s." % carried) if carried != "" else "", record].filter(func(l): return l != "")))

# The words on a preview's go button; the last boss waits behind the duel.
static func go_text(run, n, usual: String) -> String:
	return "DUEL " + first_name(run.state["rival"]["name"]).to_upper() if run != null and bars(run, n) else usual

# What they carry, in one line ("" with nothing yet). Powers and relics have their own icons in the preview.
static func haul_text(run) -> String:
	var parts = []
	for f in haul_of(run.state, ["card", "champion", "item"]):
		parts.append(str(f["words"]))
	if int(run.state["rival"]["gold"]) > 0:
		parts.append("%d gold" % int(run.state["rival"]["gold"]))
	return ", ".join(PackedStringArray(parts))

# What a stop means for the race ("" when it means nothing).
static func stop_text(run, n) -> String:
	if not active(run.state) or n == null:
		return ""
	var who = first_name(run.state["rival"]["name"])
	if bars(run, n):
		return "%s bars the way: you duel them first, then the boss." % who
	var want = eye(run.state)
	if want == "" or not run.available_nodes().has(n["id"]):
		return ""
	if str(n["id"]) == want:
		return "%s is racing you here: get there first for %d gold, and they only pick up one thing you leave." % [who, FIRST_GOLD]
	return "Go here and %s takes %s." % [who, _stop_name(run.node(want))]

static func _stop_name(n) -> String:
	var name = str(n.get("name", ""))
	return name if name != "" else "the %s stop" % str(n["type"])

const LINES = {
	"intro": ["You took your time, {you}. I took everything else.", "One of us meets the boss today. It won't be you.",
		"Good road, wasn't it? I picked it clean.", "I hoped you would make it this far, {you}."],
	"intro_power": ["You left {power} lying there. It suits me.", "Recognise {power}? You could have had it."],
	"defeat": ["Fine. The road is yours. So is my purse.", "You run well, {you}. Finish it for both of us."],
	"win": ["Better luck on the next road, {you}.", "I'll give the boss your regards."],
}

# A line for a moment of the duel (intro, defeat, win), picked by a stable hash like the bosses' lines.
static func line(run, moment: String, salt) -> String:
	var rv = run.state["rival"]
	var pool = LINES.get(moment, []).duplicate()
	var powers = haul_of(run.state, ["power"])
	if moment == "intro" and not powers.is_empty():
		pool = LINES["intro_power"] + pool
	if pool.is_empty():
		return ""
	var mine = run.db.champions.get(str(run.state.get("champion_id", "")), {})
	var you = first_name(_card_name(run.db, str(mine["card"]))) if mine.has("card") else "Champion"
	var text = str(pool[abs(hash("%s|%s|%s" % [rv["champion"], moment, str(salt)])) % pool.size()])
	return text.replace("{you}", you).replace("{power}", str(powers[-1]["words"]) if not powers.is_empty() else "")
