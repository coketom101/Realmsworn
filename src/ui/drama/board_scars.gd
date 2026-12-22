extends RefCounted
# The table remembers the fight: a big blow cracks it where it landed, a heavy card leaves the crater of its landing,
# and fire, frost, poison, shadow or lightning leave their own stain. A new mark is hot and cools in a few seconds;
# what is left stays until the battle ends (a restart or a new battle starts on a whole table).
# The marks are painted (tools/art/drama_art.py -> assets/vfx/drama/scar_*.webp, real transparency).
#   found(steps, region_of_step)  the marks a plan leaves (pure, tests/suites/game_drama.gd)
#   keep(serial, m) / marks       the battle's marks: places are parts of the table, so a redraw, a turned phone or
#                                 another window size puts them back where they were
#   Layer                         draws them over the glass, under every card (a child of BattleTable). Each mark is
#                                 one still picture: nothing is redrawn per frame.
const Drama = preload("res://src/ui/drama/drama.gd")
const Deaths = preload("res://src/ui/drama/death_looks.gd")
const Weight = preload("res://src/ui/card_weight.gd")

const CRACK_HIT = 9        # a blow this big on a unit cracks the table (Nexus: NEXUS_HIT)
const NEXUS_HIT = 7
const STAIN_HIT = 4        # ability damage this big stains it
const MOST = 14            # marks kept (light: half); the oldest small one gives way
const A_MOVE = 3           # new marks in one move
const NEAR = 0.09          # closer than this (of the table's width) to one of its kind: that one grows; one of another kind gives way
const COOL = 5.0           # seconds a new mark takes to cool

const FOLDER = "res://assets/vfx/drama/scar_%s.webp"
const CRATER = 0.4         # a crack this big is a crater
# kind (what left it) -> pic: its painting; hot, cold: its colour while new and for good (alpha = how clearly it stays)
const LOOKS = {
	"crack": {"pic": "crack", "hot": Color(1.9, 1.7, 1.4), "cold": Color(0.8, 0.82, 0.95, 0.72)},
	"stone": {"pic": "crater", "hot": Color(1.9, 1.7, 1.4), "cold": Color(0.8, 0.82, 0.95, 0.8)},
	"ash": {"pic": "burn", "hot": Color(2.6, 1.5, 0.9), "cold": Color(0.85, 0.75, 0.72, 0.8)},
	"ice": {"pic": "frost", "hot": Color(1.7, 1.9, 2.1), "cold": Color(0.68, 0.78, 0.9, 0.6)},
	"shadow": {"pic": "shadow", "hot": Color(2.0, 1.5, 2.6), "cold": Color(0.85, 0.8, 0.95, 0.8)},
	"rot": {"pic": "acid", "hot": Color(1.7, 1.8, 1.3), "cold": Color(0.6, 0.68, 0.55, 0.66)},
	"shock": {"pic": "bolt", "hot": Color(2.2, 2.4, 2.8), "cold": Color(0.8, 0.85, 1.0, 0.78)},
	"light": {"pic": "light", "hot": Color(2.2, 2.0, 1.6), "cold": Color(0.72, 0.68, 0.62, 0.66)},
}
const FLAT = 0.8           # they lie on the table, a little squashed

static var marks = []       # [{"kind", "x", "y", "size", "seed", "born"}]: x, y and size as parts of the table's width/height
static var _battle = -1

static func most() -> int:
	return MOST if Drama.full() else MOST / 2

# ---------- what leaves a mark (pure) ----------

