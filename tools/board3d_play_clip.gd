extends SceneTree
# Dev tool: the Tilted 3D table (Settings > Display "Battle board" = table_3d) played through real input: the
# pointer hovers a hand card (it rises and turns after the pointer), drags a unit onto the table and lets go (it
# lands), then the attack is declared and FIGHT pressed (lunges and hits).
#   xvfb-run -a godot --path . --audio-driver Dummy --fixed-fps 30 -s tools/board3d_play_clip.gd -- [width height] [touch phone] [board=<style>] [frames=<dir>] [perf]
# frames=<dir> saves every frame as a JPEG. perf prints frame times and draw calls (run without --fixed-fps).
const TouchInput = preload("res://src/ui/touch_input.gd")
var ui
var frames = 0
var view = Vector2i(1920, 1080)
var frames_dir = ""
var board = "table_3d"
var touch = false
var phone = false
var perf = false
var f0 = -1
var k = -1          # the hand card played
var card_at = Vector2.ZERO
var drop_at = Vector2.ZERO
var times = []
var draws = []
var last_us = 0
var problems = []
const END = 300

func _initialize():
	var args = OS.get_cmdline_user_args()
	if args.size() > 1 and args[0].is_valid_int():
		view = Vector2i(int(args[0]), int(args[1]))
	for a in args:
		if a.begins_with("board="):
			board = a.get_slice("=", 1)
		elif a.begins_with("frames="):
			frames_dir = a.get_slice("=", 1)
			DirAccess.make_dir_recursive_absolute(frames_dir)
	touch = "touch" in args
	phone = "phone" in args
	perf = "perf" in args
	if perf:
		Engine.max_fps = 0
	TouchInput.force = touch
	load("res://src/ui/card_widget.gd").art_budget_usec = 0
	DisplayServer.window_set_size(view)
	if touch:
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		root.content_scale_size = TouchInput.layout_size(view)
	ui = load("res://src/ui/main.tscn").instantiate()
	ui.save_root = "user://shot_profiles"
	root.add_child(ui)

func _setup():
	ui.profile["settings"]["auto_pass"] = false
	ui.profile["settings"]["board_style"] = board
	if phone:
		ui.profile["settings"]["ui_layout"] = "phone"
	ui.apply_settings()
	ui.profile["settings"]["enemy_pace"] = "instant"
	ui.start_game("base:enc_hours", 21)
	ui._on_confirm_mulligan()
	var gm = ui.game
	for p in range(2):
		gm.players[p]["board"] = []
	var hand = []
	for id in ["base:knight_errant", "base:cinder_bolt", "base:clockwork_colossus", "base:recruit"]:
		if ui.db.cards.has(id):
			hand.append(id)
	gm.players[0]["hand"] = hand
	for id in ["base:rhoswen_2", "base:veyra_3", "base:kael"]:
		var u = gm.summon(0, id)
		u["summoned_round"] = -1
	for id in ["base:varek_3", "base:troll"]:
		gm.summon(1, id)
	gm.players[0]["gems"] = 10
	gm.players[0]["mana"] = 10
	gm.events.clear()
	gm.phase = "main"
	gm.stack.clear()
	gm.priority = 0
	gm.attacking_player = -1
	gm.players[0]["attack_token"] = true
	ui._refresh()

# Canvas point -> window point (the input pipeline maps it back).
func _win(p: Vector2) -> Vector2:
	return root.get_final_transform() * p

func _move(p: Vector2, pressed = false):
	if touch:
		var e = InputEventScreenDrag.new() if pressed else null
		if e == null:
			_mouse_move(p, pressed)
			return
		e.position = _win(p)
		Input.parse_input_event(e)
		return
	_mouse_move(p, pressed)

func _mouse_move(p, pressed):
	var e = InputEventMouseMotion.new()
	e.position = _win(p)
	e.global_position = e.position
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	Input.parse_input_event(e)

