extends RefCounted
# PoC look and feel, part 4 (2026-12-06): the adventure screens the way card roguelikes show them. The map fills the
# screen with your champion's portrait standing on the road, tapping a battle shows who waits there before you go,
# and the run panel (details, powers, deck) waits behind a DECK button instead of always taking a third of the
# screen. All drawn in code, our own design. The pure parts are tested (tests/suites/poc_adventure_feel.gd).
const UITheme = preload("res://src/ui/ui_theme.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")

const BATTLE_TYPES = ["encounter", "elite", "boss"]

# Tapping a stop: a battle opens its preview (open or not, so you can look ahead); any other open stop is entered.
static func previews(n) -> bool:
	return BATTLE_TYPES.has(str(n.get("type", "")))

# Where your champion's token stands on the map: the stop you are at, else (a fresh run) the first stop.
static func token_stop(state, nodes) -> String:
	var at = str(state.get("position", ""))
	for n in nodes:
		if n["id"] == at:
			return at
	return "" if nodes.is_empty() else str(nodes[0]["id"])

# The words on a preview's go button.
static func go_text(n) -> String:
	match str(n.get("type", "")):
		"boss":
			return "FACE THE BOSS"
		"elite":
			return "FIGHT THE ELITE"
	return "FIGHT"

# ---------- champion token ----------

# Where the token stands for a stop centred at `center`: just above it.
static func token_spot(center: Vector2, token_size: Vector2, node_size: Vector2) -> Vector2:
	return center - Vector2(token_size.x / 2, token_size.y + node_size.y * 0.12)

# How long the token takes to walk from `from` to `to` (0 when it is already there): quicker per pixel on long roads.
static func walk_time(from: Vector2, to: Vector2) -> float:
	var d = from.distance_to(to)
	if d < 2.0:
		return 0.0
	return clamp(0.25 + d / 900.0, 0.35, 0.8)

# The token's place `f` (0 to 1) of the way along its walk: a straight line with a small hop over the middle.
static func walk_point(from: Vector2, to: Vector2, f: float) -> Vector2:
	var hop = min(22.0, from.distance_to(to) * 0.12)
	return from.lerp(to, f) - Vector2(0, sin(f * PI) * hop)

# Your champion's portrait in a gold ring, standing above a stop and bobbing gently.
class ChampionToken extends Control:
	const UITheme = preload("res://src/ui/ui_theme.gd")
	const CardWidget = preload("res://src/ui/card_widget.gd")
	var art_file = ""
	var bob = 0.0
	var moving = true

	func setup(file):
		name = "ChampionToken"
		art_file = file
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(64, 80)
		return self

	func _process(delta):
		if moving:
			bob = fmod(bob + delta * 1.6, TAU)
			queue_redraw()

	func _draw():
		var lift = sin(bob) * 3.0
		var c = Vector2(32, 30 + lift)
		var r = 24.0
		# shadow on the road, a pointer down to the stop
		draw_circle(Vector2(32, 76), 10 - lift * 0.6, Color(0, 0, 0, 0.35))
		draw_colored_polygon(PackedVector2Array([c + Vector2(-9, r - 2), c + Vector2(9, r - 2), Vector2(32, 68 + lift * 0.5)]), UITheme.GOLD)
		for i in range(5):
			draw_circle(c, r + 9 - i * 1.6, Color(UITheme.GOLD, 0.05 + i * 0.03))
		draw_circle(c, r + 3, Color(0.02, 0.03, 0.09, 0.95))
		var tex = CardWidget.card_texture(art_file, 64, false) if art_file != "" else null
		if tex != null:
			var ts = tex.get_size()
			var side_len = min(ts.x, ts.y) * 0.62
			var src = Rect2(Vector2((ts.x - side_len) * 0.5, ts.y * 0.08), Vector2(side_len, side_len))
			var pts = PackedVector2Array()
			var uvs = PackedVector2Array()
			for i in range(28):
				var a = TAU * i / 28.0
				var d = Vector2(cos(a), sin(a))
				pts.append(c + d * r)
				uvs.append((src.position + src.size * (Vector2(0.5, 0.5) + d * 0.5)) / ts)
			draw_colored_polygon(pts, Color.WHITE, uvs, tex)
		else:
			draw_circle(c, r, Color(0.14, 0.16, 0.3))
		draw_arc(c, r + 1.5, 0, TAU, 40, UITheme.GOLD_BRIGHT, 3.0, true)

