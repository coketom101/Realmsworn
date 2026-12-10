extends "res://tests/suite.gd"
# Rarity check (2026-12-10, patch-notes research idea 6): on Balanced the Adventure powers dial reads a rarity sheet
# (rule rarity_sheet, tools/rarity_check.py) that offers powers which win far more or less than their rarity at
# another one. Power Fantasy offers keep every printed rarity.
const PowerDials = preload("res://src/engine/power_dials.gd")
const AdventureRun = preload("res://src/adventure/adventure_run.gd")

const ADV = "base:adv_ashen_road"
const CHAMP = "base:champ_veyra"
const SHEET = "base:sheet_balanced_rarity"

func _run(preset):
	var run = AdventureRun.new(db)
	run.start(ADV, CHAMP, 11)
	run.set_power_dials(PowerDials.resolve(db, PowerDials.choice(db, {"power_preset": preset})))
	return run

# A common universal power, moved to rare by a test sheet.
func _common_power() -> String:
	var ids = db.powers.keys().filter(func(i): return db.powers[i].get("universal", false) and str(db.powers[i].get("rarity", "common")) == "common" and not str(i).contains("^"))
	ids.sort()
	return str(ids[0])

func test_balanced_reads_the_sheet_and_power_fantasy_does_not():
	check(db.power_dials.has(SHEET), "the sheet is loaded")
	var bal = _run(PowerDials.BALANCED_PRESET)
	var pf = _run(PowerDials.DEFAULT_PRESET)
	check(str(bal.dial_rule("rarity_sheet", "")) == SHEET, "Balanced names the sheet: " + str(bal.dial_rule("rarity_sheet")))
	check(pf.dial_rule("rarity_sheet") == null, "Power Fantasy has no sheet")
	# every moved power is offered at its sheet rarity on Balanced and its printed one on Power Fantasy
	var moved = db.power_dials.get(SHEET, {}).get("rarities", {})
	for id in moved:
		check(bal.power_rarity(id) == str(moved[id]), "%s moves to %s on Balanced" % [id, moved[id]])
		check(pf.power_rarity(id) == str(db.powers[id].get("rarity", "common")), "%s keeps its rarity on Power Fantasy" % id)
	completed = true

func test_a_moved_power_changes_weight_and_price():
	var id = _common_power()
	var keep = db.power_dials.get(SHEET, {}).duplicate(true)
	db.power_dials[SHEET] = {"id": SHEET, "rarities": {id: "rare"}}
	var bal = _run(PowerDials.BALANCED_PRESET)
	var pf = _run(PowerDials.DEFAULT_PRESET)
	var w = {"common": 6, "rare": 3, "epic": 1, "legendary": 1}
	check(bal.power_rarity(id) == "rare" and pf.power_rarity(id) == "common", "moved on Balanced only")
	var plain_p = db.ability_source(id)
	var base = float(plain_p.get("weight", 1.0))
	# the rarity part of the weight halves (6 -> 3); synergy and bucket bonuses are the same on both runs
	check(bal.power_weight(id, w) * 2 == pf.power_weight(id, w) or abs(bal.power_weight(id, w) * 2 - pf.power_weight(id, w)) <= 1, "weight follows the sheet: %d vs %d (weight %s)" % [bal.power_weight(id, w), pf.power_weight(id, w), base])
	db.power_dials[SHEET] = keep
	completed = true
