extends "res://tests/suite.gd"
# Realmsworn 2.0 batch 6: drop-downs, number fields and scroll bars in astralab's look (src/ui/ui_theme.gd).
const UITheme = preload("res://src/ui/ui_theme.gd")

func test_drop_downs_number_fields_and_slim_scroll_bars():
	var was = UITheme.touch
	UITheme.touch = false
	var t = UITheme.build()
	var arrow = t.get_icon("arrow", "OptionButton")
	check(arrow != null and arrow.get_size() == Vector2(12, 8), "drop-downs carry a drawn chevron")
	var c = arrow.get_image().get_pixel(6, 5)
	check(c.a > 0.5 and c.r > c.b, "the chevron is gold")
	check(t.get_icon("up", "SpinBox") != null and t.get_icon("down_disabled", "SpinBox") != null, "number fields carry chevrons too")
	var sb = t.get_stylebox("normal", "OptionButton")
	check(sb.content_margin_left >= 12 and sb.border_width_left == 1 and sb.border_color.a > 0.1, "a drop-down has room on the left and a thin pale rim")
	var grab = t.get_stylebox("grabber", "VScrollBar")
	check(grab.content_margin_left + grab.content_margin_right == UITheme.RAIL * 2, "PC scroll bars are slim")
	var h = t.get_stylebox("grabber", "HScrollBar")
	check(h.content_margin_top + h.content_margin_bottom == UITheme.RAIL * 2 and h.content_margin_left == 0, "a horizontal bar is slim the other way")
	UITheme.touch = true
	var tt = UITheme.build()
	var tg = tt.get_stylebox("grabber", "VScrollBar")
	check(tg.content_margin_left + tg.content_margin_right == UITheme.RAIL_TOUCH * 2, "touch screens get a wider bar")
	UITheme.touch = was
	completed = true
