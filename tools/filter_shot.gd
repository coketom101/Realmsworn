extends SceneTree
# Dev tool: pictures of the browsing screens with their filters (filter bar, search, keyword icons).
#   xvfb-run -a godot --path . --audio-driver Dummy -s tools/filter_shot.gd -- <screen> <out.png> [WxH] [phone|pc] [open] [kw=<id>] [text=<words>]
# Screens: library, decks (a new deck in the editor), codex, codex_relics, run_deck, run_powers, run_items.
# "open" opens the filter panel; kw= and text= set filters first (as a player would by tapping and typing).
var ui
var frames = 0
var screen = "library"
var out = "user://filter_shot.png"
var args = []

func _initialize():
	args = Array(OS.get_cmdline_user_args())
	screen = args[0] if args.size() > 0 else "library"
	if args.size() > 1:
		out = args[1]
	var view = Vector2i(1920, 1080)
	if args.size() > 2 and "x" in args[2]:
		view = Vector2i(int(args[2].get_slice("x", 0)), int(args[2].get_slice("x", 1)))
	DisplayServer.window_set_size(view)
	if args.has("phone"):
		var TouchInput = load("res://src/ui/touch_input.gd")
		TouchInput.force = true
		TouchInput.force_phone = true
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		root.content_scale_size = TouchInput.layout_size(view)
	else:
		root.content_scale_size = view
	root.size = view
	load("res://src/ui/card_widget.gd").art_budget_usec = 0
	ui = load("res://src/ui/main.tscn").instantiate()
	ui.save_root = "user://filter_shot_profiles"
	root.add_child(ui)

func _process(_delta):
	frames += 1
	if frames == 3:
		ui.profile["settings"]["ui_layout"] = "phone" if args.has("phone") else "pc"
		ui.profile["settings"]["touch_layout"] = "on" if args.has("phone") else "off"
		ui.apply_settings()
		_open()
	if frames == 24:
		root.get_texture().get_image().save_png(out)
		quit()
	return false

func _open():
	var kw = ""
	var text = ""
	for a in args:
		if str(a).begins_with("kw="):
			kw = str(a).substr(3)
		elif str(a).begins_with("text="):
			text = str(a).substr(5).replace("_", " ")
	var bar = null
	match screen:
		"library":
			ui.show_cards()
			bar = ui.cards_ui
		"decks":
			ui.show_cards()
			ui.cards_ui.set_tab("decks")
			ui.cards_ui.decks.new_deck()
			bar = ui.cards_ui.decks
		"codex", "codex_relics":
			ui.menus.show_codex()
			if screen == "codex_relics":
				ui.menus.codex_screen.set_kind("relics")
			bar = ui.menus.codex_screen
		"run_deck", "run_powers", "run_items":
			ui.saves.delete_run(ui.PROFILE)
			var adv = ui.db.adventures.keys()[0]
			var champ = ui.db.champions.keys()[0]
			ui.menus.adventure_setup().open(adv, "", champ)
			ui.menus.adventure_setup().embark()
			# a late run: a few rewards' worth of cards and powers
			var pool = ui.db.content_card_ids().filter(func(id): return ui.db.cards[id].get("reward_pool", false))
			for i in range(min(40, pool.size())):
				ui.run.state["deck"].append(pool[i * 7 % pool.size()])
			var pw = ui.db.powers.keys().filter(func(id): return ui.db.powers[id].get("universal", false))
			for i in range(min(16, pw.size())):
				ui.run.state["powers"].append(pw[i * 5 % pw.size()])
			var viewer = ui.open_run_viewer(screen.trim_prefix("run_"))
			bar = viewer
	if bar != null and bar.has_method("filter_shot"):
		bar.filter_shot(text, kw, args.has("open"))
