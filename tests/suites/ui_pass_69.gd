extends "res://tests/suite.gd"
# UI pass 69 (2026-12-12): an upright phone's section strips are even tab bars: words centred, tabs sharing each
# line's width, the open one underlined in gold (the column's left bar is gone).
const SideNav = preload("res://src/ui/side_nav.gd")

func test_strip_tab_look():
	var ui = make_ui(69)
	var flow = HFlowContainer.new()
	ui.add_child(flow)
	var on = SideNav.row(ui, flow, "Options", true, func(): pass, false)
	SideNav.strip_tab(on, true)
	var off = SideNav.row(ui, flow, "Relics", false, func(): pass, false)
	SideNav.strip_tab(off, false)
	check(on.size_flags_horizontal & Control.SIZE_EXPAND != 0, "tabs share their line")
	check(on.alignment == HORIZONTAL_ALIGNMENT_CENTER, "words centred")
	var st = on.get_theme_stylebox("normal")
	check(st.border_width_left == 0 and st.border_width_bottom == 2, "the open tab is underlined, not barred on its left")
	check(off.get_theme_stylebox("normal").border_width_bottom == 0, "a closed tab has no line")
	check(on.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING, "a tab never trims its words")
	ui.free()
	completed = true
