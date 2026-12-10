extends "res://tests/suite.gd"
# Power dials phase 6 (polish): a run remembers which power setting its battles were played on, and the run history
# and the end page say so (RunRecap.power_names; main._on_battle_done passes the battle's frozen dial name).
const RunRecap = preload("res://src/progression/run_recap.gd")
const PowerDials = preload("res://src/engine/power_dials.gd")

func test_battle_summary_keeps_the_power_setting():
	var g = make_game()
	var b = RunRecap.battle_summary(g, 0, "Fight", "normal", "Balanced")
	check(b.get("power", "") == "Balanced", "the battle summary names its power setting")
	check(RunRecap.battle_summary(g, 0, "Fight").get("power", "x") == "", "no setting: empty")
	completed = true

func test_run_history_lists_power_settings_once_in_order():
	var state = {"adventure": "base:adv_ashen_road", "champion_id": "", "status": "won"}
	for n in ["Balanced", "Balanced", "", "Power Fantasy", "Balanced"]:
		RunRecap.add_battle(state, {"name": "F", "won": true, "rounds": 7, "power": n})
	check(RunRecap.power_names(state) == ["Balanced", "Power Fantasy"], "names in first-use order: %s" % [RunRecap.power_names(state)])
	var e = RunRecap.history_entry(state, db, 1)
	check(e.get("power", []) == ["Balanced", "Power Fantasy"], "the history entry keeps them")
	check(RunRecap.power_names({}) == [], "a run with no battles has none")
	completed = true

# The adventure options page names every dial's step under the quick switch.
func test_options_page_lists_the_dial_steps():
	var ui = make_ui(31)
	var before = ui.profile["settings"].get("power_preset", "")
	ui.profile["settings"]["power_preset"] = PowerDials.BALANCED_PRESET
	var champ = ui.db.champions.keys()[0]
	ui.menus.adventure_setup().open_champion(champ, "journeys", "options")
	var setup = ui.menus.adventure_setup()
	setup.tab = "options"
	setup.show()
	var line = ui.screen_root.find_child("SetupPowerDials", true, false)
	check(line != null and "Champions: " in line.text, "the Options section lists the dials (%s)" % (line.text if line != null else "none"))
	ui.profile["settings"]["power_preset"] = before   # the profile is saved on disk: leave it as found
	completed = true
