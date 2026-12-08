extends SceneTree
# Dev tool: records Annis Blackmere's Distorted copies in a real battle screen as PNG frames (+ frames.txt with
# each frame's game time in ms and steps.txt with the frame each step starts on), for a clip with captions.
#   xvfb-run -a godot --path . --audio-driver Dummy -s tools/annis_clip.gd -- <out dir>
# Steps: Annis is played (a copy of the strongest enemy follower attacks it), Black Water turns your follower into
# a copy, Mere Changeling becomes a copy, then an enemy attacks and Annis copies the attacker.
const SLOW = 0.25
const X = "expansion1:"
var ui
var frames = 0
var out = "user://annis_clip"
var shots = []
var times = []
var steps = []
var t0 = 0
var triggers = {20: 1, 170: 2, 310: 3, 450: 4, 560: 5}
var last = 700

func _initialize():
	load("res://src/ui/card_widget.gd").art_budget_usec = 0
	var args = OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	ui = load("res://src/ui/main.gd").new()
	ui.size = Vector2(1280, 800)
	ui.save_root = "user://shot_profiles"
	root.add_child(ui)

func _setup():
	ui.profile["settings"]["effects"] = "full"
	ui.profile["settings"]["enemy_pace"] = "instant"
	ui.apply_settings()
	ui.start_game("base:enc_hours", 21)
	ui._on_confirm_mulligan()
	var g = ui.game
	for p in range(2):
		g.players[p]["board"] = []
		g.players[p]["hand"] = []
		g.players[p]["gems"] = 10
		g.players[p]["mana"] = 10
	g.summon(0, "base:recruit")
	for id in ["base:troll", "base:duelist", "base:brute"]:
		var u = g.summon(1, id)
		u["health"] = int(u["health"]) + 10   # tough enough to live through the copies, so the attack step has an attacker
	g.events.clear()
	g.phase = "main"
	g.priority = 0
	g.players[0]["attack_token"] = true   # the enemy only attacks in step 4
	g.players[1]["attack_token"] = false
	g.players[1]["deck"] = []
	g.attacking_player = -1
	ui.show_tools = false
	ui._refresh()

func _play(id, target = -1):
	var g = ui.game
	g.players[0]["hand"] = [id]
	g.players[0]["mana"] = 10
	g.players[1]["hand"] = []   # the enemy only watches here
	g.players[1]["attack_token"] = false
	g.priority = 0
	ui._do({"type": "play", "player": 0, "index": 0, "target": target})

func _step(n):
	var g = ui.game
	steps.append([n, shots.size()])
	match n:
		1:
			_play(X + "annis")
		2:
			var mine = g.players[0]["board"].filter(func(u): return u["card"] == "base:recruit")
			_play(X + "black_water", mine[0]["uid"] if not mine.is_empty() else -1)
		3:
			_play(X + "mere_changeling")
		4:
			# the enemy attacks with its strongest unit: Annis copies it, and the copy attacks it
			var foe = g.players[1]["board"]
			if foe.is_empty():
				return
			var best = foe[0]
			for u in foe:
				if int(u["power"]) > int(best["power"]):
					best = u
			g.phase = "main"
			g.attacking_player = -1
			g.players[1]["attack_token"] = true
			g.priority = 1
			g.apply({"type": "attack", "player": 1, "attackers": [{"attacker": best["uid"]}]})
			g._resolve_events()
			ui._refresh()
		5:
			# let the attack play out: no blocks
			if g.phase == "block":
				g.apply({"type": "block", "player": 0, "blocks": {}})
			ui._refresh()
			for i in range(4):
				if g.priority == 0 and g.phase != "over" and not g.stack.is_empty():
					ui._do({"type": "pass", "player": 0})

func _process(_delta):
	frames += 1
	if frames == 3:
		_setup()
		Engine.time_scale = SLOW
		t0 = Time.get_ticks_msec()
	if triggers.has(frames):
		_step(triggers[frames])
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
		var s = FileAccess.open(out + "/steps.txt", FileAccess.WRITE)
		for st in steps:
			s.store_line("%d %d" % st)
		s.close()
		print("BOARD0 ", ui.game.players[0]["board"].map(func(u): return u["card"]))
		print("BOARD1 ", ui.game.players[1]["board"].map(func(u): return u["card"]))
		print("PHASE ", ui.game.phase, " ERR ", ui.game.error)
		quit()
	return false
