extends RefCounted
# Run records (2026-12-11, from studying runs of the original game at every star level: players race clears and set
# themselves "won without ..." challenges). No UI here, tested in tests/suites/run_records.gd.
#
# Play time: AdventureRun.state["play_seconds"], added by main.save_run (every battle move and adventure step) from
# the time since the last save, at most IDLE_CAP seconds a step so a game left open does not count.
# Records per content adventure in profile["run_records"][adventure id]:
#   {"fastest": {"seconds", "champion"}, "fewest_rounds": {"rounds", "champion"}, "feats": {feat id: [champion, ...]}}
# Feats are wins under a self-set limit (FEATS). The first time any champion earns a feat on an adventure it pays
# FEAT_REWARD per star of the adventure (times the economy multiplier); every champion that earns it is listed.
# Generated maps, modes and guided runs keep no records.

const IDLE_CAP = 90

const FEATS = {
	"bare_handed": {"name": "Bare-Handed", "text": "Won with no relics equipped"},
	"light_pack": {"name": "Light Pack", "text": "Won taking 3 or fewer powers"},
	"unbroken": {"name": "Unbroken", "text": "Won without using a revive"},
	"elite_hunter": {"name": "Elite Hunter", "text": "Won after beating 3 or more elites"},
	"daredevil": {"name": "Daredevil", "text": "Won after winning 2 or more battle trials"},
}
const FEAT_ORDER = ["bare_handed", "light_pack", "unbroken", "elite_hunter", "daredevil"]
const LIGHT_PACK_POWERS = 3
# Engagement round 33: two feats for the risky road (elites, battle trials), and the run panel shows the feats still in
# reach with their progress (live), so a run has goals of its own you can steer by while you play.
const ELITE_HUNTER_ELITES = 3
const DAREDEVIL_TRIALS = 2
const FEAT_REWARD = {"gemstones": 5}

# Adds the time since the last save to a run (pure: returns the seconds added).
static func tick(state: Dictionary, ms_since_last: int) -> int:
	if ms_since_last <= 0 or state.is_empty() or str(state.get("status", "")) in ["won", "lost"]:
		return 0
	var add = min(int(ms_since_last), IDLE_CAP * 1000)
	state["play_ms"] = int(state.get("play_ms", 0)) + add
	return add

static func play_seconds(state: Dictionary) -> int:
	return int(state.get("play_ms", 0)) / 1000

static func clock(seconds: int) -> String:
	var s = max(0, int(seconds))
	if s >= 3600:
		return "%d:%02d:%02d" % [s / 3600, (s / 60) % 60, s % 60]
	return "%d:%02d" % [s / 60, s % 60]

# The feats a won run earned, in FEAT_ORDER.
static func feats_of(state: Dictionary) -> Array:
	var out = []
	if int(state.get("start_relics", 0)) == 0 and state.has("start_relics"):
		out.append("bare_handed")
	if int(state.get("stats", {}).get("powers_gained", 0)) <= LIGHT_PACK_POWERS:
		out.append("light_pack")
	if int(state.get("stats", {}).get("revives_used", 0)) == 0:
		out.append("unbroken")
	if int(state.get("stats", {}).get("elites_won", 0)) >= ELITE_HUNTER_ELITES:
		out.append("elite_hunter")
	if int(state.get("stats", {}).get("trials_won", 0)) >= DAREDEVIL_TRIALS:
		out.append("daredevil")
	return out

# The feats a run in progress can still earn, in FEAT_ORDER: [{"id", "name", "text", "progress"}] ("progress" is
# "" for a limit you have kept so far, else "<done>/<needed>"; a feat that needs more is listed while it is unfinished
# too). Empty when the run keeps no records (generated maps, modes, the guided adventure).
static func live(state: Dictionary) -> Array:
	if not counts(state):
		return []
	var st = state.get("stats", {})
	var out = []
	for f in FEAT_ORDER:
		var progress = ""
		match f:
			"bare_handed":
				if not state.has("start_relics") or int(state["start_relics"]) != 0:
					continue
			"light_pack":
				var got = int(st.get("powers_gained", 0))
				if got > LIGHT_PACK_POWERS:
					continue
				progress = "%d/%d powers" % [got, LIGHT_PACK_POWERS]
			"unbroken":
				if int(st.get("revives_used", 0)) > 0:
					continue
			"elite_hunter":
				progress = "%d/%d elites" % [min(int(st.get("elites_won", 0)), ELITE_HUNTER_ELITES), ELITE_HUNTER_ELITES]
			"daredevil":
				progress = "%d/%d trials" % [min(int(st.get("trials_won", 0)), DAREDEVIL_TRIALS), DAREDEVIL_TRIALS]
		out.append({"id": f, "name": FEATS[f]["name"], "text": FEATS[f]["text"], "progress": progress})
	return out

