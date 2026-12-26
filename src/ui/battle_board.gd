extends RefCounted
# The battle board: units in the back rows and the lanes, the hand, dragging units into the lane, drag to play,
# highlighting and the taps you make in a battle. Split out of src/ui/main.gd (refactor, 2026-12-11); main loads
# it on first use and forwards its calls here. `ui` is the running main.gd (its vars and state stay there); main's
# constants and preloads are read as Main.<NAME>.
const Main = preload("res://src/ui/main.gd")
const RefuseFx = preload("res://src/ui/refuse_fx.gd")
const MonsterUI = preload("res://src/ui/monster_ui.gd")
const Battlefield = preload("res://src/engine/battlefield.gd")
const BattlefieldView = preload("res://src/ui/battlefield_view.gd")
const EffectBadge = preload("res://src/ui/effect_badge.gd")
const AttackPlan = preload("res://src/ui/attack_plan.gd")
const EnemyPlans = preload("res://src/engine/enemy_plans.gd")
const PlanUI = preload("res://src/ui/plan_ui.gd")
const LANE_PAIR_GAP = 8   # between the two fights of one living lane

var ui
var plan   # the attack you are lining up: what keeps it, dragging everyone at once, enemies onto Challengers

func _init(host):
	ui = host
	plan = AttackPlan.new(host)

# A back row: the side's units that are not in the fight, and its landmarks. Cards shrink to fit a full row.
func _fill_board(row, side, pairs = []):
	ui.board_rows[side] = row
	if side == ui.ME:
		row.get_parent().gui_input.connect(plan.on_row_input.bind(false, row.get_parent()))
	var pl = ui.game.players[side]
	var in_lane = _lane_units(side, pairs)
	var units = pl["board"].filter(func(u): return not in_lane.has(u["uid"]))
	var marks = Main.SpotMarks.waiting(ui.game, side)   # Spots/Rugs waiting on empty positions (spot_marks.gd)
	var n = units.size() + marks.size() + pl["landmarks"].size()
	if n == 0:
		return   # an empty row is plain table (no placeholder words)
	var size = board_card_size(n)
	row.add_theme_constant_override("separation", 10 if size == ui.BOARD_CARD else 4)
	for u in units:
		var slot = _unit_slot(row, u, side, size, true)
		var kw = Main.SpotMarks.under(ui.game, side, u)
		if kw != "":
			var glow = Main.SpotMarks.SpotGlow.new().setup(ui.db, kw, size)
			glow.name = "SpotGlow"
			slot.add_child(glow)
			slot.move_child(glow, 0)   # behind the card
	for m in marks:
		_spot_tile(row, m, side, size, m["pos"] == pl["board"].size())
	for l in pl["landmarks"]:
		_landmark_card(row, l, side, size)

# How many cards a side's back row holds while `pairs` fight: units not in it, Spots and Rugs, landmarks.
func back_row_count(side, pairs) -> int:
	var pl = ui.game.players[side]
	var in_lane = _lane_units(side, pairs)
	return pl["board"].filter(func(u): return not in_lane.has(u["uid"])).size() + Main.SpotMarks.waiting(ui.game, side).size() + pl["landmarks"].size()

func _spot_tile(row, mark, side, size, next):
	var tile = Main.SpotMarks.SpotTile.new().setup(ui.db, mark, next)
	tile.name = "SpotTile_%d" % int(mark["pos"])
	tile.custom_minimum_size = size
	tile.size = size
	row.add_child(tile)
	if mark["kw"] == "":
		return tile
	ui.spot_tiles.append([tile, side])
	var by = int(mark.get("by", 1 - side))
	tile.set_meta("by", by)
	tile.link_targets = func(): return _spot_makers(by, "own" if by == side else "enemy")
	var detail = Main.SpotMarks.detail(ui.db, mark, side, ui.ME)
	var info = {"keyword_ids": [mark["kw"]]}
	tile.mouse_entered.connect(func():
		ui._show_inspect(detail, tile, info)
		tile.set_linked(true))
	tile.mouse_exited.connect(func():
		ui._hide_inspect()
		tile.set_linked(false))
	if ui.effects_level() == "full" and not Main.UITheme.reduced_motion:
		tile.pulse()
	return tile

# The widgets a mark of player `by` threads to: that side's champions on the board that lay marks there ("enemy" or
# "own" positions, SpotMarks.is_maker), else its Nexus.
func _spot_makers(by, where = "") -> Array:
	var out = []
	for u in ui.game.players[by]["board"]:
		if Main.SpotMarks.is_maker(ui.db, u["card"], where) and is_instance_valid(ui.unit_widgets.get(u["uid"])):
			out.append(ui.unit_widgets[u["uid"]])
	if out.is_empty() and ui.nexus_widgets.size() > by and is_instance_valid(ui.nexus_widgets[by]):
		out.append(ui.nexus_widgets[by])
	return out

# Hovering a mark-laying champion threads every mark of the kind it lays that its side laid (Juleth: the enemy's
# Spots, Jarek: your Rugs).
func link_spots(by, on, card_id = ""):
	for e in ui.spot_tiles:
		var t = e[0]
		if not is_instance_valid(t) or int(t.get_meta("by", -1)) != by:
			continue
		if card_id == "" or Main.SpotMarks.is_maker(ui.db, card_id, "own" if e[1] == by else "enemy"):
			t.set_linked(on)

# Units of this side standing in the lane for the fight in pairs.
func _lane_units(side, pairs):
	var out = {}
	for p in pairs:
		var uid = p["a"] if p["side"] == side else p["b"]
		if uid != -1:
			out[uid] = true
	return out

# Card size in a back row of n cards: full size while they fit, narrower after that.
func board_card_size(n):
	var room = ui._table_w() - 24
	if n * (ui.BOARD_CARD.x + 10) - 10 <= room:
		return ui.BOARD_CARD
	if Main.UITheme.phone_battle:
		return Main.PhoneTable.row_card(ui.BOARD_CARD, n, room)
	var w = floor((room - 4 * (n - 1)) / float(max(1, n)))
	return Vector2(w, round(w * ui.BOARD_CARD.y / ui.BOARD_CARD.x))

# Each unit sits in a fixed slot, so animations can move the card without the row re-laying it out.
# ground: the living ground it fights on (src/engine/battlefield.gd), which changes how hard it strikes.
func _unit_slot(parent, u, side, card_size, compact, lane = false, ground = ""):
	var slot = Control.new()
	slot.custom_minimum_size = card_size
	slot.size = card_size
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(slot)
	var info = _tile_info(ui._unit_info(u), side, u, lane)
	var detail = Main.CardView.unit_details(ui.game, u)
	if ground != "":
		info["power"] = Battlefield.strike(int(info["power"]), ground)
		detail += "\n\n%s ground: %s" % [Battlefield.NAMES[ground], Battlefield.TEXTS[ground]]
	var w = _card_widget(slot, info, _unit_mark(u, side), card_size, compact, _on_unit.bind(u["uid"], side), detail)
	ui.unit_widgets[u["uid"]] = w
	ui.target_widgets[u["uid"]] = w
	if side == ui.ME:
		w.gui_input.connect(_on_unit_input.bind(u["uid"], side, w))
	else:
		w.gui_input.connect(plan.on_foe_input.bind(u["uid"], w))
	if EnemyPlans.open(ui.game, 1 - side).get("uid", -1) == u["uid"]:   # a boss's plan is after it (or your scheme, playing as one)
		slot.add_child(PlanUI.Mark.new().setup(card_size))
	if Main.SpotMarks.is_maker(ui.db, u["card"]):
		w.mouse_entered.connect(link_spots.bind(side, true, u["card"]))
		w.mouse_exited.connect(link_spots.bind(side, false, u["card"]))
	if not lane and ui.effects_level() == "full" and not Main.UITheme.reduced_motion and ui.is_inside_tree():
		var data = ui.db.cards.get(ui.db.base_of(u["card"]), {})
		Main.CardWeight.breathe(slot, int(u["uid"]), Main.CardWeight.tier(int(data.get("cost", 0)), bool(data.get("champion", false))))
	if ui.effects_level() == "full" and not Main.UITheme.reduced_motion:
		var left = int(ui.game.health_of(u))   # hurt badly, it sags and pants
		Main.BattleFx.Reactions.rest(slot, u["uid"], left, left + int(u.get("damage", 0)))
	return slot

# Board cards are drawn as tiles (CardWidget): stats on the edge facing the centre line, and the looks of the
# unit's keywords and statuses (KeywordFx). A unit in the battle lane is the wide full-art card (lane).
func _tile_info(info, side, u = null, lane = false):
	info["tile"] = true
	if lane:
		info["full_art"] = true
	info["stats_edge"] = "top" if side == ui.ME else "bottom"
	if u != null:
		info["uid"] = u["uid"]
		info["damage"] = u["damage"]
		var st = []
		if u["frozen"]:
			st.append("frostbite")
		if u["stunned"]:
			st.append("stun")
		if u.get("silenced", false):
			st.append("silence")
		info["fx_status"] = st
		# Masquerade: only the Mask's owner sees that it is a Mask.
		if u.has("mask_of") and side == ui.ME:
			info["keyword_ids"] = info.get("keyword_ids", []) + ["mask"]
			info["subtitle"] = "Mask"
		# Veiled: only its owner sees what the face-down stand-in really is.
		if u.has("veiled_card") and side == ui.ME and ui.db.cards.has(str(u["veiled_card"])):
			info["subtitle"] = "Veiled: " + str(ui.db.cards[str(u["veiled_card"])]["name"])
		# Everywhere: a unit that took an Everywhere buff when it was summoned wears the mark (its hover explains it).
		if int(u.get("everywhere", 0)) > 0 and ui.db.keywords.has("everywhere"):
			info["keyword_ids"] = info.get("keyword_ids", []) + ["everywhere"]
	if Main.UITheme.phone_battle:
		info["badge"] = EffectBadge.of(_against_its_start(info, u), ui.db)
	return info

