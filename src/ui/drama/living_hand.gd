extends RefCounted
# A hand that feels alive (Thomas, 2026-12-22): the cards you can play now sit a little higher than the rest, and rise
# there one after another as they become playable; pick a card up and the cards that work with it (src/content/
# partners.gd), in your hand and on your side of the table, light up violet and lean in.
#   rise(mark)         how much higher a hand card rests (battle_board builds the hand with it)
#   wake(ui)           the cards that have just become playable rise to their places
#   glow(ui, i) / dim  a picked-up card's partners
const Drama = preload("res://src/ui/drama/drama.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")
const Partners = preload("res://src/content/partners.gd")
const RISE = 10.0
const RISE_PHONE = 7.0
const LEAN = 9.0             # a partner in the hand comes up this much more
const TONE = Color("#c08bff")

static func rise(mark: String) -> float:
	if mark != "playable" or not Drama.on():
		return 0.0
	return RISE_PHONE if UITheme.phone_battle else RISE

# ---------- cards that have just become playable ----------
static var _up = {"battle": -1, "cards": {}}   # how many copies of each card stood risen at the last redraw

static func wake(ui, motion: bool):
	var was = _up["cards"] if _up["battle"] == ui.battle_serial else {}
	was = was.duplicate()
	var now = {}
	var n = 0
	var hand = ui.game.players[ui.ME]["hand"]
	for i in range(min(hand.size(), ui.hand_widgets.size())):
		var w = ui.hand_widgets[i]
		var id = str(hand[i])
		if w.mark != "playable":
			continue
		now[id] = int(now.get(id, 0)) + 1
		if int(was.get(id, 0)) > 0:
			was[id] -= 1
			continue
		if not motion or not Drama.on() or w.lift_home == null:
			continue
		var home = w.position
		w.position = home + Vector2(0, rise("playable"))
		var t = Drama.tween(w)
		w._lift_tween = t   # a hover takes it over
		t.tween_interval(0.12 + 0.05 * n)
		t.tween_property(w, "position", home - Vector2(0, 5), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(w, "position", home, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		n += 1
	_up = {"battle": ui.battle_serial, "cards": now}

# ---------- partners ----------
static var _lit = []

# What lights up when card `i` of your hand is picked up: {"hand": [indexes], "table": [uids]} (pure).
static func partners(game, db, me: int, i: int) -> Dictionary:
	var out = {"hand": [], "table": []}
	var p = game.players[me]
	if i < 0 or i >= p["hand"].size():
		return out
	var id = p["hand"][i]
	for j in range(p["hand"].size()):
		if j != i and Partners.fit(db, id, p["hand"][j]):
			out["hand"].append(j)
	for u in p["board"] + p["landmarks"]:
		if Partners.fit(db, id, u["card"]):
			out["table"].append(u["uid"])
	return out

static func glow(ui, i: int):
	dim()
	if not Drama.on() or ui.game == null or not ui.is_inside_tree():
		return
	var found = partners(ui.game, ui.db, ui.ME, i)
	for j in found["hand"]:
		if j < ui.hand_widgets.size() and is_instance_valid(ui.hand_widgets[j]):
			var w = ui.hand_widgets[j]
			_halo(w)
			if w.lift_home != null and w.position == w.lift_home and Drama.full():
				var t = Drama.tween(w)
				w._lift_tween = t
				t.tween_property(w, "position", w.lift_home - Vector2(0, LEAN), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for uid in found["table"]:
		var w = ui.unit_widgets.get(uid, ui.target_widgets.get(uid))
		if is_instance_valid(w):
			_halo(w)

static func dim():
	for h in _lit:
		if not is_instance_valid(h):
			continue
		var w = h.get_parent()
		h.queue_free()
		if w != null and "lift_home" in w and w.lift_home != null and w.is_inside_tree() and not w.held and w.z_index == 0:
			var t = Drama.tween(w)
			w._lift_tween = t
			t.tween_property(w, "position", w.lift_home, 0.14)
	_lit = []

static func _halo(w):
	var h = Halo.new()
	h.name = "PartnerHalo"
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.show_behind_parent = true
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	w.add_child(h)
	_lit.append(h)
	h.modulate.a = 0.0
	var t = h.create_tween()
	t.tween_property(h, "modulate:a", 1.0, 0.16)
	t.tween_callback(func():
		var beat = h.create_tween().set_loops()
		beat.tween_property(h, "modulate:a", 0.55, 0.55).set_trans(Tween.TRANS_SINE)
		beat.tween_property(h, "modulate:a", 1.0, 0.55).set_trans(Tween.TRANS_SINE))

# Rings of light round the card, drawn once; only their strength moves.
class Halo extends Control:
	func _draw():
		var r = Rect2(Vector2.ZERO, size)
		for i in range(5):
			var s = StyleBoxFlat.new()
			s.draw_center = false
			s.border_color = Color(TONE.lightened(0.12 * i), 0.13 + 0.17 * i)
			s.set_border_width_all(4)
			s.set_corner_radius_all(18 - i * 2)
			draw_style_box(s, r.grow(17.0 - 3.2 * i))
