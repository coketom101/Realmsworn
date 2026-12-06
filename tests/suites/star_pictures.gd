extends "res://tests/suite.gd"
# Star pictures (Thomas, 2026-12-06: "no icons are showed for star powers"): the star map and the Stars tab of the
# adventure setup show each star power's picture where it has one, and keep the drawn star where it has none.
const NodeButton = preload("res://src/ui/node_button.gd")

func _all(n, out):
	out.append(n)
	for c in n.get_children():
		_all(c, out)
	return out

func _star_node(db, champ, star):
	for c in db.constellations.values():
		if c["champion"] == champ and c.get("default", true):
			for n in c["nodes"]:
				if n.get("kind") == "star" and int(n.get("star", 0)) == star:
					return n
	return {}

func test_star_picture_found_for_stars_that_have_art():
	var ui = make_ui(61)
	var with_art = _star_node(ui.db, "beyond:champ_quorra", 1)
	check(not with_art.is_empty() and ui.menus.star_picture(with_art) != null, "a Worlds Beyond star has its picture")
	check(ui.menus.star_picture({"effect": {"max_nexus": 2}}) == null, "a bonus star with no power has no picture")
	check(ui.menus.star_picture({"effect": {"powers": ["base:no_such_power"]}}) == null, "an unknown power has no picture")
	completed = true

func test_star_map_draws_pictures():
	var ui = make_ui(62)
	ui.menus.show_constellation("beyond:champ_quorra")
	check(ui.screen == "constellation", "the star map opens")
	var stars = 0
	var pictured = 0
	for n in _all(ui.screen_root, []):
		if n is NodeButton and n.glyph == "star":
			stars += 1
			if n.picture != null:
				pictured += 1
	check(stars == 6 and pictured == 6, "all six main stars show their picture (%d of %d)" % [pictured, stars])
	completed = true

func test_setup_stars_tab_shows_pictures():
	var ui = make_ui(63)
	ui.saves.save("star_pics", ui.saves.new_profile("star_pics"))
	ui.use_profile("star_pics")
	ui.menus.open_setup("base:adv_ashen_road", "", "beyond:champ_quorra", "")
	ui.menus.setup.set_tab("stars")
	var pics = 0
	for n in _all(ui.screen_root, []):
		if n.name == "StarPicture" and n is TextureRect and n.texture != null:
			pics += 1
	check(pics >= 6, "the Stars tab shows a picture for each main star (%d)" % pics)
	completed = true
