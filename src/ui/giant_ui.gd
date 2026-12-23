extends RefCounted
# What a giant boss (src/engine/giant.gd, src/adventure/giants.gd) looks like in a battle (2026-12-22, Thomas):
#  - Painting: the giant itself, behind its units, over the enemy's half of the table. It moves up or down to show the
#    part you aim at; a broken part stays dark and cracked.
#  - Row: one Plate per part along the top of the enemy's half, with the part's icon, name and health. A press aims at
#    it (again: back at the core, its Nexus); while a card waits for a target it also picks the enemy Nexus.
#  - steps/play: hits landing on a part, a part breaking off, the giant toppling.
# battle_screen.gd builds the first two on every redraw, battle_fx.gd calls the last two.
const UITheme = preload("res://src/ui/ui_theme.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")
const Juice = preload("res://src/ui/battle_juice.gd")
const Painted = preload("res://src/ui/vfx/painted_fx.gd")
const Giant = preload("res://src/engine/giant.gd")
const Giants = preload("res://src/adventure/giants.gd")

const AIM = Color("#ffd76a")
const BREAK = Color("#ff8a3c")
const HEALTH = Color("#e5484d")
const ASPECT = 1.5          # the paintings are 3 : 2 (tools/art/giant_art.py)
const PLATE_W = 190.0
const PLATE_GAP = 8.0
# The prompt in place of "your turn" until you have taken aim once (profile "giant_aimed").
const HINT = "A giant! Tap a part to aim there. Break it to end its power."

static func hint(ui) -> String:
	if ui.profile == null or ui.profile.get("giant_aimed", false) or Giant.faced_by(ui.game, ui.ME).is_empty():
		return ""
	return HINT

static func art(id) -> String:
	return ArtFolder.find("giants", str(id))

# What the pieces below share (inner classes can't reach this script's own functions).
class Kit:
	# Calls `place` whenever one of these controls, or anything it stands in, moves on the page.
	static func follow(ui, controls: Array, place: Callable):
		var seen = {}
		for c in controls:
			while is_instance_valid(c) and c is Control and c != ui and not seen.has(c):
				seen[c] = true
				c.item_rect_changed.connect(place)
				c = c.get_parent()

	static func power_text(db, part: Dictionary) -> String:
		var p = db.powers.get(str(part.get("power", "")), {})
		return str(p.get("text", "")).trim_prefix("Giant part. ")

	static func words(game, side: int, i: int) -> String:
		var g = game.players[side]["giant"]
		var part = g["parts"][i]
		var out = "%s\n%s" % [str(part["name"]), power_text(game.db, part)]
		if int(part["hp"]) <= 0:
			return "%s\nBroken: its power is gone." % str(part["name"])
		out += "\n%d of %d health." % [int(part["hp"]), int(part["max"])]
		if int(part.get("plating", 0)) > 0:
			out += " Plating: while it stands, every hit on the core deals %d less." % int(part["plating"])
		out += "\nBreak it to end this power and tear %d health off the core%s." % [int(round(float(part["max"]) * float(g.get("tear", 0)) / 100.0)),
			(" and %d off its guard" % int(g.get("wear", 0))) if game.players[side].has("guard") else ""]
		return out + ("\nYou are aiming at it. Press again to aim at the core." if int(g["aim"]) == i else "\nPress to aim: your hits on the enemy Nexus land here first.")

	# A press on part i: aim at it, or back at the core when it was aimed at already. While a card waits for a target and
	# may take the enemy Nexus, the press aims there and picks it. Aiming shows nothing hidden and costs nothing, so it
	# doesn't touch what you have picked (attackers, blocks) or the take-back of your last move.
	static func press(ui, i: int):
		if ui.watching or ui.game == null or not ui.held_move.is_empty():
			return
		var g = Giant.faced_by(ui.game, ui.ME)
		if g.is_empty() or i >= g["parts"].size() or int(g["parts"][i]["hp"]) <= 0:
			return
		var nexus = ui.game.nexus_id(ui.FOE)
		var picking = ui._is_target(nexus)
		var to = i if picking or int(g["aim"]) != i else Giant.CORE
		if ui.game.apply({"type": "aim", "player": ui.ME, "part": to}):
			if ui.profile != null:
				ui.profile["giant_aimed"] = true
			ui.sfx("click")
			if ui.run != null and ui.run.state.get("status", "") == "combat":
				ui.run.record_combat(ui.game.history)
				ui.save_run()
			if not picking:
				ui.tap_refresh(Callable(), "")
		if picking:
			ui._pick_target(nexus)

	static func reticle(on: CanvasItem, c: Vector2, r: float, col: Color):
		for k in range(4):
			var a = PI / 4.0 + k * PI / 2.0
			on.draw_arc(c, r, a - 0.5, a + 0.5, 10, Color(0, 0, 0, 0.6), 5.0, true)
			on.draw_arc(c, r, a - 0.5, a + 0.5, 10, col, 2.5, true)
			var d = Vector2.from_angle(k * PI / 2.0)
			on.draw_line(c + d * r * 0.72, c + d * r * 1.18, Color(0, 0, 0, 0.6), 5.0, true)
			on.draw_line(c + d * r * 0.72, c + d * r * 1.18, col, 2.5, true)

	static func cracks(on: CanvasItem, c: Vector2, reach: float, seed_value: int, wide = 1.4):
		var rng = RandomNumberGenerator.new()
		rng.seed = seed_value
		for i in range(7):
			var a = TAU * i / 7.0 + rng.randf_range(-0.3, 0.3)
			var p = c
			var line = PackedVector2Array([p])
			var far = reach * rng.randf_range(0.55, 1.0)
			for j in range(4):
				p += Vector2.from_angle(a + rng.randf_range(-0.5, 0.5)) * far / 4.0
				line.append(p)
			on.draw_polyline(line, Color(0.01, 0.01, 0.03, 0.9), wide * 2.8, true)
			on.draw_polyline(line, Color(BREAK, 0.85), wide, true)

