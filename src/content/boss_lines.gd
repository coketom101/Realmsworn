extends RefCounted
# What a boss says in its speech bubble (2026-12-08, Thomas: written lines, no audio). The lines are built by
# tools/boss_lines.py into assets/dialogue/boss_lines.json: "stops" by boss stop name, "sets" pools by region or
# Worlds Beyond set ({name} = the boss's name), "default" the last fallback. Pure data: nothing here touches a battle.

const PATH = "res://assets/dialogue/boss_lines.json"
const MOMENTS = ["intro", "phase", "defeat", "win"]
# Taunts in the middle of the fight (2026-12-24): it hurt your Nexus badly, a champion of yours fell ({you} = who), its
# guard broke.
const TAUNTS = ["hit", "fell", "guard"]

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

# A taunt, with the name of the champion of yours that it is about.
static func taunt(name: String, region: String, moment: String, you: String, salt) -> String:
	return pick(name, region, moment, salt).replace("{you}", you)

# ---------- a boss remembers you ----------
# profile["boss_meets"] {boss: {"won", "lost", "last": "won"/"lost"}} keeps how your battles with a boss ended.
static func remember(profile: Dictionary, name: String, won: bool):
	if typeof(profile.get("boss_meets")) != TYPE_DICTIONARY:
		profile["boss_meets"] = {}
	var how = "won" if won else "lost"
	var m = profile["boss_meets"].get(short_name(name), {"won": 0, "lost": 0})
	m[how] = int(m.get(how, 0)) + 1
	m["last"] = how
	profile["boss_meets"][short_name(name)] = m

# How it greets you: "back" after it beat you, "beaten" after you beat it (every other time, so a boss you meet often
# also says its own lines), else "intro".
static func greeting(profile: Dictionary, name: String) -> String:
	var met = profile.get("boss_meets", {})
	var m = met.get(short_name(name), {}) if typeof(met) == TYPE_DICTIONARY else {}
	var last = str(m.get("last", ""))
	if last == "" or int(m.get(last, 0)) % 2 == 0:
		return "intro"
	return "beaten" if last == "won" else "back"
