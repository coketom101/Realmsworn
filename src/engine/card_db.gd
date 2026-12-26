extends RefCounted
const ArtFolder = preload("res://src/content/art_folder.gd")
const RelicRanks = preload("res://src/progression/relic_ranks.gd")
const RelicForge = preload("res://src/progression/relic_forge.gd")
const Prestige = preload("res://src/progression/prestige.gd")
const CardRewrite = preload("res://src/engine/card_rewrite.gd")
const DeckBonds = preload("res://src/content/deck_bonds.gd")
const Recruits = preload("res://src/adventure/recruits.gd")
const TreasureLevels = preload("res://src/progression/treasure_levels.gd")
const Fusion = preload("res://src/engine/fusion.gd")   # two cards made one at the camp: item ids "fused:<card>"
var cards = {}
var decks = {}
var powers = {}
var encounters = {}
var keywords = {}
var adventures = {}
var relics = {}
var champions = {}
var progression = {}
var constellations = {}
var economy = {}
var items = {}
var quests = {}
var legend = {}
var modes = {}
var music = {}         # music tracks (src/content/music_library.gd plays them)
var power_levels = {}   # Power Fantasy levels (src/engine/power_fantasy.gd)
var power_dials = {}   # power dials and their presets (src/engine/power_dials.gd)
var stops = {}   # stop tiers, traders and library events (src/adventure/wayfarers.gd)
var journeys = {}   # champion journey templates (src/progression/journeys.gd)
var marks = {}   # Champion Marks (src/progression/marks.gd)
var relic_sets = {}   # relic sets and their bonus powers (src/content/relic_sets.gd)
var deck_bonds = {}   # Deck Bonds: tiers for decks built around a keyword or subtype (src/content/deck_bonds.gd)
var curses = {}   # optional run curses (src/adventure/run_extras.gd)
var duos = {}   # champion duo bonuses (src/adventure/run_extras.gd)
var synergies = {}   # synergy buckets that favour fitting card and champion offers (src/content/synergies.gd)
var subtypes = {}   # unit subtypes (content/base/subtypes.json): plain lowercase ids shared by every pack (cards' "subtypes")
var foes = {}   # archetype enemies that battle stops roll from, per run (src/adventure/foes.gd)
var prestige_rules = {}   # champion prestige rules of the active economy ({} = Prestige.DEFAULT_RULES); progression sets it
var treasure_rules = {}     # treasure level rules of the active economy ({} = TreasureLevels.DEFAULT_RULES); Progression sets it
var relic_rank_rules = {}   # relic upgrade rules of the active economy ({} = RelicRanks.DEFAULT_RULES); main sets it
var errors = []
# A name for exactly this content (main.reload_content: the content cache's hash plus a signature of every player
# pack loaded after it), so work derived from all of it can be saved and reused (the Codex index). "" = unknown.
var content_key = ""
var art_files = {}   # card id -> image file of a pack card (art.image resolved against its pack folder)
var music_files = {} # music id -> .ogg file of a pack track (file resolved against its pack folder)

# Each kind loads from <kind>.json, then from every <kind>/*.json fragment in name order
# (same file format). Fragments let parallel branches add content without editing the same file.
static func content_files(dir_path, kind) -> Array:
	var out = []
	var main_file = "%s/%s.json" % [dir_path, kind]
	if FileAccess.file_exists(main_file):
		out.append(main_file)
	var sub = "%s/%s" % [dir_path, kind]
	if DirAccess.dir_exists_absolute(sub):
		var names = Array(DirAccess.get_files_at(sub))
		names.sort()
		for n in names:
			if n.ends_with(".json"):
				out.append("%s/%s" % [sub, n])
	return out

func invalidate_champion_index():
	_roots = {}
	_kinds = {}
	_kind_spells = {}
	_champion_spells = {}
	_sorted_champions = []
	_star_ids = {}
	_star_items = {}

const PACK_KINDS = ["cards", "decks", "powers", "encounters", "keywords", "adventures", "relics", "champions", "progression", "constellations", "economy", "items", "quests", "legend", "modes", "music", "power_levels", "power_dials", "stops", "journeys", "marks", "relic_sets", "curses", "duos", "synergies", "subtypes", "foes", "deck_bonds"]
func load_pack(dir_path):
	invalidate_champion_index()
	for kind in PACK_KINDS:
		for path in content_files(dir_path, kind):
			_load_file(path, kind)
	return errors.is_empty()

func _load_file(path, kind):
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(data) != TYPE_DICTIONARY or not data.has(kind):
		errors.append("Invalid content file: " + path)
		return
	var table = get(kind)
	for entry in data[kind]:
		var e = _ints(entry)
		if table.has(e["id"]):
			if kind == "subtypes":
				continue   # subtype ids are shared: a pack may list one base already has
			errors.append("Duplicate id: " + e["id"])
			continue
		table[e["id"]] = e

