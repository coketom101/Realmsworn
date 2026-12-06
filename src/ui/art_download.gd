extends Node
# Downloads the phone card art pack (src/content/art_pack.gd) from the release page with an HTTPRequest, then checks
# and installs it. main.gd keeps one of these (main.art_download) so the download carries on while the player moves
# between screens; the main menu's card art panel shows its progress.
signal finished(ok: bool, message: String)

const ArtPack = preload("res://src/content/art_pack.gd")

var http: HTTPRequest = null
var busy = false
var installing = false
var last_error = ""

func temp_file() -> String:
	return ArtPack.folder.path_join(ArtPack.PREFIX + "download.part")

func start(url = "") -> bool:
	if busy:
		return true
	var target = url if url != "" else ArtPack.url()
	if target == "":
		last_error = "This build has no download address for its card art. Install it from a file instead."
		return false
	if http != null:
		http.queue_free()
	http = HTTPRequest.new()
	http.download_file = temp_file()
	http.use_threads = true
	http.max_redirects = 10           # GitHub release downloads redirect to their file host
	http.download_chunk_size = 262144
	add_child(http)
	http.request_completed.connect(_on_completed)
	var err = http.request(target)
	if err != OK:
		last_error = "The download could not start (error %d)." % err
		http.queue_free()
		http = null
		return false
	busy = true
	last_error = ""
	return true

func cancel():
	if http != null:
		http.cancel_request()
		http.queue_free()
		http = null
	busy = false
	DirAccess.remove_absolute(temp_file())

# 0..1 (0 before the size is known)
func progress() -> float:
	var total = done_bytes_total()
	return clamp(float(done_bytes()) / total, 0.0, 1.0) if total > 0 else 0.0

func done_bytes() -> int:
	return http.get_downloaded_bytes() if http != null else 0

func done_bytes_total() -> int:
	var total = http.get_body_size() if http != null else -1
	return total if total > 0 else ArtPack.size_bytes()

func status_text() -> String:
	if installing:
		return "Checking and installing the card art..."
	if busy:
		return "Downloading card art: %d of %d MB" % [int(done_bytes() / 1000000.0), max(1, int(round(done_bytes_total() / 1000000.0)))]
	return last_error

func _on_completed(result, code, _headers, _body):
	busy = false
	if http != null:
		http.queue_free()
		http = null
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		DirAccess.remove_absolute(temp_file())
		_finish(false, _why(result, code))
		return
	installing = true
	# one frame for the "installing" text to show before the (short) hash-and-copy
	await get_tree().process_frame
	var done = ArtPack.install(temp_file(), true)
	installing = false
	DirAccess.remove_absolute(temp_file())
	_finish(done["ok"], "Card art installed." if done["ok"] else str(done["error"]))

func _finish(ok, message):
	last_error = "" if ok else message
	finished.emit(ok, message)

static func _why(result, code) -> String:
	match result:
		HTTPRequest.RESULT_CANT_RESOLVE, HTTPRequest.RESULT_CANT_CONNECT, HTTPRequest.RESULT_CONNECTION_ERROR, HTTPRequest.RESULT_TLS_HANDSHAKE_ERROR:
			return "No connection to the download. Connect to the internet and try again, or install the file by hand."
		HTTPRequest.RESULT_DOWNLOAD_FILE_CANT_OPEN, HTTPRequest.RESULT_DOWNLOAD_FILE_WRITE_ERROR:
			return "Could not save the download (is the phone full?)."
		HTTPRequest.RESULT_TIMEOUT:
			return "The download timed out. Try again."
	if result == HTTPRequest.RESULT_SUCCESS and code == 404:
		return "This build's card art is not on the release page (test builds have it beside the APK). Install it from a file instead."
	return "The download failed (%s). Try again, or install the file by hand." % ("HTTP %d" % code if result == HTTPRequest.RESULT_SUCCESS else "error %d" % result)
