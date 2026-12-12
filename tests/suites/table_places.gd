extends "res://tests/suite.gd"
# UI pass 22 (2026-12-12): an empty back row shows faint card places (BattleTable._ghost_slots); a row with any card
# in it shows none.
const BattleTable = preload("res://src/ui/battle_table.gd")

func _band(cards):
	var band = PanelContainer.new()
	var row = HBoxContainer.new()
	band.add_child(row)
	for i in range(cards):
		row.add_child(Control.new())
	return band

func test_only_empty_rows_get_places():
	var t = BattleTable.new()
	var empty = _band(0)
	var full = _band(2)
	check(t._row_empty(empty), "a back row with no card is empty")
	check(not t._row_empty(full), "a row with units is not")
	check(not t._row_empty(null), "a missing band is never drawn as empty")
	for n in [t, empty, full]:
		n.free()
	completed = true
