extends "res://tests/suite.gd"
# Escalating power versions (2026-12-07, Thomas's power direction 5): a universal power you hold can come back as
# its stronger II version (AdventureRun.power_ii, the Bronze prestige build named "<name> II"); taking it replaces it.
const AdventureRun = preload("res://src/adventure/adventure_run.gd")
const Prestige = preload("res://src/progression/prestige.gd")

func _run():
	var run = AdventureRun.new(db)
	run.start("base:adv_ashen_road", db.champions.keys()[0], 7)
	return run

func test_ii_version_is_stronger_and_named():
	var run = _run()
	var ii = run.power_ii("base:power_thousand_banners")
	check(ii == "base:power_thousand_banners^1", "Thousand Banners has a II version (%s)" % ii)
	if ii != "":
		var p = db.powers[ii]
		check(str(p["name"]).ends_with(" II"), "named %s" % p["name"])
		check(JSON.stringify(p["abilities"]).contains("\"power\":2"), "its round buff doubled")
	completed = true

func test_held_power_is_offered_as_ii_and_replaces_it():
	var run = _run()
	# A power this run is offered, whose II changes something (legendaries are rare outside boss rewards).
	var base = ""
	for i in range(50):
		for id in run._roll_choices("power", 3, ""):
			if base == "" and run.power_ii(id) != "" and str(db.powers[id].get("rarity", "")) != "legendary":
				base = id
	check(base != "", "an offered power with a II version")
	run.state["powers"].append(base)
	var ii = run.power_ii(base)
	check(run.why_no_power(base) == "already held", "the base power is held")
	check(run.why_no_power(ii) == "", "its II version can be offered")
	var seen = false
	for i in range(400):
		if run._roll_choices("power", 3, "").has(ii):
			seen = true
			break
	check(seen, "a held power comes back as II in offers")
	run._add_power(ii)
	check(run.state["powers"].has(ii) and not run.state["powers"].has(base), "taking II replaces the held power")
	check(run.why_no_power(base) != "", "the base power is not offered again")
	check(run.why_no_power(ii) == "already held", "nor the II again")
	check(run.holds_power(base), "requirements on the base power still count the II")
	completed = true

func test_power_without_numbers_has_no_ii():
	var run = _run()
	# A power whose II would change nothing (only keywords or rules without a number to grow) has none.
	var none = 0
	for id in db.powers:
		var p = db.powers[id]
		if p.get("universal", false) and not str(id).contains("^") and int(p.get("stack", 1)) == 1:
			var ii = run.power_ii(id)
			if ii == "":
				none += 1
			elif JSON.stringify(db.powers[ii]["abilities"]) == JSON.stringify(p["abilities"]):
				check(false, "%s II changes nothing" % id)
	check(none > 0, "some powers have no II (%d)" % none)
	completed = true
