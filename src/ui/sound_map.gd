extends RefCounted
# Which made-in-code sound belongs to what: every keyword's own sound, each region's or set's accent on card plays,
# each champion's signature sting (played when the champion is played) and its level-up sting, and the sounds of
# adventure stops and menu screens. Data: assets/sfx/sound_map.json (tools/sfx/sound_map.py writes it from the
# content). Anything the data does not list (a new keyword, region or champion, a studio card) still gets a sound
# of its own, derived from its id, so new content plugs in without code. Pure: tests call it headless.
#
# Sound names (Sound.stream_for resolves them through recipe()):
#   "kw:<keyword id>"   the keyword's own sound          "theme:<region>"   a region's card-play accent
#   "champ:<card id>"   a champion's sting                "champ_up:<card id>"  its level-up sting
#   "pet:<kind>"        a pet's call (petted)             "pet_happy:" / "pet_sad:" / "pet_sleep:" / "pet_trick:<kind>"
const Synth = preload("res://src/ui/sound_synth.gd")
const Pets = preload("res://src/progression/pets.gd")
const PATH = "res://assets/sfx/sound_map.json"
const PREFIXES = ["kw:", "theme:", "champ:", "champ_up:", "pet:", "pet_happy:", "pet_sad:", "pet_sleep:", "pet_trick:"]
const PET_MOODS = ["pet_happy", "pet_sad", "pet_sleep", "pet_trick"]
# The sound under a pet's trick (its look's "trick"; the eleven hand-drawn pets have theirs in HAND_TRICKS).
const PET_TRICK = {"puff": ["whoosh", 60], "flame": ["crackle", 64], "bubbles": ["bubble", 70], "notes": ["chime", 79],
	"sparkle": ["glass", 84], "zap": ["zap", 72], "leaves": ["whoosh", 72], "snow": ["ice", 76], "dig": ["wood", 55],
	"hop": ["drum", 52], "spin": ["whoosh", 70], "juggle": ["wood", 72], "hearts": ["chime", 84], "float": ["choir", 72],
	"peek": ["wood", 60], "flick": ["pluck", 76], "wag": ["pluck", 70], "wiggle": ["bubble", 60], "yawn": ["coo", 55],
	"stretch": ["whoosh", 60]}
const HAND_TRICKS = {"pebble": "spin", "ripple": "juggle", "cinder": "flame", "hoot": "flick", "bramble": "spin", "mochi": "flick",
	"wisp": "sparkle", "clank": "puff", "fen": "wag", "bloop": "hop", "harry": "dig"}
const FALLBACK_KW_VOICES = ["bell", "chime", "glass", "pluck", "wood", "metal", "drip", "synth", "reed"]
const FALLBACK_THEMES = ["thornwild", "saltspire", "starweald", "iron dominion", "hollowfen", "gearhaven", "frostmere", "cinderholt", "crimson reach"]
const STING_GAP = 0.11
const STING_LEN = 0.75

static var _data = null

static func data() -> Dictionary:
	if _data == null:
		_data = {}
		if FileAccess.file_exists(PATH):
			var parsed = JSON.parse_string(FileAccess.get_file_as_string(PATH))
			if typeof(parsed) == TYPE_DICTIONARY:
				_data = parsed
	return _data

# A stable number from a text (the same in every run and every Godot version).
static func code(text) -> int:
	var h = 2166136261
	for b in str(text).to_utf8_buffer():
		h = ((h ^ b) * 16777619) & 0xFFFFFFFF
	return h

static func is_made(name) -> bool:
	for p in PREFIXES:
		if str(name).begins_with(p):
			return true
	return false

# The recipe behind a made sound name, or {"clip": name} when it is one of sound.gd's own clips; {} if unknown.
static func recipe(name) -> Dictionary:
	var s = str(name)
	if s.begins_with("kw:"):
		return keyword(s.substr(3))
	if s.begins_with("theme:"):
		return accent(s.substr(6))
	if s.begins_with("champ_up:"):
		return level_sting(s.substr(9))
	if s.begins_with("champ:"):
		return champion_sting(s.substr(6))
	for m in PET_MOODS:
		if s.begins_with(m + ":"):
			return pet_sound(s.substr(m.length() + 1), m.substr(4))
	if s.begins_with("pet:"):
		return pet_sound(s.substr(4), "")
	return {}

# ---------- keywords ----------
static func keyword(id) -> Dictionary:
	var kws = data().get("keywords", {})
	var s = str(id)
	if kws.has(s):
		return kws[s]
	var bare = s.get_slice(":", s.get_slice_count(":") - 1)
	if kws.has(bare):
		return kws[bare]
	if s == "":
		return {}
	var h = code(s)
	var motifs = [[0], [0, 7], [0, 12], [0, 5], [0, 3, 7], [0, 4, 7], [7, 0], [12, 0]]
	return {"v": FALLBACK_KW_VOICES[h % FALLBACK_KW_VOICES.size()], "root": 60 + (h >> 8) % 24, "notes": motifs[(h >> 16) % motifs.size()],
		"gap": 0.08, "len": 0.45, "gain": 0.4}

# ---------- regions and sets ----------
static func theme(region) -> Dictionary:
	var key = str(region).strip_edges().to_lower()
	var all = data().get("themes", {})
	if all.has(key):
		return all[key]
	if all.is_empty():
		return {"voice": "bell", "scale": [0, 2, 3, 5, 7, 8, 10], "root": 60, "accent": {"v": "chime", "root": 72, "notes": [0], "len": 0.3, "gain": 0.28}}
	var pick = FALLBACK_THEMES[code(key) % FALLBACK_THEMES.size()]
	return all.get(pick, all.values()[0])

