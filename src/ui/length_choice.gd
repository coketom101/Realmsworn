extends RefCounted
# The choice between an adventure's full length and its quick one (src/adventure/short_road.gd), kept on the profile:
# on the world map's panel above START (with what it costs) and in the setup and picker pages' footer. No node of its own.
const ShortRoad = preload("res://src/adventure/short_road.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")

# The two buttons. `aid` "" (nothing chosen yet) or `counts` false (little room) leaves the stop counts out; `redraw` runs after a change.
static func buttons(ui, parent, aid, redraw: Callable, counts = true) -> void:
	var s = ShortRoad.summary(ui.db.adventures.get(aid, {}))
	if aid != "" and s.is_empty():
		return   # this adventure has only its full length
	var row = HBoxContainer.new()
	row.name = "LengthChoice"
	row.add_theme_constant_override("separation", 6)
	row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(row)
	var quick = ShortRoad.wanted(ui.profile)
	for q in [false, true]:
		var text = "Quick" if q else "Full"
		if counts and not s.is_empty():
			text += " - %d stops" % (s["stops"] if q else s["full"])
		var b = UITheme.chip(ui._add_button(row, text, _choose.bind(ui, q, redraw)), q == quick)
		b.name = "LengthQuick" if q else "LengthFull"
		b.set_meta("chip", true)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 44 if UITheme.phone_pages else 34
		b.tooltip_text = hint(s) if q else "The whole road, with every reward"

# What a quick run is and pays, in one or two short sentences.
static func hint(s) -> String:
	var pay = "part of the rewards" if s.is_empty() else "%d%% of the rewards" % int(round(s["share"] * 100))
	return "%s battles, %s. First-win rewards, records and Ascent need the full length." % [
		"A few" if s.is_empty() else str(s["battles"]), pay]

# The world map panel's block: the buttons and, for a quick run, what it pays.
static func block(ui, parent, aid, redraw: Callable) -> void:
	buttons(ui, parent, aid, redraw)
	var s = ShortRoad.summary(ui.db.adventures.get(aid, {}))
	if s.is_empty() or not ShortRoad.wanted(ui.profile):
		return
	var line = ui._add_label(parent, hint(s), 12, UITheme.TEXT)
	line.name = "LengthHint"
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

static func _choose(ui, quick, redraw: Callable) -> void:
	ShortRoad.want(ui.profile, quick)
	ui.save_profile()
	ui.sfx("click")
	redraw.call()