# Godot parses every JSON number as float.
func _ints(v) -> Variant:
	if typeof(v) == TYPE_FLOAT and v == floor(v):
		return int(v)
	if typeof(v) == TYPE_DICTIONARY:
		var d = {}
		for k in v:
			d[k] = _ints(v[k])
		return d
	if typeof(v) == TYPE_ARRAY:
		var a = []
		for x in v:
			a.append(_ints(x))
		return a
	return v

func deck_list(deck_id):
	var out = []
	var counts = decks[deck_id]["cards"]
	for card_id in counts:
		for i in range(counts[card_id]):
			out.append(card_id)
	return out

# Where a power-like ability comes from, for the power dials (src/engine/power_dials.gd): "star" (star powers and
# bonus stars of any constellation), "relic" (relics, their levels and set bonuses) or "power" (adventure powers,
# Marks, pets and the rest). Built once per content load.
func power_kind(id) -> String:
	if _star_ids.is_empty() and not constellations.is_empty():
		_build_star_ids()
	var plain = str(id).get_slice(Prestige.SEP, 0).get_slice(RelicRanks.SEP, 0)
	if _star_ids.has(plain):
		return "star"
	if relics.has(plain) or powers.get(plain, {}).get("set_bonus", false):
		return "relic"
	return "power"

# "star" for items that constellations put on cards (signature 5-star items, Blessing items...), else "item".
func item_kind(item_id) -> String:
	if _star_ids.is_empty() and not constellations.is_empty():
		_build_star_ids()
	return "star" if _star_items.has(str(item_id).get_slice(Prestige.SEP, 0)) else "item"

var _star_ids = {}
var _star_items = {}
func _build_star_ids():
	_star_ids = {"": true}   # never empty once built
	_star_items = {}
	for cid in constellations:
		for node in constellations[cid].get("nodes", []):
			var eff = node.get("effect", {})
			if typeof(eff) != TYPE_DICTIONARY:
				continue
			for pw in eff.get("powers", []):
				_star_ids[str(pw)] = true
			for it in eff.get("items", []):
				if typeof(it) == TYPE_DICTIONARY:
					_star_items[str(it.get("item", ""))] = true
				else:
					_star_items[str(it)] = true

# The card half of a relic (item field "half_of", tools/relic_halves.py): an item that rides on every copy of its
# champion's card for the run. "" when the relic has none. Built once per item table size.
var _halves = {}
var _halves_for = -1
func relic_half(relic_id) -> String:
	if _halves_for != items.size():
		_halves = {}
		for iid in items:
			if items[iid].has("half_of"):
				_halves[str(items[iid]["half_of"])] = iid
		_halves_for = items.size()
	return str(_halves.get(str(relic_id).get_slice("+", 0), ""))

# Powers and relics share one ability format; combat looks both up through here.
func ability_source(id) -> Variant:
	if powers.has(id):
		return powers[id]
	if relics.has(id):
		return relics[id]
	# Relics a player designed ("forge:<moment>.<rune>.<binding>", src/progression/relic_forge.gd), before their levels.
	if RelicForge.is_forged(id) and RelicForge.materialize(self, RelicRanks.base_of(id)) and relics.has(id):
		return relics[id]
	# Upgraded relics ("<relic id>+<rank>", src/progression/relic_ranks.gd) are built on first use.
	if str(id).contains(RelicRanks.SEP) and RelicRanks.materialize(self, id):
		return relics[id]
	# Prestige tier versions of star powers, bonus powers and Marks ("<power id>^<tier>", src/progression/prestige.gd).
	if str(id).contains(Prestige.SEP) and Prestige.materialize(self, id) and powers.has(id):
		return powers[id]
	# Deck Bond tiers ("<bond id>=<tier>[=<subtype>]", src/content/deck_bonds.gd) are built on first use.
	if str(id).contains(DeckBonds.SEP) and DeckBonds.materialize(self, id):
		return powers[id]
	return null

# Loads a player-made or imported pack. Its content is untrusted: each entry is validated against
# the already-loaded content plus the pack itself, and only valid entries are added. Returns errors.
# Order matters: an entry is checked only after the kinds it can refer to.
const USER_KINDS = ["music", "keywords", "synergies", "subtypes", "cards", "items", "powers", "relics", "decks", "foes", "encounters", "champions", "constellations", "adventures", "economy", "quests", "stops", "relic_sets", "journeys", "curses", "duos", "marks"]

