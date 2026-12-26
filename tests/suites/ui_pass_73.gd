extends "res://tests/suite.gd"
# UI pass 73 (2026-12-12): on an upright phone power and relic rewards are one wide medallion a row: the picture disc
# on the left and the words beside it at a readable size (two a row of small medallions had 11 px words).
const UITheme = preload("res://src/ui/ui_theme.gd")
const RewardFeel = preload("res://src/ui/reward_feel.gd")
const RewardScreens = preload("res://src/ui/reward_screens.gd")
const SaveSystem = preload("res://src/save/save_system.gd")
const TouchInput = preload("res://src/ui/touch_input.gd")

func test_wide_medallion():
	var info = {"name": "Quilted Coats", "subtitle": "Common power", "text": "When you summon an ally with 1 Health, grant it +0|+3."}
	var m = RewardFeel.PowerMedallion.new().setup(info, "common", Vector2(512, 200), true)
	var d = RewardFeel.PowerMedallion.wide_disc(Vector2(512, 200))
	check(d[0].x < 512 * 0.3 and d[1] >= 70.0, "the disc sits at the left, big: %s" % [d])
	var words = m.find_child("MedallionWords", false, false)
	check(words != null and words.position.x > d[0].x + d[1], "the words start right of the disc")
	var text = m.find_child("MedallionText", true, false)
	check(text != null and text.get_theme_font_size("font_size") >= 14, "and read at 14 or more: %d" % (text.get_theme_font_size("font_size") if text else 0))
	var plain = RewardFeel.PowerMedallion.new().setup(info, "common", RewardFeel.MEDALLION, false)
	check(not plain.wide and plain.find_child("MedallionWords", false, false).position.x < 30.0, "the round medallion as before")
	m.free()
	plain.free()
	completed = true

func test_upright_power_reward_rows():
	SaveSystem.new("user://test_adv_profiles").delete_run("default")
	var ui = runner.make_adventure_ui()
	ui.profile["settings"]["ui_layout"] = "phone"
	ui.apply_settings()
	UITheme.upright = true
	ui.start_adventure("base:adv_ashen_road", "base:starter_orla", 42)
	ui.run.enter("boon0")
	ui.show_run()
	var offer = ui.run.state.get("offer", {})
	check(offer.get("kind", "") in ["power", "relic"], "a power choice: %s" % [offer.get("kind", "")])
	var faces = ui.adventure_ui._reward_faces.filter(func(f): return is_instance_valid(f))
	check(faces.size() == offer.get("options", []).size() and faces.size() >= 2, "one medallion a choice")
	check(faces.all(func(f): return f.wide and f.custom_minimum_size.x > f.custom_minimum_size.y * 2.0), "each a wide row")
	check(faces.all(func(f): return f.custom_minimum_size.x <= RewardScreens.WIDE_MEDALLION_W), "no wider than the page allows")
	UITheme.upright = false
	ui.show_run()
	faces = ui.adventure_ui._reward_faces.filter(func(f): return is_instance_valid(f))
	check(not faces.is_empty() and faces.all(func(f): return f.wide and f.custom_minimum_size.x <= RewardScreens.WIDE_BESIDE_MOST), "sideways: the same plates beside each other")
	ui.profile["settings"].erase("ui_layout")
	ui.apply_settings()
	ui.save_profile()   # (the run saved the profile with the phone layout: later tests read it)
	TouchInput.base_height = 800
	TouchInput.upright_ok = false
	ui.free()
	completed = true
