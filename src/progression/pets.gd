extends RefCounted
# Pets (Thomas, 2026-12-07): ten original little companions, drawn and animated in code (src/ui/pet_art.gd), that
# keep you company in battle (src/ui/battle_pet.gd) and walk beside your champion on the adventure map. Pure data
# and functions (tested); the pieces live where their systems are:
#   choice   a cosmetic slot "pet" (assets/cosmetics/cosmetics.json: look {kind, perk}; Quests > Cosmetics, where
#            each pet is previewed moving). Pebble and Ripple are owned from the start, the rest unlock by
#            achievements (Mochi by petting your pet: quest stat "pet_pats"). "No pet" turns them off.
#   perk     each pet brings one small adventure perk, a power with "pet": true (content/base/powers/pets.json; never
#            offered). A run freezes the pet you wore when it started (AdventureRun state "pet" and "pet_power",
#            from main.pet_bonus): run rules (shops, healers), after-win pay and battle abilities read it through
#            AdventureRun.pet_powers(). Changing pets mid-run changes the look, not the perk.
#   moods    idle (each pet's own quirk), happy (your kills, Nexus hits, level-ups, wins), sad (big hits, losses),
#            sleep (nothing happening for a while), pet (tapped: hearts, and the "Best Friends" count).

const SLOT = "pet"
const STAT_PATS = "pet_pats"
const SLEEP_AFTER = 25.0   # seconds of nothing before a pet in battle dozes off
const MOOD_FOR = {"happy": 1.6, "pet": 1.4, "sad": 2.4, "trick": 1.8}   # "sleep" lasts until something happens
# The pet list (2026-12-08, 100 pets in four tiers): assets/pets/pets.json, written by tools/pets_batch2.py. Each entry:
# kind, name, species, tier, look (the pet maker's recipe; empty for the eleven hand-drawn pets in pet_art.gd) and
# call (its sound recipe, src/ui/sound_synth.gd). Its cosmetic is "pet_<kind>" and its perk "base:pet_<kind>".
const FILE = "res://assets/pets/pets.json"
const TIERS = ["common", "rare", "epic", "legendary"]
const TIER_NAMES = {"common": "Common", "rare": "Rare", "epic": "Epic", "legendary": "Legendary"}
const TIER_COLOURS = {"common": Color("#b8c4d8"), "rare": Color("#5fa8ff"), "epic": Color("#c07aff"), "legendary": Color("#ffc040")}
# Pet Treats (adopting pets): every adventure pays some, more for a win, a harder adventure and each battle won.
const TREATS = "pet_treats"
const TREAT_PAY = {"win": 10, "per_difficulty": 3, "per_battle": 1, "loss": 2}
static var _list = null
static var _by_kind = {}

static func catalog() -> Array:
	if _list == null:
		_list = []
		_by_kind = {}
		if FileAccess.file_exists(FILE):
			var data = JSON.parse_string(FileAccess.get_file_as_string(FILE))
			if typeof(data) == TYPE_DICTIONARY and typeof(data.get("pets")) == TYPE_ARRAY:
				for e in data["pets"]:
					if typeof(e) == TYPE_DICTIONARY and str(e.get("kind", "")) != "":
						_list.append(e)
						_by_kind[str(e["kind"])] = e
	return _list

static func entry(kind) -> Dictionary:
	catalog()
	return _by_kind.get(str(kind), {})

static func look_of(kind) -> Dictionary:
	return entry(kind).get("look", {})

static func tier_of(kind) -> String:
	return str(entry(kind).get("tier", "common"))

# Pet Treats a finished run pays (Progression.apply_run). `adv` is the adventure's content entry.
static func treats_for(run_state: Dictionary, won: bool, adv: Dictionary) -> int:
	if run_state.get("guided", false):
		return 0
	var battles = int(run_state.get("stats", {}).get("wins", 0))
	if won:
		return int(TREAT_PAY["win"]) + int(TREAT_PAY["per_difficulty"]) * max(1, int(adv.get("difficulty", 1))) + int(TREAT_PAY["per_battle"]) * battles
	return int(TREAT_PAY["loss"]) + battles / 2

# A stable number from a text (pets of a kind blink and play tricks on their own clock).
static func code(text) -> int:
	var h = 2166136261
	for b in str(text).to_utf8_buffer():
		h = ((h ^ b) * 16777619) & 0xFFFFFFFF
	return h

# The kind the pet you wear is drawn as ("" for No pet). `cos` is a Cosmetics.
static func kind_of(cos) -> String:
	if cos == null:
		return ""
	return str(cos.look(SLOT).get("kind", ""))

# The perk power of the pet you wear ("" for none).
static func perk_of(cos) -> String:
	if cos == null:
		return ""
	return str(cos.look(SLOT).get("perk", ""))

# What a new run gets from your pet (merged into Progression.start_bonuses by main): {pet, pet_power}, or {}.
static func run_bonus(cos) -> Dictionary:
	var kind = kind_of(cos)
	var perk = perk_of(cos)
	if kind == "" or perk == "":
		return {}
	return {"pet": kind, "pet_power": perk}

# A pet's perk power for a short line ("Pebble's Belly Flop: The first time...").
static func perk_line(db, perk) -> String:
	var p = db.powers.get(perk, {}) if db != null else {}
	if p.is_empty():
		return ""
	return "%s: %s" % [str(p.get("name", perk)), str(p.get("text", ""))]

# What a battle event means to a pet: "happy", "sad" or "" (combat fx entries, from your side `me`).
static func mood_for_fx(e: Dictionary, me: int) -> String:
	match str(e.get("t", "")):
		"level_up":
			return "happy" if int(e.get("p", -1)) == me else ""
		"strike":
			if e.has("nexus") and int(e.get("amount", 0)) > 0:
				if int(e["nexus"]) != me:
					return "happy"
				return "sad" if int(e["amount"]) >= 3 else ""
	return ""