# `prefix`: when set, every id in the pack must start with it (a pack only adds content in its own namespace).
func load_user_pack(dir_path, prefix = "") -> Array:
	invalidate_champion_index()
	var problems = []
	var incoming = {}
	for kind in USER_KINDS:
		incoming[kind] = {}
		# <kind>.json, then fragment files <kind>/*.json in name order (as for the base game)
		for path in content_files(dir_path, kind):
			var data = JSON.parse_string(FileAccess.get_file_as_string(path))
			if typeof(data) != TYPE_DICTIONARY or typeof(data.get(kind)) != TYPE_ARRAY:
				problems.append("Invalid file: " + path)
				continue
			for e in data[kind]:
				if typeof(e) != TYPE_DICTIONARY or typeof(e.get("id")) != TYPE_STRING:
					continue
				if kind == "subtypes":
					# shared plain ids (no pack prefix); one already known is simply kept
					if not get(kind).has(e["id"]) and not incoming[kind].has(e["id"]):
						incoming[kind][e["id"]] = _ints(e)
					continue
				if prefix != "" and not e["id"].begins_with(prefix):
					problems.append("%s: ids in this pack must start with %s" % [e["id"], prefix])
					continue
				if get(kind).has(e["id"]) or incoming[kind].has(e["id"]):
					problems.append("%s: id already used by loaded content" % e["id"])
					continue
				incoming[kind][e["id"]] = _ints(e)
	var checker = load("res://src/content/validator.gd").new(self)
	for kind in USER_KINDS:
		for id in incoming[kind].keys():
			var errs = checker.validate(kind, incoming[kind][id], incoming)
			if errs.is_empty() and kind == "music" and not FileAccess.file_exists("%s/%s" % [dir_path, incoming[kind][id]["file"]]):
				errs = ["music %s: file %s not found in the pack" % [id, incoming[kind][id]["file"]]]
			if errs.is_empty():
				get(kind)[id] = incoming[kind][id]
				var look = incoming[kind][id].get("art", {})
				if kind == "cards" and typeof(look) == TYPE_DICTIONARY and look.has("image"):
					art_files[id] = "%s/%s" % [dir_path, look["image"]]
				if kind in ArtFolder.PACK_PICTURE_KINDS and typeof(incoming[kind][id].get("image")) == TYPE_STRING:
					ArtFolder.add_pack_picture(kind, id, "%s/%s" % [dir_path, incoming[kind][id]["image"]])
				elif kind in ArtFolder.PACK_PICTURE_KINDS:
					ArtFolder.remove_pack_picture(kind, id)
				if kind == "music":
					music_files[id] = "%s/%s" % [dir_path, incoming[kind][id]["file"]]
			else:
				problems.append_array(errs)
				incoming[kind].erase(id)
	return problems

# ---------- card items ----------
# A card with items is a derived card whose id is the base id plus each item id, joined by "@"
# ("base:recruit@base:item_whetstone"). Content ids cannot contain "@", so derived ids never clash.
# Derived cards are built on demand (materialize) and never saved as content; a run's deck stores the ids.
const ITEM_SEP = "@"
const MAX_ITEMS = 3
# Items the champion's own progression builds into a card (the 5-star signature item, bonus-star items) do not take
# one of its MAX_ITEMS places (2026-12-09, Thomas: champion item stops always picked the support champion, because a
# max-star champion card was already full). A card holds at most MAX_ITEMS + MAX_FREE_ITEMS items in all.
const FREE_ITEM_ARCHETYPES = ["star_signature", "bonus_star", "gilded", "rewrite", "recruit", "fused"]   # gilded: the foil of a Gilded copy (src/adventure/gilded.gd); rewrite: the ink of a rewritten card (card_rewrite.gd); recruit: a recruited elite's power (src/adventure/recruits.gd); fused: fusion.gd
const MAX_FREE_ITEMS = 5

# A copy another thread can read while the game goes on: tables of its own (derived cards join the real ones as they are
# made, and walking a table that grows under you ends the game), the entries themselves shared, caches empty.
func snapshot():
	var out = get_script().new()
	for p in get_property_list():
		var key = str(p["name"])
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE and not key.begins_with("_"):
			var v = get(key)
			out.set(key, v.duplicate() if v is Dictionary or v is Array else v)
	return out

# Content card ids only (no derived cards with items), for pickers and lists.
# Kept while the card table keeps its size (derived cards join it as they are made, which changes the size).
func content_card_ids():
	if _content_ids_for != cards.size() or not is_same(_content_ids_table, cards):
		_content_ids = cards.keys().filter(func(id): return not str(id).contains(ITEM_SEP) and not str(id).contains(MOD_SEP) and not str(id).begins_with(KNOT_PREFIX) \
			and not str(id).contains(TreasureLevels.SEP) \
			and not str(id).begins_with("lair:"))   # a boss you play as (src/adventure/lairs.gd)
		_content_ids_for = cards.size()
		_content_ids_table = cards
	return _content_ids.duplicate()
var _content_ids = []
var _content_ids_for = -1
var _content_ids_table = null

