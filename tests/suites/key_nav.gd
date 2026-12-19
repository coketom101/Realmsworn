extends "res://tests/suite.gd"
# Keyboard play on menu pages (src/ui/key_nav.gd). Real key walks over every screen: tools/key_nav_check.gd.
const KeyNav = preload("res://src/ui/key_nav.gd")

func test_key_nav_starts_on_the_main_button():
	var r = func(x, y, extra = {}):
		var d = {"rect": Rect2(x, y, 100, 30)}
		d.merge(extra)
		return d
	check(KeyNav.plan_start([]) == -1, "nothing to focus: no start")
	check(KeyNav.plan_start([r.call(300, 10), r.call(10, 400), r.call(10, 10)]) == 2, "top left first")
	check(KeyNav.plan_start([r.call(300, 12), r.call(10, 16)]) == 1, "a row reads left to right (a few pixels apart is one row)")
	check(KeyNav.plan_start([r.call(10, 10), r.call(500, 500, {"primary": true})]) == 1, "the page's main button wins")
	check(KeyNav.plan_start([r.call(10, 10, {"primary": 1}), r.call(500, 500, {"primary": 2}), r.call(600, 500, {"primary": 2})]) == 1,
		"a stronger pick wins (the map's next stop over its DECK & POWERS button), the first of equals")
	check(KeyNav.plan_start([r.call(10, 10, {"typing": true}), r.call(200, 300)]) == 1, "a search box is not where the keys start")
	check(KeyNav.plan_start([r.call(10, 10, {"typing": true})]) == 0, "unless it is all there is")
	completed = true

func test_key_nav_opens_picture_buttons_outside_battles():
	var nav = KeyNav.new(FakeUi.new())
	nav.ui.screen = "menu"
	var b = Button.new()
	b.focus_mode = Control.FOCUS_NONE
	nav._open_later(b)
	check(b.focus_mode == Control.FOCUS_ALL, "a card or tile button takes keyboard focus on a menu page")
	var pic = Button.new()
	pic.focus_mode = Control.FOCUS_NONE
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nav._open_later(pic)
	check(pic.focus_mode == Control.FOCUS_NONE, "a card shown as a picture (details box) stays out")
	var kept = Button.new()
	kept.focus_mode = Control.FOCUS_NONE
	kept.set_meta(KeyNav.SKIP_META, true)
	nav._open_later(kept)
	check(kept.focus_mode == Control.FOCUS_NONE, "meta no_key_focus keeps a button out")
	nav.ui.screen = "combat"
	var hand = Button.new()
	hand.focus_mode = Control.FOCUS_NONE
	nav._open_later(hand)
	check(hand.focus_mode == Control.FOCUS_NONE, "battles keep their own keys: hand cards stay unfocusable")
	for n in [b, pic, kept, hand, nav.ui, nav]:
		n.free()
	completed = true

func test_key_nav_finds_the_same_control_after_a_redraw():
	var fake = FakeUi.new()
	var nav = KeyNav.new(fake)
	var page = VBoxContainer.new()
	page.name = "Page"
	fake.add_child(page)
	for t in ["One", "Two"]:
		var b = Button.new()
		b.text = t
		page.add_child(b)
	var key = nav.key_of(page.get_child(1))
	check(key.ends_with("|Two") and key.begins_with("Page/Button#1"), "a control's key is its place and its words")
	var again = Button.new()
	again.text = "Two"
	var page2 = VBoxContainer.new()
	page2.name = "Page"
	page2.add_child(Button.new())
	page2.add_child(again)
	fake.remove_child(page)
	page.free()
	fake.add_child(page2)
	check(nav.key_of(again) == key, "the rebuilt page gives the same key")
	nav.free()
	fake.free()
	completed = true

class FakeUi extends Control:
	var screen = "menu"
	var screen_root = null
