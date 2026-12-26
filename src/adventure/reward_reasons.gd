extends RefCounted
# The reward helper (2026-12-25, Thomas: "each card you're offered says in one line why it suits your deck, or why it
# doesn't"). No screen code: of(run, kind, option, opts) answers {"tone", "text", "more"} for a card, power, relic,
# item, upgrade or support champion that a run is offered:
#   text   one short line, the best reason found ("Tamsin rewards spells", "Needs Drakes, you have none")
#   tone   "good" (it works together with something you have), "fair" (same style, or useful in any deck),
#          "poor" (nothing you have builds on it, or it needs what you don't have)
#   more   every reason found, best first (the hover panel lists them)
# It reads the rules of a card, never its words: scan() lists what an entry GIVES (its kinds, keywords, what it makes
# happen) and what it WANTS (what its triggers, conditions and "with_..." filters look for), both as keys:
#   "s:<subtype>"   "k:<keyword>"   "e:<event>" (EVENTS below)   "c:<counter>" (gives only)
# A reason is a key that one side gives and the other wants. Everything is worked out from the run's state: nothing is
# rolled, saved or changed. A new trigger, op or level-up counter that stands for one of EVENTS goes in its row there.
const PairRun = preload("res://src/adventure/pair_run.gd")
const Synergies = preload("res://src/content/synergies.gd")
const DeckBonds = preload("res://src/content/deck_bonds.gd")

# What can happen in a battle that a card may cause and another may wait for. "wants": triggers that wait for it,
# "counters": level-up counters it raises, "types"/"ops"/"keywords": what causes it. "words" is what a card "rewards";
# "cards" names the deck cards that cause it. "loose": every deck does it now and then, so it is never missing.
const EVENTS = {
	"spell": {"words": "spells", "cards": "spells", "wants": ["spell_cast"], "counters": ["spells_cast", "spells_cast_round"], "types": ["spell"]},
	"gear": {"words": "equipment", "cards": "equipment cards", "wants": ["ally_equipped", "ally_throws"], "counters": ["allies_equipped", "equip_swaps"], "types": ["equipment"], "ops": ["outfit"]},
	"forge": {"words": "forging", "cards": "Forge cards", "wants": ["ally_forged"], "counters": ["forges"], "ops": ["forge"]},
	"landmark": {"words": "landmarks", "cards": "landmarks", "wants": ["ally_countdown_completes"], "counters": ["countdowns_completed"], "types": ["landmark"]},
	"frost": {"words": "Frostbite", "cards": "Frostbite cards", "wants": ["enemy_frostbitten"], "ops": ["frostbite"]},
	"discard": {"words": "discards", "cards": "discard cards", "wants": ["card_discarded"], "counters": ["cards_discarded"], "ops": ["discard"]},
	"foresee": {"words": "Foresee", "cards": "Foresee cards", "wants": ["foreseen"], "counters": ["foresees"], "ops": ["foresee"]},
	"heal": {"words": "healing", "cards": "healing cards", "wants": ["you_heal", "nexus_overheals"], "ops": ["heal", "drain"], "keywords": ["lifesteal"]},
	"capture": {"words": "captures", "cards": "capture cards", "wants": ["you_capture"], "counters": ["units_captured"], "ops": ["capture"]},
	"steal": {"words": "stealing", "cards": "stealing cards", "wants": ["you_steal"], "counters": ["cards_stolen", "units_stolen", "units_borrowed"], "ops": ["steal_card", "steal_unit", "steal_power"], "keywords": ["pickpocket"]},
	"graft": {"words": "Grafts", "cards": "Graft cards", "wants": ["ally_grafted"], "counters": ["grafts"], "ops": ["graft"]},
	"balloon": {"words": "Balloons", "cards": "Balloon cards", "wants": ["balloon_pops"], "counters": ["pops"], "ops": ["balloon"]},
	"duel": {"words": "duels", "cards": "duel cards", "wants": ["ally_wins_duel"], "counters": ["duels_won"], "ops": ["duel"]},
	"knot": {"words": "Knots", "cards": "Knot cards", "wants": ["knot_played"], "counters": ["knots_played"], "ops": ["knot"]},
	"gambit": {"words": "Gambits", "cards": "Gambit cards", "wants": ["gambit_pays"], "ops": ["gambit"]},
	"mask": {"words": "Masks", "cards": "Mask cards", "wants": ["mask_shatters"], "ops": ["masquerade"]},
	"reflection": {"words": "Reflections", "cards": "Reflection cards", "wants": ["reflection_shatters"], "counters": ["reflections_shattered"], "ops": ["reflect"]},
	"rewrite": {"words": "Rewrites", "cards": "Rewrite cards", "wants": ["card_rewritten"], "counters": ["rewrites"], "ops": ["rewrite"]},
	"toss": {"words": "Tosses", "cards": "Toss cards", "counters": ["cards_tossed"], "ops": ["toss"]},
	"create": {"words": "created cards", "cards": "cards that create more", "wants": ["card_created"], "counters": ["cards_created"], "ops": ["create", "create_copy", "conjure", "copy_to_hand"], "loose": true},
	"draw": {"words": "card draw", "cards": "cards that draw", "wants": ["card_drawn"], "counters": ["cards_drawn"], "ops": ["draw"], "loose": true},
	"death": {"words": "allies that die", "cards": "allies that die", "wants": ["ally_dies"], "counters": ["allies_died"], "keywords": ["ephemeral"], "loose": true},
	"kill": {"words": "kills", "cards": "removal cards", "wants": ["enemy_dies", "ally_kills"], "counters": ["enemies_died", "ally_kills"], "ops": ["volley", "execute"], "keywords": ["challenger"], "loose": true},
	"nexus": {"words": "Nexus strikes", "cards": "hard to block units", "wants": ["ally_strikes_nexus"], "counters": ["nexus_strikes"], "keywords": ["elusive", "fearsome", "overwhelm", "scout"], "loose": true},
	"block": {"words": "good blockers", "cards": "good blockers", "wants": ["ally_blocks"], "counters": ["blocks"], "keywords": ["tough", "barrier"], "loose": true},
	"survive": {"words": "allies that survive damage", "cards": "allies that survive damage", "wants": ["ally_survives_damage"], "counters": ["allies_survived_damage"], "loose": true},
	"summon": {"words": "extra allies", "cards": "cards that summon more", "wants": ["ally_summoned", "ally_joins"], "counters": ["units_joined", "recruited"], "ops": ["summon", "summon_copy", "recruit", "revive"], "loose": true},
}
# Conditions that narrow a trigger to one kind of card: "when you summon a Drake" waits for Drakes, not for any ally.
const NARROW = ["event_card_subtype", "event_unit_subtype", "event_unit_has_keyword", "event_unit_has_stacks", "event_card_is", "event_card_type"]
const OWN_TARGETS = ["self", "all_allies", "other_allies", "strongest_ally", "weakest_ally", "random_ally", "weakest_other_ally", "strongest_other_ally", "ally_champions", "neighbours"]
const CACHE = "reward_reason_scan"
const CTX = "reward_reason_ctx"

