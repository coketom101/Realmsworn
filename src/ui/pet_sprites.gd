extends RefCounted
# Painted pet frames (2026-12-08, Thomas: painted animated sprites for every Epic and Legendary pet and for Posy).
# art/pets/<kind>.webp is a 4 x 2 sheet of eight poses (tools/art/pet_sprites.py paints and cuts them):
#   idle, idle_blink, happy, happy_jump / sad, sleep, trick, trick_end
# Each pose stands on the same floor line (FLOOR of the frame's height). A pet without a sheet, or with painted pets
# switched off (Settings > Display), keeps its drawing in code (src/ui/pet_art.gd), so nothing ever shows blank.

const ArtFolder = preload("res://src/content/art_folder.gd")

const FRAMES = ["idle", "idle_blink", "happy", "happy_jump", "sad", "sleep", "trick", "trick_end"]
const COLS = 4
const ROWS = 2
const FLOOR = 0.92        # tools/art/pet_sprites.py FLOOR
const TRICK_LENGTH = 1.2  # seconds of the trick pose before its end pose
const IDLE_TRICK_EVERY = 11.0   # an idle pet shows off now and then
const IDLE_TRICK_FOR = 1.6

static var on = true      # setting painted_pets
static var _sheets = {}   # kind -> Texture2D, or null when it has none

static func has(kind: String) -> bool:
	return on and sheet(kind) != null

static func sheet(kind: String) -> Variant:
	if _sheets.has(kind):
		return _sheets[kind]
	var tex = null
	var path = ArtFolder.find("pets", kind)
	if path != "":
		var img = ArtFolder.load_image(path)
		if img != null:
			tex = ImageTexture.create_from_image(img)
	_sheets[kind] = tex
	return tex

static func forget():
	_sheets = {}

# Which of the eight poses fits the pet's pose dictionary ({t, mood, k, mt, still, seed}, see pet.gd).
static func frame_for(pose: Dictionary, blink := false) -> String:
	var mood = str(pose.get("mood", ""))
	var t = float(pose.get("t", 0.0))
	var mt = float(pose.get("mt", 0.0))
	var still = pose.get("still", false)
	match mood:
		"sleep":
			return "sleep"
		"sad":
			return "sad"
		"trick":
			return "trick" if mt < TRICK_LENGTH or still else "trick_end"
		"happy", "pet":
			if float(pose.get("k", 0.0)) <= 0.2:
				return "idle"
			if mood == "happy" and not still and abs(sin(t * 8.0)) > 0.55:
				return "happy_jump"
			return "happy"
	if not still:
		var f = fmod(t + float(pose.get("seed", 0.0)) * 3.0, IDLE_TRICK_EVERY)
		if f < IDLE_TRICK_FOR:
			return "trick" if f < IDLE_TRICK_FOR * 0.65 else "trick_end"
	return "idle_blink" if blink else "idle"

# The part of the sheet that holds a pose.
static func region(tex: Texture2D, frame: String) -> Rect2:
	var i = max(0, FRAMES.find(frame))
	var w = tex.get_width() / float(COLS)
	var h = tex.get_height() / float(ROWS)
	return Rect2((i % COLS) * w, (i / COLS) * h, w, h)

# Draws a pose so that its floor line sits on `feet` and it is `side` units tall (current transform of `ci`).
static func draw_frame(ci: CanvasItem, kind: String, frame: String, feet: Vector2, side: float, tint := Color.WHITE) -> bool:
	var tex = sheet(kind) if on else null
	if tex == null:
		return false
	var top_left = feet - Vector2(side / 2.0, side * FLOOR)
	ci.draw_texture_rect_region(tex, Rect2(top_left, Vector2(side, side)), region(tex, frame), tint)
	return true
