extends SceneTree
# Dev tool: concept C of the light 3D board (src/ui/board3d.gd), as a short scripted clip over a real battle:
# the hand held as 3D cards, one lifted and played onto the table, a card drawn from the deck with a flip, and an
# attacker lunging at its blocker, all lit by one lamp with real shadows falling on the 2D table.
#   xvfb-run -a godot --path . --audio-driver Dummy --fixed-fps 30 -s tools/board3d_demo.gd -- [width height] [touch phone] [frames=<dir>] [perf] [still=<sec>]
# frames=<dir> saves every frame as a JPEG (ffmpeg -framerate 30 -i <dir>/f%04d.jpg out.mp4); perf prints frame
# times and draw calls with and without the 3D layer; still=<sec> saves one picture at that moment and quits.
const TouchInput = preload("res://src/ui/touch_input.gd")
const Board3D = preload("res://src/ui/board3d.gd")
var ui
var frames = 0
var view = Vector2i(1920, 1080)
var frames_dir = ""
var still_at = -1.0
var perf = false
var phone = false
var b3 = null
var hand = []       # [{node, rest_pos, rest_h, rot_z}]
var attacker = null # {node, widget, home, foe}
var drawn = null
var play_to = Vector2.ZERO
var t0 = -1
var t = 0.0
const LENGTH = 6.6
var times = []
var times_flat = []
var sides = []
var no3d = false   # perf: the same battle with the 2D hand (the baseline)
var draws = []
var last_us = 0

func _initialize():
	var args = OS.get_cmdline_user_args()
	if args.size() > 1 and args[0].is_valid_int():
		view = Vector2i(int(args[0]), int(args[1]))
	var touch = "touch" in args
	phone = "phone" in args
	perf = "perf" in args
	no3d = "no3d" in args
	if perf:
		Engine.max_fps = 0
	for a in args:
		if a.begins_with("frames="):
			frames_dir = a.get_slice("=", 1)
			DirAccess.make_dir_recursive_absolute(frames_dir)
		elif a.begins_with("still="):
			still_at = float(a.get_slice("=", 1))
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
	ui.profile["settings"]["board_style"] = "flat"
	if phone:
		ui.profile["settings"]["ui_layout"] = "phone"
	ui.apply_settings()
	ui.profile["settings"]["enemy_pace"] = "instant"
	ui.start_game("base:enc_hours", 21)
	ui._on_confirm_mulligan()
	var gm = ui.game
	for p in range(2):
		gm.players[p]["board"] = []
		gm.players[p]["hand"] = gm.players[p]["hand"].slice(0, 4)
	var mine = []
	var theirs = []
	for id in ["base:rhoswen_2", "base:knight_errant", "base:veyra_3", "base:kael"]:
		mine.append(gm.summon(0, id))
	for id in ["base:varek_3", "base:troll", "base:prototype_seven", "base:brute"]:
		theirs.append(gm.summon(1, id))
	gm.events.clear()
	gm.phase = "main"
	gm.stack.clear()
	gm.priority = 0
	gm.attacking_player = -1
	gm.players[0]["attack_token"] = true
	gm.apply({"type": "attack", "player": 0, "attackers": [{"attacker": mine[0]["uid"]}, {"attacker": mine[2]["uid"]}]})
	gm.apply({"type": "block", "player": 1, "blocks": {mine[0]["uid"]: theirs[0]["uid"], mine[2]["uid"]: theirs[2]["uid"]}})
	ui._refresh()
	return [mine, theirs]