# Champions that can take an adventure: its list, or every loaded champion when "any_champion" is true
# (so champions from packs can play the base adventures).
func adventure_champions(adv):
	if adv.get("any_champion", false):
		# sorted once per roster (screens ask for every adventure and champion): a copy, so callers may change it
		if _sorted_champions.size() != champions.size():
			_sorted_champions = champions.keys()
			_sorted_champions.sort()
		return _sorted_champions.duplicate()
	return adv.get("champions", [])
var _sorted_champions = []

# The image file for a card's art ("" when it has none), for derived cards too.
# A picture in the drop-in art folder (src/content/art_folder.gd) wins over a pack image.
func art_file(id):
	var base = base_of(id)
	if str(id).begins_with(KNOT_PREFIX):
		base = knot_parts(id)[0]
	var own = ArtFolder.find("cards", base)
	if own != "":
		return own
	return art_files.get(base, "")

# The picture of the card fused into this one ("" when it is not fused): the other half of its split picture.
func fused_art(id) -> String:
	var part = Fusion.inner(id)
	return art_file(part) if part != "" else ""

static func base_of(id):
	return strip_mods(id).get_slice(ITEM_SEP, 0).get_slice(TreasureLevels.SEP, 0)

# The card under its items and hand changes, keeping a treasure's level ("base:loot_x^5@item~c-1" -> "base:loot_x^5").
static func core_of(id):
	return strip_mods(id).get_slice(ITEM_SEP, 0)

static func items_on(id):
	var parts = strip_mods(id).split(ITEM_SEP)
	parts.remove_at(0)
	return Array(parts)

# True for an item that does not take one of a card's MAX_ITEMS places (FREE_ITEM_ARCHETYPES; prestige tier
# versions "<item id>^<tier>" follow their item).
func free_item(item_id) -> bool:
	var it = items.get(item_id, items.get(Prestige.base_of(item_id), {}))
	return FREE_ITEM_ARCHETYPES.has(str(it.get("archetype", "")))

# How many items a card wears for the cap of MAX_ITEMS + MAX_FREE_ITEMS (the card fused into it is not one of them).
static func _worn(list) -> int:
	return list.filter(func(it): return not Fusion.is_item(it)).size()

# The items on a card that take one of its MAX_ITEMS places.
func counted_items(card_id) -> Array:
	return items_on(card_id).filter(func(it): return not free_item(it))

# ---------- Knots (Tessaly) ----------
# A Knot is a derived spell made from 2-3 plain hand cards: "knot:<id>+<id>". It costs their total minus 2, plays its
# parts in order (units are summoned, spells' effects run; a part's "knotted" effects replace its own inside a Knot)
# and takes the slowest speed. At most one part may need a target; the Knot uses that part's target.
const KNOT_PREFIX = "knot:"
const KNOT_SEP = "+"
const SPEED_ORDER = ["burst", "focus", "fast", "slow"]
const KNOT_DISCOUNT = 2

static func knot_parts(id):
	var s = str(id)
	if not s.begins_with(KNOT_PREFIX):
		return []
	return Array(s.substr(KNOT_PREFIX.length()).split(KNOT_SEP))

# Can this hand card go into a Knot? Plain unit or spell content cards only (no items, hand changes, Knots, champions).
func knot_part_ok(id):
	var s = str(id)
	if s.contains(ITEM_SEP) or s.contains(MOD_SEP) or s.begins_with(KNOT_PREFIX) or not cards.has(s):
		return false
	var c = cards[s]
	return c["type"] in ["unit", "spell"] and not c.get("champion", false) and not c.get("talisman", false)

func with_knot(parts):
	if parts.size() < 2 or parts.size() > 3 or not parts.all(func(x): return knot_part_ok(x)):
		return ""
	var id = KNOT_PREFIX + KNOT_SEP.join(PackedStringArray(parts))
	return id if materialize(id) else ""

func _build_knot(id):
	var parts = knot_parts(id)
	if parts.size() < 2 or parts.size() > 3 or not parts.all(func(x): return knot_part_ok(x)):
		return false
	var cost = -KNOT_DISCOUNT
	var speed = 0
	var effects = []
	var names = []
	var texts = []
	var target = null
	var hushed = true
	for part in parts:
		var c = cards[part]
		cost += int(c["cost"])
		names.append(c["name"])
		hushed = hushed and c.get("keywords", []).has("hushed")
		if c["type"] == "unit":
			speed = max(speed, SPEED_ORDER.find("slow"))
			effects.append({"op": "summon", "card": part})
			texts.append("Summon " + c["name"])
			for e in c.get("knotted", []):
				effects.append(e)
		else:
			speed = max(speed, max(0, SPEED_ORDER.find(c.get("speed", "slow"))))
			effects.append_array(c.get("knotted", c["effects"]))
			texts.append(c["name"])
			if c.has("target") and target == null:
				target = c["target"]
			elif c.has("target"):
				return false
	var k = {"id": id, "name": "Knot: " + " + ".join(PackedStringArray(names)), "type": "spell", "cost": max(0, cost),
		"speed": SPEED_ORDER[speed], "effects": effects, "token": true, "knot_parts": parts,
		"text": "A Knot. Plays in order: " + ", then ".join(PackedStringArray(texts)) + ".",
		"art": cards[parts[0]].get("art", {}), "keywords": ["hushed"] if hushed else []}
	if target != null:
		k["target"] = target
	cards[id] = k
	return true

