extends SceneTree
# Region music audit (2026-12-09, Thomas: "see if the music is playing in correct places in each region"): asks the
# real MusicLibrary (base + every bundled pack) which track plays on every adventure's map, in its battles, at its
# bosses and on its shop/healer screens, and which battle music a Play local battle against every champion gets.
# A moment counts as wrong when its region has music of its own for it and something else plays, or when the
# track is an old CC0 region track although the region has ElevenLabs music. It then does the same as a build
# without the music download (phone .pck / PC audio .pck): only assets/music/core can play.
#   godot --headless --path . -s tools/region_music_audit.gd -- [verbose]
# Prints "WRONG ..." lines and ends with "region music: N problems" (exit code 1 when any).
const CardDB = preload("res://src/engine/card_db.gd")
const MusicLibrary = preload("res://src/content/music_library.gd")
const PackManager = preload("res://src/packs/pack_manager.gd")

# The library as a build without the music download sees it: only the core tracks are there.
class CoreOnly extends "res://src/content/music_library.gd":
	func available(id) -> bool:
		return file_of(id).begins_with(BASE_ROOT + "/core/")

var db
var problems = []
var verbose = false

func _init():
	verbose = OS.get_cmdline_user_args().has("verbose")
	db = CardDB.new()
	db.load_pack("res://content/base")
	var bad = PackManager.new("user://region_music_audit_packs", "res://content/packs").load_into(db)
	if not bad.is_empty():
		print("pack problems: ", bad)
	var lib = MusicLibrary.new(db)
	_files(lib)
	_adventures(lib)
	_champions(lib)
	_generated(lib)
	_without_pack()
	for p in problems:
		print("WRONG ", p)
	print("region music: %d problems" % problems.size())
	quit(1 if not problems.is_empty() else 0)

func _ai(id) -> bool:
	return str(db.music.get(id, {}).get("file", "")).begins_with("ai/")

func _tagged(id, tag) -> bool:
	for r in db.music.get(id, {}).get("regions", []):
		if str(r).strip_edges().to_lower() == tag.to_lower():
			return true
	return false

# Every track that can play has a file and an import (the export only carries imported files).
func _files(lib):
	for id in db.music:
		if not lib.live(id):
			continue
		var path = lib.file_of(id)
		if not FileAccess.file_exists(path + ".import") and not FileAccess.file_exists(path):
			problems.append("%s: file %s is missing" % [id, path])
		elif lib.stream(id) == null:
			problems.append("%s: %s does not load" % [id, path])

func _tag_of(adv) -> String:
	var am = adv.get("music", {})
	var tag = str(am.get("region", "")) if typeof(am) == TYPE_DICTIONARY else ""
	return tag if tag != "" else str(adv.get("region", ""))

func _adventures(lib):
	var ids = db.adventures.keys()
	ids.sort()
	for aid in ids:
		var adv = db.adventures[aid]
		var tag = _tag_of(adv)
		var line = []
		for use in [["map", "map"], ["battle", "battle"], ["boss", "boss"], ["final_boss", "boss"]]:
			var own = lib.regional(adv, tag, use[1])
			var heard = []
			for i in range(max(2, own.size())):
				var t = lib.track_for({"slot": use[0], "adventure": adv})
				if not heard.has(t):
					heard.append(t)
			for t in heard:
				if t == "":
					problems.append("%s (%s) %s: nothing plays" % [aid, tag, use[0]])
				elif not own.is_empty() and not own.has(t):
					problems.append("%s (%s) %s: %s plays, not the region's own %s" % [aid, tag, use[0], t, own])
				elif own.has(t) and not _ai(t) and _ai_place(tag, use[1]):
					problems.append("%s (%s) %s: old CC0 track %s mixes with the region's ElevenLabs music" % [aid, tag, use[0], t])
			if own.is_empty():
				problems.append("%s (%s) %s: the region has no %s music, the general pool plays (%s)" % [aid, tag, use[0], use[1], heard])
			line.append("%s=%s" % [use[0], heard])
		for slot in ["shop", "healer"]:
			line.append("%s=%s" % [slot, lib.track_for({"slot": slot, "adventure": adv})])
		if verbose:
			print("%s [%s] %s" % [aid, tag, " ".join(line)])

# Whether a region has ElevenLabs music for a use (map, battle, boss).
func _ai_place(tag, use) -> bool:
	for id in db.music:
		if _ai(id) and _tagged(id, tag) and db.music[id].get("region_slots", ["map"]).has(use):
			return true
	return false

# Play local, tournaments and the sandbox: the battle's region is the enemy champion's (main._battle_region).
func _champions(lib):
	var ids = db.champions.keys()
	ids.sort()
	for cid in ids:
		var c = db.champions[cid]
		var region = str(c.get("region", ""))
		var card = str(c.get("card", ""))
		var forms = [card] + CardDB.level_forms(db.cards.get(card, {}))
		for f in forms:
			if not db.cards.has(f):
				continue
			var got = lib.card_region(f)
			if got != region:
				problems.append("%s (%s): its card %s gives battle region '%s'" % [cid, region, f, got])
		var t = lib.track_for({"slot": "battle", "region": lib.card_region(card)})
		var own = lib.regional({}, region, "battle")
		if own.is_empty():
			problems.append("%s: region %s has no battle music (Play local plays %s)" % [cid, region, t])
		elif not own.has(t):
			problems.append("%s (%s): a Play local battle plays %s" % [cid, region, t])

# Generated maps (Quick Road, Endless, the Daily...) are "Uncharted": each battle stop plays the land it came from.
func _generated(lib):
	var MapGenerator = load("res://src/adventure/map_generator.gd")
	for seed_value in [1, 2, 3]:
		for opts in [{}, {"quick": true}, {"boss_rush": true}, {"difficulty": 5}]:
			var adv = MapGenerator.new(db).generate(seed_value, opts)
			for n in adv["nodes"]:
				if not n.has("enemy"):
					continue
				var home = str(n.get("music_region", ""))
				var slot = MusicLibrary.battle_slot(adv, n)
				var use = "battle" if slot == "battle" else "boss"
				var t = lib.track_for({"slot": slot, "adventure": adv, "node": n})
				var own = lib.regional({}, home, use)
				if home == "":
					problems.append("generated %s %s: the stop knows no land" % [adv["id"], n["id"]])
				elif not own.is_empty() and not own.has(t):
					problems.append("generated %s %s (%s) %s: %s plays" % [adv["id"], n["id"], home, slot, t])
				elif verbose and seed_value == 1:
					print("generated %s %s %s [%s] %s" % [JSON.stringify(opts), n["id"], slot, home, t])

# A build whose music download is not in: every moment still has a core track.
func _without_pack():
	var lib = CoreOnly.new(db)
	var seen = {}
	for aid in db.adventures:
		var adv = db.adventures[aid]
		for slot in ["map", "battle", "boss", "final_boss", "shop", "healer", "victory", "defeat"]:
			var t = lib.track_for({"slot": slot, "adventure": adv})
			if t == "" or not lib.file_of(t).contains("/core/"):
				problems.append("no music pack: %s %s plays '%s'" % [aid, slot, t])
			seen[t] = true
	for slot in ["menu"]:
		var t = lib.track_for({"slot": slot})
		if t == "":
			problems.append("no music pack: %s is silent" % slot)
		seen[t] = true
	if verbose:
		print("without the music download: ", seen.keys())