# The badge tells what happened to a unit in this battle: its Power and Health are held against what its card comes into
# play with here (the power settings and the enemy's strength change every card), not against the printed numbers.
func _against_its_start(info, u) -> Dictionary:
	if u == null or not info.has("base_power") or not info.has("base_health"):
		return info
	var out = info.duplicate()
	out["base_power"] = max(0, ui.game.base_stat(u["owner"], u["card"], "power"))
	out["base_health"] = max(1, ui.game.base_stat(u["owner"], u["card"], "health"))
	return out

# ---------- the phone boards' one badge per unit (effect_badge.gd) ----------
# Whether a tap now is on this unit's badge and nothing is waiting for the tap as a pick (a spell's target, a block, an
# enemy to challenge).
func on_badge(uid) -> bool:
	var w = ui.unit_widgets.get(uid)
	return ui.selected_hand == -1 and ui.selected_unit == -1 and is_instance_valid(w) and pointer_on_badge(w)

func pointer_on_badge(w) -> bool:
	if not w.has_badge_corner() or not w.is_inside_tree():
		return false
	var finger = ui.touch_input.finger if ui.touch_input != null else Vector2.INF
	return w.on_badge(finger if finger != Vector2.INF else w.get_global_mouse_position())

func open_effects(uid) -> Variant:
	var w = ui.unit_widgets.get(uid)
	var u = ui.game.find_unit(uid)
	if u == null or not is_instance_valid(w) or w.info.get("badge", {}).is_empty():
		return null
	for c in ui.screen_root.get_children():
		if c is EffectBadge.EffectPanel:
			c.close()
	ui._hide_inspect()
	ui.sfx("click")
	var rows = []
	for e in w.info["badge"]["entries"]:
		var said = EffectBadge.words(e, ui.db)
		rows.append({"entry": e, "name": said[0], "text": said[1], "bad": EffectBadge.is_bad(e, ui.db)})
	if u["equip"] != "":
		var eq = ui.game.card(u["equip"])
		rows.append({"entry": {}, "name": "Carries " + str(eq["name"]), "text": str(eq.get("text", "")), "bad": false})
	var p = EffectBadge.EffectPanel.new()
	ui.screen_root.add_child(p)
	p.setup(ui, str(w.info.get("name", "")), rows, w)
	return p

func _on_unit_input(event, uid, side, w):
	if ui.refresh_held:
		_held_input(event, "unit", uid, w)   # the board redraws in a moment (main.tap_refresh)
		return
	if ui.watching or ui.game == null or ui.game.priority != ui.ME or ui.game.phase in ["mulligan", "over"] or ui.selected_hand != -1:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			ui.unit_drag = {"uid": uid, "side": side, "at": event.global_position, "dragging": false, "held": {}}
		elif ui.unit_drag.get("dragging", false) and ui.unit_drag.get("uid") == uid:
			w.accept_event()   # a drop is not also a click
			_note_drop()
			var at = event.global_position
			var uids = ui.unit_drag["held"].keys()
			ui.unit_drag = {}
			if uids.size() > 1:
				plan.drop_many(uids, at.y < _back_top())
			else:
				_drop_unit(uid, at)
		else:
			ui.unit_drag = {}
	elif event is InputEventMouseMotion and ui.unit_drag.get("uid", -1) == uid:
		var pos = event.global_position
		if not ui.unit_drag["dragging"]:
			if pos.distance_to(ui.unit_drag["at"]) < Main.UNIT_DRAG_START or not _unit_draggable(uid):
				return
			ui.unit_drag["dragging"] = true
			ui._hide_inspect()
			plan.pick_up(uid, pos)
			_show_drop_zone(uid)
		plan.sweep(pos)
		plan.carry(pos)
		_light_lane(pos)

# A press while the battle holds a redraw (main.tap_refresh: after a drop or a picking tap, while the board finishes
# animating, up to REFRESH_HOLD). A tap still reaches the old widget's button, which flushes the hold and acts (round
# 14). A drag used to be ignored for that moment, so dragging a second unit straight after dropping the first into
# the lane did nothing (game feel round 15). Now, once the pointer moves far enough to be a drag, the held redraw
# happens at once and the press is handed to the same unit or card on the new board, which carries the drag on.
var _held_press = {}

# The release that ends a drag can still reach the card's button as a click: with touch, a unit dropped into the lane
# was toggled straight back out (round 14 lets clicks act during a held redraw; before it they were dropped). A
# click in the same frame as a drop is that release.
var _drop_frame = -1

func _note_drop():
	if ui.is_inside_tree():
		_drop_frame = Engine.get_process_frames()

func _drop_click() -> bool:
	return _drop_frame >= 0 and _drop_frame == Engine.get_process_frames()

func _held_input(event, kind, key, w):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_held_press = {"kind": kind, "key": key, "at": event.global_position} if event.pressed else {}
	elif event is InputEventMouseMotion and _held_press.get("kind", "") == kind and _held_press.get("key") == key:
		if event.global_position.distance_to(_held_press["at"]) >= Main.UNIT_DRAG_START:
			var press = _held_press
			press["now"] = event.global_position
			_held_press = {}
			if is_instance_valid(w):
				w.accept_event()
				# the old page stays up for a frame under the new one (battle_screen._drop_stale): let go of the old
				# widget now, without a click
				if w is BaseButton:
					w.disabled = true
					w.hide()
			ui.flush_held_refresh()
			_hand_press_over(press)

# The press goes to the same unit or card on the new board, and main._input feeds it the pointer until it is let go
# (the GUI has no way to move a held press to another control).
var _handed = {}

func _hand_press_over(press):
	if not ui.is_inside_tree():
		return
	await ui.get_tree().process_frame   # the new board lays out first
	if ui.game == null or ui.screen != "combat" or not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return   # let go already: too short to be a drag
	var w = _pressed_widget(press["kind"], press["key"])
	if w == null or not is_instance_valid(w) or not w.is_visible_in_tree():
		return
	var rect = w.get_global_rect()
	var at = press["at"] if rect.has_point(press["at"]) or press["kind"] in ["row", "lane"] else rect.get_center()
	_handed = {"kind": press["kind"], "key": press["key"], "w": w}
	var down = InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.button_mask = MOUSE_BUTTON_MASK_LEFT
	down.position = at
	down.global_position = at
	feed_handed(down)
	var on = InputEventMouseMotion.new()
	on.button_mask = MOUSE_BUTTON_MASK_LEFT
	on.position = press["now"]
	on.global_position = press["now"]
	on.relative = press["now"] - at
	feed_handed(on)

# What a press is on, on the board as it is drawn now: a unit, a hand card, or the empty table of your row or lane.
func _pressed_widget(kind, key) -> Variant:
	match kind:
		"unit":
			return ui.unit_widgets.get(key)
		"hand":
			return ui.hand_widgets[int(key)] if int(key) < ui.hand_widgets.size() else null
	var row = (ui.lane_rows if kind == "lane" else ui.board_rows)[key]
	return row.get_parent() if is_instance_valid(row) else null

# main._input: true when the event went to a handed-over press (the GUI must not also get it).
func feed_handed(event) -> bool:
	if _handed.is_empty() or not (event is InputEventMouse):
		return false
	var w = _handed["w"]
	var current = _pressed_widget(_handed["kind"], _handed["key"])
	if not is_instance_valid(w) or not is_same(current, w) or ui.screen != "combat":
		_handed = {}   # the board was drawn again since: that widget is going
		return false
	if event is InputEventMouseButton and event.button_index != MOUSE_BUTTON_LEFT:
		return false
	var done = event is InputEventMouseButton and not event.pressed
	var kind = _handed["kind"]
	if kind in ["row", "lane"]:
		plan.on_row_input(event, kind == "lane", w)
	elif kind == "hand":
		_on_hand_input(event, int(_handed["key"]), w)
	elif ui.game.board_ids(ui.FOE).has(_handed["key"]):
		plan.on_foe_input(event, _handed["key"], w)
	else:
		_on_unit_input(event, _handed["key"], ui.ME, w)
	if done:
		_handed = {}
	return true

func _unit_draggable(uid):
	if ui._defending():
		return true
	return ui.game.phase == "main" and ui.game.can_attack(ui.ME) and ui.game.stack.is_empty()

# While you drag a unit, your lane lights up and says what a drop there does (attack, block or stay home).
func _show_drop_zone(uid):
	var row = ui.lane_rows[ui.ME] if ui.lane_rows.size() > ui.ME else null
	if row == null or not is_instance_valid(row) or not is_instance_valid(row.get_parent()):
		return
	var zone = Panel.new()
	zone.name = "DropZone"
	zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box = StyleBoxFlat.new()
	box.bg_color = Color(Main.UITheme.GOLD, 0.08)
	box.border_color = Color(Main.UITheme.GOLD_BRIGHT, 0.75)
	box.set_border_width_all(2)
	box.set_corner_radius_all(10)
	box.corner_detail = 1
	zone.add_theme_stylebox_override("panel", box)
	var label = Label.new()
	label.name = "Words"
	label.text = drop_zone_text(uid)
	label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	label.offset_top = 6
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Main.UITheme.heading(label, 12, Color(Main.UITheme.GOLD_BRIGHT, 0.9), 4, 700)
	zone.add_child(label)
	row.get_parent().add_child(zone)
	if not ui._defending():
		_split_zone(zone)
		_glow_challenge_targets(uid)

