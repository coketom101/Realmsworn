extends RefCounted
# What a wild monster (src/engine/monster.gd, src/adventure/monsters.gd) looks like in a battle (2026-12-22, Thomas):
#  - Plate: its picture (the card's own painting, cut round its face), name, health and what it does next, at the end of
#    the centre line between the two sides. A press starts or stops your hunt; while a card waits for a target it also
#    picks the enemy Nexus, so the hit lands on the monster.
#  - steps/play: it arrives, attacks both sides, takes hits, and falls to whoever lands the last one.
#  - section: its part of a stop's preview.
# battle_screen.gd builds the plate on every redraw, battle_fx.gd plays the moments.
const UITheme = preload("res://src/ui/ui_theme.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")
const Juice = preload("res://src/ui/battle_juice.gd")
const Painted = preload("res://src/ui/vfx/painted_fx.gd")
const GiantUI = preload("res://src/ui/giant_ui.gd")
const Monster = preload("res://src/engine/monster.gd")
const Monsters = preload("res://src/adventure/monsters.gd")

const COLOUR = Color("#9be86a")    # everything about a wild monster is this green
const HUNT = Color("#ffd76a")
const FOE_HUNT = Color("#ff6a5a")
const TALL = Vector2(146, 214)     # sideways, in the open lanes
const WIDE = Vector2(238, 108)     # a phone's folded lanes
const EDGE = 8.0
const ROUND_WAIT = 0.95      # its moments at a Round Start wait for the round's banner
# The prompt in place of "your turn" until you have hunted once (profile "monster_hunted").
const HINT = "A wild monster! Tap it to hunt it. The last hit takes its power."

static func hint(ui) -> String:
	if ui.profile == null or ui.profile.get("monster_hunted", false) or not Monster.here(ui.game) or Monster.watching(ui.game):
		return ""
	return HINT

# Whether this redraw shows the plate: from the first round until the redraw that shows it fall.
static func shows(ui) -> bool:
	if ui.game == null or ui.game.monster.is_empty() or ui.game.phase == "mulligan":
		return false
	return ui.game.monster["state"] != "slain" or (Plate.last.get("battle", -1) == ui.battle_serial and Plate.last.get("state", "") != "slain")

# How much of the lanes' width the plate takes on the sideways table (battle_board.gd keeps the fights clear of it).
static func lane_room(ui) -> float:
	if UITheme.upright or not shows(ui):
		return 0.0
	return (WIDE.x if ui.lanes_folded else Kit.tall(ui).x) + EDGE * 2.0

static func icon(id) -> String:
	return ArtFolder.find("powers", str(id))

