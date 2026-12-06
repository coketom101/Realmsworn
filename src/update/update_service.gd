extends Node
# The network and timing half of in-game updates (rules and file work: src/update/updater.gd). main.gd keeps one
# (main.updater) for the whole session so a download carries on while the player moves between screens; the main
# menu's update panel and Settings > Updates show it (menu_screens.update_box).
#
# phase: "idle", "checking", "downloading", "unpacking", "ready" (Windows: restart to update; Android: install),
# "error". Every change emits `changed`. Nothing here runs unless asked: start-up calls startup() and the main menu
# calls auto_check() each time it opens; both only check when Updater.should_auto_check says so, and such a check
# is quiet(): it shows nothing while it runs and says nothing when it fails (the game is offline-first).
signal changed

const Updater = preload("res://src/update/updater.gd")

var version = ""          # the running game's version
var kind = "none"         # Updater.install_kind()
var phase = "idle"
var message = ""          # what the panel says under the title (result of the last step)
var notice = ""           # the outcome of an update installed before this start ("Updated to ..."), until dismissed
var release = {}          # the release being downloaded/installed
var file_path = ""        # the verified download (APK) or the unpacked exe (Windows)
var unpack_progress = 0.0
var install_dir = ""      # Windows: the game folder
var proxy = []            # tools only: [host, port] for HTTPS through a proxy (tools/update_check.gd)
var tls_options = null    # tools only: TLSOptions with an extra trusted certificate

var _http: HTTPRequest = null
var _sums = {}
var _asset = ""
var _thread: Thread = null
var _unpack_result = {}
var _manual = false
var _last_try = -1000000.0    # when the last automatic check was started (unix time)
const RETRY_SECONDS = 60.0    # an automatic check that failed (offline) is not tried again sooner than this

func _init(game_version = "", build_kind = ""):
	version = game_version
	kind = build_kind if build_kind != "" else Updater.install_kind()
	install_dir = OS.get_executable_path().get_base_dir()

# Start-up: tidy up after an update, pick up its result, and check if it is time.
func startup(auto_check_on):
	var st = Updater.load_state()
	if Updater.compare_versions(st.get("seen_version", version), version) != 0:
		Updater.remove_tree("user://updates")   # Android: the APK that was just installed
	if str(st.get("result", "")) != "":
		notice = str(st["result"])
		st.erase("result")
		st.erase("result_ok")
	st.erase("installing")
	st["seen_version"] = version
	Updater.save_state(st)
	# Windows: the unpacked update and the replaced files go once the applier has surely closed. A download that
	# was never installed goes too (it is fetched again when wanted).
	if kind == "windows_zip" and DirAccess.dir_exists_absolute(Updater.stage_root(install_dir)):
		get_tree().create_timer(10.0).timeout.connect(func():
			if phase == "idle" or phase == "error":
				Updater.remove_tree(Updater.stage_root(install_dir)))
	if not auto_check(auto_check_on) and notice != "":
		changed.emit()

# Is an automatic check due now? Only while nothing else is going on, and not right after one that failed.
func auto_check_due(auto_check_on, now) -> bool:
	if phase != "idle" or float(now) - _last_try < RETRY_SECONDS:
		return false
	return Updater.should_auto_check(state(), now, auto_check_on, kind)

# Start-up and every opening of the main menu: checks without a word when one is due. True when a check started.
func auto_check(auto_check_on) -> bool:
	var now = Time.get_unix_time_from_system()
	if not is_inside_tree() or not auto_check_due(auto_check_on, now):
		return false
	_last_try = now
	return check(false)

# An automatic check is running: the main menu shows nothing for it (only what it finds).
func quiet() -> bool:
	return phase == "checking" and not _manual

func busy() -> bool:
	return phase in ["checking", "downloading", "unpacking"]

func state() -> Dictionary:
	return Updater.load_state()

# The newer release to offer ({} = none). `include_skipped` for Settings, where a skipped version still shows.
func offer(include_skipped = false) -> Dictionary:
	return Updater.offer(state(), version, include_skipped)

func skip(v):
	var st = state()
	st["skipped"] = str(v)
	Updater.save_state(st)
	_to("idle", "")

# ---------- 1. check ----------
func check(manual = true) -> bool:
	if busy():
		return true
	if kind == "store":
		_to("idle", "This copy came from the Microsoft Store, which installs updates for you.")
		return false
	_manual = manual
	if not _request(Updater.API_LATEST, "", _on_checked):
		_to("error" if manual else "idle", "Could not start the update check." if manual else "")
		return false
	_to("checking", "Checking for a new version...")
	return true