# On living ground the lighted lane is three: each says what it is, and the one you are over lights up.
func _split_zone(zone):
	if ui.game.field.is_empty():
		return
	var row = HBoxContainer.new()
	row.name = "Lanes"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.add_theme_constant_override("separation", 0)
	zone.add_child(row)
	for lane in range(Battlefield.LANES):
		var kind = ui.game.field["lanes"][lane]
		var tint = BattlefieldView.COLOURS[kind]
		var p = Panel.new()
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.size_flags_stretch_ratio = 1.0
		var box = Main.UITheme.box(Color(tint, 0.2), Color(tint, 0.95), 2, 10)
		p.add_theme_stylebox_override("panel", box)
		p.self_modulate.a = 0.25
		row.add_child(p)
		var l = Label.new()
		l.text = Battlefield.NAMES[kind].to_upper()
		l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		l.grow_vertical = Control.GROW_DIRECTION_BEGIN
		l.offset_bottom = -4
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		Main.UITheme.heading(l, 12, tint.lightened(0.3), 4, 700)
		p.add_child(l)
	zone.set_meta("lanes", row)

func _light_lane(at):
	if ui.game.field.is_empty() or ui.lane_rows.size() <= ui.ME or not is_instance_valid(ui.lane_rows[ui.ME]):
		return
	var zone = ui.lane_rows[ui.ME].get_parent().get_node_or_null("DropZone")
	if zone == null or not zone.has_meta("lanes"):
		return
	var over = lane_at(at) if at.y < _back_top() else -1
	var row = zone.get_meta("lanes")
	for i in range(row.get_child_count()):
		row.get_child(i).self_modulate.a = 1.0 if i == over else 0.25

# While you drag a unit that can pull enemies into blocking (Challenger, or Vulnerable enemies), those enemies glow
# red: drop it on one to challenge it. The glow goes with the next refresh (a drop always refreshes).
func _glow_challenge_targets(uid):
	for e in challenge_targets(uid):
		add_glow(ui.unit_widgets.get(e), Color(1.0, 0.35, 0.25))

# A lit rim on a unit you can drop the dragged card on.
func add_glow(w, colour):
	if not is_instance_valid(w):
		return
	var glow = Panel.new()
	glow.name = "ChallengeGlow"
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box = StyleBoxFlat.new()
	box.bg_color = Color(colour, 0.12)
	box.border_color = Color(colour, 0.95)
	box.set_border_width_all(3)
	box.set_corner_radius_all(8)
	box.corner_detail = 1
	glow.add_theme_stylebox_override("panel", box)
	w.add_child(glow)

# What the lighted lane says while you drag unit uid.
func drop_zone_text(uid):
	if ui._defending():
		var blocking = ui.blocks.values().has(uid)
		return "DROP ACROSS FROM AN ATTACKER TO BLOCK" + ("  -  DRAG DOWN TO STOP BLOCKING" if blocking else "")
	var pull = not challenge_targets(uid).is_empty()
	if ui.attack_group.has(uid):
		return "DRAG DOWN TO YOUR ROW TO KEEP IT HOME" + ("  -  DROP ON A GLOWING ENEMY TO CHALLENGE IT" if pull else "")
	return "DROP HERE TO ATTACK" + ("  -  OR ON A GLOWING ENEMY TO CHALLENGE IT" if pull else "")

# What dropping your unit at a point does: works out where it landed, then drop_unit_on decides.
func _drop_unit(uid, at):
	var into_lanes = at.y < _back_top()
	return drop_unit_on(uid, into_lanes, _unit_at(at, ui.FOE) if into_lanes else -1, _attacker_at(at) if into_lanes else -1, lane_at(at) if into_lanes else -1)

# Above this height a dropped unit goes to the lanes.
func _back_top() -> float:
	if is_instance_valid(ui.board_rows[ui.ME]) and is_instance_valid(ui.board_rows[ui.ME].get_parent()):
		var r = ui.board_rows[ui.ME].get_parent().get_global_rect()
		return r.position.y + r.size.y * Main.DROP_SLACK
	return INF

# The living lane under a point, 0..2 (-1 on ordinary ground).
func lane_at(at) -> int:
	if ui.game.field.is_empty() or ui.lane_rows.size() <= ui.ME or not is_instance_valid(ui.lane_rows[ui.ME]):
		return -1
	var r = ui.lane_rows[ui.ME].get_parent().get_global_rect()
	return -1 if r.size.x <= 0 else clampi(int((at.x - r.position.x) / r.size.x * Battlefield.LANES), 0, Battlefield.LANES - 1)

# ---------- your attackers on living ground ----------
# Your attack as the engine wants it: who goes, whom it challenges and, on living ground, its lane. An attacker you
# only tapped stands on the first bare lane with room, else on water, fire or ice in that order.
func attack_entries() -> Array:
	var out = []
	for uid in ui.attack_group:
		out.append({"attacker": uid, "challenge": ui.attack_group[uid]})
	if ui.game.field.is_empty():
		return out
	for uid in ui.attack_lanes.keys():
		if not ui.attack_group.has(uid):
			ui.attack_lanes.erase(uid)
	for e in out:
		if not ui.attack_lanes.has(e["attacker"]):
			ui.attack_lanes[e["attacker"]] = _free_lane()
		e["lane"] = ui.attack_lanes[e["attacker"]]
	return Battlefield.line_up(out)

const LANE_ORDER = ["", "flood", "fire", "ice"]   # where a tapped attacker goes first
func _free_lane() -> int:
	var held = ui.attack_lanes.values()
	for kind in LANE_ORDER:
		for lane in range(Battlefield.LANES):
			if ui.game.field["lanes"][lane] == kind and held.count(lane) < Battlefield.ROOM:
				return lane
	return 0

# Puts an attacker in a lane; from a full one the last attacker makes way (to where this one came from).
func put_in_lane(uid, lane: int) -> bool:
	if ui.game.field.is_empty() or lane < 0 or not ui.attack_group.has(uid) or ui.attack_lanes.get(uid, -1) == lane:
		return false
	var there = ui.attack_lanes.keys().filter(func(k): return k != uid and ui.attack_group.has(k) and ui.attack_lanes[k] == lane)
	var from = ui.attack_lanes.get(uid, -1)
	ui.attack_lanes[uid] = lane
	if there.size() >= Battlefield.ROOM:
		var moved = there[-1]
		ui.attack_lanes.erase(moved)
		ui.attack_lanes[moved] = from if from != -1 else _free_lane()
		ui.message = "That lane is full: %s moves to the %s lane." % [_unit_name(moved), Battlefield.PLACES[ui.attack_lanes[moved]]]
	return true

# A living lane's column on one side of the table: it holds that side of the lane's fights, says what the ground does
# when you point at it, and takes the attacker you have picked when you tap it.
func _lane_columns(row) -> Array:
	var out = []
	for lane in range(Battlefield.LANES):
		var col = HBoxContainer.new()
		col.name = "LaneColumn%d" % lane
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", LANE_PAIR_GAP)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.mouse_filter = Control.MOUSE_FILTER_PASS
		var detail = BattlefieldView.detail(ui.game, lane)
		col.mouse_entered.connect(ui._on_inspect.bind(detail))
		col.tooltip_text = detail
		col.gui_input.connect(_on_lane_input.bind(lane, detail))
		row.add_child(col)
		out.append(col)
	row.add_theme_constant_override("separation", 0)
	return out

func _on_lane_input(event, lane, detail):
	if not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed) or _drop_click():
		return
	if not tap_lane(lane):
		_on_inspect(detail)

func tap_lane(lane) -> bool:
	if ui.watching or ui.game.priority != ui.ME or not ui.game.can_attack(ui.ME) or not put_in_lane(ui.selected_unit, lane):
		return false
	ui.tap_refresh()
	return true

# Your unit dropped into the lanes (into_lanes) or back in your back row, over enemy unit foe and in the column of
# enemy attacker attacker (-1 for none). Returns true when your attack or blocks changed.
# lane: the living lane it was dropped on (-1 on ordinary ground).
func drop_unit_on(uid, into_lanes, foe, attacker, lane = -1):
	var changed = false
	if ui.game.find_unit(uid) == null:
		return changed   # it left while you dragged it
	if ui._defending():
		var blocking = -1
		for key in ui.blocks:
			if ui.blocks[key] == uid:
				blocking = key
		if into_lanes and attacker != -1 and attacker != blocking:
			if _can_assign_block(uid, attacker):
				if blocking != -1:
					ui.blocks.erase(blocking)
				ui.blocks[attacker] = uid
				changed = true
			else:
				ui.message = "That unit can't block this attacker."
		elif not into_lanes and blocking != -1:
			ui.blocks.erase(blocking)
			changed = true
		ui.selected_unit = -1
	elif ui.game.can_attack(ui.ME):
		var joined = false
		if into_lanes and not ui.attack_group.has(uid) and ui.game.can_be_attacker(ui.game.find_unit(uid)):
			ui.attack_group[uid] = -1
			changed = true
			joined = true
		ui.selected_unit = -1
		if into_lanes and (foe == -1 or joined) and put_in_lane(uid, lane):
			changed = true
		if into_lanes and foe != -1 and ui.attack_group.has(uid):
			if plan.pair(uid, foe):   # (an enemy another attacker holds changes over)
				changed = true
				ui.message = "%s challenges %s." % [_unit_name(uid), _unit_name(foe)]
			elif foe != ui.attack_group[uid]:
				ui.message = "Only a Challenger can pull that enemy into blocking."
		elif into_lanes and joined:
			_offer_challenge(uid)   # dropped in the lane: pick who it challenges with a tap
		elif not into_lanes and ui.attack_group.has(uid):
			ui.attack_group.erase(uid)
			ui.attack_lanes.erase(uid)
			changed = true
	# while the board still animates, the dropped unit waits where it fell and the board fast-forwards first
	ui.tap_refresh(Callable(), "")
	return changed

# The enemy unit whose card is under the point, or -1.
func _unit_at(at, side):
	for u in ui.game.players[side]["board"]:
		var w = ui.unit_widgets.get(u["uid"])
		if is_instance_valid(w) and w.get_global_rect().has_point(at):
			return u["uid"]
	return -1

