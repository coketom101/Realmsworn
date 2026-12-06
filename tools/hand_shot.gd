extends SceneTree
# Dev tool: your hand in battle, resting, with a card lifted (hover or a finger on it) and after a tap.
#   xvfb-run -a godot --path . --audio-driver Dummy -s tools/hand_shot.gd -- <out.png> [width height] [touch] [rest|hover|tap] [cards=N]
# rest: the hand as it lies (names on the ribbons); hover: the middle card lifted with the hover panel;
# tap: a tap on the middle card (with the touch layout: the full card view with PLAY).
const TouchInput = preload("res://src/ui/touch_input.gd")
var ui
var frames = 0
var out = "user://hand.png"
var view = Vector2i(1280, 800)
var mode = "rest"
var cards = 6
var spells = false   # "spells": a hand of spells (each speed), equipment and a landmark among units

func _initialize():
	var args = OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	if args.size() > 2 and args[1].is_valid_int():
		view = Vector2i(int(args[1]), int(args[2]))
	var touch = "touch" in args
	for a in ["rest", "hover", "tap"]:
		if a in args:
			mode = a
	spells = "spells" in args
	for a in args:
		if a.begins_with("cards="):
			cards = int(a.get_slice("=", 1))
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
	ui.profile["settings"]["enemy_pace"] = "instant"
	ui.apply_settings()
	ui.start_game("base:enc_hours", 21)
	ui._on_confirm_mulligan()
	var gm = ui.game
	var ids = ["base:spark", "base:knight_errant", "base:bolt", "base:siphon", "base:iron_edge", "base:study", "base:pyre"] if spells else ["base:knight_errant", "base:kael", "base:recruit", "base:clockwork_colossus", "base:last_stand_berserker", "base:troll", "base:brute", "base:duelist", "base:ranger", "base:hessa_3"]
	var hand = []
	for id in ids:
		if ui.db.cards.has(id) and hand.size() < cards:
			hand.append(id)
	for id in gm.players[0]["hand"]:
		if hand.size() < cards:
			hand.append(id)
	gm.players[0]["hand"] = hand
	gm.players[0]["mana"] = 10
	gm.players[0]["gems"] = 10
	gm.phase = "main"
	gm.priority = 0
	ui._refresh()

func _act():
	var mid = int(ui.hand_widgets.size() / 2)
	if mode == "hover":
		var w = ui.hand_widgets[mid]
		root.warp_mouse(w.get_global_rect().get_center() + Vector2(0, 20))   # the pointer stays there, so the card stays lifted
		w.mouse_entered.emit()
	elif mode == "tap":
		ui._on_hand(mid)

func _process(_delta):
	frames += 1
	if frames == 2:
		_setup()
	if frames == 30:
		_act()
	if frames == 40:
		load("res://src/ui/card_widget.gd").finish_art()
	if frames == 50:
		root.get_texture().get_image().save_png(out)
		quit()
	return false