const GOOD_FROM = 60      # a reason at least this strong is "good"; weaker ones are "fair"
const ENOUGH = 4          # this many cards of a kind make a card that rewards them worth it
const CHEAP = 2           # a cheap card costs this or less
const BIG = 6             # a big card costs this or more

# ---------- what an entry gives and wants ----------

# {"is": {key: true}, "makes": {key: true}, "wants": {key: true}, "level": {counter: true}} of a card, power, relic or
# item. "is" is the card itself, "makes" what its rules bring about. Kept per id while the entry stays the same.
static func scan(db, id, entry: Dictionary) -> Dictionary:
	var cache = db.get_meta(CACHE) if db.has_meta(CACHE) else {}
	var hit = cache.get(id)
	if hit != null and is_same(hit[0], entry):
		return hit[1]
	var h = {"is": {}, "makes": {}, "wants": {}, "level": {}}
	_scan_into(db, entry, h, true)
	# a keyword that isn't there to be read: "Elusive" on the card itself never makes it want Elusive
	cache[id] = [entry, h]
	db.set_meta(CACHE, cache)
	return h

static func _scan_into(db, entry, h, follow: bool):
	var type = str(entry.get("type", ""))
	for s in entry.get("subtypes", []) + entry.get("adds_subtypes", []):
		h["is"]["s:" + str(s).to_lower()] = true
	for k in entry.get("keywords", []):
		_keyword(db, str(k), h["is"], h)
	for ev in EVENTS:
		if EVENTS[ev].get("types", []).has(type):
			h["is"]["e:" + ev] = true
	var where = {"card_target": str(entry.get("target", "")), "type": type, "follow": follow, "trigger": ""}
	for part in ["abilities", "effects", "move", "tumble"]:
		if entry.has(part):
			_walk(db, entry[part], h, where)
	for lu in [entry.get("level_up", {})] + entry.get("level_paths", []):
		if typeof(lu) == TYPE_DICTIONARY and str(lu.get("counter", "")) != "":
			h["level"][str(lu["counter"])] = true