# The enemy attacker whose lane column holds the point (its card, or the space across from it), or -1.
func _attacker_at(at):
	var best = -1
	var best_d = INF
	for a in ui.game.attacks:
		var w = ui.unit_widgets.get(a["attacker"])
		if not is_instance_valid(w):
			continue
		var r = w.get_global_rect()
		var d = abs(r.get_center().x - at.x)
		if d <= r.size.x / 2 + Main.LANE_GAP / 2 and d < best_d:
			best = a["attacker"]
			best_d = d
	return best

func _landmark_card(parent, l, side, card_size):
	var info = ui._card_info(l["card"])
	info["countdown"] = l["countdown"]
	info.erase("cost")
	if _is_target(l["uid"]):
		info["status"] = ["(valid target)"]
	# in a fixed slot like a unit, so the settle can glide it to a new place in its row (BattleFx.slide_landmarks)
	var slot = Control.new()
	slot.custom_minimum_size = card_size
	slot.size = card_size
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(slot)
	ui.target_widgets[l["uid"]] = _card_widget(slot, _tile_info(info, side), "target" if _is_target(l["uid"]) else "none", card_size, true,
		_on_landmark.bind(l["uid"]), Main.CardView.details(ui.game, side, l["card"]))

# [{"a": attacker uid, "b": blocker uid or -1, "side": attacking side}] in lane order, or [] when there is no fight.
func combat_pairs():
	if ui.game != null and not ui.fight_lane.is_empty() and ui.fight_lane_step == ui.game.history.size() and ui.game.attacks.is_empty():
		return ui.fight_lane
	return _live_pairs()

func _live_pairs():
	var out = []
	if ui.game == null or ui.game.phase in ["mulligan", "over"]:
		return out
	if not ui.game.attacks.is_empty():
		for a in ui.game.attacks:
			var b = a["blocker"]
			if b == -1 and ui.blocks.has(a["attacker"]):
				b = ui.blocks[a["attacker"]]
			out.append({"a": a["attacker"], "b": b, "side": ui.game.attacking_player, "lane": int(a.get("lane", 0))})
	elif ui.game.phase == "main" and not ui.attack_group.is_empty():
		for e in attack_entries():
			out.append({"a": e["attacker"], "b": e["challenge"], "side": ui.ME, "lane": int(e.get("lane", 0))})
	return out

# When the declared fight has just been resolved, keep its pairs on screen for this step (dead units leave an
# empty place) and send the survivors back once the animation is over.
func _keep_fight_lane():
	var declared = [] if ui.game.attacks.is_empty() else _live_pairs()
	if declared.is_empty() and not ui._last_fight.is_empty() and ui.is_inside_tree() and ui.effects_level() != "off" \
			and is_same(ui.fx_game, ui.game) and ui.fight_lane_step != ui.game.history.size():
		ui.fight_lane = []
		for p in ui._last_fight:
			ui.fight_lane.append({"a": p["a"], "b": p["b"], "side": p["side"], "lane": p["lane"], "done": true})
		ui.fight_lane_step = ui.game.history.size()
		_end_fight_lane.call_deferred(ui.game, ui.fight_lane_step)
	ui._last_fight = declared

func _end_fight_lane(for_game, step):
	if not ui.is_inside_tree():
		return
	await ui.get_tree().create_timer(Main.BattleFx.duration(ui.last_fx_plan) + 0.2).timeout
	if is_same(ui.game, for_game) and ui.fight_lane_step == step:
		ui.fight_lane = []
		ui.fight_lane_step = -1
		# once the battle is over the result screen covers the board: a redraw under it replayed the result's fade-in
		if ui.screen == "combat" and ui.game.history.size() == step and ui.game.phase != "over":
			ui.tap_refresh(Callable(), "")   # what still shows (a Nexus hit's burst and number) plays out fast first

# Size of one lane card for n pairs: full width while they fit across the table. With more pairs the cards get
# narrower but keep their height (the picture is cut narrower, the stats and icons stay as big).
func lane_card_size(n, in_column = false):
	var room = floor(ui._table_w() / Battlefield.LANES) - 14 if in_column else ui._table_w() - 24 - MonsterUI.lane_room(ui)
	var gap = LANE_PAIR_GAP if in_column else Main.LANE_GAP
	var w = floor(min(ui.LANE_CARD.x, (room - gap * max(0, n - 1)) / float(max(1, n))))
	if w >= Main.LANE_CARD_MIN_W:
		return Vector2(w, ui.LANE_CARD.y)
	return Vector2(w, round(w * ui.LANE_CARD.y / Main.LANE_CARD_MIN_W))

# One side's lane: its attacker or blocker for each pair (or an open place), in the shared column order.
# An empty lane shows a faint hint while you can attack or must block.
func _fill_lane(row, side, pairs):
	ui.lane_rows[side] = row
	if side == ui.ME:
		row.get_parent().gui_input.connect(plan.on_row_input.bind(true, row.get_parent()))
	var living = not ui.game.field.is_empty() and ui.game.phase != "mulligan"   # (the last blow too: its pairs keep their lanes)
	if pairs.is_empty():
		if living and side == ui.FOE and ui.game.phase != "over":
			_lane_columns(row)
		var hint = ""
		if side == ui.ME and not ui.watching and ui.game.priority == ui.ME and ui.game.phase == "main" and ui.game.can_attack(ui.ME) and ui.selected_hand == -1:
			# (short words upright, 600 wide, and where the sandbox's tools and a wild monster leave little room)
			hint = "DRAG UNITS HERE" if Main.UITheme.upright or ui._table_w() - MonsterUI.lane_room(ui) < 450.0 else "DRAG UNITS HERE TO ATTACK"
			if plan.row_units(false).size() > 1:
				hint += "\nSWIPE UP TO SEND THEM ALL"
		if hint != "":
			var l = ui._add_label(row, hint, 12)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			Main.UITheme.heading(l, 12, Color(Main.UITheme.GOLD_BRIGHT, 0.8), 4, 700)   # readable over the painting (UI review 2026-12-11: it was grey on grey)
			_monster_room(row)
		return
	var size = lane_card_size(pairs.size())
	var columns = _lane_columns(row) if living else []
	for p in pairs:
		var into = row
		var ground = ""
		if living:   # three lanes side by side, each with its own fights
			into = columns[p["lane"]]
			ground = ui.game.field["lanes"][p["lane"]]
			size = lane_card_size(pairs.filter(func(q): return q["lane"] == p["lane"]).size(), true)
		var uid = p["a"] if p["side"] == side else p["b"]
		var u = ui.game.find_unit(uid) if uid != -1 else null
		if u != null and u["owner"] == side:
			_unit_slot(into, u, side, size, true, true, ground)
		else:
			var text = ""
			if not p.has("done"):
				text = "UNBLOCKED" if not ui.game.attacks.is_empty() else "OPEN"
				if side == ui.ME and ui._defending():
					text = "BLOCK HERE"
			into.add_child(_open_slot(size, text))
	_monster_room(row)

# A wild monster's plate stands at the end of both lanes (monster_ui.gd): the fights keep clear of it.
func _monster_room(row):
	var beside = MonsterUI.lane_room(ui)
	if beside <= 0.0:
		return
	var gap = Control.new()
	gap.name = "MonsterRoom"
	gap.custom_minimum_size.x = beside - Main.LANE_GAP
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(gap)

# An empty place across from an attacker: nobody blocks it (yet).
func _open_slot(size, text):
	var slot = PanelContainer.new()
	slot.custom_minimum_size = size
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box = StyleBoxFlat.new()
	box.bg_color = Color(0.02, 0.03, 0.10, 0.35)
	box.border_color = Color(Main.UITheme.GOLD, 0.22)
	box.set_border_width_all(1)
	box.set_corner_radius_all(10)
	box.corner_detail = 1
	slot.add_theme_stylebox_override("panel", box)
	var label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	Main.UITheme.heading(label, 11, Color(Main.UITheme.FAINT, 0.55), 3, 600)
	# words wrap inside the slot: on one line "BLOCK HERE" was wider than a narrow lane slot and five of them pushed
	# the upright table 90 px past the 600 px page, with the dial off the screen (UI pass 13)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	slot.add_child(label)
	return slot

func _card_widget(parent, info, mark, card_size, compact, callback, detail):
	var w = Main.CardWidget.new()
	w.custom_minimum_size = card_size
	w.size = card_size
	w.setup(info, mark, compact)
	w.pressed.connect(callback)
	w.mouse_entered.connect(func(): ui._show_inspect(detail, w, info))
	w.mouse_exited.connect(ui._hide_inspect)
	parent.add_child(w)
	return w

# The phone board's hand card and the strip it rests in: both grow while the lanes are folded (phone_table.gd).
func phone_hand_card() -> Vector2:
	return (Main.PHONE_HAND_CARD * ui.hand_scale).round()

func phone_hand_strip() -> float:
	return ui.hand_strip

func _hand_lift() -> float:
	if Main.UITheme.upright:
		return Main.UPRIGHT_HAND_LIFT
	if Main.UITheme.phone_battle:   # the phone board: just far enough to show the whole card
		return max(8.0, phone_hand_card().y - (phone_hand_strip() - Main.HAND_REST_Y) + 8.0)
	return Main.HAND_LIFT_TOUCH if Main.UITheme.touch else Main.HAND_LIFT

func _on_hand_enter():
	ui._peek_serial += 1
	set_hand_peek(true)

func _on_hand_leave():
	ui._peek_serial += 1
	if not ui.is_inside_tree():
		set_hand_peek(false)
		return
	var serial = ui._peek_serial
	ui.get_tree().create_timer(Main.HAND_PEEK_LEAVE).timeout.connect(func():
		if serial == ui._peek_serial:
			set_hand_peek(false))

