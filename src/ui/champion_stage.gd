extends Control
# The champion's painting over the whole window: a dark, soft copy of it fills the back, the painting itself stands in
# front melting into it at the sides and the foot, specks of the region's light rise past it. It leans a little with
# the mouse. Moving parts are quads that move (never redrawn) and one light layer of specks.
# The champion page (champion_showroom.gd), the end of a battle (result_screen.gd) and the home screen stand on it.
const CardWidget = preload("res://src/ui/card_widget.gd")
const HomeParts = preload("res://src/ui/home_parts.gd")

const ASPECT = 0.778   # a card painting's width for its height
const LEAN = 9.0
const DRIFT = 5.0
var colour = Color.WHITE
var moves = false
var upright = false
var whole = false         # the painting stands at its full height (else it fills the room the clear edges leave)
var stand = [0.0, 0.0]   # what is kept clear at the left and the right edge
var drop = 0.0            # how far down the painting starts (under a bar that would hide its head)
var path = ""
var back = Back.new()
var figure = null
var mate = null           # a second champion beside the first (a run of two)
var tone = Color.WHITE    # the light on the paintings (cold after a defeat)
var veil = Veil.new()
var specks = null
var under = null          # what lies behind the page (main.backdrop): not drawn while the stage covers the window (speed)
var _t = 0.0
var _lean = Vector2.ZERO
var _slide = 0.0

func _init():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	add_child(back)
	add_child(veil)

func _ready():
	back.colour = colour
	veil.upright = upright
	veil.stand = stand
	if moves:
		specks = Specks.new()
		specks.colour = colour
		add_child(specks)
	resized.connect(fit)
	set_process(moves)
	fit()

func _enter_tree():
	if under != null:
		under.visible = false

func _exit_tree():
	if under != null and is_instance_valid(under):
		under.visible = true

# The page brings its own dark for its words.
func no_veil():
	veil.visible = false