static func words(game, side: int, i: int) -> String:
	return Kit.words(game, side, i)

static func press(ui, i: int):
	Kit.press(ui, i)

# ---------- the giant behind its units ----------
# Sideways the giant's painting is the battle's backdrop (backdrop.gd shows it in place of the region's, at no cost of
# its own) and this only marks it; upright, where a wide picture would lose its sides, it draws the painting itself
# over the enemy's half. The view tilts up or down to bring the part you aim at into the enemy's half.
class Painting extends Control:
	static var last = {}     # {"battle": serial, "pan": where the view looks now}: the next redraw glides on from there
	const FOOT_AT = 0.72     # an aimed part is brought this far down the enemy's half
	const UPRIGHT_WIDE = 1.2 # upright: the painting's width over the page's
	const UPRIGHT_ABOVE = 0.72   # and how much of its height stands over the centre line
	var ui = null
	var file = ""
	var giant = {}
	var spots = []           # one empty control per part, on its place in the painting (blows fly there)
	var frame = Rect2()      # the whole painting, in this control's own coordinates
	var fallen = 0.0         # 0..1: how far a toppled giant has sunk into the dark
	var hold_broken = {}     # part -> true while its break is still to be shown
	var glide = null
	var stay = 0.0           # seconds the view stands still first: blows are still landing on what it shows

	func setup(main, id: String, state: Dictionary):
		ui = main
		name = "GiantPainting"
		file = ArtFolder.find("giants", id)
		giant = state
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var own = Giants.giant(id).get("parts", [])
		for i in range(state["parts"].size()):
			var s = Control.new()
			s.name = "GiantSpot%d" % i
			s.mouse_filter = Control.MOUSE_FILTER_IGNORE
			s.size = Vector2(60, 60)
			var at = own[i].get("spot", [0.5, 0.3]) if i < own.size() else [0.5, 0.3]
			s.set_meta("at", Vector2(float(at[0]), float(at[1])))
			add_child(s)
			spots.append(s)
		if Giant.standing(state).is_empty():
			fallen = 1.0
		Kit.follow(ui, [self, ui.table_parts.get("line")], place)
		return self

	# The window in this control's coordinates, and where the centre line crosses it.
	func _view() -> Rect2:
		var inv = get_global_transform().affine_inverse()
		return Rect2(inv * ui.global_position, ui.size)

	func place():
		var line = ui.table_parts.get("line")
		if not is_inside_tree() or not is_instance_valid(line) or line.size.x <= 0:
			return
		var to = _pan_for(int(giant["aim"]))
		var from = float(last.get("pan", 0.0)) if last.get("battle", -1) == ui.battle_serial else to
		last = {"battle": ui.battle_serial, "pan": from}
		if glide != null and glide.is_valid():
			glide.kill()
		if absf(from - to) > 1.0 and Juice.flashes:
			look(from)
			glide = Juice._tw(self)
			if stay > 0.0:
				glide.tween_interval(stay)
			glide.tween_method(look, from, to, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		else:
			look(to)

	func _line_y() -> float:
		return (get_global_transform().affine_inverse() * ui.table_parts["line"].get_global_rect().get_center()).y

	# How far the view tilts down (pixels) to show part i; the core is the head, at the top.
	func _pan_for(i: int) -> float:
		if UITheme.upright or i < 0 or i >= spots.size():
			return 0.0
		var v = _view()
		var h = max(v.size.y, v.size.x / ASPECT)
		return clampf(spots[i].get_meta("at").y * h - (_line_y() - v.position.y) * FOOT_AT, 0.0, h - v.size.y)

	func look(pan: float):
		last["pan"] = pan
		var v = _view()
		if UITheme.upright:
			var w = v.size.x * UPRIGHT_WIDE
			frame = Rect2(v.get_center().x - w / 2.0, _line_y() - w / ASPECT * UPRIGHT_ABOVE, w, w / ASPECT)
		else:
			var h = max(v.size.y, v.size.x / ASPECT)
			frame = Rect2(v.get_center().x - h * ASPECT / 2.0, v.position.y - pan, h * ASPECT, h)
			if ui.backdrop != null:
				ui.backdrop.frame(ASPECT, pan)
		for s in spots:
			s.position = frame.position + s.get_meta("at") * frame.size - s.size / 2.0
		queue_redraw()

	func _draw():
		if frame.size.x <= 0:
			return
		if UITheme.upright and file != "":
			var tex = CardWidget.texture_for(self, file, frame.size.x)
			if tex != null:
				_paint(tex)
		if fallen > 0.0:
			draw_rect(_view(), Color(0.01, 0.01, 0.03, 0.5 * fallen))
		var aim = int(giant["aim"])
		for i in range(spots.size()):
			var c = spots[i].position + spots[i].size / 2.0
			if int(giant["parts"][i]["hp"]) <= 0 and not hold_broken.has(i):
				_wound(c, i)
			elif i == aim:
				Kit.reticle(self, c, 44.0 if not UITheme.upright else 36.0, AIM)

	# Upright: one mesh, melting into the region's painting at the top and into the table at the foot.
	func _paint(tex):
		var ys = [0.0, 0.16, 0.6, 0.8, 1.0]
		var pts = PackedVector2Array()
		var cols = PackedColorArray()
		var uvs = PackedVector2Array()
		var idx = PackedInt32Array()
		for j in range(5):
			for i in range(2):
				pts.append(frame.position + Vector2(i, ys[j]) * frame.size)
				uvs.append(Vector2(i, ys[j]))
				cols.append(Color(0.8, 0.8, 0.8, 0.0 if j == 0 or j == 4 else 1.0))
			if j < 4:
				var n = j * 2
				idx.append_array([n, n + 1, n + 2, n + 1, n + 3, n + 2])
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())

	func _wound(c: Vector2, i: int):
		var r = frame.size.y * 0.17
		var pts = PackedVector2Array([c])
		var cols = PackedColorArray([Color(0.01, 0.01, 0.03, 0.88)])
		var idx = PackedInt32Array()
		for k in range(18):
			pts.append(c + Vector2.from_angle(TAU * k / 18.0) * Vector2(r * 1.25, r))
			cols.append(Color(0.01, 0.01, 0.03, 0.0))
			idx.append_array([0, k + 1, (k + 1) % 18 + 1])
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols)
		Kit.cracks(self, c, r * 0.8, 17 + i)

