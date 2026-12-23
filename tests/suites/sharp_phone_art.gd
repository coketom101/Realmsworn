extends "res://tests/suite.gd"
# Sharp pictures on phones (3.0.1, Thomas: "why is the art quality bad"): the picture copy follows the size a card is
# drawn on the glass, and files that are small already get no second copy in user://art_thumbs.
const CardWidget = preload("res://src/ui/card_widget.gd")
const WindowFit = preload("res://src/ui/window_fit.gd")
const DIR = "user://test_sharp_art"

func test_phones_pick_pictures_for_the_glass():
	var s = WindowFit.phone_art_scale(Vector2i(2400, 1080), Vector2i(1333, 600))
	check(abs(s * WindowFit.PHONE_ART_STRETCH - 1.8) < 0.01, "a 1080p phone draws 1.8 pixels per canvas pixel: %s" % s)
	check(abs(WindowFit.phone_art_scale(Vector2i(1080, 2400), Vector2i(600, 1333)) - s) < 0.01, "upright too")
	check(WindowFit.phone_art_scale(Vector2i(4000, 1800), Vector2i(1333, 600)) == WindowFit.PHONE_ART_SCALE_MAX, "capped")
	check(WindowFit.phone_art_scale(Vector2i(1000, 450), Vector2i(1333, 600)) == 1.0, "never under 1")
	var was = CardWidget.art_scale
	CardWidget.art_scale = s
	check(CardWidget.art_tier(120) == "thumb" and CardWidget.art_tier(170) == "small" and CardWidget.art_tier(208) == "small", "lists, hands and reward cards")
	check(CardWidget.art_tier(734) == "full", "the champion page takes the whole picture")
	CardWidget.art_scale = was
	completed = true

func test_small_files_get_no_second_copy():
	DirAccess.make_dir_recursive_absolute(DIR)
	var keep = CardWidget.thumb_cache
	CardWidget.thumb_cache = true
	for w in [352, 704]:
		var path = DIR.path_join("sharp_%d.webp" % w)
		var img = Image.create(w, w + 100, false, Image.FORMAT_RGB8)
		img.fill(Color(0.4, 0.2, 0.1))
		img.save_webp(path, true, 0.6)
		CardWidget.clear_art_cache()
		var tex = CardWidget.card_texture(path, CardWidget.SMALL_ART_WIDTH / max(CardWidget.art_scale, 1.0))
		check(tex != null and tex.get_width() == 352, "a %d px file shows at 352" % w)
		var saved = CardWidget._thumb_path(path, "small")
		check(FileAccess.file_exists(saved) == (w > 352), "a saved copy only of the bigger file (%d)" % w)
		DirAccess.remove_absolute(saved)
		DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(DIR)
	CardWidget.thumb_cache = keep
	CardWidget.clear_art_cache()
	completed = true