static func total_rounds(state: Dictionary) -> int:
	var n = 0
	var r = state.get("recap", {})
	if typeof(r) == TYPE_DICTIONARY and typeof(r.get("battles")) == TYPE_ARRAY:
		for b in r["battles"]:
			n += int(b.get("rounds", 0))
	return n

static func counts(state: Dictionary) -> bool:
	return not state.has("generated") and not state.has("guided") and not state.has("mode_id") and not state.has("short") \
		and str(state.get("adventure", "")) != ""

static func records_of(profile: Dictionary, adv_id: String) -> Dictionary:
	var all = profile.get("run_records", {})
	if typeof(all) != TYPE_DICTIONARY or typeof(all.get(adv_id)) != TYPE_DICTIONARY:
		return {}
	return all[adv_id]

# Notes a finished run (Progression.apply_run). Returns {} when nothing counts, else
# {"seconds", "new_fastest", "rounds", "new_fewest", "feats": [ids earned], "new_feats": [ids first earned here]}.
static func note_run(profile: Dictionary, state: Dictionary, won: bool) -> Dictionary:
	if not won or not counts(state):
		return {}
	if typeof(profile.get("run_records")) != TYPE_DICTIONARY:
		profile["run_records"] = {}
	var adv = str(state["adventure"])
	var rec = profile["run_records"].get(adv, {})
	if typeof(rec) != TYPE_DICTIONARY:
		rec = {}
	var champ = str(state.get("champion_id", ""))
	var out = {"seconds": play_seconds(state), "new_fastest": false, "rounds": total_rounds(state), "new_fewest": false, "feats": [], "new_feats": []}
	if out["seconds"] > 0 and (not rec.has("fastest") or out["seconds"] < int(rec["fastest"].get("seconds", 0))):
		rec["fastest"] = {"seconds": out["seconds"], "champion": champ}
		out["new_fastest"] = true
	if out["rounds"] > 0 and (not rec.has("fewest_rounds") or out["rounds"] < int(rec["fewest_rounds"].get("rounds", 0))):
		rec["fewest_rounds"] = {"rounds": out["rounds"], "champion": champ}
		out["new_fewest"] = true
	var feats = rec.get("feats", {})
	if typeof(feats) != TYPE_DICTIONARY:
		feats = {}
	for f in feats_of(state):
		out["feats"].append(f)
		var who = feats.get(f, [])
		if who.is_empty():
			out["new_feats"].append(f)
		if not who.has(champ):
			who.append(champ)
		feats[f] = who
	rec["feats"] = feats
	profile["run_records"][adv] = rec
	return out

# The reward for the feats first earned on an adventure of `difficulty` stars (before the economy multiplier).
static func feat_reward(new_feats: Array, difficulty: int, reward = FEAT_REWARD) -> Dictionary:
	var out = {}
	for name in reward:
		var amount = int(reward[name]) * max(1, difficulty) * new_feats.size()
		if amount > 0:
			out[name] = amount
	return out

# Words for the results page.
static func result_text(r: Dictionary) -> String:
	var bits = []
	if int(r.get("seconds", 0)) > 0:
		bits.append("Time %s%s" % [clock(int(r["seconds"])), " (fastest clear!)" if r.get("new_fastest", false) else ""])
	if int(r.get("rounds", 0)) > 0:
		bits.append("%d rounds%s" % [int(r["rounds"]), " (fewest yet!)" if r.get("new_fewest", false) else ""])
	var names = []
	for f in r.get("feats", []):
		names.append(FEATS[f]["name"] + (" (new)" if r.get("new_feats", []).has(f) else ""))
	if not names.is_empty():
		bits.append("Feats: " + ", ".join(PackedStringArray(names)))
	return ". ".join(PackedStringArray(bits))

# One line for an adventure's records (tooltips, the champion page): "" when none.
static func summary(db, profile: Dictionary, adv_id: String) -> String:
	var rec = records_of(profile, adv_id)
	if rec.is_empty():
		return ""
	var bits = []
	if rec.has("fastest"):
		bits.append("Fastest clear %s (%s)" % [clock(int(rec["fastest"]["seconds"])), _name(db, rec["fastest"].get("champion", ""))])
	if rec.has("fewest_rounds"):
		bits.append("fewest rounds %d (%s)" % [int(rec["fewest_rounds"]["rounds"]), _name(db, rec["fewest_rounds"].get("champion", ""))])
	var feats = []
	for f in FEAT_ORDER:
		if not rec.get("feats", {}).get(f, []).is_empty():
			feats.append(FEATS[f]["name"])
	if not feats.is_empty():
		bits.append("feats: " + ", ".join(PackedStringArray(feats)))
	return ". ".join(PackedStringArray(bits)) + "."

static func _name(db, champ) -> String:
	return str(db.champions[champ].get("name", champ)) if db != null and db.champions.has(champ) else str(champ)
