extends "res://tests/suite.gd"
# 2.6.7 release check (monkey, 1280x800): a star you can't unlock yet showed a wrapped price, its reason and the
# Unlock button under a full-size picture, and the page ran 10 px below the window. On a short PC window that star's
# picture is smaller, and a long constellation variant name ends in "..." instead of widening the chip row.

const Screen = preload("res://src/ui/constellation_screen.gd")

func _live(ui, name):
	var all = ui.screen_root.find_children(name, "", true, false).filter(func(n): return not n.is_queued_for_deletion())
	return all[-1] if not all.is_empty() else null

func test_locked_star_picture_shrinks_on_short_window():
	var ui = make_ui(267)
	var champ = "base:champ_veyra"
	var const_id = ui.progression.active_constellation(champ)
	ui.menus.star_selected[champ] = "s4"   # s1-s3 unlit: "Unlock ... first."
	ui.menus.show_constellation(champ)
	check(ui.progression.why_cannot_unlock(const_id, "s4") != "", "s4 can't be unlocked yet")
	var pic = _live(ui, "StarPicture")
	check(pic != null and pic.custom_minimum_size.y == Screen.SHORT_PICTURE, "a locked star's picture is the short size (%s)" % (pic.custom_minimum_size if pic != null else "none"))
	var pick = _live(ui, "ConstellationVariant")
	check(pick != null and pick.clip_text and not pick.fit_to_longest_item, "a long variant name is clipped")
	ui.free()
	completed = true

func test_open_star_keeps_big_picture():
	var ui = make_ui(268)
	var champ = "base:champ_veyra"
	ui.progression.add_currency("fragments:" + champ, 500)
	ui.progression.add_currency("star_crystals", 10)
	ui.menus.star_selected[champ] = "s1"
	ui.menus.show_constellation(champ)
	var pic = _live(ui, "StarPicture")
	check(pic != null and pic.custom_minimum_size.y == Screen.BIG_PICTURE, "a star you can unlock keeps the big picture")
	ui.free()
	completed = true
