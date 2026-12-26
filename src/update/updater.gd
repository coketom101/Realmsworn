extends RefCounted
# In-game updates (2026-12-06, Thomas: "a updater on pc and phones ... to stop needing to download the newest version
# from GitHub"). Pure rules and file work, no UI and no network (tested); src/update/update_service.gd does the
# downloads and src/ui/menu_screens.gd shows the offer.
#
# How an update goes:
#   1. Check: GET the public GitHub API's latest release of coketom101/Realmsworn (no account, no key; drafts and
#      pre-releases are never offered). Its tag "v0.39" is compared with main.VERSION. This happens when the game
#      starts and whenever the main menu opens, at most every CHECK_MINUTES, only in exported Windows-zip and
#      Android builds, and only when the "update_check" setting is on. (0.39 checked at start-up at most every 6
#      hours: Thomas started 0.39 two hours after its first check, 0.40 was out, and the menu offered nothing.
#      A phone also keeps the game open for days without a new start, so the menu asks too.) No connection = no
#      offer, nothing else changes: the game is fully offline.
#   2. Download the asset for this build (realmsworn-<v>-windows.zip or realmsworn-<v>-android.apk) and the release's
#      SHA256SUMS.txt (written by .github/workflows/release.yml). The file is only used when its size and SHA-256
#      match those listed for it.
#   3a. Windows (zip build): the zip is unpacked into <game folder>/_update/new (same disk, so files move instantly),
#      the NEW Realmsworn.exe is started from there with `--headless -- --apply-update <game folder> <old pid>`
#      and this game quits. The new exe (main._ready -> run_apply) waits for the old one to close, moves each new
#      file over the old one (the old one goes to _update/previous; everything is put back if any step fails), then
#      starts <game folder>/Realmsworn.exe and quits. The next start removes _update/. Files only in the old folder,
#      such as pictures the player dropped into art/, stay (except old .jpg pictures that a new .webp of the same
#      name replaces: drop_replaced_art). No script or PowerShell is involved, and the files never
#      pass through a browser. Keep the --apply-update arguments the same in every version: the version being
#      installed is the one that runs them.
#   3b. Android: the APK is saved in the app's own storage and handed to the system installer (OS.shell_open on an
#      absolute path goes through Godot's FileProvider; the preset adds REQUEST_INSTALL_PACKAGES). Android always
#      asks the player to confirm, and the first time to allow "Install unknown apps" for Realmsworn. Same package id
#      and signing key, so it installs over the old app and keeps the saves. The phone card art download
#      (src/content/art_pack.gd) then offers the new pictures when they changed.
#   3c. Microsoft Store builds update through the Store: no check, no offer (install_kind "store"). Builds run from
#      the editor, Linux builds and tools: "none" (a manual check still says whether a newer version exists).
const ZipIndex = preload("res://src/update/zip_index.gd")
const OWNER_REPO = "coketom101/Realmsworn"
const API_LATEST = "https://api.github.com/repos/" + OWNER_REPO + "/releases/latest"
const RELEASES_PAGE = "https://github.com/" + OWNER_REPO + "/releases"
const SUMS_FILE = "SHA256SUMS.txt"
const CHECK_MINUTES = 10   # GitHub allows 60 calls an hour per address without an account: this is 6 at most
const APPLY_ARG = "--apply-update"
const DONE_ARG = "--update-done"
const NO_RESTART_ARG = "--no-restart"   # CI (build-windows.yml): apply, but don't start the game afterwards
const STAGE_DIR = "_update"          # inside the game folder (Windows zip builds)
const STORE_MARKER = "STORE_BUILD"   # written into the MSIX layout by tools/windows/msix/make_msix_layout.py
const CHUNK = 1 << 20
const WAIT_SECONDS = 60              # how long the applier waits for the old game to close

static var state_path = "user://update_state.json"   # tests point this elsewhere

# ---------- what kind of build this is ----------
# "windows_zip", "store", "android" or "none". The arguments are only for tests; the defaults read the running game.
static func install_kind(exe_path = null, os_name = null, editor = null, store_marker = null) -> String:
	var exe = OS.get_executable_path() if exe_path == null else str(exe_path)
	var os = OS.get_name() if os_name == null else str(os_name)
	var in_editor = OS.has_feature("editor") if editor == null else bool(editor)
	if in_editor:
		return "none"
	if os == "Android":
		return "android"
	if os == "Windows":
		var marker = FileAccess.file_exists(exe.get_base_dir().path_join(STORE_MARKER)) if store_marker == null else bool(store_marker)
		if marker or exe.replace("/", "\\").to_lower().contains("\\windowsapps\\"):
			return "store"
		return "windows_zip"
	return "none"

