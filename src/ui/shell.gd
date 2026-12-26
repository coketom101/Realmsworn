extends Control
# The navigation bar that stays (2026-12-22, Thomas: "redesign the UI to modern video game standard", "feel like a
# total new game"). Before, every page was a dead end with a Back button to the home screen; now the main places are
# one press away from any menu page, and the bar stands still while pages change beside it.
#  - PC and sideways phones: a slim rail down the left (RAIL_W / PHONE_RAIL_W).
#  - upright phones: one row of five tabs along the foot, within reach of a thumb (BAR_H); the other places are icons
#    on the home page's top row (MenuScreens.show_menu).
# A child of main beside screen_root, never rebuilt with a page: main._clear_screen calls sync(), which says which
# entry is open and how much room the bar takes (inset(), added to the screen's edge margins). Runs, battles and the
# making tools have no bar (HIDDEN): they own the whole screen.
# Q and E step through the places on a keyboard (step_key), like the shoulder buttons of a gamepad.
const UITheme = preload("res://src/ui/ui_theme.gd")
const HomeParts = preload("res://src/ui/home_parts.gd")
const Expeditions = preload("res://src/progression/expeditions.gd")

const RAIL_W = 92
const PHONE_RAIL_W = 84
const BAR_H = 72
const HIDDEN = ["", "adventure", "combat", "studio", "sandbox", "packs"]
# screen -> the entry it belongs to
const PLACE = {"menu": "home", "world_map": "play", "modes": "play", "high_scores": "play", "adventure_champions": "play",
	"choose_adventure": "play", "adventure_setup": "play", "partner": "play", "journey_champions": "play", "expeditions": "play", "stronghold": "play", "champions": "champions", "champion": "champions", "bosses": "champions", "boss": "champions",
	"constellation": "champions", "quests": "quests", "bounties": "quests", "cards": "collection", "cosmetics": "collection", "pets": "collection",
	"treasures": "collection", "gilded": "collection", "team_moves": "collection", "forge": "collection", "codex": "collection", "cache": "collection", "battles": "battles", "create": "create",
	"settings": "settings", "tutorials": "settings", "field_guide": "settings", "credits": "settings"}
const UPRIGHT_ROW = ["home", "champions", "play", "collection", "quests"]   # PLAY in the middle, raised

var ui
var here = ""            # the open entry
var buttons = {}         # key -> Item
var built_for = ""       # the layout the bar was built for ("rail", "phone", "bar")
var marker = Rect2()     # where the gold marker is drawn; it glides to the open entry
var _marker_tween = null
var _hints = null
var _keys_on = false

func _init(main_ui):
	ui = main_ui
	name = "Shell"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)

static func place_of(screen) -> String:
	return str(PLACE.get(screen, ""))

static func shows_on(screen) -> bool:
	return not HIDDEN.has(str(screen))

static func layout() -> String:
	if UITheme.phone_pages:
		return "bar" if UITheme.upright else "phone"
	return "rail"

# Room the bar takes from a page: [left, top, right, bottom].
static func inset(screen) -> Array:
	if not shows_on(screen):
		return [0, 0, 0, 0]
	match layout():
		"bar": return [0, 0, 0, BAR_H]
		"phone": return [PHONE_RAIL_W, 0, 0, 0]
	return [RAIL_W, 0, 0, 0]

# The places, in order. `go` is what a press does.
func entries() -> Array:
	var m = ui.menus
	var ready = ui.goals.claimable_count() if ui.goals != null else 0
	var looks = ui.cosmetics().unseen().size() if ui.cosmetics() != null else 0
	return [
		{"key": "home", "name": "Menu_home", "text": "HOME", "go": m.show_menu, "tip": "The home screen"},
		{"key": "play", "name": "Menu_play", "text": "PLAY", "go": m.go_play, "tip": "Carry on with your run, or choose a road on the world map", "badge": Expeditions.waiting(ui.profile, ui.local_now()).size() if ui.profile != null else 0},
		{"key": "champions", "name": "HomeTileChampions", "text": "CHAMPIONS", "go": m.show_champions, "tip": "Levels, stars and relics", "badge": ui.progression.new_champions().size() if ui.progression != null else 0},
		{"key": "collection", "name": "Menu_collection", "text": "COLLECTION", "go": ui.show_cards, "tip": "Cards, decks, looks, pets, treasures, the Codex and the Weekly Cache", "dot": looks > 0 or m.caches_waiting() > 0},
		{"key": "quests", "name": "HomeTileQuests", "text": "QUESTS", "go": m.show_quests, "tip": "Legend level, quests and achievements", "badge": ready},
		{"key": "battles", "name": "Menu_battles", "text": "BATTLES", "go": m.show_battles, "tip": "Play local, puzzles, simulation, tournaments and history"},
		{"key": "create", "name": "Menu_create", "text": "CREATE", "go": m.show_create, "tip": "Studio, sandbox and content packs"},
		{"key": "settings", "name": "Menu_settings", "text": "SETTINGS", "go": m.show_settings, "tip": "Display, sound, battles, power and saves"},
		{"key": "exit", "name": "Menu_exit", "text": "EXIT", "go": m.open_exit_confirm, "tip": "Close the game (your progress and your run are saved as you play)"}]

