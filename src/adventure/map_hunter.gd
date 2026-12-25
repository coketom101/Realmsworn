extends RefCounted
# The Hunter (2026-12-22, Thomas picked idea 3 of the "spice" list): on 3-star and harder roads a Hunter follows your
# trail, some stops behind you. Each time you move it moves too. A battle keeps your lead; at any other stop (shop, camp,
# event, reward ...) you lose a stop of it, and beating an elite or a boss wins one back (never more than you began
# with). At no lead left it attacks as you enter a rest stop: you fight it first, with one mana gem more for it, and the
# stop opens afterwards. Once it is within REACH stops you can turn on it from the map: no surprise, and a legendary
# power to choose instead of the smaller reward for beating it when it caught you. Beaten, it is gone for the road (an
# endless floor or a world chapter starts a new hunt).
#
# The fight is an elite battle against a "hunters" foe (src/adventure/foes.gd) that fits the road, at a stop that is not
# on the map: AdventureRun.node(ID) returns state["hunter"]["stop"], so battles, revives, rewards and the battle screen
# treat it as any elite, and AdventureRun._finish_node sends you back to where you stood, or on into the stop it caught
# you at. Everything comes from the run seed and the run's own map.
# Setting "map_hunter" (on by default) and main.hunt_on(): like story events, only the real game (or a test/tool that
# sets main.hunt_live) turns it on, so runs that tests and sims start stay as they were; sims take "hunter".
# How often one comes is src/adventure/road_extras.gd.
# Run state: "hunt" (true: one comes in this run), "hunter" {lead, start, stop, beaten, then, early}.
const Foes = preload("res://src/adventure/foes.gd")
const Rng = preload("res://src/engine/rng.gd")
const RunStory = preload("res://src/progression/run_story.gd")   # moments for the run's end page

const ID = "~hunter"
const MIN_STARS = 3          # 3-star roads and harder (Nightmares always)
const MIN_ROAD = 8           # stops on the shortest walk to the end: shorter maps (quick roads, ladder rungs) never hunt
const NO_MODES = ["ladder", "boss_rush", "heist"]
const REACH = 2              # how close it must be before you can turn on it
# Your lead at the start is worked out per map: the smallest one (from MIN_LEAD) at which a walk that picks its stops
# at random is caught at most CATCH_SHARE of the time. A walk that likes battles gets away, one that rests does not.
const MIN_LEAD = 3
const MAX_LEAD = 12
const CATCH_SHARE = 0.5
const ARCHETYPE = "hunters"
const CAUGHT_GEMS = 1        # mana gems the Hunter starts with on top when it caught you
const EARLY_REWARD = {"gold": 60, "choose": "power", "min_rarity": "legendary", "count": 3}
const CAUGHT_REWARD = {"gold": 40, "choose": "power", "min_rarity": "rare", "count": 3}

# ---------- does this run hunt? ----------
static func fits(run) -> bool:
	var s = run.state
	if s.has("guided") or NO_MODES.has(str(s.get("mode", ""))):
		return false
	var adv = run.adventure()
	if not adv.get("nightmare", false) and int(adv.get("difficulty", 1)) < MIN_STARS:
		return false
	return bool(adv.get("hunter", true)) and road_length(adv) >= MIN_ROAD   # an adventure may say "hunter": false

static func is_rest(n) -> bool:
	return n != null and not str(n.get("type", "")) in ["encounter", "elite", "boss"]

# {id: stop} of a map without its secret stops, and the ids a walk can go to from `ids`.
static func _open_map(adv) -> Dictionary:
	var out = {}
	for n in adv.get("nodes", []):
		if not n.has("secret"):
			out[str(n["id"])] = n
	return out

static func _nexts(by_id, ids) -> Array:
	return ids.map(func(id): return str(id)).filter(func(id): return by_id.has(id))

# Stops on the shortest walk from the start to an end of the map.
static func road_length(adv) -> int:
	var by_id = _open_map(adv)
	var layer = _nexts(by_id, adv.get("start", {}).get("nodes", []))
	var seen = {}
	var steps = 0
	while not layer.is_empty():
		steps += 1
		var further = []
		for id in layer:
			if by_id[id].get("next", []).is_empty():
				return steps
			for nx in _nexts(by_id, by_id[id]["next"]):
				if not seen.has(nx):
					seen[nx] = true
					further.append(nx)
		layer = further
	return 0

