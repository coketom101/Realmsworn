extends SceneTree
# Dev tool: the adventure setup page's Test tab on the testing (sandbox) profile (src/ui/test_bench_tab.gd).
# xvfb-run -a godot --path . --audio-driver Dummy -s tools/test_bench_shot.gd -- <out.png> [phone] [scroll=N] [w h]
const TouchInput = preload("res://src/ui/touch_input.gd")
const CHAMP = "base:champ_veyra"
var ui
var frames = 0
var out = "user://test_bench_shot.png"
var view = Vector2i(1280, 800)
var phone = false
var scroll = 0

func _initialize():
	var nums = []
	for a in OS.get_cmdline_user_args():
		if a.is_valid_int():
			nums.append(int(a))
		elif a == "phone":
			phone = true
		elif a.begins_with("scroll="):
			scroll = int(a.substr(7))
		else:
			out = a
	if nums.size() >= 2:
		view = Vector2i(nums[0], nums[1])
	if phone:
		TouchInput.force_phone = true
		TouchInput.base_height = load("res://src/ui/settings_model.gd").PHONE_HEIGHT
		TouchInput.force = true
	load("res://src/ui/card_widget.gd").art_budget_usec = 0
	DisplayServer.window_set_size(view)
	root.size = view
	if phone:
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		root.content_scale_size = TouchInput.layout_size(view)
	var dir = "user://test_bench_shot_profiles"
	if DirAccess.dir_exists_absolute(dir):
		for f in DirAccess.get_files_at(dir):
			DirAccess.remove_absolute(dir + "/" + f)
	ui = load("res://src/ui/main.tscn").instantiate()
	ui.save_root = dir
	root.add_child(ui)

func _process(_delta):
	frames += 1
	if frames == 3:
		var setup = ui.menus.adventure_setup()
		setup.open_champion(CHAMP, "home", "options")
		setup.enter_testing()
		var prog = ui.progression
		prog.bench_set_tier(CHAMP, 2)
		prog.bench_set_stars(CHAMP, 4, true)
		prog.bench_set_star(CHAMP, "s2", false)
		prog.set_level(CHAMP, 30)
		setup.show()
	if frames == 8 and scroll > 0 and is_instance_valid(ui.menus.setup.body_scroll):
		ui.menus.setup.body_scroll.scroll_vertical = scroll
	if frames == 16:
		load("res://src/ui/card_widget.gd").finish_art()
	if frames == 22:
		root.get_texture().get_image().save_png(out)
		quit()
	return false