# ---------- hand changes ----------
# A card in hand whose cost or stats were changed during a battle is a derived card too:
# "<card id>~c-2,p1,h0" (cost, power, health changes). It exists only in hand; playing it
# turns the changes into the unit's stats and the card id goes back to plain (see Combat.summon).
const MOD_SEP = "~"

static func strip_mods(id):
	return str(id).get_slice(MOD_SEP, 0)

static func mods_of(id):
	var out = {"c": 0, "p": 0, "h": 0, "f": 0}
	var s = str(id)
	if not s.contains(MOD_SEP):
		return out
	for part in s.get_slice(MOD_SEP, 1).split(","):
		if part.length() >= 2 and out.has(part[0]) and part.substr(1).is_valid_int():
			out[part[0]] = int(part.substr(1))
	return out

# The id of `id` with extra hand changes added to the ones it already has ("" if it cannot be built).
# A Fleeting mark (",f1", Combat.create_in_hand with fleeting) stays on the card with its other hand changes.
func with_mods(id, cost = 0, power = 0, health = 0):
	var m = mods_of(id)
	m["c"] += cost
	m["p"] += power
	m["h"] += health
	return _mods_id(strip_mods(id), m)

func _mods_id(clean, m):
	var out = clean
	if m["c"] != 0 or m["p"] != 0 or m["h"] != 0 or m["f"] != 0:
		out = "%s%sc%d,p%d,h%d" % [clean, MOD_SEP, m["c"], m["p"], m["h"]] + (",f1" if m["f"] != 0 else "")
	return out if materialize(out) else ""

# Fleeting (overhaul 2026-12-06): the card leaves your hand at Round End if it was not played. `on` false drops the
# mark (a Fleeting unit that is played keeps its other hand changes but not the keyword).
func with_fleeting(id, on = true):
	var m = mods_of(id)
	m["f"] = 1 if on else 0
	return _mods_id(strip_mods(id), m)

static func is_fleeting(id):
	return int(mods_of(id)["f"]) != 0

# What an item can go on: "unit" (followers), "champion", "spell", "equipment", "landmark".
func item_slot(card_id):
	var c = cards.get(base_of(card_id), {})
	if c.get("type", "") == "unit" and c.get("champion", false):
		return "champion"
	return c.get("type", "")

# Why `item_id` cannot be added to `card_id`, or "" if it can.
func why_no_item(card_id, item_id):
	if not items.has(item_id) and Fusion.is_item(item_id):
		Fusion.materialize(self, item_id)
	elif not items.has(item_id) and str(item_id).contains(Prestige.SEP):
		Prestige.materialize(self, item_id)
	if not items.has(item_id):
		return "unknown item"
	if not cards.has(base_of(card_id)):
		return "unknown card"
	var item = items[item_id]
	if not item.get("applies_to", []).has(item_slot(card_id)):
		return "%s cannot go on a %s" % [item["name"], item_slot(card_id)]
	var only = item.get("champion", "")
	if only != "" and champions.get(only, {}).get("card", "") != base_of(card_id):
		return "%s only goes on %s" % [item["name"], champions.get(only, {}).get("name", only)]
	var why_fit = _item_fit(cards[base_of(card_id)], item)
	if why_fit != "":
		return why_fit
	var have = items_on(card_id)
	if have.has(item_id):
		return "already has " + item["name"]
	if Fusion.is_item(item_id):
		return "already fused" if Fusion.is_fused(card_id) else ""
	if _worn(have) >= MAX_ITEMS + MAX_FREE_ITEMS or (not free_item(item_id) and counted_items(card_id).size() >= MAX_ITEMS):
		return "a card holds at most %d items" % MAX_ITEMS
	return ""

