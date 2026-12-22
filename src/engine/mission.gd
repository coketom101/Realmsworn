extends RefCounted
# Battles with a mission (2026-12-22, Thomas: winning isn't always about the enemy Nexus). A battle's config may carry
# "mission" (src/adventure/missions.gd builds it from assets/missions/missions.json; absent = none, so saved battles
# replay). Doing the mission wins the battle for side 0 at once; the enemy Nexus is still there to break, only thicker.
# A failed mission never loses the battle: the fight goes on the hard way.
#   hold    win when Round `goal` ends. The enemy gets reinforcements.
#   escort  a caravan rolls 1 step at each Round End, 2 when side 0 has more units; `goal` steps win. While it stands,
#           enemy strikes that would reach side 0's Nexus hit the caravan instead; at 0 health the mission is lost.
#   ritual  each enemy unit that dies puts out a candle; all `goal` by the end of Round `rounds` win. Else `beast` (the
#           enemy deck's biggest follower) comes, `beast_bonus` times bigger by +1|+1, with Overwhelm.
#   gate    each hit on the enemy Nexus breaks a plank, one of `big` or more two; all `goal` by the end of Round
#           `rounds` win. Else two reinforcements come at once.
# Reinforcements: from Round `wave_from`, every `wave_every` rounds, a follower out of `waves` joins the enemy.
# Combat.mission = the config plus {"count", "state": "open"|"won"|"lost", "hp", "max_hp"}; {} without a mission.
const LastStand = preload("res://src/engine/last_stand.gd")
const HERO = 0    # the side with the mission
const FOE = 1
const KINDS = ["hold", "escort", "ritual", "gate"]
const LOST_GATE_WAVES = 2

static func setup(c, cfg):
	c.mission = {}
	if typeof(cfg) != TYPE_DICTIONARY or not KINDS.has(str(cfg.get("kind", ""))) or int(cfg.get("goal", 0)) <= 0:
		return
	var m = cfg.duplicate(true)
	m["count"] = 0
	m["state"] = "open"
	if m["kind"] == "escort":
		m["max_hp"] = max(int(m.get("health_min", 1)), ceili(float(c.players[HERO]["max_nexus"]) * float(m.get("health_percent", 60)) / 100.0))
		m["hp"] = m["max_hp"]
	if m["kind"] == "gate":
		m["big"] = max(int(m.get("big_min", 1)), ceili(float(c.players[FOE]["max_nexus"]) * float(m.get("big_percent", 15)) / 100.0))
	c.mission = m

static func open(c, kind = "") -> bool:
	return not c.mission.is_empty() and c.mission["state"] == "open" and (kind == "" or c.mission["kind"] == kind)

# The last round the mission can still be done in (0 = no such round).
static func last_round(c) -> int:
	if not open(c):
		return 0
	if c.mission["kind"] == "hold":
		return max(int(c.mission["goal"]), c.round_num + int(c.mission["goal"]) - int(c.mission["count"]) - 1)   # later when a last stand cut a round short
	return int(c.mission.get("rounds", 0))

# The caravan stands between the enemy's strikes and your Nexus.
static func shields(c, p: int) -> bool:
	return p == HERO and open(c, "escort")

static func _note(c, how: String, more = {}):
	var m = c.mission
	var e = {"t": "mission", "how": how, "kind": m["kind"], "count": m["count"], "goal": m["goal"], "hp": m.get("hp", 0), "max_hp": m.get("max_hp", 0)}
	e.merge(more)
	c.fx.append(e)

# Progress. The win itself is declared by Combat._check_winner, once what caused it is over.
static func _advance(c, n: int):
	var m = c.mission
	var before = int(m["count"])
	m["count"] = min(int(m["goal"]), before + n)
	# Power dials that hold alternative wins back (alt_win_round) hold the mission's last step too.
	if m["kind"] in ["ritual", "gate"] and int(m["count"]) >= int(m["goal"]) and c.round_num < int(c.dial_rule(HERO, "alt_win_round", 0)):
		m["count"] = max(before, int(m["goal"]) - 1)
	if int(m["count"]) == before:
		return
	_note(c, "step", {"n": int(m["count"]) - before})
	if int(m["count"]) >= int(m["goal"]):
		m["state"] = "won"
		c._log("Mission done: %s" % str(m.get("name", "")))
		_note(c, "won")

