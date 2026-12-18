extends "res://tests/suite.gd"
# A. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.ndroid and touch
const UITheme = preload("res://src/ui/ui_theme.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const TouchInput = preload("res://src/ui/touch_input.gd")

# Pictures load through FileAccess: Image.load_from_file(globalize_path(res://...)) has no file to read in an APK or .pck.
func test_art_loads_through_file_access():
	var res_pic = ""
	for f in DirAccess.get_files_at("res://art/cards"):
		if f.get_extension() == "jpg":
			res_pic = "res://art/cards/" + f
			break
	check(res_pic != "", "the project has card pictures")
	var img = ArtFolder.load_image(res_pic)
	check(img != null and img.get_width() > 0, "a res:// picture loads")
	check(CardWidget.texture(res_pic) != null, "and draws as a texture")
	var png = Image.create(6, 4, false, Image.FORMAT_RGB8)
	png.save_png("user://test_art_pic.png")
	png.save_webp("user://test_art_pic.webp")
	check(ArtFolder.load_image("user://test_art_pic.png").get_size() == Vector2i(6, 4), "png")
	check(ArtFolder.load_image("user://test_art_pic.webp").get_size() == Vector2i(6, 4), "webp")
	check(ArtFolder.load_image("user://test_art_missing.jpg") == null, "a missing picture gives null")
	DirAccess.remove_absolute("user://test_art_pic.png")
	DirAccess.remove_absolute("user://test_art_pic.webp")
	completed = true

func test_touch_layout_size():
	check(TouchInput.layout_size(Vector2i(2400, 1080)) == Vector2i(1778, 800), "20:9 phone: 800 high, wider, no black bars")
	check(TouchInput.layout_size(Vector2i(1920, 1080)) == Vector2i(1422, 800), "16:9 phone")
	check(TouchInput.layout_size(Vector2i(2560, 1600)) == Vector2i(1280, 800), "16:10 tablet: the desktop layout")
	check(TouchInput.layout_size(Vector2i(2048, 1536)) == Vector2i(1280, 960), "4:3 tablet: never narrower than 1280")
	check(TouchInput.layout_size(Vector2i(0, 0)).x >= 1280, "a zero screen size does not crash")
	completed = true

func test_touch_long_press_scroll_and_back():
	# (the tree isn't running while tests run, so this drives TouchInput directly; tools/touch_check.gd sends real
	# touch events through a running game)
	var t = TouchInput.new()
	t.enabled = true
	# drag to scroll: buttons and panels in a scroll list let pointer events through
	var scroll = ScrollContainer.new()
	var box = VBoxContainer.new()
	scroll.add_child(box)
	var b = Button.new()
	b.text = "Buy"
	b.tooltip_text = "Costs 3 gold"
	var hovered = [0]
	b.mouse_entered.connect(func(): hovered[0] += 1)
	box.add_child(b)
	var panel = PanelContainer.new()
	box.add_child(panel)
	var edit = LineEdit.new()
	box.add_child(edit)
	var outside = Button.new()
	t._adapt_all(scroll)
	t.adapt(outside)
	check(b.mouse_filter == Control.MOUSE_FILTER_PASS and panel.mouse_filter == Control.MOUSE_FILTER_PASS, "buttons and panels in a scroll list pass drags on")
	check(edit.mouse_filter == Control.MOUSE_FILTER_STOP and outside.mouse_filter == Control.MOUSE_FILTER_STOP, "text fields and buttons outside lists are unchanged")
	check(b.custom_minimum_size.y == TouchInput.MIN_BUTTON_H and outside.custom_minimum_size.y == TouchInput.MIN_BUTTON_H, "buttons get a finger-sized height")
	var tall = Button.new()
	tall.custom_minimum_size = Vector2(10, 90)
	t.adapt(tall)
	check(tall.custom_minimum_size == Vector2(10, 90), "taller buttons keep their size")
	tall.free()
	# long-press: hover handlers run again and the tooltip shows
	var inner = Label.new()
	b.add_child(inner)
	check(TouchInput.hover_target(inner) == b and TouchInput.hover_target(box) == null, "a long-press goes to the nearest control that reacts to hovering")
	check(t.long_press(inner, Vector2(60, 60)) == b and hovered[0] == 1, "long-press runs the hover handlers")
	check(t.tip != null and t.tip.get_child(0).text == "Costs 3 gold", "long-press shows the tooltip")
	check(t.long_press(box, Vector2(60, 60)) == null and t.tip == null, "nothing to show: no tooltip")
	# the back gesture: a tooltip first, then the screen's Back button
	var page = VBoxContainer.new()
	var plain = Button.new()
	plain.text = "Back to menu"
	page.add_child(plain)
	check(TouchInput.back_button(page) == plain, "a button labelled Back counts")
	var back = UITheme.back(Button.new())
	page.add_child(back)
	check(TouchInput.back_button(page) == back, "the styled Back button wins")
	back.visible = false
	check(TouchInput.back_button(page) == plain, "hidden buttons are skipped")
	check(TouchInput.is_back_text("<  BACK") and TouchInput.is_back_text("Back to the map") and not TouchInput.is_back_text("Backstab"), "back labels")
	t.show_tip("hello", Vector2(10, 10))
	check(t.go_back() == "tip" and t.tip == null, "back closes a tooltip first")
	t.hide_tip()
	for n in [scroll, outside, page, t]:
		n.free()
	TouchInput.force = true
	check(TouchInput.is_touch(), "detection can be forced on")
	TouchInput.force = null
	check(TouchInput.is_touch() == (OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()), "detection")
	completed = true

func test_touch_theme_sizes():
	UITheme.touch = true
	check(UITheme.chip(Button.new(), false).custom_minimum_size.y >= 40, "taller chips")
	check(UITheme.back(Button.new()).custom_minimum_size.y >= 48, "bigger Back button")
	UITheme.touch = false
	check(UITheme.chip(Button.new(), false).custom_minimum_size.y == 26, "mouse chips unchanged")
	var ui = runner.make_adventure_ui()
	check(ui.touch_input != null and not ui.touch_input.enabled, "the game adds touch support, off without a touch screen")
	completed = true