# Item fit rules beyond the slot (items batch 2): `subtypes` (the card must be one of them: "fits Knights") and
# `fits` (spells: "enemy_target" = it picks an enemy or any unit, so Siege can aim it at the Nexus; "ally_target";
# "damage" = one of its effects deals damage) and a cost band, `min_cost`/`max_cost` on the card's printed cost
# (big-card items, 2026-12-10). "" when the card fits.
static func _item_fit(c, item) -> String:
	var cost = int(c.get("cost", 0))
	if item.has("min_cost") and cost < int(item["min_cost"]):
		return "%s only fits cards that cost %d or more" % [item["name"], int(item["min_cost"])]
	if item.has("max_cost") and cost > int(item["max_cost"]):
		return "%s only fits cards that cost %d or less" % [item["name"], int(item["max_cost"])]
	var subs = item.get("subtypes", [])
	if not subs.is_empty() and not subs.any(func(s): return c.get("subtypes", []).has(s)):
		return "%s only fits %s" % [item["name"], ", ".join(PackedStringArray(subs))]
	for f in item.get("fits", []):
		var specs = c.get("targets", [])
		if typeof(specs) != TYPE_ARRAY or specs.is_empty():
			specs = [c.get("target", "")]
		if f == "enemy_target" and not specs.any(func(s): return s in ["enemy_unit", "any_unit", "enemy_equipped_unit", "any_equipped_unit"]):
			return "%s needs a spell that targets an enemy" % item["name"]
		if f == "ally_target" and not specs.any(func(s): return s in ["ally_unit", "any_unit", "ally_equipped_unit", "any_equipped_unit"]):
			return "%s needs a spell that targets an ally" % item["name"]
		if f == "damage" and not _deals_damage(c.get("effects", []) + c.get("abilities", []).map(func(a): return {"effects": a.get("effects", [])})):
			return "%s needs a card that deals damage" % item["name"]
	return ""

static func _deals_damage(effects) -> bool:
	for e in effects:
		if typeof(e) != TYPE_DICTIONARY:
			continue
		if e.get("op", "") in ["damage", "drain"] or _deals_damage(e.get("effects", [])):
			return true
		for o in e.get("options", []):
			if _deals_damage(o if typeof(o) == TYPE_ARRAY else [o]):
				return true
	return false

# The derived card id for card_id with one more item ("" if not allowed). Builds the card.
func with_item(card_id, item_id):
	if why_no_item(card_id, item_id) != "":
		return ""
	var id = strip_mods(card_id) + ITEM_SEP + item_id
	if not materialize(id):
		return ""
	# Hand changes (cost, stats) stay on the card when it gets an item.
	var m = mods_of(card_id)
	return with_mods(id, m["c"], m["p"], m["h"]) if str(card_id).contains(MOD_SEP) else id

# Makes sure a (possibly derived) card id exists in `cards`. Returns false if it cannot be built.
func materialize(id):
	if cards.has(id):
		return true
	if str(id).begins_with(KNOT_PREFIX):
		return _build_knot(id)
	if str(id).contains(MOD_SEP):
		var clean = strip_mods(id)
		if not materialize(clean):
			return false
		var m = mods_of(id)
		var mc = cards[clean].duplicate(true)
		mc["id"] = id
		mc["cost"] = max(0, int(mc["cost"]) + m["c"])
		if mc["type"] == "unit":
			mc["power"] = max(0, int(mc.get("power", 0)) + m["p"])
			mc["health"] = max(1, int(mc.get("health", 1)) + m["h"])
		mc["hand_mods"] = m
		mc["base_cost"] = int(cards[clean]["cost"])
		if m["f"] != 0 and not mc.get("keywords", []).has("fleeting"):
			mc["keywords"] = mc.get("keywords", []) + ["fleeting"]
		cards[id] = mc
		return true
	# Treasure levels: "<card>^<level>" (src/progression/treasure_levels.gd), "^10c" for Echo's copy.
	if not str(id).contains(ITEM_SEP) and str(id).contains(TreasureLevels.SEP):
		var plain = TreasureLevels.strip(id)
		var lv = TreasureLevels.level_of(id)
		var rules = treasure_rules if not treasure_rules.is_empty() else TreasureLevels.DEFAULT_RULES
		if not cards.has(plain) or not cards[plain].get("loot", false) or lv < 1 or lv > int(rules.get("max_level", 10)):
			return false
		if TreasureLevels.level_id(plain, lv, TreasureLevels.is_copy(id)) != str(id):
			return false
		cards[id] = TreasureLevels.build(cards[plain], lv, rules, TreasureLevels.is_copy(id))
		return true
	var base_id = base_of(id)
	if not cards.has(base_id):
		return false
	var list = items_on(id)
	if list.is_empty() or _worn(list) > MAX_ITEMS + MAX_FREE_ITEMS:
		return false
	var core = core_of(id)
	if not materialize(core):
		return false
	var c = cards[core].duplicate(true)
	var slot = item_slot(base_id)
	for item_id in list:
		var item = items.get(item_id)
		if item == null and Fusion.is_item(item_id) and Fusion.materialize(self, item_id):
			item = items.get(item_id)
		if item == null and str(item_id).contains(Prestige.SEP) and Prestige.materialize(self, item_id):
			item = items.get(item_id)   # a prestige tier version of an item ("<item id>^<tier>")
		if item == null or not item.get("applies_to", []).has(slot):
			return false
		_apply_item(c, item)
	c["id"] = id
	c["items"] = list.duplicate()
	if c.has("fused"):   # the items the fused card brought show on the card too
		for it in items_on(c["fused"]):
			if not c["items"].has(it):
				c["items"].append(it)
	c.erase("token")
	# Items stay on a champion when it levels up: the levelled form gets the same items.
	if c.has("level_paths"):
		var suffix = ITEM_SEP + ITEM_SEP.join(PackedStringArray(list))
		var paths = c["level_paths"].duplicate(true)
		c["level_paths"] = paths
		cards[id] = c   # registered first, so a chain that loops back cannot recurse forever
		for i in range(paths.size()):
			var into = str(paths[i]["into"]) + suffix
			paths[i]["into"] = into if materialize(into) else cards[base_id]["level_paths"][i]["into"]
		return true
	if c.has("level_up"):
		var into = str(c["level_up"]["into"]) + ITEM_SEP + ITEM_SEP.join(PackedStringArray(list))
		var rule = c["level_up"].duplicate()
		rule["into"] = into
		c["level_up"] = rule
		cards[id] = c   # registered first, so a chain that loops back cannot recurse forever
		if not materialize(into):
			c["level_up"]["into"] = cards[base_id]["level_up"]["into"]
		return true
	cards[id] = c
	return true

