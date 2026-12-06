extends SceneTree
# Dev tool: the full card view and living cards on screen.
#   xvfb-run -a godot --path . -s tools/card_zoom_shot.gd -- <scenario> <card> <out.png> [WxH] [frames]
# <scenario> is any tools/screenshot.gd scenario (combat, cards, champions, shop, reward...), shown first.
# <card> is a card id to open in the full card view, "under" to right-click the middle of the first card on the
# screen (the real input path), or "none" to leave the screen as it is (living cards in lists and hands).
# With frames N > 1, N pictures are saved 0.4 s apart (out_0.png, out_1.png...) to see the shine move.
var ui
var frame = 0
var scenario = "combat"
var card = "none"
var out = "user://zoom.png"
var shots = 1
var taken = 0
var opened_at = -1
var next_at = 0.0
var clock = 0.0

func _initialize():
	var args = OS.get_cmdline_user_args()
	scenario = args[0] if args.size() > 0 else "combat"
	card = args[1] if args.size() > 1 else "none"
	out = args[2] if args.size() > 2 else out
	var view = Vector2i(1280, 800)
	if args.size() > 3 and "x" in args[3]:
		view = Vector2i(int(args[3].get_slice("x", 0)), int(args[3].get_slice("x", 1)))
		DisplayServer.window_set_size(view)
		root.content_scale_size = view
	if args.size() > 4:
		shots = max(1, int(args[4]))
	load("res://src/ui/card_widget.gd").art_budget_usec = 0
	ui = load("res://src/ui/main.gd").new()
	ui.save_root = "user://shot_profiles"
	ui.size = Vector2(view)
	root.add_child(ui)

func _process(delta):
	frame += 1
	clock += delta
	if frame == 2:
		ui.screenshot_setup(scenario)
	if frame == 6:
		if card == "under":
			var w = _first_card(ui)
			if w != null:
				var ev = InputEventMouseButton.new()
				ev.button_index = MOUSE_BUTTON_RIGHT
				ev.pressed = true
				ev.position = w.get_global_rect().get_center()
				ui._input(ev)
			print("right-clicked: ", w.info.get("id", "") if w != null else "no card")
		elif card != "none":
			ui.open_card_zoom(ui._card_info(card))
		load("res://src/ui/card_widget.gd").finish_art()
		next_at = clock + 0.3
	if frame > 6 and clock >= next_at and taken < shots:
		var path = out if shots == 1 else out.get_basename() + "_%d.png" % taken
		root.get_texture().get_image().save_png(path)
		if ui.card_zoom != null:
			print("zoom size ", ui.card_zoom.size, " shade ", ui.card_zoom.get_child(0).size, " details ", ui.card_zoom.details.get_parent().size)
		taken += 1
		next_at = clock + 0.4
		if taken >= shots:
			quit()
	return false

func _first_card(n) -> Variant:
	var CardZoom = load("res://src/ui/card_zoom.gd")
	if n is CanvasItem and not n.is_visible_in_tree():
		return null
	if n is Control and n.get_script() == load("res://src/ui/card_widget.gd") and CardZoom.zoomable(ui.db, n.info) and n.size.x > 60:
		return n
	for c in n.get_children():
		var hit = _first_card(c)
		if hit != null:
			return hit
	return null