# Brings the bar in step with the screen now shown.
func sync():
	visible = shows_on(ui.screen) and ui.menus != null
	if not visible:
		return
	if built_for != layout() + str(UITheme.ui_scale):
		_build()
	for e in entries():
		if buttons.has(e["key"]):
			buttons[e["key"]].show_state(int(e.get("badge", 0)), bool(e.get("dot", false)))
	var place = place_of(ui.screen)
	var moved = place != here
	here = place
	for k in buttons:
		buttons[k].chosen = k == here
		buttons[k].queue_redraw()
	if buttons.has("exit"):   # the Android back gesture on the home screen asks to leave the game
		if here == "home":
			buttons["exit"].set_meta("back_last", true)
		elif buttons["exit"].has_meta("back_last"):
			buttons["exit"].remove_meta("back_last")
	if moved:
		_glide.call_deferred()

func _build():
	built_for = layout() + str(UITheme.ui_scale)
	for c in get_children():
		remove_child(c)
		c.queue_free()
	buttons = {}
	_hints = null
	marker = Rect2()
	var bar = layout() == "bar"
	var phone = layout() == "phone"
	var strip = Strip.new()
	strip.name = "HomeRail"
	strip.shell = self
	strip.bottom = bar
	strip.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(strip)
	if bar:
		strip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		strip.offset_top = -BAR_H - ui.edge_margins[3]
	else:
		strip.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
		strip.offset_right = (PHONE_RAIL_W if phone else RAIL_W) + max(0, ui.edge_margins[0] - 14)
	var list = HBoxContainer.new() if bar else VBoxContainer.new()
	list.name = "HomeRailList"
	list.add_theme_constant_override("separation", 0 if bar or phone else 2)
	strip.add_child(list)
	list.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if bar:
		list.offset_left = 6
		list.offset_right = -6
		list.offset_bottom = -ui.edge_margins[3]
	else:
		list.offset_left = max(0, ui.edge_margins[0] - 14)
		list.offset_top = max(8, ui.edge_margins[1] - 8) if phone else 14
		list.offset_bottom = -(max(6, ui.edge_margins[3] - 10) if phone else 12)
	var by_key = {}
	for e in entries():
		by_key[e["key"]] = e
	var order = UPRIGHT_ROW if bar else by_key.keys()
	for k in order:
		if k == "settings" and not bar:
			var gap = Control.new()
			gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
			gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
			list.add_child(gap)
			if not phone:
				_hints = KeyHints.new()
				_hints.name = "KeyHints"
				gap.add_child(_hints)
				_hints.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				_hints.visible = _keys_on
		var b = item(by_key[k], bar, phone)
		list.add_child(b)
		buttons[k] = b

# One place as a button (the upright home page makes its extra ones here too).
func item(e, bar = false, phone = false) -> Button:
	var b = Item.new()
	b.name = e["name"]
	b.setup(e["key"], e["text"], bar)
	b.tooltip_text = str(e.get("tip", ""))
	if bar:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, BAR_H)
	elif phone:
		b.custom_minimum_size = Vector2(0, 50)
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b.size_flags_stretch_ratio = 3.0
	else:
		b.custom_minimum_size = Vector2(0, 66)
	b.mouse_entered.connect(func(): ui.sfx("hover"))
	b.pressed.connect(ui._click)
	b.pressed.connect(func(): e["go"].call())
	return b