func _build(sides):
	var mine = sides[0]
	var theirs = sides[1]
	b3 = Board3D.new()
	ui.add_child(b3)
	b3.setup(ui, view, not phone)
	var back_tex = b3.face({"back": true}, Vector2(134, 188))
	# the hand: each card where the 2D hand drew it, raised a little and fanned
	var n = ui.hand_widgets.size()
	for i in range(n):
		var w = ui.hand_widgets[i]
		var r = w.get_global_rect()
		var node = b3.card(b3.face(w.info, r.size), r.size, back_tex)
		var mid = (n - 1) / 2.0
		hand.append({"node": node, "pos": r.get_center() + Vector2(0, -26 + abs(i - mid) * 7.0), "h": 70.0 + i * 4.0,
			"rz": -(i - mid) * 0.09, "size": r.size})
	ui.hand_holder.modulate.a = 0.0
	# where the played card lands: the free end of your back row
	var row = ui.board_rows[ui.ME].get_global_rect()
	var last = 0.0
	for uid in ui.unit_widgets:
		var ur = ui.unit_widgets[uid].get_global_rect()
		if row.encloses(ur.grow(-4)):
			last = max(last, ur.end.x)
	play_to = Vector2(last + 70.0, row.get_center().y)
	# the card that will be drawn: the top of your deck, face down on the deck pile
	var deck = ui.game.players[ui.ME]["deck"]
	var did = deck[0] if typeof(deck[0]) == TYPE_STRING else str(deck[0].get("card", deck[0]))
	var pile = ui.deck_piles[ui.ME].get_global_rect()
	drawn = {"node": b3.card(b3.face(ui._card_info(did), Vector2(134, 188)), Vector2(134, 188), back_tex),
		"from": pile.get_center()}
	# the attacker: Rhoswen in the lane, lunging at her blocker
	var aw = ui.unit_widgets[mine[0]["uid"]]
	var fw = ui.unit_widgets[theirs[0]["uid"]]
	var ar = aw.get_global_rect()
	# (the fighting pair may be mid-way through its focus zoom: use the card's own size, not its drawn rect)
	attacker = {"node": b3.card(b3.face(aw.info, aw.size, 2.0, true), aw.size, null), "widget": aw, "home": ar.get_center(),
		"foe": fw.get_global_rect().get_center(), "size": aw.size}
	_pose(0.0)

static func ease_io(x):
	x = clamp(x, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)

static func seg(time, a, b):
	return clamp((time - a) / (b - a), 0.0, 1.0)

func _place(node, p: Vector2, h: float, rx = 0.0, ry = 0.0, rz = 0.0, s = 1.0):
	node.position = Board3D.at(p, h)
	node.rotation = Vector3(rx, ry, rz)
	node.scale = Vector3(s, s, s)

