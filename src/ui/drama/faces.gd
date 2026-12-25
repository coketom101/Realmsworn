extends RefCounted
# The champions' painted faces (Thomas, 2026-12-25: "Champions that react"): art/faces/<card>_<happy|hurt|worried>.webp,
# painted from each champion's own card by tools/art/champion_faces.py. The hero panel of a battle (hero_panel.gd) cuts to
# them: portraits.gd says when, and this file which one, how long, and what a hero looks like between two reactions.
# A champion without faces (one made in the studio) only moves and glows.
const Drama = preload("res://src/ui/drama/drama.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")
const MOODS = ["happy", "hurt", "worried"]
const DANGER = 0.7         # this much of its Nexus gone: a hero is worried, and the other one sees the end coming
const SURE = 0.5           # but only if its own is in better shape than this

# How long each reaction's face stays (seconds at 1x; 0: until the battle's end).
const SHOWS = {"wince": ["hurt", 1.0], "gloat": ["happy", 1.3], "relief": ["happy", 0.9], "cheer": ["happy", 1.4],
	"dread": ["worried", 1.4], "fall": ["hurt", 0.0], "triumph": ["happy", 0.0]}

static func files(card: String) -> Dictionary:
	var out = {}
	if card == "" or not Drama.on():
		return out
	for m in MOODS:
		var path = ArtFolder.find("faces", "%s_%s" % [card, m])
		if path != "":
			out[m] = path
	return out

# The face between two reactions, by how worn both heroes are (portraits.gd wear_of).
static func calm(own: float, other: float) -> String:
	if not Drama.on():
		return ""
	if own >= DANGER:
		return "worried"
	return "happy" if other >= DANGER and own < SURE else ""

# A battle is redrawn after every move, with new panels: a face still showing goes on in the new one.
static var showing = [{}, {}]

static func show(h, side: int, how: String):
	if not is_instance_valid(h) or not h.is_inside_tree():
		return
	var s = SHOWS[how]
	h.express(s[0], s[1])
	showing[side] = {"mood": s[0], "until": Time.get_ticks_msec() + int(s[1] / clamp(Drama.Painted.speed, 0.25, 8.0) * 1000.0)}

static func carry_on(h, side: int):
	var left = int(showing[side].get("until", 0)) - Time.get_ticks_msec()
	if left > 120 and h.faces.has(showing[side]["mood"]):
		h.mood = showing[side]["mood"]
		h.mood_was = h.mood
		h.express(h.mood, left / 1000.0 * clamp(Drama.Painted.speed, 0.25, 8.0))
