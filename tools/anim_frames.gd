extends SceneTree
# Dev tool: records the battle animations as numbered PNG frames.
#   xvfb-run -a godot --path . --audio-driver Dummy -s tools/anim_frames.gd -- <out dir> [effects] [level_up|juice|volley|effects|enemy_play|overkill|weight|reward_take|heavy_death]
# Sets up the "fx_combat" scenario, then plays a combat, a spell and a summon (main.fx_demo_step), capturing
# frames in slowed time. frames.txt lists each frame's game-time in ms, for building a GIF at true speed.
const SLOW = 0.25
var ui
var frames = 0
var out = "user://anim"
var shots = []
var times = []
var t0 = 0
var effects = "full"
var triggers = {12: 1, 70: 2, 120: 3}
var last = 170
var scenario = "fx_combat"

func _initialize():
	load("res://src/ui/card_widget.gd").art_budget_usec = 0   # every picture on the first frame
	var args = OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	if args.size() > 1:
		effects = args[1]
	if args.size() > 2 and args[2] == "level_up":
		# branching level-ups: Corvin flips to the Ferryman, then Kael's path choice and his flip
		scenario = "fx_level_up"
		triggers = {12: 4, 90: 5, 110: 6}
		last = 200
	if args.size() > 2 and args[2] == "juice":
		# the bigger moments: buff, keyword and Frostbite bolts, a combo, then a double kill and the finishing blow
		scenario = "fx_juice"
		triggers = {12: 7, 45: 8, 80: 9, 120: 10, 135: 11}
		last = 330
	if args.size() > 2 and args[2] == "volley":
		# a Volley's blades flying into the enemy Nexus, then a spell's bolts to every enemy
		scenario = "fx_juice"
		triggers = {12: 12, 40: 13, 110: 14}
		last = 200
	if args.size() > 2 and args[2] == "effects":
		# a recall, a deck burn and a discard, then a seize and an Invert (each flying from your unit)
		scenario = "fx_juice"
		triggers = {12: 15, 60: 16, 120: 17}
		last = 200
	if args.size() > 2 and args[2] == "enemy_play":
		# the enemy plays a unit: shown big in the middle, then it lands in its row
		triggers = {12: 18}
		last = 110
	if args.size() > 2 and args[2] == "overkill":
		# a huge attacker overkills its blocker: the blocker is thrown off the table
		triggers = {12: 19}
		last = 110
	if args.size() > 2 and args[2] == "weight":
		# card weight: a 1-mana, a 5-mana and a 9-mana unit land, then the enemy's 8-mana unit (card_weight.gd)
		triggers = {12: 20, 50: 21, 100: 22, 175: 23, 290: 24}
		last = 350
	if args.size() > 2 and args[2] == "heavy_death":
		# a light, a heavy and a colossal unit land, then everything on the table dies: the dear ones collapse
		triggers = {12: 20, 50: 22, 125: 23, 230: 26}
		last = 320
	if args.size() > 2 and args[2] == "reward_take":
		# taking a card reward: the chosen card lifts off and flies into the run as the map comes in
		scenario = "reward"
		triggers = {60: 25}
		last = 130
	DirAccess.make_dir_recursive_absolute(out)
	ui = load("res://src/ui/main.gd").new()
	ui.save_root = "user://shot_profiles"
	ui.size = Vector2(1280, 800)
	root.add_child(ui)

func _process(_delta):
	frames += 1
	if frames == 2:
		ui.profile["settings"]["effects"] = effects
		ui.screenshot_setup(scenario)
		Engine.time_scale = SLOW
		t0 = Time.get_ticks_msec()
	if triggers.has(frames):
		ui.fx_demo_step(triggers[frames])
	if frames >= 8 and frames <= last:
		shots.append(root.get_texture().get_image())
		times.append(int((Time.get_ticks_msec() - t0) * SLOW))
	if frames == last:
		var lines = []
		for i in range(shots.size()):
			shots[i].save_png("%s/f%04d.png" % [out, i])
			lines.append(str(times[i]))
		var f = FileAccess.open(out + "/frames.txt", FileAccess.WRITE)
		f.store_string("\n".join(lines))
		f.close()
		ui.profile["settings"]["effects"] = "full"
		quit()
	return false
