extends RefCounted
# Foes: archetype enemies (content kind "foes", content/base/foes/*.json) that normal and elite battle stops roll
# from, so the same adventure meets different enemies from run to run (Thomas, 2026-12-06: "more encounters with
# different deck styles and archetypes").
#
# A foe: {id, name, archetype, description, tiers [lo, hi], stops ["encounter", "elite"], cards [...] or deck,
#   personality, ai_weights, powers [...], regions [...], weight, gems, board, hand, spell_mana, style, night}.
# "night": true foes are never rolled here: they take over stops of the road's nights (src/adventure/day_night.gd).
# "style" is an optional player-facing line that replaces the archetype's (pack foes use it for their set's flavour).
# "tiers" is the range of adventure difficulty it fits; a Nightmare adventure counts as its difficulty + 3
# (as in map_generator.gd), so tier 10-13 foes meet only Nightmares.
#
# At run start (and on each new endless floor) AdventureRun.cast_foes() rolls each normal and elite stop once from
# the run seed: the stop's own enemy counts as AUTHORED_WEIGHT picks among the fitting foes, and foes of the
# adventure's region count REGION_WEIGHT times. The winner is written into the run's own map (state map_nodes or
# the generated map), so a saved run keeps its foes whatever later content does. The stop keeps its Nexus, enemy
# effect, boss loot and authored powers; the foe brings its deck, AI, starting state and its own powers.
# A stop is never rolled when its enemy says "fixed": true, when it names a foe ("foe": id, always that foe), when it
# is a secret stop, or when the adventure says "foes": false (the guided tutorial does). "foes": "region" keeps a
# pack road to its own region's (or pack's) foes (pool()).
const Rng = preload("res://src/engine/rng.gd")

const STOP_TYPES = ["encounter", "elite"]
# A Nightmare's opening battles (the battle stops you can reach before any other battle: Nightmare Ashen Road's
# forced first fight) are fought with the bare starting deck, so they never roll a slow foe of these personalities:
# a control or defensive foe there (Hollow Archive's mill, Glacier Court's Frostbite and Stun every round) walled slow
# decks until they ran out of cards (10 Dec 2026, docs/balance/nightmare_opening_2026-12-10.md). Later stops roll them.
const SLOW_PERSONALITIES = ["control", "defensive"]
const AUTHORED_WEIGHT = 2
const REGION_WEIGHT = 3
const NIGHTMARE_TIER_BONUS = 3
# The enemy fields a foe brings (everything else comes from the stop).
const FOE_FIELDS = ["personality", "ai_weights", "ai_level", "gems", "spell_mana", "hand", "board"]

# Archetype names shown to players (map stop details, codex). New archetypes need an entry.
const ARCHETYPES = {
	"horde": "Horde: floods the board with small units and lifts them all",
	"frost": "Frost: Frostbites and Stuns your units, then picks them off",
	"pyre": "Pyre: burns units and your Nexus with damage spells",
	"giants": "Giants: big Overwhelm units that trample over blockers",
	"raiders": "Raiders: fast Quick Attack units that hit your Nexus early",
	"arcane": "Arcane: spells, spell mana and tricks every round",
	"grave": "Grave: units that come back, Last Breath and Ephemeral spirits",
	"blood": "Blood: Lifesteal and drain, hurts itself to grow stronger",
	"bastion": "Bastion: Tough, Barrier and healing walls that outlast you",
	"clockwork": "Clockwork: landmarks and countdowns that go off later",
	"forge": "Forge: equipment and Forged weapons on its units",
	"wild": "Wild: beasts that grow every round and regenerate",
	"legion": "Legion: Challengers and rallies that pull your units apart",
	"hex": "Hex: discard, mill and Silence that drain your options",
	"hunters": "Hunters: Fearsome killers that grow on every kill",
}

var db

func _init(card_db):
	db = card_db

# Difficulty used to pick foes: Nightmares count NIGHTMARE_TIER_BONUS higher.
static func tier_of(adv) -> int:
	return int(adv.get("difficulty", 1)) + (NIGHTMARE_TIER_BONUS if adv.get("nightmare", false) else 0)

func fits(foe, tier, stop_type) -> bool:
	var t = foe.get("tiers", [1, 99])
	return typeof(t) == TYPE_ARRAY and t.size() == 2 and int(t[0]) <= tier and tier <= int(t[1]) \
		and foe.get("stops", STOP_TYPES).has(stop_type)

# Foe ids that fit this adventure and stop type, sorted (the order the roll walks).
# An adventure with "foes": "region" (a pack's own road) meets only foes of its region, or when none fit, foes of its
# own pack (the id prefix); with neither, its stops keep their authored enemies.
func pool(adv, stop_type) -> Array:
	var tier = tier_of(adv)
	var out = []
	for id in db.foes:
		if fits(db.foes[id], tier, stop_type) and not db.foes[id].get("night", false):   # those come out at night (day_night.gd)
			out.append(id)
	if str(adv.get("foes", "")) == "region":
		var region = str(adv.get("region", ""))
		var mine = out.filter(func(id): return region != "" and db.foes[id].get("regions", []).has(region))
		if mine.is_empty():
			var pack = str(adv.get("id", "")).get_slice(":", 0) + ":"
			mine = out.filter(func(id): return id.begins_with(pack))
		out = mine
	out.sort()
	return out