# A keyword a card carries or hands out: the keyword, what it causes, and the counters its own rules raise.
static func _keyword(db, k: String, into: Dictionary, h: Dictionary):
	into["k:" + k] = true
	for ev in EVENTS:
		if EVENTS[ev].get("keywords", []).has(k):
			into["e:" + ev] = true
	for c in _counters_in(db.keywords.get(k, {}).get("abilities", [])):
		h["makes"]["c:" + c] = true

static func _counters_in(x) -> Array:
	var out = []
	if typeof(x) == TYPE_DICTIONARY:
		if str(x.get("op", "")) == "add_counter":
			out.append(str(x.get("counter", "")))
		for v in x.values():
			out.append_array(_counters_in(v))
	elif typeof(x) == TYPE_ARRAY:
		for v in x:
			out.append_array(_counters_in(v))
	return out

static func _walk(db, x, h, where):
	if typeof(x) == TYPE_ARRAY:
		for v in x:
			if typeof(v) in [TYPE_DICTIONARY, TYPE_ARRAY]:
				_walk(db, v, h, where)
		return
	if typeof(x) != TYPE_DICTIONARY:
		return
	var kind = str(x.get("type", "")) if typeof(x.get("type")) == TYPE_STRING else ""
	if kind == "not":
		return   # "unless it is a Drake" asks for nothing
	if typeof(x.get("trigger")) == TYPE_STRING:
		where = where.duplicate()
		where["trigger"] = x["trigger"]
		if not _narrowed(x.get("conditions", [])):
			for ev in EVENTS:
				if EVENTS[ev].get("wants", []).has(x["trigger"]):
					h["wants"]["e:" + ev] = true
			if x["trigger"] == "on_equip" and where["type"] == "unit":
				h["wants"]["e:gear"] = true
	var target = str(x.get("target", "")) if typeof(x.get("target", "")) == TYPE_STRING else ""
	if target == "chosen":
		target = {"ally_unit": "strongest_ally", "enemy_unit": "strongest_enemy", "any_unit": "strongest_enemy"}.get(where["card_target"], target)
	var at_enemy = target.contains("enem") or str(where["trigger"]).begins_with("enemy")
	if typeof(x.get("op")) == TYPE_STRING:
		_op(db, x, x["op"], target, h, where)
	# what the rules look for
	for key in ["with_subtype", "subtype_count", "hand_distinct"]:
		if typeof(x.get(key)) == TYPE_STRING and not (key == "with_subtype" and target.contains("enem")):
			h["wants"]["s:" + x[key].to_lower()] = true
	if kind in ["event_card_subtype", "event_unit_subtype"] and not at_enemy:
		h["wants"]["s:" + str(x.get("subtype", "")).to_lower()] = true
	if kind in ["event_unit_has_keyword", "event_unit_has_stacks"] and _own_or_planted(db, str(x.get("keyword", "")), at_enemy):
		h["wants"]["k:" + str(x["keyword"])] = true
	if typeof(x.get("with_keyword")) == TYPE_STRING and _own_or_planted(db, x["with_keyword"], at_enemy):
		h["wants"]["k:" + x["with_keyword"]] = true
	if typeof(x.get("stacks")) == TYPE_STRING and x["stacks"].length() > 0 and _own_or_planted(db, x["stacks"], at_enemy):
		h["wants"]["k:" + x["stacks"]] = true
	if where["follow"]:   # the cards it makes: what they are, it makes
		var made = [x.get("card")] + (x["cards"] if typeof(x.get("cards")) == TYPE_ARRAY else []) + (x["pool"] if typeof(x.get("pool")) == TYPE_ARRAY else [])
		for cid in made:
			if typeof(cid) == TYPE_STRING and db.cards.has(cid) and not at_enemy and str(x.get("side", "")) != "enemy" and str(x.get("op", "")) != "":
				var t = {"is": {}, "makes": {}, "wants": {}, "level": {}}
				_scan_into(db, db.cards[cid], t, false)
				h["makes"].merge(t["is"])
				h["makes"].merge(t["makes"])
	for v in x.values():
		if typeof(v) in [TYPE_DICTIONARY, TYPE_ARRAY]:
			_walk(db, v, h, where)