# The share of random walks (every open stop as likely) the Hunter catches with this lead at the start.
static func catch_share(adv, lead: int) -> float:
	var by_id = _open_map(adv)
	return _share_from(by_id, _nexts(by_id, adv.get("start", {}).get("nodes", [])), lead, lead, {})

static func _share_from(by_id, ids, lead: int, start: int, known: Dictionary) -> float:
	if ids.is_empty():
		return 0.0
	var total = 0.0
	for id in ids:
		var key = "%s|%d" % [id, lead]
		if not known.has(key):
			var after = lead_after(lead, start, by_id[id])
			known[key] = 1.0 if after <= 0 else _share_from(by_id, _nexts(by_id, by_id[id].get("next", [])), after, start, known)
		total += known[key]
	return total / ids.size()

# Your lead once stop `n` is done.
static func lead_after(lead: int, start: int, n) -> int:
	if is_rest(n):
		return lead - 1
	return min(start, lead + 1) if str(n.get("type", "")) in ["elite", "boss"] else lead

static func start_lead(adv) -> int:
	for lead in range(MIN_LEAD, MAX_LEAD):
		if catch_share(adv, lead) <= CATCH_SHARE:
			return lead
	return MAX_LEAD

# Starts a hunt on the run's current map (a fresh run, an endless floor, a world chapter). Drops any old one.
static func cast(run):
	run.state.erase("hunter")
	if not fits(run):
		return
	var stop = make_stop(run, run.adventure())
	if stop.is_empty():
		return
	var lead = start_lead(run.adventure())
	run.state["hunter"] = {"lead": lead, "start": lead, "stop": stop, "beaten": false}
	if str(run.state.get("notice", "")) == "":
		run.state["notice"] = "A Hunter is on your trail. Tap its mark to see how the chase works."   # (how far behind is on the mark)

# The hunters foe for this road's elites (the run seed picks among them), else any foe an elite stop here could meet.
static func pick_foe(run, adv) -> String:
	var foes = run.foes()
	var tier = Foes.tier_of(adv)
	var ids = run.db.foes.keys().filter(func(id): return str(run.db.foes[id].get("archetype", "")) == ARCHETYPE and foes.fits(run.db.foes[id], tier, "elite"))
	if ids.is_empty():
		ids = foes.pool(adv, "elite")
	if ids.is_empty():
		return ""
	ids.sort()
	var r = Rng.new(hash("hunter|%d|%d|%s" % [int(run.state.get("seed", 0)), int(run.state.get("floor", 1)), str(run.state.get("adventure", ""))]) & 0x7fffffff | 1)
	r.next_int(7)
	return str(ids[r.next_int(ids.size())])

# The elite stop you fight it at ({} on a map with no elite to measure it by). Its Nexus is the road's strongest elite's.
static func make_stop(run, adv) -> Dictionary:
	var enemy = {}
	var elites = adv.get("nodes", []).filter(func(n): return str(n.get("type", "")) == "elite" and typeof(n.get("enemy")) == TYPE_DICTIONARY and not n.has("secret"))
	var own = elites.filter(func(n): return not n.has("grudge") and not n.has("echo"))   # grudge foes and Echoes have a Nexus of their own
	for n in own if not own.is_empty() else elites:
		if enemy.is_empty() or int(n["enemy"].get("nexus", 20)) > int(enemy.get("nexus", 20)):
			enemy = run.foes().playable(n["enemy"])
	if enemy.is_empty():
		return {}
	enemy = enemy.duplicate(true)
	for k in ["effect", "loot", "items", "powers", "trial", "phase", "fixed", "grudge"]:   # that elite's own extras stay with it
		enemy.erase(k)
	var foe_id = pick_foe(run, adv)
	if foe_id != "":
		enemy = run.foes().enemy_with(enemy, foe_id)
	enemy["trial"] = run.NO_EFFECT      # the chase is enough: no trial, portent or living ground on top
	enemy["portent"] = run.NO_EFFECT
	enemy["battlefield"] = run.NO_EFFECT
	enemy["mission"] = run.NO_EFFECT
	enemy["monster"] = run.NO_EFFECT
	return {"id": ID, "type": "elite", "hunter": true, "name": "The Hunter", "description": "It has followed your trail since the road began.",
		"next": [], "enemy": enemy, "reward": CAUGHT_REWARD.duplicate(true)}

