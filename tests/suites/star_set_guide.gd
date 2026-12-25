extends "res://tests/suite.gd"
# Helping to choose between a champion's star sets (src/content/star_set_guide.gd, src/ui/star_set_picker.gd): one plain
# line on how each set plays and the mark of the set that is best to start with.
const StarSets = preload("res://src/progression/star_sets.gd")
const Guide = preload("res://src/content/star_set_guide.gd")
const Picker = preload("res://src/ui/star_set_picker.gd")
const ChampionGuide = preload("res://src/content/champion_guide.gd")
const Ratings = preload("res://src/content/champion_ratings.gd")
const CHAMP = "base:champ_veyra"
const OWN = "base:const_veyra"

# The tests of the page measure nothing: they say themselves which set is best to start with, and put back what was there.
func _measured(champ, start):
	var row = Ratings.data()["champions"][champ]
	var before = row.get("start")
	if start == null:
		row.erase("start")
	else:
		row["start"] = start
	return before

func test_every_set_has_its_line_and_every_champion_a_start():
	var ui = make_ui(2501)
	var measured = Ratings.data()["champions"].values().any(func(r): return r.has("start"))
	for champ in ui.db.champions:
		var ids = ui.progression.constellations_for(champ).filter(func(i): return StarSets.number(ui.db, i) > 0)
		var said = ids.map(func(i): return Guide.line(ui.db, i))
		if said.has("") or said.size() != 3 or said[0] == said[1] or said[1] == said[2] or said[0] == said[2]:
			check(false, "%s says how its three sets play: %s" % [champ, said])
		if measured and ids.filter(func(i): return Guide.is_start(ui.db, champ, i)).size() != 1:
			check(false, "%s has one set to start with: %s" % [champ, Guide.start(champ)])
	check(Guide.line(ui.db, OWN + "_iron") == "" and Guide.start("custom:x").is_empty() and Guide.why("custom:x") == "", "what the files don't know says nothing")
	ui.free()
	completed = true

func _words(card) -> Array:
	return card.find_children("*", "Label", true, false).map(func(l): return l.text)

func test_the_page_shows_all_three_at_a_glance():
	var ui = make_ui(2502)
	var before = _measured(CHAMP, {"set": 2, "won": {"1": 46, "2": 58, "3": 41}})
	ui.menus.show_constellation(CHAMP)
	var panel = Picker.open(ui.menus, CHAMP, func(): pass)
	var marked = []
	for n in [1, 2, 3]:
		var id = OWN + ("" if n == 1 else "_set%d" % n)
		var card = panel.find_child("StarSetCard_%d" % n, true, false)
		var words = _words(card)
		check(words.has(Guide.line(ui.db, id)) and words.has(str(ui.db.constellations[id]["name"])), "card %d: its name and how it plays: %s" % [n, words])
		if words.has(Picker.START):
			marked.append(n)
	check(marked == [2], "one card is marked: %s" % [marked])
	check(_words(panel.find_child("StarSetCard_1", true, false)).has("✓ Set 1"), "and the one in play has its tick")
	panel.find_child("StarSetTab_2", true, false).pressed.emit()
	check(panel.find_child("StarSetWhy", true, false).text.contains("58%") and not Guide.why(CHAMP).contains("counts too"), "the marked set says what was measured")
	check(ChampionGuide.plan(ui.db, CHAMP, OWN)[0]["text"] == Guide.line(ui.db, OWN), "the Gameplan says how the set plays too")
	_measured(CHAMP, null)
	panel = Picker.open(ui.menus, CHAMP, func(): pass)
	check(not _words(panel).has(Picker.START), "a champion nobody measured has no mark")
	_measured(CHAMP, before)
	ui.free()
	completed = true

func test_a_new_champion_is_pointed_to_its_set():
	var ui = make_ui(2503)
	var other = CHAMP   # its best set isn't its own
	var own = "base:champ_orla"
	var before = [_measured(other, {"set": 3, "won": {"1": 46, "2": 62, "3": 58}}), _measured(own, {"set": 1, "won": {"1": 71, "2": 58, "3": 41}})]
	check(Guide.why(other).contains("counts too"), "a set that didn't win the most says what else counts")
	var box = VBoxContainer.new()
	var said = func(champ):   # what the champion page's button says, "" when it only names the set in play
		var b = Picker.button(ui.menus, box, champ, func(): pass)
		return b.text if Picker.suggest(ui.menus, b, champ, func(): pass) else ""
	check(said.call(own) == "", "nobody is sent away from the best set")
	var best = int(Guide.start(other)["set"])
	check(said.call(other) == "Start with set %d" % best, "a new champion's button says which set to start with")
	box.get_child(-1).pressed.emit()
	check(ui.screen_root.find_child("StarSetWhy", true, false) != null, "and opens that set, with the reason")
	var con = ui.progression.active_constellation(other)
	ui.progression.set_active_constellation(other, con + "_set%d" % best)
	check(said.call(other) == "", "not once it is chosen")
	ui.progression.set_active_constellation(other, con)
	var lit = ui.db.constellations[con]["nodes"].filter(func(n): return n.get("kind", "") == "star" and int(n.get("star", 0)) <= Picker.START_STARS).map(func(n): return n["id"])
	ui.profile["constellations"][con] = lit
	check(ui.progression.stars(other) >= Picker.START_STARS and said.call(other) == "", "and not once a few stars are lit (%d)" % ui.progression.stars(other))
	_measured(other, before[0])
	_measured(own, before[1])
	box.free()
	ui.free()
	completed = true