func weight_of(foe_id, adv) -> int:
	var foe = db.foes[foe_id]
	var w = max(0, int(foe.get("weight", 1)))
	var region = str(adv.get("region", ""))
	if region != "" and foe.get("regions", []).has(region):
		w *= REGION_WEIGHT
	return w

func rollable(adv, n) -> bool:
	if not adv.get("foes", true) or n.has("secret") or not STOP_TYPES.has(n.get("type", "")):
		return false
	var e = n.get("enemy", null)
	return typeof(e) == TYPE_DICTIONARY and not e.get("fixed", false) and not e.has("foe_rolled")

# The foe a stop meets ("" = its own authored enemy). `seed_text` makes the roll differ per run and floor.
func roll(adv, n, seed_text, opening = false) -> String:
	var named = str(n.get("enemy", {}).get("foe", ""))
	if named != "":
		return named if db.foes.has(named) else ""
	var ids = pool(adv, n["type"])
	if opening:
		ids = ids.filter(func(id): return not SLOW_PERSONALITIES.has(str(db.foes[id].get("personality", "midrange"))))
	if ids.is_empty():
		return ""
	var total = AUTHORED_WEIGHT
	for id in ids:
		total += weight_of(id, adv)
	var r = Rng.new(hash("%s|%s" % [seed_text, str(n.get("id", ""))]) & 0x7fffffff | 1)
	r.next_int(7)
	var pick = r.next_int(max(1, total)) - AUTHORED_WEIGHT
	if pick < 0:
		return ""
	for id in ids:
		pick -= weight_of(id, adv)
		if pick < 0:
			return id
	return ""

# Ids of the battle stops reachable from the adventure's start without passing another battle stop.
static func opening_stops(adv, nodes) -> Array:
	var by_id = {}
	for n in nodes:
		by_id[str(n.get("id", ""))] = n
	var seen = {}
	var out = []
	var todo = adv.get("start", {}).get("nodes", []).duplicate()
	while not todo.is_empty():
		var id = str(todo.pop_front())
		if seen.has(id) or not by_id.has(id):
			continue
		seen[id] = true
		var n = by_id[id]
		if typeof(n.get("enemy", null)) == TYPE_DICTIONARY:
			out.append(id)
			continue
		todo.append_array(n.get("next", []))
	return out

# The stop's enemy block with the foe in it: the foe's deck, AI and starting state, the stop's Nexus, effect,
# loot, items and powers (the foe's powers first).
func enemy_with(authored, foe_id) -> Dictionary:
	var foe = db.foes[foe_id]
	var e = {}
	for k in ["nexus", "effect", "loot", "items"]:
		if authored.has(k):
			e[k] = authored[k].duplicate(true) if typeof(authored[k]) in [TYPE_ARRAY, TYPE_DICTIONARY] else authored[k]
	if foe.has("cards"):
		e["cards"] = foe["cards"].duplicate()
	else:
		e["deck"] = foe.get("deck", "")
	for k in FOE_FIELDS:
		if foe.has(k):
			e[k] = foe[k].duplicate(true) if typeof(foe[k]) in [TYPE_ARRAY, TYPE_DICTIONARY] else foe[k]
	if not e.has("personality"):
		e["personality"] = authored.get("personality", "midrange")
	var powers = foe.get("powers", []).duplicate()
	for pw in authored.get("powers", []):
		if not powers.has(pw):
			powers.append(pw)
	e["powers"] = powers
	e["foe"] = foe_id
	e["foe_rolled"] = true
	# A foe from a content pack keeps the stop's own enemy beside it, so a run still plays if the pack is
	# switched off later (playable()).
	if not foe_id.begins_with("base:"):
		var keep = authored.duplicate(true)
		keep.erase("fallback")
		e["fallback"] = keep
	return e

# The enemy block a battle uses: a rolled foe whose pack is no longer loaded falls back to the stop's own enemy.
func playable(enemy) -> Dictionary:
	if typeof(enemy) != TYPE_DICTIONARY:
		return {}
	if enemy.get("foe_rolled", false) and not db.foes.has(str(enemy.get("foe", ""))) and enemy.has("fallback"):
		return enemy["fallback"]
	return enemy

# Rolls every rollable stop of `nodes` (changed in place). Returns how many stops met a foe.
func cast(adv, nodes, seed_text) -> int:
	var n_cast = 0
	var first = opening_stops(adv, nodes) if adv.get("nightmare", false) else []
	for n in nodes:
		if not rollable(adv, n):
			continue
		var id = roll(adv, n, seed_text, first.has(n.get("id", "")))
		if id == "":
			continue
		n["enemy"] = enemy_with(n["enemy"], id)
		var foe = db.foes[id]
		n["name"] = str(foe.get("name", n.get("name", "")))
		if foe.has("description"):
			n["description"] = str(foe["description"])
		n_cast += 1
	return n_cast

# Player-facing archetype line of a stop's enemy ("" when it has no foe).
func archetype_text(enemy) -> String:
	var id = str(enemy.get("foe", "")) if typeof(enemy) == TYPE_DICTIONARY else ""
	if id == "" or not db.foes.has(id):
		return ""
	if db.foes[id].has("style"):   # a pack foe's own line (its set's flavour on top of the archetype)
		return str(db.foes[id]["style"])
	return str(ARCHETYPES.get(str(db.foes[id].get("archetype", "")), ""))