static func _op(db, x, op: String, target: String, h, where):
	for ev in EVENTS:
		if EVENTS[ev].get("ops", []).has(op):
			h["makes"]["e:" + ev] = true
	var sub = str(x.get("subtype", "")).to_lower() if typeof(x.get("subtype", "")) == TYPE_STRING else ""
	match op:
		"add_counter":
			h["makes"]["c:" + str(x.get("counter", ""))] = true
		"grant_keyword", "add_stacks", "mark_spot":
			var amount = x.get("amount", 1)
			if typeof(x.get("keyword")) == TYPE_STRING and not (typeof(amount) in [TYPE_INT, TYPE_FLOAT] and amount < 0):
				_keyword(db, x["keyword"], h["makes"], h)
		"keyword_rule", "spend_stacks":
			if typeof(x.get("keyword")) == TYPE_STRING and db.keywords.has(x["keyword"]):
				h["wants"]["k:" + x["keyword"]] = true
		"draw", "equip_from_hand":
			if sub != "":
				h["wants"]["s:" + sub] = true
		"recruit", "conjure":
			if sub != "":
				h["makes"]["s:" + sub] = true
		"advance_countdown":
			if where["type"] != "landmark" and target != "self":
				h["wants"]["e:landmark"] = true
		"damage", "kill":
			if OWN_TARGETS.has(target):
				h["makes"]["e:death" if op == "kill" else "e:survive"] = true
			elif target.contains("enem") and not target.contains("nexus"):
				h["makes"]["e:kill"] = true
			elif target == "all_units":
				h["makes"]["e:kill"] = true
				h["makes"]["e:survive"] = true

static func _narrowed(conditions) -> bool:
	if typeof(conditions) == TYPE_DICTIONARY:
		return NARROW.has(str(conditions.get("type", ""))) or _narrowed(conditions.get("conditions", [])) or _narrowed(conditions.get("condition", []))
	if typeof(conditions) == TYPE_ARRAY:
		return conditions.any(func(c): return _narrowed(c))
	return false

# A rule about enemies with a keyword counts only for keywords you plant on them (Bounty, Venom...), never for ones
# they bring along (an enemy with Elusive is no reason to want Elusive cards).
static func _own_or_planted(db, k: String, at_enemy: bool) -> bool:
	if not db.keywords.has(k):
		return false
	return not at_enemy or k.contains(":") or k in ["vulnerable", "frostbite", "stun", "corrupted", "hexed"]

# ---------- the run ----------

# What the run is made of, for judging offers: the deck's supply per key, who wants what, the plan's buckets, costs.
# `deck`: another list than the run's deck (a relic is judged by the champion's starting deck). Kept on the run until
# its deck, powers or relics change.
static func context(run, kit_only := false) -> Dictionary:
	var db = run.db
	var champ = str(run.state.get("champion_id", ""))
	var deck = run.state.get("deck", [])
	if kit_only and db.champions.has(champ):
		var starter = str(db.champions[champ].get("starter_deck", ""))
		deck = db.deck_list(starter) if db.decks.has(starter) else deck
		if PairRun.on(run.state):   # both of a pair's
			deck = deck + db.deck_list(str(db.champions[PairRun.champions(run.state)[1]].get("starter_deck", "")))
	var held = [] if kit_only else run.state.get("powers", []) + run.state.get("relics", [])
	var key = [kit_only, deck.duplicate(), held, run.run_champions(), db.get_instance_id()]
	var slot = CTX + ("_kit" if kit_only else "")
	if run.has_meta(slot) and run.get_meta(slot)[0] == key:
		return run.get_meta(slot)[1]
	var ctx = {"champions": [], "sources": [], "cards": {}, "supply": {}, "n": deck.size(), "units": 0, "cheap": 0, "big": 0,
		"buckets": run.run_synergies(), "mains": run.run_main_synergies(), "deck": deck, "kit": kit_only}
	var stars = []
	for pw in held:
		var src = db.ability_source(pw)
		if src == null:
			continue
		if db.power_kind(pw) == "star":
			stars.append([pw, src])
		else:
			ctx["sources"].append({"name": str(src.get("name", "")), "wants": scan(db, pw, src)["wants"]})
	var who = [champ, str(run.state.get("second_champion", ""))] + ([] if kit_only else run.state.get("supports", []))
	var theirs = _stars_of(db, who[1]) if PairRun.on(run.state) else {}   # of a pair each champion reads its own stars
	for i in range(who.size()):
		if db.champions.has(who[i]) and not ctx["champions"].any(func(c): return c["id"] == who[i]):
			var own = stars.filter(func(s): return theirs.has(db.base_of(str(s[0]).get_slice("^", 0))) == (i == 1)) if i < 2 else []
			ctx["champions"].append(_champion(db, who[i], own, i < 2))
	var seen = {}
	for id in deck:
		seen[id] = int(seen.get(id, 0)) + 1
	for id in seen:
		var c = _card(db, id)
		if c.is_empty():
			continue
		var n = seen[id]
		var cost = int(c.get("cost", 0))
		ctx["units"] += n if str(c.get("type", "")) == "unit" else 0
		ctx["cheap"] += n if cost <= CHEAP else 0
		ctx["big"] += n if cost >= BIG else 0
		var h = scan(db, id, c)
		var has = h["is"].duplicate()
		has.merge(h["makes"])
		for k in has:
			ctx["supply"][k] = int(ctx["supply"].get(k, 0)) + n
		if not c.get("champion", false):
			var base = db.base_of(id)
			for k in h["wants"]:
				if not ctx["cards"].has(k):
					ctx["cards"][k] = {}
				ctx["cards"][k][base] = int(ctx["cards"][k].get(base, 0)) + n
	run.set_meta(slot, [key, ctx])
	return ctx