# What the pieces below share (inner classes can't reach this script's own functions).
class Kit:
	# Its size in open lanes: a big window's taller table gives it more.
	static func tall(ui) -> Vector2:
		return (TALL * clampf(ui.LANE_H / 147.0, 1.0, 1.3)).round()

	static func power_text(db, id) -> String:
		return str(db.powers.get(str(id), {}).get("text", "")).trim_prefix("Monster power. ")

	static func words(ui) -> String:
		var m = ui.game.monster
		var move = Monster.next_move(m)
		var out = "%s. A wild monster: it belongs to nobody and attacks both sides." % m["name"]
		if Monster.watching(ui.game):
			out += "\nIt holds back while the last stand is fought."
		elif m["state"] == "coming":
			out += "\nIt arrives at the start of Round %d." % int(m["arrives"])
		else:
			out += "\n%d of %d health. At each Round Start it attacks. Next: %s." % [int(m["hp"]), int(m["max"]), Monster.MOVES[move]]
			for p in [ui.ME, ui.FOE]:
				out += "\n%s: %s." % ["Your side" if p == ui.ME else "The enemy", Monster.says(move, Monster.bite(m, p))]
			out += "\nIt turns on whoever hurt it most. It never lands the last blow on a Nexus."
		out += "\nWhoever lands the last hit takes its power: %s" % power_text(ui.db, m["power"])
		if int(m.get("gold", 0)) > 0:
			out += "\nAlso worth %d gold if you win." % int(m["gold"])
		if m["state"] == "here" and not Monster.watching(ui.game):
			out += "\nYou are hunting it. Press again to stop." if m["hunters"][ui.ME] else "\nPress to hunt it: your hits on the enemy Nexus land on it first."
		return out

	# A press: start or stop the hunt, which is free and shows nothing hidden. While a card waits for a target and may
	# take the enemy Nexus, the press starts the hunt and picks the Nexus, so the hit lands on the monster.
	static func press(ui):
		if ui.watching or ui.game == null or not ui.held_move.is_empty() or not Monster.here(ui.game) or Monster.watching(ui.game):
			return
		var nexus = ui.game.nexus_id(ui.FOE)
		var picking = ui._is_target(nexus)
		var on = true if picking else not ui.game.monster["hunters"][ui.ME]
		if ui.game.apply({"type": "hunt", "player": ui.ME, "on": on}):
			if ui.profile != null:
				ui.profile["monster_hunted"] = true
			ui.sfx("click")
			if ui.run != null and ui.run.state.get("status", "") == "combat":
				ui.run.record_combat(ui.game.history)
				ui.save_run()
			if not picking:
				ui.tap_refresh(Callable(), "")
		if picking:
			ui._pick_target(nexus)

	# The picture cut to `into`, round the monster's face.
	static func portrait(on: CanvasItem, tex, into: Rect2, face: Vector2, wide: float, tint: Color):
		var s = Vector2(tex.get_size())
		var w = min(s.x * wide, s.y * into.size.x / into.size.y)
		var h = w * into.size.y / into.size.x
		var at = Vector2(clampf(face.x * s.x - w / 2.0, 0.0, s.x - w), clampf(face.y * s.y - h * 0.42, 0.0, s.y - h))
		on.draw_texture_rect_region(tex, into, Rect2(at, Vector2(w, h)), tint)

	# One line that shrinks until it fits. Returns the size it was drawn at.
	static func line(on: CanvasItem, f: Font, text: String, at: Vector2, w: float, fs: int, col: Color, align = HORIZONTAL_ALIGNMENT_LEFT) -> int:
		while fs > 9 and f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w:
			fs -= 1
		on.draw_string_outline(f, at, text, align, w, fs, 4, Color(0, 0, 0, 0.85))
		on.draw_string(f, at, text, align, w, fs, col)
		return fs

	# Three slashes of a claw: its mark on the map, the bar and the plate.
	static func claw(on: CanvasItem, c: Vector2, r: float, col: Color):
		for k in range(3):
			var x = (k - 1) * r * 0.62
			var top = c + Vector2(x + r * 0.34, -r * (0.95 if k == 1 else 0.7))
			var foot = c + Vector2(x - r * 0.3, r * (0.95 if k == 1 else 0.7))
			var side = (foot - top).orthogonal().normalized() * r * 0.2
			var mid = (top + foot) / 2.0
			on.draw_colored_polygon(PackedVector2Array([top, mid + side, foot, mid - side * 0.6]), col)

