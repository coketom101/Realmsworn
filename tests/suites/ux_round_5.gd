extends "res://tests/suite.gd"
# UX round 5 (2026-12-18): the sideways phone shop keeps a champion upgrade's versions (it dropped them, so the
# upgrade could not be bought there), and the PC draft gives its cards the room under them.

const RewardScreens = preload("res://src/ui/reward_screens.gd")

func test_sideways_shop_keeps_upgrade_versions():
	var ui = runner.make_adventure_ui()
	ui.profile["settings"]["ui_layout"] = "phone"
	ui.apply_settings()
	ui.screenshot_setup("shop")
	var upgrades = ui.run.state.get("offer", {}).get("items", []).filter(func(w): return w["kind"] == "upgrade")
	var choices = []
	for c in ui.screen_root.find_children("UpgradeChoice", "", true, false):
		if not c.is_queued_for_deletion():
			choices.append(c)
	var shelf = ui.adventure_ui._stops_part().sideways_phone_shelf()
	check(shelf and not upgrades.is_empty(), "the shop has an upgrade ware on a sideways phone shelf (%d upgrades, shelf %s)" % [upgrades.size(), shelf])
	check(choices.size() == upgrades.size(), "the upgrade ware is on the shelf")
	for c in choices:
		check(c.find_child("Version0", true, false) != null and c.find_child("Version1", true, false) != null, "both versions can be bought")
		check(c.find_child("Price", true, false) != null, "the price sits under the name")
	ui.profile["settings"].erase("ui_layout")
	ui.apply_settings()
	ui.save_profile()   # the phone layout must not stay saved for later suites (test_adv_profiles is shared)
	ui.free()
	completed = true

func test_pc_draft_cards_take_the_room():
	# 1280x800: reward_room leaves 510 px; the draft adds the slack of the parts it has not
	var room = Vector2(1100, 510 + RewardScreens.DRAFT_PC_SLACK)
	var fit = RewardScreens.draft_fit(3, room, Vector2(204, 286), 34, false)
	check(fit[0].y > 400.0, "the cards grow into the room (%s)" % fit[0])
	completed = true