# Can this build install an update by itself?
static func can_install(kind) -> bool:
	return kind in ["windows_zip", "android"]

# ---------- versions ----------
static func version_parts(text) -> Array:
	var t = str(text).strip_edges().to_lower()
	if t.begins_with("v"):
		t = t.substr(1)
	var out = []
	for p in t.split("."):
		var digits = ""
		for ch in p:
			if ch >= "0" and ch <= "9":
				digits += ch
			else:
				break
		out.append(int(digits) if digits != "" else 0)
	return out

# -1, 0 or 1, like a <=> b ("0.38" < "0.38.1" < "0.39" < "0.100" < "1.0").
static func compare_versions(a, b) -> int:
	var pa = version_parts(a)
	var pb = version_parts(b)
	for i in max(pa.size(), pb.size()):
		var x = pa[i] if i < pa.size() else 0
		var y = pb[i] if i < pb.size() else 0
		if x != y:
			return -1 if x < y else 1
	return 0

static func is_newer(candidate, current) -> bool:
	return compare_versions(candidate, current) > 0

# ---------- the release ----------
# GitHub's release JSON -> {"version", "tag", "name", "notes", "page", "published", "assets": {name: {"url", "size"}}},
# or {} when it is not a usable release (draft, pre-release, no v-tag).
static func parse_release(data) -> Dictionary:
	if not (data is Dictionary):
		return {}
	if bool(data.get("draft", false)) or bool(data.get("prerelease", false)):
		return {}
	var tag = str(data.get("tag_name", ""))
	if not tag.begins_with("v") or version_parts(tag).is_empty():
		return {}
	var assets = {}
	for a in data.get("assets", []):
		if a is Dictionary and str(a.get("name", "")) != "":
			assets[str(a["name"])] = {"url": str(a.get("browser_download_url", "")), "size": int(a.get("size", 0))}
	return {"version": tag.substr(1), "tag": tag, "name": str(data.get("name", tag)),
		"notes": str(data.get("body", "")) if data.get("body") != null else "",
		"page": str(data.get("html_url", RELEASES_PAGE)), "published": str(data.get("published_at", "")),
		"assets": assets}

# The download for this kind of build, "" when the release has none.
static func asset_name(release, kind) -> String:
	var v = str(release.get("version", ""))
	var want = ""
	match kind:
		"windows_zip":
			want = "realmsworn-%s-windows.zip" % v
		"android":
			want = "realmsworn-%s-android.apk" % v
	return want if want != "" and release.get("assets", {}).has(want) else ""

# SHA256SUMS.txt ("<hash>  <file>" or "<hash> *<file>" lines) -> {file: lowercase hash}.
static func parse_sums(text) -> Dictionary:
	var out = {}
	for line in str(text).split("\n"):
		var l = line.strip_edges()
		if l == "" or l.begins_with("#"):
			continue
		var cut = l.find(" ")
		if cut != 64:
			continue
		var hash = l.left(64).to_lower()
		var file = l.substr(cut).strip_edges().trim_prefix("*")
		if hash.is_valid_hex_number() and file != "":
			out[file] = hash
	return out

# The release notes as a few short lines for the offer (Markdown headings, bullets and links tidied).
static func notes_preview(notes, max_lines = 8) -> String:
	# Release notes are written wrapped at about 118 characters; a line that is not a heading or a list item
	# carries on the one above it (2.1 showed "...and more of the new" and "look in battles." as two lines).
	var items = []
	var joinable = false
	for raw in str(notes).split("\n"):
		var l = raw.strip_edges()
		if l == "":
			joinable = false
			continue
		var heading = l.begins_with("#")
		var bullet = l.begins_with("- ") or l.begins_with("* ")
		if joinable and not heading and not bullet:
			items[-1] += " " + l
			continue
		while l.begins_with("#"):
			l = l.substr(1)
		l = l.strip_edges()
		if bullet:
			l = "• " + l.substr(2)
		items.append(l)
		joinable = not heading
	var lines = []
	var re = RegEx.create_from_string("\\[([^\\]]+)\\]\\([^)]+\\)")
	for item in items:
		var l = re.sub(item.replace("**", "").replace("`", ""), "$1", true)
		if l.length() > 160:
			l = l.left(157).strip_edges() + "…"
		lines.append(l)
		if lines.size() >= max_lines:
			if items.size() > max_lines:
				lines.append("…")
			break
	return "\n".join(lines)

