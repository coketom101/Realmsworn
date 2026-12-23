extends Node
# Downloads the phone card art pack (src/content/art_pack.gd) from the release page with an HTTPRequest, then checks
# and installs it. main.gd keeps one of these (main.art_download) so the download carries on while the player moves
# between screens; the main menu's card art panel shows its progress.
# The phone music (src/content/music_pack.gd) downloads the same way: main.music_download is one of these with
# `pack` set to MusicPack (any script with folder, PREFIX, WHAT, url(), size_bytes() and install()).
# A download that stops (no signal, app closed) goes on where it was (3.0.1: the sharp card art is about 290 MB): the
# file is fetched in pieces of PIECE bytes (HTTP Range), named after the pack and their first byte
# (PhonePack.piece_prefix), and each is added to the first one as it arrives. Godot deletes the file of a request that
# breaks off, so at most one piece has to come again.
signal finished(ok: bool, message: String)

const ArtPack = preload("res://src/content/art_pack.gd")

const PhonePack = preload("res://src/content/phone_pack.gd")

var pack = ArtPack
const PIECE = 16 << 20
const RETRIES = 3        # tries of one piece before the player is asked
const RETRY_WAIT = 3.0   # seconds between them
var have = 0   # bytes that are in; the running request fetches what comes after them
var _target = ""
var _tries = 0
var _waiting = false

var http: HTTPRequest = null
var busy = false
var installing = false
var last_error = ""

# The piece that starts at byte `from`; 0 is the piece the others are added to.
func temp_file(from = 0) -> String:
	return pack.folder.path_join("%s%d.part" % [PhonePack.piece_prefix(pack.PREFIX, pack.manifest()), from])

func _pieces() -> Array:
	var prefix = PhonePack.piece_prefix(pack.PREFIX, pack.manifest())
	return Array(DirAccess.get_files_at(pack.folder)).filter(func(f): return f.begins_with(prefix) and f.ends_with(".part"))

# Adds the piece that carries on from the first one to it and returns how much there is now. Pieces that fit nowhere go,
# and so does a file that is already as long as the whole pack or longer: it was checked and refused.
func gather() -> int:
	var first = temp_file()
	var n = FileAccess.get_size(first) if FileAccess.file_exists(first) else 0
	var next = temp_file(n)
	if n > 0 and FileAccess.file_exists(next):
		var out = FileAccess.open(first, FileAccess.READ_WRITE)
		var src = FileAccess.open(next, FileAccess.READ)
		if out != null and src != null:
			out.seek_end()
			while src.get_position() < src.get_length():
				out.store_buffer(src.get_buffer(PhonePack.CHUNK))
			n = out.get_length()
			src.close()
			out.close()
	for f in _pieces():
		if pack.folder.path_join(f) != first:
			DirAccess.remove_absolute(pack.folder.path_join(f))
	return n

func _drop_pieces():
	for f in _pieces():
		DirAccess.remove_absolute(pack.folder.path_join(f))

func start(url = "") -> bool:
	if busy:
		return true
	_target = url if url != "" else pack.url()
	if _target == "":
		last_error = "This build has no download address for its %s. Install it from a file instead." % pack.WHAT
		return false
	have = gather()
	if have >= pack.size_bytes():
		_drop_pieces()
		have = 0
	_tries = 0
	if not _fetch():
		return false
	busy = true
	last_error = ""
	return true

# Asks for the next piece.
func _fetch() -> bool:
	if http != null:
		http.queue_free()
	http = HTTPRequest.new()
	http.download_file = temp_file(have)
	http.use_threads = true
	http.max_redirects = 10           # GitHub release downloads redirect to their file host
	http.download_chunk_size = 262144
	add_child(http)
	http.request_completed.connect(_on_completed)
	var headers = PackedStringArray()
	if pack.size_bytes() > 0:
		headers.append("Range: bytes=%d-%d" % [have, min(have + PIECE, pack.size_bytes()) - 1])
	var err = http.request(_target, headers)
	if err != OK:
		last_error = "The download could not start (error %d)." % err
		http.queue_free()
		http = null
		return false
	return true

