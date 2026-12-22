extends RefCounted
# Gilded cards and golden foes (spice idea 4, Thomas 2026-12-22). No UI here; tests: tests/suites/gilded.gd.
#
# Gilded cards: now and then (1 in CHANCE) a card offered as a card reward or a shop ware is Gilded. Taking it adds
# one gold-foil copy (the reward's other copies stay plain): a unit gets +1|+1, a spell, equipment or landmark costs
# 1 less. A Gilded copy is the card with the item base:item_gilded / base:item_gilded_cost (content/base/items/gilded.json,
# archetype "gilded": never offered, takes no item place, stays on its one copy when items spread to every copy).
# The card frame draws gold (src/ui/gilded_look.gd) and the hover panel names it. Gilded copies you finish a run with
# go into the Gilded Collection book (src/progression/gilded_book.gd).
#
# Golden foes: now and then (1 in GOLDEN_CHANCE) a normal battle stop holds a golden foe: the stop's enemy as usual,
# drawn in gold, which flees at Round End of Round FLEE_ROUND (Combat config "flee_round"). Beat it before then and
# the run pays GOLDEN_GEMS gemstones and GOLDEN_TREATS Pet Treats at its end (state "golden_won"); if it flees the
# battle still counts as won, without the golden pay.
#
# Both are on only when main turns them on (state "gilded", setting "gilded"; the real game, or a test/tool that sets
# main.gilded_live), never in guided runs or runs started from a shared run code. Every roll is an MD5 of the run seed,
# the stop and the card, so offers keep the run's own random stream and nothing extra needs saving.

const CardDB = preload("res://src/engine/card_db.gd")
const RunStory = preload("res://src/progression/run_story.gd")   # moments for the run's end page

const ITEM_UNIT = "base:item_gilded"        # units: +1|+1
const ITEM_COST = "base:item_gilded_cost"   # spells, equipment, landmarks: cost 1 less
const ITEMS = [ITEM_UNIT, ITEM_COST]
const ARCHETYPE = "gilded"
const CHANCE = 40          # 1 in 40 offered cards
const GOLDEN_CHANCE = 50   # 1 in 50 normal battle stops
const FLEE_ROUND = 3
const GOLDEN_GEMS = 30
const GOLDEN_TREATS = 15

static func on(run) -> bool:
	return run != null and bool(run.state.get("gilded", false))

# True when a card id carries a Gilded item.
static func is_gilded(card_id) -> bool:
	var s = str(card_id)
	if not s.contains("@"):
		return false
	for it in CardDB.items_on(s):
		if ITEMS.has(str(it)):
			return true
	return false

# The Gilded item that fits a card ("" when none: champions, cards that cost 0, unknown cards).
static func item_for(db, card_id) -> String:
	var c = db.cards.get(db.base_of(card_id), {})
	if c.is_empty() or c.get("champion", false) or is_gilded(card_id):
		return ""
	for it in ITEMS:
		if db.items.has(it) and db.why_no_item(card_id, it) == "":
			return it
	return ""

static func _roll(run, salt: String, sides: int) -> bool:
	return _one_in("%d|%d|%s|%s|gilded" % [int(run.state.get("seed", 0)), int(run.state.get("floor", 1)),
		str(run.state.get("node", "")), salt], sides)

# MD5, not hash(): stops named "a1", "b1" ... get neighbouring hashes, which roll alike (src/adventure/portents.gd).
static func _one_in(key: String, sides: int) -> bool:
	return key.md5_text().substr(0, 7).hex_to_int() % max(1, sides) == 0

# {card id: gilded item} for the offered cards that came Gilded (empty when gilding is off).
static func roll_offer(run, card_ids, salt = "") -> Dictionary:
	var out = {}
	if not on(run):
		return out
	for id in card_ids:
		if typeof(id) != TYPE_STRING:
			continue
		var it = item_for(run.db, id)
		if it != "" and _roll(run, "%s|%s" % [salt, id], CHANCE):
			out[id] = it
	return out

# The Gilded item an offered card of the open reward comes with ("" when none).
static func offer_item(run, card_id) -> String:
	return str(run.state.get("offer", {}).get("gilded", {}).get(card_id, ""))

# ---------- golden foes ----------
# True when this stop holds a golden foe (rolled from the seed; never a boss, elite, secret or event fight).
static func is_golden(run, n) -> bool:
	if not on(run) or n == null or typeof(n) != TYPE_DICTIONARY:
		return false
	if str(n.get("type", "")) != "encounter" or n.has("secret") or run.state.has("guided"):
		return false
	return _one_in("%d|%d|%s|golden" % [int(run.state.get("seed", 0)), int(run.state.get("floor", 1)), str(n.get("id", ""))], GOLDEN_CHANCE)

# What a golden foe's stop says (map details, stop preview).
static func golden_text() -> String:
	return "GOLDEN FOE: it flees at the end of Round %d. Beat it first for %d gemstones and %d Pet Treats." % [FLEE_ROUND, GOLDEN_GEMS, GOLDEN_TREATS]

# Adds the golden foe's rules to a battle set-up (AdventureRun.encounter_config).
static func golden_config(run, n, cfg: Dictionary, fight) -> void:
	if typeof(fight) == TYPE_DICTIONARY and fight.has("enemy"):
		return
	if not is_golden(run, n):
		return
	cfg["flee_round"] = FLEE_ROUND
	cfg["golden"] = true

# After a won battle (AdventureRun.finish_combat, before it clears state "combat"): a golden foe beaten before it fled
# counts for the run's pay. main marks a battle whose foe fled with state combat "fled".
static func after_win(run) -> void:
	var fight = run.state.get("fight")
	if typeof(fight) == TYPE_DICTIONARY or not is_golden(run, run.current_node()):
		return
	var cmb = run.state.get("combat", {})
	if typeof(cmb) == TYPE_DICTIONARY and bool(cmb.get("fled", false)):
		run.state["stats"]["golden_fled"] = int(run.state["stats"].get("golden_fled", 0)) + 1
		run._log("The golden foe got away")
		return
	run.state["golden_won"] = int(run.state.get("golden_won", 0)) + 1
	run.state["stats"]["golden_won"] = int(run.state["stats"].get("golden_won", 0)) + 1
	RunStory.note(run.state, "golden")
	run._log("Golden foe beaten: %d gemstones and %d Pet Treats at the end of the run" % [GOLDEN_GEMS, GOLDEN_TREATS])

# The run end page's line for GildedBook.note_run's result ("" when there is nothing to say).
static func result_text(db, r: Dictionary) -> String:
	var parts = []
	var fresh = r.get("new", [])
	if not fresh.is_empty():
		var names = fresh.map(func(id): return str(db.cards.get(id, {}).get("name", id)))
		parts.append("%s joined your Gilded Collection" % ", ".join(PackedStringArray(names)))
	var pages = 0
	for reg in r.get("pages", {}):
		pages += int(r["pages"][reg])
	if pages > 0:
		parts.append("%d page%s filled (+%d gemstones)" % [pages, "" if pages == 1 else "s", int(r.get("gems", 0))])
	if int(r.get("golden", 0)) > 0:
		var g = int(r["golden"])
		parts.append("%d golden foe%s beaten (+%d gemstones, +%d Pet Treats)" % [g, "" if g == 1 else "s", g * GOLDEN_GEMS, g * GOLDEN_TREATS])
	return ("; ".join(PackedStringArray(parts)) + ".") if not parts.is_empty() else ""