# region_of: Callable(step) -> the region whose element an ability's bolt carries. Returns [{"at", "kind", "size",
# "uid" or "nexus", "side"}], the biggest first, at most A_MOVE.
static func found(steps, region_of := Callable()) -> Array:
	if not Drama.on():
		return []
	var out = []
	var element = {}   # uid -> look of the bolt that reaches it
	for s in steps:
		if s["anim"] == "zap" and str(s.get("kind", "hurt")) in ["hurt", "curse"] and typeof(s.get("uid")) == TYPE_INT:
			var region = str(region_of.call(s)) if region_of.is_valid() else ""
			element[s["uid"]] = "shadow" if s["kind"] == "curse" else Deaths.look({"by": "zap"}, region)
	for s in steps:
		match s["anim"]:
			"hit", "death":
				if s.has("how"):
					continue
				var n = int(s.get("amount", 0))
				var stain = str(element.get(s["uid"], ""))
				if s["anim"] == "death":
					n = 6 + 3 * int(s.get("weight", 0)) if str(s.get("by", "")) != "fade" else 0
					if stain == "" and str(s.get("by", "")) in ["frozen", "curse"]:
						stain = Deaths.look(s, "")
				if stain != "" and n >= STAIN_HIT:
					out.append({"at": float(s["at"]), "kind": stain, "size": _size(n), "uid": s["uid"], "side": int(s.get("side", -1))})
				elif stain == "" and (n >= CRACK_HIT or s.get("thrown", false)):
					out.append({"at": float(s["at"]), "kind": "crack", "size": _size(max(n, CRACK_HIT)), "uid": s["uid"], "side": int(s.get("side", -1))})
			"nexus_hit":
				if int(s.get("amount", 0)) >= NEXUS_HIT:
					out.append({"at": float(s["at"]), "kind": "crack", "size": _size(int(s["amount"]) + 3), "nexus": int(s["side"]), "side": int(s["side"])})
			"summon":
				if s.get("fly", false) and int(s.get("weight", 0)) >= 3:
					out.append({"at": float(s["at"]) + Weight.impact_time(3, s.get("slam", false)), "kind": "stone", "size": 0.5, "uid": s["uid"], "side": int(s["side"])})
	out.sort_custom(func(a, b): return a["size"] > b["size"])
	var kept = []
	for m in out:   # one mark a unit: its hit and its death are one blow
		if kept.size() < A_MOVE and not kept.any(func(k): return k.get("uid", -9) == m.get("uid", -1)):
			kept.append(m)
	return kept

# A mark's width as a part of the table's height.
static func _size(amount) -> float:
	return clampf(0.24 + 0.013 * float(amount), 0.24, 0.44)

# ---------- the battle's marks ----------

static func begin(battle):
	if _battle != battle:
		_battle = battle
		marks = []

# Adds a mark (or grows the one of its kind already there). Returns the mark, or the grown one.
static func keep(kind: String, at: Vector2, size: float, seed_value: int) -> Dictionary:
	for m in marks.duplicate():
		if Vector2(m["x"], m["y"] * 0.6).distance_to(Vector2(at.x, at.y * 0.6)) >= NEAR:
			continue
		if m["kind"] != kind:
			marks.erase(m)   # another element takes the place over
		else:
			m["size"] = min(0.56, max(float(m["size"]), size) + 0.03)
			m["born"] = Time.get_ticks_msec()
			return m
	var m = {"kind": kind, "x": at.x, "y": at.y, "size": size, "seed": seed_value, "born": Time.get_ticks_msec()}
	marks.append(m)
	while marks.size() > most():
		var least = 0   # the smallest of the older half goes
		for i in range(marks.size() / 2):
			if float(marks[i]["size"]) < float(marks[least]["size"]):
				least = i
		marks.remove_at(least)
	return m

# ---------- drawing ----------

static func layer_of(table) -> Variant:
	return table.get_node_or_null("BoardScars") if is_instance_valid(table) else null

# Puts the battle's marks on a freshly built table.
static func lay(table, battle):
	begin(battle)
	if not Drama.on():
		return
	var l = Layer.new()
	l.name = "BoardScars"
	l.table = table
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	table.add_child(l)
	for m in marks:
		l.show_mark(m, 0.0, false, marks)
	table.draw.connect(l.place)   # the table redraws itself whenever its parts move

