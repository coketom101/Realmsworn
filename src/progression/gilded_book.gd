extends RefCounted
# The Gilded Collection book (spice idea 4, 2026-12-22; no UI here, the page is src/ui/gilded_screen.gd).
# Every Gilded copy (src/adventure/gilded.gd) you finish an adventure with, won or lost, goes into the book under its
# card's region, once per card. Each region fills pages of PAGE_SIZE cards in the order you found them; every page
# filled pays PAGE_GEMS gemstones once, and pages filled across all regions unlock the Gilded card backs
# (cosmetics unlock {"gilded_pages": n}, assets/cosmetics/cosmetics.json).
# A golden foe beaten in a run (state "golden_won") pays Gilded.GOLDEN_GEMS gemstones and GOLDEN_TREATS Pet Treats
# each, at the run's end.
# Save: profile["gilded"] = {"cards": {base card id: region}, "order": [base card ids, oldest first],
# "paid": {region: pages paid}, "golden_won": n}.

const Gilded = preload("res://src/adventure/gilded.gd")
const CardDB = preload("res://src/engine/card_db.gd")
const CardLibrary = preload("res://src/content/card_library.gd")

const PAGE_SIZE = 8
const PAGE_GEMS = 50
const NEUTRAL = "Neutral"

static func book(profile: Dictionary) -> Dictionary:
	if typeof(profile.get("gilded")) != TYPE_DICTIONARY:
		profile["gilded"] = {}
	var b = profile["gilded"]
	for k in ["cards", "paid"]:
		if typeof(b.get(k)) != TYPE_DICTIONARY:
			b[k] = {}
	if typeof(b.get("order")) != TYPE_ARRAY:
		b["order"] = []
	return b

# The region a card is kept under (the card library's rule; Neutral when it has none).
static func region_of(db, card_id) -> String:
	var r = CardLibrary.clean_region(CardLibrary.shared(db).region_of(CardDB.base_of(card_id)))
	return r if r != "" else NEUTRAL

# The base ids of the Gilded copies in a deck, once each.
static func gilded_in(deck) -> Array:
	var out = []
	for id in deck:
		if Gilded.is_gilded(id):
			var b = CardDB.base_of(id)
			if not out.has(b):
				out.append(b)
	return out

# {region: [base card ids in the order found]}.
static func by_region(profile: Dictionary) -> Dictionary:
	var b = book(profile)
	var out = {}
	for id in b["order"]:
		var r = str(b["cards"].get(id, NEUTRAL))
		if not out.has(r):
			out[r] = []
		out[r].append(id)
	return out

static func count(profile: Dictionary) -> int:
	return book(profile)["order"].size()

# Pages filled across every region (cosmetics "gilded_pages").
static func pages_done(profile: Dictionary) -> int:
	var n = 0
	var regions = by_region(profile)
	for r in regions:
		n += regions[r].size() / PAGE_SIZE
	return n

# Puts a finished run's Gilded copies into the book. Returns {"new": [ids], "pages": {region: pages newly filled},
# "gems": gemstones owed for those pages, "golden": golden foes beaten}. Changes the profile; the caller pays.
static func note_run(db, profile: Dictionary, run_state: Dictionary) -> Dictionary:
	var b = book(profile)
	var out = {"new": [], "pages": {}, "gems": 0, "golden": int(run_state.get("golden_won", 0))}
	for id in gilded_in(run_state.get("deck", [])):
		if b["cards"].has(id) or not db.cards.has(id):
			continue
		b["cards"][id] = region_of(db, id)
		b["order"].append(id)
		out["new"].append(id)
	var regions = by_region(profile)
	for r in regions:
		var full = regions[r].size() / PAGE_SIZE
		var paid = int(b["paid"].get(r, 0))
		if full > paid:
			out["pages"][r] = full - paid
			out["gems"] += (full - paid) * PAGE_GEMS
			b["paid"][r] = full
	if out["golden"] > 0:
		b["golden_won"] = int(b.get("golden_won", 0)) + out["golden"]
	return out