static func has_theme(region) -> bool:
	return data().get("themes", {}).has(str(region).strip_edges().to_lower())

# The short accent of a region's card being played.
static func accent(region) -> Dictionary:
	if str(region).strip_edges() == "":
		return {}
	return theme(region).get("accent", {})

# ---------- champions ----------
static func champion_key(card_id) -> String:
	var s = str(card_id)
	var forms = data().get("forms", {})
	return str(forms.get(s, s))

# A champion's motif: {"theme": region key, "notes": [...]}. region is used when the champion is not in the data.
static func motif(card_id, region = "") -> Dictionary:
	var key = champion_key(card_id)
	var champs = data().get("champions", {})
	if champs.has(key):
		return champs[key]
	var t = theme(region)
	var scale = t.get("scale", [0, 2, 3, 5, 7, 8, 10])
	var h = code(key)
	var a = int(scale[h % scale.size()])
	var b = int(scale[(h >> 4) % scale.size()])
	var c = int(scale[(h >> 8) % scale.size()]) + 12
	return {"theme": str(region).to_lower(), "notes": [0, a, b + (12 if b < a else 0), c]}

# The sting heard when a champion is played: its motif on its region's instrument, over a soft accent.
static func champion_sting(card_id, region = "") -> Dictionary:
	var m = motif(card_id, region)
	var t = theme(m.get("theme", region))
	var lead = {"v": t.get("voice", "bell"), "root": int(t.get("root", 60)), "notes": m.get("notes", [0]), "gap": STING_GAP, "len": STING_LEN, "gain": 0.42}
	var layers = [lead]
	var acc = t.get("accent", {})
	if not acc.is_empty():
		layers.append(acc.merged({"gain": 0.18}, true))
	return {"layers": layers}

# The level-up sting: the same motif a little quicker, climbing an octave higher at the end, with a glassy shimmer.
static func level_sting(card_id, region = "") -> Dictionary:
	var m = motif(card_id, region)
	var t = theme(m.get("theme", region))
	var notes = m.get("notes", [0]).duplicate()
	notes.append(int(notes[-1]) + 5)
	notes.append(int(notes[0]) + 24)
	var root = int(t.get("root", 60))
	var lead = {"v": t.get("voice", "bell"), "root": root, "notes": notes, "gap": 0.085, "len": 0.8, "gain": 0.42}
	var shimmer = {"v": "glass", "root": root + 24, "notes": [0, 7, 12], "gap": 0.04, "len": 0.7, "gain": 0.2, "at": 0.085 * (notes.size() - 1)}
	return {"layers": [lead, shimmer]}

# ---------- adventure stops and screens ----------
# The sound of arriving at a run status (shop, event...), or at a status from a stop of a kind
# ("reward:treasure", "combat:boss"); "" for none.
static func arrival(status, node_type = "") -> String:
	var table = data().get("arrive", {})
	var both = "%s:%s" % [status, node_type]
	if str(node_type) != "" and table.has(both):
		return str(table[both])
	return str(table.get(str(status), ""))

static func screen_sound(screen) -> String:
	return str(data().get("screens", {}).get(str(screen), "screen"))

# ---------- pets ----------
# A pet's call (assets/pets/pets.json "call"), or one made from its name when the list has none.
static func pet_call(kind) -> Dictionary:
	var c = Pets.entry(kind).get("call", {})
	if typeof(c) == TYPE_DICTIONARY and not c.is_empty():
		return c
	var h = code("pet:" + str(kind))
	var voices = ["chirp", "squeak", "mew", "coo", "trill"]
	return {"v": voices[h % voices.size()], "root": 70 + (h >> 8) % 18, "notes": [0, [3, 4, 5, 7][(h >> 16) % 4]], "gap": 0.08, "len": 0.25, "gain": 0.36}

# The sound of a pet in a mood: "" its call (petted), "happy" the call climbing with a sparkle, "sad" lower and slower,
# "sleep" a soft breathing snore, "trick" the call over the sound of its own trick.
static func pet_sound(kind, mood := "") -> Dictionary:
	var c = pet_call(kind)
	var root = int(c.get("root", 72))
	var notes = c.get("notes", [0]).duplicate()
	match str(mood):
		"happy":
			var up = notes.duplicate()
			up.append(int(notes[-1]) + 5)
			var lead = c.merged({"notes": up, "gap": float(c.get("gap", 0.08)) * 0.8}, true)
			return {"layers": [lead, {"v": "glass", "root": root + 12, "notes": [0, 7, 12], "gap": 0.05, "len": 0.5, "gain": 0.16, "at": 0.06 * up.size()}]}
		"sad":
			var down = []
			for n in notes:
				down.append(-int(n))
			return c.merged({"root": root - 3, "notes": down, "gap": float(c.get("gap", 0.08)) * 1.7, "len": float(c.get("len", 0.25)) * 1.5, "gain": 0.3}, true)
		"sleep":
			return {"layers": [{"v": "purr", "root": 40, "notes": [0], "len": 0.9, "gain": 0.22},
				{"v": "whoosh", "root": 50, "notes": [0], "len": 0.7, "gain": 0.12, "at": 1.0}]}
		"trick":
			var look = Pets.look_of(kind)
			var trick = str(look.get("trick", HAND_TRICKS.get(str(kind), "hop")))
			var tv = PET_TRICK.get(trick, ["pluck", 72])
			return {"layers": [c, {"v": tv[0], "root": int(tv[1]), "notes": [0, 7] if tv[0] in ["wood", "pluck", "chime", "glass", "drum"] else [0],
				"gap": 0.09, "len": 0.45, "gain": 0.22, "at": 0.12}]}
	return c