# The star powers of a champion's constellations, all its star sets: {power id: true}.
static func _stars_of(db, cid) -> Dictionary:
	var out = {}
	for c in db.constellations.values():
		if str(c.get("champion", "")) == cid:
			for n in c.get("nodes", []):
				for pw in n.get("effect", {}).get("powers", []):
					out[str(pw)] = true
	return out

static func _card(db, id) -> Dictionary:
	db.materialize(id)
	return db.cards.get(id, db.cards.get(db.base_of(id), {}))

# A champion with everything its forms and stars give, want and level up on. `lead`: yours, not a support champion.
static func _champion(db, cid, stars, lead: bool) -> Dictionary:
	var c = db.champions[cid]
	var out = {"id": cid, "name": short_name(c), "gives": {}, "wants": {}, "level": {}, "lead": lead, "forms": {}}
	var todo = [str(c.get("card", ""))]
	while not todo.is_empty() and out["forms"].size() < 12:
		var f = todo.pop_back()
		if out["forms"].has(f) or not db.cards.has(f):
			continue
		out["forms"][f] = true
		var h = scan(db, f, db.cards[f])
		for part in ["is", "makes"]:
			out["gives"].merge(h[part])
		out["wants"].merge(h["wants"])
		out["level"].merge(h["level"])
		todo.append_array(db.level_forms(db.cards[f]))
	for s in stars:
		var h = scan(db, s[0], s[1])
		out["gives"].merge(h["makes"])
		out["wants"].merge(h["wants"])
	return out

# "Hessa Brightanvil" is Hessa in a line this short; "Master Ilyo Stillwater" stays Master Ilyo.
const NAME_MAX = 12
const TITLES = ["Ser", "Sir", "Saint", "Master", "Mistress", "Lady", "Lord", "Old", "Mother", "Father", "Sister", "Brother", "Captain", "Ensign", "Doctor", "Dr.", "Madame", "Madam", "Queen", "King", "Prince", "Princess", "The", "Grand", "High", "Professor", "Marshal", "Sergeant", "Colonel", "Major", "General", "Sheriff", "Judge", "Baron", "Baroness", "Count", "Countess", "Specimen", "Little", "Big", "Auntie", "Granny", "Uncle", "Mr.", "Mrs.", "Miss", "Broodmother", "Curator", "Domina", "Empress", "Kilnmother", "Ringmaster", "Skald", "Smelter", "Treasurer", "Vizier", "Warden", "Warlord"]
static func short_name(champion: Dictionary) -> String:
	var name = str(champion.get("name", "")).get_slice(",", 0)
	if name.length() <= NAME_MAX or name.contains(" and "):   # (pairs such as Pip and Cinder keep both)
		return name
	var parts = name.split(" ", false)
	return " ".join(parts.slice(0, 2 if TITLES.has(parts[0]) else 1))

# ---------- the reasons ----------

# The line for one offered choice; {} when there is nothing to judge (an Ultimate's upgrade, an unknown id).
# opts: "copies" (cards that would join), "bonds" (Deck Bonds are on), "arrives" (the card id as it would join),
# "card_only" (an upgrade with versions to choose from: only what its card says, not one version).
static func of(run, kind, option, opts := {}) -> Dictionary:
	if run == null:
		return {}
	var db = run.db
	match str(kind):
		"card", "loot":
			return _judge_card(run, str(option), opts, str(kind) == "loot") if db.cards.has(db.base_of(str(option))) else {}
		"power", "relic":
			var src = db.ability_source(option)
			return _judge_power(run, str(kind), str(option), src) if src != null else {}
		"item", "upgrade":
			return _judge_item(run, option, opts) if typeof(option) == TYPE_DICTIONARY and db.items.has(str(option.get("item", ""))) else {}
		"champion":
			return _judge_champion(run, str(option), opts) if db.champions.has(option) else {}
	return {}