func show_picture(file, melt = false):
	if file == path:
		return
	path = file
	back.art_file = file
	back.queue_redraw()
	var old = figure
	figure = Figure.new()
	figure.art_file = file
	figure.upright = upright
	figure.melt_top = drop > 0.0
	figure.paired = mate != null
	add_child(figure)
	move_child(figure, veil.get_index())
	fit()
	if old == null:
		return
	if not melt or not moves:
		old.queue_free()
		return
	figure.modulate.a = 0.0
	var t = figure.create_tween()
	t.tween_property(figure, "modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_SINE)
	t.tween_callback(old.queue_free)

func arrive():
	_slide = 34.0
	modulate.a = 0.0
	var t = create_tween().set_parallel(true)
	t.tween_property(self, "modulate:a", 1.0, 0.3)
	t.tween_method(func(v): _slide = v, 34.0, 0.0, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

# A second champion's painting: the two share the room, the first in front.
func show_mate(file):
	mate = Figure.new()
	mate.art_file = file
	mate.upright = upright
	mate.paired = true
	veil.paired = true   # (upright: no shade over the right half, that is where they stand)
	add_child(mate)
	move_child(mate, back.get_index() + 1)
	fit()

# Where the two stand: [the first, the second].
static func place_two(room: Vector2, clear: Array, up: bool) -> Array:
	var one = place(room, clear, up, true)
	var s = one.size * (0.76 if up else 0.84)
	if up:   # each has a half, and they melt into each other
		return [Rect2(Vector2(room.x * 0.28 - s.x / 2.0, 0), s), Rect2(Vector2(room.x * 0.73 - s.x / 2.0, 0), s)]
	var far = s.x * 0.5
	var c = one.get_center().x
	return [Rect2(Vector2(c - far * 0.42 - s.x / 2.0, one.position.y), s), Rect2(Vector2(c + far * 0.58 - s.x / 2.0, one.position.y), s)]

# Where the painting stands in a window of this size.
static func place(room: Vector2, clear: Array, up: bool, full = false) -> Rect2:
	if up:
		var w = room.x * 1.04
		return Rect2(Vector2((room.x - w) / 2.0, 0), Vector2(w, w / ASPECT))
	var middle = max(room.x - clear[0] - clear[1], 100.0)
	var w = room.y * ASPECT * 1.12 if full else max(room.y * ASPECT * 1.04, middle * 1.3)
	return Rect2(Vector2(clear[0] + middle / 2.0 - w / 2.0, 0), Vector2(w, w / ASPECT))

func fit():
	for c in [back, veil, specks]:
		if c != null:
			c.size = size
			c.queue_redraw()
	var spots = [place(size - Vector2(0, drop), stand, upright, whole)] if mate == null else place_two(size, stand, upright)
	for i in range(spots.size()):
		var f = [figure, mate][i]
		if f == null:
			continue
		var r = spots[i]
		r.position.y += drop
		f.size = Vector2(r.size.x, r.size.y if upright else min(r.size.y, size.y - drop + LEAN + DRIFT))
		f.self_modulate = tone
		f.set_meta("at", r.position)
		f.position = r.position
		f.queue_redraw()
	if size.x > 0.0 and not upright:
		back.light = spots[0].get_center().x / size.x

func _process(delta):
	_t += delta
	_lean = _lean.lerp(HomeParts.pointer_lean(self) * -LEAN, 1.0 - exp(-4.0 * delta))
	for f in [figure, mate]:
		if f != null and f.has_meta("at"):
			f.position = f.get_meta("at") + _lean * Vector2(1.0, 0.5) + Vector2(_slide, sin(_t * 0.5) * DRIFT - DRIFT)

class Back extends Control:
	const COLS = 14
	const ROWS = 9
	const DARK = Color(0.34, 0.35, 0.46)
	var art_file = ""
	var colour = Color.WHITE
	var light = 0.5   # where across it the light stands
	func _init():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw():
		var tex = CardWidget.texture_for(self, art_file, 224) if art_file != "" else null   # the small copy: soft by itself
		var src = HomeParts.Picture.cover(tex.get_size(), size, 0.3) if tex != null else Rect2()
		# one mesh, one layer (three over the whole window cost a phone too much): the region's light from behind the
		# champion is in the colours of its corners
		var c = size * Vector2(light, 0.42)
		var pts = PackedVector2Array()
		var uvs = PackedVector2Array()
		var cols = PackedColorArray()
		var tris = PackedInt32Array()
		for j in range(ROWS + 1):
			for i in range(COLS + 1):
				var p = Vector2(float(i) / COLS, float(j) / ROWS)
				var near = clampf(1.0 - (p * size).distance_to(c) / max(1.0, size.y * 0.8), 0.0, 1.0)
				pts.append(p * size)
				if tex != null:
					uvs.append((src.position + p * src.size) / tex.get_size())
					cols.append(DARK.lerp(Color(colour.r, colour.g, colour.b), near * 0.42))
				else:
					cols.append(Color("#050814").lerp(Color(colour.r, colour.g, colour.b), near * 0.26))
				if i < COLS and j < ROWS:
					var k = j * (COLS + 1) + i
					tris.append_array([k, k + 1, k + COLS + 2, k, k + COLS + 2, k + COLS + 1])
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), tris, pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid() if tex != null else RID())

