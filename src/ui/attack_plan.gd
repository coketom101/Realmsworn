extends RefCounted
# The attack (or the blocks) you are lining up, before you press ATTACK (Thomas, 24 Dec 2026, on his phone):
# - A move that is not the attack itself keeps the line-up: spells, units, equipment and choices leave it as it is, and
#   only what can no longer happen drops out of it (tidy: a recalled unit, a stunned one, a challenged enemy that left).
# - All your units go in together: drag the empty table beside them up into the lane, or sweep one unit sideways over
#   its neighbours to pick them up on the way. The empty lane beside your attackers, dragged down, brings them all home.
# - Then the enemies: drag one onto your unit with Challenger (or a Vulnerable enemy onto any attacker) and those two
#   fight each other. Dragged onto another of your units it changes over; dragged back up it is let go.
# The line-up itself is main.attack_group, attack_lanes and blocks; battle_board.gd (`board`) draws it.
const Main = preload("res://src/ui/main.gd")

const SWEEP_SIDE = 0.8   # share of a card's width you drag sideways before a neighbour joins...
const SWEEP_RISE = 0.4   # ...while you have moved up or down less than this share of its height

var ui
var board:   # asked for each time: held here, the two would keep each other in memory
	get:
		return ui._board_part()
var _round = -1   # the round the line-up was made in

func _init(host):
	ui = host

# ---------- keeping the line-up ----------
# Whether your move leaves the line-up standing (asked before the move is made).
func survives(action) -> bool:
	match str(action.get("type", "")):
		"attack", "block", "mulligan":
			return false
		"pass":
			return not ui.game.stack.is_empty()   # letting a spell land, not giving up the turn
	return true

# After any move, yours or the enemy's: drops what can no longer attack, be challenged or block, and nothing else.
func tidy():
	var g = ui.game
	if g == null:
		return
	var new_round = _round != g.round_num
	_round = g.round_num
	if not ui.attack_group.is_empty():
		var gone = new_round or g.phase != "main" or not g.players[ui.ME]["attack_token"]
		if g.priority == ui.ME and g.stack.is_empty() and g.choices.is_empty() and not g.can_attack(ui.ME):
			gone = true
		if gone:
			ui.attack_group = {}
			ui.attack_lanes = {}
		var mine = g.board_ids(ui.ME)
		var theirs = g.board_ids(ui.FOE)
		for uid in ui.attack_group.keys():
			var foe = ui.attack_group[uid]
			if not mine.has(uid) or not g.can_be_attacker(g.find_unit(uid)):
				ui.attack_group.erase(uid)
				ui.attack_lanes.erase(uid)
			elif foe != -1 and (not theirs.has(foe) or not may_pull(uid, foe)):
				ui.attack_group[uid] = -1
	if not ui.blocks.is_empty():
		if g.phase != "block" or g.attacking_player != ui.FOE:
			ui.blocks = {}
		for key in ui.blocks.keys():
			if not g.board_ids(ui.ME).has(ui.blocks[key]) or not board._can_assign_block(ui.blocks[key], key):
				ui.blocks.erase(key)
	if ui.selected_unit != -1 and g.find_unit(ui.selected_unit) == null:
		ui.selected_unit = -1

# ---------- who can be pulled by whom ----------
# Whether your unit could pull this enemy into a block by the rules: it has Challenger or the enemy is Vulnerable, and
# the enemy is not Titanic. Another attacker may hold that enemy now.
func may_pull(uid, foe) -> bool:
	var a = ui.game.find_unit(uid)
	var d = ui.game.find_unit(foe)
	if a == null or d == null or a["owner"] != ui.ME or d["owner"] != ui.FOE or not ui.game.can_be_pulled(d):
		return false
	return ui.game.has_kw(a, "challenger") or ui.game.has_kw(d, "vulnerable")

# Your units you could drag this enemy onto: attackers, and units at home that could still attack.
func pullers(foe) -> Array:
	var out = []
	if not ui.game.can_attack(ui.ME):
		return out
	for u in ui.game.players[ui.ME]["board"]:
		if (ui.attack_group.has(u["uid"]) or ui.game.can_be_attacker(u)) and may_pull(u["uid"], foe):
			out.append(u["uid"])
	return out

# The attacker that has challenged this enemy, or -1.
func holder(foe) -> int:
	for uid in ui.attack_group:
		if ui.attack_group[uid] == foe:
			return uid
	return -1

# Whether an attacker with nobody to fight yet could pull this enemy: it glows until you have chosen.
func wanted(foe) -> bool:
	if holder(foe) != -1:
		return false
	return ui.attack_group.keys().any(func(uid): return ui.attack_group[uid] == -1 and may_pull(uid, foe))

