extends "res://tests/suite.gd"
# UI pass 29 (2026-12-12): the Quests page's "close to done" achievements fill whole rows, and a third row on a tall
# PC window (two rows left a quarter of a 1080p page bare).
const QuestsScreen = preload("res://src/ui/quests_screen.gd")

func test_close_to_done_fills_whole_rows():
	check(QuestsScreen.near_count(4, 800.0, false) == 8, "four columns on a short page: two full rows")
	check(QuestsScreen.near_count(4, 1080.0, false) == 12, "four columns on a 1080p page: three rows")
	check(QuestsScreen.near_count(3, 0.0, false) == 6, "three columns outside a window: two rows")
	check(QuestsScreen.near_count(1, 2400.0, true) == 6, "one column on an upright phone: six")
	check(QuestsScreen.near_count(2, 1080.0, true) == 6, "phones never take the third row")
	completed = true