# ---------- remembered state (user://update_state.json) ----------
# {"last_check": unix seconds, "latest": release dict, "skipped": "0.39", "result": text from the last install,
#  "installing": version being installed, "seen_version": the version that last started}
static func load_state() -> Dictionary:
	if not FileAccess.file_exists(state_path):
		return {}
	var data = JSON.parse_string(FileAccess.get_file_as_string(state_path))
	return data if data is Dictionary else {}

static func save_state(state) -> void:
	var f = FileAccess.open(state_path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(state, "\t"))
		f.close()

static func should_auto_check(state, now_unix, enabled, kind) -> bool:
	if not enabled or not can_install(kind):
		return false
	return float(now_unix) - float(state.get("last_check", 0)) >= CHECK_MINUTES * 60.0

# The release to offer from the state, or {} (none known, not newer, or skipped by the player).
static func offer(state, current_version, include_skipped = false) -> Dictionary:
	var rel = state.get("latest", {})
	if not (rel is Dictionary) or rel.is_empty() or not is_newer(rel.get("version", ""), current_version):
		return {}
	if not include_skipped and str(state.get("skipped", "")) == str(rel.get("version", "")):
		return {}
	return rel

# ---------- files ----------
static func sha256_file(path) -> String:
	var f = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	var ctx = HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	var left = f.get_length()
	while left > 0:
		var chunk = f.get_buffer(min(CHUNK, left))
		if chunk.is_empty():
			break
		ctx.update(chunk)
		left -= chunk.size()
	f.close()
	return ctx.finish().hex_encode()

# Is the file at `path` exactly the one the release lists? {"ok", "error"}.
static func verify(path, file_name, sums, size = 0) -> Dictionary:
	var want = str(sums.get(file_name, ""))
	if want == "":
		return {"ok": false, "error": "The release does not list a checksum for %s, so it was not used." % file_name}
	if not FileAccess.file_exists(path):
		return {"ok": false, "error": "The download is missing."}
	if size > 0:
		var f = FileAccess.open(path, FileAccess.READ)
		var got = f.get_length() if f != null else -1
		if f != null:
			f.close()
		if got != size:
			return {"ok": false, "error": "The download is incomplete (%d of %d bytes). Try again." % [max(got, 0), size]}
	if sha256_file(path) != want:
		return {"ok": false, "error": "The download does not match the release's checksum, so it was not used. Try again."}
	return {"ok": true, "error": ""}

# A zip entry's path inside the game folder ("" = skip it). Strips the zip's single top folder
# (realmsworn-<v>-windows/) and refuses absolute paths and "..".
static func entry_path(name, top) -> String:
	var n = str(name).replace("\\", "/")
	if top != "" and n.begins_with(top + "/"):
		n = n.substr(top.length() + 1)
	if n == "" or n.ends_with("/") or n.begins_with("/") or n.contains(":"):
		return ""
	for part in n.split("/"):
		if part == ".." or part == ".":
			return ""
	return n

# The single top folder all entries share ("" when there is none).
static func zip_top(files) -> String:
	var top = ""
	for f in files:
		var n = str(f).replace("\\", "/")
		var cut = n.find("/")
		if cut <= 0:
			return ""
		var first = n.left(cut)
		if top == "":
			top = first
		elif first != top:
			return ""
	return top