# The marker slides from the old entry to the new one, so the eye sees where the press led.
func _glide():
	if not buttons.has(here) or not is_instance_valid(buttons[here]):
		marker = Rect2()
		_strip_redraw()
		return
	var b = buttons[here]
	var to = Rect2(b.position + b.get_parent().position, b.size)
	if _marker_tween != null and _marker_tween.is_valid():
		_marker_tween.kill()
	if marker.size == Vector2.ZERO or not is_inside_tree() or UITheme.reduced_motion:
		_set_marker(to)
		return
	_marker_tween = create_tween()
	_marker_tween.tween_method(_set_marker, marker, to, 0.26).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)

func _set_marker(r):
	marker = r
	_strip_redraw()

func _strip_redraw():
	var s = get_node_or_null("HomeRail")
	if s != null:
		s.queue_redraw()

# ---------- keyboard: Q and E ----------
# The entry `by` steps from the open one (pure; the list ends stop rather than wrap).
static func stepped(keys, at, by) -> String:
	var i = keys.find(at)
	if i < 0:
		return keys[0]
	return keys[clampi(i + by, 0, keys.size() - 1)]

func step_key(event) -> bool:
	if not visible or not (event is InputEventKey) or not event.pressed or event.echo or event.ctrl_pressed or event.alt_pressed or event.meta_pressed:
		return false
	var by = {KEY_Q: -1, KEY_E: 1}.get(event.keycode, 0)
	if by == 0 or not is_inside_tree():
		return false
	var typing = get_viewport().gui_get_focus_owner()
	if typing is LineEdit or typing is TextEdit or _covered():
		return false
	var keys = buttons.keys().filter(func(k): return k != "exit")
	var to = stepped(keys, here, by)
	if to != here:
		buttons[to].pressed.emit()
	return true

# A panel lies over the page (a question, the full card view): the places wait behind it.
func _covered() -> bool:
	if ui.card_zoom != null and is_instance_valid(ui.card_zoom):
		return true
	for c in ui.screen_root.get_children():
		if c is Control and c.visible and c.z_index >= 50 and not c.is_queued_for_deletion():
			return true
	return false

# The keys that work on a menu page, shown in the rail's free space while the keyboard is in use (KeyNav.keyboard).
func show_keys(on):
	_keys_on = on
	if _hints != null and is_instance_valid(_hints):
		_hints.visible = on

func _unhandled_key_input(event):
	if step_key(event):
		get_viewport().set_input_as_handled()

func _notification(what):
	if what == NOTIFICATION_RESIZED and built_for != "":
		_settle.call_deferred()

func _settle():
	if buttons.has(here) and is_instance_valid(buttons[here]) and (_marker_tween == null or not _marker_tween.is_valid()):
		var b = buttons[here]
		_set_marker(Rect2(b.position + b.get_parent().position, b.size))

# ---------- drawing ----------
class Strip extends Control:
	var shell
	var bottom = false
	func _draw():
		var edge = Color(1, 1, 1, 0.08)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.020, 0.028, 0.075, 0.97))
		var m = shell.marker
		if bottom:
			draw_line(Vector2.ZERO, Vector2(size.x, 0), edge, 1.0)
		else:
			draw_line(Vector2(size.x - 0.5, 0), Vector2(size.x - 0.5, size.y), edge, 1.0)
		if m.size == Vector2.ZERO:
			return
		var glow = Color(UITheme.GOLD, 0.20)
		var clear = Color(UITheme.GOLD, 0.0)
		if bottom:
			draw_polygon(PackedVector2Array([m.position, Vector2(m.end.x, m.position.y), m.end, Vector2(m.position.x, m.end.y)]), PackedColorArray([glow, glow, clear, clear]))
			draw_rect(Rect2(m.position.x + m.size.x * 0.22, 0, m.size.x * 0.56, 3), UITheme.GOLD)
		else:
			m.position.x = 0
			m.size.x = size.x
			draw_polygon(PackedVector2Array([m.position, Vector2(m.end.x, m.position.y), m.end, Vector2(m.position.x, m.end.y)]), PackedColorArray([glow, clear, clear, glow]))
			draw_rect(Rect2(0, m.position.y + m.size.y * 0.16, 3, m.size.y * 0.68), UITheme.GOLD)