# ---------- champion kinds (overhaul rules 2) ----------
# The first form of a champion (its card before any level-up) for any of its forms; "" for a card that is not a
# champion. Built once per content load from level_up / level_paths chains.
var _roots = {}
var _champion_spells = {}
func champion_root(id) -> String:
	var b = base_of(id)
	if _roots.is_empty():
		_build_champion_index()
	if _roots.has(b):
		return _roots[b]
	return b if cards.get(b, {}).get("champion", false) else ""

# The champion spell of a champion (any form): the card whose champion_spell_of names it (first by id), or "".
func champion_spell_for(id) -> String:
	if _roots.is_empty():
		_build_champion_index()
	return _champion_spells.get(champion_root(id), "")

func _build_champion_index():
	var forms_of = {}
	var is_form = {}
	for cid in cards:
		var c = cards[cid]
		if c.get("champion", false) and str(cid).find(ITEM_SEP) == -1 and str(cid).find(MOD_SEP) == -1:
			forms_of[cid] = level_forms(c)
			for f in forms_of[cid]:
				is_form[f] = true
	for cid in forms_of:
		if is_form.has(cid):
			continue
		_roots[cid] = cid
		var todo = forms_of[cid].duplicate()
		var guard = 0
		while not todo.is_empty() and guard < 64:
			guard += 1
			var f = todo.pop_back()
			if f == "" or _roots.has(f):
				continue
			_roots[f] = cid
			todo.append_array(forms_of.get(f, []))
	var spells = cards.keys()
	spells.sort()
	for sid in spells:
		if str(sid).find(ITEM_SEP) != -1 or str(sid).find(MOD_SEP) != -1:
			continue   # a card built on the way (a fusion carries the spell inside it): never a champion's own spell
		var of = str(cards[sid].get("champion_spell_of", ""))
		if of != "" and not _champion_spells.has(champion_root(of)):
			_champion_spells[champion_root(of)] = sid
	if _roots.is_empty():
		_roots["~"] = "~"   # built, even with no champions

# A champion's whole kind (2.6 playtest, rules 5): every card joined to it by a level-up, a shared later form or a
# champion-to-champion transform in its own text (Oren's masks, Rosalind's stances, Kaiden's giant). Two units of one
# kind can't be in play together. The id is the kind's first card id (sorted); "" for a card that is no champion.
func champion_kind(id) -> String:
	if _kinds.is_empty():
		_build_kinds()
	return str(_kinds.get(base_of(id), ""))

# The champion spell that stands in for spare copies of a kind ("" when none of its cards has one).
func kind_spell(kind) -> String:
	if _kinds.is_empty():
		_build_kinds()
	return str(_kind_spells.get(kind, ""))

var _kinds = {}
var _kind_spells = {}