# Unpacks the Windows zip into `dest` (made empty first). `progress` (optional Callable) gets 0..1.
# {"ok", "error", "files": [relative paths]}. Safe to run on a thread.
static func extract_zip(zip_path, dest, progress = Callable()) -> Dictionary:
	var index = ZipIndex.new()
	var zip = null   # Godot's own reader, only for a zip the quick one can't read
	if not index.open(zip_path):
		index.close()
		index = null
		zip = ZIPReader.new()
		if zip.open(zip_path) != OK:
			return {"ok": false, "error": "The update file could not be opened."}
	remove_tree(dest)
	DirAccess.make_dir_recursive_absolute(dest)
	var names = index.names if index != null else zip.get_files()
	var top = zip_top(names)
	var done = []
	var made = {}   # folders that stand already
	var i = 0
	for name in names:
		i += 1
		var rel = entry_path(name, top)
		if rel == "":
			continue
		var out_path = dest.path_join(rel)
		var folder = out_path.get_base_dir()
		if not made.has(folder):
			made[folder] = true
			DirAccess.make_dir_recursive_absolute(folder)
		var data = index.read(name) if index != null else zip.read_file(name)
		if data == null:
			return {"ok": false, "error": "Could not unpack %s (the download is damaged). Try again." % rel}
		var f = FileAccess.open(out_path, FileAccess.WRITE)
		if f == null:
			return {"ok": false, "error": "Could not unpack %s (is the disk full?)." % rel}
		f.store_buffer(data)
		f.close()
		done.append(rel)
		if progress.is_valid() and i % 20 == 0:
			progress.call(float(i) / names.size())
	if progress.is_valid():
		progress.call(1.0)
	return {"ok": true, "error": "", "files": done}

# The game .exe in an unpacked update ("" when there is not exactly one).
static func game_exe(files) -> String:
	var exes = []
	for f in files:
		var n = str(f)
		if not n.contains("/") and n.to_lower().ends_with(".exe") and not n.to_lower().ends_with(".console.exe"):
			exes.append(n)
	return exes[0] if exes.size() == 1 else ""

# Is the unpacked update a whole game? "" when it is, else why not.
static func check_unpacked(files) -> String:
	var exe = game_exe(files)
	if exe == "":
		return "The update has no game program in it."
	if not files.has(exe.get_basename() + ".pck"):
		return "The update has no game data (%s) in it." % (exe.get_basename() + ".pck")
	return ""

static func list_files(root, rel = "") -> Array:
	var out = []
	var here = root.path_join(rel) if rel != "" else root
	for f in DirAccess.get_files_at(here):
		out.append(rel.path_join(f) if rel != "" else f)
	for d in DirAccess.get_directories_at(here):
		out.append_array(list_files(root, rel.path_join(d) if rel != "" else d))
	return out

static func remove_tree(path) -> void:
	if not DirAccess.dir_exists_absolute(path):
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
		return
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	for d in DirAccess.get_directories_at(path):
		remove_tree(path.path_join(d))
	DirAccess.remove_absolute(path)

# Can the game write in this folder? (A zip unpacked under Program Files can't be updated in place.)
static func folder_writable(path) -> bool:
	var probe = path.path_join(".realmsworn_write_test")
	var f = FileAccess.open(probe, FileAccess.WRITE)
	if f == null:
		return false
	f.close()
	DirAccess.remove_absolute(probe)
	return true

# ---------- putting the new files in place (runs in the NEW exe) ----------
# Moves every file of `stage` over `install` (same relative path). A replaced file goes to `backup` first. Files
# in `copy_only` (the running applier's own exe and pck, which can't be moved while open) are copied instead.
# Any failure puts everything back as it was. {"ok", "error", "moved": n}.
static func apply_files(stage, install, backup, copy_only = []) -> Dictionary:
	var files = list_files(stage)
	var done = []   # [rel, had_old]
	remove_tree(backup)
	for rel in files:
		var src = stage.path_join(rel)
		var dst = install.path_join(rel)
		var old = backup.path_join(rel)
		DirAccess.make_dir_recursive_absolute(dst.get_base_dir())
		var had_old = FileAccess.file_exists(dst)
		if had_old:
			DirAccess.make_dir_recursive_absolute(old.get_base_dir())
			if DirAccess.rename_absolute(dst, old) != OK:
				_roll_back(done, stage, install, backup, copy_only)
				return {"ok": false, "error": "%s is in use, so it could not be replaced. Close anything that has the game folder open and try again." % rel}
		var err = DirAccess.copy_absolute(src, dst) if copy_only.has(rel) else DirAccess.rename_absolute(src, dst)
		if err != OK:
			if had_old:
				DirAccess.rename_absolute(old, dst)
			_roll_back(done, stage, install, backup, copy_only)
			return {"ok": false, "error": "Could not put %s in place (error %d)." % [rel, err]}
		done.append([rel, had_old])
	return {"ok": true, "error": "", "moved": done.size(), "dropped": drop_replaced_art(files, install, backup)}

