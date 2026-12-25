extends RefCounted
# Enemy intent (2026-12-08, Thomas picked it from the "what similar card games do well" research): what the enemy's
# powers will do before they do it, the way a deckbuilder telegraphs its enemies' next move. Pure data, no UI and no
# state changes: main.gd turns it into the INTENT chip in the battle bar and the phase mark on the enemy Nexus.
#
#   round_end(game, side)  -> powers whose "round_end" abilities go off at the end of this round
#   next_round(game, side) -> powers whose "round_start" abilities go off at the start of the next round
#   phase(game, side)      -> {"at": health, "powers": [...]} for "nexus_half" abilities that have not fired yet and
#                             the boss's sleeping second-phase powers ("phase": 2)
#
# Each list entry is {"id", "name", "text"}, one per power (a power with two abilities on the same trigger is listed
# once). Conditions are checked as they will stand then: a round condition ("round_at_least", a compare on
# {"round": true}) is checked on a copy of the battle one round on; per-game and per-adventure limits that are used up
# drop the power. Other conditions (board, counters) are read as they are now, so a warning can still turn out wrong
# when the board changes first: the chip says "may" for those.
const Effects = preload("res://src/engine/effects.gd")
const TeamUlt = preload("res://src/engine/team_ult.gd")

static func round_end(game, side) -> Array:
	return _gather(game, side, "round_end", 0)

static func next_round(game, side) -> Array:
	return _gather(game, side, "round_start", 1)

# Boss phases go off once, the first time the Nexus is at half health or less (Combat.damage_nexus).
static func phase(game, side) -> Dictionary:
	if game == null or game.phase == "over":
		return {}
	var pl = game.players[side]
	if pl.get("half_fired", false):
		return {}
	var list = _gather(game, side, "nexus_half", 0)
	for e in sleeping_phase(game, side):
		if not list.any(func(x): return x["id"] == e["id"]):
			list.append(e)
	if list.is_empty():
		return {}
	return {"at": int(pl["max_nexus"]) / 2, "powers": list}

# The boss's second-phase powers that are still asleep (power field "phase": 2, src/adventure/adventure_run.gd
# boss_phase), each {"id", "name", "text", "may": false, "phase": true}.
static func sleeping_phase(game, side) -> Array:
	var out = []
	if game == null or game.players[side].get("half_fired", false):
		return out
	for power_id in game.players[side].get("powers", []):
		var source = game.db.ability_source(power_id)
		if source != null and int(source.get("phase", 1)) > 1 and not out.any(func(x): return x["id"] == power_id):
			out.append({"id": power_id, "name": str(source.get("name", power_id)), "text": str(source.get("text", "")), "may": false, "phase": true})
	return out

# Everything at once for the chip: {"round_end": [...], "next_round": [...], "phase": {...}}; empty when nothing.
static func summary(game, side) -> Dictionary:
	if game == null or game.phase in ["over", "mulligan"]:
		return {}
	var out = {}
	var u = game.players[side].get("ult", {})
	if not u.is_empty() and not u["used"] and int(u["points"]) >= int(u["need"]):
		out["ultimate"] = {"name": str(u["name"]), "text": str(u["text"])}   # charged: it can come at any moment
		var duo = TeamUlt.ready(game, side)
		if not duo.is_empty():   # two of its champions stand charged: the bigger one is what to expect
			var a = game.players[side]["team"]["partners"][duo[0]]
			out["ultimate"] = {"name": str(a["move"]["name"]), "text": str(a["move"]["text"]), "with": str(a["name"])}
	var re = round_end(game, side)
	if not re.is_empty():
		out["round_end"] = re
	var nr = next_round(game, side)
	if not nr.is_empty():
		out["next_round"] = nr
	var ph = phase(game, side)
	if not ph.is_empty():
		out["phase"] = ph
	return out

