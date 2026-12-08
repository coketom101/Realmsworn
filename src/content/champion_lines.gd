extends RefCounted
# What your champion says in its speech bubble when its card is played and when it levels up (2026-12-08, Thomas:
# written lines that fit each champion's personality, no audio). Built by tools/champion_lines.py into
# assets/dialogue/champion_lines.json, keyed by the champion's base card. Pure data.

const PATH = "res://assets/dialogue/champion_lines.json"

static var _data = null

static func data() -> Dictionary:
	if _data == null:
		_data = {"cards": {}}
		if FileAccess.file_exists(PATH):
			var parsed = JSON.parse_string(FileAccess.get_file_as_string(PATH))
			if parsed is Dictionary:
				_data = parsed
	return _data

# The entry for a champion card in any form ({} when none): {champion, name, play, level, final?}.
static func entry(db, card_id: String) -> Dictionary:
	var root = db.champion_root(card_id) if db != null else ""
	if root == "":
		root = str(card_id)
	return data().get("cards", {}).get(root, {})

# The line for a moment ("play" or "level"; a final form says its "final" line when it has one), "" when none.
static func line(db, card_id: String, moment: String, final_form := false) -> String:
	var e = entry(db, card_id)
	var pool: Array = e.get("final", []) if final_form and moment == "level" and e.has("final") else e.get(moment, [])
	if pool.is_empty():
		return ""
	return str(pool[abs(hash(card_id + moment)) % pool.size()])