# Whether the second step of an attack is open: some enemy still waits to be given to one of your attackers.
func can_pair() -> bool:
	return ui.game.can_attack(ui.ME) and ui.game.players[ui.FOE]["board"].any(func(d): return wanted(d["uid"]))

# Your unit fights this enemy (it joins the attack if it was at home). When both were already paired, the enemies change
# places where the rules allow it, else the other attacker is left with nobody.
func pair(uid, foe) -> bool:
	if not may_pull(uid, foe) or not (ui.attack_group.has(uid) or ui.game.can_be_attacker(ui.game.find_unit(uid))):
		return false
	var before = holder(foe)
	var had = ui.attack_group.get(uid, -1)
	if before == uid:
		return false
	ui.attack_group[uid] = foe
	if before != -1:
		ui.attack_group[before] = had if had != -1 and may_pull(before, had) else -1
	return true

# ---------- everyone at once ----------
func can_join(uid) -> bool:
	var u = ui.game.find_unit(uid)
	return u != null and u["owner"] == ui.ME and not ui.attack_group.has(uid) and ui.game.can_be_attacker(u)

# These units join the attack, in board order; on living ground each goes where it does best (the enemy picks its
# lanes the same way).
func join(uids):
	var any = false
	for u in ui.game.players[ui.ME]["board"]:
		if uids.has(u["uid"]) and can_join(u["uid"]):
			ui.attack_group[u["uid"]] = -1
			any = true
	if any and not ui.game.field.is_empty():
		for e in Main.AIPlayer.new()._on_ground(ui.game, ui.ME, board.attack_entries()):
			ui.attack_lanes[e["attacker"]] = e["lane"]
	return any

# Several units dropped together, in the lanes or back in your row. True when the attack changed.
func drop_many(uids, into_lanes) -> bool:
	var changed = false
	ui.selected_unit = -1
	if ui.game.can_attack(ui.ME):
		if into_lanes:
			changed = join(uids)
		else:
			for uid in uids:
				if ui.attack_group.erase(uid):
					ui.attack_lanes.erase(uid)
					changed = true
	if changed:
		ui.message = ""
	ui.tap_refresh(Callable(), "")
	return changed

# The units a drag of the empty table takes along: from your row all that can still attack, from the lane all attackers.
# While nobody attacks yet, a swipe up in the empty lane calls everyone too: on a phone the units fill their row.
func row_units(in_lane) -> Array:
	if ui.game == null or ui.watching or ui.game.priority != ui.ME or ui.selected_hand != -1 or not ui.game.can_attack(ui.ME):
		return []
	var ids = ui.game.players[ui.ME]["board"].map(func(u): return u["uid"])
	return ids.filter(func(uid): return ui.attack_group.has(uid) if in_lane else can_join(uid))

func on_row_input(event, in_lane, panel):
	if ui.refresh_held:
		board._held_input(event, "lane" if in_lane else "row", ui.ME, panel)
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			ui.unit_drag = {"uid": -1, "row": in_lane, "at": event.global_position, "dragging": false, "held": {}}
		elif ui.unit_drag.has("row") and ui.unit_drag["dragging"]:
			var uids = ui.unit_drag["held"].keys()
			ui.unit_drag = {}
			panel.accept_event()
			board._note_drop()
			drop_many(uids, event.global_position.y < board._back_top())
		elif ui.unit_drag.has("row"):
			ui.unit_drag = {}
	elif event is InputEventMouseMotion and ui.unit_drag.has("row"):
		var pos = event.global_position
		if not ui.unit_drag["dragging"]:
			var up = in_lane and ui.attack_group.is_empty()
			var uids = row_units(in_lane and not up)
			if uids.is_empty() or (up and pos.y > ui.unit_drag["at"].y - Main.UNIT_DRAG_START) or pos.distance_to(ui.unit_drag["at"]) < Main.UNIT_DRAG_START:
				return
			ui.unit_drag["dragging"] = true
			ui._hide_inspect()
			for uid in uids:
				pick_up(uid, ui.unit_drag["at"])
			board._show_drop_zone(uids[0])
			_say_zone()
		carry(pos)

# A unit's card comes up off the table and follows the pointer from now on (ui.unit_drag "held").
func pick_up(uid, pos):
	var w = ui.unit_widgets.get(uid)
	if not is_instance_valid(w):
		return
	w.held = true
	w.z_index = 30
	w.scale = Vector2(1.05, 1.05)
	ui.unit_drag["held"][uid] = {"w": w, "grab": pos - w.global_position}

func carry(pos):
	for h in ui.unit_drag["held"].values():
		if is_instance_valid(h["w"]):
			h["w"].global_position = pos - h["grab"]

