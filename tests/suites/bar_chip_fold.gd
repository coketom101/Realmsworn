extends "res://tests/suite.gd"
# UI pass 19 (2026-12-12): battle bar info chips that don't fit (an upright phone) fold into one "INFO n" chip
# instead of running past the clipped box half cut off; the enemy's plate gives room first. Chips that act never fold.

func _bar(ui, words):
	var bar = HBoxContainer.new()
	var plate = PanelContainer.new()
	plate.name = "SidePlate%d" % ui.FOE
	plate.custom_minimum_size.x = 280
	bar.add_child(plate)
	var rest_box = Control.new()
	bar.add_child(rest_box)
	var rest = HBoxContainer.new()
	rest_box.add_child(rest)
	for n in ["EffectChip", "IntentChip", "MoveChip"]:
		var b = Button.new()
		b.name = n
		b.text = words
		b.tooltip_text = n + " text"
		rest.add_child(b)
	return [bar, rest_box, rest]

func test_wide_chips_fold_into_one():
	var ui = make_ui(5)
	var parts = _bar(ui, "A VERY LONG CHIP TEXT ".repeat(8))
	ui._screen_part()._fold_info_chips(parts[0], parts[1], parts[2])
	var names = parts[2].get_children().filter(func(c): return not c.is_queued_for_deletion()).map(func(c): return str(c.name))
	check(names.has("InfoChips"), "the info chips fold into one: %s" % [names])
	check(names.has("MoveChip"), "a chip that acts stays")
	check(not names.has("EffectChip") and not names.has("IntentChip"), "the folded ones are gone")
	var info = parts[2].get_node("InfoChips")
	check(info.tooltip_text.contains("EffectChip text") and info.tooltip_text.contains("IntentChip text"), "it lists both texts")
	check(parts[0].get_node("SidePlate%d" % ui.FOE).custom_minimum_size.x < 280, "the enemy's plate gave room first")
	completed = true

func test_short_chips_stay():
	var ui = make_ui(5)
	var parts = _bar(ui, "X")
	ui._screen_part()._fold_info_chips(parts[0], parts[1], parts[2])
	check(parts[2].get_node_or_null("EffectChip") != null and parts[2].get_node_or_null("InfoChips") == null, "chips that fit are left alone")
	check(parts[0].get_node("SidePlate%d" % ui.FOE).custom_minimum_size.x == 280, "the plate keeps its width")
	completed = true