static func _fail(c):
	c.mission["state"] = "lost"
	c._log("Mission failed: %s" % str(c.mission.get("name", "")))
	_note(c, "lost")

# An enemy strike that would have hit side 0's Nexus. Returns what the caravan took.
static func take(c, amount: int) -> int:
	var m = c.mission
	var dealt = min(max(0, amount), int(m["hp"]))
	if dealt <= 0:
		return 0
	m["hp"] = int(m["hp"]) - dealt
	c._log("The caravan took %d damage" % dealt)
	_note(c, "hit", {"n": dealt})
	if int(m["hp"]) <= 0:
		_fail(c)
	return dealt

# A hit on a Nexus of `amount` (what the blow was worth, whatever the Nexus had left).
static func nexus_hit(c, p: int, amount: int):
	if p == FOE and amount > 0 and open(c, "gate"):
		_advance(c, 2 if amount >= int(c.mission["big"]) else 1)

static func unit_died(c, p: int):
	if p == FOE and open(c, "ritual"):
		_advance(c, 1)

static func round_start(c):
	if not open(c) or int(c.mission.get("wave_every", 0)) <= 0:
		return
	var since = c.round_num - int(c.mission.get("wave_from", 2))
	if since >= 0 and since % int(c.mission["wave_every"]) == 0:
		_wave(c)

# A follower of the enemy's deck about as dear as the round joins its board.
static func _wave(c):
	var fit = c.mission.get("waves", []).filter(func(id): return c.db.cards.has(id) and int(c.card(id)["cost"]) <= max(1, c.round_num))
	if fit.is_empty() or not c.has_room(FOE):
		return
	var top = 0
	for id in fit:
		top = max(top, int(c.card(id)["cost"]))
	fit = fit.filter(func(id): return int(c.card(id)["cost"]) >= top - 1)
	var u = c.summon(FOE, fit[c.rng.next_int(fit.size())])
	if u != null:
		c._log("Reinforcements: %s joins the enemy" % c.card(u["card"])["name"])
		_note(c, "wave", {"uid": u["uid"], "card": u["card"]})

static func round_end(c):
	# A last stand cut this round short (last_stand.gd): it doesn't count, for you or against you. The final round does.
	if not open(c) or LastStand.due(c) == HERO:
		return
	match str(c.mission["kind"]):
		"hold":
			_advance(c, 1)
		"escort":
			_advance(c, 2 if c.players[HERO]["board"].size() > c.players[FOE]["board"].size() else 1)
		_:
			if c.round_num >= int(c.mission.get("rounds", 99)):
				_fail(c)
				if c.mission["kind"] == "ritual":
					_beast(c)
				else:
					for i in range(LOST_GATE_WAVES):
						_wave(c)

# The ritual's answer: the enemy deck's biggest follower, grown. On a full board it takes the weakest unit's place.
static func _beast(c):
	var id = str(c.mission.get("beast", ""))
	if not c.db.cards.has(id):
		return
	if not c.has_room(FOE):
		var weakest = null
		for u in c.players[FOE]["board"]:
			if not c.is_champion(u) and (weakest == null or c.power_of(u) + c.health_of(u) < c.power_of(weakest) + c.health_of(weakest)):
				weakest = u
		if weakest == null:
			return
		c.obliterate(weakest)
	var u = c.summon(FOE, id)
	if u == null:
		return
	var n = int(c.mission.get("beast_bonus", 0))
	u["power"] += n
	u["health"] += n
	if not u["keywords"].has("overwhelm"):
		u["keywords"].append("overwhelm")
	_note(c, "beast", {"uid": u["uid"], "card": id})

# ---------- reading it (UI, AI) ----------
# Its rule in words, with the size of a hit that breaks two planks once the battle knows it.
static func words(m) -> String:
	return str(m.get("text", "")).replace("{big}", "hit of %d or more" % int(m["big"]) if m.has("big") else "heavy hit")

static func progress(c) -> float:
	return float(c.mission.get("count", 0)) / max(1.0, float(c.mission.get("goal", 1))) if not c.mission.is_empty() else 0.0
