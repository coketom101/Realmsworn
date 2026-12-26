extends RefCounted
# Moving progress between devices (PC <-> phone). One export holds a whole profile: the profile itself, the
# adventure in progress, the match history and the run history. It travels as a .json file or as a code to copy
# and paste (CODE_PREFIX + base64 of the gzipped JSON).
#
# Imports are untrusted data: read() checks the format, versions, sizes and the shape of every part before
# anything is written, and refuses saves written by a newer game. apply() first copies this device's files into
# <save root>/import_backups/<profile>_<time>/ (the newest KEEP_BACKUPS are kept), then writes the imported parts
# through SaveSystem (which migrates old profile versions). restore() puts a backup back ("Undo last import").
# Display, sound, accessibility, control and update settings belong to the device, so by default the device keeps
# its own (DEVICE_TABS); gameplay settings come with the save.
const SaveSystem = preload("res://src/save/save_system.gd")
const SettingsModel = preload("res://src/ui/settings_model.gd")

const FORMAT = "realmsworn-save"
const FORMAT_VERSION = 1
const CODE_PREFIX = "RWSAVE1."
const MAX_BYTES = 32 * 1024 * 1024      # biggest file or unpacked code read() accepts
const CODE_WARN_CHARS = 400000         # codes longer than this are hard to paste on phones: suggest the file
const PARTS = {"profile": "", "run": "_run", "matches": "_matches", "runs": "_runs"}
const DEVICE_TABS = ["display", "sound", "accessibility", "controls", "updates"]
const BACKUP_DIR = "import_backups"
const KEEP_BACKUPS = 5
const RUN_STATUSES = ["map", "combat", "reward", "shop", "healer", "event", "defeated", "won", "lost", "trader"]
# Profile parts the game reads as dictionaries or lists: a save where they are anything else is damaged.
# Other keys are allowed (a newer game may add parts).
const PROFILE_DICTS = ["adventures", "champions", "relics", "loadouts", "relic_builds", "forged", "settings", "currencies",
	"constellations", "active_constellation", "duplicates", "heat", "journeys", "modes", "relic_ranks", "secrets",
	"signature_off", "tournament", "tutorials", "goals", "marks", "cosmetics", "vault", "prestige", "treasure_levels", "treasure_pick",
	"level_currencies", "gilded", "rivals", "dark", "expeditions", "stronghold", "bounties", "intro", "echoes_beaten", "boss_meets", "road_extras", "teams", "personal_goals", "lairs"]
const PROFILE_LISTS = ["treasury", "new_champions", "unlock_kept", "seen_stops", "grudges", "grudge_trophies", "echoes", "favourites"]

# ---------- export ----------
# Everything saved for one profile, ready for to_text()/to_code(). Returns {} when the profile has no save.
static func bundle(saves, profile_id, game_version = "", packs = [], now = -1) -> Dictionary:
	var profile = saves.load_profile(profile_id)
	if profile == null:
		return {}
	var out = {"format": FORMAT, "format_version": FORMAT_VERSION, "game_version": str(game_version),
		"exported_at": now if now >= 0 else int(Time.get_unix_time_from_system()), "profile_id": str(profile_id),
		"sandbox": bool(profile.get("sandbox", false)), "packs": Array(packs), "profile": profile,
		"run": saves.load_run(profile_id)}
	for part in ["matches", "runs"]:
		out[part] = _read_part(saves, profile_id, part)
	return out

static func _read_part(saves, profile_id, part) -> Variant:
	var path = saves._path(profile_id + PARTS[part])
	var data = saves._read(path)
	if data == null:
		data = saves._read(path + ".bak")
	return data

static func to_text(b) -> String:
	return JSON.stringify(b, "  ")

static func to_code(b) -> String:
	var raw = JSON.stringify(b).to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP)
	return CODE_PREFIX + Marshalls.raw_to_base64(raw)

# A file name such as realmsworn-save-2026-12-06.json (sandbox saves say so).
static func file_name(b, now = -1) -> String:
	var t = Time.get_datetime_dict_from_unix_time(now if now >= 0 else int(b.get("exported_at", 0)))
	return "realmsworn-%s-%04d-%02d-%02d.json" % ["sandbox" if b.get("sandbox", false) else "save", t["year"], t["month"], t["day"]]