func _pose(time):
	var k = 3   # the card that gets played (Gate Shieldbearer, the unit in hand)
	k = min(k, hand.size() - 1)
	for i in range(hand.size()):
		var c = hand[i]
		var bob = sin(time * 1.7 + i) * 2.0
		var p = c["pos"] + Vector2(0, bob)
		var h = c["h"]
		var rx = -0.22   # held leaning back
		var ry = 0.0
		var rz = c["rz"]
		var s = 1.0
		if i == k:
			# hover: rises towards you, straightens and turns a little after the pointer (the lamp slides over the face)
			var u = ease_io(seg(time, 0.6, 1.0))
			p = p.lerp(c["pos"] + Vector2(0, -130), u)
			h = lerp(h, 230.0, u)
			rx = lerp(rx, 0.0, u)
			rz = lerp(rz, 0.0, u)
			ry = sin(seg(time, 0.6, 1.9) * TAU) * 0.28 * u
			rx += cos(seg(time, 0.6, 1.9) * TAU) * 0.12 * u - 0.12 * u
			# play: an arc onto the table, turning flat and shrinking to a board card, a little bounce
			var v = seg(time, 1.9, 2.55)
			if v > 0.0:
				var e = ease_io(v)
				var from = c["pos"] + Vector2(0, -130)
				p = from.lerp(play_to, e)
				h = lerp(230.0, 0.0, e) + sin(PI * e) * 120.0
				rx = lerp(0.0, 0.0, e)
				ry = sin(PI * e) * -0.5
				rz = sin(PI * e) * 0.35
				s = lerp(1.0, 0.72, e)
			var land = seg(time, 2.55, 2.85)
			if land > 0.0:
				p = play_to
				h = sin(PI * land) * 10.0 * (1.0 - land)
				ry = 0.0
				rz = 0.0
				s = 0.72
		_place(c["node"], p, h, rx, ry, rz, s)
	# the draw: from the deck, face down, flipping over in flight into the free place in the hand
	var dn = drawn["node"]
	var d = seg(time, 2.9, 3.7)
	if d <= 0.0:
		dn.visible = false
	else:
		dn.visible = true
		var e = ease_io(d)
		var to = hand[k]["pos"]
		var p2 = drawn["from"].lerp(to, e)
		var h2 = lerp(5.0, hand[k]["h"], e) + sin(PI * e) * 160.0
		_place(dn, p2, h2, lerp(0.0, -0.22, e), lerp(PI, 0.0, ease_io(seg(time, 3.0, 3.55))), lerp(0.4, hand[k]["rz"], e))
	# the attack: wind up (rise, lean back), strike (lunge, lean in), the hit (camera kick), back down
	var an = attacker["node"]
	var w = attacker["widget"]
	var home = attacker["home"]
	var foe = attacker["foe"]
	var strike = foe + Vector2(0, attacker["size"].y * 0.62)
	var ap = home
	var ah = 0.0
	var arx = 0.0
	var a1 = ease_io(seg(time, 3.9, 4.25))
	var a2 = seg(time, 4.25, 4.42)
	var a3 = ease_io(seg(time, 4.5, 5.0))
	ap = home + Vector2(0, 18) * a1
	ah = 90.0 * a1
	arx = 0.35 * a1
	if a2 > 0.0:
		var e2 = a2 * a2
		ap = (home + Vector2(0, 18)).lerp(strike, e2)
		ah = lerp(90.0, 35.0, e2)
		arx = lerp(0.35, -0.45, e2)
	if a3 > 0.0:
		ap = strike.lerp(home, a3)
		ah = lerp(35.0, 0.0, a3) + sin(PI * a3) * 30.0
		arx = lerp(-0.45, 0.0, a3)
	_place(an, ap, ah, arx, 0.0, 0.0)
	var in_motion = time > 3.85 and time < 5.05
	an.visible = in_motion
	w.modulate.a = 0.0 if in_motion else 1.0
	# the hit: the camera and the page shake together, fading out
	var hit = seg(time, 4.42, 4.8)
	var shake = Vector2.ZERO
	if hit > 0.0 and hit < 1.0:
		shake = Vector2(sin(hit * 47.0), cos(hit * 39.0)) * 9.0 * (1.0 - hit)
	b3.kick(shake)
	BattleFxShift.call(shake)

var BattleFxShift = func(by):
	load("res://src/ui/battle_fx.gd").shift_page(ui.screen_root, "quake", by.round())

func _process(delta):
	frames += 1
	if frames == 2:
		sides = _setup()
	if frames == 8 and not no3d:
		_build(sides)   # after the containers have laid the battle out (rects are real)
	if frames < 12:
		return false
	if t0 < 0:
		t0 = Time.get_ticks_usec()
	if not no3d:
		_pose(fmod(t, LENGTH) if perf else t)
	if frames_dir != "" and still_at < 0.0:
		root.get_texture().get_image().save_jpg("%s/f%04d.jpg" % [frames_dir, frames - 12], 0.9)
	if still_at >= 0.0 and t >= still_at:
		root.get_texture().get_image().save_png(frames_dir + "/still.png" if frames_dir != "" else "user://board3d.png")
		quit()
	if perf:
		var now = Time.get_ticks_usec()
		if last_us > 0:
			times.append((now - last_us) / 1000.0)
			draws.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		last_us = now
	t += 1.0 / 30.0 if frames_dir != "" or still_at >= 0.0 else delta
	if (t > LENGTH and not perf) or (perf and times.size() >= 240):
		if perf:
			var ts = times.duplicate()
			ts.sort()
			var avg = 0.0
			for x in ts:
				avg += x
			avg /= max(1, ts.size())
			draws.sort()
			print("PERF board=%s view=%dx%d avg %.2f ms  p90 %.2f ms  draw calls median %d max %d  video mem %.1f MB" % ["flat" if no3d else "3d",
				view.x, view.y, avg, ts[int(ts.size() * 0.9)], draws[draws.size() / 2], draws[-1],
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0])
		quit()
	return false