class Plate extends Control:
	static var last = {}     # {"battle": serial, "state": what the last redraw showed}
	var ui = null
	var m = {}               # the monster as this redraw found it
	var file = ""
	var face = Vector2(0.5, 0.2)
	var state = ""           # what it shows: hold() winds these back to before the moments to come
	var hp = 0
	var move = ""
	var bites = [0, 0]
	var angry = -1
	var loses = 0            # what the fight you are setting up would take off it (combat_preview.gd)
	var target = false
	var flash = 0.0
	var over = false
	var strip = null         # upright: the free band it lies in

	func setup(main, upright_room):
		ui = main
		strip = upright_room
		name = "MonsterPlate"
		m = ui.game.monster
		var info = Monsters.find(m["id"])
		face = Vector2(float(info.get("face", [0.5, 0.2])[0]), float(info.get("face", [0.5, 0.2])[1]))
		file = ui.db.art_file(str(m["card"]))
		state = "watching" if Monster.watching(ui.game) and m["state"] != "slain" else str(m["state"])
		hp = int(m["hp"])
		move = Monster.next_move(m)
		angry = Monster.angry_with(m)
		bites = [Monster.bite(m, 0), Monster.bite(m, 1)]
		loses = int(ui.preview.get("monster", 0))
		last = {"battle": ui.battle_serial, "state": state}
		target = state == "here" and ui._is_target(ui.game.nexus_id(ui.FOE))
		mouse_filter = Control.MOUSE_FILTER_STOP
		if state == "here" and not ui.watching:
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var text = Kit.words(ui)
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
				Kit.press(ui))
		var page = Control.new()   # the page lays its children out itself: the plate stands freely inside this one
		page.name = "MonsterPage"
		page.mouse_filter = Control.MOUSE_FILTER_IGNORE
		page.add_child(self)
		ui.screen_root.add_child(page)
		page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		GiantUI.Kit.follow(ui, [page, ui.table_parts.get("line"), ui.table_parts.get("foe_lane"), ui.table_parts.get("my_lane"), strip], place)
		return self

	func place():
		var mine = ui.table_parts.get("my_lane")
		var foes = ui.table_parts.get("foe_lane")
		if not is_inside_tree() or not is_instance_valid(mine) or not is_instance_valid(foes) or mine.size.x <= 0:
			return
		var inv = get_parent().get_global_transform().affine_inverse()
		if is_instance_valid(strip):
			var h = clampf(strip.size.y - 2.0, 44.0, 66.0)
			size = Vector2(min(strip.size.x - 12.0, 560.0), h)
			position = inv * strip.get_global_rect().get_center() - size / 2.0
		else:
			var top = inv * foes.global_position
			var foot = inv * mine.get_global_rect().end
			var tall = Kit.tall(ui)
			size = Vector2(tall.x, min(tall.y, foot.y - top.y - 8.0)) if foot.y - top.y >= 160.0 else Vector2(WIDE.x, min(WIDE.y, foot.y - top.y - 2.0))
			position = Vector2(foot.x - size.x - EDGE, (top.y + foot.y - size.y) / 2.0)
		pivot_offset = size / 2.0
		queue_redraw()

	func show_hp(n):
		hp = int(n)
		queue_redraw()

	func show_now():   # everything as the battle has it now
		state = "watching" if Monster.watching(ui.game) and m["state"] != "slain" else str(m["state"])
		move = Monster.next_move(m)
		angry = Monster.angry_with(m)
		bites = [Monster.bite(m, 0), Monster.bite(m, 1)]
		queue_redraw()

	func set_flash(f: float):
		flash = f
		queue_redraw()

	func _draw():
		var mine = m["hunters"][ui.ME] and state == "here"
		var theirs = m["hunters"][ui.FOE] and state == "here"
		var rim = HUNT if mine else (Color("#6ab0ff") if target else Color(COLOUR, 0.95 if over else 0.6))
		var r = Rect2(Vector2.ZERO, size)
		draw_style_box(UITheme.box(Color(0.014, 0.03, 0.03, 0.94), rim, 3 if mine or target else 2, 10), r)
		var f = UITheme.ui_font(700, 1)
		if f == null:
			f = ThemeDB.fallback_font
		var tint = Color(0.55, 0.58, 0.64) if state in ["coming", "watching"] else Color.WHITE.lerp(Color(2.0, 1.6, 1.4), flash)
		var tall = size.y >= 150.0
		var low = size.y < 80.0     # upright's strip: its marks stand among the words, not on the small picture
		var pic = Rect2(4, 4, size.x - 8, size.y * 0.4) if tall else Rect2(4, 4, (size.y - 8) * (1.8 if low else 1.0), size.y - 8)
		var tex = CardWidget.texture_for(self, file, pic.size.x * 1.6) if file != "" else null
		if tex != null:
			Kit.portrait(self, tex, pic, face, 0.62 if tall else 0.7, tint)
		if mine:
			GiantUI.Kit.reticle(self, pic.get_center(), min(pic.size.x, pic.size.y) * 0.34, HUNT)
		if theirs and not low:
			var tag = Rect2(pic.position + Vector2(0, 5), Vector2(min(pic.size.x, 94.0), 17))
			draw_rect(tag, Color(0.35, 0.04, 0.04, 0.92))
			draw_rect(Rect2(tag.position, Vector2(3, tag.size.y)), FOE_HUNT)
			Kit.line(self, f, "ENEMY HUNTS", tag.position + Vector2(7, 13), tag.size.x - 10, 11, Color("#ffd9d2"))
		if not low and state == "here" and angry != -1 and move != "daze":   # it turns on whoever hurt it most
			var you = angry == ui.ME
			var mad = Rect2(pic.position.x, pic.end.y - 18, pic.size.x, 18)
			draw_rect(mad, Color(0.36, 0.03, 0.03, 0.9) if you else Color(0.03, 0.12, 0.25, 0.9))
			Kit.line(self, f, "%d MORE TO %s" % [int(m["rage"]), "YOU" if you else "THE ENEMY" if tall else "ENEMY"], mad.position + Vector2(3, 13), mad.size.x - 6, 12,
				Color("#ffd0c8") if you else Color("#cfe6ff"), HORIZONTAL_ALIGNMENT_CENTER)
		if tall:
			_tall(f, pic)
		else:
			_wide(f, Rect2(pic.end.x + 9, 4, size.x - pic.end.x - 17, size.y - 8))

	func _tall(f: Font, pic: Rect2):
		var x = 9.0
		var w = size.x - 18.0
		var y = pic.end.y
		Kit.line(self, f, str(m["short"]).to_upper(), Vector2(x, y + 16), w, UITheme.fs(14), COLOUR.lightened(0.35))
		if state == "coming":
			Kit.line(self, f, "ARRIVES ROUND %d" % int(m["arrives"]), Vector2(x, y + 36), w, UITheme.fs(12), HUNT)
			_text("It will attack both sides. Whoever lands the last hit takes its power.", Vector2(x, y + 54), w, size.y - y - 48)
			return
		_bar(Rect2(x, y + 21, w, 16), f)
		var foot = size.y - 23.0
		_next(f, Vector2(x, y + 53), w, foot - y - 55)
		_pill(f, Rect2(6, foot, size.x - 12, 18))

	func _wide(f: Font, area: Rect2):
		var x = area.position.x
		var low = area.size.y < 80.0     # name and bar on the left, its next attack on the right
		var w = area.size.x * 0.48 if low else area.size.x
		var name_fs = UITheme.fs(14)
		var top = area.position.y + (area.size.y * 0.38 if low else 15.0)
		var hunted = low and state == "here" and m["hunters"][ui.FOE]
		Kit.line(self, f, str(m["short"]).to_upper(), Vector2(x, top), w * (0.55 if hunted else 1.0), name_fs, COLOUR.lightened(0.35))
		if hunted:
			Kit.line(self, f, "ENEMY HUNTS", Vector2(x + w * 0.55, top), w * 0.45, 11, FOE_HUNT, HORIZONTAL_ALIGNMENT_RIGHT)
		var right = Vector2(x + w + 12, area.position.y + area.size.y * 0.38) if low else Vector2(x, area.position.y + 57)
		var rw = area.size.x - w - 12 if low else w
		if state == "coming":
			Kit.line(self, f, "ARRIVES ROUND %d" % int(m["arrives"]), Vector2(x, area.position.y + (area.size.y * 0.84 if low else 36.0)), w, UITheme.fs(12), HUNT)
			_text("It will attack both sides.", right, rw, 30.0)
			return
		_bar(Rect2(x, area.position.y + (area.size.y * 0.5 if low else 22.0), w, clampf(area.size.y * 0.4, 15.0, 19.0)), f)
		_next(f, right, rw, area.end.y - right.y if low else 17.0, low)
		if not low:
			_pill(f, Rect2(x, area.end.y - 20, w, 18))

	func _bar(bar: Rect2, f: Font):
		draw_style_box(UITheme.box(Color(0, 0, 0, 0.65), Color(1, 1, 1, 0.14), 1, 4), bar)
		var most = max(1.0, float(m["max"]))
		var k = clampf(hp / most, 0.0, 1.0)
		var full = Rect2(bar.position, Vector2(max(6.0, bar.size.x * k), bar.size.y))
		if hp > 0:
			draw_style_box(UITheme.box(Color("#4f9e3a").lerp(Color.WHITE, flash * 0.7), Color(1, 1, 1, 0.25), 0, 4), full)
			var off = min(loses, hp)
			if off > 0:   # what your fight would take off
				var cut = bar.size.x * off / most
				draw_rect(Rect2(full.end.x - cut, bar.position.y, cut, bar.size.y), Color(1.0, 0.82, 0.35, 0.85))
		var n = "%d / %d" % [hp, int(m["max"])] if loses <= 0 else ("FALLS TO YOU" if loses >= hp else "%d - %d" % [hp, loses])
		var ns = int(clampf(bar.size.y - 3.0, 10.0, 15.0))
		Kit.line(self, f, n, Vector2(bar.position.x + 2, bar.get_center().y + ns * 0.36), bar.size.x - 4, ns, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)

	# Its next attack. Both sides take the same (what its anger adds is on its picture), so one number says it.
	func _next(f: Font, at: Vector2, w: float, room: float, with_anger = false):
		var fs = UITheme.fs(12)
		if state == "watching":
			Kit.line(self, f, "IT HOLDS BACK", at, w, fs, Color("#ffe9b0"))
			_text("The last stand is yours alone.", at + Vector2(0, fs + 3), w, room)
			return
		var title = "NEXT: %s" % str(Monster.MOVES[move]).to_upper()
		Kit.line(self, f, title, at, w, fs, Color("#ffe9b0"))
		var words = Monster.says(move, min(bites[0], bites[1]))
		if with_anger and angry != -1 and move != "daze":
			words += ". %d more to %s" % [int(m["rage"]), "you" if angry == ui.ME else "the enemy"]
		_text(words, at + Vector2(0, fs + 3), w, room)

	func _text(words: String, at: Vector2, w: float, room: float):   # at: its first baseline
		var f = UITheme.ui_font(500, 0)
		if f == null:
			f = ThemeDB.fallback_font
		var fs = UITheme.fs(11)
		while fs > 9 and f.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, w, fs).y > room:
			fs -= 1
		draw_multiline_string(f, at, words, HORIZONTAL_ALIGNMENT_LEFT, w, fs, -1, UITheme.TEXT)

	func _pill(f: Font, r: Rect2):
		if state != "here" or ui.watching:
			return
		var on = m["hunters"][ui.ME]
		draw_style_box(UITheme.box(Color(HUNT, 0.95) if on else Color(1, 1, 1, 0.16 if over else 0.09), Color(HUNT, 0.8), 1, 9), r)
		var fs = int(clampf(r.size.y - 6.0, 10.0, 13.0))
		var at = Vector2(r.position.x + 4, r.get_center().y + fs * 0.36)
		if on:
			draw_string(f, at, "YOU HUNT IT", HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 8, fs, Color("#2a1c02"))
		else:
			Kit.line(self, f, "TAP TO HUNT", at, r.size.x - 8, fs, HUNT, HORIZONTAL_ALIGNMENT_CENTER)

