extends RefCounted
# Music tracks and which one plays where. No UI and no audio playback (src/ui/music_player.gd plays them),
# so the rules are tested headless.
#
# Tracks are content (kind "music", content/base/music.json and pack music.json files). Each track has a file,
# credits (name, author, license, source_url), and where it can play:
#   "slots": pools the track joins (Vocab.MUSIC_SLOTS: menu, map, battle, boss, final_boss, victory, defeat, shop, healer)
#   "regions": adventure regions whose map plays it (matched to the adventure's "region", ignoring case)
#   "adventures": adventure ids whose map plays it
#   "region_slots": where a regional track plays in its region: "map" (the default), "battle" and/or "boss". A
#       region's battle tracks play every normal battle there, taking turns so two battles in a row never play
#       the same one; its boss tracks play its boss and final boss battles (else the boss pools); outside an
#       adventure the battle's region is the enemy champion's (main._battle_region), so Worlds Beyond sets get
#       their own music.
#   "replaces": track ids this track supersedes (the ElevenLabs music of 2026-12-07 replaces the CC0 region
#       tracks): a replaced track never plays and phones leave its file out (tools/android/stage_project.py).
#   "loop" (default true; stingers set false), "loop_offset" (seconds: an intro plays once, the loop restarts there),
#   "start" / "loop_end" (seconds: silence at either end that never plays, tools/music/loop_points.py),
#   "volume_db" (a per-track adjustment).
# Adventures choose their own music with "music": {"<slot>": track id or list, "region": "<region tag>"};
# an encounter or a map node can set "music" to a track id or a slot name ("boss"), and a map node "music_region" (the
# stops of generated maps, which come from many adventures) to the region whose battle and boss music it plays.
# Base tracks live in res://assets/music (imported by Godot, so they are exported with the game);
# pack tracks are .ogg files in the pack folder (CardDB.music_files).
# Phones (2026-12-07): most base music is a separate download (src/content/music_pack.gd); until it is in, only the
# tracks whose files are in the build can play (available()), so every pool falls back to the core tracks.
const Vocab = preload("res://src/content/vocabulary.gd")
const MusicPack = preload("res://src/content/music_pack.gd")
const BASE_ROOT = "res://assets/music"
const ONE_SHOT = ["victory", "defeat"]

var db
var _cursor = {}   # pool key -> how many picks so far (pools rotate, so each visit plays the next track)
var retired = {}   # track id -> true for tracks another track "replaces"
var _have = {}     # base music file -> whether the build has it (phones without the music pack)
var _have_mounts = -1

func _init(card_db):
	db = card_db
	for id in db.music:
		var r = db.music[id].get("replaces", [])
		if typeof(r) == TYPE_ARRAY:
			for old in r:
				retired[str(old)] = true

# A track that can play: known, not replaced by another and its file in the build.
func live(id) -> bool:
	return db.music.has(id) and not retired.has(id) and available(id)

# Whether a track's file is here. Always true except in a phone build whose music pack (src/content/music_pack.gd)
# is not installed: then base tracks outside the APK (all but assets/music/core) are missing. Looked up once per file
# and again after a pack is mounted.
func available(id) -> bool:
	if not MusicPack.split():
		return true
	var path = file_of(id)
	if not path.begins_with(BASE_ROOT + "/"):
		return true
	if _have_mounts != MusicPack.mounts:
		_have = {}
		_have_mounts = MusicPack.mounts
	if not _have.has(path):
		_have[path] = ResourceLoader.exists(path)
	return _have[path]

func has_music():
	return not db.music.is_empty()

func track(id) -> Dictionary:
	return db.music.get(id, {})

# Track ids in a slot's pool, in load order (base first, then packs).
func pool(slot) -> Array:
	var out = []
	for id in db.music:
		if live(id) and db.music[id].get("slots", []).has(slot):
			out.append(id)
	return out

# Regional tracks for an adventure: the ones that name it, else the ones for its region tag. `use` is "map" or
# "battle" (a track's region_slots, default ["map"]).
func regional(adv, tag = "", use = "map") -> Array:
	var out = []
	var aid = adv.get("id", "")
	for id in db.music:
		if not live(id):
			continue
		if aid != "" and db.music[id].get("adventures", []).has(aid) and region_uses(id).has(use):
			out.append(id)
	if not out.is_empty():
		return out
	if tag == "":
		tag = str(adv.get("region", ""))
	tag = tag.strip_edges().to_lower()
	if tag == "":
		return out
	for id in db.music:
		if not live(id) or not region_uses(id).has(use):
			continue
		for r in db.music[id].get("regions", []):
			if str(r).strip_edges().to_lower() == tag:
				out.append(id)
				break
	return out

# The region a champion card (any form) belongs to, for battles outside adventures (main._battle_region). The
# region lives on the champion entry (db.champions), not on most champion cards, so a card's own "region" is only
# the fallback; "" for a card that is no champion.
var _champion_regions = {}
func card_region(card_id) -> String:
	if _champion_regions.is_empty():
		_champion_regions["~"] = ""
		for cid in db.champions:
			var c = db.champions[cid]
			if str(c.get("region", "")) != "":
				_champion_regions[str(c.get("card", ""))] = str(c["region"])
	var data = db.cards.get(db.base_of(str(card_id)), {})
	if not data.get("champion", false):
		return ""
	var root = db.champion_root(str(card_id))
	if _champion_regions.has(root):
		return _champion_regions[root]
	var kind = db.champion_kind(str(card_id))
	if _champion_regions.has(kind):
		return _champion_regions[kind]
	return str(data.get("region", ""))

