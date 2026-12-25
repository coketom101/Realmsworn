extends RefCounted
# The icons of a unit on the phone boards (2026-12-25, Thomas: "group small icons on a unit into one badge you can tap to
# read", then "display keyword icons on cards when played"): its keywords are a row of icons on the card
# (keyword_row.gd), and everything else, its statuses, items and a loss of Power or Health, is one round badge in the
# corner: the one thing you most need to know, bigger, with "+2" on it when there is more. Red rim: something on the unit
# is bad for it. A tap on the row or the badge opens Panel, which lists all of it with names and rules words. The PC
# table keeps its strip (a hover explains it). A unit that has only grown has neither: its green Power and Health say so.
const UITheme = preload("res://src/ui/ui_theme.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const BAD = CardWidget.EFFECT_BAD

# What comes first in the row, and leads the badge: what decides a block or a spell now, before what works by itself.
const FIRST = ["mask", "barrier", "spellshield", "elusive", "challenger", "fearsome", "cant_block", "immobile", "double_attack",
	"quick_attack", "deathless", "ephemeral", "overwhelm", "lifesteal", "tough", "impact", "regeneration", "thorns", "scout", "last_breath"]
const STATUS_TEXT = {"frostbite": "Its Power is 0 for this round.", "stun": "It leaves the fight and can't attack or block this round.",
	"silence": "Its rules text and keywords are gone."}

# A tile's info -> {"entries": all of it, what matters most first; "icons": its keywords, for the row; "marks": the rest,
# for the badge, its lead first; "more": how many marks besides the lead; "bad": one of them is} or {} (nothing to say).
static func of(info: Dictionary, db) -> Dictionary:
	var list = CardWidget.entries_of(info)
	var ranked = []
	for i in range(list.size()):
		list[i]["bad"] = is_bad(list[i], db)
		ranked.append([_rank(list[i], db), i, list[i]])
	ranked.sort_custom(func(a, b): return a[0] < b[0] if a[0] != b[0] else a[1] < b[1])
	var entries = ranked.map(func(r): return r[2])
	var icons = entries.filter(func(e): return e["kind"] == "keyword")
	var marks = entries.filter(func(e): return e["kind"] != "keyword" and not (e["kind"] == "buff" and e["up"]))
	if icons.is_empty() and marks.is_empty():
		return {}
	return {"entries": entries, "icons": icons, "marks": marks, "more": max(0, marks.size() - 1), "bad": marks.any(func(e): return e["bad"])}

static func is_bad(e: Dictionary, db) -> bool:
	match str(e["kind"]):
		"status":
			return true
		"buff":
			return not e["up"]
		"keyword":
			return bool(db.keywords.get(e["id"], {}).get("harmful", false))
	return false

static func _rank(e, db) -> int:
	match str(e["kind"]):
		"status":
			return 0
		"keyword":
			if is_bad(e, db):
				return 1
			var i = FIRST.find(e["id"])
			return 2 + i if i >= 0 else 50
		"item":
			return 60
	return 70 if e["up"] else 40

# One entry in words: [name, text].
static func words(e: Dictionary, db) -> Array:
	match str(e["kind"]):
		"status":
			return [str(e["name"]), STATUS_TEXT.get(str(e["id"]), "")]
		"item":
			var n = int(e["count"])
			return [str(e["name"]) + (" x%d" % n if n > 1 else ""), str(db.items.get(str(e["id"]), {}).get("text", ""))]
		"buff":
			return [str(e["text"]), "Stronger than it came." if e["up"] else ("Weaker than it came." if e["down"] else "Not as it came.")]
	return [str(e["name"]), str(db.keywords.get(str(e["id"]), {}).get("text", ""))]

class Mark extends Control:
	var entry = {}
	func _draw():
		if not entry.is_empty():
			CardWidget.draw_effect(self, entry, size / 2.0, min(size.x, size.y) / 2.0)

# The list a tap on a badge opens, beside its unit. The next tap anywhere closes it, and does nothing else.
class EffectPanel extends Button:
	const WIDE = 340.0
	const ICON = 34.0
	const EDGE = 10.0
	const BLEED = 200.0   # over the page's margins too
	var by = null
	var box = null
	var scroll = null
	var list = null

	# rows: [{"entry" ({} = no picture), "name", "text", "bad"}]
	func setup(ui, title: String, rows: Array, unit: Control):
		name = "EffectPanel"
		flat = true
		focus_mode = Control.FOCUS_NONE
		z_index = 40
		set_meta("back", true)
		by = unit
		for st in ["normal", "hover", "pressed", "focus"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		for side in [SIDE_LEFT, SIDE_TOP]:
			set_offset(side, -BLEED)
		for side in [SIDE_RIGHT, SIDE_BOTTOM]:
			set_offset(side, BLEED)
		pressed.connect(close)
		box = PanelContainer.new()
		var sb = UITheme.box(Color(0.025, 0.035, 0.10, 0.97), Color(UITheme.GOLD, 0.7), 2, 14)
		sb.set_content_margin_all(12)
		sb.shadow_color = Color(0, 0, 0, 0.55)
		sb.shadow_size = 14
		box.add_theme_stylebox_override("panel", sb)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(box)
		scroll = ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.mouse_filter = Control.MOUSE_FILTER_PASS
		box.add_child(scroll)
		list = VBoxContainer.new()
		list.custom_minimum_size.x = WIDE
		list.add_theme_constant_override("separation", 9)
		list.mouse_filter = Control.MOUSE_FILTER_IGNORE
		scroll.add_child(list)
		UITheme.heading(ui._add_label(list, title.to_upper(), 13), 13, UITheme.DIM, 2, 700)
		for r in rows:
			var line = HBoxContainer.new()
			line.name = "Effect%d" % list.get_child_count()
			line.add_theme_constant_override("separation", 10)
			line.mouse_filter = Control.MOUSE_FILTER_IGNORE
			list.add_child(line)
			var m = Mark.new()
			m.custom_minimum_size = Vector2(ICON, ICON)
			m.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			m.mouse_filter = Control.MOUSE_FILTER_IGNORE
			m.entry = r["entry"]
			line.add_child(m)
			var col = VBoxContainer.new()
			col.add_theme_constant_override("separation", 0)
			col.mouse_filter = Control.MOUSE_FILTER_IGNORE
			line.add_child(col)
			var tone = BAD if r["bad"] else UITheme.GOLD_BRIGHT
			UITheme.heading(ui._add_label(col, str(r["name"]), 17), 17, tone, 0, 700)
			if str(r["text"]) != "":
				var t = ui._add_label(col, str(r["text"]), 15, UITheme.TEXT)
				t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				t.custom_minimum_size.x = WIDE - ICON - 10.0
		for l in list.find_children("*", "Label", true, false):
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_place()
		list.minimum_size_changed.connect(_place)
		if not UITheme.reduced_motion and is_inside_tree():
			box.modulate.a = 0.0
			create_tween().tween_property(box, "modulate:a", 1.0, 0.10)

	func close():
		hide()
		queue_free()

	# Beside the unit, on the side with more room; always whole on the screen (it scrolls when a unit carries too much).
	func _place():
		if not is_instance_valid(by) or not is_inside_tree():
			return
		var room = get_viewport_rect().size
		scroll.custom_minimum_size = Vector2(WIDE, min(list.get_combined_minimum_size().y, room.y - 2.0 * EDGE - 28.0))
		box.size = box.get_combined_minimum_size()
		var u = by.get_global_rect()
		var at = Vector2(u.end.x + EDGE, u.get_center().y - box.size.y / 2.0)
		if u.end.x + EDGE + box.size.x > room.x - EDGE:
			at.x = u.position.x - box.size.x - EDGE
		if at.x < EDGE:   # upright there is no room at its side: over or under it
			at.x = u.get_center().x - box.size.x / 2.0
			at.y = u.position.y - box.size.y - EDGE if u.position.y > room.y - u.end.y else u.end.y + EDGE
		at = at.clamp(Vector2(EDGE, EDGE), (room - box.size - Vector2(EDGE, EDGE)).max(Vector2(EDGE, EDGE)))
		box.position = at - global_position