# ---------- one part's plate ----------
class Plate extends Control:
	var ui = null
	var index = 0
	var part = {}
	var icon = ""
	var aimed = false
	var target = false     # a card waits for a target and may take the enemy Nexus
	var hp = 0             # what it shows: the animations let it fall as the blows land
	var flash = 0.0
	var over = false

	func setup(main, i: int):
		ui = main
		index = i
		name = "GiantPart%d" % i
		var g = ui.game.players[ui.FOE]["giant"]
		part = g["parts"][i]
		hp = int(part["hp"])
		aimed = int(g["aim"]) == i
		target = hp > 0 and ui._is_target(ui.game.nexus_id(ui.FOE))
		icon = ArtFolder.find("powers", str(part["power"]))
		mouse_filter = Control.MOUSE_FILTER_STOP
		if hp > 0 and not ui.watching:
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var text = Kit.words(ui.game, ui.FOE, i)
		tooltip_text = text
		mouse_entered.connect(func():
			over = true
			queue_redraw()
			ui._on_inspect(text))
		mouse_exited.connect(func():
			over = false
			queue_redraw())
		gui_input.connect(func(e):
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				accept_event()
				Kit.press(ui, i))
		return self

	func show_hp(n):
		hp = int(n)
		queue_redraw()

	func set_flash(f: float):
		flash = f
		queue_redraw()

	func _draw():
		var broken = hp <= 0
		var r = Rect2(Vector2.ZERO, size)
		var rim = AIM if aimed and not broken else (Color("#6ab0ff") if target else (Color(BREAK, 0.55) if broken else Color(1, 1, 1, 0.55 if over else 0.28)))
		draw_style_box(UITheme.box(Color(0.012, 0.018, 0.06, 0.9), rim, 2 if aimed or target else 1, 9), r)
		var side = size.y - 6.0
		var pic = Rect2(3, 3, side, side)
		var tex = CardWidget.texture_for(self, icon, side) if icon != "" else null
		if tex != null:
			draw_texture_rect(tex, pic, false, Color(0.3, 0.28, 0.32) if broken else Color.WHITE)
		if broken:
			Kit.cracks(self, pic.get_center(), side * 0.62, 31 + index, 1.2)
		var x = pic.end.x + 8.0
		var w = size.x - x - 8.0
		var f = UITheme.ui_font(700, 1)
		if f == null:
			f = ThemeDB.fallback_font
		var fs = UITheme.fs(12)
		var title = str(part["name"]).trim_prefix("The ").to_upper()
		while fs > 9 and f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w:
			fs -= 1
		draw_string(f, Vector2(x, size.y * 0.42), title, HORIZONTAL_ALIGNMENT_LEFT, w, fs, Color(1, 1, 1, 0.45) if broken else (AIM if aimed else Color("#e8ecff")))
		var bar = Rect2(x, size.y * 0.56, w, size.y * 0.28)
		if broken:
			draw_string(f, Vector2(x, bar.end.y), "BROKEN", HORIZONTAL_ALIGNMENT_LEFT, w, UITheme.fs(12), BREAK)
		else:
			draw_style_box(UITheme.box(Color(0, 0, 0, 0.6), Color(1, 1, 1, 0.12), 1, 4), bar)
			var k = clampf(float(hp) / max(1.0, float(part["max"])), 0.0, 1.0)
			draw_style_box(UITheme.box(HEALTH.lerp(Color.WHITE, flash * 0.7), Color(1, 1, 1, 0.25), 0, 4), Rect2(bar.position, Vector2(max(6.0, bar.size.x * k), bar.size.y)))
			var n = "%d / %d" % [hp, int(part["max"])]
			var ns = int(clampf(bar.size.y - 2.0, 10.0, 15.0))
			var nw = f.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, ns).x
			var at = Vector2(bar.get_center().x - nw / 2.0, bar.get_center().y + ns * 0.36)
			draw_string_outline(f, at, n, HORIZONTAL_ALIGNMENT_LEFT, -1, ns, 4, Color(0, 0, 0, 0.8))
			draw_string(f, at, n, HORIZONTAL_ALIGNMENT_LEFT, -1, ns, Color.WHITE)
			if int(part.get("plating", 0)) > 0:   # its plating, on a small shield over the icon's corner
				var s = pic.end - Vector2(20, 22)
				var pts = PackedVector2Array([s, s + Vector2(19, 0), s + Vector2(19, 12), s + Vector2(9.5, 21), s + Vector2(0, 12)])
				draw_colored_polygon(pts, Color("#2b3658"))
				pts.append(pts[0])
				draw_polyline(pts, Color("#b9c8ea"), 1.4, true)
				draw_string(f, s + Vector2(3, 13), "-%d" % int(part["plating"]), HORIZONTAL_ALIGNMENT_CENTER, 13, 12, Color.WHITE)
		if aimed and not broken:
			Kit.reticle(self, pic.get_center(), side * 0.36, AIM)

