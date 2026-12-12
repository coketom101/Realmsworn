extends RefCounted
# The unlock ladder (engagement round 12, 2026-12-12, Thomas chose "Spread over first ~15 wins"): a new profile used to
# open about 400 bundled champions at its second adventure win and nothing after. Now each win opens one region or
# set (assets/unlocks/unlock_ladder.json: "<pack>|<region>" or "<pack>|*" -> adventures won). A champion whose own
# unlock asks only for adventures won takes the ladder's number instead; base champions, studio/custom champions and
# champions with a level requirement keep their own. Profiles that had won 2 or more adventures when the ladder came
# keep the old rules (profile "unlock_ladder": "old"; main sets it once at load through Progression.start_ladder).
const PATH = "res://assets/unlocks/unlock_ladder.json"
static var _ladder = null

static func ladder() -> Dictionary:
	if _ladder == null:
		_ladder = {}
		var f = FileAccess.open(PATH, FileAccess.READ)
		if f != null:
			var data = JSON.parse_string(f.get_as_text())
			if typeof(data) == TYPE_DICTIONARY and typeof(data.get("ladder")) == TYPE_DICTIONARY:
				_ladder = data["ladder"]
	return _ladder

# The ladder's adventures-won number for a champion entry, or -1 when it has none.
static func wins_for(champ: Dictionary) -> int:
	var id = str(champ.get("id", ""))
	if not id.contains(":"):
		return -1
	var pack = id.split(":")[0]
	var l = ladder()
	var key = "%s|%s" % [pack, str(champ.get("region", ""))]
	if l.has(key):
		return int(l[key])
	if l.has(pack + "|*"):
		return int(l[pack + "|*"])
	return -1
