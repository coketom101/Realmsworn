extends "res://tests/suite.gd"
# Champion ratings (Thomas, 2026-12-24: "a rating of power levels of each champion, their overall powers and a rating of
# their difficulty of play"): src/content/champion_ratings.gd reads them, src/ui/rating_parts.gd shows them.
# tests/test_champion_ratings.py checks the sums behind them.
const Ratings = preload("res://src/content/champion_ratings.gd")
const RatingParts = preload("res://src/ui/rating_parts.gd")
const Picker = preload("res://src/ui/star_set_picker.gd")
const Portrait = preload("res://src/ui/champion_portrait.gd")
const VEYRA = "base:champ_veyra"

func _named(from, called):
	return from.find_child(called, true, false)

func _fresh(called):
	var ui = make_ui(12)
	ui.saves.save(called, ui.saves.new_profile(called))
	ui.use_profile(called)
	ui.saves.delete_run(ui.PROFILE)
	return ui

func test_every_champion_the_game_ships_is_rated():
	var ui = make_ui(12)
	var letters = {}
	for id in ui.db.champions:
		var r = Ratings.of(ui.db, id, ui.progression.active_constellation(id))
		if r.is_empty():
			check(false, id + " has a rating")
			continue
		letters[r["tier"]] = letters.get(r["tier"], 0) + 1
		if r["power"] < 0.0 or r["power"] > 10.0 or r["stars"] < 0.0 or r["stars"] > 10.0 or r["play"] < 1 or r["play"] > 10:
			check(false, "%s is rated from 0 to 10: %s" % [id, r])
		if r["tier"] != ("S" if r["power"] >= 8.5 else "A"):
			check(false, "%s wears the letter of its number: %s" % [id, r])
	check(letters.keys().all(func(l): return l in ["S", "A"]) and letters.size() == 2, "the best stand out from the rest: %s" % [letters])
	completed = true

func test_every_star_set_is_rated():
	var ui = make_ui(12)
	for id in ui.db.champions:
		for con in ui.progression.constellations_for(id):
			if Ratings.set_key(ui.db, con) == "":
				continue
			var r = Ratings.of(ui.db, id, con)
			if r.is_empty():
				check(false, "%s has a rating" % con)
			elif r["power"] <= 8.0:   # Thomas, 27 December: "Thay should at least be over 8 every one of them"
				check(false, "%s rates above 8: %s" % [con, r["power"]])
	var con = ui.progression.active_constellation(VEYRA)
	var panel = Picker.open(ui.menus, VEYRA, func(): pass)
	for n in ["1", "2", "3"]:
		var r = Ratings.of(ui.db, VEYRA, con + ("" if n == "1" else "_set" + n))
		var words = panel.find_child("StarSetCard_" + n, true, false).find_children("*", "Label", true, false).map(func(l): return l.text)
		check(words.has("%.1f" % r["power"]), "the set page compares all three: set %s %s" % [n, words])
	ui.free()
	completed = true

func test_letters_and_star_sets():
	check(Ratings.tier(10) == "S" and Ratings.tier(0) == "D", "the ends of the scale")
	var fake = {"constellations": {"own": {"default": true}, "spare": {"set": 2}, "mine": {}}, "champions": db.champions}
	check([Ratings.set_key(fake, "own"), Ratings.set_key(fake, "spare"), Ratings.set_key(fake, "mine")] == ["1", "2", ""], "which star set a constellation is")
	check(Ratings.of(fake, VEYRA, "mine").is_empty(), "a constellation of your own was never measured")
	check(Ratings.of(fake, "custom:x", "own").is_empty(), "neither was a champion of your own")
	completed = true

func test_the_list_can_be_sorted_by_rating():
	var ui = _fresh("ratings_sort")
	var ids = ui.db.champions.keys()
	check(ui.menus.shown_champions(ids) == ids, "without an order they stay as they were")
	for by in ["power", "stars", "easy", "hard"]:
		ui.menus.champion_sort = by
		var out = ui.menus.shown_champions(ids)
		var key = by if by in ["power", "stars"] else "play"
		var marks = out.map(func(id): return Ratings.of(ui.db, id, ui.progression.active_constellation(id))[key])
		var want = marks.duplicate()
		want.sort()
		if by != "easy":
			want.reverse()
		check(out.size() == ids.size() and marks == want, "sorted by " + by)
	var spare = {"champions": {"custom:x": {"name": "A"}, VEYRA: ui.db.champions[VEYRA]}, "constellations": ui.db.constellations}
	var const_of = func(_id): return ui.progression.active_constellation(VEYRA)
	check(Ratings.sorted(spare, ["custom:x", VEYRA], "power", const_of) == [VEYRA, "custom:x"], "champions without a rating go last")
	ui.menus.champion_sort = ""
	ui.menus.show_roster()
	var pick = _named(ui.screen_root, "ChampionSort")
	check(pick != null and pick.item_count == Ratings.SORTS.size(), "the champion list offers the orders")
	pick.select(1)
	pick.item_selected.emit(1)
	check(ui.menus.champion_sort == "power", "picking one sorts the list")
	completed = true

func test_the_champion_page_shows_all_three():
	var ui = _fresh("ratings_page")
	ui.menus.pick_champion(VEYRA)
	var r = Ratings.of(ui.db, VEYRA, ui.progression.active_constellation(VEYRA))
	var strip = _named(ui.screen_root, "ChampionRatings")
	check(strip != null, "the ratings are on the champion's page")
	for want in [["Rating_power", "%.1f" % r["power"]], ["Rating_stars", "%.1f" % r["stars"]], ["Rating_play", "%d / 10" % r["play"]]]:
		var words = _named(strip, want[0]).find_children("*", "Label", true, false).map(func(l): return l.text)
		check(words.has(want[1]), "%s says %s: %s" % [want[0], want[1], words])
	_named(strip, "ChampionRatingsOpen").pressed.emit()
	check(ui.menus.champion_tab == "gameplan", "a press opens what they were measured from")
	var panel = _named(ui.screen_root, "RatingsPanel")
	check(panel != null and panel.get_child_count() == 3, "one box for each rating")
	var text = " ".join(PackedStringArray(panel.find_children("*", "Label", true, false).map(func(l): return l.text)))
	for kind in ["power", "stars", "play"]:
		check(text.contains(Ratings.why(kind, r)), "it says where the %s rating comes from" % kind)
	check(not text.contains("%d") and not text.contains("%%"), "no loose signs in the words: " + text)
	completed = true

func test_a_champion_without_a_rating_shows_none():
	var ui = _fresh("ratings_none")
	var own = ui.db.champions[VEYRA].duplicate(true)
	own["id"] = "custom:champ_unrated"
	ui.db.champions["custom:champ_unrated"] = own
	var box = VBoxContainer.new()
	check(RatingParts.strip(ui.menus, box, "custom:champ_unrated", func(): pass) == null and box.get_child_count() == 0, "no row of ratings")
	check(RatingParts.panel(ui.menus, box, "custom:champ_unrated") == null and box.get_child_count() == 0, "and no boxes")
	box.free()
	ui.db.champions.erase("custom:champ_unrated")
	completed = true

func test_portraits_carry_the_letter():
	var ui = _fresh("ratings_portrait")
	var w = Portrait.new()
	ui.menus.prestige_portrait(w, VEYRA)
	check(w.rating == Ratings.of(ui.db, VEYRA, ui.progression.active_constellation(VEYRA))["tier"], "the letter of its power: " + w.rating)
	w.free()
	check(ui.menus.champion_summary(VEYRA).contains("Difficulty"), "the words on a portrait say it too")
	completed = true
