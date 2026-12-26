# Outcome icons on story and trader choices (UI pass 62): the line under a choice says what it does in words
# ("Lose 3 Nexus health, choose a power"); a small icon for each kind of outcome, in the order the words name them,
# sits at the right of the choice so the options read at a glance, as on the map's stop chips.
extends RefCounted

const StatIcon = preload("res://src/ui/stat_icon.gd")
const Medal = preload("res://src/ui/stop_medal.gd")

const MOST = 3
# word -> icon kind, checked in this order at each word of the outcome line
const WORDS = [
	["revive", "revive"], ["reroll", "reroll"], ["heal", "heal"], ["nexus", "heart"], ["health", "heart"],
	["gold", "coin"], ["power", "power"], ["relic", "relic"], ["item", "item"], ["battle", "sword"], ["fight", "sword"],
	["support", "unit"], ["champion", "unit"], ["card", "card"], ["curse", "card"], ["fragment", "shard"],
	["gemstone", "gem"], ["stardust", "star"],
]

# The icon kinds for an outcome line, first named first, each once, at most MOST.
static func kinds_for(text) -> Array:
	var out = []
	var words = str(text).to_lower().replace(",", " ").replace(".", " ").replace("(", " ").replace(")", " ").split(" ", false)
	for w in words:
		for pair in WORDS:
			if pair[0] == "heal" and w.begins_with("health"):
				continue   # (Nexus health is the heart below)
			if w.begins_with(pair[0]) and not out.has(pair[1]):
				# "Nexus health" is one heart; healing it is the green cross already named
				if pair[1] == "heart" and out.has("heal"):
					break
				out.append(pair[1])
				break
		if out.size() >= MOST:
			break
	return out

# Puts the icons at the right end of a choice made by UITheme.option_box (and keeps its words clear of them).
static func place(b: Control, kinds: Array, side := 20.0) -> Variant:
	if kinds.is_empty():
		return null
	var row = HBoxContainer.new()
	row.name = "OptionIcons"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 6)
	row.alignment = BoxContainer.ALIGNMENT_END
	for k in kinds:
		var ic = StatIcon.make(k, side)
		if b is BaseButton and b.disabled:
			ic.modulate = Color(1, 1, 1, 0.4)
		row.add_child(ic)
	var w = kinds.size() * side + (kinds.size() - 1) * 6.0
	row.anchor_left = 1.0
	row.anchor_right = 1.0
	row.anchor_top = 0.5
	row.anchor_bottom = 0.5
	row.offset_left = -w - 16.0
	row.offset_right = -16.0
	row.offset_top = -side / 2.0
	row.offset_bottom = side / 2.0
	b.add_child(row)
	var words = b.get_node_or_null("OptionText")
	if words != null:
		words.add_theme_constant_override("margin_right", int(w + 26.0))
	return row

# What a choice is about, for the medal at its left: a fight before anything else, then the last gain it names, then
# gold or health; "" when it names nothing (you walk on).
static func lead_kind(kinds: Array) -> String:
	if kinds.has("sword"):
		return "sword"
	var gains = kinds.filter(func(k): return not k in ["coin", "heart"])
	if not gains.is_empty():
		return gains[-1]
	return "coin" if kinds.has("coin") else (kinds[0] if not kinds.is_empty() else "")

# A choice with a medal of what it is about at its left and the rest of its outcomes at the right (design overhaul part 5).
static func dress(b: Button, kinds: Array, side := 20.0):
	var lead = lead_kind(kinds)
	place(b, kinds.filter(func(k): return k != lead), side)
	var m = Lead.new()
	m.name = "OptionMedal"
	m.kind = lead
	m.off = b.disabled
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(m)
	m.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	m.offset_right = Lead.ROOM
	var words = b.get_node_or_null("OptionText")
	if words != null:
		words.add_theme_constant_override("margin_left", int(Lead.ROOM + 4))
	b.mouse_entered.connect(m.light.bind(true))
	b.mouse_exited.connect(m.light.bind(false))

class Lead extends Control:
	const ROOM = 60.0
	var kind = ""
	var off = false
	var lit = false
	func light(on):
		lit = on and not off
		queue_redraw()
	func _draw():
		var tone = StatIcon.COLOURS.get(kind, Color("#8fa0dc"))
		var c = Vector2(ROOM / 2.0 + 3.0, size.y / 2.0)
		var r = minf(21.0, size.y / 2.0 - 6.0)
		if off:
			modulate.a = 0.45
		if lit:
			for i in range(4):
				draw_circle(c, r + 8 - i * 2, Color(tone, 0.06), true, -1.0, true)
		Medal.draw(self, c, r, 3.0, Color("#b89a5a") if not lit else Color("#f3d48a"), Color("#0d1538").lerp(tone.darkened(0.55), 0.5))
		if kind == "":   # walk on: an arrow
			Medal.sign(self, "leave", c, r * 0.5, tone)
			return
		var ic = get_node_or_null("Sign")
		if ic == null:
			ic = StatIcon.make(kind, r * 1.2)
			ic.name = "Sign"
			add_child(ic)
		ic.size = Vector2(r, r) * 1.2
		ic.position = c - ic.size / 2.0