func set_hand_peek(on):
	if ui.game == null or ui.game.phase == "mulligan" or ui.game.phase == "over":
		on = false
	if on == ui.hand_peek_on:
		return
	ui.hand_peek_on = on
	_peek_ribbons(on)
	if not is_instance_valid(ui._hand_rise):
		return
	var to = Vector2(0, -ui.hand_peek_px if on else 0.0)
	if ui.is_inside_tree() and ui.effects_level() != "off" and not Main.UITheme.reduced_motion:
		var t = ui._hand_rise.create_tween()
		Main.Motion.prop(t, ui._hand_rise, "position", ui._hand_rise.position, to, Main.HAND_PEEK_TIME, Main.Motion.HOVER)
	else:
		ui._hand_rise.position = to

# The name ribbons along the top of resting hand cards hide while the hand is risen (the cards show whole).
func _peek_ribbons(up):
	for w in ui.hand_widgets:
		var pk = w.get_node_or_null("HandPeek") if is_instance_valid(w) else null
		if pk != null:
			pk.set_meta("hand_up", up)
			pk.visible = not up and not (w.is_hovered() if w.has_method("is_hovered") else false)
			w.queue_redraw()   # (its own keyword row shows again, or leaves the icons to the ribbon)

# Whether the pointer is over the hand (its strip, or the risen cards above it): a redraw keeps the hand up.
func _pointer_on_hand(holder) -> bool:
	if not ui.is_inside_tree() or not is_instance_valid(holder) or Main.UITheme.touch:
		return false
	var r = holder.get_global_rect()
	r = r.grow_side(SIDE_TOP, ui.hand_peek_px)
	return r.has_point(ui.get_global_mouse_position())

# How far the hand sits from its resting place now: up on your move, down while you wait.
func hand_turn_offset() -> float:
	if ui.game == null or ui.game.phase == "mulligan":
		return 0.0
	var down = Main.UPRIGHT_TURN_DOWN if Main.UITheme.upright else Main.HAND_TURN_DOWN   # (upright: your row sits just under the hand)
	if ui.game.phase == "over" or ui.watching:
		return down
	return -Main.HAND_TURN_UP if ui.game.priority == ui.ME else down

func _extra_edge_height() -> int:
	var plain = Main.SettingsModel.edge_margins({"edge_margin": "auto"}, Rect2i(), Vector2i.ZERO, 1.0, Main.UITheme.touch)
	return max(0, ui.edge_margins[1] + ui.edge_margins[3] - plain[1] - plain[3])

# The upright opening hand as a grid (UI pass 70): from this many cards, two a row at this size.
const UPRIGHT_GRID_MIN = 4
const UPRIGHT_MULLIGAN_CARD = Vector2(164, 230)
const MULLIGAN_SWAP_H = 36.0
const MULLIGAN_GRID_GAP = Vector2(28, 14)
const MULLIGAN_GRID_HEAD = 82.0   # the heading's room at the table's top edge

# The card size of an opening hand laid two a row in `room` px of height (UPRIGHT_MULLIGAN_CARD at most, its shape kept).
static func upright_grid_card(n: int, room: float, button_h: float) -> Vector2:
	var rows = int(ceil(n / 2.0))
	var h = min(UPRIGHT_MULLIGAN_CARD.y, (room + MULLIGAN_GRID_GAP.y) / max(rows, 1) - (10.0 + button_h + MULLIGAN_GRID_GAP.y))
	h = max(h, 120.0)
	return Vector2(floor(h * UPRIGHT_MULLIGAN_CARD.x / UPRIGHT_MULLIGAN_CARD.y), floor(h))

# Where the cards of an opening hand laid two a row go, from `top` down, centred across `avail`: {cards: [Vector2
# top left], top, bottom}. Each row holds a card and its SWAP button under it; an odd last card sits in the middle.
static func mulligan_grid(n: int, avail: float, card: Vector2, button_h: float, top: float) -> Dictionary:
	var rows = int(ceil(n / 2.0))
	var row_h = card.y + 10.0 + button_h + MULLIGAN_GRID_GAP.y
	var total = rows * row_h - MULLIGAN_GRID_GAP.y
	var left = (avail - (2.0 * card.x + MULLIGAN_GRID_GAP.x)) / 2.0
	var out = []
	for i in range(n):
		var row = i / 2
		var x = left + (i % 2) * (card.x + MULLIGAN_GRID_GAP.x)
		if n % 2 == 1 and i == n - 1:
			x = (avail - card.x) / 2.0
		out.append(Vector2(floor(x), floor(top + row * row_h)))
	return {"cards": out, "top": top, "bottom": top + total}

const HAND_PC_GAP = 6.0   # the gap between held cards on the PC table when the hand has the room