# ---------- the row of plates ----------
class Row extends Control:
	var ui = null
	var plates = []
	var strip = null    # the enemy hand's strip over the table
	var bar = null      # the battle bar (sideways the plates stand over the strip and the bar's empty middle)
	var room = null     # upright: the free band over the table

	func setup(main, hand_strip, battle_bar, upright_room):
		ui = main
		strip = hand_strip
		bar = battle_bar
		room = upright_room
		name = "GiantParts"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		for i in range(ui.game.players[ui.FOE]["giant"]["parts"].size()):
			var p = Plate.new().setup(ui, i)
			add_child(p)
			plates.append(p)
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		Kit.follow(ui, [self, strip, bar, room], place)
		return self

	func place():
		if not is_inside_tree() or not is_instance_valid(strip) or strip.size.x <= 0:
			return
		var inv = get_global_transform().affine_inverse()
		var top = Vector2(inv * strip.global_position)
		var area = Rect2(top, strip.size)
		if is_instance_valid(room):
			area.position.y = (inv * room.global_position).y
			area.size.y = max(room.size.y, 40.0)
		elif is_instance_valid(bar):
			area.position.y = (inv * bar.global_position).y
			area.size.y = top.y + strip.size.y - area.position.y
		var n = plates.size()
		var w = min(PLATE_W, (area.size.x - PLATE_GAP * (n - 1)) / n)
		var h = clampf(area.size.y - 4.0, 36.0, 60.0)
		var at = Vector2(area.get_center().x - (w * n + PLATE_GAP * (n - 1)) / 2.0, area.position.y + (area.size.y - h) / 2.0)
		for i in range(n):
			plates[i].position = at + Vector2(i * (w + PLATE_GAP), 0)
			plates[i].size = Vector2(w, h)
			plates[i].queue_redraw()

