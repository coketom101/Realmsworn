extends RefCounted
# Win marks (2026-12-08, Thomas picked them from the "what similar card games do well" research): a seal for every
# adventure a champion has beaten, and on the champion's portrait the hardest adventure it has won. No UI here.
#
# A win is kept in the champion's adventure history (Progression.record(champ)["adventures"][adventure]) as
# {"won", "lost"} plus, since win marks, "mark" (the best seal tier won) and "heat" (the most curse heat won with).
# Seal tiers: 1 a plain win, 2-5 a win at prestige Bronze, Silver, Gold, Diamond (Prestige.NAMES).
# Old saves have wins without "mark": they read as tier 1.
const Prestige = preload("res://src/progression/prestige.gd")

const PLAIN = 1

# The seal tier a finished, won run earns.
static func tier_of_run(run_state) -> int:
	return PLAIN + clamp(int(run_state.get("prestige", 0)), 0, Prestige.MAX_TIER)

# Writes the win into one adventure history entry h (called by Progression.apply_run on a win).
static func note_win(h: Dictionary, run_state) -> void:
	h["mark"] = max(int(h.get("mark", PLAIN if int(h.get("won", 0)) > 0 else 0)), tier_of_run(run_state))
	h["heat"] = max(int(h.get("heat", 0)), int(run_state.get("heat", 0)))
	if int(run_state.get("ascent", 0)) > 0:   # the highest Ascent level won here (src/adventure/ascent.gd)
		h["ascent"] = max(int(h.get("ascent", 0)), int(run_state["ascent"]))

static func _history(profile, champ) -> Dictionary:
	var all = profile.get("champions", {})
	if typeof(all) != TYPE_DICTIONARY or typeof(all.get(champ)) != TYPE_DICTIONARY:
		return {}
	var h = all[champ].get("adventures", {})
	return h if typeof(h) == TYPE_DICTIONARY else {}

# This champion's seal on one adventure: {} when not won, else {"tier", "name", "wins", "heat"}.
static func seal(profile, champ, adventure_id) -> Dictionary:
	var h = _history(profile, champ).get(adventure_id, {})
	if typeof(h) != TYPE_DICTIONARY or int(h.get("won", 0)) <= 0:
		return {}
	var tier = max(PLAIN, int(h.get("mark", PLAIN)))
	return {"tier": tier, "name": seal_name(tier), "wins": int(h["won"]), "heat": int(h.get("heat", 0)), "ascent": int(h.get("ascent", 0))}

static func seal_name(tier) -> String:
	return "Won" if int(tier) <= PLAIN else "Won at " + Prestige.tier_name(int(tier) - PLAIN)

# The hardest adventure a champion has beaten, for its portrait: {} when none, else
# {"adventure", "name", "difficulty", "nightmare", "tier", "ascent", "count"} (count = adventures beaten). Nightmares rank above
# every normal adventure; generated maps and modes have no content entry and are left out.
static func champion_best(db, profile, champ) -> Dictionary:
	var best = {}
	var count = 0
	var ids = _history(profile, champ).keys()
	ids.sort()
	for aid in ids:
		var s = seal(profile, champ, aid)
		var adv = db.adventures.get(aid)
		if s.is_empty() or adv == null or adv.get("generated", false):
			continue
		count += 1
		var d = int(adv.get("difficulty", 1))
		var nm = bool(adv.get("nightmare", false))
		var key = [1 if nm else 0, d, s["tier"], s["ascent"]]
		if best.is_empty() or key > best["key"]:
			best = {"key": key, "adventure": aid, "name": str(adv.get("name", aid)), "difficulty": d, "nightmare": nm, "tier": s["tier"], "ascent": s["ascent"]}
	if best.is_empty():
		return {}
	best.erase("key")
	best["count"] = count
	return best

# How many champions have beaten an adventure.
static func champions_won(profile, adventure_id) -> int:
	var n = 0
	var all = profile.get("champions", {})
	if typeof(all) != TYPE_DICTIONARY:
		return 0
	for champ in all:
		if not seal(profile, champ, adventure_id).is_empty():
			n += 1
	return n

# Words for a portrait's tooltip.
static func best_text(best: Dictionary) -> String:
	if best.is_empty():
		return ""
	var hard = ("Nightmare %d" % best["difficulty"]) if best["nightmare"] else ("%d-star" % best["difficulty"])
	var climb = (", Ascent %d" % int(best["ascent"])) if int(best.get("ascent", 0)) > 0 else ""
	return "Hardest win: %s (%s, %s%s). Adventures beaten: %d." % [best["name"], hard, seal_name(best["tier"]).to_lower(), climb, best["count"]]
