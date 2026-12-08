extends "res://tests/suite.gd"
# Long lists and their pictures (2026-12-05, Thomas: "major lag looking at all champions"): lists build only the
# entries near the screen (LazyList), small cards get small pictures decoded on worker threads, and shrunk copies
# are saved so later visits skip the full decode.
const LazyList = preload("res://src/ui/lazy_list.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")

func _pic():
	for id in db.cards:
		var f = db.art_file(id)
		if f != "" and f.ends_with(".jpg"):
			return f
	return ""

# Which slots a list builds and frees, given the visible area (the live list only runs inside the game's frames;
# tools/list_perf.gd times it there).
func test_lazy_list_builds_what_is_near_the_screen():
	var view = Rect2(0, 0, 300, 300)
	var rects = []
	for i in range(100):
		rects.append([Rect2(0, i * 50 - 2500, 100, 50), i < 30])   # scrolled to row 50; rows 0-29 were built
	var p = LazyList.plan(view, rects)
	check(p[2] == [50, 51, 52, 53, 54, 55], "rows on screen: %s" % str(p[2]))
	check(p[0].slice(0, 6) == p[2], "on-screen rows build first")
	check(p[0].has(44) and p[0].has(61) and not p[0].has(43) and not p[0].has(62), "then a screen above and below")
	check(p[1] == range(0, 26), "rows over four screens away give their contents back: %s" % str(p[1]))
	var top = []
	for i in range(100):
		top.append([Rect2(0, i * 50, 100, 50), false])
	check(LazyList.plan(view, top)[0].size() == 12, "at the top: one screen shown, one ahead")
	completed = true

func test_lists_outside_the_tree_build_everything_without_slots():
	var box = VBoxContainer.new()
	for i in range(40):
		LazyList.slot(box, Vector2(10, 10), func(into):
			var l = Label.new()
			l.text = str(i)
			into.add_child(l))
	check(box.get_child_count() == 40 and box.get_child(39) is Label, "every entry is in the list itself: %d" % box.get_child_count())
	box.free()
	completed = true

func test_slots_grow_to_fit_and_keep_their_height():
	var s = LazyList.Slot.new()
	s.custom_minimum_size = Vector2(100, 20)
	s.build = func(slot):
		var c = Control.new()
		c.custom_minimum_size = Vector2(100, 80)
		slot.add_child(c)
	check(not s.built and s._get_minimum_size().y == 0, "an empty slot is its own size")
	s.make()
	check(s.built and s._get_minimum_size().y == 80, "a built slot is as tall as its contents: %s" % s._get_minimum_size())
	s.size = Vector2(100, 80)
	s.unmake()
	check(not s.built and s.custom_minimum_size.y == 80, "a freed slot keeps that height")
	s.make()
	check(s.get_child_count() >= 1, "and builds again")
	s.free()
	completed = true

func test_champion_roster_lists_every_champion():
	var ui = runner.make_ui(3)
	ui.menus.show_champions()
	var entries = ui.menus.roster_grid.get_children()
	check(entries.size() == ui.db.champions.size(), "one roster entry per champion: %d" % entries.size())
	check(entries[0] is VBoxContainer and str(entries[0].get_child(0).name).begins_with("Roster_"), "an entry holds the champion's portrait")
	ui.show_cards()
	check(ui.cards_ui.shown_ids.size() == min(ui.cards_ui.MAX_SHOWN, ui.cards_ui.lib.filtered(ui.cards_ui.filters).size()), "off screen the library builds at most %d cards" % ui.cards_ui.MAX_SHOWN)
	ui.free()
	completed = true

func test_small_cards_get_thumbnails():
	var f = _pic()
	CardWidget.clear_art_cache()
	var thumb = CardWidget.card_texture(f, 100)
	check(thumb != null and thumb.get_width() == CardWidget.THUMB_ART_WIDTH, "a roster-sized card gets a %d px picture" % CardWidget.THUMB_ART_WIDTH)
	check(CardWidget.art_tier(100) == "thumb" and CardWidget.art_tier(300) == "small" and CardWidget.art_tier(500) == "large" and CardWidget.art_tier(600) == "full", "tiers by card width")
	CardWidget.clear_art_cache()
	completed = true