static func write_file(path, text) -> String:
	var f = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return "Could not write %s (%s)." % [path, error_string(FileAccess.get_open_error())]
	f.store_string(text)
	f.close()
	return ""

# ---------- import: reading and checking ----------
# Reads a file's text or a pasted code. Returns {"ok": true, "bundle": ...} or {"ok": false, "error": text}.
static func read(text) -> Dictionary:
	if typeof(text) != TYPE_STRING:
		return _fail("That is not a Realmsworn save.")
	var body = text.strip_edges()
	if body.length() > MAX_BYTES:
		return _fail("That file is too big to be a Realmsworn save.")
	if body.begins_with(CODE_PREFIX):
		body = _unpack_code(body.trim_prefix(CODE_PREFIX))
		if body == "":
			return _fail("The code is damaged or incomplete. Copy the whole code again (it is long).")
	elif body == "":
		return _fail("Nothing to import: the file or code is empty.")
	var json = JSON.new()
	if json.parse(body) != OK:
		return _fail("That is not a Realmsworn save (it is not readable save data, or it was cut short).")
	return check(json.data)

static func _unpack_code(b64) -> String:
	var clean = ""
	for part in b64.split("\n"):   # codes pasted from chat apps may wrap or gain spaces
		clean += part.strip_edges().replace(" ", "")
	if clean == "" or clean.length() > MAX_BYTES or clean.length() % 4 != 0:
		return ""
	var b64_chars = RegEx.create_from_string("^[A-Za-z0-9+/]+={0,2}$")
	if b64_chars.search(clean) == null:
		return ""
	var raw = Marshalls.base64_to_raw(clean)
	if raw.is_empty():
		return ""
	var unpacked = raw.decompress_dynamic(MAX_BYTES, FileAccess.COMPRESSION_GZIP)
	if unpacked.is_empty():
		return ""
	return unpacked.get_string_from_utf8()

static func _fail(text) -> Dictionary:
	return {"ok": false, "error": text}

static func _num(v) -> bool:
	return typeof(v) in [TYPE_INT, TYPE_FLOAT]

# Checks a parsed export. On success the bundle's parts are cleaned up (whole numbers back to ints, the profile
# migrated to this game's save version) and ready for apply().
static func check(data) -> Dictionary:
	if typeof(data) != TYPE_DICTIONARY or data.get("format") != FORMAT:
		return _fail("That is not a Realmsworn save.")
	if not _num(data.get("format_version")) or int(data["format_version"]) < 1:
		return _fail("That save file is damaged (no format version).")
	if int(data["format_version"]) > FORMAT_VERSION:
		return _fail("That save comes from a newer Realmsworn (%s). Update this copy of the game first." % str(data.get("game_version", "?")))
	var saves = SaveSystem.new("user://")
	var profile = data.get("profile")
	if typeof(profile) != TYPE_DICTIONARY or not _num(profile.get("save_version")):
		return _fail("That save file is damaged (it has no profile).")
	if int(profile["save_version"]) > SaveSystem.VERSION:
		return _fail("That save comes from a newer Realmsworn (%s). Update this copy of the game first." % str(data.get("game_version", "?")))
	for key in PROFILE_DICTS:
		if profile.has(key) and typeof(profile[key]) != TYPE_DICTIONARY:
			return _fail("That save file is damaged (its %s are unreadable)." % key.replace("_", " "))
	for key in ["wins", "losses"]:
		if profile.has(key) and not _num(profile[key]):
			return _fail("That save file is damaged (its %s are unreadable)." % key)
	if profile.has("adventures") and typeof(profile["adventures"].get("completed", {})) != TYPE_DICTIONARY:
		return _fail("That save file is damaged (its adventure records are unreadable).")
	for key in PROFILE_LISTS:
		if profile.has(key) and typeof(profile[key]) != TYPE_ARRAY:
			return _fail("That save file is damaged (its %s is unreadable)." % key)
	for id in profile.get("champions", {}):
		if typeof(profile["champions"][id]) != TYPE_DICTIONARY:
			return _fail("That save file is damaged (champion %s is unreadable)." % str(id))
	for id in profile.get("currencies", {}):
		if not _num(profile["currencies"][id]):
			return _fail("That save file is damaged (currency %s is unreadable)." % str(id))
	profile = saves.migrate(saves._ints(profile))
	if profile == null:
		return _fail("That save file is damaged (its profile could not be read).")
	var run = data.get("run")
	if run != null:
		var bad = _run_problem(run)
		if bad != "":
			return _fail("The adventure in that save is damaged (%s). Nothing was imported." % bad)
		run = saves._ints(run)
		# A battle's kept cards and powers (src/save/battle_freeze.gd) are never taken from a file: the battle replays
		# on this game's content and keeps that from then on.
		if typeof(run.get("combat")) == TYPE_DICTIONARY:
			run["combat"].erase("content")
	var out = {"format": FORMAT, "format_version": FORMAT_VERSION, "game_version": str(data.get("game_version", "")),
		"exported_at": int(data.get("exported_at", 0)) if _num(data.get("exported_at")) else 0,
		"profile_id": str(data.get("profile_id", "default")), "sandbox": bool(profile.get("sandbox", false)) or data.get("sandbox") == true,
		"packs": [], "profile": profile, "run": run}
	var packs = data.get("packs") if typeof(data.get("packs")) == TYPE_ARRAY else []
	for p in packs:
		if typeof(p) == TYPE_STRING:
			out["packs"].append(p)
	for part in ["matches", "runs"]:
		var v = data.get(part)
		if v == null:
			out[part] = null
			continue
		if typeof(v) != TYPE_DICTIONARY or typeof(v.get(part)) != TYPE_ARRAY or not _num(v.get("save_version")):
			return _fail("The %s in that save are damaged. Nothing was imported." % ("match history" if part == "matches" else "run history"))
		for entry in v[part]:
			if typeof(entry) != TYPE_DICTIONARY:
				return _fail("The %s in that save are damaged. Nothing was imported." % ("match history" if part == "matches" else "run history"))
		out[part] = saves._ints(v)
	return {"ok": true, "bundle": out}

