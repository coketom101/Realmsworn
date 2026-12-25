extends Control
# The battle screen's pointer layer: the targeting arrow and drag-to-play.
# - Arrow: while a spell waits for a target, or a chosen attacker (Challenger) or blocker waits for its enemy,
#   a curved arrow runs from that card to the pointer and snaps to valid targets (gold) or turns red over others.
# - Drag: press a hand card and move it. A card without a target follows the pointer and is played when dropped
#   above the hand; a card that needs a target rises in place and aims the arrow, and is played on the target it is
#   dropped on. Dropping anywhere else puts the card back. Clicking still works as before.
# It never changes the battle: the host (main.gd) turns a drop into an action and runs it through _do().
# Host interface: aim_source() -> {"from": Control, "valid": Callable(uid)} or {}; target_widgets (uid -> widget);
# hand_top() -> global y of the hand; drag_plan(i) -> {"targeted": bool, "valid": Callable(uid)} or {};
# drop_zone() -> global Rect2 of your board; landing_place(i) -> where hand card i would land (card_pull.gd).

const UITheme = preload("res://src/ui/ui_theme.gd")
const CardWeight = preload("res://src/ui/card_weight.gd")
const CardPull = preload("res://src/ui/card_pull.gd")   # a dragged card is drawn to its place or its target
const DRAG_START = 12.0          # pixels the pointer must move before a press becomes a drag
const COL_AIM = Color(0.55, 0.80, 1.0)
const COL_HOT = Color("#f3d48a")
const COL_BAD = Color(1.0, 0.42, 0.38)

var host = null
var pressing = false
var dragging = false
var press_at = Vector2.ZERO
var drag_i = -1
var drag_w = null
var drag_targeted = false
var drag_valid = Callable()
var grab = Vector2.ZERO
var hot_uid = -1          # the valid target under the pointer, or -1
var _phase = 0.0
var pull = CardPull.new()
var _glow = Control.new()  # the place a dragged card is pulled to, drawn under that card (its z_index is 30)
var _magnet = -1          # the target the arrow holds on to while you drag (CardPull.nearest)
var _snap = 0.0           # 0-1: how far the arrow's tip has jumped to it
var _snap_to = Vector2.ZERO
var _strain = Vector2.ZERO   # how far a card with a target leans out of the hand
var _pointer = Vector2.ZERO  # where the drag's pointer is (a finger's place too)
var _rise = 0.0           # 0-1: how far it has come up out of the hand

func _init():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 40
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.z_as_relative = false
	_glow.z_index = 29
	_glow.draw.connect(func(): pull.draw(_glow, _glow.global_position, _phase))
	add_child(_glow)

func _process(delta):
	_phase = fmod(_phase + delta * 1.6, 1.0)
	_swing(delta)
	pull.step(delta, dragging and not drag_targeted)
	if pull.near > 0.0 or _glow.visible:
		_glow.visible = pull.near > 0.0
		_glow.queue_redraw()
	_snap = move_toward(_snap, 1.0 if hot_uid != -1 else 0.0, delta * 11.0)
	if host != null:
		host.check_restored_hover()
	if dragging or not _arrow_source().is_empty() or (host != null and (not host.preview.is_empty() or (host.game != null and not host.game.stack.is_empty()))):
		queue_redraw()

# ---------- drag ----------
func press(i, w, pos):
	pressing = true
	dragging = false
	press_at = pos
	drag_i = i
	drag_w = w