# Leaves a plan's new marks. where: Callable(mark) -> a global point.
static func leave(table, steps, region_of: Callable, where: Callable):
	var l = layer_of(table)
	if l == null:
		return
	var r = table.table_rect()
	if r.size.x <= 0:
		return
	for f in found(steps, region_of):
		var p = where.call(f)
		if p == Vector2.INF:
			continue
		var at = (table.get_global_transform().affine_inverse() * p - r.position) / r.size
		var m = keep(f["kind"], at.clamp(Vector2(0.08, 0.1), Vector2(0.92, 0.9)), f["size"], int(p.x * 13.0 + p.y * 7.0))
		l.show_mark(m, float(f["at"]), true, marks)

class Layer extends Control:
	var table
	var shown = []   # [mark, node]

	func show_mark(m, at: float, fresh: bool, kept: Array):
		for s in shown:   # it grew, or gave way to a new one: the old node goes as this one lands
			if is_instance_valid(s[1]) and (is_same(s[0], m) or not kept.any(func(k): return is_same(k, s[0]))):
				var gone = Drama.tween(s[1])
				gone.tween_interval(max(0.001, at))
				gone.tween_callback(s[1].queue_free)
				s[0] = {}
		shown = shown.filter(func(s): return not s[0].is_empty())
		var n = Mark.new()
		n.mark = m
		add_child(n)
		shown.append([m, n])
		n.build(at, fresh)
		place()

	func place():
		var r = table.table_rect()
		if r.size.x <= 0:
			return
		for s in shown:
			if is_instance_valid(s[1]):
				s[1].position = r.position + Vector2(s[0]["x"], s[0]["y"]) * r.size
				s[1].fit(float(s[0]["size"]) * min(r.size.y, r.size.x * 0.75))

# One mark: its painting, turned its own way. fit() sets its width in px.
class Mark extends Node2D:
	var mark
	var pic = null
	var width = 0.0
	static var _pics = {}      # path -> Texture2D, kept (eight of 384 px)
	static var _asked = {}

	func build(at: float, fresh: bool):
		var look = LOOKS[mark["kind"]]
		scale = Vector2(1.0, FLAT)
		pic = Sprite2D.new()
		pic.rotation_degrees = float(int(mark["seed"]) % 360)
		var cooled = clampf((Time.get_ticks_msec() - int(mark["born"])) / 1000.0 / COOL, 0.0, 1.0)
		pic.modulate = look["hot"].lerp(look["cold"], cooled if not fresh else 0.0)
		add_child(pic)
		_load(FOLDER % ("crater" if look["pic"] == "crack" and float(mark["size"]) >= CRATER else look["pic"]))
		if not is_inside_tree():
			return
		if fresh:
			visible = false
			mark["born"] = Time.get_ticks_msec() + int(at * 1000.0)
			var t = Drama.tween(self)
			t.tween_interval(max(0.001, at))
			t.tween_callback(func(): visible = true)
			t.tween_property(pic, "modulate", look["cold"], COOL).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		elif cooled < 1.0:
			var t = Drama.tween(self)
			t.tween_property(pic, "modulate", look["cold"], COOL * (1.0 - cooled))

	# Its picture, read on a loader thread the first time (it is asked for as the blow starts, before it lands).
	func _load(path: String):
		if _pics.has(path):
			pic.texture = _pics[path]
			return
		if not is_inside_tree():
			return
		if not _asked.has(path):
			_asked[path] = ResourceLoader.load_threaded_request(path) == OK
		if not _asked[path]:
			return
		var t = create_tween().set_loops(200)
		t.tween_interval(0.03)
		t.tween_callback(func():
			if not _pics.has(path) and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED:
				_pics[path] = ResourceLoader.load_threaded_get(path)
			if _pics.has(path):
				pic.texture = _pics[path]
				fit(width)
				t.kill())

	func fit(w: float):
		width = w
		if pic != null and pic.texture != null:
			pic.scale = Vector2.ONE * w / pic.texture.get_width()