# Dragging one of your units sideways along the row picks up the others it passes over. Straight up it stays alone.
func sweep(pos):
	var d = ui.unit_drag
	if ui._defending() or ui.attack_group.has(d["uid"]):
		return
	for u in ui.game.players[ui.ME]["board"]:
		var w = ui.unit_widgets.get(u["uid"])
		if d["held"].has(u["uid"]) or not is_instance_valid(w) or not can_join(u["uid"]):
			continue
		var r = w.get_parent().get_global_rect()   # its slot: the place on the table
		if abs(pos.x - d["at"].x) < r.size.x * SWEEP_SIDE or abs(pos.y - d["at"].y) > r.size.y * SWEEP_RISE:
			continue
		if abs(pos.x - r.get_center().x) < r.size.x * 0.25:
			pick_up(u["uid"], pos)
			ui.sfx("hover")
			_say_zone()

func _say_zone():
	var zone = ui.lane_rows[ui.ME].get_parent().get_node_or_null("DropZone")
	var label = zone.get_node_or_null("Words") if zone != null else null
	if label != null:
		label.text = zone_text(ui.unit_drag["held"].keys())

func zone_text(uids) -> String:
	if uids.any(func(uid): return ui.attack_group.has(uid)):
		return "DRAG DOWN TO YOUR ROW TO KEEP ALL %d HOME" % uids.size() if uids.size() > 1 else "DRAG DOWN TO YOUR ROW TO KEEP IT HOME"
	return "DROP HERE TO ATTACK WITH ALL %d" % uids.size() if uids.size() > 1 else "DROP HERE TO ATTACK"

# ---------- dragging an enemy onto your unit ----------
func on_foe_input(event, foe, w):
	if ui.refresh_held:
		board._held_input(event, "unit", foe, w)
		return
	if ui.watching or ui.game == null or ui.game.priority != ui.ME or ui.game.phase != "main" or ui.selected_hand != -1:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			ui.unit_drag = {"uid": foe, "foe": true, "at": event.global_position, "dragging": false, "held": {}}
		elif ui.unit_drag.get("dragging", false) and ui.unit_drag.get("uid") == foe:
			w.accept_event()   # a drop is not also a click
			board._note_drop()
			ui.unit_drag = {}
			drop_foe_on(foe, attacker_under(event.global_position), _foe_row_bottom() > event.global_position.y)
		else:
			ui.unit_drag = {}
	elif event is InputEventMouseMotion and ui.unit_drag.get("uid", -1) == foe and ui.unit_drag.has("foe"):
		var pos = event.global_position
		if not ui.unit_drag["dragging"]:
			if pos.distance_to(ui.unit_drag["at"]) < Main.UNIT_DRAG_START or pullers(foe).is_empty():
				return
			ui.unit_drag["dragging"] = true
			ui._hide_inspect()
			pick_up(foe, ui.unit_drag["at"])
			for uid in pullers(foe):
				board.add_glow(ui.unit_widgets.get(uid), Main.UITheme.GOLD_BRIGHT)
			ui.message = "Drop it on a glowing unit to make them fight."
			if is_instance_valid(ui.prompt_label):
				ui.prompt_label.text = ui.message
		carry(pos)

# An enemy dropped on your unit (-1 for none), or back over its own row (home).
func drop_foe_on(foe, uid, home = false) -> bool:
	var changed = false
	ui.message = ""
	if ui.game.find_unit(foe) != null and ui.game.can_attack(ui.ME):
		if uid != -1:
			if pair(uid, foe):
				changed = true
				ui.selected_unit = -1
				ui.message = "%s challenges %s." % [board._unit_name(uid), board._unit_name(foe)]
			elif not may_pull(uid, foe):
				ui.message = "%s has no Challenger: it can't choose who it fights." % board._unit_name(uid)
		elif home and holder(foe) != -1:
			ui.message = "%s no longer challenges %s." % [board._unit_name(holder(foe)), board._unit_name(foe)]
			ui.attack_group[holder(foe)] = -1
			changed = true
	ui.tap_refresh(Callable(), "")
	return changed

func _foe_row_bottom() -> float:
	var row = ui.board_rows[ui.FOE]
	return row.get_parent().get_global_rect().end.y if is_instance_valid(row) else 0.0

# Your unit an enemy was dropped on: the card under the point, or the attacker whose column it is in (the open place
# across from it counts), or -1.
func attacker_under(at) -> int:
	for u in ui.game.players[ui.ME]["board"]:
		var w = ui.unit_widgets.get(u["uid"])
		if is_instance_valid(w) and w.get_global_rect().has_point(at):
			return u["uid"]
	if at.y < _foe_row_bottom() or at.y > board._back_top():
		return -1
	for uid in ui.attack_group:
		var w = ui.unit_widgets.get(uid)
		if is_instance_valid(w):
			var r = w.get_global_rect()
			if abs(r.get_center().x - at.x) <= (r.size.x + Main.LANE_GAP) / 2.0:
				return uid
	return -1
