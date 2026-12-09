extends SceneTree
# Dev tool: do your pet and Posy stay where they stand through a battle? (Thomas, 2.6: "pets and posy keep moving",
# during the mulligan too.) Starts a battle with a pet and Girlfriend mode on, toggles swaps in the opening hand,
# keeps it, then plays a few rounds (both sides by bot), and records where both stand after every redraw.
#   xvfb-run -a godot --path . --audio-driver Dummy -s tools/rider_track.gd -- [WxH] [phone] [shot=<png>]
# Prints one line per spot each took, and "rider track: N failures" (a failure = a rider moved once the battle began).
const TouchInput = preload("res://src/ui/touch_input.gd")
const AIPlayer = preload("res://src/ai/ai_player.gd")

var ui
var frames = 0
var step = 0
var wait_until = 0
var seen = {"BattlePet": [], "Cheerleader": []}
var moves = 0

func _initialize():
	var args = OS.get_cmdline_user_args()
	var view = Vector2i(1920, 1080)
	for a in args:
		if "x" in a and a.get_slice("x", 0).is_valid_int():
			view = Vector2i(int(a.get_slice("x", 0)), int(a.get_slice("x", 1)))
	DisplayServer.window_set_size(view)
	root.size = view
	if args.has("phone"):
		TouchInput.force = true
		TouchInput.force_phone = true
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		root.content_scale_size = TouchInput.layout_size(view)
	else:
		root.content_scale_size = view
	ui = load("res://src/ui/main.tscn").instantiate()
	ui.save_root = "user://rider_track"
	root.add_child(ui)

func _note(label):
	for n in seen:
		var f = ui.find_child(n, true, false)
		if f == null or not f.is_visible_in_tree():
			continue   # out of sight (before its spot is taken) is not a move
		var r = f.get_global_rect()
		var key = str(r.position.round()) + " " + str(r.size.round())
		if seen[n].is_empty() or seen[n][-1][0] != key:
			seen[n].append([key, label])

func _process(_delta):
	frames += 1
	if frames > 3 and ui.screen == "combat":
		_note("step %d" % step)
	if frames < wait_until:
		return false
	wait_until = frames + 8
	var args = OS.get_cmdline_user_args()
	match step:
		0:
			ui.profile["settings"]["girlfriend_mode"] = true
			ui.profile["settings"]["ui_layout"] = "phone" if args.has("phone") else "pc"
			ui.profile["settings"]["touch_layout"] = "on" if args.has("phone") else "off"
			ui.profile["settings"]["enemy_pace"] = "instant"
			ui.apply_settings()
			if ui.cosmetics() != null:
				ui.cosmetics().equip("pet_pebble")
			ui.start_game("base:enc_hours", 21)
		1, 2, 3, 4:
			ui.use_hand_card(step % 3)   # mark and unmark cards to swap: the page redraws each time
			ui._refresh()
		5:
			ui._on_confirm_mulligan()
		_:
			if ui.game == null or ui.game.phase == "over" or step > 60:
				_finish()
				return false
			if ui.game.priority == ui.ME:
				var bot = AIPlayer.new("midrange")
				var a = bot.choose(ui.game, ui.ME)
				ui._do(a)
				moves += 1
	step += 1
	return false

func _finish():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("shot="):
			root.get_texture().get_image().save_png(a.substr(5))
	var r = load("res://src/ui/free_spot.gd").reserved(ui)
	print("hand strip kept free: %s" % str(r))
	var failures = 0
	for n in seen:
		print("%s: %d spot(s)" % [n, seen[n].size()])
		for s in seen[n]:
			print("   %s  (%s)" % [s[1], s[0]])
		# the first spot is taken when it first shows; any later one is a jump
		if seen[n].is_empty():
			print("   never shown")
			failures += 1
		if seen[n].size() > 1:
			failures += seen[n].size() - 1
	print("moves played: %d" % moves)
	print("rider track: %d failures" % failures)
	quit(1 if failures > 0 else 0)
