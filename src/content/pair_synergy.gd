extends RefCounted
# How well two champions play together (Thomas, 2026-12-25: a synergy rating for the two you selected, and recommended
# partners). No UI here (src/ui/pair_ui.gd); tests: tests/suites/pair_synergy.gd.
#
# It is worked out from what the cards do, for the star set each champion plays, in four parts:
#   gives   what one champion's cards, spells and star powers ask for ("when you cast a spell", "your Soldiers") and the
#           other's deck brings, both ways round (src/content/partners.gd reads the cards). What every deck brings
#           counts for little (COMMON)
#   plan    how many of each one's cards suit what the other plays towards (synergy buckets)
#   curve   something to play early and something to finish with, once the two decks are one
#   duo     a named duo (content kind duos) or two of one region bring a bonus of their own
# rate() -> {"score" 0-10, "tier" S to D as champion ratings, "reasons": [{"kind", "text"}], best first}.
# best() -> the partners a champion goes best with. A champion's part is read once and kept on the database.
const RunStory = preload("res://src/progression/run_story.gd")
const Partners = preload("res://src/content/partners.gd")
const Synergies = preload("res://src/content/synergies.gd")
const StarSets = preload("res://src/progression/star_sets.gd")
const RunExtras = preload("res://src/adventure/run_extras.gd")
const ChampionRatings = preload("res://src/content/champion_ratings.gd")

const ENOUGH = 5.0       # copies in the other deck that bring a thing for it to count in full
const LEAD_ASKS = 4.0    # how much more a champion's own card and star powers ask than one copy of a card
const TOO_COMMON = 0.55  # what more than this share of champions bring anyway is no reason to pair two
const WORDS = {"spell": "spells", "equipment": "equipment", "landmark": "landmarks", "dies": "allies that fall", "hurts": "damage to your own allies",
	"op:heal": "healing", "op:drain": "drains", "op:summon": "units that join", "op:revive": "revivals", "op:recruit": "recruits", "op:discard": "discards",
	"op:discard_enemy": "enemy discards", "op:foresee": "Foresee", "op:frostbite": "Frostbite", "op:create": "made cards", "op:conjure": "Conjure", "op:forge": "Forge",
	"op:graft": "grafts", "op:steal_card": "stolen cards", "op:steal_unit": "stolen units", "op:capture": "captures", "op:duel": "duels", "op:toss": "Toss",
	"op:balloon": "Balloons", "op:shuffle_into_deck": "cards shuffled into the deck", "op:set_snare": "snares", "op:hex": "hexes", "op:recur": "returning allies",
	"op:charge_ultimate": "Ultimate charge", "op:arm_nexus": "an armed Nexus"}
# What each part is worth in points of 10, and where its scale lies.
const START = 1.5
const GIVES = 7.0
const PLAN = 2.5
const PLAN_LOW = 0.2
const PLAN_HIGH = 0.8
const PLAN_SAY = 0.4
const CURVE = 1.0
const EARLY = 0.35
const EARLY_LOW = 0.2
const LATE = 0.1
const DUO = 1.0
const WORTH_SAYING = 0.08
const TIERS = [["S", 7.0], ["A", 5.5], ["B", 4.0], ["C", 2.5], ["D", 0.0]]

# ---------- one champion ----------
# {"brings": {tag: copies}, "asks": {tag: weight}, "buckets": [..], "cards": [[buckets it fits, copies], ..], "costs": [per cost 0..10], "size"}
static func profile(db, champ_id: String, const_id := "") -> Dictionary:
	var kept = db.get_meta("pair_profiles") if db.has_meta("pair_profiles") else {}
	var key = champ_id + "|" + (const_id if db.constellations.get(const_id, {}).has("set") else "")
	if kept.has(key):
		return kept[key]
	var champ = db.champions[champ_id]
	var own = str(champ["card"])
	var out = {"brings": {}, "asks": {}, "buckets": Synergies.of_champion(db, champ_id), "cards": [], "costs": [], "size": 0}
	var focus = str(db.constellations.get(const_id, {}).get("focus", ""))
	if db.synergies.has(focus):
		out["buckets"] = [focus] + out["buckets"].filter(func(b): return b != focus)
	out["costs"].resize(11)
	out["costs"].fill(0)
	var copies = {}
	for id in StarSets.deck_list(db, champ_id, const_id):
		copies[id] = int(copies.get(id, 0)) + 1
	for id in copies:
		var n = copies[id]
		_add(out["brings"], Partners.brings(db, id), n)
		_add(out["asks"], Partners.asks(db, id), LEAD_ASKS if id == own else float(n))
		out["costs"][clampi(int(db.cards[id].get("cost", 0)), 0, 10)] += n
		out["size"] += n
		if not db.cards[id].get("champion", false):
			out["cards"].append([Synergies.of_card(db, id), n])
	for n in db.constellations.get(const_id if const_id != "" else default_set(db, champ_id), {}).get("nodes", []):
		if n.get("kind", "") != "star":
			continue
		for pw in n.get("effect", {}).get("powers", []):
			var tags = Partners.of_power(db, pw)
			_add(out["asks"], tags["asks"], LEAD_ASKS / 2.0)
			_add(out["brings"], tags["brings"], 2)
	out["asks"].erase("card:" + db.champion_root(own))   # nobody else can bring that
	kept[key] = out
	db.set_meta("pair_profiles", kept)
	return out