func _on_checked(result, code, _headers, body):
	_drop_http()
	var st = state()
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		if code == 404 and result == HTTPRequest.RESULT_SUCCESS:
			st["last_check"] = Time.get_unix_time_from_system()   # no release yet
			Updater.save_state(st)
		_to("error" if _manual else "idle", _why(result, code) if _manual else "")
		return
	var rel = Updater.parse_release(JSON.parse_string(body.get_string_from_utf8()))
	st["last_check"] = Time.get_unix_time_from_system()
	if not rel.is_empty():
		st["latest"] = rel
	Updater.save_state(st)
	if rel.is_empty() or not Updater.is_newer(rel["version"], version):
		_to("idle", "You have the newest version (Realmsworn %s)." % version if _manual else "")
	elif not Updater.can_install(kind):
		_to("idle", "Realmsworn %s is out. Get it from the releases page." % rel["version"])
	elif Updater.asset_name(rel, kind) == "":
		_to("idle", "Realmsworn %s is out, but its download for this device is not up yet. Try again later." % rel["version"])
	else:
		_to("idle", "")

# ---------- 2. download ----------
func download() -> bool:
	if busy():
		return true
	release = offer(true)
	_asset = Updater.asset_name(release, kind) if not release.is_empty() else ""
	if _asset == "" or not Updater.can_install(kind):
		_to("error", "There is no update to download for this copy of the game.")
		return false
	if kind == "windows_zip" and not Updater.folder_writable(install_dir):
		_to("error", "The game folder (%s) can't be changed by the game. Download the new version from the releases page instead, or move the game to a folder of your own." % install_dir)
		return false
	var sums_url = str(release["assets"].get(Updater.SUMS_FILE, {}).get("url", ""))
	if sums_url == "":
		_to("error", "This release has no checksum list, so the game won't install it by itself. Download it from the releases page instead.")
		return false
	if not _request(sums_url, "", _on_sums):
		_to("error", "The download could not start.")
		return false
	_to("downloading", "Downloading Realmsworn %s..." % release["version"])
	return true

func _download_folder() -> String:
	return Updater.stage_root(install_dir).path_join("download") if kind == "windows_zip" else "user://updates"

func _on_sums(result, code, _headers, body):
	_drop_http()
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_to("error", _why(result, code))
		return
	_sums = Updater.parse_sums(body.get_string_from_utf8())
	if not _sums.has(_asset):
		_to("error", "The release's checksum list does not name %s, so it was not downloaded." % _asset)
		return
	var folder = _download_folder()
	DirAccess.make_dir_recursive_absolute(folder)
	file_path = folder.path_join(_asset)
	if FileAccess.file_exists(file_path) and Updater.verify(file_path, _asset, _sums, int(release["assets"][_asset]["size"]))["ok"]:
		_downloaded()   # already here from an earlier try
		return
	if not _request(str(release["assets"][_asset]["url"]), file_path + ".part", _on_file):
		_to("error", "The download could not start.")

func _on_file(result, code, _headers, _body):
	_drop_http()
	var part = file_path + ".part"
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		DirAccess.remove_absolute(part)
		_to("error", _why(result, code))
		return
	var ok = Updater.verify(part, _asset, _sums, int(release["assets"][_asset]["size"]))
	if not ok["ok"]:
		DirAccess.remove_absolute(part)
		_to("error", ok["error"])
		return
	DirAccess.remove_absolute(file_path)
	DirAccess.rename_absolute(part, file_path)
	_downloaded()

func _downloaded():
	if kind == "android":
		_to("ready", "Realmsworn %s is downloaded and checked." % release["version"])
		return
	# Windows: unpack on a thread (a few hundred MB), then offer the restart.
	unpack_progress = 0.0
	_to("unpacking", "Unpacking Realmsworn %s..." % release["version"])
	_thread = Thread.new()
	_thread.start(_unpack.bind(file_path, Updater.stage_root(install_dir).path_join("new")))

func _unpack(zip_path, dest):
	var done = Updater.extract_zip(zip_path, dest, func(p): unpack_progress = p)
	if done["ok"]:
		var why = Updater.check_unpacked(done["files"])
		if why != "":
			done = {"ok": false, "error": why}
		else:
			done["exe"] = dest.path_join(Updater.game_exe(done["files"]))
	_unpack_result = done

