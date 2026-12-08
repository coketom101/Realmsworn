extends SceneTree
# Dev tool: the related-cards and keyword panel (src/ui/ref_peek.gd) on a real screen.
#   xvfb-run -a godot --path . --audio-driver Dummy -s tools/ref_peek_shot.gd -- <out.png> [WxH] [touch] [phone]
#       [scene=<screenshot scenario>] [options=<id,id,...>] [pick=<node name>]
# scene: any screenshot scenario (power_reward, relic_reward, shop, run_viewer_powers, champions...).
# options: the offered ids on a reward screen (power_reward/relic_reward), so the shot shows powers that make cards.
# pick: the control to point at (its node name); else the first control whose panel shows cards (then keywords).
# With touch the panel is opened by a long-press on it, as a finger would.
# scene=battle_inspect: a sandbox battle; the battle hover panel of the first card on the table or in hand that makes
# another card (its related cards stand under its keyword boxes).
const TouchInput = preload("res://src/ui/touch_input.gd")
const CW = preload("res://src/ui/card_widget.gd")
var ui
var frame = 0
var out = "user://ref_peek.png"
var view = Vector2i(1422, 800)
var scene = "power_reward"
var options = []
var pick = ""

func _initialize():
	var args = OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	for a in args:
		if "x" in a and a.get_slice("x", 0).is_valid_int():
			view = Vector2i(int(a.get_slice("x", 0)), int(a.get_slice("x", 1)))
		elif a.begins_with("scene="):
			scene = a.get_slice("=", 1)
		elif a.begins_with("options="):
			options = Array(a.get_slice("=", 1).split(","))
		elif a.begins_with("pick="):
			pick = a.get_slice("=", 1)
		elif a == "phone":
			TouchInput.force_phone = true
			TouchInput.base_height = load("res://src/ui/settings_model.gd").PHONE_HEIGHT
	TouchInput.force = "touch" in args
	DisplayServer.window_set_size(view)
	root.size = view
	if TouchInput.force:
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		root.content_scale_size = TouchInput.layout_size(view)
	load("res://src/ui/card_widget.gd").art_budget_usec = 0
	ui = load("res://src/ui/main.tscn").instantiate()
	ui.save_root = "user://shot_profiles"
	root.add_child(ui)

func _all(n, out_list):
	out_list.append(n)
	for c in n.get_children():
		_all(c, out_list)
	return out_list

func _target() -> Variant:
	var best = null
	var best_score = -1
	for n in _all(ui, []):
		if not (n is Control) or not n.is_visible_in_tree() or n.get_global_rect().size == Vector2.ZERO:
			continue
		if pick != "":
			if str(n.name) == pick:
				return n
			continue
		var src = ui.ref_peek.source_of(n, TouchInput.force)
		if src.is_empty() or src[0] != n:
			continue
		var refs = ui.ref_peek.refs_for(src[1])
		var score = refs["cards"].size() * 10 + refs["keywords"].size()
		if score > best_score:
			best = n
			best_score = score
	return best

func _process(_d) -> bool:
	frame += 1
	if frame == 2:
		ui.screenshot_setup("astra_battle" if scene == "battle_inspect" else scene)
	if frame == 3 and not options.is_empty() and ui.run != null and ui.run.state.has("offer"):
		ui.run.state["offer"]["options"] = options
		ui.show_run()
	if frame == 40 and scene == "battle_inspect":
		for n in _all(ui.screen_root, []):
			if n is CW and n.is_visible_in_tree() and not ui.related_cards(n.info).is_empty():
				print("inspect: ", n.info.get("id", ""), " ", ui.related_cards(n.info))
				root.warp_mouse(n.get_global_rect().get_center())
				n.mouse_entered.emit()
				break
		load("res://src/ui/card_widget.gd").finish_art()
	elif frame == 40:
		var t = _target()
		print("target: ", t.name if t != null else "none")
		if t != null:
			var at = t.get_global_rect().get_center()
			if TouchInput.force:
				ui.touch_input.long_press(t, at)
			else:
				root.warp_mouse(at)
				var src = ui.ref_peek.source_of(t)
				ui.ref_peek.show_for(src[0], src[1])
			print("refs: ", ui.ref_peek.last_refs.get("cards", []), " ", ui.ref_peek.last_refs.get("keywords", []).map(func(e): return e.get("name", "")))
		load("res://src/ui/card_widget.gd").finish_art()
	if frame == 110:
		load("res://src/ui/card_widget.gd").finish_art()
	if frame == 130:
		root.get_texture().get_image().save_png(out)
		print("saved ", out)
		quit()
	return false