static func default_set(db, champ_id) -> String:
	for id in db.constellations:
		var c = db.constellations[id]
		if c.get("champion", "") == champ_id and c.get("default", false):
			return id
	return ""

static func _add(into: Dictionary, tags: Dictionary, n):
	for t in tags:
		into[t] = float(into.get(t, 0.0)) + n

# ---------- how rare a thing is ----------
# {tag: share of the champions whose deck brings it}: a pair is not made for each other by what anyone would bring.
static func common(db) -> Dictionary:
	if db.has_meta("pair_common"):
		return db.get_meta("pair_common")
	var n = {}
	for champ in db.champions:
		var b = profile(db, champ)["brings"]
		for t in b:
			n[t] = float(n.get(t, 0.0)) + min(1.0, b[t] / ENOUGH)
	for t in n:
		n[t] /= float(max(1, db.champions.size()))
	db.set_meta("pair_common", n)
	return n

# The same work a slice at a time while a menu shows (src/ui/script_warmup.gd); true once it is done.
static func warm_step(db, budget_usec) -> bool:
	if db.has_meta("pair_common"):
		return true
	var start = Time.get_ticks_usec()
	for champ in db.champions:
		profile(db, champ)
		if Time.get_ticks_usec() - start >= budget_usec:
			return false
	common(db)
	return true

# What `giver`'s deck brings of what `taker` asks for: [0..1, [[tag, worth], ...] best first].
static func gives(db, giver: Dictionary, taker: Dictionary) -> Array:
	var usual = common(db)
	var whole = 0.0
	var got = 0.0
	var what = []
	for t in taker["asks"]:
		var w = float(taker["asks"][t]) * max(0.0, 1.0 - float(usual.get(t, 0.0)) / TOO_COMMON)
		if w <= 0.0:
			continue
		whole += w
		var have = min(1.0, float(giver["brings"].get(t, 0.0)) / ENOUGH)
		if have > 0.0:
			got += w * have
			what.append([t, w * have])
	what.sort_custom(func(a, b): return a[1] > b[1])
	return [got / max(whole, 1.0), what, got]

# ---------- two champions ----------
# How many of `cards_of`'s cards suit what `plays` works towards: [count, size]. Champions and their spells are left out
# of the count, never of the size.
static func suited(cards_of: Dictionary, plays: Dictionary) -> int:
	var n = 0
	for row in cards_of["cards"]:
		if plays["buckets"].any(func(b): return row[0].has(b)):
			n += int(row[1])
	return n