# Where a regional track plays in its region ("map", "battle", "boss").
func region_uses(id) -> Array:
	var uses = track(id).get("region_slots", ["map"])
	return uses if typeof(uses) == TYPE_ARRAY else ["map"]

# The next track of a list. Each call moves on, so call it once per visit.
func pick(ids, key) -> String:
	var known = ids.filter(func(id): return live(id))
	if known.is_empty():
		return ""
	var n = int(_cursor.get(key, 0))
	_cursor[key] = n + 1
	return known[n % known.size()]

# Which slot a map node's battle uses: a boss at the end of the map (or any boss in a Nightmare) is the final boss.
static func battle_slot(adv, node) -> String:
	if node == null or typeof(node) != TYPE_DICTIONARY:
		return "battle"
	if node.get("type", "") != "boss":
		return "battle"
	if adv.get("nightmare", false) or node.get("next", []).is_empty():
		return "final_boss"
	return "boss"

# The track for a moment of play. ctx: {"slot", "adventure" (dict), "node" (dict), "encounter" (dict),
# "region" (the battle's region when there is no adventure)}.
# Order: the node's or encounter's own music, then the adventure's choice for the slot, then the regional music
# (map and normal battles), then the slot's pool. Returns "" when nothing fits.
func track_for(ctx) -> String:
	var slot = str(ctx.get("slot", "menu"))
	for key in ["node", "encounter"]:
		var src = ctx.get(key)
		if typeof(src) == TYPE_DICTIONARY and src.has("music"):
			var m = str(src["music"])
			if db.music.has(m) and available(m):
				return m
			if Vocab.MUSIC_SLOTS.has(m):
				slot = m
	var adv = ctx.get("adventure")
	if typeof(adv) != TYPE_DICTIONARY:
		adv = {}
	var am = adv.get("music", {})
	if typeof(am) != TYPE_DICTIONARY:
		am = {}
	var aid = str(adv.get("id", ""))
	if am.has(slot):
		var ids = am[slot] if typeof(am[slot]) == TYPE_ARRAY else [am[slot]]
		var hit = pick(ids, "adv|%s|%s" % [aid, slot])
		if hit != "":
			return hit
	if slot == "map" and not adv.is_empty():
		var hit = pick(regional(adv, str(am.get("region", ""))), "region|" + aid)
		if hit != "":
			return hit
	if slot in ["battle", "boss", "final_boss"]:
		# battles and bosses play their region's own music (bosses: its "boss" tracks), in turns
		var use = "battle" if slot == "battle" else "boss"
		var tag = str(am.get("region", ""))
		var node = ctx.get("node")
		if typeof(node) == TYPE_DICTIONARY and str(node.get("music_region", "")) != "":
			tag = str(node["music_region"])   # a generated map's stop plays the land it was taken from (MapGenerator)
		if tag == "" and str(adv.get("region", "")) == "":
			tag = str(ctx.get("region", ""))
		var hit = pick(regional(adv, tag, use), "region_%s|%s|%s" % [use, aid, tag])
		if hit != "":
			return hit
	return pick(pool(slot), slot)

func loops(id) -> bool:
	return bool(track(id).get("loop", true))

# Loop points (tools/music/loop_points.py): "start" skips silence at the beginning, "loop_end" is where the sound
# ends; the loop goes back to loop_offset when the track has an intro, else to its start.
func start_of(id) -> float:
	return float(track(id).get("start", 0.0))

func loop_end(id, length = 0.0) -> float:
	var e = float(track(id).get("loop_end", 0.0))
	return e if e > 0.0 and (length <= 0.0 or e <= length) else length

func loop_to(id) -> float:
	var o = float(track(id).get("loop_offset", 0.0))
	return o if o > 0.0 else start_of(id)

# Where a track's file is: a pack track's resolved file, else the base music folder.
func file_of(id) -> String:
	if db.music_files.has(id):
		return db.music_files[id]
	var f = str(track(id).get("file", ""))
	return "" if f == "" else "%s/%s" % [BASE_ROOT, f]

# The playable stream (Ogg Vorbis) with its loop settings, or null when the file can't be read.
func stream(id) -> Variant:
	var path = file_of(id)
	if path == "":
		return null
	var s = null
	if path.begins_with("res://") and ResourceLoader.exists(path):
		s = load(path)
	elif FileAccess.file_exists(path):
		s = AudioStreamOggVorbis.load_from_buffer(FileAccess.get_file_as_bytes(path))
	if s == null:
		return null
	if s is AudioStreamOggVorbis:
		s.loop = loops(id)
		s.loop_offset = float(track(id).get("loop_offset", 0.0))
	return s

# Credits lines for every loaded track: [{name, author, license, source_url, used_for}], one per source (a track
# split into intro and loop is one piece), in load order.
func credits() -> Array:
	var out = []
	var seen = {}
	for id in db.music:
		if not live(id):
			continue
		var t = db.music[id]
		var key = "%s|%s" % [t.get("source_url", ""), t.get("name", "")]
		if seen.has(key):
			continue
		seen[key] = true
		var uses = t.get("slots", []).duplicate()
		for r in t.get("regions", []):
			uses.append(str(r))
		out.append({"id": id, "name": t.get("name", id), "author": t.get("author", ""), "license": t.get("license", ""),
			"source_url": t.get("source_url", ""), "used_for": uses})
	return out