# `loot`: a treasure goes to your vault, not into this deck, so the champion and its starting deck decide.
static func _judge_card(run, id, opts, loot := false) -> Dictionary:
	var db = run.db
	var ctx = context(run, loot)
	var arrives = str(opts.get("arrives", id))
	var c = _card(db, arrives)
	var base = db.base_of(id)
	var h = scan(db, arrives, c)
	var r = []
	var made_for = str(c.get("support_of", ""))
	for ch in ctx["champions"]:
		if ch["forms"].has(base):
			r.append([99, "Another copy of %s" % ch["name"]])
		elif made_for == ch["id"] or db.champions[ch["id"]].get("reward_cards", []).has(base) or ch["forms"].has(str(c.get("champion_spell_of", ""))):
			r.append([74 if ch["lead"] else 62, "Made for %s" % ch["name"]])
	_matches(db, ctx, h, r, base)
	if opts.get("bonds", false) and not loot:
		_bond_reasons(DeckBonds.feeds(db, ctx["deck"], arrives, int(opts.get("copies", 1))), r)
	var main = Synergies.of_card(db, id).filter(func(s): return ctx["buckets"].has(s))
	_bucket_reason(db, ctx, main, "Fits your plan: %s", r, 42)
	if ctx["n"] >= 12 and not loot:
		var cost = int(c.get("cost", 0))
		if str(c.get("type", "")) == "unit" and ctx["units"] < ctx["n"] * 0.45:
			r.append([44, "A unit, and you have only %d" % ctx["units"]])
		if cost <= CHEAP and ctx["cheap"] < ctx["n"] * 0.2:
			r.append([43, "Cheap, and your deck starts slowly"])
		if cost >= BIG and ctx["big"] >= ctx["n"] * 0.3:
			r.append([-41, "Costs %d, and you have %d big cards already" % [cost, ctx["big"]]])
	return _answer(r, ["fair", "Works with any champion"] if loot else _off_plan(h))

# A card nothing in the deck builds on: what it is still good for, or that plain fact.
static func _off_plan(h) -> Array:
	for pair in [["e:kill", "Not your plan, but it removes enemies"], ["e:draw", "Not your plan, but it draws cards"], ["e:heal", "Not your plan, but it heals"]]:
		if h["makes"].has(pair[0]):
			return ["fair", pair[1]]
	return ["poor", "Nothing in your deck builds on it"]

static func _judge_power(run, kind, id, src) -> Dictionary:
	var db = run.db
	var relic = kind == "relic"
	var ctx = context(run, relic)   # a relic is for later adventures: the champion and its starting deck decide
	var h = scan(db, id, src)
	var r = []
	var own = src.get("champions", []) + [src.get("champion", "")]
	for ch in ctx["champions"]:
		if own.has(ch["id"]):
			r.append([74, "Made for %s" % ch["name"]])
	_matches(db, ctx, h, r, "")
	var lead = ctx["champions"][0]["name"] if not ctx["champions"].is_empty() else "you"
	var two = PairRun.on(run.state)
	if not relic and run.plan_powers().has(id):
		r.append([61, "Suits the way %s plays" % lead if not two else "Suits the way you two play"])
	_bucket_reason(db, ctx, _styles(db, src).filter(func(s): return ctx["buckets"].has(s)), "Fits %s's plan: %%s" % lead if relic and not two else "Fits your plan: %s", r, 42)
	if relic:
		for other in own:
			if str(other) != "" and db.champions.has(other) and not ctx["champions"].any(func(c): return c["id"] == other):
				r.append([-80, "Only for %s" % short_name(db.champions[other])])
	if src.has("run") or src.has("after_win") or src.has("on_gain") or src.has("start_bonus"):
		r.append([45, "Pays off between battles"])
	return _answer(r, ["fair", "Works with any champion" if relic else "Works with any deck"])

# The synergy buckets of a power, relic or item: the ones it names, or the ones whose rules its own rules meet.
static func _styles(db, entry: Dictionary) -> Array:
	if not entry.get("synergies", []).is_empty():
		return entry["synergies"]
	var f = Synergies.features(entry)
	return db.synergies.keys().filter(func(sid): return db.synergies[sid].get("rules", []).any(func(rule): return Synergies.rule_matches(rule, entry, f)))