# ---------- the stop's preview ----------
static func section(ui, id: String) -> VBoxContainer:
	var m = Monsters.find(id)
	var cfg = Monsters.config(id)
	var v = VBoxContainer.new()
	v.name = "MonsterSection"
	v.add_theme_constant_override("separation", 6)
	var cap = Label.new()
	cap.name = "MonsterCaption"
	cap.text = "WILD MONSTER: " + str(m["name"]).to_upper()
	UITheme.caption(cap)
	cap.add_theme_color_override("font_color", COLOUR)
	cap.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(cap)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	row.add_child(Face.new().setup(ui.db.art_file(str(m["card"])), m["face"]))
	_words(row, "\"%s\"\nIt arrives in Round %d and attacks both sides at each Round Start: %s." % [m["about"], int(cfg["arrives"]),
		" then ".join(PackedStringArray(cfg["moves"].map(func(x): return Monster.MOVES[x])))])
	var prize = HBoxContainer.new()
	prize.add_theme_constant_override("separation", 10)
	v.add_child(prize)
	var pic = TextureRect.new()
	pic.custom_minimum_size = Vector2(46, 46)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pic.texture = CardWidget.card_texture(icon(m["power"]), 46)
	prize.add_child(pic)
	var p = ui.db.powers[m["power"]]
	_words(prize, "Whoever lands the last hit takes %s: %s Worth %d gold to you." % [p["name"], Kit.power_text(ui.db, m["power"]), int(cfg["gold"])])
	return v