# The chip's words: the soonest warning's power name, and how many more.
static func chip_text(s) -> String:
	if s.is_empty():
		return ""
	if s.has("ultimate"):
		return "ENEMY %sULTIMATE: %s" % ["TEAM " if s["ultimate"].has("with") else "", str(s["ultimate"]["name"]).to_upper()]
	var first = ""
	var count = 0
	for key in ["round_end", "next_round"]:
		for e in s.get(key, []):
			if first == "":
				first = "%s: %s" % ["ROUND END" if key == "round_end" else "NEXT ROUND", str(e["name"]).to_upper()]
			count += 1
	if first == "":
		var said = str(s["phase"]["powers"][0]["name"]).to_upper()
		if s["phase"]["powers"].any(func(e): return e.get("phase", false)):
			said = "SECOND PHASE"
		return "AT %d HEALTH: %s" % [int(s["phase"]["at"]), said]
	return first if count <= 1 else "%s  +%d" % [first, count - 1]

# The full list for the hover box and the inspect panel.
static func describe(s) -> String:
	var lines = []
	if s.has("ultimate"):
		lines.append("The enemy's Ultimate is ready:" if not s["ultimate"].has("with") else "Together with %s the enemy can strike at once:" % s["ultimate"]["with"])
		lines.append("  %s: %s" % [s["ultimate"]["name"], s["ultimate"]["text"]])
	var heads = {"round_end": "At the end of this round:", "next_round": "At the start of next round:"}
	for key in ["round_end", "next_round"]:
		if s.has(key):
			lines.append(heads[key])
			for e in s[key]:
				lines.append(_line(e))
	if s.has("phase"):
		lines.append("When the enemy Nexus falls to %d health:" % int(s["phase"]["at"]))
		for e in s["phase"]["powers"]:
			lines.append(_line(e))
	return "\n".join(PackedStringArray(lines))

static func _line(e) -> String:
	var t = "  %s%s: %s" % ["Second phase, " if e.get("phase", false) else "", e["name"], e["text"]]
	if e.get("may", false):
		t += " (if its condition still holds)"
	return t

static func _gather(game, side, trigger, rounds_ahead) -> Array:
	var out = []
	if game == null:
		return out
	var pl = game.players[side]
	var ahead = null   # a copy of the battle one round on, made only when a round condition needs it
	var copies = {}
	for power_id in pl.get("powers", []):
		var source = game.db.ability_source(power_id)
		if source == null:
			continue
		# A boss's second-phase power sleeps until the phase (Combat._fire_powers): phase() lists it whole until then.
		if int(source.get("phase", 1)) > 1 and not pl.get("half_fired", false):
			continue
		var n = int(copies.get(power_id, 0))
		copies[power_id] = n + 1
		if n > 0:
			continue   # a stacked copy says the same thing: list the power once
		var abilities = source.get("abilities", [])
		var fires = false
		var may = false
		for i in range(abilities.size()):
			var ab = abilities[i]
			if str(ab.get("trigger", "")) != trigger or ab.get("effects", []).is_empty():
				continue
			if _used_up(pl, ab.get("restriction", {}), "%s:%d" % [power_id, i]):
				continue
			var conds = ab.get("conditions", [])
			if conds.is_empty():
				fires = true
				break
			var ctx = {"player": side, "source": -1, "power": power_id}
			var on = game
			if rounds_ahead > 0 and _mentions_round(conds):
				if ahead == null:
					ahead = game.clone()
					ahead.round_num += rounds_ahead
				on = ahead
			if Effects.conditions_met(on, conds, ctx):
				fires = true
				if not _only_round(conds):
					may = true
				break
		if fires:
			out.append({"id": power_id, "name": str(source.get("name", power_id)), "text": str(source.get("text", "")), "may": may})
	return out

static func _used_up(pl, limit, key) -> bool:
	var used = pl.get("uses", {}).get(key, {"round": 0, "game": 0})
	if limit.has("per_game") and int(used.get("game", 0)) >= int(limit["per_game"]):
		return true
	if limit.has("per_adventure"):
		var adv = int(pl.get("persist", {}).get("uses", {}).get(key, 0))
		if adv >= int(limit["per_adventure"]):
			return true
	return false

static func _mentions_round(conds) -> bool:
	return JSON.stringify(conds).contains("round")

# Conditions that depend on the round only, so the warning is sure.
static func _only_round(conds) -> bool:
	for c in conds:
		if str(c.get("type", "")) == "round_at_least":
			continue
		if str(c.get("type", "")) == "compare" and JSON.stringify(c).contains("\"round\""):
			continue
		return false
	return true
