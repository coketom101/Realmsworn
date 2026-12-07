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