static func rate(db, a: String, b: String, const_a := "", const_b := "") -> Dictionary:
	if a == b or not db.champions.has(a) or not db.champions.has(b):
		return {}
	var pa = profile(db, a, const_a)
	var pb = profile(db, b, const_b)
	var na = short_name(db, a)
	var nb = short_name(db, b)
	var reasons = []
	var points = START
	var to_a = gives(db, pb, pa)
	var to_b = gives(db, pa, pb)
	points += GIVES * (sqrt(min(1.0, to_a[0])) + sqrt(min(1.0, to_b[0]))) / 2.0
	var mutual = _name_tags(db, to_a[1])
	if mutual != "" and mutual == _name_tags(db, to_b[1]) and min(to_a[0], to_b[0]) >= WORTH_SAYING:
		reasons.append([GIVES * sqrt(max(to_a[0], to_b[0])), {"kind": "gives", "text": "Both bring %s and both build on it." % mutual}])
	for r in [[to_a, nb, na], [to_b, na, nb]]:
		var words = _name_tags(db, r[0][1]) if reasons.is_empty() or reasons[0][1]["text"].begins_with(r[1]) else ""
		if words != "" and r[0][0] >= WORTH_SAYING:
			reasons.append([GIVES * sqrt(r[0][0]) / 2.0, {"kind": "gives", "text": "%s brings %s, which %s builds on." % [r[1], words, r[2]]}])
	var fit = [suited(pb, pa), suited(pa, pb)]
	var share = (float(fit[0]) / max(1, pb["size"]) + float(fit[1]) / max(1, pa["size"])) / 2.0
	points += PLAN * clampf((share - PLAN_LOW) / (PLAN_HIGH - PLAN_LOW), 0.0, 1.0)
	if share >= PLAN_SAY:
		var same = pa["buckets"].filter(func(x): return pb["buckets"].has(x))
		var line = "%d of %s's %d cards suit %s, and %d of %d the other way." % [fit[0], nb, pb["size"], na, fit[1], pa["size"]]
		if not same.is_empty():
			line = "Both play for %s. " % Synergies.name_of(db, same[0]).to_lower() + line
		reasons.append([PLAN * share, {"kind": "plan", "text": line}])
	var early = 0.0
	var late = 0.0
	for i in range(11):
		var n = float(pa["costs"][i] + pb["costs"][i]) / max(1, pa["size"] + pb["size"])
		early += n if i <= 2 else 0.0
		late += n if i >= 6 else 0.0
	points += CURVE * (min(1.0, early / EARLY) + min(1.0, late / LATE)) / 2.0
	if early < EARLY_LOW:
		reasons.append([0.0, {"kind": "slow", "text": "A slow start: only %d%% of the joined deck costs 2 or less." % roundi(early * 100)}])
	var duo = RunExtras.duo_for(db, a, b)
	if duo != null and duo.has("champions"):
		points += DUO
		reasons.append([DUO, {"kind": "duo", "text": "A named pair, %s: %s" % [duo["name"], duo.get("text", "")]}])
	if reasons.is_empty() or reasons.all(func(r): return r[0] <= 0.0):
		reasons.append([-1.0, {"kind": "apart", "text": "Each plays a game of their own: little that one does helps the other."}])
	reasons.sort_custom(func(x, y): return x[0] > y[0])
	var score = clampf(points, 0.0, 10.0)
	return {"score": snappedf(score, 0.1), "tier": tier(score), "reasons": reasons.map(func(r): return r[1])}

# "Veyra" of "Veyra, the Red Vow": a sentence with two full names in it is hard to read.
static func short_name(db, champ: String) -> String:
	return RunStory.first_name(str(db.champions.get(champ, {}).get("name", champ)))

# "Veyra & Grask"
static func both(db, champs: Array) -> String:
	return " & ".join(PackedStringArray(champs.map(func(c): return short_name(db, c))))

static func tier(score) -> String:
	for t in TIERS:
		if float(score) >= t[1]:
			return t[0]
	return "D"

# The champions of `ids` that go best with `lead`: [[champion, rating], ...]. `const_of`: Callable(champion) -> the
# constellation it plays.
static func best(db, lead: String, ids: Array, const_of: Callable, count := 6) -> Array:
	var rows = []
	for id in ids:
		if id != lead:
			var r = rate(db, lead, id, const_of.call(lead), const_of.call(id))
			if not r.is_empty():
				rows.append([id, r])
	rows.sort_custom(func(x, y): return x[1]["score"] > y[1]["score"] or (x[1]["score"] == y[1]["score"] and x[0] < y[0]))
	return rows if count <= 0 else rows.slice(0, count)

# ---------- words ----------
static func _name_tags(db, what: Array) -> String:
	var words = []
	for row in what:
		var w = tag_words(db, row[0])
		if w != "" and not words.has(w) and (words.is_empty() or row[1] >= what[0][1] * 0.3):
			words.append(w)
		if words.size() == 2:
			break
	return " and ".join(PackedStringArray(words))

# A tag in words that fit after "brings", "" for one that says nothing to a player (a hidden counter).
static func tag_words(db, tag: String) -> String:
	if WORDS.has(tag):
		return WORDS[tag]
	var rest = tag.substr(tag.find(":") + 1)
	match tag.get_slice(":", 0):
		"sub": return str(db.subtypes.get(rest, {}).get("plural", ""))
		"kw":
			var kw = db.keywords.get(rest, db.keywords.get("base:" + rest, {}))
			return str(kw.get("name", ""))
		"card": return str(db.cards.get(rest, {}).get("name", ""))
	return ""
