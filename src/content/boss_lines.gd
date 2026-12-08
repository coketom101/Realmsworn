extends RefCounted
# What a boss says in its speech bubble (2026-12-08, Thomas: written lines, no audio). The lines are built by
# tools/boss_lines.py into assets/dialogue/boss_lines.json: "stops" by boss stop name, "sets" pools by region or
# Worlds Beyond set ({name} = the boss's name), "default" the last fallback. Pure data: nothing here touches a battle.

const PATH = "res://assets/dialogue/boss_lines.json"
const MOMENTS = ["intro", "phase", "defeat", "win"]

static var _data = null

static func data() -> Dictionary:
	if _data == null:
		_data = {"stops": {}, "sets": {}, "default": {}}
		if FileAccess.file_exists(PATH):
			var parsed = JSON.parse_string(FileAccess.get_file_as_string(PATH))
			if parsed is Dictionary:
				_data = parsed
	return _data

# "The Cinder Pretender, Crowned" -> "The Cinder Pretender".
static func short_name(name: String) -> String:
	return name.split(",")[0].strip_edges()

# Every line a boss may say at a moment: its own (full name, then short name), else its region's pool, else default.
static func lines(name: String, region: String, moment: String) -> Array:
	var d = data()
	var stops: Dictionary = d.get("stops", {})
	for key in [name, short_name(name)]:
		if stops.has(key) and not (stops[key].get(moment, []) as Array).is_empty():
			return stops[key][moment]
	var pool: Dictionary = d.get("sets", {}).get(region, d.get("default", {}))
	var out = []
	for line in pool.get(moment, d.get("default", {}).get(moment, [])):
		out.append(str(line).replace("{name}", short_name(name)))
	return out

# One line, picked by a stable hash (the same battle always says the same thing, so undo and resume agree).
static func pick(name: String, region: String, moment: String, salt) -> String:
	var all = lines(name, region, moment)
	if all.is_empty():
		return ""
	return str(all[abs(hash("%s|%s|%s" % [name, moment, str(salt)])) % all.size()])
