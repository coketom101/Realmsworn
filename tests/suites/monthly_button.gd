extends "res://tests/suite.gd"
# The Monthly button (2.6.5, Thomas: "monthly button don't think going to right page"). Game modes > Monthly Trial >
# Choose champion must open the Monthly Trial's champion choice and start a Monthly Trial run; with an adventure
# already saved it stays on that page and asks (CONTINUE IT / STAY) instead of dropping you on the home page.
const MODE = "base:mode_monthly"
const CHAMP = "base:champ_veyra"

func _fresh(ui):
	if ui.saves.load_run(ui.PROFILE) != null:
		ui.saves.delete_run(ui.PROFILE)
	ui.run = null
	ui.profile["modes"].erase(MODE)   # no attempts used this month (the test profile is shared)
	ui.profile["adventures"]["won"] = max(5, int(ui.profile["adventures"]["won"]))   # the Monthly Trial unlocks at 3 wins

func _choose_champion_button(ui) -> Variant:
	var panel = ui.screen_root.find_child("Mode_" + MODE.replace(":", "_"), true, false)
	if panel == null:
		return null
	for b in panel.find_children("*", "Button", true, false):
		if b.text == "Choose champion":
			return b
	return null

func _portrait(ui) -> Variant:
	return ui.screen_root.find_child("Portrait_" + CHAMP.replace(":", "_"), true, false)

func test_monthly_button_opens_the_monthly_trial():
	var ui = runner.make_adventure_ui()
	_fresh(ui)
	check(ui.db.modes.has(MODE) and ui.db.modes[MODE]["kind"] == "monthly", "the Monthly Trial is a monthly mode")
	ui.menus.show_modes()
	check(ui.screen == "modes", "Game modes open")
	check(ui.screen_root.find_child("RunInProgressNotice", true, false) == null, "no run notice without a run")
	var b = _choose_champion_button(ui)
	check(b != null and not b.disabled, "the Monthly Trial has its Choose champion button")
	if b == null:
		completed = true
		return
	b.pressed.emit()
	check(ui.screen == "adventure_champions", "it opens the champion choice: " + ui.screen)
	var titles = ui.screen_root.find_children("*", "Label", true, false).map(func(l): return l.text)
	check(titles.has(ui.db.modes[MODE]["name"]) or titles.has(ui.db.modes[MODE]["name"].to_upper()), "the champion choice is the Monthly Trial's")
	var p = _portrait(ui)
	check(p != null, "the champion is offered")
	if p != null:
		p.pressed.emit()
	check(ui.screen == "adventure" and ui.run != null, "picking a champion sets out: " + ui.screen)
	check(ui.run != null and ui.run.state.get("mode_id", "") == MODE and ui.run.state.get("mode", "") == "monthly", "the run is a Monthly Trial run")
	check(ui.run != null and ui.run.state.get("generated", {}).get("name", "") == ui.db.modes[MODE]["name"], "on the Monthly Trial map")
	_fresh(ui)
	completed = true

func test_monthly_button_with_a_run_saved_stays_and_asks():
	var ui = runner.make_adventure_ui()
	_fresh(ui)
	ui.start_adventure("base:adv_ashen_road", CHAMP, 77)
	check(ui.saves.load_run(ui.PROFILE) != null, "an adventure is saved")
	var saved_adv = str(ui.saves.load_run(ui.PROFILE).get("adventure", ""))
	ui.menus.show_modes()
	var notice = ui.screen_root.find_child("RunInProgressNotice", true, false)
	check(notice != null and notice.find_child("ContinueRun", true, false) != null, "Game modes say a run is in progress, with Continue it")
	var b = _choose_champion_button(ui)
	if b == null:
		check(false, "the Monthly Trial has its Choose champion button")
		completed = true
		return
	b.pressed.emit()
	var p = _portrait(ui)
	if p != null:
		p.pressed.emit()
	check(ui.screen == "adventure_champions", "it stays on the Monthly Trial's champion choice, not the home page: " + ui.screen)
	var ask = ui.screen_root.find_child("RunInProgress", true, false)
	check(ask != null and ask.visible, "it asks about the run in progress")
	check(str(ui.saves.load_run(ui.PROFILE).get("adventure", "")) == saved_adv, "the saved run is untouched")
	var yes = ask.find_child("RunInProgressYes", true, false) if ask != null else null
	check(yes != null and yes.text == "CONTINUE IT", "CONTINUE IT goes back to it")
	if yes != null:
		yes.pressed.emit()
	check(ui.screen == "adventure" and ui.run != null and ui.run.state.get("mode_id", "") == "", "the saved adventure opens again: " + ui.screen)
	_fresh(ui)
	completed = true
