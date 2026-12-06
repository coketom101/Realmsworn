extends RefCounted
# Regional pictures (Thomas, 2026-12-06): four wide paintings per region (art/regions/<slug>_<1-4>.jpg, ArtFolder kind
# "regions", prompts from tools/art/region_art.py), one per Journey leg: setting out, a trial, the enemy's stronghold
# and the region's legendary place. Shared by every champion of the region and free for any adventure to reuse
# (find(region, n) for a tile or a background). A region without pictures returns "" and callers fall back.
const ArtFolder = preload("res://src/content/art_folder.gd")
const COUNT = 4

# "The Moonward Isles" -> "moonward_isles": lower case, a leading "the " dropped, everything else "_".
static func slug(region) -> String:
	var s = str(region).strip_edges().to_lower()
	if s.begins_with("the "):
		s = s.substr(4)
	var out = ""
	var gap = false
	for ch in s:
		var ok = (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9")
		if ok:
			if gap and out != "":
				out += "_"
			out += ch
			gap = false
		else:
			gap = true
	return out

# The region's n-th picture (1..COUNT; larger numbers wrap round), or "".
static func find(region, n) -> String:
	var s = slug(region)
	if s == "":
		return ""
	var k = ((int(n) - 1) % COUNT + COUNT) % COUNT + 1
	return ArtFolder.find("regions", "%s_%d" % [s, k])

# True when the region has all its pictures.
static func has_all(region) -> bool:
	for n in range(1, COUNT + 1):
		if find(region, n) == "":
			return false
	return true