# The hand is fanned: cards overlap and tilt away from the centre.
func _fill_hand(box):
	var hand = ui.game.players[ui.ME]["hand"]
	# the hand sits low, partly below the screen's edge, like cards held in front of you: a card under the pointer
	# rises all the way out (HAND_LIFT) so it can be read in full
	var holder = Control.new()
	# phones: the table and bar need the height; a bigger "Screen edge space" (Medium, Large) comes out of the hand
	# strip too, since the hand peeks out below the screen's edge anyway (since 0.50 the page was 10-26 px too tall)
	var strip_h = phone_hand_strip() if Main.UITheme.phone_battle else (84 if Main.UITheme.touch else 96)
	holder.custom_minimum_size = Vector2(0, max(Main.HAND_STRIP_MIN - (8 if Main.UITheme.phone_battle else 0), strip_h - _extra_edge_height()))
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if Main.UITheme.upright:
		# upright: the hand lies whole under the table (the screen has the height), your row goes under it
		holder.custom_minimum_size.y = phone_hand_card().y + Main.HAND_REST_Y + Main.UPRIGHT_HAND_FOOT
		holder.size_flags_vertical = Control.SIZE_FILL
	box.add_child(holder)
	# the hand stays risen through a redraw while the pointer is still on it (the old strip is laid out; the new is not yet)
	var keep_peek = ui.hand_peek_on and _pointer_on_hand(ui.hand_holder)
	ui.hand_holder = holder
	# the cards sit on one layer, so the whole hand can glide up as your move comes and down as it passes (astralab)
	var rise = Control.new()
	rise.name = "HandRise"
	rise.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(rise)
	ui._hand_rise = rise
	var card_size = ui.HAND_CARD if ui.game.phase != "mulligan" else (ui.HAND_CARD * 1.24).round()
	if Main.UITheme.phone_battle:
		card_size = phone_hand_card() if ui.game.phase != "mulligan" else Main.PHONE_MULLIGAN_CARD   # phones: bigger cards to read and tap
	# UI pass 70: an upright phone's opening hand of four or more lies two a row on the empty table, bigger (four
	# side by side overlapped at 140 px and cut each card's right edge)
	var grid = ui.game.phase == "mulligan" and Main.UITheme.upright and hand.size() >= UPRIGHT_GRID_MIN
	var gplan = {}
	if grid:
		# the heading inside the table's top edge, the cards under it, all within the table (the table is empty and
		# dimmed while you choose); who attacks first goes just under the table
		card_size = upright_grid_card(hand.size(), ui.TABLE_H - MULLIGAN_GRID_HEAD - 8.0, MULLIGAN_SWAP_H)
		gplan = mulligan_grid(hand.size(), ui._table_w(), card_size, MULLIGAN_SWAP_H, -ui.TABLE_H + MULLIGAN_GRID_HEAD)
	# astralab: with the pointer on the hand the whole hand rises to show the cards in full (the hovered one also
	# lifts and grows); it sinks back once the pointer leaves
	ui.hand_peek_px = max(0.0, card_size.y - (holder.custom_minimum_size.y - Main.HAND_REST_Y) - Main.HAND_PEEK_GAP)
	if ui.game.phase == "mulligan" or ui.game.phase == "over" or not keep_peek:
		ui.hand_peek_on = false
	var peek_base = Vector2(0, -ui.hand_peek_px if ui.hand_peek_on else 0.0)
	rise.position = peek_base
	var now_shift = hand_turn_offset()
	if ui.game.phase != "mulligan" and now_shift != ui.hand_turn_shift and ui.is_inside_tree() and ui.effects_level() != "off":
		var gt = rise.create_tween()
		Main.Motion.prop(gt, rise, "position", peek_base + Vector2(0, ui.hand_turn_shift - now_shift), peek_base, Main.HAND_TURN_TIME, Main.Motion.HOVER)
	var avail = ui._table_w()
	var n = hand.size()
	# held cards overlap a little and fan out from the bottom edge (a deeper arc the more cards you hold);
	# the card under the pointer comes to the front, so overlapping hides nothing you need
	# the opening hand lies side by side; held cards on the PC table too while there is room (UI pass 23: a 116 px step
	# hid half of every name on a grown 1080p hand) and on an upright phone, the sideways phone hand keeps its overlap
	var max_step = card_size.x - 4.0
	if ui.game.phase == "mulligan":
		max_step = card_size.x + 22.0
	elif not Main.UITheme.phone_battle or Main.UITheme.upright:   # (upright too: three or four cards fit whole)
		max_step = card_size.x + HAND_PC_GAP
	var step = max_step if n <= 1 else min(max_step, (avail - card_size.x - 20) / float(n - 1))
	var total = card_size.x + step * max(0, n - 1)
	var left = max(0.0, (avail - total) / 2.0)
	var mid = (n - 1) / 2.0
	var edge_marks = ui.game.phase != "mulligan" and n >= 1 and ui._edgeplay_matters()
	for i in range(n):
		var id = hand[i]
		var mark = "none"
		var info = ui._with_power_fantasy(ui._card_info(id), ui.ME)
		if ui.game.phase == "mulligan":
			if ui.mulligan_pick.has(i):
				mark = "committed"
		elif ui.selected_hand == i:
			mark = "selected"
		elif ui.game.can_play(ui.ME, i) or ui.game.needs_replace(ui.ME, i):
			mark = "playable"
		# how much of the card the next one leaves open: its keyword icons go there (CardWidget.hand_row)
		var spines = Main.UITheme.upright and ui.game.phase != "mulligan" and step < card_size.x * Main.HandPeek.SPINE_BELOW
		info["hand_room"] = card_size.x if grid or i == n - 1 else min(card_size.x, step - (Main.HandPeek.SPINE_W + 2.0 if spines else 0.0))
		var w = _card_widget(rise, info, mark, card_size, false, _on_hand.bind(i), Main.CardView.details(ui.game, ui.ME, id))
		var offset = i - mid
		# while choosing a mulligan the hand is lifted to the middle of the empty table
		var turn_shift = hand_turn_offset()
		var rest_y = float(ui.CENTRE_Y - card_size.y / 2 - ui.TABLE_H) if ui.game.phase == "mulligan" else Main.HAND_REST_Y + turn_shift
		var t = offset / max(1.0, mid)   # -1 at the left end of the fan, 1 at the right
		# Realmsworn 2.0: astralab holds the hand as a flat, overlapping row (no fan)
		var arc_drop = 0.0
		var arc_turn = 0.0
		w.position = Vector2(left + step * i, rest_y + t * t * arc_drop - (18 if mark == "selected" else 0) - Main.BattleFx.LivingHand.rise(mark))
		if grid:
			w.position = gplan["cards"][i]
		w.rotation_degrees = t * arc_turn
		w.pivot_offset = Vector2(card_size.x / 2, card_size.y)   # turn about the bottom middle, like a held fan
		w.lift_home = w.position
		w.lift_rot = w.rotation_degrees
		# (a lifted card ends in the same place wherever the hand rests, so it always shows whole)
		w.lift_by = _hand_lift() + turn_shift - ui.hand_peek_px - Main.BattleFx.LivingHand.rise(mark) if ui.game.phase != "mulligan" else 16.0
		w.small_lift = ui.game.phase == "mulligan"
		w.gui_input.connect(_on_hand_input.bind(i, w))
		w.mouse_entered.connect(ui.sfx.bind("hover"))
		if ui.game.phase != "mulligan":
			w.mouse_entered.connect(_on_hand_enter)
			w.mouse_exited.connect(_on_hand_leave)
		ui.hand_widgets.append(w)
		if mark == "none" and ui.game.phase != "mulligan":
			w.dim = true
		if ui.game.phase == "mulligan" and ui.mulligan_pick.has(i):
			w.add_child(Main.TableMoments.SwapMark.new())   # a clear mark on each card going back
		if edge_marks and (i == 0 or i == n - 1):
			w.add_child(ui._edge_mark(card_size, i == 0))   # Edgeplay: these two are the edges of your hand
		if spines:
			# a crowded upright hand shows whole cards, but each one's name is under the next: the name runs up the
			# strip that shows, like a book's spine (UI pass 25; the last card shows its own name)
			if i < n - 1:
				w.add_child(Main.HandPeek.new().setup(info, card_size, step + 4.0, true))
		elif ui.game.phase != "mulligan" and not (Main.UITheme.upright and step >= card_size.x * 0.8) and not ui.lanes_folded:
			# the part above the screen's edge names the card (hidden while it is lifted and shows whole); the
			# upright hand shows whole, so only a crowded one (cards mostly under the next) gets the name ribbons, and
			# the sideways phone hand shows whole while the lanes are folded (UI pass 9)
			var peek = Main.HandPeek.new().setup(info, card_size, step + 4.0 if i < n - 1 else -1.0)
			w.add_child(peek)
	ui.hand_turn_shift = hand_turn_offset()
	if ui.hand_peek_on:
		_peek_ribbons(true)
	if ui.game.phase == "mulligan" and n > 0 and ui.mulligan_shown != ui.battle_serial:
		# astralab's choice cards rise in: 0.34 s each, 28 px up, 0.9 -> 1 with a little overshoot, one after another
		ui.mulligan_shown = ui.battle_serial
		if ui.is_inside_tree() and ui.effects_level() == "full":
			ui.sfx("rise")
			for i in range(ui.hand_widgets.size()):
				var w = ui.hand_widgets[i]
				var home = w.position
				var mt = w.create_tween().set_parallel(true)
				w.modulate.a = 0.0
				w.pivot_offset = w.size / 2.0 if w.size.x > 0 else card_size / 2.0
				Main.Motion.prop(mt, w, "position", home + Vector2(0, 28), home, 0.34, Main.Motion.CHOICE, 0.12 + i * 0.06)
				Main.Motion.prop(mt, w, "scale", Vector2.ONE * 0.9, Vector2.ONE, 0.34, Main.Motion.CHOICE, 0.12 + i * 0.06)
				mt.tween_property(w, "modulate:a", 1.0, 0.22).set_delay(0.12 + i * 0.06)
				mt.chain().tween_callback(func(): if is_instance_valid(w): w.pivot_offset = Vector2(card_size.x / 2, card_size.y))
	if ui.game.phase == "mulligan" and n > 0:
		# PoC layout: a big heading over the opening hand, a SWAP button under each card and who attacks first
		var head = Main.TableMoments.mulligan_heading(ui.mulligan_pick.size())
		var head_h = 80.0 if not Main.UITheme.phone_battle else 62.0
		var card_top = ui.CENTRE_Y - card_size.y / 2 - ui.TABLE_H
		var bh = 36.0 if Main.UITheme.phone_battle else 40.0
		var plan = gplan
		head.position = Vector2(0, card_top - head_h - (22 if Main.UITheme.phone_battle else 40))   # clear of a card lifted by the pointer
		if grid:
			head.position.y = -ui.TABLE_H + 16.0
		head.size = Vector2(avail, head_h)
		holder.add_child(head)
		for i in range(n):
			var b = Main.TableMoments.swap_button(ui.mulligan_pick.has(i))
			b.name = "Swap%d" % i
			b.position = Vector2(left + step * i + 6, card_top + card_size.y + 10)
			if grid:
				b.position = plan["cards"][i] + Vector2(6, card_size.y + 10)
			b.size = Vector2(card_size.x - 12, bh)
			b.pressed.connect(func():
				ui.sfx("click")
				use_hand_card(i))
			holder.add_child(b)
		var first = Main.TableMoments.first_line(ui.game.first_attacker == ui.ME)
		first.position = Vector2(0, 6.0 if grid else card_top + card_size.y + bh + 18)
		first.size = Vector2(avail, 30)
		holder.add_child(first)

# ---------- highlighting ----------
func _unit_name(uid):
	var u = ui.game.find_unit(uid)
	return "" if u == null else ui.game.card(u["card"])["name"]

func _is_target(uid):
	if ui.selected_hand == -1:
		return false
	if _replacing() and ui.replace_for["uid"] == -1:
		return ui.game.replace_options(ui.ME).has(uid)
	if _replacing() and uid == ui.replace_for["uid"]:
		return false
	var data = ui.game.card(ui.game.players[ui.ME]["hand"][ui.selected_hand])
	return ui.game.target_options(ui.ME, data, ui.picked_targets.size()).has(uid) and not ui.picked_targets.has(uid)

func _in_combat(uid):
	for a in ui.game.attacks:
		if a["attacker"] == uid or a["blocker"] == uid:
			return true
	return false

func _unit_markers(u):
	var uid = u["uid"]
	var out = []
	for a in ui.game.attacks:
		if a["attacker"] == uid:
			out.append("ATTACKING" if a["blocker"] == -1 else "ATTACKING (blocked)")
		if a["blocker"] == uid:
			out.append("BLOCKING " + _unit_name(a["attacker"]))
	if ui.attack_group.has(uid):
		out.append("WILL ATTACK")
		if ui.attack_group[uid] != -1:
			out.append("challenges " + _unit_name(ui.attack_group[uid]))
	for key in ui.blocks:
		if ui.blocks[key] == uid:
			out.append("WILL BLOCK " + _unit_name(key))
		if key == uid:
			out.append("blocked by " + _unit_name(ui.blocks[key]))
	if _is_target(uid):
		out.append("(replace this)" if _replacing() and ui.replace_for["uid"] == -1 else "(valid target)")
	if ui.picked_targets.has(uid):
		out.append("TARGET %d" % (ui.picked_targets.find(uid) + 1))
	for other in ui.game.players[1 - u["owner"]]["board"]:
		if ui.game.rival_of(other) == u:
			out.append("RIVAL of " + _unit_name(other["uid"]))
	return out

func _unit_mark(u, side):
	var uid = u["uid"]
	if ui.selected_hand != -1:
		if ui.picked_targets.has(uid):
			return "selected"
		return "target" if _is_target(uid) else "none"
	if ui.selected_unit == uid:
		return "selected"
	var my_turn = ui.game.phase != "mulligan" and ui.game.phase != "over" and ui.game.priority == ui.ME
	if my_turn and ui._defending() and side == ui.FOE and ui.selected_unit != -1 and _can_assign_block(ui.selected_unit, uid):
		return "target"
	if _in_combat(uid) or ui.attack_group.has(uid) or ui.blocks.values().has(uid):
		return "committed"
	if not my_turn:
		return "none"
	if ui._defending():
		return "playable" if side == ui.ME and _can_block_any(u) else "none"
	if ui.game.can_attack(ui.ME):
		if side == ui.ME:
			return "playable" if ui.game.can_be_attacker(u) else "none"
		if _can_challenge(ui.selected_unit, uid) if ui.selected_unit != -1 else plan.wanted(uid):
			return "target"
	return "none"

func _can_assign_block(blocker_uid, attacker_uid):
	var b = ui.game.find_unit(blocker_uid)
	var att = ui.game.find_unit(attacker_uid)
	if b == null or att == null:
		return false
	var open = false
	for a in ui.game.attacks:
		if a["blocker"] == blocker_uid:
			return false
		if a["attacker"] == attacker_uid and not a["was_blocked"]:
			open = true
	return open and ui.game.can_block(b, att)

func _can_block_any(u):
	for a in ui.game.attacks:
		if _can_assign_block(u["uid"], a["attacker"]):
			return true
	return false

