# Outcome icons on story and trader choices (UI pass 62): the line under a choice says what it does in words
# ("Lose 3 Nexus health, choose a power"); a small icon for each kind of outcome, in the order the words name them,
# sits at the right of the choice so the options read at a glance, as on the map's stop chips.
extends RefCounted

const StatIcon = preload("res://src/ui/stat_icon.gd")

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
static func add(b: Control, text, side := 20.0) -> Variant:
	return place(b, kinds_for(text), side)

# The same with the icons named.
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
