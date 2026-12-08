extends SceneTree
# Dev tool: screens of the champion prestige look (rings on stars, tier pips, Prestige button and confirm, the
# region-crest badge on the champion page and the champion choice).
# xvfb-run -a godot --path . --audio-driver Dummy -s tools/prestige_shot.gd -- <stars|confirm|champion|choice|map|battle> <out.png> [tier=N] [lit=N] [wait=N] [phone] [w h]
const TouchInput = preload("res://src/ui/touch_input.gd")
const CHAMP = "base:champ_veyra"
var ui
var frames = 0
var scenario = "stars"
var out = "user://prestige_shot.png"
var tier = 2
var lit = 3
var view = Vector2i(1280, 800)
var phone = false
var wait = 0   # extra frames before the picture (battle: past the VS intro)

func _initialize():
	var args = OS.get_cmdline_user_args()
	var nums = []
	var rest = []
	for a in args:
		if a.is_valid_int():
			nums.append(int(a))
		elif a.begins_with("tier="):
			tier = int(a.substr(5))
		elif a.begins_with("lit="):
			lit = int(a.substr(4))
		elif a.begins_with("wait="):
			wait = int(a.substr(5))
		elif a == "phone":
			phone = true
		else:
			rest.append(a)
	if rest.size() > 0:
		scenario = rest[0]
	if rest.size() > 1:
		out = rest[1]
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
	var dir = "user://prestige_shot_profiles"
	if DirAccess.dir_exists_absolute(dir):
		for f in DirAccess.get_files_at(dir):
			DirAccess.remove_absolute(dir + "/" + f)
	ui = load("res://src/ui/main.tscn").instantiate()
	ui.save_root = dir
	root.add_child(ui)

func _process(_delta):
	frames += 1
	if frames == 3:
		_setup()
	if frames == 16 + wait:
		load("res://src/ui/card_widget.gd").finish_art()
	if frames == 22 + wait:
		root.get_texture().get_image().save_png(out)
		quit()
	return false

func _setup():
	var prog = ui.progression
	var con = prog.active_constellation(CHAMP)
	var ids = []
	for n in ui.db.constellations[con]["nodes"]:
		ids.append(n["id"])
	ui.profile["constellations"][con] = ids
	ui.profile["champions"][CHAMP] = ui.profile["champions"].get(CHAMP, {})
	# lit at the tier: the first `lit` main stars and one bonus star
	var tier_lit = []
	for n in ui.db.constellations[con]["nodes"]:
		if n["kind"] == "star" and int(n.get("star", 0)) <= lit:
			tier_lit.append(n["id"])
	for n in ui.db.constellations[con]["nodes"]:
		if n["kind"] == "bonus" and lit > 0:
			tier_lit.append(n["id"])
			break
	if tier > 0:
		ui.profile["prestige"] = {CHAMP: {"tier": tier, "lit": tier_lit}}
	for k in ["star_crystals", "nova_crystals", "gemstones", "stardust"]:
		ui.profile["currencies"][k] = 2000
	match scenario:
		"stars":
			ui.menus.show_constellation(CHAMP)
		"confirm":
			if tier > 0:   # everything lit at this tier, so the next prestige is offered
				ui.profile["prestige"][CHAMP]["lit"] = ids
			ui.menus.show_constellation(CHAMP)
			ui.menus.open_prestige_confirm(CHAMP)
		"champion":
			ui.menus.show_champions(CHAMP)
		"choice":
			ui.menus.champion_query = "Crimson"
			ui.menus.show_adventure_champions("base:adv_ashen_road")
		"map", "battle":   # a prestige run at the champion's tier: title bar badge, then the battle name plates
			ui.profile["settings"]["enemy_pace"] = "instant"
			ui.start_adventure("base:adv_ashen_road", CHAMP, 7, "", [], tier)
			if scenario == "battle":
				for i in range(6):
					var fight = ""
					for id in ui.run.available_nodes():
						if str(ui.run.node(id).get("type", "")) in ["encounter", "elite", "boss"]:
							fight = id
					if fight != "":
						ui.adventure_ui._on_node(fight)
						break
					ui.adventure_ui._on_node(ui.run.available_nodes()[0])
					if ui.run.state["status"] == "reward":
						ui.adventure_ui._on_reward(0)
					ui.show_run()
			else:
				ui.show_run()
