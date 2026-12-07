extends "res://tests/suite.gd"
# Region music batch 1 (2026-12-05): every base region and every Worlds Beyond set has its own map music, most have
# battle music too (track field region_slots), and battles outside adventures use the enemy champion's region.
const MusicLibrary = preload("res://src/content/music_library.gd")
const Validator = preload("res://src/content/validator.gd")

const BASE_REGIONS = ["Crimson Reach", "Iron Dominion", "Frostmere", "Gearhaven", "Cinderholt", "Hollowfen", "Saltspire", "Starweald", "Thornwild"]
const BEYOND_SETS = ["The Starfall", "The Moonward Isles", "Hikari Academy", "The Ashfall Frontier", "The Gaslit Veil", "The Gilded Necropolis", "Neon Verge", "The Worldspine", "The Hollow Carnival"]

func test_every_region_has_map_music():
	var lib = MusicLibrary.new(db)
	for region in BASE_REGIONS + BEYOND_SETS:
		var maps = lib.regional({"id": "t:adv", "region": region}, "", "map")
		check(not maps.is_empty(), "%s has map music" % region)
		var t = lib.track_for({"slot": "map", "adventure": {"id": "t:" + region, "region": region}})
		check(maps.has(t), "%s's map plays its own music (%s)" % [region, t])
		for id in maps:
			check(lib.stream(id) != null, "%s loads" % id)
	for region in BASE_REGIONS + BEYOND_SETS:
		check(not lib.regional({"region": region}, "", "battle").is_empty(), "%s has battle music" % region)
	completed = true

func test_every_region_battle_plays_its_own_music():
	var lib = MusicLibrary.new(db)
	var adv = {"id": "t:reach", "region": "Crimson Reach"}
	var reach = lib.regional({"region": "Crimson Reach"}, "", "battle")
	var last = ""
	for i in range(4):
		var t = lib.track_for({"slot": "battle", "adventure": adv})
		check(reach.has(t), "every battle in the Reach plays one of its battle tracks (%d: %s)" % [i, t])
		check(t != last or reach.size() < 2, "two battles in a row never play the same track (%d)" % i)
		last = t
	for id in reach:
		check(not lib.regional(adv, "", "map").has(id), "battle tracks stay off the map: " + id)
	for region in BASE_REGIONS + BEYOND_SETS + ["The Rift", "Ashfall Keep"]:
		var t = lib.track_for({"slot": "battle", "adventure": {"id": "t:" + region, "region": region}})
		check(lib.regional({"region": region}, "", "battle").has(t), "%s battles play %s's own battle music (%s)" % [region, region, t])
		check(lib.stream(t) != null, "%s loads" % t)
	var boss = lib.track_for({"slot": "boss", "adventure": adv})
	check(lib.regional({"region": "Crimson Reach"}, "", "boss").has(boss) or lib.pool("boss").has(boss), "bosses play the Reach's boss music or the boss pool: " + boss)
	# Outside an adventure the battle's own region decides; an adventure's region wins over it.
	check(lib.regional({"region": "Hikari Academy"}, "", "battle").has(lib.track_for({"slot": "battle", "region": "Hikari Academy"})), "a Play local battle against a Hikari champion plays Hikari music")
	check(reach.has(lib.track_for({"slot": "battle", "adventure": {"id": "t:reach2", "region": "Crimson Reach"}, "region": "The Starfall"})), "the adventure's region wins over the champion's")
	check(lib.pool("battle").has(lib.track_for({"slot": "battle", "region": "Nowhere"})), "a battle with no region uses the battle pool")
	completed = true

func test_main_passes_the_battle_region():
	var ui = make_ui(5)
	var req = ui.music_request()
	check(req["ctx"].has("region") and req["ctx"]["region"] == ui._battle_region(), "a battle outside an adventure asks for its champions' region: " + str(req["ctx"].get("region")))
	completed = true

func test_region_slots_are_checked():
	var v = Validator.new(db)
	var good = {"id": "t:m", "name": "x", "author": "y", "license": "CC0", "file": "music/x.ogg", "regions": ["Hollowfen"], "region_slots": ["map", "battle"]}
	check(v.validate("music", good, {}).is_empty(), "map and battle are region slots: " + str(v.validate("music", good, {})))
	good["region_slots"] = ["boss"]
	good["replaces"] = ["base:music_x"]
	check(v.validate("music", good, {}).is_empty(), "boss is a region slot and replaces a list: " + str(v.validate("music", good, {})))
	var bad = good.duplicate()
	bad["region_slots"] = ["lobby"]
	check(not v.validate("music", bad, {}).is_empty(), "an unknown region slot is refused")
	completed = true