func cancel():
	if http != null:
		http.cancel_request()
		http.queue_free()
		http = null
	busy = false
	_waiting = false
	_drop_pieces()

# 0..1 (0 before the size is known)
func progress() -> float:
	var total = done_bytes_total()
	return clamp(float(done_bytes()) / total, 0.0, 1.0) if total > 0 else 0.0

func done_bytes() -> int:
	return have + (http.get_downloaded_bytes() if http != null else 0)

func done_bytes_total() -> int:
	var total = pack.size_bytes()
	return total if total > 0 else http.get_body_size() if http != null else -1

func status_text() -> String:
	if installing:
		return "Checking and installing the %s..." % pack.WHAT
	if busy:
		return "Downloading %s: %d of %d MB" % [pack.WHAT, int(done_bytes() / 1000000.0), max(1, int(round(done_bytes_total() / 1000000.0)))]
	return last_error

func _on_completed(result, code, _headers, _body):
	if http != null:
		http.queue_free()
		http = null
	var good = result == HTTPRequest.RESULT_SUCCESS and code in [200, 206]
	if result == HTTPRequest.RESULT_SUCCESS and not good:
		DirAccess.remove_absolute(temp_file(have))   # an error page, not a part of the pack
	if good and code == 200 and have > 0:   # the server sent the whole pack again
		DirAccess.rename_absolute(temp_file(have), temp_file())
	var before = have
	have = gather()
	if have > before:
		_tries = 0
	if have < pack.size_bytes():
		if good and have > before:
			if not _fetch():
				busy = false
				_finish(false, last_error + _kept_text())
			return
		if have > 0 and _tries < RETRIES:   # a short hole in the signal: ask again by itself
			_tries += 1
			_waiting = true
			await get_tree().create_timer(RETRY_WAIT).timeout
			if not busy or not _waiting:   # cancelled meanwhile
				return
			_waiting = false
			if _fetch():
				return
		busy = false
		_finish(false, _why(result, code, pack.WHAT) + _kept_text())
		return
	busy = false
	installing = true
	# one frame for the "installing" text to show before the (short) check
	await get_tree().process_frame
	var done = pack.install(temp_file(), true)
	installing = false
	_drop_pieces()
	have = 0
	_finish(done["ok"], installed_text(pack) if done["ok"] else str(done["error"]))

func _kept_text() -> String:
	return " %d of %s are kept: Download goes on from there." % [int(have / 1000000.0), pack.size_text()] if have >= 1000000 else ""

static func installed_text(of) -> String:
	var what = str(of.WHAT)
	return "%s%s installed." % [what.left(1).to_upper(), what.substr(1)]

func _finish(ok, message):
	last_error = "" if ok else message
	finished.emit(ok, message)

static func _why(result, code, what = "card art") -> String:
	match result:
		HTTPRequest.RESULT_CANT_RESOLVE, HTTPRequest.RESULT_CANT_CONNECT, HTTPRequest.RESULT_CONNECTION_ERROR, HTTPRequest.RESULT_TLS_HANDSHAKE_ERROR:
			return "No connection to the download. Connect to the internet and try again, or install the file by hand."
		HTTPRequest.RESULT_DOWNLOAD_FILE_CANT_OPEN, HTTPRequest.RESULT_DOWNLOAD_FILE_WRITE_ERROR:
			return "Could not save the download (is the phone full?)."
		HTTPRequest.RESULT_TIMEOUT:
			return "The download timed out. Try again."
	if result == HTTPRequest.RESULT_SUCCESS and code == 404:
		return "This build's %s is not on the release page (test builds have it beside the APK). Install it from a file instead." % what
	return "The download failed (%s). Try again, or install the file by hand." % ("HTTP %d" % code if result == HTTPRequest.RESULT_SUCCESS else "error %d" % result)
