extends Button
# The heart that marks a champion as a favourite (src/progression/favourites.gd): on the champion's page, and on every
# portrait of the roster (faint until it is marked; on PC only while the mouse is over the portrait).
const UITheme = preload("res://src/ui/ui_theme.gd")
const StatIcon = preload("res://src/ui/stat_icon.gd")
const Favourites = preload("res://src/progression/favourites.gd")
const ON = Color("#ff6f86")

var ui
var champ = ""
var side = 18.0        # the heart's own size; the button round it is a finger's
var after = null       # Callable() once it was pressed
var middle = null      # where the heart is drawn on the button (stand), its centre by default
var shy = false        # in the roster on PC: an empty heart shows only while its portrait is hovered

func setup(main_ui, champ_id, heart_side: float, press_side: float, then = null) -> Button:
	ui = main_ui
	champ = champ_id
	side = heart_side
	after = then
	name = "FavouriteHeart"
	flat = true
	focus_mode = Control.FOCUS_NONE
	set_meta("compact", true)
	custom_minimum_size = Vector2(press_side, press_side)
	size = custom_minimum_size
	for st in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		add_theme_stylebox_override(st, StyleBoxEmpty.new())
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	pressed.connect(flip)
	_say()
	return self

# Puts the heart's middle at `at` of a portrait; the pressed area stays inside the portrait's edges.
func stand(at: Vector2, inside: Vector2):
	position = (at - size / 2.0).clamp(Vector2.ZERO, inside - size)
	middle = at - position

func _say():
	tooltip_text = "A favourite: first in every champion list. Press to take it off." if marked() else "Make this a favourite: it stands first in every champion list."

func marked() -> bool:
	return Favourites.has(ui.profile, champ)

func flip():
	var on = Favourites.toggle(ui.profile, champ)
	ui.saves.save(ui.PROFILE, ui.profile)
	ui.sfx("pick" if on else "toggle")
	_say()
	queue_redraw()
	if ui.toasts != null:
		ui.toasts.say("%s is %s." % [str(ui.db.champions[champ]["name"]), "a favourite now" if on else "no longer a favourite"])
	if after != null:
		after.call()

func _draw():
	var on = marked()
	var c = size / 2.0 if middle == null else middle
	var r = side / 2.0 * (1.12 if is_hovered() else 1.0)
	if on or not shy or is_hovered() or get_parent().is_hovered():
		draw_heart(self, c, r, on)

# A heart round `c`: full for a favourite, else its outline.
static func draw_heart(on: CanvasItem, c: Vector2, r: float, full := true):
	var pts = StatIcon.heart_points(c, r)
	if full:
		on.draw_colored_polygon(StatIcon.heart_points(c + Vector2(0, 1), r * 1.22), Color(0.02, 0.02, 0.06, 0.75))
		on.draw_colored_polygon(pts, ON)
		return
	pts.append(pts[0])
	on.draw_polyline(pts, Color(0.02, 0.02, 0.06, 0.7), 4.0, true)
	on.draw_polyline(pts, Color(1, 1, 1, 0.75), 1.6, true)