static func _run_problem(run) -> String:
	if typeof(run) != TYPE_DICTIONARY:
		return "not readable"
	if not _num(run.get("save_version")) or int(run["save_version"]) > SaveSystem.RUN_VERSION:
		return "made by a newer game"
	if typeof(run.get("adventure")) != TYPE_STRING:
		return "no adventure"
	if not str(run.get("status", "")) in RUN_STATUSES:
		return "unknown status"
	for key in ["deck", "powers", "relics"]:
		if run.has(key):
			if typeof(run[key]) != TYPE_ARRAY:
				return "bad " + key
			for id in run[key]:
				if typeof(id) != TYPE_STRING:
					return "bad " + key
	for key in ["combat", "map_nodes"]:
		if run.has(key) and not typeof(run[key]) in [TYPE_DICTIONARY, TYPE_ARRAY, TYPE_NIL]:
			return "bad " + key
	return ""

# What the player sees before they confirm: {"champions" (with any XP), "adventures_won", "wins", "losses" (battles),
# "run" (adventure id or ""), "exported_at", "game_version", "sandbox", "packs"}.
static func summary(b) -> Dictionary:
	var p = b.get("profile", {})
	var run = b.get("run")
	var played = 0
	for id in p.get("champions", {}):
		var c = p["champions"][id]
		if typeof(c) == TYPE_DICTIONARY and _num(c.get("xp")) and c["xp"] > 0:
			played += 1
	return {"champions": played, "adventures_won": int(p.get("adventures", {}).get("won", 0)),
		"wins": int(p.get("wins", 0)), "losses": int(p.get("losses", 0)),
		"run": str(run.get("adventure", "")) if typeof(run) == TYPE_DICTIONARY else "",
		"exported_at": int(b.get("exported_at", 0)), "game_version": str(b.get("game_version", "")),
		"sandbox": bool(b.get("sandbox", false)), "packs": b.get("packs", [])}

# Pack ids the save used that `have` (this device's enabled packs) lacks.
static func missing_packs(b, have) -> Array:
	var out = []
	for p in b.get("packs", []):
		if not have.has(p):
			out.append(p)
	return out