static func row_width(parts: int) -> float:
	return PLATE_W * parts + PLATE_GAP * (parts - 1)

# ---------- the moments ----------
# What the parts took, put where the blows land: a strike or bolt that hit a part flies at it, not at the Nexus.
static func steps(events: Array, out: Array, full: bool) -> Array:
	var more = []
	var blows = landings(events, out, "part_hit")
	var last = 0.3
	for i in range(events.size()):
		var e = events[i]
		var t = str(e.get("t", ""))
		if t == "part_hit":
			var by = blows[i]["by"]
			if by != null:
				by["part"] = int(e["part"])
				by["giant"] = int(e["p"])
			var at = float(blows[i]["at"]) if by != null else last
			last = max(last, at)
			more.append({"anim": "part_hit", "at": at, "side": int(e["p"]), "part": int(e["part"]), "amount": int(e["amount"]), "left": int(e["left"]), "full": full})
		elif t == "part_break":
			more.append({"anim": "part_break", "at": last + 0.08, "side": int(e["p"]), "part": int(e["part"]), "full": full})
		elif t == "giant_topple":
			more.append({"anim": "giant_topple", "at": last + 0.75, "side": int(e["p"]), "full": full})
	return out + more

# The strike or bolt in the plan behind each event of `kind`, a blow meant for a Nexus that something else took (a giant's
# part, a wild monster): {event index: {"by": its step or null, "at": when it lands (0 when no step shows it)}}.
static func landings(events: Array, out: Array, kind: String) -> Dictionary:
	var lunges = out.filter(func(st): return st["anim"] == "lunge" and st.has("nexus"))
	var bolts = out.filter(func(st): return st["anim"] == "zap" and st.has("nexus") and not st.has("monster"))
	var found = {}
	var li = 0      # Nexus strikes seen so far
	var zi = -1     # the last bolt at a Nexus
	for i in range(events.size()):
		var t = str(events[i].get("t", ""))
		if t == "strike" and events[i].has("nexus"):
			li += 1
		elif t == "zap" and events[i].has("nexus"):
			zi += 1
		elif t == kind:
			var at = 0.0
			var by = null
			if i > 0 and str(events[i - 1].get("t", "")) == "zap" and events[i - 1].has("nexus"):
				by = bolts[zi] if zi >= 0 and zi < bolts.size() else null
				if by != null:
					at = float(by["at"]) + float(by.get("flight", 0.3))
			else:
				for j in range(i + 1, min(i + 6, events.size())):
					if str(events[j].get("t", "")) == "strike" and events[j].has("nexus"):
						by = lunges[li] if li < lunges.size() else null
						if by != null:
							at = float(by["at"]) + LAND
						break
			found[i] = {"by": by, "at": at}
	return found

const LAND = 0.13   # BattleFx.LUNGE_IN: from a strike's start to its landing