# Pictures are picked by the size a card is drawn on the screen (2026-12-08, Thomas: PC pictures looked poor), so a
# 1440p or 4K screen gets bigger copies than an 800 px tall window, never a small one stretched up.
func test_tiers_follow_the_screen_size():
	var was = CardWidget.art_scale
	CardWidget.art_scale = 1.35   # 1080p
	check(CardWidget.art_tier(112) == "thumb" and CardWidget.art_tier(170) == "small" and CardWidget.art_tier(300) == "large" and CardWidget.art_tier(400) == "full", "1080p tiers")
	CardWidget.art_scale = 2.7    # 4K
	check(CardWidget.art_tier(112) == "small" and CardWidget.art_tier(140) == "large" and CardWidget.art_tier(200) == "full", "4K tiers")
	CardWidget.art_scale = 0.5    # a window smaller than the layout never asks for less than at 1x
	check(CardWidget.art_tier(224) == "thumb" and CardWidget.art_tier(300) == "small", "small windows")
	CardWidget.art_scale = was
	completed = true

# Shrunk copies are smooth: Godot's cubic resize reads only 4x4 source pixels, so a 704 px picture shrunk to 224
# came out grainy. A fine checkerboard has to shrink to an even grey, not to a pattern.
func test_shrunk_copies_are_smooth():
	var img = Image.create(704, 905, false, Image.FORMAT_RGB8)
	for y in range(905):
		for x in range(704):
			img.set_pixel(x, y, Color.WHITE if (x + y) % 2 == 0 else Color.BLACK)
	var small = CardWidget._shrink(img, "thumb")
	check(small.get_width() == CardWidget.THUMB_ART_WIDTH, "thumb width")
	var lo = 1.0
	var hi = 0.0
	for y in range(20, 260, 7):
		for x in range(20, 200, 7):
			var v = small.get_pixel(x, y).get_luminance()
			lo = min(lo, v)
			hi = max(hi, v)
	check(hi - lo < 0.12, "a fine pattern shrinks to an even grey (spread %.2f)" % (hi - lo))
	completed = true

func test_shrunk_pictures_are_saved_and_reused():
	var f = _pic()
	CardWidget.clear_art_cache()
	var path = CardWidget._thumb_path(f, "small")
	DirAccess.remove_absolute(path)
	CardWidget.card_texture(f, 300)
	check(FileAccess.file_exists(path), "the small copy is saved under %s" % CardWidget.THUMB_DIR)
	var img = CardWidget._thumb_read(f, "small")
	check(img is Image and img.get_width() == CardWidget.SMALL_ART_WIDTH, "and reads back at its size")
	check(CardWidget._thumb_read(f, "full") == null, "full-size pictures are never saved")
	CardWidget.clear_art_cache()
	completed = true

func test_pictures_decode_on_worker_threads():
	var f = _pic()
	CardWidget.clear_art_cache()
	if OS.get_processor_count() < 2:
		check(true, "one core: no worker threads")
		completed = true
		return
	CardWidget.pending_art = false
	check(CardWidget.card_texture(f, 100, true) == null and CardWidget.pending_art, "on screen the picture is asked for, not decoded here")
	check(CardWidget._jobs.size() == 1, "one decode job")
	CardWidget.card_texture(f, 100, true)
	check(CardWidget._jobs.size() == 1, "asking again does not start a second job")
	CardWidget.finish_art()
	check(CardWidget._jobs.is_empty() and CardWidget._art.has("thumb|" + f), "the finished picture lands in the cache")
	var loads = CardWidget.art_loads
	check(CardWidget.card_texture(f, 100, true) != null and CardWidget.art_loads == loads, "then it is drawn without another decode")
	CardWidget.clear_art_cache()
	completed = true

func test_a_card_keeps_the_picture_it_shows():
	var f = _pic()
	CardWidget.clear_art_cache()
	var tex = CardWidget.card_texture(f, 100)
	var w = CardWidget.new()
	w.size = Vector2(100, 136)
	w.info = {"art_file": f}
	check(w._picture(true) == tex, "the card draws the cached picture")
	CardWidget.clear_art_cache()
	# On screen a missing picture is asked for, not decoded at once; meanwhile the card keeps the one it shows.
	check(w._picture(true) == tex and not CardWidget.pending_art, "and keeps it after the cache lets it go")
	CardWidget.finish_art()
	w.free()
	CardWidget.clear_art_cache()
	completed = true
