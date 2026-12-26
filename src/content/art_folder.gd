extends RefCounted
# Drop-in art. A picture named after a card, relic, power, card item or adventure id, put in an "art" folder, replaces the
# code-drawn art; anything without a picture keeps the code art. File names: <kind>/<id with ":" as "--">.<ext>,
# for example art/cards/base--veyra.png or art/relics/base--relic_whetstone.jpg (tools/art/make_art_list.py
# lists every name). Folders are checked in this order, first match wins:
#   1. "art" beside the game's .exe (exported builds)   2. res://art (the project folder; it has a .gdignore,
#   so Godot doesn't import the pictures; the Android build imports them as compressed textures instead, see
#   tools/android/stage_project.py, so there a picture is a resource, found with ResourceLoader)
#   3. user://art (the game's save-data folder).
# The PC card art download (src/content/pc_art.gd) installs beside the .exe; when that folder can't be written it
# uses user://art_pack, which then comes first (it holds the newer pictures).
const Recruits = preload("res://src/adventure/recruits.gd")
const RelicForge = preload("res://src/progression/relic_forge.gd")
const EXTS = ["png", "jpg", "jpeg", "webp"]
const KINDS = ["cards", "relics", "powers", "items", "adventures", "keywords", "backgrounds", "scenes", "regions", "region_crests", "maps", "giants", "dark", "keepsakes", "stronghold", "bounties", "heists", "map_land", "faces"]

const PC_ART_FALLBACK = "user://art_pack"   # PcArt.FALLBACK_DIR
static var _found = {}          # "kind|id" -> path ("" when there is none)
static var roots_override = []  # tests point this at their own folders
# Pictures that content packs name with "image" (relics, powers, card items, keywords): "kind|id" -> path.
# A drop-in picture in an art folder still wins. CardDB fills this as packs load.
const PACK_PICTURE_KINDS = ["relics", "powers", "items", "keywords"]
static var pack_pictures = {}

static func add_pack_picture(kind, id, path):
	var key = "%s|%s" % [kind, id]
	pack_pictures[key] = str(path)
	_found.erase(key)

static func remove_pack_picture(kind, id):
	var key = "%s|%s" % [kind, id]
	pack_pictures.erase(key)
	_found.erase(key)

static func roots():
	if not roots_override.is_empty():
		return roots_override
	var out = []
	if DirAccess.dir_exists_absolute(PC_ART_FALLBACK):
		out.append(PC_ART_FALLBACK)
	if not OS.has_feature("editor"):
		out.append(OS.get_executable_path().get_base_dir().path_join("art"))
	out.append("res://art")
	out.append("user://art")
	return out

# The picture at `path` as an Image (null when it can't be read). Reads through FileAccess, so res:// paths work
# inside an exported game too (Image.load_from_file needs a real disk path, which res:// isn't in an APK or .pck).
static func load_image(path) -> Variant:
	var name = str(path)
	var bytes = FileAccess.get_file_as_bytes(name) if FileAccess.file_exists(name) else PackedByteArray()
	if bytes.is_empty():
		return _imported_image(name)
	var img = Image.new()
	var err = ERR_FILE_UNRECOGNIZED
	match name.get_extension().to_lower():
		"png": err = img.load_png_from_buffer(bytes)
		"jpg", "jpeg": err = img.load_jpg_from_buffer(bytes)
		"webp": err = img.load_webp_from_buffer(bytes)
		"svg": err = img.load_svg_from_buffer(bytes)
	if err != OK or img.is_empty():
		return _imported_image(name)
	return img

# A picture Godot imported (the Android build): only the texture is in the game, not the file itself.
static func _imported_image(path) -> Variant:
	if not is_imported(path):
		return null
	var tex = load(path)
	if not tex is Texture2D:
		return null
	var img = tex.get_image()
	if img == null or img.is_empty():
		return null
	if img.is_compressed():
		img.decompress()
	return img

# True for a res:// picture that Godot imported as a texture (it has an .import file beside it).
static func is_imported(path) -> bool:
	var name = str(path)
	return name.begins_with("res://") and ResourceLoader.exists(name, "Texture2D") and (FileAccess.file_exists(name + ".import") or not FileAccess.file_exists(name))