# ---------- stop preview ----------

# A panel in the middle of the map saying what waits at a battle stop, with its go button (when you can go there)
# and Close. screens: the AdventureScreens; n: the stop; can_go: it is open.
static func stop_preview(screens, n, can_go) -> Control:
	var veil = ColorRect.new()
	veil.name = "StopPreview"
	veil.color = Color(0.0, 0.0, 0.03, 0.6)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	veil.z_index = 30
	veil.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			screens.close_stop_preview())
	var centre = CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.add_child(centre)
	var panel = PanelContainer.new()
	panel.name = "StopPreviewPanel"
	panel.add_theme_stylebox_override("panel", UITheme.glass())
	panel.custom_minimum_size = Vector2(520, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	centre.add_child(panel)
	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var head = HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	box.add_child(head)
	# the enemy's face: their deck's champion, else the stop's own picture, else nothing
	var art = enemy_art(screens.db(), n)
	if art != "":
		var face = CardWidget.new()
		face.custom_minimum_size = Vector2(112, 157)
		face.size = face.custom_minimum_size
		face.setup(screens.ui._card_info(enemy_face(screens.db(), n)), "none", false)
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head.add_child(face)
	var words = VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 4)
	head.add_child(words)
	var kind = Label.new()
	kind.text = screens.node_label(n).to_upper()
	UITheme.heading(kind, 13, Color("#e07a7a") if n["type"] == "boss" else UITheme.GOLD, 4, 700)
	words.add_child(kind)
	var title = Label.new()
	title.name = "StopName"
	title.text = str(n.get("name", ""))
	UITheme.heading(title, 24, UITheme.GOLD_BRIGHT, 2, 800)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(title)
	var scroll = ScrollContainer.new()
	scroll.name = "StopDetailsScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(0, 150)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	words.add_child(scroll)
	var details = Label.new()
	details.name = "StopDetails"
	# the first line repeats the kind and name shown above
	var lines = str(screens.node_details(n)).split("\n")
	if lines.size() > 1:
		lines = lines.slice(1)
	details.text = "\n".join(lines)
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.add_theme_font_size_override("font_size", UITheme.fs(14))
	details.add_theme_color_override("font_color", UITheme.TEXT)
	scroll.add_child(details)
	var row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	var close = UITheme.back(screens.ui._add_button(row, "Close", screens.close_stop_preview))
	close.name = "StopClose"
	close.text = "CLOSE"
	if can_go:
		var go = UITheme.primary(screens.ui._add_button(row, go_text(n), screens.go_from_preview.bind(str(n["id"]))))
		go.name = "StopGo"
		go.custom_minimum_size.x = 200
	else:
		var why = Label.new()
		why.text = "Not on your road yet."
		why.add_theme_color_override("font_color", UITheme.DIM)
		row.add_child(why)
		row.move_child(why, 0)
	return veil

# The card that stands for a battle stop's enemy: its deck's champion (or first champion card), else "".
static func enemy_face(db, n) -> String:
	var foe = n.get("enemy", {})
	var deck = db.decks.get(str(foe.get("deck", "")), {})
	var champ = str(deck.get("champion", ""))
	if champ != "" and db.cards.has(champ):
		return champ
	for id in foe.get("cards", deck.get("cards", [])):
		if db.cards.has(str(id)) and db.cards[str(id)].get("champion", false):
			return str(id)
	return ""

static func enemy_art(db, n) -> String:
	var id = enemy_face(db, n)
	if id == "" or not db.has_method("art_file"):
		return ""
	return str(db.art_file(id))