static func _words(box, text: String):
	var l = Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", UITheme.fs(14))
	l.add_theme_color_override("font_color", UITheme.TEXT)
	box.add_child(l)

class Face extends Control:
	var file = ""
	var at = Vector2(0.5, 0.2)

	func setup(of_file: String, face: Array) -> Control:
		file = of_file
		at = Vector2(float(face[0]), float(face[1]))
		custom_minimum_size = Vector2(92, 80)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		return self

	func _draw():
		draw_style_box(UITheme.box(Color(0, 0, 0, 0.5), Color(COLOUR, 0.7), 2, 8), Rect2(Vector2.ZERO, size))
		var tex = CardWidget.texture_for(self, file, size.x * 1.6) if file != "" else null
		if tex != null:
			Kit.portrait(self, tex, Rect2(3, 3, size.x - 6, size.y - 6), at, 0.66, Color.WHITE)

# ---------- the moments ----------
# BattleFx.plan puts its attack ("monster_act") and the bolts to what it bites in place itself; this adds the rest and
# sends the blows that hit the monster at its plate.
static func steps(events: Array, out: Array, full: bool) -> Array:
	var more = []
	var landings = GiantUI.landings(events, out, "monster_hit")
	var last = 0.2
	for i in range(events.size()):
		var e = events[i]
		match str(e.get("t", "")):
			"monster_come":
				more.append({"anim": "monster_come", "at": max(_after(out, 0.25), ROUND_WAIT if full and out.any(func(s): return s["anim"] == "round") else 0.0), "name": str(e["name"]), "full": full})
			"monster_hit":
				var land = landings[i]
				if land["by"] != null:
					land["by"]["at_monster"] = true
				last = max(last, float(land["at"]))
				more.append({"anim": "monster_hit", "at": last, "side": int(e["p"]), "amount": int(e["amount"]), "left": int(e["left"]), "full": full})
			"monster_slain":
				more.append({"anim": "monster_slain", "at": last + 0.1, "side": int(e["p"]), "name": str(e["name"]), "power": str(e["power"]), "full": full})
	return out + more

