extends "res://tests/suite.gd"
# UI pass 63 (2026-12-12): the PC star details show the price as currency chips (or a LIT seal) by the title, the
# words without a repeated "Power: <name> -", and the champion's six stars as a short ladder.

func _live(ui, name):
	var all = ui.screen_root.find_children(name, "", true, false).filter(func(n): return not n.is_queued_for_deletion())
	return all[-1] if not all.is_empty() else null

func test_star_details_chips_and_ladder():
	var ui = make_ui(63)
	var champ = "base:champ_veyra"
	ui.menus.show_constellation(champ)
	var price = _live(ui, "StarPrice")
	check(price != null and price.get_child_count() > 0, "the price shows as chips")
	var words = _live(ui, "StarWords")
	check(words != null and not words.text.begins_with("Power:") and not words.text.contains("Cost:"), "the words skip the repeated name and the cost (%s)" % (words.text.left(60) if words != null else "none"))
	var ladder = _live(ui, "StarLadder")
	check(ladder != null and ladder.get_child_count() == 6, "six stars on the ladder")
	ui.free()
	completed = true