func _can_challenge(attacker_uid, enemy_uid):
	return ui.attack_group.has(attacker_uid) and can_pull(attacker_uid, enemy_uid)

# Whether your unit could pull enemy_uid into blocking (it has Challenger or the enemy is Vulnerable, the enemy is
# not Titanic and no other attacker of yours has already picked it). The unit need not be in the attack yet.
func can_pull(attacker_uid, enemy_uid):
	return plan.holder(enemy_uid) in [-1, attacker_uid] and plan.may_pull(attacker_uid, enemy_uid)

# The enemies your unit could pull into blocking right now.
func challenge_targets(attacker_uid):
	var out = []
	for d in ui.game.players[ui.FOE]["board"]:
		if can_pull(attacker_uid, d["uid"]):
			out.append(d["uid"])
	return out

# After your unit joins the attack: a unit that can pull an enemy in stays picked, so the next tap on an enemy
# (or the targeting arrow) chooses who it challenges.
func _offer_challenge(uid):
	if ui.attack_group.has(uid) and ui.attack_group[uid] == -1 and not challenge_targets(uid).is_empty():
		ui.selected_unit = uid
		ui.message = Main.CHALLENGE_HINT
	else:
		ui.selected_unit = -1

# ---------- drag to play and the targeting arrow (aim_layer.gd) ----------
func _on_hand_input(event, i, w):
	if ui.refresh_held:
		_held_input(event, "hand", i, w)
		return
	if ui.aim == null or ui.watching or ui.game == null or ui.game.phase == "mulligan" or ui.game.priority != ui.ME or ui._my_choice():
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			ui.aim.press(i, w, event.global_position)
		elif ui.aim.dragging:
			w.accept_event()   # a drop is not also a click
			_note_drop()
			Main.BattleFx.LivingHand.dim()
			var act = ui.aim.release(event.global_position)
			if not act.is_empty() and act.has("target") and ui.game.target_specs(ui.game.card(ui.game.players[ui.ME]["hand"][i])).size() > 1:
				# a card with more picks: the drop makes the first one, the rest are clicked
				ui.selected_hand = i
				ui.selected_unit = -1
				ui.picked_targets = []
				_pick_target(act["target"])
			elif not act.is_empty():
				ui._do(act)
		else:
			ui.aim.pressing = false
	elif event is InputEventMouseMotion and ui.aim.pressing:
		var held = ui.aim.dragging
		ui.aim.motion(event.global_position)
		if ui.aim.dragging and not held:
			Main.BattleFx.LivingHand.glow(ui, i)   # the cards that work with it light up

# What a dragged hand card does: {} when it can't be played now.
func drag_plan(i):
	if ui.game == null or i >= ui.game.players[ui.ME]["hand"].size() or not ui.game.can_play(ui.ME, i):
		return {}
	var data = ui.game.card(ui.game.players[ui.ME]["hand"][i])
	if ui.game.needs_target(data):
		var options = ui.game.target_options(ui.ME, data)
		return {"targeted": true, "valid": func(uid): return options.has(uid)}
	return {"targeted": false, "valid": func(_uid): return false}

func hand_top():
	return ui.hand_holder.get_global_rect().position.y + 10 if is_instance_valid(ui.hand_holder) else 600.0

func drop_zone():
	var row = ui.board_rows[ui.ME]
	if is_instance_valid(row) and is_instance_valid(row.get_parent()):
		return row.get_parent().get_global_rect()
	return Rect2()

# Where hand card i would land, for the pull of a dragged card (card_pull.gd): a unit or landmark at its own place in
# your back row, with how far each card there moves over for it ("moves": [[row child, px], ...]); anything else in the
# middle of the table, where it is shown. {} when that can't be told.
func landing_place(i) -> Dictionary:
	var row = ui.board_rows[ui.ME]
	if ui.game == null or i < 0 or i >= ui.game.players[ui.ME]["hand"].size() or not is_instance_valid(row):
		return {}
	var id = ui.game.players[ui.ME]["hand"][i]
	var kind = str(ui.game.card(id).get("type", "unit"))
	var zone = drop_zone()
	var out = {"slot": false, "moves": [], "reach": maxf(240.0, zone.size.x * 0.5),
		"col": Main.BattleFx.Entrance.theme(ui._screen_part()._region_of_card(id))["col"]}
	if not kind in ["unit", "landmark"]:
		if not is_instance_valid(ui.board_rows[ui.FOE]):
			return {}
		var mid = (row.get_global_rect().get_center() + ui.board_rows[ui.FOE].get_global_rect().get_center()) / 2.0
		out["rect"] = Rect2(mid, Vector2.ZERO)
		return out
	var cards = row.get_children().filter(func(c): return c is Control and c.visible)
	var pl = ui.game.players[ui.ME]
	var in_lane = _lane_units(ui.ME, combat_pairs())
	var at = pl["board"].filter(func(u): return not in_lane.has(u["uid"])).size() if kind == "unit" else cards.size()
	at = mini(at, cards.size())
	# a Spot or Rug waiting on the next position gives its place up
	var taken = kind == "unit" and Main.SpotMarks.waiting(ui.game, ui.ME).any(func(m): return m["pos"] == pl["board"].size())
	var n = cards.size() + (0 if taken else 1)
	var size = board_card_size(n)
	var step = size.x + (10 if size == ui.BOARD_CARD else 4)
	var box = row.get_global_rect()
	var left = box.get_center().x - (n * step - (step - size.x)) / 2.0
	out["slot"] = true
	var top = box.position.y   # cards hang from the top of their row
	if Main.UITheme.upright and not cards.is_empty():   # an upright row gives up the height its cards lose, from above
		top += board_card_size(cards.size()).y - size.y
	out["rect"] = Rect2(Vector2(left + at * step, top), size)
	if not taken:
		for k in range(cards.size()):
			var x = left + (k if k < at else k + 1) * step + size.x / 2.0
			out["moves"].append([cards[k], x - cards[k].get_global_rect().get_center().x])
	return out

func play_preview(index, target = -1):
	if ui.game == null or ui.watching or index < 0:
		return {}
	var key = "%d:%d:%d:%s" % [ui.game.history.size(), index, target, str(ui.picked_targets)]
	if key != ui._play_preview_key or not is_same(ui._play_preview_game, ui.game):
		ui._play_preview_key = key
		ui._play_preview_game = ui.game
		var act = {"type": "play", "player": ui.ME, "index": index}
		if target != -1:
			act["target"] = target
		ui._play_preview = {}
		var picks = ui.game.target_specs(ui.game.card(ui.game.players[ui.ME]["hand"][index])).size() if index < ui.game.players[ui.ME]["hand"].size() else 0
		if picks > 1:
			# a multi-target card shows its outcome once the last pick is aimed at
			var all = (ui.picked_targets if index == ui.selected_hand else []) + [target]
			if target != -1 and all.size() == picks:
				act["target"] = all[0]
				act["targets"] = all
				ui._play_preview = Main.CombatPreview.predict_play(ui.game, ui.ME, act)
		else:
			ui._play_preview = Main.CombatPreview.predict_play(ui.game, ui.ME, act)
	return ui._play_preview

# Where the targeting arrow starts and which targets it snaps to: {} for no arrow.
func aim_source():
	if ui.game == null or ui.watching or ui.game.priority != ui.ME or ui.game.phase == "over":
		return {}
	if ui.selected_hand != -1 and ui.selected_hand < ui.hand_widgets.size():
		return {"from": ui.hand_widgets[ui.selected_hand], "valid": _is_target}
	if ui.selected_unit == -1 or not ui.unit_widgets.has(ui.selected_unit):
		return {}
	var valid = Callable()
	if ui._defending():
		valid = func(uid): return _can_assign_block(ui.selected_unit, uid)
	elif ui.game.can_attack(ui.ME) and ui.attack_group.has(ui.selected_unit):
		valid = func(uid): return _can_challenge(ui.selected_unit, uid)
	else:
		return {}
	for u in ui.game.players[ui.FOE]["board"]:
		if valid.call(u["uid"]):
			return {"from": ui.unit_widgets[ui.selected_unit], "valid": valid}
	return {}

# ---------- input ----------
func _on_inspect(text):
	ui.inspect_text = text
	if is_instance_valid(ui.inspect_label):
		ui.inspect_label.text = text

func _on_hand(i):
	if _drop_click():
		return
	if hand_tap_shows_card():
		open_hand_card(i)
		return
	use_hand_card(i)

# With the touch layout a tap on a card in your hand opens it in the full card view, with PLAY when you can play it
# (Thomas, 0.40 phone playtest; Settings > Controls "Tapping a card in your hand"). Dragging a card onto the table
# still plays it at once; the opening hand and a card already picked for targets keep their taps.
func hand_tap_shows_card() -> bool:
	if not Main.UITheme.touch or ui.game == null or ui.watching or ui.game.phase in ["mulligan", "over"] or ui.selected_hand != -1:
		return false
	return str(Main.SettingsModel.value(ui.profile.get("settings", {}), "hand_tap")) == "details"

# Opens hand card i in the full card view. Returns the view (null when it can't open).
func open_hand_card(i) -> Variant:
	if ui.game == null or i < 0 or i >= ui.game.players[ui.ME]["hand"].size():
		return null
	var info = ui.hand_widgets[i].info if i < ui.hand_widgets.size() and is_instance_valid(ui.hand_widgets[i]) else ui._with_power_fantasy(ui._card_info(ui.game.players[ui.ME]["hand"][i]), ui.ME)
	return ui.open_card_zoom(info, hand_action(i))