static func _judge_item(run, option, opts) -> Dictionary:
	var db = run.db
	var ctx = context(run)
	var it = db.items[str(option["item"])]
	var on = db.base_of(str(option.get("card", "")))
	var card_only = opts.get("card_only", false)
	var h = scan(db, str(option["item"]), it)
	var r = []
	for ch in ctx["champions"]:
		if ch["forms"].has(on):
			r.append([56, "Goes on %s, your champion" % ch["name"] if ch["lead"] else "Goes on %s" % ch["name"]])
		if not card_only and (it.get("champions", []).has(ch["id"]) or str(it.get("champion", "")) == ch["id"]):
			r.append([73, "Made for %s" % ch["name"]])
	if not card_only:
		_matches(db, ctx, h, r, on)
		_bucket_reason(db, ctx, _styles(db, it).filter(func(s): return ctx["buckets"].has(s)), "Fits your plan: %s", r, 49)
	var wearing = ctx["deck"].filter(func(id): return db.base_of(id) == on).size() if run.items_on_all_copies() else 1
	if opts.get("bonds", false) and not card_only:
		_bond_reasons(_bond_change(db, ctx["deck"], on, str(option["item"]), run.items_on_all_copies()), r)
	if wearing >= 3:
		r.append([50, "All %d copies get it" % wearing])
	elif wearing == 2:
		r.append([44, "Both copies get it"])
	elif wearing == 1:
		r.append([40, "Goes on a single card"])
	return _answer(r, ["fair", "Makes one card stronger"])

static func _judge_champion(run, cid, _opts) -> Dictionary:
	var db = run.db
	var ctx = context(run)
	var them = _champion(db, cid, [], false)
	var h = {"is": them["gives"].duplicate(), "makes": {}, "wants": them["wants"], "level": {}}
	for id in db.champions[cid].get("support_cards", []):
		if db.cards.has(id):
			var s = scan(db, id, db.cards[id])
			h["makes"].merge(s["is"])
			h["makes"].merge(s["makes"])
	var r = []
	_matches(db, ctx, h, r, "", 16)
	r = r.filter(func(x): return x[0] > 0)   # (they bring the cards they need)
	var shared = run.support_fit(cid)
	_bucket_reason(db, ctx, shared, "Shares your plan: %s", r, 61)
	var theirs = Synergies.of_champion(db, cid)
	return _answer(r, ["fair", "Plays another way: %s" % Synergies.name_of(db, theirs[0]) if not theirs.is_empty() else "Plays another way"])

# Every key that one side gives and the other wants. `skip`: the card's own id (its copies are no reason for itself).
# `spell_less`: how much less spells count (every support champion brings some, so they say little about one).
static func _matches(db, ctx, h, r, skip, spell_less := 0):
	var gives = h["is"].duplicate()
	gives.merge(h["makes"])
	for ch in ctx["champions"]:
		var off = 0 if ch["lead"] else 14
		for c in ch["level"]:
			var ev = _event_of_counter(c)
			if gives.has("c:" + c) or (ev != "" and gives.has("e:" + ev)):
				r.append([(72 if ev != "" and EVENTS[ev].get("loose", false) else 97) - off, "Helps %s level up" % ch["name"]])
				break
		for k in gives:
			if ch["wants"].has(k) and _named(db, k):
				r.append([(54 if _loose(k) else 82) - off - (spell_less if k == "e:spell" else 0), "%s rewards %s" % [ch["name"], words(db, k)]])
		for k in h["wants"]:
			if ch["gives"].has(k) and not _loose(k) and _named(db, k):
				r.append([78 - off, "Builds on %s's %s" % [ch["name"], words(db, k)]])
	for src in ctx["sources"]:
		for k in gives:
			if src["wants"].has(k) and _named(db, k):
				r.append([(52 if _loose(k) else 68) - (spell_less if k == "e:spell" else 0), "%s rewards %s" % [src["name"], words(db, k)]])
	for k in gives:
		if not ctx["cards"].has(k) or _loose(k) or not _named(db, k):
			continue
		var best = ""
		for id in ctx["cards"][k]:
			if id != skip and (best == "" or ctx["cards"][k][id] > ctx["cards"][k][best]):
				best = id
		if best != "":
			r.append([60 + min(4, int(ctx["cards"][k][best])) - (spell_less if k == "e:spell" else 0), "%s rewards %s" % [str(db.cards[best].get("name", "")), words(db, k)]])
	for k in h["wants"]:
		if _loose(k) or not _named(db, k):
			continue
		var n = int(ctx["supply"].get(k, 0))
		if n >= ENOUGH:
			r.append([70 + min(n, 9), "Rewards your %d %s" % [n, words(db, k, true)]])
		elif h["makes"].has(k) or (k.begins_with("k:") and h["is"].has(k)):
			r.append([30, "Brings its own %s" % words(db, k)])   # it makes what it looks for
		elif n > 0:
			r.append([46, "Rewards %s, you have %d so far" % [words(db, k), n]])
		elif ctx["kit"]:
			r.append([-60, "Needs %s, not in %s's deck" % [words(db, k), ctx["champions"][0]["name"] if not ctx["champions"].is_empty() else "this champion"]])
		else:
			r.append([-60, "Needs %s, you have none" % words(db, k)])