# ---------- import: writing ----------
# Replaces this device's profile `profile_id` with the checked bundle. Returns {"ok", "backup" (folder), "error"}.
static func apply(saves, profile_id, b, keep_device_settings = true, now = -1) -> Dictionary:
	if b.get("sandbox", false) and profile_id != "sandbox":
		return _fail("That is a sandbox save. Open the sandbox first, then import it there.")
	var t = now if now >= 0 else int(Time.get_unix_time_from_system())
	var backup = backup_current(saves, profile_id, t)
	if backup == "":
		return _fail("Could not back up this device's progress, so nothing was imported.")
	var profile = b["profile"].duplicate(true)
	var mine = saves.load_profile(profile_id)
	if keep_device_settings and mine != null:
		var keep = mine.get("settings", {})
		var settings = profile.get("settings", {})
		for tab in DEVICE_TABS:
			for key in SettingsModel.TAB_KEYS.get(tab, []):
				if keep.has(key):
					settings[key] = keep[key]
				else:
					settings.erase(key)
		profile["settings"] = settings
	if profile_id == "sandbox":
		profile["sandbox"] = true
	profile["imported"] = {"at": t, "from_version": b.get("game_version", ""), "exported_at": b.get("exported_at", 0)}
	if not saves.save(profile_id, profile):
		restore(saves, profile_id, backup)
		return _fail("Could not write the imported save; your progress was put back.")
	if b.get("run") != null:
		saves.save_run(profile_id, b["run"])
	else:
		saves.delete_run(profile_id)
	for part in ["matches", "runs"]:
		if b.get(part) != null:
			saves.save(profile_id + PARTS[part], b[part])
		else:
			_remove(saves._path(profile_id + PARTS[part]))
	_prune(saves, profile_id)
	return {"ok": true, "backup": backup}

static func _remove(path):
	for p in [path, path + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)

static func backups_root(saves) -> String:
	return saves.root.path_join(BACKUP_DIR)

# Copies every saved file of the profile (and their .bak copies) into a new backup folder. Returns its path ("" on failure).
static func backup_current(saves, profile_id, now) -> String:
	var base = backups_root(saves).path_join("%s_%d" % [str(profile_id).validate_filename(), now])
	var dir = base
	var n = 2
	while DirAccess.dir_exists_absolute(dir):
		dir = "%s_%d" % [base, n]
		n += 1
	if DirAccess.make_dir_recursive_absolute(dir) != OK:
		return ""
	for part in PARTS:
		var path = saves._path(profile_id + PARTS[part])
		for p in [path, path + ".bak"]:
			if FileAccess.file_exists(p) and DirAccess.copy_absolute(p, dir.path_join(p.get_file())) != OK:
				return ""
	return dir

# Backup folders of this profile, newest first.
static func backups(saves, profile_id) -> Array:
	var root = backups_root(saves)
	var prefix = str(profile_id).validate_filename() + "_"
	var found = []
	if not DirAccess.dir_exists_absolute(root):
		return found
	for d in DirAccess.get_directories_at(root):
		var rest = d.trim_prefix(prefix)
		if d.begins_with(prefix) and rest.get_slice("_", 0).is_valid_int():
			found.append([int(rest.get_slice("_", 0)), int(rest.get_slice("_", 1)) if rest.contains("_") else 0, root.path_join(d)])
	found.sort_custom(func(a, b): return a[0] > b[0] or (a[0] == b[0] and a[1] > b[1]))
	return found.map(func(x): return x[2])

# When a backup folder was made (Unix seconds), from its name <profile>_<time>[_n].
static func backup_time(dir, profile_id) -> int:
	return int(dir.get_file().trim_prefix(str(profile_id).validate_filename() + "_").get_slice("_", 0))

# Puts a backup folder's files back in place of the profile's files, then deletes the folder.
static func restore(saves, profile_id, dir) -> bool:
	if not DirAccess.dir_exists_absolute(dir):
		return false
	var files = DirAccess.get_files_at(dir)
	for part in PARTS:
		var path = saves._path(profile_id + PARTS[part])
		for p in [path, path + ".bak"]:
			if files.has(p.get_file()):
				if DirAccess.copy_absolute(dir.path_join(p.get_file()), p) != OK:
					return false
			elif FileAccess.file_exists(p):
				DirAccess.remove_absolute(p)
	_remove_dir(dir)
	return true

static func _prune(saves, profile_id):
	var all = backups(saves, profile_id)
	for i in range(KEEP_BACKUPS, all.size()):
		_remove_dir(all[i])

static func _remove_dir(dir):
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))
	DirAccess.remove_absolute(dir)
