extends SceneTree
# Dev tool: the battle board with Spots and Rugs (The Forgotten One; src/ui/spot_marks.gd). Juleth and Jarek on your
# side, marks waiting on both back rows, units standing on marks, and (with hover) the panel and thread of one mark.
# xvfb-run -a godot --path . --audio-driver Dummy -s tools/spot_marks_shot.gd -- <out.png> [WxH] [phone] [hover|hover_champ] [all]
#   video=<dir>: also save frames 20-116 (every 2nd) as <dir>/f_<n>.png for a clip
#   all: every Spot waiting on the enemy board and every Rug on yours (each mark's own look, spot_effects.gd)
var ui
var frames = 0
var out = "user://spot_marks.png"
const X = "forgotten:"

func _initialize():
	var args = OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	var view = Vector2i(1920, 1080)
	if args.size() > 1 and "x" in args[1]:
		view = Vector2i(int(args[1].get_slice("x", 0)), int(args[1].get_slice("x", 1)))
	var TouchInput = load("res://src/ui/touch_input.gd")
	DisplayServer.window_set_size(view)
	root.size = view
	if args.has("phone"):
		TouchInput.force = true
		TouchInput.force_phone = true
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		root.content_scale_size = TouchInput.layout_size(view)
	else:
		root.content_scale_size = view
	load("res://src/ui/card_widget.gd").art_budget_usec = 0
	ui = load("res://src/ui/main.tscn").instantiate()
	ui.save_root = "user://spot_marks_profiles"
	root.add_child(ui)

func _process(_delta):
	frames += 1
	var args = OS.get_cmdline_user_args()
	if frames == 2:
		ui.profile["settings"]["ui_layout"] = "phone" if args.has("phone") else "pc"
		ui.profile["settings"]["touch_layout"] = "on" if args.has("phone") else "off"
		ui.profile["settings"]["enemy_pace"] = "instant"
		ui.apply_settings()
		ui.start_game("base:enc_hours", 7)
		ui._on_confirm_mulligan()
	if frames == 6:
		var gm = ui.game
		for p in range(2):
			gm.players[p]["board"].clear()
			gm.players[p]["landmarks"].clear()
			gm.players[p]["spots"] = []
		gm.phase = "main"
		gm.stack.clear()
		gm.priority = ui.ME
		var me = ui.ME
		var foe = ui.FOE
		if args.has("all"):
			_put(gm, me, X + "jarek")
			_put(gm, foe, "base:recruit")
			gm.players[0]["spots"] = []
			gm.players[1]["spots"] = []
			var pos = 1
			for kw in ["wet_floor", "bleach", "polish", "dust_sheet", "tidy_away"]:
				gm.mark_spot(me, foe, pos, X + kw)
				pos += 1
			pos = 1
			for kw in ["underlay", "thick_pile", "doormat", "hearth_rug"]:
				gm.mark_spot(me, me, pos, X + kw)
				pos += 1
			ui._refresh()
			return false
		_put(gm, me, X + "juleth")
		_put(gm, me, X + "jarek")
		_put(gm, me, "base:recruit")
		_put(gm, foe, "base:recruit")
		_put(gm, foe, "base:recruit")
		gm.players[0]["spots"] = []
		gm.players[1]["spots"] = []
		gm.mark_spot(me, foe, 1, X + "bleach")        # under a standing enemy: springs now
		gm.mark_spot(me, foe, 2, X + "wet_floor")     # the enemy's next position
		gm.mark_spot(me, foe, 4, X + "polish", true)  # two along, kept
		gm.mark_spot(me, me, 2, X + "hearth_rug")     # under my recruit
		gm.mark_spot(me, me, 3, X + "underlay")       # my next position
		ui._refresh()
	if frames == 14 and (args.has("hover") or args.has("hover_champ")):
		if args.has("hover"):
			var t = ui.board_rows[ui.FOE].find_child("SpotTile_2", false, false)
			if t != null:
				t.mouse_entered.emit()
		else:
			for uid in ui.unit_widgets:
				var u = ui.game.find_unit(uid)
				if u != null and str(u["card"]).begins_with(X + "juleth"):
					ui.unit_widgets[uid].mouse_entered.emit()
	for a in args:
		if a.begins_with("video=") and frames >= 20 and frames <= 116 and frames % 2 == 0:
			root.get_texture().get_image().save_png("%s/f_%03d.png" % [a.substr(6), frames])
	if frames == 40:
		load("res://src/ui/card_widget.gd").finish_art()
	if frames == 44:
		root.get_texture().get_image().save_png(out)
		var video = false
		for a in args:
			video = video or a.begins_with("video=")
		if not video:
			quit()
	if frames == 118:
		quit()
	return false

func _put(gm, p, id):
	var u = gm.summon(p, id)
	gm.events.clear()
	return u