func motion(pos):
	_pointer = pos
	if not pressing or not is_instance_valid(drag_w):
		return
	if not dragging:
		if pos.distance_to(press_at) < DRAG_START:
			return
		var plan = host.drag_plan(drag_i) if host != null else {}
		if plan.is_empty():
			pressing = false
			if host != null and host.has_method("refuse_card"):
				host.refuse_card(drag_i)   # a card that can't be played says no instead of doing nothing
			return
		dragging = true
		_tier = CardWeight.tier_of_info(drag_w.info) if "info" in drag_w else 0
		_hold = CardWeight.hold(_tier)
		host._hide_inspect()
		drag_targeted = plan["targeted"]
		drag_valid = plan["valid"]
		drag_w.stop_lift()
		if drag_w.has_method("_tilt_end"):
			drag_w._tilt_end()   # the drag's own swing and shadow take over from the hover tilt
		drag_w.held = true
		drag_w.z_index = 30
		drag_w.pivot_offset = drag_w.size / 2
		_magnet = -1
		_strain = Vector2.ZERO
		_rise = 0.0
		_sank = false
		if not drag_targeted:
			_lift_out(drag_w)
			pull.begin(host, drag_i)
		grab = pos - _place(drag_w)
		_goal = _place(drag_w)
		_at = _goal
		if host.has_method("sfx"):
			host.sfx(CardWeight.heft_sound(_tier))
		var lift_time = float(_hold["pick_time"])
		var t = drag_w.create_tween().set_parallel(true)
		t.tween_property(drag_w, "rotation_degrees", 0.0, 0.08)
		if drag_targeted:
			# the card rises out of the hand and the arrow takes over (a dear card rises more slowly)
			var home = drag_w.lift_home if drag_w.lift_home != null else drag_w.position
			if not _strains():   # (else _lean_out moves it)
				t.tween_property(drag_w, "position", home + Vector2(0, -44), lift_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			t.tween_property(drag_w, "scale", Vector2(1.12, 1.12), lift_time)
			for uid in host.target_widgets:
				var tw = host.target_widgets[uid]
				if is_instance_valid(tw) and drag_valid.call(uid):
					tw.mark = "target"
					tw.queue_redraw()
		else:
			# picked up off the hand: a little bigger, with its shadow below it on the table. A dear card is heaved:
			# it sags for a moment before it comes up, and it is held lower (a closer, darker shadow)
			var pick = float(_hold["pick"])
			var dip = float(_hold["dip"])
			if dip < 1.0 and not UITheme.reduced_motion:
				var heave = drag_w.create_tween()
				heave.tween_property(drag_w, "scale", Vector2(pick, pick * dip), lift_time * 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				heave.tween_property(drag_w, "scale", Vector2(pick, pick), lift_time * 0.65).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			else:
				t.tween_property(drag_w, "scale", Vector2(pick, pick), lift_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			_lean_target = 0.0
			_last_x = pos.x
			if not UITheme.reduced_motion:
				_drag_shadow = CardWeight.Shadow.new()
				_drag_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
				_drag_shadow.show_behind_parent = true
				_drag_shadow.size = drag_w.size
				_drag_shadow.height = float(_hold["shadow"])
				drag_w.add_child(_drag_shadow)
			_leave_gap()
	if dragging and not drag_targeted:
		_goal = pos - grab
		_clear_table(pos.y < host.hand_top())
		if not UITheme.reduced_motion:
			_goal = pull.toward(_goal, drag_w.size, pos, host.hand_top())
			if pull.takes_hold():
				CardPull.tick(host, self)
		else:
			pull.toward(_goal, drag_w.size, pos, host.hand_top())   # its place still lights up
		if not is_inside_tree() or UITheme.reduced_motion:
			_at = _goal
			_set_place(drag_w, _goal)   # no frames to follow in (tests) or no motion wanted: it sits on the pointer
		# the card swings with the motion like a held card with weight: it leans the way it is pulled
		var reach = float(_hold["max"])
		_lean_target = clamp(_lean_target + (pos.x - _last_x) * float(_hold["lean"]), -reach, reach)
	elif dragging:
		var found = _pull_target(pos)
		if found != _magnet:
			_magnet = found
			if found != -1:
				CardPull.tick(host, self)
	_last_x = pos.x
	queue_redraw()

# The target a dragged card means: the one under the pointer, else the nearest one it is close to. Straight over
# something that is no target, or over the hand, it means none.
func _pull_target(pos) -> int:
	var under = _target_at(pos)
	if under != -1:
		return under if drag_valid.call(under) else -1
	if host == null or pos.y >= host.hand_top():
		return -1
	var rects = {}
	for uid in host.target_widgets:
		var w = host.target_widgets[uid]
		if is_instance_valid(w) and w.is_visible_in_tree() and drag_valid.call(uid):
			rects[uid] = w.get_global_rect()
	return CardPull.nearest(pos, rects, _magnet)

# While the held card is over the table the rest of the hand sinks, or it would hide the places in your own row (the
# button holds the mouse on the held card, so the hand does not notice that the pointer has left it).
var _sank = false
func _clear_table(over: bool):
	if not host.has_method("set_hand_peek"):
		return
	if over and host.hand_peek_on:   # (asked every time: passing over the other cards on the way out raises it again)
		_sank = true
		host.set_hand_peek(false)
	elif not over and _sank:
		_sank = false
		host.set_hand_peek(true)

# Ends a drag. Returns the action to run, or {} when the card goes back.
func release(pos):
	pressing = false
	if not dragging:
		return {}
	dragging = false
	_drop_shadow()
	_drop_gap()
	var act = {}
	if drag_targeted:
		var uid = _pull_target(pos)
		if uid != -1:
			act = {"type": "play", "player": 0, "index": drag_i, "target": uid}
	elif host != null and pos.y < host.hand_top():
		act = {"type": "play", "player": 0, "index": drag_i}
		pull.played()
	_magnet = -1
	if act.is_empty():
		_put_back()
	queue_redraw()
	return act

# How far a held card leans and how fast it follows come from its weight (CardWeight.HOLD): a cheap card stays
# under the pointer and flicks about, a dear one trails behind, swings wider and settles slowly.
var _lean_target = 0.0
var _last_x = 0.0
var _drag_shadow = null
var _tier = 0
var _hold = CardWeight.hold(0)
var _goal = Vector2.ZERO   # where the held card wants to be (the pointer less the grab point)
var _at = Vector2.ZERO     # where the held card is on the screen (kept here: the hand under it may slide away)

# Each frame of a drag: the card catches up with the pointer as fast as its weight allows, the lean fades as the
# pointer slows, and the card turns towards it (slower for heavy cards).
func _swing(delta):
	if dragging and drag_targeted and _strains() and is_instance_valid(drag_w):
		_lean_out(delta)
	if not dragging or drag_targeted or not is_instance_valid(drag_w):
		return
	if UITheme.reduced_motion:
		drag_w.rotation_degrees = 0.0
		_at = _goal
		_set_place(drag_w, _goal)
		return
	_at = CardWeight.follow(_at, _goal, delta, _tier)
	_set_place(drag_w, _at)
	_lean_target *= exp(-delta * float(_hold["settle"]))
	drag_w.rotation_degrees = lerp(drag_w.rotation_degrees, _lean_target, min(1.0, delta * float(_hold["turn"])))
	if is_instance_valid(_drag_shadow):
		_drag_shadow.height = float(_hold["shadow"]) * (1.0 - 0.7 * pull.held / CardPull.GRIP)   # it comes down to its place
		_drag_shadow.lean = clamp(-_lean_target / float(_hold["max"]), -1.0, 1.0)

func _strains() -> bool:
	return is_inside_tree() and not UITheme.reduced_motion

# A card with a target stays by your hand while the arrow aims: it rises, leans towards the pointer, and once a
# target is found it strains towards that as if pulled (a dear card slower, like everything it does).
func _lean_out(delta):
	_rise = min(1.0, _rise + delta / float(_hold["pick_time"]))
	var home = drag_w.lift_home if drag_w.lift_home != null else drag_w.position
	var hot = _magnet != -1 and is_instance_valid(host.target_widgets.get(_magnet))
	var to = host.target_widgets[_magnet].get_global_rect().get_center() if hot else _pointer
	var way = (to - _place(drag_w) - drag_w.size / 2.0).normalized()
	var k = 1.0 - exp(-delta * minf(22.0, float(_hold["follow"])))
	_strain = _strain.lerp(way * (CardPull.STRAIN_HOT if hot else CardPull.STRAIN), k)
	var up = 1.0 - (1.0 - _rise) * (1.0 - _rise)
	drag_w.position = home + Vector2(0, -44) * up + _strain
	drag_w.rotation_degrees = lerp(drag_w.rotation_degrees, way.x * (11.0 if hot else 5.0), k)

func _drop_shadow():
	if is_instance_valid(_drag_shadow):
		_drag_shadow.queue_free()
	_drag_shadow = null

func over_board(pos):
	return host != null and pos.y < host.hand_top()

# astralab leaves a greyed place in the hand where the picked-up card was, so you see where it goes back to.
var _gap = null

func _leave_gap():
	_drop_gap()
	var parent = drag_w.get_parent()
	if parent == null:
		return
	_gap = HandGap.new()
	_gap.name = "HandGap"
	_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gap.size = drag_w.size
	_gap.pivot_offset = drag_w.size / 2
	_gap.position = drag_w.lift_home if drag_w.lift_home != null else drag_w.position
	_gap.rotation_degrees = drag_w.lift_rot if "lift_rot" in drag_w else 0.0
	parent.add_child(_gap)
	parent.move_child(_gap, drag_w.get_index())
	if is_inside_tree() and not UITheme.reduced_motion:
		_gap.modulate.a = 0.0
		_gap.create_tween().tween_property(_gap, "modulate:a", 1.0, 0.12)

func _drop_gap():
	if is_instance_valid(_gap):
		_gap.queue_free()
	_gap = null

class HandGap extends Control:
	func _draw():
		var box = StyleBoxFlat.new()
		box.bg_color = Color(0.55, 0.6, 0.72, 0.1)
		box.border_color = Color(0.75, 0.8, 0.92, 0.35)
		box.set_border_width_all(2)
		box.set_corner_radius_all(int(max(6.0, size.x * 0.07)))
		draw_style_box(box, Rect2(Vector2.ZERO, size))

# A card held off the hand no longer moves with it: the hand sinks when the pointer leaves it, and a held card
# riding along would jolt every time. top_level keeps it on the screen where the drag puts it.
# Positions are the card's own position on the screen (its top-left before its pivot turns or scales it), so a
# leaning, swelling card does not drift. global_position would read back the scaled corner instead.
func _lift_out(w):
	var parent = w.get_parent()
	var g = parent.get_global_transform() * w.position if parent is CanvasItem else w.position
	w.top_level = true
	w.position = g

func _lift_in(w):
	if not w.top_level:
		return
	var parent = w.get_parent()
	var local = parent.get_global_transform().affine_inverse() * w.position if parent is CanvasItem else w.position
	w.top_level = false
	w.position = local

func _place(w) -> Vector2:
	if w.top_level:
		return w.position
	var parent = w.get_parent()
	return parent.get_global_transform() * w.position if parent is CanvasItem else w.position

func _set_place(w, at: Vector2):
	if w.top_level:
		w.position = at
	else:
		var parent = w.get_parent()
		w.position = parent.get_global_transform().affine_inverse() * at if parent is CanvasItem else at

func _put_back():
	if not is_instance_valid(drag_w):
		return
	_lift_in(drag_w)
	drag_w.held = false
	drag_w.z_index = 0
	var home = drag_w.lift_home if drag_w.lift_home != null else drag_w.position
	# a cheap card springs back into place; a dear one drops back without a bounce and lands with a soft thud
	var back = float(_hold["back"])
	var t = drag_w.create_tween().set_parallel(true)
	if _tier >= 2:
		t.tween_property(drag_w, "position", home, back).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		if host != null and host.has_method("sfx") and not drag_targeted:
			t.tween_callback(host.sfx.bind(CardWeight.sound_of(0))).set_delay(back)
	else:
		t.tween_property(drag_w, "position", home, back).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(drag_w, "scale", Vector2.ONE, back)
	t.tween_property(drag_w, "rotation_degrees", drag_w.lift_rot, back)
	if drag_targeted and host != null:
		t.chain().tween_callback(host._refresh)   # clears the target highlights

# ---------- arrow ----------
# {"from": Control, "valid": Callable} for the arrow now, or {}.
func _arrow_source():
	if dragging and drag_targeted and is_instance_valid(drag_w):
		return {"from": drag_w, "valid": drag_valid}
	if dragging or host == null:
		return {}
	var s = host.aim_source()
	if s.is_empty() or not is_instance_valid(s.get("from")):
		return {}
	return s

func _target_at(pos):
	if host == null:
		return -1
	for uid in host.target_widgets:
		var w = host.target_widgets[uid]
		if is_instance_valid(w) and w.is_visible_in_tree() and w.get_global_rect().has_point(pos):
			return uid
	return -1

func _draw():
	_draw_clashes()
	_draw_stack()
	_draw_picks()
	_draw_aim()
	_draw_preview(current_preview())

# The outcome to show now: the card you are aiming or dragging (CombatPreview.predict_play through
# host.play_preview), else the fight you are setting up (host.preview), else nothing.
func current_preview():
	if host == null:
		return {}
	if dragging:
		if drag_targeted:
			return host.play_preview(drag_i, hot_uid) if hot_uid != -1 else {}
		return host.play_preview(drag_i, -1) if over_board(_pointer) else {}
	if host.selected_hand != -1:
		return host.play_preview(host.selected_hand, hot_uid) if hot_uid != -1 else {}
	return host.preview

func _draw_aim():
	var mouse = _pointer if dragging else get_global_mouse_position()   # (a finger's drag does not always move the mouse)
	if dragging and not drag_targeted and host != null:
		var zone = host.drop_zone()
		if zone.size.x > 0:
			var on = over_board(mouse)
			var r = Rect2(zone.position - global_position, zone.size).grow(4)
			var col = COL_HOT if on else COL_AIM
			for i in range(3):
				var box = StyleBoxFlat.new()
				box.draw_center = i == 0
				# a card with a place of its own lights that (card_pull.gd), the whole board only faintly
				var placed = on and pull.place.get("slot", false)
				box.bg_color = Color(col, (0.02 if placed else 0.06) if on else 0.0)
				box.border_color = Color(col, ((0.3 if placed else 0.55) if on else 0.18) - i * 0.15)
				box.set_border_width_all(2)
				box.set_corner_radius_all(18 + i * 3)
				box.anti_aliasing = true
				draw_style_box(box, r.grow(i * 4))
	var src = _arrow_source()
	if src.is_empty():
		hot_uid = -1
		_snap = 0.0
		return
	var from = src["from"].get_global_rect()
	var a = Vector2(from.get_center().x, from.position.y + min(from.size.y * 0.25, 30.0))
	var b = mouse
	var col = COL_AIM
	hot_uid = -1
	var under = _pull_target(mouse) if dragging else _target_at(mouse)
	if dragging and under == -1:
		under = _target_at(mouse)   # (red over what is no target)
	if under != -1:
		var tw = host.target_widgets[under]
		if src["valid"].call(under):
			hot_uid = under
			_snap_to = tw.get_global_rect().get_center()
			col = COL_HOT
			draw_rect(Rect2(tw.get_global_rect().position - global_position, tw.get_global_rect().size).grow(6), Color(COL_HOT, 0.5), false, 3.0)
		else:
			col = COL_BAD
	if _snap > 0.0 or hot_uid != -1:   # the tip jumps the last bit to its target, and lets go again
		b = mouse.lerp(_snap_to, 1.0 if UITheme.reduced_motion or not is_inside_tree() else ease(_snap, 0.35))
	_arrow(a - global_position, b - global_position, col)

# ---------- battle lane: a crossed-blades mark between each attacker and its blocker ----------
func _draw_clashes():
	if host == null or host.game == null or not host.has_method("combat_pairs"):
		return
	for p in host.combat_pairs():
		var a = host.unit_widgets.get(p["a"])
		var b = host.unit_widgets.get(p["b"])
		if not is_instance_valid(a) or not is_instance_valid(b):
			continue
		var ra = a.get_global_rect()
		var rb = b.get_global_rect()
		var top = ra if ra.position.y < rb.position.y else rb
		# on the top card's bottom edge, between its stat gems, clear of the prompt line
		var c = Vector2(top.get_center().x, top.end.y + 2) - global_position
		clash_mark(self, c, 15.0)

# Two crossed blades in a gold-rimmed disc.
static func clash_mark(ci, c, s):
	ci.draw_circle(c, s * 1.25, Color(0.05, 0.03, 0.08, 0.92))
	ci.draw_arc(c, s * 1.25, 0, TAU, 32, COL_HOT, 2.0, true)
	var steel = Color(0.92, 0.9, 0.86)
	for d in [Vector2(1, 1), Vector2(-1, 1)]:
		var n = d.normalized()
		ci.draw_line(c - n * s * 0.85, c + n * s * 0.7, steel, 2.5, true)
		var guard = Vector2(-n.y, n.x) * s * 0.32
		var at = c + n * s * 0.45
		ci.draw_line(at - guard, at + guard, COL_HOT, 2.0, true)

# ---------- spell telegraphs: an arrow from each waiting spell to its target ----------
const COL_ENEMY_SPELL = Color(0.82, 0.5, 1.0)

func _draw_stack():
	if host == null or host.game == null or host.game.stack.is_empty():
		return
	var font = ThemeDB.fallback_font
	var top = host.board_rows[1]
	var bottom_y = host.hand_top()
	var i = 0
	for item in host.game.stack:
		# a multi-target spell points at every pick; the name rides on the first arrow
		var aims = item.get("targets", [])
		if aims.size() < 2:
			aims = [item.get("target", -1)]
		var named = false
		for t in aims:
			var tw = host.target_widgets.get(t)
			if not is_instance_valid(tw) or not is_instance_valid(top):
				continue
			var enemy = item["player"] != 0
			var x = top.get_global_rect().get_center().x + (i - (host.game.stack.size() - 1) / 2.0) * 60.0
			var from = Vector2(x, top.get_global_rect().position.y - 18) if enemy else Vector2(x, bottom_y)
			var sv = host.get("stack_view")
			if sv != null and is_instance_valid(sv) and sv.card_point(i) != Vector2.ZERO:
				from = sv.card_point(i)   # from the spell's card on the stack, which shows its name
				named = true
			var to = tw.get_global_rect().get_center()
			var col = COL_ENEMY_SPELL if enemy else COL_AIM
			_arrow(from - global_position, to - global_position, col)
			var name = host.db.cards[item["card"]]["name"] if host.db.cards.has(item["card"]) else ""
			if name != "" and not named:
				named = true
				var mid = (from + to) / 2.0 - global_position + Vector2(18, 0)
				_pill(mid, name, col, font)
		i += 1

# ---------- multi-target spells: a numbered gold badge on each target already picked ----------
func _draw_picks():
	if host == null or host.game == null or host.picked_targets.is_empty():
		return
	var font = ThemeDB.fallback_font
	for n in range(host.picked_targets.size()):
		var tw = host.target_widgets.get(host.picked_targets[n])
		if not is_instance_valid(tw):
			continue
		var r = tw.get_global_rect()
		var c = Vector2(r.position.x + 4, r.position.y + 4) - global_position
		draw_circle(c, 15, Color(0.08, 0.06, 0.02, 0.95))
		draw_arc(c, 15, 0, TAU, 32, COL_HOT, 3.0, true)
		draw_string(font, c + Vector2(-5, 6), str(n + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, COL_HOT)

# ---------- combat outcome preview (combat_preview.gd) ----------
const MARK_STEP = 66.0   # between two outcome marks set side by side on a wide lane card
const COL_DIE = Color(1.0, 0.3, 0.28)
const COL_HURT = Color(1.0, 0.62, 0.35)

const COL_HEAL = Color(0.45, 0.95, 0.55)
const COL_BUFF = Color(0.98, 0.85, 0.42)
const COL_STATUS = Color(0.6, 0.82, 1.0)

func _draw_preview(pv):
	if host == null or pv.is_empty():
		return
	var font = ThemeDB.fallback_font
	for uid in pv["units"]:
		var w = host.target_widgets.get(uid)
		if not is_instance_valid(w):
			continue
		var r = w.get_global_rect()
		var c = Vector2(r.get_center().x, r.position.y + r.size.y * 0.36) - global_position
		var marks = marks_for(pv["units"][uid])
		# on a wide lane card the marks sit side by side over the top of the picture, clear of its name and text
		var across = "wide" in w and w.wide and r.size.x >= MARK_STEP * 2.2
		if across:
			c = Vector2(r.get_center().x - MARK_STEP * (marks.size() - 1) / 2.0, r.position.y + r.size.y * 0.3) - global_position
		for mark in marks:
			if mark[0] == "skull":
				_skull(c, 20.0)
			else:
				_pill(c, mark[1], mark[2], font)
			if across:
				c.x += MARK_STEP
			else:
				c.y += 30 if mark[0] == "skull" else 26
	for side in range(2):
		var loss = int(pv["nexus"][side])
		if loss <= 0 or side >= host.nexus_widgets.size() or not is_instance_valid(host.nexus_widgets[side]):
			continue
		var orb = host.nexus_widgets[side].get_global_rect()
		var text = "-%d" % loss
		if pv["mode"] == "attack" and side == 1:
			text += " if unblocked"
		if pv.get("lethal", false) and side == 1:
			text = "LETHAL" + (" if unblocked" if pv["mode"] == "attack" and not pv.get("sure", false) else "")   # (sure: lethal_ui.gd)
		if pv.get("fatal", false) and side == 0:
			text = "DEFEAT"
		# on its own hero's painting, over the gem (under the enemy's it covered your name plate); a low panel has no room
		# there, so it hangs on that panel's lower edge
		var y = orb.position.y - 12
		var hero = host.hero_widgets[side] if side < host.hero_widgets.size() else null
		if hero != null and is_instance_valid(hero) and y - hero.get_global_rect().position.y < 50.0:
			y = hero.get_global_rect().end.y + (-10 if side == 1 and is_instance_valid(host.plan_widget) else 5)   # (a boss's plan stands right under it)
		_pill(Vector2(orb.position.x + 44, y) - global_position, text, COL_DIE, font, true)

# The icons for one unit's outcome, top to bottom: ["skull"] or [kind, text, colour].
static func marks_for(o):
	var out = []
	if o.get("dies", false):
		out.append(["skull"])
	elif o.get("gone", false):
		out.append(["gone", "Captured" if o.get("captured", false) else "Leaves", COL_STATUS])
	elif o.get("dmg", 0) > 0:
		out.append(["dmg", "-%d" % o["dmg"], COL_HURT])
	if o.get("dies", false) or o.get("gone", false):
		return out
	if o.get("heal", 0) > 0:
		out.append(["heal", "+%d" % o["heal"], COL_HEAL])
	if o.has("buff"):
		var b = o["buff"]
		out.append(["buff", "%s%d|%s%d" % ["+" if b[0] >= 0 else "", b[0], "+" if b[1] >= 0 else "", b[1]], COL_BUFF if b[0] + b[1] >= 0 else COL_HURT])
	if o.get("stun", false):
		out.append(["stun", "Stunned", COL_STATUS])
	if o.get("frost", false):
		out.append(["frost", "Frozen", COL_STATUS])
	return out

func _pill(c, text, col, font, left = false):
	var fs = 15
	var tw = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var r = Rect2(c - Vector2(tw / 2 + 9, 11), Vector2(tw + 18, 22))
	if left:
		r.position.x = c.x - 34
	var box = StyleBoxFlat.new()
	box.bg_color = Color(0.08, 0.02, 0.03, 0.9)
	box.border_color = col
	box.set_border_width_all(2)
	box.set_corner_radius_all(11)
	box.anti_aliasing = true
	draw_style_box(box, r)
	draw_string(font, Vector2(r.position.x + 9, r.position.y + 16), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col.lightened(0.3))

# A small drawn skull: this unit dies in the fight as it stands.
func _skull(c, s):
	draw_circle(c, s * 1.15, Color(0.08, 0.02, 0.03, 0.88))
	draw_arc(c, s * 1.15, 0, TAU, 32, COL_DIE, 2.0, true)
	var bone = Color(0.96, 0.92, 0.86)
	draw_circle(c + Vector2(0, -s * 0.18), s * 0.62, bone)
	draw_rect(Rect2(c + Vector2(-s * 0.36, s * 0.12), Vector2(s * 0.72, s * 0.42)), bone)
	draw_circle(c + Vector2(-s * 0.25, -s * 0.18), s * 0.18, Color(0.1, 0.02, 0.02))
	draw_circle(c + Vector2(s * 0.25, -s * 0.18), s * 0.18, Color(0.1, 0.02, 0.02))
	for k in range(3):
		var x = -s * 0.24 + k * s * 0.24
		draw_line(c + Vector2(x, s * 0.2), c + Vector2(x, s * 0.52), Color(0.1, 0.02, 0.02), 1.5)

func _arrow(a, b, col):
	var dist = a.distance_to(b)
	if dist < 8.0:
		return
	var ctrl = (a + b) / 2.0 + Vector2(0, -min(170.0, dist * 0.4))
	var pts = PackedVector2Array()
	var n = 28
	for i in range(n + 1):
		var t = float(i) / n
		pts.append(a.lerp(ctrl, t).lerp(ctrl.lerp(b, t), t))
	# stop the line short of the head
	var tip_dir = (pts[n] - pts[n - 2]).normalized()
	var body = pts.slice(0, n - 1)
	draw_polyline(body, Color(col, 0.16), 14.0, true)
	draw_polyline(body, Color(col, 0.35), 7.0, true)
	draw_polyline(body, Color(col.lightened(0.4), 0.95), 3.0, true)
	# light running along the arrow towards the target
	for k in range(4):
		var t = fmod(_phase + k / 4.0, 1.0) * 0.92
		var p = a.lerp(ctrl, t).lerp(ctrl.lerp(b, t), t)
		draw_circle(p, 3.5, Color(1, 1, 1, 0.75 * sin(t * PI)))
	var side = Vector2(-tip_dir.y, tip_dir.x)
	var head = PackedVector2Array([b + tip_dir * 4.0, b - tip_dir * 20.0 + side * 12.0, b - tip_dir * 14.0, b - tip_dir * 20.0 - side * 12.0])
	draw_colored_polygon(head, Color(col.lightened(0.3), 0.95))
	head.append(head[0])
	draw_polyline(head, Color(0, 0, 0, 0.5), 1.5, true)
