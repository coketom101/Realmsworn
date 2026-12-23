extends "res://tests/suite.gd"

# The explanation cards of the newer features and the Guide (src/ui/feature_cards.gd, src/ui/feature_guide.gd).

const IntroFeatures = preload("res://src/progression/intro_features.gd")
const Monsters = preload("res://src/adventure/monsters.gd")
const FeatureCards = preload("res://src/ui/feature_cards.gd")

func _ui():
	var ui = make_ui(5)
	ui.saves.delete_run(ui.PROFILE)   # an adventure another suite left open
	ui.profile.erase("intro")
	ui.profile["unlock_ladder"] = "old"
	ui.profile["adventures"]["won"] = 9
	return ui

func _find(node, name):
	return node.find_child(name, true, false)

func test_every_feature_has_a_card():
	var ui = _ui()
	for f in IntroFeatures.all():
		check(ui.feature_cards().picture(f) != "", "%s has a picture" % f["id"])
		check(f["how"].size() == 2 and str(f["name"]) != "" and str(f["text"]) != "", "%s has its words" % f["id"])
		var shade = ui.feature_cards().open(f["id"])
		check(_find(shade, "FeatureText1") != null and _find(shade, "FeatureOff") != null, "%s: two sentences and a way to turn the cards off" % f["id"])
		_find(shade, "FeatureGotIt").pressed.emit()
		check(IntroFeatures.met(ui.profile).has(f["id"]), "%s is met once read" % f["id"])
	completed = true

func test_cards_wait_their_turn():
	var ui = _ui()
	check(ui.feature_cards_live == null, "off in tests and tools")
	ui.start_adventure("base:adv_undercity", "base:champ_veyra", 4)
	check(_find(ui, "FeatureCard") == null, "no card unless the real game runs")
	var cards = ui.feature_cards()
	ui.run.state["season"] = {"name": "x", "text": "y"}
	check(cards.pick("map") != "", "something on the first map is worth a card")
	var guard = 0
	while cards.pick("map") != "" and guard < 40:   # everything within sight, one by one
		var id = cards.pick("map")
		IntroFeatures.meet(ui.profile, id)
		check(cards.pick("map") != id, "%s is explained once" % id)
		guard += 1
	check(guard < 40 and IntroFeatures.met(ui.profile).has("seasons"), "the season is among them")
	IntroFeatures._own(ui.profile)["met"].erase("seasons")
	ui.run.state["card_at"] = ui.run.state.get("completed", []).size()
	check(cards.pick("map") == "", "what can wait leaves two stops after a card")
	ui.run.state["completed"] = ui.run.state.get("completed", []) + ["x", "y"]
	check(cards.pick("map") == "seasons", "then it comes")
	ui.run.state["guided"] = "g"
	check(cards.pick("map") == "", "never in the guided adventure")
	ui.saves.delete_run(ui.PROFILE)
	completed = true

func test_a_page_explains_only_what_is_open():
	var ui = _ui()
	check(ui.feature_cards().pick("forge") == "forge", "the forge page explains the forge")
	ui.profile["unlock_ladder"] = "on"
	ui.profile["adventures"]["won"] = 0
	check(ui.feature_cards().pick("forge") == "", "not before it opens")
	ui.feature_cards_live = true
	ui.profile["settings"]["feature_cards"] = false
	ui.profile["unlock_ladder"] = "old"
	ui.feature_look("forge")
	check(_find(ui, "FeatureCard") == null, "the setting turns the cards off")
	ui.profile["settings"]["feature_cards"] = true
	ui.feature_look("forge")
	var card = _find(ui, "FeatureCard")
	check(card != null, "and on")
	_find(card, "FeatureOff").pressed.emit()
	check(not ui.profile["settings"]["feature_cards"], "NO MORE TIPS turns them off")
	completed = true

func test_the_guide():
	var ui = _ui()
	ui.menus.show_field_guide()
	check(ui.screen == "field_guide" and _find(ui, "OpenEverything") == null, "an old save has nothing left to open")
	for id in IntroFeatures.ids():
		check(_find(ui, "Feature_" + id) != null and not _find(ui, "Feature_" + id).disabled, "the Guide lists " + id)
	ui.profile["unlock_ladder"] = "on"
	ui.profile["adventures"]["won"] = 2
	ui.menus.show_field_guide()
	var open = ui.menus.feature_guide.open_ids()
	check(open.has("trials") and not open.has("giants"), "2 wins: trials are open, giants are not")
	ui.profile["settings"]["portents"] = false
	check(not IntroFeatures.switched_on(ui.profile, "portents") and IntroFeatures.switched_on(ui.profile, "trials"), "the Guide knows what is turned off")
	completed = true

# Wild monsters (2026-12-23): held back like every other feature, and explained when one is near on the map.
func test_a_wild_monster_near_you_is_explained():
	var ui = _ui()
	ui.monsters_live = true
	ui.profile["unlock_ladder"] = "on"
	ui.profile["intro"] = {}
	ui.profile["adventures"]["won"] = 6
	check(not ui.monsters_on(), "no monsters before the seventh win")
	ui.profile["adventures"]["won"] = 7
	check(ui.monsters_on(), "the seventh win brings them")
	ui.profile["unlock_ladder"] = "old"   # every road is open
	ui.profile["adventures"]["won"] = 9
	ui.start_adventure("base:adv_undercity", "base:champ_veyra", 7)
	var cards = FeatureCards.new(ui)
	var stops = FeatureCards.ahead(ui.run)
	check(cards.distance("map", "monsters", stops) == FeatureCards.AWAY, "the road's first battle has none")
	var next = ui.run.node(stops.keys()[0])
	next["type"] = "encounter"
	next["enemy"] = next.get("enemy", {}).duplicate(true)
	next["enemy"]["monster"] = Monsters.all()[0]["id"]
	check(cards.distance("map", "monsters", stops) == 1, "one at the next stop is in sight")
	ui.saves.delete_run(ui.PROFILE)
	ui.free()
	completed = true

func test_the_modes_page_explains_heists():
	var ui = _ui()
	ui.feature_cards_live = true
	ui.profile["settings"]["feature_cards"] = true
	ui.menus.show_modes()
	var card = _find(ui, "FeatureCard")
	check(card != null, "the first look at the game modes tells about heists")
	_find(card, "FeatureGotIt").pressed.emit()
	check(IntroFeatures.met(ui.profile).has("heists"), "and they are met")
	check(ui.feature_cards().pick("heists") == "", "once")
	ui.free()
	completed = true
