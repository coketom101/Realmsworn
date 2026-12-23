extends RefCounted
# Phone music as a separate download (2026-12-07). The ElevenLabs music (97 tracks) took the APK to about 93 MB,
# close to the 100 MB line, so Android builds ship only the core tracks (assets/music/core: one for every moment, about
# 4 MB on a phone) and put the rest of assets/music in realmsworn-<version>-phone-music.pck beside the APK, the same
# way as the card art (src/content/art_pack.gd; shared logic in src/content/phone_pack.gd).
#
# tools/android/build_apk.sh writes res://music_pack.json into the APK: {"music_id", "sha256", "bytes", "file", "url",
# "version"}; music_id only changes when the music or its phone encoding changes, so most updates keep the installed
# pack. Until the pack is in, MusicLibrary.available() leaves out every track whose file is not in the build and the
# game plays the core tracks. Once installed (user://realmsworn-music-<id>.pck, described by user://music_pack.json),
# the pack is mounted at every start before the music library is made.
# Windows (2026-12-08, tools/windows/pc_audio.py): the zip build does the same with realmsworn-<version>-pc-audio.pck,
# which also holds the keyword, region and champion sounds (manifest "sounds": true; src/ui/sound.gd plays their
# made-in-code versions until it is in) and is fetched again by itself when an update brings newer audio
# ("auto_update": true, main._auto_music_download). A pack file of the right name and size beside the .exe (the
# Store package, or one saved there by hand) is installed from there at start-up. Builds without
# res://music_pack.json (the editor, tools, older versions): status "inside" and nothing here does anything.
const PhonePack = preload("res://src/content/phone_pack.gd")

const MANIFEST = "res://music_pack.json"
const PREFIX = "realmsworn-music-"
const WHAT = "music"

static var manifest_path = MANIFEST   # tests point these elsewhere
static var folder = "user://"
static var mounted = ""               # the pack file mounted in this session ("" = none)
static var mounts = 0                 # how many packs were mounted (MusicLibrary looks again at its files when it moves)
static var _manifest = null
static var beside_dir = ""            # where a pack file beside the game is looked for ("" = the .exe's folder)

static func spec() -> Dictionary:
	return {"folder": folder, "prefix": PREFIX, "record": "music_pack.json", "id_key": "music_id", "what": WHAT,
		"file": "realmsworn-phone-music.pck"}

static func record_path() -> String:
	return PhonePack.record_path(spec())

# What this build expects, or {} when all the music is inside the build.
static func manifest() -> Dictionary:
	if _manifest == null:
		_manifest = PhonePack.read_json(manifest_path)
	return _manifest

static func reread():   # (not "reload": that is Script.reload, which resets every static var)
	_manifest = null
	mounts += 1

static func record() -> Dictionary:
	return PhonePack.record(spec())

static func split() -> bool:
	return not manifest().is_empty()

static func status() -> String:
	return PhonePack.status(spec(), manifest())

static func installed_file() -> String:
	return PhonePack.installed_file(spec())

static func url() -> String:
	return str(manifest().get("url", ""))

static func file_name() -> String:
	return str(manifest().get("file", "realmsworn-phone-music.pck"))

static func size_bytes() -> int:
	return int(manifest().get("bytes", 0))

static func size_text(bytes = -1) -> String:
	return PhonePack.size_text(size_bytes() if bytes < 0 else bytes)

# Whether the pack also holds sound effects (the PC pack), which changes the menu's words.
static func sounds() -> bool:
	return bool(manifest().get("sounds", false))

# Whether a newer pack is fetched without asking when an update brings one (the PC pack).
static func auto_update() -> bool:
	return bool(manifest().get("auto_update", false))

# A pack file of this build's name and size beside the game, or "".
static func beside_file() -> String:
	if not split():
		return ""
	var dir = beside_dir
	if dir == "":
		if not OS.has_feature("template"):
			return ""
		dir = OS.get_executable_path().get_base_dir()
	var path = dir.path_join(file_name())
	if not FileAccess.file_exists(path):
		return ""
	var f = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	var right = f.get_length() == size_bytes()
	f.close()
	return path if right else ""

static func mount_installed() -> bool:
	if not split():
		PhonePack.forget(spec())   # this build has all its music and sounds inside: an old download would cover them
		return false
	var path = PhonePack.tidy(spec(), manifest())
	if status() in ["missing", "outdated"]:
		var beside = beside_file()
		if beside != "" and install(beside)["ok"]:
			return true
	return path != "" and _mount(path)

static func _mount(path) -> bool:
	if mounted == path:
		return true
	if not ProjectSettings.load_resource_pack(path, true):
		return false
	mounted = path
	mounts += 1
	return true

static func install(src_path, move = false) -> Dictionary:
	return PhonePack.install(spec(), manifest(), src_path, move, mounted, func(path): return _mount(path))