func _button(p: Vector2, down: bool):
	if touch:
		var t = InputEventScreenTouch.new()
		t.position = _win(p)
		t.pressed = down
		Input.parse_input_event(t)
		return
	var e = InputEventMouseButton.new()
	e.position = _win(p)
	e.global_position = e.position
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	Input.parse_input_event(e)

func _step(i):
	if i == 0:
		for j in range(ui.hand_widgets.size()):
			var info = ui.hand_widgets[j].info
			if str(info.get("id", "")).ends_with("knight_errant") or str(info.get("card", "")).ends_with("knight_errant"):
				k = j
		if k < 0:
			k = 0
		var w = ui.hand_widgets[k]
		card_at = w.get_global_rect().get_center() + Vector2(0, -w.size.y * 0.25)
		var row = ui.board_rows[ui.ME].get_global_rect()
		drop_at = load("res://src/ui/board_depth.gd").screen_point(load("res://src/ui/board_depth.gd").table_rect(ui), row.get_center()) if ui.get_node_or_null("BoardTilt") != null else row.get_center()
		_move(card_at + Vector2(-260, 60))
	elif i > 0 and i <= 24:
		_move((card_at + Vector2(-260, 60)).lerp(card_at, i / 24.0))   # the pointer comes onto the card
	elif i > 24 and i <= 70:
		var a = (i - 24) / 46.0 * TAU
		var w = ui.hand_widgets[k] if k < ui.hand_widgets.size() else null
		var c = w.get_global_rect().get_center() if is_instance_valid(w) else card_at
		_move(c + Vector2(cos(a) * 45.0, sin(a) * 60.0))   # and circles over it: the card turns after it
	elif i == 72:
		var w = ui.hand_widgets[k]
		card_at = w.get_global_rect().get_center()
		_button(card_at, true)
	elif i > 72 and i <= 100:
		var e = (i - 72) / 28.0
		var p = card_at.lerp(drop_at, e * e * (3.0 - 2.0 * e)) + Vector2(sin(e * PI) * -60.0, 0)
		_move(p, true)
	elif i == 101:
		_button(drop_at, false)
	elif i == 175:
		var att = []
		for u in ui.game.players[ui.ME]["board"]:
			if ui.game.can_be_attacker(u) and att.size() < 3:
				att.append({"attacker": u["uid"]})
		if not att.is_empty():
			ui._do({"type": "attack", "player": ui.ME, "attackers": att})
		if att.is_empty() or ui.game.attacking_player != ui.ME:
			problems.append("attack refused (phase %s, priority %d, token %s, %d attackers)" % [ui.game.phase, ui.game.priority, ui.game.players[ui.ME]["attack_token"], att.size()])
	elif i == 200:
		if ui.game.phase == "combat_response" or ui.game.priority == ui.ME:
			ui._do({"type": "pass", "player": ui.ME})   # FIGHT!

func _process(_delta):
	frames += 1
	if frames == 2:
		_setup()
	if frames < 12:
		return false
	if f0 < 0:
		f0 = frames
	_step(frames - f0)
	if frames_dir != "":
		root.get_texture().get_image().save_jpg("%s/f%04d.jpg" % [frames_dir, frames - f0], 0.9)
	if perf:
		var now = Time.get_ticks_usec()
		if last_us > 0:
			times.append((now - last_us) / 1000.0)
			draws.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		last_us = now
	if frames - f0 == 110:
		var played = ui.game.players[ui.ME]["board"].size() >= 4
		print("PLAYED %s (board %d, hand %d)" % [played, ui.game.players[ui.ME]["board"].size(), ui.game.players[ui.ME]["hand"].size()])
		if not played:
			problems.append("the dragged card was not played")
	if frames - f0 >= END:
		if perf:
			times.sort()
			draws.sort()
			var avg = 0.0
			for x in times:
				avg += x
			print("PERF board=%s view=%dx%d avg %.2f ms p90 %.2f ms draw calls median %d video mem %.1f MB" % [board, view.x, view.y,
				avg / times.size(), times[int(times.size() * 0.9)], draws[draws.size() / 2],
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0])
		print("%d problems %s" % [problems.size(), problems])
		quit()
	return false