class KeyHints extends Control:
	const ROWS = [[["Q", "E"], "MENU"], [["ENTER"], "OPEN"], [["ESC"], "BACK"]]
	const ROW_H = 40.0
	func _init():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw():
		var font = UITheme.ui_font(500, 1)
		if font == null or size.y < ROW_H:
			return
		var rows = min(ROWS.size(), int(size.y / ROW_H))
		var y = size.y - rows * ROW_H
		var cap = StyleBoxFlat.new()
		cap.bg_color = Color(1, 1, 1, 0.10)
		cap.border_color = Color(1, 1, 1, 0.22)
		cap.set_border_width_all(1)
		cap.border_width_bottom = 2
		cap.set_corner_radius_all(4)
		for i in range(rows):
			var wide = -4.0
			var ws = []
			for k in ROWS[i][0]:
				ws.append(max(20.0, font.get_string_size(k, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 10.0))
				wide += ws[-1] + 4.0
			var x = (size.x - wide) / 2.0
			for j in range(ws.size()):
				draw_style_box(cap, Rect2(x, y, ws[j], 19))
				draw_string(font, Vector2(x, y + 14), ROWS[i][0][j], HORIZONTAL_ALIGNMENT_CENTER, ws[j], 11, UITheme.TEXT)
				x += ws[j] + 4.0
			draw_string(font, Vector2(0, y + 32), ROWS[i][1], HORIZONTAL_ALIGNMENT_CENTER, size.x, 10, UITheme.DIM)
			y += ROW_H

class Item extends Button:
	var key = "home"
	var caption = ""
	var chosen = false
	var badge = 0
	var dot = false
	var raised = false   # PLAY in the upright bar: a gold disc
	var swell = 0.0      # 0..1 under the pointer
	func setup(k, cap, bar):
		key = k
		caption = cap
		raised = bar and k == "play"
		text = ""
		flat = true
		set_meta("compact", true)
		for st in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		mouse_entered.connect(_swell.bind(1.0))
		mouse_exited.connect(_swell.bind(0.0))
	func show_state(n, d):
		badge = n
		dot = d
	func _swell(to):
		if not is_inside_tree() or UITheme.reduced_motion:
			_set_swell(to)
			return
		create_tween().tween_method(_set_swell, swell, to, 0.12).set_trans(Tween.TRANS_SINE)
	func _set_swell(v):
		swell = v
		queue_redraw()
	func _draw():
		var font = UITheme.ui_font(500, 1)
		if font == null:
			font = get_theme_default_font()
		var fsz = 13 if UITheme.phone_pages else UITheme.fs(12)
		while fsz > 9 and font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x > size.x - 6:
			fsz -= 1
		var text_h = fsz + 5.0
		var icon = min(size.y - text_h - 12.0, 30.0)
		var top = (size.y - icon - text_h) / 2.0
		var c = Vector2(size.x / 2.0, top + icon / 2.0)
		var col = UITheme.GOLD_BRIGHT if chosen else Color(0.74, 0.78, 0.90).lerp(Color.WHITE, swell)
		var r = icon * 0.5 * (1.0 + 0.10 * swell)
		if raised:
			c.y = 22
			draw_circle(c, 27 + swell, Color("#0a0e20"))
			draw_circle(c, 24 + swell, UITheme.GOLD if not chosen else UITheme.GOLD_BRIGHT)
			HomeParts.RailIcons.draw(self, key, c, 13, UITheme.INK)
		elif key == "play":
			var plate = StyleBoxFlat.new()
			plate.bg_color = UITheme.GOLD.lerp(UITheme.GOLD_BRIGHT, swell)
			plate.set_corner_radius_all(10)
			plate.corner_detail = 1
			draw_style_box(plate, Rect2(c - Vector2(r + 9, r + 2), Vector2(r * 2 + 18, r * 2 + 4)))
			HomeParts.RailIcons.draw(self, key, c, r * 0.80, UITheme.INK)
		else:
			HomeParts.RailIcons.draw(self, key, c, r * 0.92, col)
		var tw = font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
		draw_string(font, Vector2((size.x - tw) / 2.0, top + icon + text_h - 1.0 if not raised else size.y - 6.0), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, col)
		var at = c + Vector2(icon * 0.62, -icon * 0.42)
		if badge > 0:
			var s = str(badge) if badge < 100 else "99"
			var w = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			var half = max(9.0, w / 2.0 + 5.0)
			var pill = StyleBoxFlat.new()
			pill.bg_color = Color("#e5484d")
			pill.set_corner_radius_all(9)
			draw_style_box(pill, Rect2(at - Vector2(half, 9), Vector2(half * 2, 18)))
			draw_string(font, at + Vector2(-w / 2.0, 4.5), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
		elif dot:
			draw_circle(at, 5, Color("#e5484d"))
