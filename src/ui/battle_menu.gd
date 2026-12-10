extends RefCounted
# The battle's corner menu, the way card battlers keep their table clear: one gear button in the top-left
# corner opens a panel holding everything that used to sit in a row of ten buttons across the top (save & quit,
# restart, redo, log, enemy pace, animations, sound). The few controls you reach for mid-battle stay on the bar
# as small round icons: take back, skip the enemy's moves and battle speed. The gear is the screen's Back button,
# so the Android back gesture opens the menu, and inside the menu it closes it again (Resume).
const UITheme = preload("res://src/ui/ui_theme.gd")
const TouchInput = preload("res://src/ui/touch_input.gd")
const PHONE_ICON = Vector2(50, 36)   # on the phone board's 600 canvas (about 67x48 on the PC scale)

# A round icon button drawn in code: "gear", "undo", "history", "cards" or "skip".
class IconButton extends Button:
	var kind = "gear"

	func setup(icon_kind, tip):
		kind = icon_kind
		text = ""
		flat = true
		focus_mode = Control.FOCUS_NONE
		tooltip_text = tip
		# on phones a wider target, but no taller than the old bar: the battle table needs every pixel of height
		custom_minimum_size = Vector2(48, 34) if UITheme.touch else Vector2(34, 34)
		if UITheme.phone_battle:
			custom_minimum_size = PHONE_ICON   # the phone layout: finger-sized icons, a little taller bar
		for st in ["normal", "hover", "pressed", "disabled", "focus"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())   # drawn in code; no padding from the theme
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		return self

	func _draw():
		var c = size / 2
		var r = min(size.x, size.y) / 2 - 1
		var hot = is_hovered() and not disabled
		var ink = UITheme.FAINT if disabled else (UITheme.GOLD_BRIGHT if hot else UITheme.GOLD)
		draw_circle(c, r, Color("#0b1436") if hot else Color("#070d26"))
		draw_arc(c, r, 0, TAU, 40, Color(ink, 0.55 if not disabled else 0.3), 1.5, true)
		var s = r * 0.5
		match kind:
			"gear":
				for i in range(8):
					var a = TAU * i / 8.0
					var d = Vector2(cos(a), sin(a))
					var side = Vector2(-d.y, d.x) * s * 0.22
					var p0 = c + d * s * 0.72
					var p1 = c + d * s * 1.08
					draw_colored_polygon(PackedVector2Array([p0 - side, p1 - side * 0.8, p1 + side * 0.8, p0 + side]), ink)
				draw_circle(c, s * 0.78, ink)
				draw_circle(c, s * 0.36, Color("#070d26"))
			"history":
				draw_arc(c, s * 0.95, 0, TAU, 28, ink, 1.8, true)
				draw_line(c, c + Vector2(0, -s * 0.62), ink, 2.0)
				draw_line(c, c + Vector2(s * 0.48, s * 0.2), ink, 2.0)
				draw_circle(c, s * 0.14, ink)
			"undo":
				draw_arc(c + Vector2(s * 0.1, s * 0.1), s * 0.72, PI * 1.05, PI * 2.35, 20, ink, 2.2, true)
				var tip = c + Vector2(-s * 0.62, s * 0.06)
				draw_colored_polygon(PackedVector2Array([tip + Vector2(-s * 0.36, -s * 0.18), tip + Vector2(s * 0.34, -s * 0.30), tip + Vector2(0.0, s * 0.40)]), ink)
			"cards":
				# two cards fanned, the front one with a pip
				for k in range(2):
					var off = Vector2(-s * 0.28 + k * s * 0.42, -s * 0.12 + k * s * 0.16)
					var rect = Rect2(c + off - Vector2(s * 0.42, s * 0.6), Vector2(s * 0.84, s * 1.2))
					draw_rect(rect, Color("#070d26"), true)
					draw_rect(rect, ink, false, 1.8)
				draw_circle(c + Vector2(s * 0.14, s * 0.04), s * 0.16, ink)
			"skip":
				for k in range(2):
					var x = c.x - s * 0.75 + k * s * 0.7
					draw_colored_polygon(PackedVector2Array([Vector2(x, c.y - s * 0.6), Vector2(x + s * 0.7, c.y), Vector2(x, c.y + s * 0.6)]), ink)
				draw_line(Vector2(c.x + s * 0.72, c.y - s * 0.6), Vector2(c.x + s * 0.72, c.y + s * 0.6), ink, 2.0)

# The left end of the battle bar: the gear, then Take back / Undo when it is allowed here.
static func bar_left(host, bar):
	var gear = IconButton.new().setup("gear", "Menu: save & quit, restart, log, pace, animations, sound")
	gear.name = "BattleMenuButton"
	gear.set_meta("back", true)   # the Android back gesture opens the menu (TouchInput.go_back)
	gear.pressed.connect(host.toggle_battle_menu)
	bar.add_child(gear)
	if not host.watching and (not host.take_back_mode() or host.take_back_on()):
		var ub = IconButton.new().setup("undo", ("Take back your last move: one step, before the enemy answers it and while it revealed nothing (no draws or random results)"
			if host.take_back_mode() else "Undo: take back your last move"))
		ub.name = "UndoButton"
		ub.disabled = not host.undo_allowed()
		ub.pressed.connect(host.undo)
		bar.add_child(ub)
	# History: what happened on the board this battle, newest first (board_history.gd).
	var hb = IconButton.new().setup("history", "History: what happened on the board this battle")
	hb.name = "HistoryButton"
	hb.pressed.connect(host.toggle_board_history)
	bar.add_child(hb)
	# Deck & discard: your draw pile (sorted, never in draw order) and both discard piles (deck_viewer.gd).
	var db_button = IconButton.new().setup("cards", "Deck & discard: what is left to draw and what is gone")
	db_button.name = "DeckViewButton"
	db_button.pressed.connect(host.toggle_deck_view.bind(""))
	bar.add_child(db_button)

