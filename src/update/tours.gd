extends RefCounted
# What's new after an update, as data (2026-12-25, Thomas: "a quick picture tour after each update"). One folder per
# version in assets/whats_new, one small JSON file per page, so several branches can add pages without conflicts:
#   next/<topic>.json    pages for the version that is not out yet. Players never see them.
#   3.2/<topic>.json     the pages of 3.2, with 3.2/_tour.json = {"title": the version's name}
#   shots/<name>.webp    pictures of the real game, 3:2; <name>_phone.webp = the same thing in the phone layout
# `python tools/whats_new.py release 3.2 --title "..."` turns next/ into a version; `--check` is in the tests.
# A page: {"title", "text" (one or two sentences), "shot" (a name in shots/) and/or "pic" (a RunStory picture, shown
# without a shot), "go" + "try" (where TRY IT leads: WhatsNew.GO, and the button's words), "feature" (an id of
# assets/intro/features.json when the thing opens with wins), "tint", "order" (10, 20, 30...)}.
# The panel is src/ui/whats_new.gd. What a device has not read yet is in user://update_state.json (Updater), "tour".
const Updater = preload("res://src/update/updater.gd")
const DIR = "res://assets/whats_new"
const NEXT = "next"
const TITLE_FILE = "_tour.json"
const MOST = 10   # pages in one tour (two updates at once): still a quick one

static var _tours = null

# {version: {"version", "title", "pages": [page]}} with "next" for the pages to come.
static func all() -> Dictionary:
	if _tours == null:
		_tours = {}
		for v in DirAccess.get_directories_at(DIR):
			if v != "shots":
				_tours[v] = _read(v)
	return _tours

static func _read(v) -> Dictionary:
	var out = {"version": v, "title": "", "pages": []}
	var files = Array(DirAccess.get_files_at(DIR.path_join(v)))
	files.sort()
	for f in files:
		if not f.ends_with(".json"):
			continue
		var d = JSON.parse_string(FileAccess.get_file_as_string(DIR.path_join(v).path_join(f)))
		if typeof(d) != TYPE_DICTIONARY:
			continue
		if f == TITLE_FILE:
			out["title"] = str(d.get("title", ""))
			continue
		d["id"] = f.get_basename()
		d["version"] = v
		out["pages"].append(d)
	out["pages"].sort_custom(func(a, b): return [float(a.get("order", 50)), a["id"]] < [float(b.get("order", 50)), b["id"]])
	return out

# The versions with a tour, newest first; none newer than the game itself.
static func versions(game: String) -> Array:
	var out = all().keys().filter(func(v): return v != NEXT and not all()[v]["pages"].is_empty() and Updater.compare_versions(v, game) <= 0)
	out.sort_custom(func(a, b): return Updater.compare_versions(a, b) > 0)
	return out

static func tour(v: String) -> Dictionary:
	return all().get(v, {"version": v, "title": "", "pages": []})

# What a player who comes from `before` has not seen, the newest version's pages first.
static func pages_since(before: String, game: String) -> Array:
	var out = []
	for v in versions(game):
		if Updater.compare_versions(v, before) > 0:
			out.append_array(all()[v]["pages"])
	return out.slice(0, MOST)

# The file of a page's picture of the real game ("" = none).
static func shot(page: Dictionary, phone: bool) -> String:
	var name = str(page.get("shot", ""))
	if name == "":
		return ""
	for f in ([name + "_phone", name] if phone else [name]):
		var path = DIR.path_join("shots").path_join(f + ".webp")
		if ResourceLoader.exists(path):
			return path
	return ""

# ---------- what this device has not read ----------
# {"from": the version it came from, "page": the page to go on with, "later": true = waits as a notice on the home
# screen instead of opening by itself}; {} when there is nothing to show.
static func pending() -> Dictionary:
	var t = Updater.load_state().get("tour", {})
	return t if typeof(t) == TYPE_DICTIONARY else {}

static func keep(t: Dictionary) -> void:
	var st = Updater.load_state()
	if t.is_empty():
		st.erase("tour")
	else:
		st["tour"] = t
	Updater.save_state(st)

# A start of the real game: `before` = the version that ran last here ("" on a new device, which has no news to read).
# A tour that was not finished goes on from its first version, so nothing is missed.
static func updated(before: String, game: String) -> Dictionary:
	if before == "" or Updater.compare_versions(before, game) >= 0:
		return pending()
	var from = str(pending().get("from", before))
	if pages_since(from, game).is_empty():
		return pending()
	keep({"from": from, "page": 0, "later": false})
	return pending()