static func _event_of_counter(c) -> String:
	for ev in EVENTS:
		if EVENTS[ev].get("counters", []).has(c):
			return ev
	return ""

static func _loose(k: String) -> bool:
	return k.begins_with("e:") and EVENTS[k.substr(2)].get("loose", false)

# Whether a key has a name a player knows (counters and unknown ids have none).
static func _named(db, k: String) -> bool:
	match k.left(2):
		"s:":
			return db.subtypes.has(k.substr(2))
		"k:":
			return db.keywords.has(k.substr(2))
		"e:":
			return true
	return false

# A key in words: "Drakes", "Elusive", "spells"; `cards`: as deck cards that are counted ("Elusive cards").
static func words(db, k: String, cards := false) -> String:
	var id = k.substr(2)
	match k.left(2):
		"s:":
			var st = db.subtypes.get(id, {})
			return str(st.get("plural", str(st.get("name", id.capitalize())) + "s"))
		"k:":
			return str(db.keywords.get(id, {}).get("name", id)) + (" cards" if cards else "")
		"e:":
			return EVENTS[id]["cards" if cards else "words"]
	return id

static func _bucket_reason(db, ctx, fitting: Array, form: String, r, weight: int):
	if fitting.is_empty():
		return
	var best = fitting[0]
	for s in fitting:
		if ctx["mains"].has(s):
			best = s
			break
	r.append([weight if ctx["mains"].has(best) else weight - 3, form % Synergies.name_of(db, best)])

static func _bond_reasons(fed: Array, r):
	for f in fed:
		if f["tier_text"] != "":
			r.append([90, "Turns on %s" % f["tier_text"]])
		elif int(f["next"]) > 0 and int(f["next"]) - int(f["after"]) <= 2 and int(f["after"]) >= 3:
			r.append([58, "Brings %s to %d of %d" % [f["name"], f["after"], f["next"]]])

# What an item does to the deck's bonds, in DeckBonds.feeds' shape.
static func _bond_change(db, deck: Array, on, item_id, all_copies: bool) -> Array:
	var after = []
	var worn = false
	for id in deck:
		var with = db.with_item(id, item_id) if db.base_of(id) == on and (all_copies or not worn) else ""
		worn = worn or with != ""
		after.append(with if with != "" else id)
	if not worn:
		return []
	var before = {}
	for e in DeckBonds.progress(db, deck):
		before[e["id"]] = e
	var out = []
	for e in DeckBonds.progress(db, after):
		var was = before.get(e["id"], {})
		if int(e["have"]) > int(was.get("have", 0)):
			out.append({"name": e["name"], "have": int(was.get("have", 0)), "after": e["have"], "next": e["next"],
				"tier_text": "%s %s" % [e["name"], DeckBonds.tier_name(e["tier"])] if e["tier"] > int(was.get("tier", 0)) else ""})
	return out

# The best reason speaks; what speaks against it does when nothing good was found. Weights below 0 are objections.
static func _answer(r: Array, fallback: Array) -> Dictionary:
	var pros = r.filter(func(x): return x[0] > 0)
	var cons = r.filter(func(x): return x[0] < 0)
	var by_weight = func(a, b): return absi(a[0]) > absi(b[0]) or (absi(a[0]) == absi(b[0]) and a[1] < b[1])
	pros.sort_custom(by_weight)
	cons.sort_custom(by_weight)
	var more = []
	for x in pros + cons:
		if not more.has(x[1]):
			more.append(x[1])
	var top = pros[0][0] if not pros.is_empty() else 0
	if not cons.is_empty() and top < GOOD_FROM and absi(cons[0][0]) > top:
		return {"tone": "poor", "text": cons[0][1], "more": more}
	if top == 0:
		return {"tone": fallback[0], "text": fallback[1], "more": [fallback[1]]}
	return {"tone": "good" if top >= GOOD_FROM else "fair", "text": pros[0][1], "more": more}
