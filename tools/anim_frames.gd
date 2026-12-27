extends SceneTree
# Dev tool: records the battle animations as numbered PNG frames.
#   xvfb-run -a godot --path . --audio-driver Dummy -s tools/anim_frames.gd -- <out dir> [effects] [level_up|juice|volley|effects|ability|boss|boss_late|last_stand|enemy_play|overkill|weight|reward_take|heavy_death|flow|mulligan|giant|monster|tide]
# Sets up the "fx_combat" scenario, then plays a combat, a spell and a summon (main.fx_demo_step), capturing
# frames in slowed time. frames.txt lists each frame's game-time in ms, for building a GIF at true speed.
# Extra words after the scenario: speed=2x|3x (battle speed), phone (the phone layout on a 2400x1080 touch screen),
# wide (a 1920x1080 PC window, normal battle board).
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
var battle_speed = "1x"
var phone = false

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
		last = 270
	if args.size() > 2 and args[2] == "juice":
		# the bigger moments: buff, keyword and Frostbite bolts, a combo, then a double kill and the finishing blow
		scenario = "fx_juice"
		triggers = {12: 7, 45: 8, 80: 9, 120: 10, 135: 11}
		last = 330
	if args.size() > 2 and args[2] == "volley":
		# a Volley's blades flying into the enemy Nexus, then a spell's bolts to every enemy
		scenario = "fx_juice"
		triggers = {12: 12, 90: 13, 170: 14}
		last = 260
	if args.size() > 2 and args[2] == "effects":
		# a recall, a deck burn and a discard, then a seize and an Invert (each flying from your unit)
		scenario = "fx_juice"
		triggers = {12: 15, 60: 16, 120: 17}
		last = 200
	if args.size() > 2 and args[2] == "ability":
		# a unit's ability hits the enemy Nexus and an enemy unit (bolts from the unit), twice
		scenario = "fx_juice"
		triggers = {12: 27, 90: 27}
		last = 170
	if args.size() > 2 and args[2] == "keywords":
		# keyword sigils (keyword_sigils.gd): a unit lands with its keywords and steals a card, another deals damage
		# as it lands, then a keyword gained, one taken away, three keyword abilities and a taxed hand
		scenario = "fx_juice"
		triggers = {12: 28, 90: 29, 170: 30}
		last = 270
	if args.size() > 2 and args[2] == "buffs":
		# buffs you can follow (buff_fx.gd): every ally lit up in turn, then an Everywhere buff and a deck shuffle
		scenario = "fx_juice"
		triggers = {12: 31, 100: 32}
		last = 230
	if args.size() > 2 and args[2] == "flow":
		# the in-between moments (flow_fx.gd): a landmark ticks and runs out, equipment snaps on and is Forged, a
		# transform, the enemy draws, a new round (token crossing, new gem), burned and discarded cards, a Nexus heal
		scenario = "fx_juice"
		triggers = {12: 40, 60: 41, 110: 42, 160: 43, 205: 44, 250: 45, 290: 46, 345: 47, 420: 48}
		last = 480
	if args.size() > 2 and args[2] == "mulligan":
		# the opening hand: two cards swapped fly back into the deck, two new ones fly in
		scenario = "fx_juice"
		triggers = {12: 49}
		last = 100
	if args.size() > 2 and args[2] == "boss":
		# a boss stop: the VS intro with the boss's painted entrance, then the boss crossing into its next phase
		scenario = "boss_phase"
		triggers = {}
		last = 220
	if args.size() > 2 and args[2] == "boss_late":
		# the same boss fight, crossing into its second phase once the VS intro has gone: the SECOND PHASE banner
		scenario = "boss_phase_late"
		triggers = {170: 30}
		last = 320
	if args.size() > 2 and args[2] == "boss_falls":
		# the attack that beats the final boss, and the ending it gets (src/ui/drama/boss_fall.gd)
		scenario = "boss_falls"
		triggers = {170: 63}
		last = 400
	if args.size() > 2 and args[2] == "ultimate":
		# your Ultimate (cut-in, then what it does), and the third card of a chain
		scenario = "heroics_ready"
		triggers = {12: 50, 120: 51}
		last = 190
	if args.size() > 2 and args[2] == "team":
		# a Team Ultimate: the two champions come together, then what they do
		scenario = "team_ready"
		triggers = {12: 50}
		last = 170
	if args.size() > 2 and args[2] == "guard":
		# a boss's guard: your Ultimate takes the last pips and breaks it
		scenario = "guard_last"
		triggers = {12: 50}
		last = 130
	if args.size() > 2 and args[2] == "last_stand":
		# the blow that would lose the battle, the final round it starts instead, and the attack that wins it
		scenario = "last_stand_falls"
		triggers = {12: 62, 110: 63}
		last = 230
	if args.size() > 2 and args[2] == "top_up":
		# your last card is drawn and ten cards of the starting deck fly back into the pile
		scenario = "deck_top_up"
		triggers = {12: 65}
		last = 100
	if args.size() > 2 and args[2] == "tide":
		# a comeback goal (src/ui/tide_ui.gd) appears, then an attack does it
		scenario = "tide_goal"
		triggers = {20: 64}
		last = 60
	if args.size() > 2 and args[2] == "monster":
		# a wild monster arrives, attacks both sides, is hunted by you and falls to your attack
		scenario = "monster_coming"
		triggers = {12: 56, 60: 56, 115: 56, 175: 55, 180: 57, 186: 53, 204: 54}
		last = 270
	if args.size() > 2 and args[2] in ["giant", "giant_fall"]:
		# a giant boss: you take aim at a part and your attack breaks it off (giant_fall: its last one, and it topples)
		scenario = "giant_breaks" if args[2] == "giant" else "giant_fall"
		triggers = {12: 52, 40: 53, 62: 54}
		last = 165
	if args.size() > 2 and args[2].begins_with("mission_"):
		# a battle with a mission: mission_escort (the caravan is struck), mission_gate (planks break, then the last ones)
		scenario = args[2]
		triggers = {60: 60, 130: 61} if scenario == "mission_gate" else {60: 60}
		last = 220 if scenario == "mission_gate" else 170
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
	for a in args:
		if a.begins_with("speed="):
			battle_speed = a.substr(6)
		if a == "phone":
			phone = true
		if a == "wide":
			wide = true
	DirAccess.make_dir_recursive_absolute(out)
	if phone:
		var TouchInput = load("res://src/ui/touch_input.gd")
		TouchInput.force = true
		TouchInput.force_phone = true
		var view = Vector2i(2400, 1080)
		DisplayServer.window_set_size(view)
		root.size = view
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		root.content_scale_size = TouchInput.layout_size(view)
		ui = load("res://src/ui/main.tscn").instantiate()
	elif wide:
		DisplayServer.window_set_size(Vector2i(1920, 1080))
		root.size = Vector2i(1920, 1080)
		ui = load("res://src/ui/main.tscn").instantiate()
	else:
		ui = load("res://src/ui/main.gd").new()
		ui.size = Vector2(1280, 800)
	ui.save_root = "user://shot_profiles"
	root.add_child(ui)

var wide = false

func _process(_delta):
	frames += 1
	if frames == 2:
		ui.profile["settings"]["effects"] = effects
		ui.profile["settings"]["battle_speed"] = battle_speed
		ui.screenshot_setup(scenario)
		ui.apply_settings()
		if (phone or wide) and ui.game != null:
			if phone:
				ui.game.sandbox = false   # a normal battle: the phone board
			ui.show_tools = false
			ui.fit_canvas()
			ui._refresh()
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
		ui.profile["settings"]["battle_speed"] = "1x"
		quit()
	return false