# The painting, solid in its middle and clear at its edges.
class Figure extends Control:
	var art_file = ""
	var upright = false
	var paired = false     # one of two: its sides melt on an upright phone as well
	var melt_top = false   # its upper edge melts too (it does not start at the window's top)
	func _init():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw():
		var tex = CardWidget.texture_for(self, art_file, size.x) if art_file != "" else null
		if tex == null:
			return
		var ts = tex.get_size()
		var src = HomeParts.Picture.cover(ts, size, 0.0)
		var xs = [0.0, 0.1, 0.27, 0.73, 0.9, 1.0] if not upright or paired else [0.0, 1.0]
		var xa = [0.0, 0.35, 1.0, 1.0, 0.35, 0.0] if not upright or paired else [1.0, 1.0]
		var ys = [0.0, 0.7, 0.86, 1.0]
		var ya = [1.0, 1.0, 0.55, 0.0] if upright else [1.0, 1.0, 0.9, 0.6]
		if melt_top:
			ys = [0.0, 0.055, 0.7, 0.86, 1.0]
			ya = [0.0] + ya
		var pts = PackedVector2Array()
		var uvs = PackedVector2Array()
		var cols = PackedColorArray()
		for j in range(ys.size()):
			for i in range(xs.size()):
				var p = Vector2(xs[i], ys[j])
				pts.append(p * size)
				uvs.append((src.position + p * src.size) / ts)
				cols.append(Color(1, 1, 1, xa[i] * ya[j]))
		var tris = PackedInt32Array()
		for j in range(ys.size() - 1):
			for i in range(xs.size() - 1):
				var a = j * xs.size() + i
				var b = a + xs.size()
				tris.append_array([a, a + 1, b + 1, a, b + 1, b])
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), tris, pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())

# The dark the words stand on: from the left, the right and the foot.
class Veil extends Control:
	const D = Color(0.012, 0.018, 0.06)
	var upright = false
	var paired = false
	var stand = [0.0, 0.0]
	func _init():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _shade(r: Rect2, tl, tr, br, bl):
		draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
			PackedColorArray([Color(D, tl), Color(D, tr), Color(D, br), Color(D, bl)]))
	func _draw():
		if upright:
			if not paired:
				_shade(Rect2(size.x * 0.45, 0, size.x * 0.55, size.y * 0.5), 0.0, 0.74, 0.74, 0.0)
			_shade(Rect2(0, size.y * 0.26, size.x, size.y * 0.24), 0.0, 0.0, 0.88, 0.88)
			_shade(Rect2(0, size.y * 0.5, size.x, size.y * 0.5), 0.88, 0.88, 0.97, 0.97)
			return
		_shade(Rect2(0, 0, stand[0] * 1.35, size.y), 0.72, 0.0, 0.0, 0.94)
		_shade(Rect2(size.x - stand[1] * 1.3, 0, stand[1] * 1.3, size.y), 0.0, 0.8, 0.86, 0.0)
		_shade(Rect2(0, size.y * 0.7, size.x, size.y * 0.3), 0.0, 0.0, 0.88, 0.88)

# A few specks of the region's light, rising slowly.
class Specks extends Control:
	const N = 22
	var colour = Color.WHITE
	var _t = 0.0
	var _seeds = []
	func _init():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var rng = RandomNumberGenerator.new()
		rng.seed = 11
		for i in range(N):
			_seeds.append([rng.randf(), rng.randf(), rng.randf_range(0.02, 0.06), rng.randf_range(1.2, 3.0), rng.randf() * TAU])
	func _process(delta):
		_t += delta
		queue_redraw()
	func _draw():
		var pts = PackedVector2Array()
		var cols = PackedColorArray()
		var tris = PackedInt32Array()
		for s in _seeds:   # each a six-sided glow round a bright middle, all in one mesh
			var y = fposmod(s[1] - _t * s[2], 1.0)
			var at = Vector2((s[0] + sin(_t * 0.6 + s[4]) * 0.012) * size.x, y * size.y)
			var a = sin(y * PI) * (0.55 + 0.35 * sin(_t * 1.7 + s[4]))
			var k = pts.size()
			pts.append(at)
			cols.append(Color(colour.lightened(0.45), a * 0.95))
			for i in range(6):
				pts.append(at + Vector2.from_angle(i * PI / 3.0) * s[3] * 2.2)
				cols.append(Color(colour, 0.0))
				tris.append_array([k, k + 1 + i, k + 1 + (i + 1) % 6])
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), tris, pts, cols)
