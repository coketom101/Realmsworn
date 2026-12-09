extends "res://tests/suite.gd"
# Region music check (2026-12-09, Thomas: "see if the music is playing in correct places in each region"). Found:
# old CC0 region tracks still took turns with the ElevenLabs music on five maps and in Iron Dominion battles (mood
# tags such as "Frost" kept them from being retired), the old lands Ashfall Keep and The Rift had no boss music, The
# Ashen Road had no region music at all, battles outside adventures read the region from champion cards that carry
# none (so most played the general music), and generated maps (Quick Road, Endless...) never played region music.
# The whole game with every pack: tools/region_music_audit.gd (0 problems).
const MusicLibrary = preload("res://src/content/music_library.gd")
const MapGenerator = preload("res://src/adventure/map_generator.gd")

const BASE_REGIONS = ["Crimson Reach", "Iron Dominion", "Frostmere", "Gearhaven", "Cinderholt", "Hollowfen", "Saltspire", "Starweald", "Thornwild"]

func _ai(id) -> bool:
	return str(db.music[id].get("file", "")).begins_with("ai/")

func test_regions_play_only_their_new_music():
	var lib = MusicLibrary.new(db)
	for region in BASE_REGIONS + ["Ashfall Keep", "The Rift", "The Gilded Necropolis", "The Hellbreak", "The Forgotten One"]:
		for use in ["map", "battle", "boss"]:
			var own = lib.regional({"id": "t:x", "region": region}, "", use)
			check(not own.is_empty(), "%s has %s music" % [region, use])
			for id in own:
				check(_ai(id), "%s %s plays only its ElevenLabs music, not %s" % [region, use, id])
	for old in ["base:music_region_frost", "base:music_region_haunted", "base:music_region_coast", "base:music_region_war",
			"base:music_region_desert", "base:music_region_depths", "base:music_iron_dominion_battle", "base:music_rift_battle"]:
		check(lib.retired.has(old) and not lib.live(old), "the old CC0 track %s is retired" % old)
	completed = true

func test_every_base_adventure_plays_its_region():
	var lib = MusicLibrary.new(db)
	for aid in db.adventures:
		var adv = db.adventures[aid]
		for slot in ["map", "battle", "boss", "final_boss"]:
			var t = lib.track_for({"slot": slot, "adventure": adv})
			check(_ai(t) and str(db.music[t].get("region_slots", [])) != "[]" and db.music[t].has("regions"),
				"%s %s plays region music (%s)" % [aid, slot, t])
	var ashen = db.adventures["base:adv_ashen_road"]
	check(lib.regional(ashen, "Iron Dominion", "map").has(lib.track_for({"slot": "map", "adventure": ashen})), "The Ashen Road plays the Iron Dominion, like its painting")
	completed = true

func test_champion_cards_know_their_region():
	var lib = MusicLibrary.new(db)
	for cid in db.champions:
		var c = db.champions[cid]
		var card = str(c.get("card", ""))
		for f in [card] + CardDB.level_forms(db.cards.get(card, {})):
			if db.cards.has(f):
				check(lib.card_region(f) == str(c.get("region", "")), "%s (%s) gives its region" % [f, cid])
	check(lib.card_region("base:recruit") == "", "a follower gives none")
	completed = true

func test_a_battle_outside_adventures_plays_the_enemy_champion_region():
	var ui = make_ui(5)
	var champ = db.champions["base:champ_kael"]
	ui.game.players[1]["deck"].insert(0, str(champ["card"]) + "_2")
	check(ui._battle_region() == str(champ["region"]), "the enemy's levelled champion names its region: " + ui._battle_region())
	var req = ui.music_request()
	var t = ui.music_lib.track_for(req["ctx"])
	check(ui.music_lib.regional({}, str(champ["region"]), "battle").has(t), "and its battle music plays: " + t)
	ui.free()
	completed = true

func test_generated_maps_play_the_land_of_each_stop():
	var lib = MusicLibrary.new(db)
	var adv = MapGenerator.new(db).generate(7, {"quick": true})
	var battles = 0
	for n in adv["nodes"]:
		if not n.has("enemy"):
			continue
		battles += 1
		var home = str(n.get("music_region", ""))
		check(home != "", "stop %s knows the land it came from" % n["id"])
		var slot = MusicLibrary.battle_slot(adv, n)
		var t = lib.track_for({"slot": slot, "adventure": adv, "node": n})
		check(lib.regional({}, home, "battle" if slot == "battle" else "boss").has(t), "stop %s (%s) plays %s" % [n["id"], home, t])
	check(battles > 0, "the quick road has battles")
	completed = true
