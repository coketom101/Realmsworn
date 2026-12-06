extends SceneTree
# Dev tool: the shop's card removal tray with the pointer over a card (its REMOVE mark).
# xvfb-run -a godot --path . --audio-driver Dummy -s tools/removal_hover_shot.gd -- out.png [WxH]
var ui
var frames = 0
var out = "user://removal.png"

func _initialize():
	var args = OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	var view = Vector2i(1433, 800)
	if args.size() > 1 and "x" in args[1]:
		view = Vector2i(int(args[1].get_slice("x", 0)), int(args[1].get_slice("x", 1)))
	DisplayServer.window_set_size(view)
	root.content_scale_size = view
	load("res://src/ui/card_widget.gd").art_budget_usec = 0
	ui = load("res://src/ui/main.gd").new()
	ui.save_root = "user://shot_profiles"
	ui.size = Vector2(view)
	root.add_child(ui)

func _process(_delta):
	frames += 1
	if frames == 2:
		ui.screenshot_setup("shop")
	if frames == 20:
		var sc = ui.screen_root.find_children("ShopScroll", "", true, false)[-1]
		sc.scroll_vertical = 100000
	if frames == 30:
		var cards = ui.screen_root.find_children("*", "Button", true, false).filter(func(c): return c.has_meta("remove_card") and not c.disabled and c.is_visible_in_tree())
		if cards.size() > 2:
			var at = cards[2].get_global_rect().get_center()
			var ev = InputEventMouseMotion.new()
			ev.position = at
			ev.global_position = at
			Input.warp_mouse(at)
			root.push_input(ev)
	if frames == 45:
		root.get_texture().get_image().save_png(out)
		quit()
	return false