# The full card view's button for hand card i: PLAY when it can be played now (or replace a unit on a full board).
func hand_action(i) -> Dictionary:
	if ui.game == null or ui.watching or ui.game.priority != ui.ME or ui._my_choice() or ui.game.phase in ["mulligan", "over"]:
		return {}
	if not (ui.game.can_play(ui.ME, i) or ui.game.needs_replace(ui.ME, i)):
		return {}
	var id = ui.game.players[ui.ME]["hand"][i]
	var serial = ui.battle_serial
	return {"text": "PLAY", "call": func():
		# the hand may have changed while the view was open (it can't during your own move, but be safe)
		if ui.game != null and serial == ui.battle_serial and i < ui.game.players[ui.ME]["hand"].size() and ui.game.players[ui.ME]["hand"][i] == id:
			use_hand_card(i)}

func use_hand_card(i):
	ui.flush_held_refresh()   # a tap while the last one's redraw waits acts now (main.flush_held_refresh)
	ui.message = ""
	if i < 0 or i >= ui.game.players[ui.ME]["hand"].size():
		return   # the page still showed a card that has left the hand (3.0 release check)
	if ui.game.phase == "mulligan":
		if ui.mulligan_pick.has(i):
			ui.mulligan_pick.erase(i)
		else:
			ui.mulligan_pick.append(i)
	elif ui.selected_hand == i:
		ui.selected_hand = -1
		ui.picked_targets = []
	elif ui.game.can_play(ui.ME, i):
		ui.replace_for = {}
		if ui.game.needs_target(ui.game.card(ui.game.players[ui.ME]["hand"][i])):
			ui.selected_hand = i
			ui.selected_unit = -1
			ui.picked_targets = []
			_echo_pick(i)
		else:
			ui._do({"type": "play", "player": ui.ME, "index": i})
			return
	elif ui.game.needs_replace(ui.ME, i):
		# A full board: pick one of your own units or landmarks to obliterate for the new card.
		ui.selected_hand = i
		ui.selected_unit = -1
		ui.replace_for = {"hand": i, "uid": -1}
		ui.message = "Your board is full: choose an ally or landmark to replace."
	else:
		ui.selected_hand = -1
		ui.message = RefuseFx.prompt(ui.game, ui.ME, i)
		ui.sfx("deny")   # at once, even while the board finishes its animations
		ui.tap_refresh(refuse_card.bind(i, false), "")
		return
	ui.tap_refresh()

# A picked card lights gold at once, also while the redraw that lifts it waits for the board (main.tap_refresh).
func _echo_pick(i):
	if i < ui.hand_widgets.size() and is_instance_valid(ui.hand_widgets[i]):
		ui.hand_widgets[i].mark = "selected"
		ui.hand_widgets[i].queue_redraw()
		Main.BattleFx.LivingHand.glow(ui, i)

# A hand card you can't play now says no at once: a low buzz, the card shakes its head, the reason rises over it and
# a mana shortfall flashes your mana (src/ui/refuse_fx.gd; 2026-12-12, game feel: a drag did nothing at all).
func refuse_card(i, sound = true):
	if ui.game == null or i < 0 or i >= ui.game.players[ui.ME]["hand"].size():
		return
	if sound:
		ui.sfx("deny")
	if not ui.is_inside_tree():
		return
	await ui.get_tree().process_frame   # a fresh redraw lays the hand out first
	if ui.game == null or i >= ui.hand_widgets.size() or not is_instance_valid(ui.hand_widgets[i]):
		return
	var short = not ui.game.can_afford(ui.ME, ui.game.card(ui.game.players[ui.ME]["hand"][i]))
	var text = RefuseFx.words(str(ui.game.why_not_playable(ui.ME, i)), short)
	RefuseFx.play(ui.hand_widgets[i], text, ui.mana_widgets[ui.ME] if short else null, ui.screen_root)

func _on_unit(uid, side):
	if _drop_click():
		return
	if on_badge(uid):   # reading what is on a unit is no move: it works while the enemy thinks too
		open_effects(uid)
		return
	ui.flush_held_refresh()
	if ui.game.phase == "over" or ui.game.phase == "mulligan" or ui.game.priority != ui.ME or ui.game.find_unit(uid) == null:
		return   # (the last: a unit that just left, tapped on the board that still showed it)
	ui.message = ""
	if ui.selected_hand != -1:
		_pick_target(uid)
		return
	if ui._defending():
		_click_blocking(uid, side)
	elif ui.game.can_attack(ui.ME):
		_click_attacking(uid, side)
	ui.tap_refresh()

func _on_landmark(uid):
	ui.flush_held_refresh()
	if ui.game.phase == "over" or ui.game.priority != ui.ME or ui.selected_hand == -1:
		return
	ui.message = ""
	_pick_target(uid)

func _replacing():
	return ui.selected_hand != -1 and ui.replace_for.get("hand", -2) == ui.selected_hand

func _pick_target(uid):
	if _replacing() and ui.replace_for["uid"] == -1:
		if not ui.game.replace_options(ui.ME).has(uid):
			ui.message = "Choose one of your own units or landmarks to replace."
		elif ui.game.needs_target(ui.game.card(ui.game.players[ui.ME]["hand"][ui.selected_hand])):
			ui.replace_for["uid"] = uid
			ui.message = "Now choose a target."
		else:
			ui._do({"type": "play", "player": ui.ME, "index": ui.selected_hand, "replace": uid})
			return
		ui.tap_refresh()
	elif _is_target(uid):
		var picks = ui.game.target_specs(ui.game.card(ui.game.players[ui.ME]["hand"][ui.selected_hand])).size()
		var act = {"type": "play", "player": ui.ME, "index": ui.selected_hand, "target": uid}
		if _replacing():
			act["replace"] = ui.replace_for["uid"]
		if picks <= 1:
			ui._do(act)
			return
		ui.picked_targets.append(uid)
		if ui.picked_targets.size() >= picks:
			var all = ui.picked_targets.duplicate()
			act["target"] = all[0]
			act["targets"] = all
			ui._do(act)
		else:
			ui.tap_refresh()
	else:
		ui.message = "That is not a valid target."
		ui.tap_refresh()

func _click_blocking(uid, side):
	if side == ui.ME:
		# Clicking an assigned blocker again removes its block.
		for key in ui.blocks.keys():
			if ui.blocks[key] == uid:
				ui.blocks.erase(key)
				ui.selected_unit = -1
				return
		if _can_block_any(ui.game.find_unit(uid)):
			ui.selected_unit = uid
		else:
			ui.selected_unit = -1
			ui.message = "That unit can't block any of these attackers."
	elif ui.selected_unit != -1:
		if _can_assign_block(ui.selected_unit, uid):
			ui.blocks[uid] = ui.selected_unit
			ui.selected_unit = -1
		else:
			ui.message = "That unit can't block this attacker."

# Your unit: the first tap sends it into the attack (and a Challenger stays picked so the next tap on an enemy
# challenges it); tapping an attacker that is not picked picks it again to change its challenge, tapping the picked
# one takes it out of the attack. An enemy: challenged by the picked attacker; tapping its challenged enemy again
# lets that enemy go.
func _click_attacking(uid, side):
	if side == ui.ME:
		if ui.attack_group.has(uid):
			if ui.selected_unit != uid and not challenge_targets(uid).is_empty():
				ui.selected_unit = uid
				ui.message = Main.CHALLENGE_HINT
			else:
				ui.attack_group.erase(uid)
				ui.attack_lanes.erase(uid)
				ui.selected_unit = -1
		elif ui.game.can_be_attacker(ui.game.find_unit(uid)):
			ui.attack_group[uid] = -1
			ui.selected_unit = uid
			if not challenge_targets(uid).is_empty():
				ui.message = Main.CHALLENGE_HINT
	elif ui.selected_unit != -1:
		if ui.attack_group.get(ui.selected_unit, -1) == uid:
			ui.attack_group[ui.selected_unit] = -1
			ui.message = "%s no longer challenges %s." % [_unit_name(ui.selected_unit), _unit_name(uid)]
		elif plan.pair(ui.selected_unit, uid):
			ui.message = "%s challenges %s." % [_unit_name(ui.selected_unit), _unit_name(uid)]
			ui.selected_unit = -1
		else:
			ui.message = "Only a Challenger can pull that enemy into blocking."

func _on_confirm_mulligan():
	# the swapped cards fly back into the deck as the new ones come in (flow_fx.gd)
	ui._mulligan_out = []
	var hand = ui.game.players[ui.ME]["hand"]
	for i in ui.mulligan_pick:
		if i < ui.hand_widgets.size() and i < hand.size() and is_instance_valid(ui.hand_widgets[i]):
			ui._mulligan_out.append({"card": hand[i], "rect": ui.hand_widgets[i].get_global_rect()})
	# the cards you keep glide from the opening hand down into your hand (they jumped there); the engine keeps them
	# in order at the front of the hand
	ui._mulligan_keep = []
	for i in range(hand.size()):
		if not ui.mulligan_pick.has(i) and i < ui.hand_widgets.size() and is_instance_valid(ui.hand_widgets[i]):
			ui._mulligan_keep.append({"card": hand[i], "index": ui._mulligan_keep.size(), "rect": ui.hand_widgets[i].get_global_rect()})
	ui._do({"type": "mulligan", "player": ui.ME, "indices": ui.mulligan_pick})

func _on_confirm_blocks():
	ui._do({"type": "block", "player": ui.ME, "blocks": ui.blocks})

func _on_pass():
	ui._do({"type": "pass", "player": ui.ME})

func _on_select_all():
	plan.join(ui.game.players[ui.ME]["board"].map(func(u): return u["uid"]))
	ui.selected_unit = -1
	ui.message = ""
	ui.tap_refresh()

func _on_clear():
	ui.picked_targets = []
	if ui.selected_hand != -1:   # putting back the card you were aiming: what you lined up stays
		ui.selected_hand = -1
		ui.message = ""
		ui.tap_refresh()
		return
	ui.selected_unit = -1
	ui.attack_group = {}
	ui.attack_lanes = {}
	ui.blocks = {}
	ui.message = ""
	ui.tap_refresh()

func _on_attack():
	ui._do({"type": "attack", "player": ui.ME, "attackers": attack_entries()})
