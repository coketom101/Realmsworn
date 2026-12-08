extends Node
# Gets the PC card pictures (src/content/pc_art.gd) and keeps them in step with the game version. main.art_download
# is one of these on Windows zip builds (src/ui/art_download.gd on phones); it has the same face for the main menu:
# busy, installing, last_error, status_text(), progress(), cancel(), start(), install_file(), finished(ok, text).
# What start() does:
#   1. know what is there: the record's pictures ("outdated"), or a hash of every picture already in the art folder
#      ("unchecked": an older version shipped them in its zip, or the player unzipped the download by hand)
#   2. nothing to do: write the record. A few pictures new or changed: ask the release's art zip for just their bytes
#      (HTTP Range requests, PARALLEL at a time; each picture is checked against the index before it is written).
#      Nothing there yet, or most of it changed: download the whole zip and unpack it.
#   3. finish: remove pictures the old record had and this version doesn't, write the record.
# The hashing and unpacking run on a thread. Tests set `sync` and call the steps directly (no network in tests).
signal finished(ok: bool, message: String)

const PcArt = preload("res://src/content/pc_art.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")
const PARALLEL = 6
const RETRIES = 2
const RANGE_GAP = 65536      # neighbouring pictures closer than this in the zip come in one request

var pack = PcArt
var busy = false
var installing = false       # hashing or unpacking (no bytes moving)
var last_error = ""
var phase = ""               # "scan", "ranges", "zip", "unzip" or ""
var sync = false             # tests: run thread work inline
var proxy = []               # tools only: [host, port] for HTTPS through a proxy (as UpdateService)
var tls_options = null       # tools only: TLSOptions with an extra trusted certificate

var _dir = ""
var _want = {}
var _have = {}
var _queue = []              # ranges still to ask for
var _active = {}             # HTTPRequest -> range
var _tries = {}              # range "from" -> failed tries
var _range_total = 0
var _range_done = 0
var _zip_http: HTTPRequest = null
var _thread: Thread = null
var _thread_done: Callable
var _work = 0.0              # 0..1 from the thread
var _cancelled = false
var _fell_back = false

func temp_file() -> String:
	return PcArt.folder.path_join("pc_art_download.part")

func start(url = "") -> bool:
	if busy:
		return true
	if PcArt.url() == "" and url == "":
		last_error = "This build has no download address for its card art. Install it from a file instead."
		return false
	busy = true
	last_error = ""
	_cancelled = false
	_fell_back = false
	_dir = PcArt.target_dir()
	_want = PcArt.index_files()
	if _want.is_empty():
		_end(false, "This build's card art list is missing. Install the card art from a file instead.")
		return false
	match PcArt.status():
		"unchecked":
			_run("scan", func(): return PcArt.scan(_dir, _want, _set_work), _after_scan)
		"outdated":
			# trust the record for what it lists (a picture deleted since is fetched again: it no longer exists)
			var have = {}
			var rec = PcArt.record().get("files", {})
			for rel in rec:
				if FileAccess.file_exists(_dir.path_join(rel)):
					have[rel] = rec[rel]
			_after_scan(have)
		_:
			_start_zip(url)
	return true

# Offline install: the art zip from the release page, picked by the player.
func install_file(path) -> bool:
	if busy:
		return false
	busy = true
	last_error = ""
	_cancelled = false
	_dir = PcArt.target_dir()
	_want = PcArt.index_files()
	_unzip(str(path), false)
	return true

func cancel():
	_cancelled = true
	for http in _active.keys():
		http.cancel_request()
		http.queue_free()
	_active.clear()
	_queue.clear()
	if _zip_http != null:
		_zip_http.cancel_request()
		_zip_http.queue_free()
		_zip_http = null
		DirAccess.remove_absolute(temp_file())
	if _thread == null:
		_keep_progress()
		busy = false
		phase = ""

# ---------- 1. what is there ----------
func _set_work(x):
	_work = x

func _run(name, work: Callable, done: Callable):
	phase = name
	installing = true
	_work = 0.0
	if sync or not is_inside_tree():
		installing = false
		done.call(work.call())
		return
	_thread_done = done
	_thread = Thread.new()
	_thread.start(work)

func _process(_delta):
	if _thread != null and not _thread.is_alive():
		var result = _thread.wait_to_finish()
		_thread = null
		installing = false
		_thread_done.call(result)