func _process(_delta):
	if _thread != null and not _thread.is_alive():
		_thread.wait_to_finish()
		_thread = null
		var done = _unpack_result
		DirAccess.remove_absolute(file_path)   # the zip is not needed once unpacked
		if done.get("ok", false):
			file_path = str(done["exe"])
			_to("ready", "Realmsworn %s is ready. The game closes, updates and opens again (a few seconds)." % release["version"])
		else:
			Updater.remove_tree(Updater.stage_root(install_dir).path_join("new"))
			_to("error", str(done.get("error", "The update could not be unpacked.")))

# 0..1 for the progress bar (-1 = unknown).
func progress() -> float:
	if phase == "unpacking":
		return unpack_progress
	if phase != "downloading" or _http == null:
		return -1.0
	var total = _http.get_body_size()
	if total <= 0 and not release.is_empty() and _asset != "":
		total = int(release["assets"][_asset]["size"])
	return clamp(float(_http.get_downloaded_bytes()) / total, 0.0, 1.0) if total > 0 else -1.0

func status_text() -> String:
	if phase == "downloading" and _http != null and _http.download_file != "":
		var total = int(release["assets"][_asset]["size"]) if _asset != "" else 0
		return "Downloading Realmsworn %s: %d of %d MB" % [release["version"], int(_http.get_downloaded_bytes() / 1000000.0), max(1, int(round(total / 1000000.0)))]
	if phase == "unpacking":
		return "Unpacking Realmsworn %s: %d%%" % [release["version"], int(unpack_progress * 100)]
	return message

# ---------- 3. install ----------
func install() -> bool:
	if phase != "ready" or file_path == "":
		return false
	match kind:
		"windows_zip":
			var pid = OS.create_process(file_path, Updater.apply_args(install_dir, OS.get_process_id()))
			if pid <= 0:
				_to("error", "The new version could not be started. Download it from the releases page instead.")
				return false
			var st = state()
			st["installing"] = release["version"]
			Updater.save_state(st)
			get_tree().quit()
			return true
		"android":
			var err = OS.shell_open(ProjectSettings.globalize_path(file_path))
			if err != OK:
				_to("error", "Android's installer could not be opened (error %d)." % err)
				return false
			_to("ready", "Tap Install in Android's window. If Android asks first, allow Realmsworn to install apps, come back and tap Install again. Your saves stay.")
			return true
	return false

func cancel():
	if _http != null:
		_http.cancel_request()
	_drop_http()
	if file_path != "":
		DirAccess.remove_absolute(file_path + ".part")
	_to("idle", "")

# ---------- helpers ----------
func _request(url, to_file, done) -> bool:
	_drop_http()
	_http = HTTPRequest.new()
	_http.use_threads = true
	_http.max_redirects = 10          # release downloads redirect to GitHub's file host
	_http.timeout = 30.0 if to_file == "" else 0.0
	_http.download_chunk_size = 262144
	if to_file != "":
		_http.download_file = to_file
	if proxy.size() == 2:
		_http.set_https_proxy(str(proxy[0]), int(proxy[1]))
	if tls_options != null:
		_http.set_tls_options(tls_options)
	add_child(_http)
	_http.request_completed.connect(done)
	var headers = PackedStringArray(["User-Agent: Realmsworn-updater/" + version, "Accept: application/vnd.github+json"])
	if _http.request(url, headers) != OK:
		_drop_http()
		return false
	return true

func _drop_http():
	if _http != null:
		_http.queue_free()
		_http = null

func _to(p, text):
	phase = p
	message = text
	changed.emit()

func _exit_tree():
	if _thread != null:
		_thread.wait_to_finish()

static func _why(result, code) -> String:
	match result:
		HTTPRequest.RESULT_CANT_RESOLVE, HTTPRequest.RESULT_CANT_CONNECT, HTTPRequest.RESULT_CONNECTION_ERROR, HTTPRequest.RESULT_TLS_HANDSHAKE_ERROR, HTTPRequest.RESULT_NO_RESPONSE:
			return "No connection to GitHub. The game works offline; try again when you are online."
		HTTPRequest.RESULT_DOWNLOAD_FILE_CANT_OPEN, HTTPRequest.RESULT_DOWNLOAD_FILE_WRITE_ERROR:
			return "Could not save the download (is the disk full?)."
		HTTPRequest.RESULT_TIMEOUT:
			return "GitHub took too long to answer. Try again."
	if result == HTTPRequest.RESULT_SUCCESS and code == 403:
		return "GitHub is limiting checks from this connection for now. Try again in an hour."
	return "The update failed (%s). Try again later." % ("HTTP %d" % code if result == HTTPRequest.RESULT_SUCCESS else "error %d" % result)
