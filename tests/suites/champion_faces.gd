extends "res://tests/suite.gd"
# Champions that react (Thomas, 2026-12-25): the heroes of a battle cheer, wince and worry, with a painted face for each
# (src/ui/drama/faces.gd, portraits.gd, hero_panel.gd). tests/test_champion_faces.py checks that every face is painted.
const Drama = preload("res://src/ui/drama/drama.gd")
const Faces = preload("res://src/ui/drama/faces.gd")
const Portraits = preload("res://src/ui/drama/portraits.gd")
const HeroPanel = preload("res://src/ui/hero_panel.gd")

func _says(list):
	return list.map(func(s): return "%s%d" % [s["how"], s["side"]])

func test_heroes_cheer_and_dread():
	Drama.level = "full"
	for anim in ["level_up", "ultimate", "phase"]:
		check(_says(Portraits.steps([{"anim": anim, "side": 1, "at": 0.2}])) == ["cheer1", "dread0"], "%s: one is glad, the other is not" % anim)
	check(_says(Portraits.steps([{"anim": "summon", "side": 1, "weight": 3, "at": 0.0}])) == ["dread0"], "a giant of a unit frightens the other hero")
	check(Portraits.steps([{"anim": "summon", "side": 1, "weight": 1, "at": 0.0}]).is_empty(), "a small one nobody minds")
	check(_says(Portraits.steps([{"anim": "level_up", "side": 0, "at": 0.0}, {"anim": "level_up", "side": 0, "at": 0.3}])) == ["cheer0", "dread1"], "one thing at a time")
	for how in Portraits.TIME:
		check(Faces.SHOWS.has(how) and Faces.MOODS.has(Faces.SHOWS[how][0]), "%s has a face" % how)
	completed = true

func test_the_face_between_two_reactions():
	Drama.level = "full"
	check(Faces.calm(0.0, 0.0) == "" and Faces.calm(0.4, 0.5) == "", "an even fight: the champion's own painting")
	check(Faces.calm(0.8, 0.0) == "worried", "nearly beaten")
	check(Faces.calm(0.2, 0.8) == "happy", "nearly won")
	check(Faces.calm(0.8, 0.9) == "worried" and Faces.calm(0.6, 0.8) == "", "not sure of itself when it is hurt too")
	Drama.level = "off"
	check(Faces.calm(0.9, 0.0) == "" and Faces.files("base:kael").is_empty(), "nothing with the setting off")
	Drama.level = "full"
	completed = true

func test_faces_belong_to_the_look_on_the_table():
	Drama.level = "full"
	var first = Faces.files("base:kael")
	var grown = Faces.files("base:kael_3")
	check(first.size() == 3 and grown.size() == 3, "three faces for each look")
	check(first["happy"] != grown["happy"], "a levelled champion has faces of its own")
	check(Faces.files("base:recruit").is_empty() and Faces.files("").is_empty(), "a unit that is no champion has none")
	completed = true

func test_a_panel_without_faces_keeps_its_painting():
	Drama.level = "full"
	var h = HeroPanel.new().setup("", Color.WHITE, false, false)
	h.wear_faces({}, "worried")
	check(h.mood == "" and h.calm == "worried" and h.is_processing(), "it only breathes")
	h.wear_faces({"worried": "x"}, "")
	check(h.mood == "" and not h.is_processing(), "at rest it is still")
	h.calm_down("worried")
	check(h.is_processing(), "in danger it moves")
	h.free()
	completed = true

func test_the_battle_shows_them():
	Drama.level = "full"
	var ui = make_ui(5)
	ui.screenshot_setup("combat")
	var g = ui.game
	g.phase = "main"
	for p in g.players:
		p["max_nexus"] = 20
		p["nexus"] = 20
	ui._refresh()
	check(ui.hero_widgets[0].calm == "" and ui.hero_widgets[1].calm == "", "calm at the start")
	g.players[0]["nexus"] = 3
	ui._refresh()
	check(ui.hero_widgets[0].calm == "worried" and ui.hero_widgets[1].calm == "happy", "yours worries, the enemy smiles")
	check(ui.hero_widgets[0].faces.size() == 3 and ui.hero_widgets[0].mood == "worried", "with its painted face")
	ui.free()
	completed = true