static func file_stem(kind, id):
	if kind == "items" and Recruits.is_recruit(id):   # a recruited elite carries a power: its picture is the power's
		return file_stem("powers", str(id).get_slice(Recruits.SEP, 0))
	return "%s/%s" % [kind, str(id).replace(":", "--")]

# The picture for an id, or "" when there is none.
static func find(kind, id) -> String:
	var key = "%s|%s" % [kind, id]
	if _found.has(key):
		return _found[key]
	if kind == "relics" and RelicForge.is_forged(id):   # a relic a player designed: put together from its parts' pictures
		var parts = RelicForge.parts_of(id)
		_found[key] = load("res://src/ui/forge_art.gd").file(id, parts) if not parts.is_empty() else ""
		return _found[key]
	if str(id).begins_with("lair:"):   # a boss you play as wears pictures the game has (assets/lairs/lairs.json)
		_found[key] = load("res://src/adventure/lairs.gd").picture(kind, str(id))
		return _found[key]
	var hit = ""
	var stem = file_stem(kind, id)
	for r in roots():
		for e in EXTS:
			var path = "%s/%s.%s" % [r, stem, e]
			if FileAccess.file_exists(path) or is_imported(path):
				hit = path
				break
		if hit != "":
			break
	if hit == "" and kind in ["powers", "cards"]:
		var first = first_of(kind, id)
		if first != "":
			hit = find(kind, first)
	if hit == "" and pack_pictures.has(key) and FileAccess.file_exists(pack_pictures[key]):
		hit = pack_pictures[key]
	_found[key] = hit
	return hit

# The spare star sets (src/progression/star_sets.gd) show the pictures the champion has: a spare star
# ("base:star_veyra_set2_4") that of the same star of its own set ("base:star_veyra_4"), a set's card
# ("base:set_veyra_2") the champion's, as long as it has no picture of its own. "" for every other id.
# A personal goal's gift ("base:gift_veyra", its II version too) wears the seal of the champion's 6-star Mark.
static func first_of(kind, id) -> String:
	var name = str(id)
	if kind == "powers" and name.contains(":gift_"):
		return "base:power_hearth_promise" if name.contains(":gift_any") else name.get_slice("^", 0).replace(":gift_", ":power_mark_") + "_6"
	if kind == "powers":
		var at = name.rfind("_set")
		return name.left(at) + name.substr(at + 5) if at > 0 and name.contains(":star_") and name.length() == at + 7 else ""
	return name.left(name.length() - 2).replace(":set_", ":") if name.contains(":set_") else ""

# A keyword's icon (art/keywords/base--sunder.png), or "". Base keywords have plain ids; pack keywords are "pack:id".
static func keyword_icon(kw_id) -> String:
	var id = str(kw_id)
	return find("keywords", id if ":" in id else "base:" + id)

# Forget what was found (after pictures are added or removed).
static func reset():
	_found = {}

# How many pictures each folder holds, per kind: {kind: n} over every folder.
static func count():
	var out = {}
	for k in KINDS:
		out[k] = 0
		for r in roots():
			var d = "%s/%s" % [r, k]
			if not DirAccess.dir_exists_absolute(d):
				continue
			for f in picture_files(d):
				out[k] += 1
	return out

# The picture file names in a folder. In an exported game an imported picture is listed by its ".import" (or ".remap")
# file, so those count under the picture's own name, once.
static func picture_files(dir) -> Array:
	var names = {}
	for f in DirAccess.get_files_at(dir):
		var name = f
		for suffix in [".import", ".remap"]:
			if name.ends_with(suffix):
				name = name.trim_suffix(suffix)
		if EXTS.has(name.get_extension().to_lower()):
			names[name] = true
	var out = names.keys()
	out.sort()
	return out

# The folder to open for the player: the first one that exists, else the user-data one (made on request).
static func main_folder():
	for r in roots():
		if DirAccess.dir_exists_absolute(r):
			return r
	return roots()[-1]

static func make_folders(root):
	for k in KINDS:
		DirAccess.make_dir_recursive_absolute("%s/%s" % [root, k])