func _after_scan(have: Dictionary):
	_have = have
	if _cancelled:
		_keep_progress()
		_end(false, "")
		return
	var plan = PcArt.fetch_plan(_have, _want)
	if plan["fetch"].is_empty():
		_done()
	elif plan["full"]:
		_start_zip()
	else:
		_start_ranges(plan["fetch"])

# ---------- 2a. only the new or changed pictures ----------
func _start_ranges(files: Array):
	phase = "ranges"
	_queue = PcArt.ranges(files, _want, RANGE_GAP)
	_range_total = 0
	for r in _queue:
		_range_total += r["to"] - r["from"] + 1
	_range_done = 0
	_tries = {}
	_pump()

func _pump():
	if not is_inside_tree():
		return
	while _active.size() < PARALLEL and not _queue.is_empty():
		var r = _queue.pop_front()
		var http = HTTPRequest.new()
		http.use_threads = true
		http.max_redirects = 10   # GitHub release downloads redirect to their file host; the Range header goes along
		# a server that ignores Range sends the whole zip: stop it early and fall back to the zip download
		http.body_size_limit = r["to"] - r["from"] + 1 + 4096
		_net(http)
		add_child(http)
		http.request_completed.connect(_on_range.bind(http, r))
		var err = http.request(PcArt.url(), PackedStringArray(["Range: bytes=%d-%d" % [r["from"], r["to"]]]))
		if err != OK:
			http.queue_free()
			_range_failed(r, "The download could not start (error %d)." % err)
			continue
		_active[http] = r
	if _active.is_empty() and _queue.is_empty() and phase == "ranges":
		_done()

func _net(http: HTTPRequest):
	if proxy.size() == 2:
		http.set_https_proxy(str(proxy[0]), int(proxy[1]))
	if tls_options != null:
		http.set_tls_options(tls_options)

func _on_range(result, code, _headers, body, http, r):
	_active.erase(http)
	http.queue_free()
	if _cancelled:
		return
	took_range(result, code, body, r)
	if phase == "ranges":
		_pump()

# One range answered: writes its pictures. Public for tests.
func took_range(result, code, body: PackedByteArray, r: Dictionary):
	var length = r["to"] - r["from"] + 1
	if result == HTTPRequest.RESULT_BODY_SIZE_LIMIT_EXCEEDED or (result == HTTPRequest.RESULT_SUCCESS and code == 200):
		_fall_back_to_zip()
		return
	if result != HTTPRequest.RESULT_SUCCESS or code != 206 or body.size() != length:
		_range_failed(r, _why(result, code))
		return
	for rel in r["files"]:
		var at = int(_want[rel][0]) - int(r["from"])
		var data = body.slice(at, at + int(_want[rel][1]))
		if PcArt.write_picture(_dir, rel, data, _want):
			_have[rel] = str(_want[rel][2])
	_range_done += length

func _range_failed(r, why):
	var key = r["from"]
	_tries[key] = int(_tries.get(key, 0)) + 1
	if _tries[key] <= RETRIES:
		_queue.append(r)
		return
	# give up on the rest: keep what came, say why; the next start fetches the rest
	_queue.clear()
	for http in _active.keys():
		http.cancel_request()
		http.queue_free()
	_active.clear()
	phase = ""
	_keep_progress()
	_end(false, why)

func _fall_back_to_zip():
	if _fell_back:
		return
	_fell_back = true
	for http in _active.keys():
		http.cancel_request()
		http.queue_free()
	_active.clear()
	_queue.clear()
	_keep_progress()
	_start_zip()

# ---------- 2b. the whole zip ----------
func _start_zip(url = ""):
	phase = "zip"
	if not is_inside_tree():
		_end(false, "The download could not start.")
		return
	if _zip_http != null:
		_zip_http.queue_free()
	_zip_http = HTTPRequest.new()
	_zip_http.download_file = temp_file()
	_zip_http.use_threads = true
	_zip_http.max_redirects = 10
	_zip_http.download_chunk_size = 262144
	_net(_zip_http)
	add_child(_zip_http)
	_zip_http.request_completed.connect(_on_zip)
	var err = _zip_http.request(url if url != "" else PcArt.url())
	if err != OK:
		_zip_http.queue_free()
		_zip_http = null
		_end(false, "The download could not start (error %d)." % err)

