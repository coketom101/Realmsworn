extends "res://tests/suite.gd"
# UI pass 54 (2026-12-12): on phones the centred column (History, Runs, a tournament's bracket) takes the whole page;
# a 68% column wrapped History rows to four lines on a sideways phone.

func test_phone_column_takes_the_page():
	var ui = make_ui(54)
	var UITheme = load("res://src/ui/ui_theme.gd")
	var was = UITheme.phone_pages
	var page = VBoxContainer.new()
	UITheme.phone_pages = false
	var pc = ui.menus.centred_column(page)
	UITheme.phone_pages = true
	var phone = ui.menus.centred_column(page)
	UITheme.phone_pages = was
	var room = ui.menus.page_w()
	check(pc.custom_minimum_size.x < room, "PC keeps a centred column (%s of %s)" % [pc.custom_minimum_size.x, room])
	check(phone.custom_minimum_size.x == room and phone.size_flags_horizontal == Control.SIZE_EXPAND_FILL, "a phone column takes the page")
	page.free()
	completed = true