# Where a blow at a giant's part flies to (BattleFx._target_point), null for any other blow.
static func aim_point(s: Dictionary, giants: Array) -> Variant:
	if not s.has("giant"):
		return null
	var g = giants[int(s["giant"])] if int(s["giant"]) < giants.size() else null
	if g == null or not is_instance_valid(g.get("painting")) or int(s["part"]) >= g["painting"].spots.size():
		return null
	return g["painting"].spots[int(s["part"])]

# Before anything moves: plates show what they had, breaks and the fall are still to come.
static func hold(plan: Array, giants: Array):
	for i in range(plan.size() - 1, -1, -1):
		var s = plan[i]
		var g = giants[int(s["side"])] if s["anim"] in ["part_hit", "part_break", "giant_topple"] else null
		if g == null or g.is_empty():
			continue
		g["painting"].stay = max(g["painting"].stay, float(s["at"]) + (1.0 if s["anim"] == "giant_topple" else 0.6))
		if s["anim"] == "giant_topple":
			g["painting"].fallen = 0.0
			continue
		if s["anim"] == "part_break":
			g["painting"].hold_broken[int(s["part"])] = true
			g["painting"].queue_redraw()
			continue
		g["row"].plates[int(s["part"])].show_hp(int(s["left"]) + int(s["amount"]))

# The middle of the enemy's half of the table, on the screen.
static func middle(painting) -> Vector2:
	var a = painting.ui.table_parts["foe_back"].get_global_rect()
	return Vector2(a.get_center().x, (a.position.y + painting.ui.table_parts["line"].get_global_rect().get_center().y) / 2.0)

static func play(layer: Control, s: Dictionary, g: Dictionary):
	if g.is_empty() or not is_instance_valid(g["painting"]):
		return
	var at = float(s["at"])
	var painting = g["painting"]
	if s["anim"] == "giant_topple":
		var t = Juice._tw(painting)
		t.tween_interval(at)
		var from = float(Painting.last.get("pan", 0.0))
		t.tween_method(func(f):   # it sinks: the view slides up past it as the dark comes over it
			painting.fallen = f
			painting.look(from - 40.0 * f if not UITheme.upright else 0.0), 0.0, 1.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_method(func(f): painting.look(from - 40.0 * f if not UITheme.upright else 0.0), 1.0, 0.0, 0.4).set_trans(Tween.TRANS_SINE)
		var c = middle(painting)
		for k in [-0.28, 0.0, 0.28]:
			Painted.play(layer, "impact_huge", c + Vector2(painting.size.x * k, 60.0), at + 0.42 + absf(k) * 0.3, {"scale": 1.0, "seed": 3 + int(k * 10.0)})
		return
	var i = int(s["part"])
	var plate = g["row"].plates[i]
	var spot = painting.spots[i].get_global_rect().get_center()
	if s["anim"] == "part_hit":
		var t = Juice._tw(plate)
		t.tween_interval(at)
		t.tween_callback(plate.show_hp.bind(int(s["left"])))
		t.tween_method(plate.set_flash, 1.0, 0.0, 0.35)
		var big = int(s["amount"]) >= 5
		Painted.play(layer, "nexus_hit", spot, at, {"seed": int(s["amount"]) + i, "scale": 0.9 if big else 0.65})
		Juice.ring(layer, spot, BREAK, at, 1.3)
		Juice.callout(layer, "-%d" % int(s["amount"]), spot, at, Color("#ff6a5a"), 40 if big else 32, false, "", 0.45)
		return
	var size = Vector2(150, 120)
	Juice.shatter(layer, Rect2(spot - size / 2.0, size), BREAK, at, 7 + i, 1.5)
	Juice.shatter(layer, plate.get_global_rect(), Color("#c9d4f2"), at, 21 + i, 0.8)
	Painted.play(layer, "shatter", spot, at, {"scale": 1.5, "seed": 5 + i})
	if s["full"]:
		Painted.play(layer, "impact_huge", spot, at, {"scale": 0.9, "seed": 11 + i})
		Juice.screen_flash(layer, Color(1.0, 0.75, 0.4), at, 0.22)
	Juice.callout(layer, "%s BROKEN" % str(plate.part["name"]).trim_prefix("The ").to_upper(), middle(painting), at + 0.05, BREAK,
		44 if not UITheme.upright else 32, s["full"], "Its power is gone", 0.75)
	var t = Juice._tw(painting)
	t.tween_interval(at)
	t.tween_callback(func():
		painting.hold_broken.erase(i)
		painting.queue_redraw())