# ---------- the chase ----------
static func active(state) -> bool:
	return typeof(state.get("hunter")) == TYPE_DICTIONARY and not bool(state["hunter"].get("beaten", false))

# Stops between you and the Hunter (0 when there is none).
static func lead(state) -> int:
	return int(state["hunter"]["lead"]) if active(state) else 0

static func can_fight(state) -> bool:
	return active(state) and str(state.get("status", "")) == "map" and lead(state) <= REACH

# Would it catch you at this stop?
static func catches_at(state, n) -> bool:
	return active(state) and is_rest(n) and lead(state) <= 1

# You move to stop `n`. True when it catches you there.
static func on_move(state, n) -> bool:
	if not active(state) or not is_rest(n):
		return false
	state["hunter"]["lead"] = lead(state) - 1
	return lead(state) <= 0

static func on_win(state, n):
	if active(state) and n != null and not is_rest(n) and not n.get("hunter", false) and not n.has("risk"):   # (a fight at an event costs nothing more)
		state["hunter"]["lead"] = lead_after(lead(state), int(state["hunter"]["start"]), n)

# Sets the fight up; `then` is the stop it caught you at ("" when you turned on it).
static func begin_fight(run, then: String):
	var h = run.state["hunter"]
	h["then"] = then
	h["early"] = then == ""
	h["stop"]["reward"] = reward_for(run, h["early"])
	h["stop"]["description"] = "You turned on it before it could strike." if h["early"] else "It caught up with you before you could rest."
	run._log("You turn on the Hunter." if h["early"] else "The Hunter catches you!")

# The reward for turning on it: a legendary power, or an epic one when this run can be offered no legendary.
static func reward_for(run, early: bool) -> Dictionary:
	if not early:
		return CAUGHT_REWARD.duplicate(true)
	var r = EARLY_REWARD.duplicate(true)
	if not run._pool("power", "").any(func(id): return run.db.powers.has(id) and run.power_rarity(id) == "legendary" and run.why_no_power(id) == ""):
		r["min_rarity"] = "epic"
	return r

# The battle and its reward are done. Returns the stop to go on into ("" = back on the map).
static func finish(state) -> String:
	var h = state["hunter"]
	h["beaten"] = true
	RunStory.note(state, "hunter", {"how": "You turned on it before it could strike." if h.get("early", false) else "It caught up with you on the road, and paid for it."})
	var then = str(h.get("then", ""))
	h.erase("then")
	return then

# ---------- words ----------
# The chip over the map ("" without a Hunter).
static func chip_text(state) -> String:
	if not active(state):
		return ""
	return "HUNTER RIGHT BEHIND YOU" if lead(state) <= 1 else "HUNTER %d STOPS BEHIND" % lead(state)

static func rules_text(state) -> String:
	return "\n".join(PackedStringArray([
		"It is close enough to turn on now: beat it first for a legendary power." if lead(state) <= REACH
			else "%d stops behind you. At %d or fewer you can turn on it first, for a legendary power." % [lead(state), REACH],
		"It follows your trail. Battles keep your lead, any other stop costs one, and beating an elite or a boss wins one back.",
		"If it catches you, you fight it before the stop opens, and it starts with %d more mana." % CAUGHT_GEMS]))

# What going to a rest stop means for the chase ("" for battles or without a Hunter).
static func stop_text(state, n) -> String:
	if not active(state) or not is_rest(n):
		return ""
	if catches_at(state, n):
		return "The Hunter catches you here: you fight it first, then this stop opens."
	var left = lead(state) - 1
	return "The Hunter gets closer: %d stop%s behind." % [left, "" if left == 1 else "s"]
