extends SceneTree
# Dev tool: drives a running game with real touch events (as a phone sends them) and checks what happens.
#   xvfb-run -a godot --path . --audio-driver Dummy -s tools/touch_check.gd -- [out dir] [phone]
# Prints one "ok"/"FAIL" line per check and "touch check: N failures"; also saves touch_battle.png,
# touch_settings.png and touch_menu.png (1778x800, the layout size on a 20:9 phone) in the out dir. The headless test suite covers the rules;
# this covers what only a running scene tree does: Godot's touch-to-mouse emulation, hover, taps and long-presses.
const TouchInput = preload("res://src/ui/touch_input.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const VIEW = Vector2i(1778, 800)

var ui
var frame = 0
var step = 0
var wait_until = 0
var failures = 0
var out_dir = "user://"
var card = null
var hand_before = 0
var settle_tries = 0
var tapped = -1

func _initialize():
	var args = OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	TouchInput.force = true
	var phone = args.has("phone")   # the phone layout (pages and the phone board on the 600 canvas), 2400x1080
	if phone:
		if args[0] == "phone":
			out_dir = "user://"
		TouchInput.force_phone = true
		DisplayServer.window_set_size(Vector2i(2400, 1080))
		root.size = Vector2i(2400, 1080)
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		root.content_scale_size = TouchInput.layout_size(Vector2i(2400, 1080))
	else:
		DisplayServer.window_set_size(VIEW)
		root.content_scale_size = VIEW
	ui = load("res://src/ui/main.gd").new()
	ui.save_root = "user://touch_check_profiles"
	if phone:
		ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	else:
		ui.size = Vector2(VIEW)
	root.add_child(ui)

func check(ok, label):
	print(("ok   " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func touch(pos, pressed):
	var e = InputEventScreenTouch.new()
	e.index = 0
	e.position = root.get_final_transform() * pos   # canvas -> window pixels (the same without a content scale)
	e.pressed = pressed
	Input.parse_input_event(e)

# The i-th card of your hand on screen (left to right).
func hand_card(i = 0):
	var cards = []
	for n in _all(ui):
		if n is CardWidget and n.is_visible_in_tree() and n.custom_minimum_size == (ui._board_part().phone_hand_card() if ui.UITheme.phone_battle else Vector2(134, 188)):
			cards.append(n)
	cards.sort_custom(func(a, b): return a.global_position.x < b.global_position.x)
	return cards[i] if i < cards.size() else null

func _all(n, out = []):
	out.append(n)
	for c in n.get_children():
		_all(c, out)
	return out

func shot(name):
	DirAccess.make_dir_recursive_absolute(out_dir)
	root.get_texture().get_image().save_png(out_dir.path_join(name))

var ring_fill = -1.0   # most of the long-press ring seen filled while the finger is held (step 2's wait)

func _process(_delta):
	frame += 1
	if step == 2 and ui.touch_input.ring != null and is_instance_valid(ui.touch_input.ring):
		if ring_fill < 0.6 and ui.touch_input.ring.progress >= 0.6:
			shot("touch_ring.png")
		ring_fill = max(ring_fill, ui.touch_input.ring.progress)
	if frame < wait_until:
		return false
	match step:
		0:
			check(ui.touch_input.enabled, "touch support is on")
			var small = 0
			for n in _all(ui):
				if n is BaseButton and n.is_visible_in_tree() and n.size.y < TouchInput.MIN_BUTTON_H:
					small += 1
			check(small == 0, "every button on the menu is finger-sized (%d too small)" % small)
			ui.profile["settings"]["enemy_pace"] = "instant"
			ui.start_game("base:enc_hours", 21)
			ui._on_confirm_mulligan()
			wait_until = frame + 5
		1:
			card = hand_card()
			# A card drawn at Round Start flies in from the deck (on the left since 2.0 batch 2) and turns over: wait
			# until the hand has settled, or the finger lands on a card that then flies away from under it.
			if card != null and card.get_global_rect().size.x < card.custom_minimum_size.x * 0.95 and settle_tries < 120:
				settle_tries += 1
				wait_until = frame + 2
				return false
			check(card != null, "a hand card is on screen")
			if card == null:
				return _finish()
			hand_before = ui.game.players[ui.ME]["hand"].size()
			touch(card.get_global_rect().get_center(), true)
			wait_until = frame + 45   # ~0.75 s at 60 fps: past LONG_PRESS
		2:
			check(is_instance_valid(ui.inspect_panel) and ui.inspect_panel.visible, "a long-press shows the enlarged card")
			check(ring_fill > 0.3, "a ring fills round the held finger before the long-press opens (filled %.2f)" % ring_fill)
			check(ui.touch_input.ring == null, "the ring is gone once the long-press has opened")
			shot("touch_battle.png")
			touch(card.get_global_rect().get_center(), false)
			wait_until = frame + 3
		3:
			check(ui.touch_input.last_target != null, "the long-press reached a control: %s" % str(ui.touch_input.last_target))
			check(ui.game.players[ui.ME]["hand"].size() == hand_before and ui.selected_hand == -1, "a long-press does not play or select the card")
			# letting go without moving opens the full card view (card_zoom.gd); its Close button shuts it
			check(ui.card_zoom != null and ui.card_zoom.hero_card != null, "letting go opens the full card view")
			shot("touch_card_view.png")
			var close_b = ui.card_zoom.find_child("ZoomClose", true, false) if ui.card_zoom != null else null
			if close_b != null:
				close_b.pressed.emit()
			check(ui.card_zoom == null, "Close shuts the card view")
			# enough mana to play anything, so a tap on the first card must play or select it
			ui.game.players[ui.ME]["mana"] = 10
			ui._refresh()
			wait_until = frame + 5
		4:
			hand_before = ui.game.players[ui.ME]["hand"].size()
			var playable = -1
			for i in range(hand_before):
				if ui.game.can_play(ui.ME, i):
					playable = i
					break
			check(playable >= 0, "a card is playable with 10 mana")
			card = hand_card(max(playable, 0))
			touch(card.get_global_rect().get_center(), true)
			touch(card.get_global_rect().get_center(), false)
			tapped = playable
			wait_until = frame + 5
		5:
			# Since 0.50 a tap on a hand card opens the full card view with PLAY (Settings > Controls); PLAY plays it.
			var go = ui.card_zoom.find_child("ZoomAction", true, false) if ui.card_zoom != null else null
			check(go != null, "a quick tap opens the card with its PLAY button")
			if go != null:
				go.pressed.emit()
			var played = ui.game.players[ui.ME]["hand"].size() < hand_before
			check(ui.card_zoom == null and (played or ui.selected_hand == tapped), "PLAY plays or selects the card (played: %s, selected: %d)" % [played, ui.selected_hand])
			ui.menus.show_settings()
			wait_until = frame + 3
		6:
			shot("touch_settings.png")
			var before = ui.screen
			root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
			wait_until = frame + 3
			check(before != "menu", "settings screen open (%s)" % before)
		7:
			check(ui.screen == "menu", "the back gesture goes back to the menu (now %s)" % ui.screen)
			shot("touch_menu.png")
			if not TouchInput.force_phone:
				return _finish()
			# the phone board's keyword rows and badges (src/ui/effect_badge.gd): full rows of units that carry a lot
			ui.screenshot_setup("phone_crowd")
			wait_until = frame + 30
		8:
			tap_badge(ui.ME, 0)   # (this one has keywords only)
		9:
			check(effect_panel() != null, "a tap on your unit's keyword row lists what is on it")
			check(ui.attack_group.is_empty(), "and does nothing else")
			shot("touch_badge.png")
			tap(ui.unit_widgets[ui.game.players[ui.ME]["board"][4]["uid"]].get_global_rect().get_center())
		10:
			check(effect_panel() == null, "the next tap closes the list")
			check(ui.attack_group.is_empty(), "and does nothing else either")
			tap_badge(ui.FOE, 2)
		11:
			check(effect_panel() != null, "an enemy's badge opens too")
			root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
			wait_until = frame + 5
		12:
			check(effect_panel() == null and ui.screen == "combat", "the back gesture closes the list and nothing more (%s)" % ui.screen)
			tap(ui.unit_widgets[ui.game.players[ui.ME]["board"][0]["uid"]].get_global_rect().get_center())
		13:
			check(effect_panel() == null and ui.attack_group.size() == 1, "a tap on the unit itself still sends it to attack (%d)" % ui.attack_group.size())
			return _finish()
	step += 1
	return false

func tap(at):
	touch(at, true)
	touch(at, false)
	wait_until = frame + 8

func tap_badge(side, i):
	var w = ui.unit_widgets[ui.game.players[side]["board"][i]["uid"]]
	var at = w.badge_rect() if w.badge_rect().size.x > 0.0 else w.keyword_row_rect()
	tap(w.get_global_transform() * at.get_center())

func effect_panel() -> Variant:
	for c in ui.screen_root.get_children():
		if c.has_method("close") and str(c.name).begins_with("EffectPanel") and not c.is_queued_for_deletion():
			return c
	return null

func _finish():
	print("touch check: %d failures" % failures)
	quit(1 if failures > 0 else 0)
	return true