# Builds after 2.3 ship their pictures as .webp (tools/windows/pc_art.py); older builds left .jpg files under the
# same names, which ArtFolder would still find first. Once the new files are in, every art/.../<name>.jpg or .jpeg
# whose <name>.webp came with the update (and that the update doesn't ship itself) goes to `backup` like a replaced
# file, so it is removed with _update/ on the next start. Pictures under other names (the player's own) stay.
# A file that can't be moved stays where it is (the old picture still shows). Returns how many were moved.
static func drop_replaced_art(files, install, backup) -> int:
	var shipped = {}
	for rel in files:
		shipped[rel] = true
	var n = 0
	for rel in files:
		if not (rel.begins_with("art/") and rel.get_extension().to_lower() == "webp"):
			continue
		for ext in ["jpg", "jpeg", "JPG", "JPEG"]:
			var old_rel = rel.get_basename() + "." + ext
			var dst = install.path_join(old_rel)
			if shipped.has(old_rel) or not FileAccess.file_exists(dst):
				continue
			var old = backup.path_join(old_rel)
			DirAccess.make_dir_recursive_absolute(old.get_base_dir())
			if DirAccess.rename_absolute(dst, old) == OK:
				n += 1
	return n

static func _roll_back(done, stage, install, backup, copy_only):
	for i in range(done.size() - 1, -1, -1):
		var rel = done[i][0]
		var dst = install.path_join(rel)
		if copy_only.has(rel):
			DirAccess.remove_absolute(dst)
		else:
			DirAccess.rename_absolute(dst, stage.path_join(rel))
		if done[i][1]:
			DirAccess.rename_absolute(backup.path_join(rel), dst)

static func stage_root(install_dir) -> String:
	return str(install_dir).path_join(STAGE_DIR)

# The applier's arguments: [APPLY_ARG, game folder, old pid]. The pid only says "wait for the old game"; keep this
# shape in every version (the version being installed reads them).
static func apply_args(install_dir, pid) -> PackedStringArray:
	return PackedStringArray(["--headless", "--", APPLY_ARG, str(install_dir), str(pid)])

static func apply_wanted(args = null) -> bool:
	return Array(OS.get_cmdline_user_args() if args == null else args).has(APPLY_ARG)

# Waits (up to WAIT_SECONDS) until the old game has closed. Godot can only watch its own child processes, so this
# asks Windows instead: a running .exe can't be opened for writing, and once it can, the old game and every file it
# held are closed. Other systems open it at once (the applier only runs on Windows).
static func wait_until_closed(old_exe) -> bool:
	var waited = 0
	while waited < WAIT_SECONDS * 1000:
		if not FileAccess.file_exists(old_exe):
			return true
		var f = FileAccess.open(old_exe, FileAccess.READ_WRITE)
		if f != null:
			f.close()
			OS.delay_msec(300)   # a moment for the system to let go of the rest
			return true
		OS.delay_msec(250)
		waited += 250
	return false

# The applier itself (main._ready calls this first, before any content loads). Returns the exit code.
# `exe_path` is the running (new) exe inside <game folder>/_update/new; tests pass their own and launch = false.
# Writes the outcome to the update state, so the restarted game can say what happened.
static func run_apply(args, version, exe_path = "", launch = true) -> int:
	var a = Array(args)
	var at = a.find(APPLY_ARG)
	if at < 0 or at + 1 >= a.size():
		return 2
	var install = str(a[at + 1])
	var pid = int(a[at + 2]) if at + 2 < a.size() else 0
	var exe = OS.get_executable_path() if exe_path == "" else str(exe_path)
	if pid > 0:
		wait_until_closed(install.path_join(exe.get_file()))
	var exe_name = exe.get_file()
	var done = apply_files(exe.get_base_dir(), install, stage_root(install).path_join("previous"),
		[exe_name, exe_name.get_basename() + ".pck"])
	var state = load_state()
	state["result"] = ("Updated to Realmsworn %s." % version) if done["ok"] else ("The update could not be installed, so the game is unchanged. " + str(done["error"]))
	state["result_ok"] = done["ok"]
	state.erase("installing")
	save_state(state)
	if launch and not a.has(NO_RESTART_ARG):
		OS.create_process(install.path_join(exe_name), PackedStringArray(["--", DONE_ARG]))
	return 0 if done["ok"] else 1