func _build_kinds():
	var up = {}
	var find = func(x):
		var r = x
		var guard = 0
		while up.get(r, r) != r and guard < 256:
			r = up[r]
			guard += 1
		return r
	var join = func(a, b):
		var ra = find.call(a)
		var rb = find.call(b)
		if ra != rb:
			if str(rb) < str(ra):
				up[ra] = rb
			else:
				up[rb] = ra
	var ids = []
	for cid in cards:
		if cards[cid].get("champion", false) and str(cid).find(ITEM_SEP) == -1 and str(cid).find(MOD_SEP) == -1:
			ids.append(cid)
			up[cid] = up.get(cid, cid)
	for cid in ids:
		for f in level_forms(cards[cid]):
			if cards.has(f) and cards[f].get("champion", false):
				up[f] = up.get(f, f)
				join.call(cid, f)
		for into in _transforms_in(cards[cid].get("abilities", [])):
			if cards.has(into) and cards[into].get("champion", false):
				up[into] = up.get(into, into)
				join.call(cid, into)
	ids.sort()
	for cid in ids:
		var k = find.call(cid)
		_kinds[cid] = k
		if not _kind_spells.has(k):
			var sp = champion_spell_for(cid)
			if sp != "":
				_kind_spells[k] = sp
	if _kinds.is_empty():
		_kinds["~"] = "~"   # built, even with no champions

# The cards a list of abilities transforms into (op transform's "into" or "card"), searched all the way down.
static func _transforms_in(o) -> Array:
	var found = []
	if typeof(o) == TYPE_DICTIONARY:
		if str(o.get("op", "")) == "transform":
			for key in ["into", "card"]:
				if typeof(o.get(key)) == TYPE_STRING:
					found.append(o[key])
		for v in o.values():
			found.append_array(_transforms_in(v))
	elif typeof(o) == TYPE_ARRAY:
		for v in o:
			found.append_array(_transforms_in(v))
	return found

# Every card a card can level up into (its level_up form and each level path's form).
static func level_forms(c) -> Array:
	var out = []
	if c.has("level_up"):
		out.append(str(c["level_up"].get("into", "")))
	for path in c.get("level_paths", []):
		out.append(str(path.get("into", "")))
	return out

func _apply_item(c, item):
	if item.has("part"):   # a card fused into this one (fusion.gd)
		Fusion.apply(self, c, item)
		return
	# What each item adds to Power and Health, kept for the power dials' item stat numbers (Combat.base_stat).
	if c["type"] == "unit" and (int(item.get("power", 0)) != 0 or int(item.get("health", 0)) != 0):
		var stats = c.get("item_stats", {}).duplicate()
		var iid = str(item.get("id", ""))
		var was = stats.get(iid, [0, 0])
		stats[iid] = [int(was[0]) + int(item.get("power", 0)), int(was[1]) + int(item.get("health", 0))]
		c["item_stats"] = stats
	if c.has("power"):
		c["power"] = max(0, int(c["power"]) + int(item.get("power", 0)))
	if c.has("health"):
		var lo = 1 if c["type"] == "unit" else 0
		c["health"] = max(lo, int(c["health"]) + int(item.get("health", 0)))
	c["cost"] = max(0, int(c["cost"]) + int(item.get("cost", 0)))
	if c.has("countdown"):
		var before = int(c["countdown"])
		c["countdown"] = max(1, before + int(item.get("countdown", 0)))
		if c.has("text") and before != c["countdown"]:
			c["text"] = str(c["text"]).replace("Countdown %d" % before, "Countdown %d" % c["countdown"])
	# Identity items (uniqueness report direction 9, 2026-12-10): adds_subtypes makes the card one of those subtypes too.
	if c["type"] == "unit" and not item.get("adds_subtypes", []).is_empty():
		var subs = c.get("subtypes", []).duplicate()
		for s in item["adds_subtypes"]:
			if not subs.has(s):
				subs.append(s)
		c["subtypes"] = subs
	# Spells take keywords from items too (Siege lets a damage spell aim at the enemy Nexus).
	if c["type"] in ["unit", "equipment", "spell"]:
		var kws = c.get("keywords", []).duplicate()
		for kw in item.get("keywords", []):
			if not kws.has(kw):
				kws.append(kw)
		c["keywords"] = kws
	if c["type"] == "spell":
		var extra = []
		if item.get("cast_again", false):
			extra.append_array(c["effects"].duplicate(true))
		extra.append_array(item.get("effects", []).duplicate(true))
		for e in extra:   # tagged for the power dials (Combat.effect_amount)
			if typeof(e) == TYPE_DICTIONARY:
				e["item"] = str(item.get("id", ""))
		c["effects"] = c["effects"] + extra
	else:
		var added = item.get("abilities", []).duplicate(true)
		for a in added:
			if typeof(a) == TYPE_DICTIONARY:
				a["item"] = str(item.get("id", ""))
		c["abilities"] = c.get("abilities", []) + added
	if item.has("rewrite"):
		CardRewrite.apply(c, item["rewrite"])
	if item.has("carries"):   # a recruited elite: its name and the power it brings, on the card's face
		Recruits.dress(c, item, self)

# Builds every derived id in a list (used when a saved run or battle loads). Unknown ids are dropped.
func materialize_all(ids):
	var out = []
	for id in ids:
		if materialize(id):
			out.append(id)
	return out