func _on_zip(result, code, _headers, _body):
	if _zip_http != null:
		_zip_http.queue_free()
		_zip_http = null
	if _cancelled:
		return
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		DirAccess.remove_absolute(temp_file())
		_end(false, _why(result, code))
		return
	_unzip(temp_file(), true)

func _unzip(path, downloaded):
	var dir = _dir
	var want = _want
	var work = func():
		if downloaded and PcArt.sha256_file(path) != str(PcArt.manifest().get("sha256", "")):
			return {"ok": false, "error": "The download was damaged (its check failed). Try again.", "files": {}}
		return PcArt.install_zip(path, dir, want, _set_work)
	_run("unzip", work, _after_unzip.bind(path, downloaded))

func _after_unzip(done, path, downloaded):
	if downloaded:
		DirAccess.remove_absolute(path)
	for rel in done["files"]:
		_have[rel] = done["files"][rel]
	if not done["ok"]:
		_keep_progress()
		_end(false, str(done["error"]))
	else:
		_done()

# ---------- 3. finish ----------
func _done():
	phase = ""
	var complete = PcArt.finish(_dir, _have, _want)
	ArtFolder.reset()
	if complete:
		_end(true, "Card art installed.")
	else:
		var left = PcArt.fetch_plan(_have, _want)["fetch"].size()
		_end(false, "%d card pictures did not arrive. Try again." % left)

# Writes the record for what arrived so far (a later start goes on from there).
func _keep_progress():
	if _dir != "" and not _want.is_empty() and not _have.is_empty():
		PcArt.finish(_dir, _have, _want)
		ArtFolder.reset()

func _end(ok, message):
	busy = false
	installing = false
	phase = ""
	last_error = "" if ok else str(message)
	if message != "" or ok:
		finished.emit(ok, message)

# ---------- for the menu ----------
func progress() -> float:
	match phase:
		"scan", "unzip":
			return clamp(_work, 0.0, 1.0)
		"ranges":
			return clamp(float(_range_bytes()) / max(1, _range_total), 0.0, 1.0)
		"zip":
			var total = _zip_total()
			return clamp(float(_zip_http.get_downloaded_bytes()) / total, 0.0, 1.0) if _zip_http != null and total > 0 else 0.0
	return 0.0

func _range_bytes() -> int:
	var n = _range_done
	for http in _active:
		n += max(0, http.get_downloaded_bytes())
	return n

func _zip_total() -> int:
	var total = _zip_http.get_body_size() if _zip_http != null else -1
	return total if total > 0 else int(PcArt.manifest().get("bytes", 0))

func status_text() -> String:
	match phase:
		"scan":
			return "Checking your card pictures against this version: %d%%" % int(progress() * 100)
		"unzip":
			return "Installing the card art: %d%%" % int(progress() * 100)
		"ranges":
			return "Downloading new card pictures: %s of %s" % [_mb(_range_bytes()), _mb(_range_total)]
		"zip":
			var got = _zip_http.get_downloaded_bytes() if _zip_http != null else 0
			return "Downloading card art: %s of %s" % [_mb(got), _mb(_zip_total())]
	return last_error

static func _mb(b) -> String:
	return "%d MB" % int(round(b / 1000000.0)) if b >= 1000000 else "%d kB" % max(1, int(round(b / 1000.0)))

static func _why(result, code) -> String:
	match result:
		HTTPRequest.RESULT_CANT_RESOLVE, HTTPRequest.RESULT_CANT_CONNECT, HTTPRequest.RESULT_CONNECTION_ERROR, HTTPRequest.RESULT_TLS_HANDSHAKE_ERROR:
			return "No connection to the download. Connect to the internet and try again, or install the file by hand."
		HTTPRequest.RESULT_DOWNLOAD_FILE_CANT_OPEN, HTTPRequest.RESULT_DOWNLOAD_FILE_WRITE_ERROR:
			return "Could not save the download (is the disk full?)."
		HTTPRequest.RESULT_TIMEOUT:
			return "The download timed out. Try again."
	if result == HTTPRequest.RESULT_SUCCESS and code == 404:
		return "This build's card art is not on the release page (test builds have it beside the zip). Install it from a file instead."
	return "The download failed (%s). Try again, or install the file by hand." % ("HTTP %d" % code if result == HTTPRequest.RESULT_SUCCESS else "error %d" % result)