static func _after(out: Array, gap: float) -> float:
	var t = 0.0
	for s in out:
		if s["anim"] in ["lunge", "zap", "nexus_hit", "death"]:
			t = max(t, float(s["at"]) + 0.2)
	return t + gap

# Blows at the monster fly to its plate, its own fly from there (BattleFx._target_point and the bolts).
static func aim(plan: Array, plate):
	if not is_instance_valid(plate):
		return
	for s in plan:
		if s.get("at_monster", false):
			s["spot"] = plate
		elif s["anim"] == "zap" and s.has("monster"):
			s["from"] = plate

# Before anything moves: the plate shows what was there before.
static func hold(plan: Array, plate):
	if not is_instance_valid(plate):
		return
	for i in range(plan.size() - 1, -1, -1):
		var s = plan[i]
		match s["anim"]:
			"monster_hit":
				plate.show_hp(int(s["left"]) + int(s["amount"]))
				plate.state = "here"
			"monster_come":
				plate.state = "coming"
			"monster_act":
				plate.move = str(s["move"])
				plate.bites = s["bites"]
				plate.angry = int(s["angry"])
	plate.queue_redraw()

static func play(layer: Control, s: Dictionary, plate, heroes: Array, center: Vector2):
	if not is_instance_valid(plate):
		return
	var at = float(s["at"])
	var c = plate.get_global_rect().get_center()
	var big = 44 if not UITheme.upright else 32
	var beside = center - Vector2(0.0 if UITheme.upright else plate.size.x * 0.55, 0.0)   # the big words, clear of its plate
	match s["anim"]:
		"monster_come":
			var t = Juice._tw(plate)
			t.tween_interval(at)
			t.tween_callback(plate.show_now)
			t.tween_property(plate, "scale", Vector2(1.18, 1.18), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			t.tween_property(plate, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			Painted.play(layer, "impact_huge", c, at + 0.1, {"scale": 1.1, "seed": 5})
			Juice.ring(layer, c, COLOUR, at + 0.1, 2.2)
			if s["full"]:
				Juice.screen_flash(layer, COLOUR, at + 0.1, 0.16)
			Juice.callout(layer, str(s["name"]).to_upper(), beside, at + 0.1, COLOUR.lightened(0.2), big, s["full"], "It attacks both sides. The last hit takes its power", 0.95)
		"monster_act":
			var t = Juice._tw(plate)
			t.tween_interval(at)
			t.tween_property(plate, "scale", Vector2(1.16, 1.16), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			t.tween_property(plate, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			t.tween_callback(plate.show_now)
			var sub = "" if int(s["angry"]) == -1 else ("It turns on you" if int(s["angry"]) == plate.ui.ME else "It turns on the enemy")
			Juice.ring(layer, c, COLOUR, at + 0.12, 1.8)
			Juice.callout(layer, str(Monster.MOVES.get(s["move"], "")).to_upper(), c + Vector2(-plate.size.x * 0.9 if not UITheme.upright else 0.0, 0), at + 0.05, COLOUR, int(big * 0.8), false, sub, 0.5)
		"monster_hit":
			var t = Juice._tw(plate)
			t.tween_interval(at)
			t.tween_callback(plate.show_hp.bind(int(s["left"])))
			t.tween_method(plate.set_flash, 1.0, 0.0, 0.35)
			var hard = int(s["amount"]) >= 5
			Painted.play(layer, "nexus_hit", c, at, {"seed": int(s["amount"]) + 3, "scale": 0.85 if hard else 0.6})
			Juice.ring(layer, c, COLOUR, at, 1.3)
			Juice.callout(layer, "-%d" % int(s["amount"]), c, at, Color("#ff6a5a"), 40 if hard else 32, false, "", 0.45)
		"monster_slain":
			var r = plate.get_global_rect()
			Juice.shatter(layer, r, COLOUR, at, 13, 1.5)
			Painted.play(layer, "shatter", c, at, {"scale": 1.5, "seed": 9})
			if s["full"]:
				Painted.play(layer, "impact_huge", c, at, {"scale": 1.0, "seed": 4})
				Juice.screen_flash(layer, COLOUR, at, 0.2)
			var t = Juice._tw(plate)
			t.tween_interval(at)
			t.tween_property(plate, "modulate:a", 0.0, 0.18)
			t.tween_callback(func(): plate.mouse_filter = Control.MOUSE_FILTER_IGNORE)
			var yours = int(s["side"]) == plate.ui.ME
			var p = plate.ui.db.powers.get(s["power"], {})
			Juice.callout(layer, "YOU TAKE ITS POWER" if yours else "THE ENEMY TAKES ITS POWER", beside, at + 0.12, HUNT if yours else FOE_HUNT, big, s["full"],
				"%s: %s" % [str(p.get("name", "")), Kit.power_text(plate.ui.db, s["power"])], 1.3)
			_trophy(layer, icon(s["power"]), c, heroes[int(s["side"])], at + 0.2, HUNT if yours else FOE_HUNT)

# The power leaves the fallen monster and flies to whoever took it.
static func _trophy(layer: Control, file: String, from: Vector2, hero, at: float, col: Color):
	if file == "" or not is_instance_valid(hero):
		return
	var pic = TextureRect.new()
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.size = Vector2(76, 76)
	pic.pivot_offset = pic.size / 2.0
	pic.texture = CardWidget.card_texture(file, 76)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.modulate.a = 0.0
	pic.z_index = 30
	layer.add_child(pic)
	var inv = layer.get_global_transform().affine_inverse()
	var to = hero.get_global_rect().get_center()
	pic.position = inv * from - pic.size / 2.0
	var t = Juice._tw(pic)
	t.tween_interval(at)
	t.tween_property(pic, "modulate:a", 1.0, 0.12)
	t.parallel().tween_property(pic, "scale", Vector2(1.25, 1.25), 0.2).from(Vector2(0.4, 0.4)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.35)
	t.tween_property(pic, "position", inv * to - pic.size / 2.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(pic, "scale", Vector2(0.6, 0.6), 0.45)
	t.tween_property(pic, "modulate:a", 0.0, 0.12)
	Juice.ring(layer, to, col, at + 1.15, 2.0)