# The right end of the battle bar: Skip (only while there is something to skip) and the battle speed.
static func bar_right(host, bar):
	if host.can_skip():
		var sk = IconButton.new().setup("skip", "Skip: play the enemy's moves (or the rest of a replay) at once")
		sk.name = "SkipButton"
		sk.pressed.connect(host.skip)
		bar.add_child(sk)
	var bs = Button.new()
	bs.name = "BattleSpeed"
	bs.text = str(host.battle_speed_label())
	bs.focus_mode = Control.FOCUS_NONE
	UITheme.chip(bs, host.battle_speed_label() != "1x")
	bs.custom_minimum_size = Vector2(56 if UITheme.touch else 44, 34) if not UITheme.phone_battle else PHONE_ICON + Vector2(8, 0)
	for st in ["normal", "hover", "pressed"]:
		var box = bs.get_theme_stylebox(st)
		if box != null:
			box = box.duplicate()
			box.content_margin_top = min(box.content_margin_top, 4)
			box.content_margin_bottom = min(box.content_margin_bottom, 4)
			bs.add_theme_stylebox_override(st, box)
	bs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bs.tooltip_text = "Battle speed: 1x, 2x or 3x (animations and enemy moves)"
	bs.pressed.connect(host.cycle_battle_speed)
	bar.add_child(bs)

# The open menu: a dimmed table with a panel in the middle. Returns the layer (named "BattleMenu").
static func panel(host) -> Control:
	var shade = ColorRect.new()
	shade.name = "BattleMenu"
	shade.color = Color(0.0, 0.0, 0.02, 0.62)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.z_index = 40
	shade.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			host.toggle_battle_menu())
	var centre = CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.add_child(centre)
	var box = PanelContainer.new()
	var st = UITheme.glow_box(Color("#070c24"), Color(UITheme.GOLD_DIM, 0.8), Color(0.9, 0.7, 0.3, 0.16), 1, 14, 14)
	st.content_margin_left = 28
	st.content_margin_right = 28
	st.content_margin_top = 20
	st.content_margin_bottom = 22
	box.add_theme_stylebox_override("panel", st)
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	centre.add_child(box)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	box.add_child(v)
	var title = Label.new()
	title.text = str(host.battle_name).to_upper() if str(host.battle_name) != "" else "BATTLE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size.x = 300
	UITheme.heading(title, 18, UITheme.GOLD, 3, 700)
	v.add_child(title)
	var sub = Label.new()
	sub.text = "Round %d" % host.game.round_num + ("   -   seed %d, step %d" % [host.seed_used, host.game.history.size()] if host.game.sandbox else "")
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_color_override("font_color", UITheme.DIM)
	sub.add_theme_font_size_override("font_size", UITheme.fs(12))
	v.add_child(sub)
	var resume = _item(v, "Resume", host.toggle_battle_menu)
	resume.name = "ResumeButton"
	resume.set_meta("back", true)   # the back gesture closes the menu again
	UITheme.primary(resume)
	_item(v, "Save & quit" if host.run != null else "Main menu", _leave(host, host.show_menu))
	if host.run != null and not host.watching and not host.run.state.has("guided"):
		# give up the whole adventure (asks first: main.ask_abandon_run)
		var ab = _item(v, "Abandon run", host.ask_abandon_run)
		ab.name = "BattleAbandonRun"
		ab.tooltip_text = "End this adventure now. Its rewards are lost."
		ab.add_theme_color_override("font_color", Color(1.0, 0.62, 0.55))
	if host.run == null and host.game.phase != "over" and not host.watching:
		_item(v, "Restart", _leave(host, host.start_config.bind(host.battle_config)))
	if not host.watching and not host.redo_stack.is_empty():
		_item(v, "Redo", host.redo).tooltip_text = "Play the move you took back again"
	_item(v, "Hide battle log" if host.show_log else "Battle log", _leave(host, host._on_toggle_log)).tooltip_text = "Show the battle log"
	_item(v, "Enemy pace: " + str(host.playback_speed()), host.cycle_speed).tooltip_text = "How fast enemy moves and replays play: slow, normal, fast or instant"
	_item(v, "Animations: " + str(host.effects_level()), host.cycle_effects).tooltip_text = "Animations: full, reduced or off"
	_item(v, "Sound: on" if host.sound_on() else "Sound: muted", host.toggle_sound).tooltip_text = "Sound effects and music on or off"
	if not host.watching and host.game != null and not host.game.sandbox:
		# The quick power switch (power dials): Balanced <-> Power Fantasy from the next battle on.
		var pw = _item(v, "Next battle power: %s" % host.power_preset_name(), host.toggle_balanced)
		pw.name = "PowerSwitch"
		pw.tooltip_text = "Switch between Balanced (fair fights, +25% XP and gold) and Power Fantasy. This battle keeps its power; the next one uses the new choice. More choices in Settings > Gameplay."
	return shade

static func _item(parent, text, callback) -> Button:
	var b = Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(300, 40 if UITheme.phone_battle else (46 if UITheme.touch else 38))   # (phone board: 600 canvas)
	var f = UITheme.display(700, 2)
	if f != null:
		b.add_theme_font_override("font", f)
	b.add_theme_font_size_override("font_size", UITheme.fs(13))
	b.pressed.connect(callback)
	parent.add_child(b)
	return b

# Leaving the table (or opening the log) closes the menu first.
static func _leave(host, then) -> Callable:
	return func():
		host.battle_menu_open = false
		then.call()
