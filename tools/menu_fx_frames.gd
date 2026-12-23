extends SceneTree
# Dev tool: records the moments outside battle (menu_fx.gd) as numbered PNG frames, like tools/anim_frames.gd.
#   xvfb-run -a godot --path . --audio-driver Dummy -s tools/menu_fx_frames.gd -- <out dir> [only=star,relic,...]
# Parts, in order: star (light a star on the star map), star_six (only=star_six: the last of the six), relic (set a relic), forge (forge one), treasure (choose one, then level it),
# prestige (Veyra reaches Bronze), buy (a shop buy), walk (the token walks to the next stop; last, as it enters
# a battle).
# Each part opens its page (so the page's arrival shows too), waits, then acts. frames.txt has each frame's time.
const SLOW = 0.25
const CHAMP = "base:champ_veyra"
const CONST = "base:const_veyra"
var ui
var frames = 0
var out = "user://menu_fx"
var shots = []
var times = []
var t0 = 0
var parts = ["star", "relic", "forge", "treasure", "prestige", "buy", "walk"]
var plan = []          # [frame, callable]
var last = 0

func _initialize():
	load("res://src/ui/card_widget.gd").art_budget_usec = 0
	var args = OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	for a in args:
		if str(a).begins_with("only="):
			parts = str(a).trim_prefix("only=").split(",")
	DirAccess.make_dir_recursive_absolute(out)
	_wipe("user://menu_fx_profiles")   # a fresh profile every run (a prestige needs Veyra at Normal)
	ui = load("res://src/ui/main.gd").new()
	ui.size = Vector2(1280, 800)
	ui.save_root = "user://menu_fx_profiles"
	root.add_child(ui)

func _wipe(dir):
	var d = DirAccess.open(dir)
	if d == null:
		return
	for f in d.get_files():
		d.remove(f)
	for sub in d.get_directories():
		_wipe(dir + "/" + sub)
		d.remove(sub)

func _treasure() -> String:
	for id in ui.progression.all_treasures():
		return id
	return ""

func _build_plan():
	var f = 4
	for p in parts:
		match p:
			"star_six":   # the sixth star: every other star is lit already
				plan.append([f, func():
					ui.screenshot_setup("showroom_max")
					ui.profile["constellations"][CONST].erase("s6")
					for c in ["fragments:" + CHAMP, "star_crystals", "nova_crystals"]:
						ui.progression.add_currency(c, 900)
					ui.menus.show_constellation(CHAMP)])
				plan.append([f + 14, func(): ui.menus._unlock_star(CHAMP, CONST, "s6")])
				f += 170
			"star":
				plan.append([f, func(): ui.screenshot_setup("constellation")])
				plan.append([f + 14, func():
					ui.progression.add_currency("fragments:" + CHAMP, 400)
					ui.progression.add_currency("star_crystals", 10)
					var next = ""
					for n in ui.db.constellations[CONST]["nodes"]:
						if not ui.progression.node_unlocked(CONST, n["id"]) and ui.progression.why_cannot_unlock(CONST, n["id"]) == "":
							next = n["id"]
							break
					print("STAR ", next)
					if next != "":
						ui.menus._unlock_star(CHAMP, CONST, next)])
				f += 150
			"relic":
				plan.append([f, func(): ui.screenshot_setup("relic_picker")])
				plan.append([f + 14, func(): ui.menus._on_relic_set(CHAMP, 1, "base:relic_whetstone")])
				f += 60
			"forge":   # a relic comes off the anvil (forge_screen.gd)
				plan.append([f, func(): ui.screenshot_setup("forge")])
				plan.append([f + 14, func(): ui.menus.forge_screen._on_forge()])
				f += 60
			"treasure":
				plan.append([f, func():
					var id = _treasure()
					ui.profile["treasury"] = [id]
					for cost in ui.progression.treasure_rules().get("costs", []):
						for c in cost:
							ui.progression.add_currency(c, int(cost[c]) * 4)
					ui.menus.champion_tab = "relics"
					ui.menus.show_champions(CHAMP)])
				plan.append([f + 4, func(): ui.menus.treasure_ui.toggle_picker(CHAMP)])   # as a player would: open the picker
				plan.append([f + 14, func(): ui.menus.treasure_ui.choose(CHAMP, _treasure())])
				plan.append([f + 48, func():
					var slot = ui.screen_root.find_child("TreasureSlot", true, false)
					if slot != null:
						ui.menus._scroll_to(ui.menus.detail_scroll, slot)])
				plan.append([f + 60, func():
					print("TREASURE ", ui.progression.why_cannot_upgrade_treasure(_treasure()))
					ui.menus.treasure_ui.upgrade(_treasure(), CHAMP)])
				f += 120
			"prestige":
				plan.append([f, func():
					var cid = ui.progression.active_constellation(CHAMP)
					for c in ["fragments:" + CHAMP, "wild_fragments", "star_crystals", "nova_crystals", "gemstones", "stardust"]:
						ui.progression.add_currency(c, 100000)
					for i in range(4):
						for n in ui.db.constellations[cid]["nodes"]:
							ui.progression.unlock_node(cid, n["id"])
					ui.menus.show_constellation(CHAMP)
					print("PRESTIGE ", ui.progression.why_cannot_prestige(CHAMP))])
				plan.append([f + 14, func(): ui.menus._do_prestige(CHAMP)])
				f += 80
			"walk":
				plan.append([f, func():
					ui.screenshot_setup("map")
					ui.run.enter("boon0")   # take the opening power, so the next stop is a walk away
					ui.run.choose_reward(0)
					ui.show_run()])
				plan.append([f + 16, func():
					var a = ui.adventure_ui
					print("WALK token ", is_instance_valid(a.map_token) and a.map_token.is_inside_tree(), " at ", ui.run.state.get("position", ""), " stops ", a.map_centers.keys().slice(0, 6))
					var next = ui.run.available_nodes() if ui.run.has_method("available_nodes") else []
					print("WALK next ", next)
					var to = str(next[0]) if not next.is_empty() else "boon0"
					print("WALK ", a._walk_token_to(to))])
				f += 70
			"buy":
				plan.append([f, func():
					ui.screenshot_setup("shop")
					ui.run.state["gold"] = 400
					ui.adventure_ui.show_shop()])
				plan.append([f + 16, func(): ui.adventure_ui._on_buy(0)])
				f += 60
	last = f + 4

func _process(_delta):
	frames += 1
	if frames == 2:
		ui.profile["settings"]["effects"] = "full"
		ui.apply_settings()
		_build_plan()
		Engine.time_scale = SLOW
		t0 = Time.get_ticks_msec()
	for step in plan:
		if step[0] == frames:
			step[1].call()
	if frames >= 4 and frames <= last:
		shots.append(root.get_texture().get_image())
		times.append(int((Time.get_ticks_msec() - t0) * SLOW))
	if frames == last:
		var lines = []
		for i in range(shots.size()):
			shots[i].save_png("%s/f%04d.png" % [out, i])
			lines.append(str(times[i]))
		var file = FileAccess.open(out + "/frames.txt", FileAccess.WRITE)
		file.store_string("\n".join(lines))
		file.close()
		print("MENU FX ", MenuFxPlayed())
		quit()
	return false

func MenuFxPlayed():
	return load("res://src/ui/menu_fx.gd").played
