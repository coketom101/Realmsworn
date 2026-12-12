extends "res://tests/suite.gd"
# UI pass 28 (2026-12-12): rewards said "1 Nova crystals" and "1 star crystals" (UITheme.counted).
const UITheme = preload("res://src/ui/ui_theme.gd")

func test_one_of_a_counted_word_is_singular():
	check(UITheme.counted(1, "Nova crystals") == "1 Nova crystal", "one Nova crystal")
	check(UITheme.counted(2, "Nova crystals") == "2 Nova crystals", "two keep the plural")
	check(UITheme.counted(1, "wild fragments") == "1 wild fragment", "one wild fragment")
	check(UITheme.counted(1, "stardust") == "1 stardust" and UITheme.counted(1, "Legend XP") == "1 Legend XP", "words that don't count stay")
	check(UITheme.counted(0, "gemstones") == "0 gemstones", "none is plural")
	completed = true
