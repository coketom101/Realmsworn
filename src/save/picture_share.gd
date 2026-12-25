extends RefCounted
# Keeps a picture where the player's other pictures are, and hands it to other apps (no UI of its own; share_win.gd).
#  - Windows and Linux: <Pictures>/Realmsworn/<name>.jpg (else Documents, else the game's own folder).
#  - Android 10 and newer: the gallery's own store (MediaStore), album "Realmsworn". It needs no permission, because an
#    app may always add pictures of its own. Older phones pick the place in the system's save window (needs_picker).
#  - Android's share sheet: a copy in the game's own folder, lent to the chosen app through the FileProvider every Godot
#    export already carries (root files-path), so nothing else of the game can be read.
# Nothing here goes on the internet: the player's own app sends the picture, if they choose one.
# Java is reached by name through Godot's JavaClassWrapper, so this file also loads where there is none. `wrapper` and
# `runtime` stand in for the two singletons in tests; the real calls are tried on an Android emulator by
# .github/workflows/android-picture.yml (tools/android/picture_check).
const ALBUM = "Realmsworn"
const LEND = "user://share"   # copies lent to other apps
const LEND_KEEP = 3
const QUALITY = 0.93
const GALLERY_API = 29        # Android 10: pictures go in without a permission from here on

static var wrapper = null
static var runtime = null

static func on_android() -> bool:
	return wrapper != null or OS.has_feature("android")

static func _java() -> Variant:
	return wrapper if wrapper != null else (Engine.get_singleton("JavaClassWrapper") if Engine.has_singleton("JavaClassWrapper") else null)

static func _activity() -> Variant:
	var r = runtime if runtime != null else (Engine.get_singleton("AndroidRuntime") if Engine.has_singleton("AndroidRuntime") else null)
	return r.getActivity() if r != null else null

# What a call into Java threw ("" = nothing). Asking clears it.
static func _threw(java) -> String:
	var e = java.get_exception()
	return str(e.toString()) if e != null else ""

static func api_level() -> int:
	var java = _java()
	var v = java.wrap("android.os.Build$VERSION") if java != null else null
	return int(v.SDK_INT) if v != null else 0

static func can_share() -> bool:
	return on_android() and _java() != null

# Old phones only: the picture goes where the player says, through the system's own save window.
static func needs_picker() -> bool:
	return on_android() and api_level() < GALLERY_API

# "Realmsworn Veyra 2026-12-25 21.40.12.jpg": safe on every system, in time order inside a folder.
static func file_name(champion: String, time := -1) -> String:
	var at = time if time >= 0 else int(Time.get_unix_time_from_system()) + int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	var who = ""
	for c in champion:
		who += c if c not in "\\/:*?\"<>|\n\t." else ""
	return "%s %s %s.jpg" % [ALBUM, who.strip_edges() if who.strip_edges() != "" else "victory", Time.get_datetime_string_from_unix_time(at, true).replace(":", ".")]

# {"ok", "path" (the file on a PC, for "show in folder"), "text" (what to tell the player)}
static func save(img: Image, name: String) -> Dictionary:
	var bytes = img.save_jpg_to_buffer(QUALITY)
	if bytes.is_empty():
		return {"ok": false, "path": "", "text": "The picture could not be made."}
	if on_android():
		var why = _to_gallery(bytes, name)
		if why != "":
			push_warning("Victory picture not saved: " + why)
			return {"ok": false, "path": "", "text": "Your phone would not take the picture. SHARE still works."}
		return {"ok": true, "path": "", "text": "Saved in your gallery, album %s." % ALBUM}
	for root in [OS.get_system_dir(OS.SYSTEM_DIR_PICTURES), OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS), ProjectSettings.globalize_path("user://pictures")]:
		if str(root) == "":
			continue
		var path = str(root).path_join(ALBUM).path_join(name)
		if write(path, bytes):
			return {"ok": true, "path": path, "text": "Saved in %s." % path.get_base_dir()}
	return {"ok": false, "path": "", "text": "The picture could not be saved: no folder on this computer takes files."}

static func write(path: String, bytes: PackedByteArray) -> bool:
	if not path.begins_with("content:"):   # (a content:// address from Android's save window has no folder to make)
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	var ok = f.store_buffer(bytes)
	f.close()
	return ok

# "" when the picture is in the phone's gallery, else what went wrong.
static func _to_gallery(bytes: PackedByteArray, name: String) -> String:
	var java = _java()
	var activity = _activity()
	if java == null or activity == null:
		return "no Java"
	var resolver = activity.getContentResolver()
	var values = java.wrap("android.content.ContentValues").ContentValues()
	values.put("_display_name", name)
	values.put("mime_type", "image/jpeg")
	values.put("relative_path", "Pictures/" + ALBUM)
	var store = java.wrap("android.net.Uri").parse("content://media/external/images/media")
	var uri = resolver.insert(store, values)
	var why = _threw(java)
	if uri == null or why != "":
		return "insert: " + why
	var out = resolver.openOutputStream(uri)
	why = _threw(java)
	if out != null and why == "":
		out.write(bytes)
		why = _threw(java)
		out.close()
		if why == "":
			why = _threw(java)
	if out == null or why != "":
		resolver.delete(uri, "", PackedStringArray())   # no empty picture stays behind in the gallery
		_threw(java)
		return "write: " + why
	return ""

# Opens Android's share sheet with the picture and a line of text. "" when it opened, else what to tell the player.
static func share(img: Image, name: String, text: String) -> String:
	var sorry = "Your phone would not open its share menu. SAVE PICTURE still works."
	var java = _java()
	var activity = _activity()
	if java == null or activity == null:
		return sorry
	var path = LEND.path_join(name)
	if not write(path, img.save_jpg_to_buffer(QUALITY)):
		return sorry
	tidy()
	var file = java.wrap("java.io.File").File(ProjectSettings.globalize_path(path))
	var uri = java.wrap("androidx.core.content.FileProvider").getUriForFile(activity, str(activity.getPackageName()) + ".fileprovider", file)
	var why = _threw(java)
	if uri == null or why != "":
		push_warning("Victory picture not shared: " + why)
		return sorry
	var Intent = java.wrap("android.content.Intent")
	var send = Intent.Intent("android.intent.action.SEND")
	send.setType("image/jpeg")
	send.putExtra("android.intent.extra.STREAM", uri)
	send.putExtra("android.intent.extra.TEXT", text)
	send.setClipData(java.wrap("android.content.ClipData").newRawUri(name, uri))   # (the share sheet's own preview reads it from here)
	send.addFlags(1)   # FLAG_GRANT_READ_URI_PERMISSION: this one picture, for the app that is chosen
	var sheet = Intent.createChooser(send, "Share your victory")
	sheet.addFlags(1)
	why = _threw(java)
	if why == "":
		activity.startActivity(sheet)
		why = _threw(java)
	if why != "":
		push_warning("Victory picture not shared: " + why)
		return sorry
	return ""

# Only the newest few lent copies stay (the app that got one may still be reading it).
static func tidy():
	var dir = DirAccess.open(LEND)
	if dir == null:
		return
	var files = Array(dir.get_files())
	files.sort_custom(func(a, b): return FileAccess.get_modified_time(LEND.path_join(a)) > FileAccess.get_modified_time(LEND.path_join(b)))
	for f in files.slice(LEND_KEEP):
		dir.remove(f)
