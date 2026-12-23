extends RefCounted
# Phone card art as a separate download (2026-12-06). The APK had reached about 96 MB with the art inside and phones
# must stay under 100 MB, so Android builds ship the pictures (art/cards, relics, powers, items, adventures,
# backgrounds, scenes; keyword icons stay in the APK) in their own Godot resource pack,
# realmsworn-<version>-phone-art.pck, published beside the APK on the GitHub release page.
#
# tools/android/build_apk.sh writes res://art_pack.json into the APK: {"art_id", "sha256", "bytes", "file", "url",
# "version"}. art_id names the pictures (it only changes when the art or the phone sizes change), sha256 is the exact
# .pck that was built with this APK. A pack is only installed when its SHA-256 matches, so a downloaded or picked
# file can never replace game files with anything but our own build. The installed pack lives in user://
# (realmsworn-art-<art id>.pck, described by user://art_pack.json) and is mounted at start-up with
# ProjectSettings.load_resource_pack, after which res://art/... pictures are plain WebP files (packs since 2026-12-11,
# read with FileAccess by ArtFolder.load_image) or, in older packs, imported textures as when they were inside the APK
# (ArtFolder.is_imported). After an update whose art_id differs, the old pack is still used (old
# pictures beat none) and the main menu offers the new one. Desktop builds have no res://art_pack.json: status
# "inside" and nothing here does anything. The game runs without the pack (code-drawn art).
# The download logic shared with the music pack (src/content/music_pack.gd) is in src/content/phone_pack.gd.
const ArtFolder = preload("res://src/content/art_folder.gd")
const PhonePack = preload("res://src/content/phone_pack.gd")

const MANIFEST = "res://art_pack.json"
const PREFIX = "realmsworn-art-"
const WHAT = "card art"

static var manifest_path = MANIFEST   # tests point these elsewhere
static var folder = "user://"
static var mounted = ""               # the pack file mounted in this session ("" = none)
static var _manifest = null

static func spec() -> Dictionary:
	return {"folder": folder, "prefix": PREFIX, "record": "art_pack.json", "id_key": "art_id", "what": WHAT,
		"file": "realmsworn-phone-art.pck"}

static func record_path() -> String:
	return PhonePack.record_path(spec())

# What this build expects, or {} when the art is inside the build (desktop, or an APK built with ART=inside).
static func manifest() -> Dictionary:
	if _manifest == null:
		_manifest = PhonePack.read_json(manifest_path)
	return _manifest

static func reread():   # (not "reload": that is Script.reload, which resets every static var)
	_manifest = null

# What is installed: {"art_id", "sha256", "file", "bytes", "version"} or {}.
static func record() -> Dictionary:
	return PhonePack.record(spec())

static func split() -> bool:
	return not manifest().is_empty()

# "inside" (nothing to download), "missing", "outdated" (an older pack is installed and used) or "ready".
static func status() -> String:
	return PhonePack.status(spec(), manifest())

static func installed_file() -> String:
	return PhonePack.installed_file(spec())

static func url() -> String:
	return str(manifest().get("url", ""))

static func file_name() -> String:
	return str(manifest().get("file", "realmsworn-phone-art.pck"))

static func size_bytes() -> int:
	return int(manifest().get("bytes", 0))

static func size_text(bytes = -1) -> String:
	return PhonePack.size_text(size_bytes() if bytes < 0 else bytes)

# Start-up: mount the installed pack (if any) and clear away leftovers (an older pack, a half-finished download).
static func mount_installed() -> bool:
	var path = PhonePack.tidy(spec(), manifest())
	return path != "" and _mount(path)

static func _mount(path) -> bool:
	if mounted == path:
		return true
	if not ProjectSettings.load_resource_pack(path, true):
		return false
	mounted = path
	ArtFolder.reset()
	return true

# Checks a pack file (a finished download, or one the player picked) against this build's SHA-256, copies it into
# user:// and mounts it. Returns {"ok": bool, "error": text}. `move` deletes the source afterwards (downloads).
static func install(src_path, move = false) -> Dictionary:
	return PhonePack.install(spec(), manifest(), src_path, move, mounted, func(path): return _mount(path))

# The stamp for saved thumbnails of imported pictures: changes when another pack is installed.
static func stamp() -> String:
	return str(record().get("art_id", "")).left(12) if split() else ""
