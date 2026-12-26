extends RefCounted
# Personal goals (2026-12-25): at the start of a road your champion names two challenges of its own, you take one or
# none, and reaching it earns the gift only this champion gives, for the rest of the road. Missing it costs nothing.
#   steady goals add up over the battles you win:   deed (what the champion's level-up counts), clan (its tribe summoned)
#   feats happen inside one battle you then win:    feat_deed, feat_clan (that many of the tribe on the board at once),
#                                                   feat_power (the champion grown that big), feat_swift (an elite or boss
#                                                   beaten by that round)
# One of each is offered, rolled from the run seed by MD5 (never the run's random stream). A steady goal gives the gift,
# a feat its stronger "II" version (Prestige tier 1). The gift is a power you play under without holding it, as the dawn
# perks are (AdventureRun.season_powers): never offered, never lost, not counted by the enemies.
#
# Words and gifts: tools/personal_goals/*.txt through `python tools/personal_goals.py` -> assets/personal_goals/goals.json
# and <pack>/powers/personal_gifts.json. How many of something a goal asks for comes from bot runs, per star set and by
# how many stars the run holds ("n" of an entry). The counting in battle is src/engine/goal_watch.gd, the screens
# src/ui/goal_ui.gd. Only the real game (or a test/tool that sets main.personal_goals_live) offers them; setting personal_goals.
# Run state: "goal" {id, n, have, best, text, gift, done, foe} once one is taken, "goal_asked" once the choice was made.
# Profile: "personal_goals" {champion: [goal ids reached]}: a goal's first time pays FIRST.
const Prestige = preload("res://src/progression/prestige.gd")
const RunPressure = preload("res://src/adventure/run_pressure.gd")

const PATH = "res://assets/personal_goals/goals.json"
const ANYONE = "any"        # the entry of a champion without a line of its own (made in the studio, from another pack)
const STEADY = ["deed", "clan"]
const FEATS = ["feat_deed", "feat_clan", "feat_power", "feat_swift"]
const IDS = ["deed", "clan", "feat_deed", "feat_clan", "feat_power", "feat_swift"]   # the order of an entry's numbers
const WATCHED = {"deed": "deed", "clan": "clan", "feat_deed": "deed", "feat_clan": "board", "feat_power": "power"}   # goal_watch.gd keys
const SHARE = 0.5           # a steady goal asks for what the bots reach in this share of the road's battles
const LEAST = {"deed": 2, "clan": 4, "feat_deed": 2, "feat_clan": 3, "feat_power": 6, "feat_swift": 3}
const CALM_POWER = [0.75, 0.5]   # below Power Fantasy champions grow this much of the bots' Power (one star, all six)
const CALM_ROUNDS = 1            # and their elites and bosses last this many rounds longer (all six stars)
const MIN_FIGHTS = 3        # battles on the shortest walk: shorter maps set no goals
const NO_MODES = ["heist", "hunt", "ladder", "boss_rush", "endless"]
# While you play with a gift, the enemies of Nightmares below Power Fantasy have this much more Nexus (percent, by
# answer_row): on the hardest ones it won up to 13 more runs in 100 (docs/balance/personal_goals_2026-12-25.md); 50 was
# too much once Risk it was on the same roads (docs/balance/release_3.3_2026-12-26.md).
static var ANSWER = {"boosted": {}, "balanced": {"nightmare": 20, "nightmare_top": 25}}
const FIRST = {"fragments": 10, "stardust": 30}   # what a champion's goal pays the first time it is ever reached
const FIGHTS = ["encounter", "elite", "boss"]

static var _data = {}

static func data() -> Dictionary:
	if _data.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_data = d if typeof(d) == TYPE_DICTIONARY else {"champions": {}}
	return _data

static func entry(champ_id) -> Dictionary:
	var all = data()["champions"]
	return all.get(str(champ_id), all.get(ANYONE, {}))

# ---------- the offer ----------
# Can this run be offered goals now? On its first map page, before the first stop, and only once.
static func can_offer(run) -> bool:
	var s = run.state
	return s.get("status", "") == "map" and s.get("position", "") == "" and s.get("completed", []).is_empty() and int(s.get("floor", 1)) == 1 \
		and not s.has("goal_asked") and not s.has("guided") and run.db.champions.has(s.get("champion_id", "")) \
		and not NO_MODES.has(_mode_kind(run)) and not offers(run).is_empty()

static func _mode_kind(run) -> String:
	return str(run.db.modes.get(str(run.state.get("mode_id", "")), {}).get("kind", ""))

# The goals your champion offers on this road: [a steady one, a feat], either may be missing.
static func offers(run) -> Array:
	var champ = str(run.state.get("champion_id", ""))
	var all = goals_for(run.db, champ, set_of(run.state), stars_of(run), fights_on(run.adventure()), _calm(run))
	var out = []
	for group in [STEADY, FEATS]:
		var open = all.filter(func(g): return group.has(g["id"]))
		if not open.is_empty():
			var key = "goal|%d|%s|%s" % [int(run.state.get("seed", 0)), champ, group[0]]
			out.append(open[key.md5_text().substr(0, 7).hex_to_int() % open.size()])
	return out

# Does the run play on power dials below Power Fantasy? (Everything else a goal counts comes out alike on both.)
static func _calm(run) -> bool:
	return not run.state.get("power_dials", {}).is_empty() and not RunPressure.boosted(run)

# Every goal the champion can set with this star set, this many stars and this many battles ahead.
static func goals_for(db, champ_id, set: int, stars: int, fights: int, calm := false) -> Array:
	var e = entry(champ_id)
	var out = []
	if e.is_empty() or fights < MIN_FIGHTS or not db.powers.has(e["gift"]):
		return out
	var row = numbers(e, set, stars)
	for i in range(IDS.size()):
		var id = IDS[i]
		var n = float(row[i])
		if n <= 0.0:
			continue
		if STEADY.has(id):   # (at least LEAST of what is rare but does happen that often on a whole road)
			n *= fights
			n = maxf(n * SHARE, float(LEAST[id])) if n >= 0.85 * LEAST[id] else 0.0
		var t = clampf((stars - 1) / 5.0, 0.0, 1.0)
		if calm and id == "feat_power":
			n *= lerpf(CALM_POWER[0], CALM_POWER[1], t)
		elif calm and id == "feat_swift":
			n += CALM_ROUNDS * t
		var need = rounded(n)
		if need >= int(LEAST[id]):
			out.append({"id": id, "n": need, "text": text_of(db, champ_id, id, need), "gift": gift_of(db, e, id)})
	return out

# An entry's six numbers for a star set, between those of one star ("lo") and of all six ("hi").
static func numbers(e, set: int, stars: int) -> Array:
	var by_set = e.get("n", {})
	var row = by_set.get(str(set), by_set.get("1", {}))
	if row.is_empty():
		return [0, 0, 0, 0, 0, 0]
	var t = clampf((stars - 1) / 5.0, 0.0, 1.0)
	return range(IDS.size()).map(func(i): return lerpf(float(row["lo"][i]), float(row["hi"][i]), t) if float(row["lo"][i]) > 0.0 and float(row["hi"][i]) > 0.0 else 0.0)

# Goals read better in round numbers once they are big.
static func rounded(n: float) -> int:
	return roundi(n) if n < 20.0 else roundi(n / 5.0) * 5 if n < 100.0 else roundi(n / 10.0) * 10

static func set_of(state) -> int:
	return max(1, int(state.get("star_set", {}).get("set", 1)))

static func stars_of(run) -> int:
	return run.state.get("powers", []).filter(func(id): return run.db.power_kind(id) == "star").size()

# The battles on the walk with the fewest of them.
static func fights_on(adv) -> int:
	var by_id = {}
	for n in adv.get("nodes", []):
		if not n.has("secret"):
			by_id[n["id"]] = n
	var known = {}
	var least = 9999
	for id in adv.get("start", {}).get("nodes", []):
		if by_id.has(id):
			least = min(least, _fights_from(by_id, id, known))
	return least if least < 9999 else 0

static func _fights_from(by_id, id, known) -> int:
	if known.has(id):
		return known[id]
	known[id] = 9999   # (a map never loops; if one did, the loop is no shorter way)
	var n = by_id[id]
	var further = n.get("next", []).filter(func(x): return by_id.has(x))
	var least = 0 if further.is_empty() else 9999
	for x in further:
		least = min(least, _fights_from(by_id, x, known))
	known[id] = min(9999, least + (1 if FIGHTS.has(str(n.get("type", ""))) else 0))
	return known[id]

# ---------- words ----------
static func champion_name(db, champ_id) -> String:
	return str(db.cards.get(db.champions.get(champ_id, {}).get("card", ""), {}).get("name", "your champion")).get_slice(",", 0)

static func text_of(db, champ_id, id: String, n: int) -> String:
	var e = entry(champ_id)
	match id:
		"deed": return str(e["deed"]).replace("{n}", str(n))
		"clan": return "Summon %d %s" % [n, e["clans"]]
		"feat_deed": return str(e["deed"]).replace("{n}", str(n)) + " in one battle"
		"feat_clan": return "Have %d %s on the board at once" % [n, e["clans"]]
		"feat_power": return "Grow %s to %d Power" % [champion_name(db, champ_id), n]
	return "Beat an elite or boss by Round %d" % n

# What counts, in one line under the goal.
static func rule_of(id: String) -> String:
	return "Every battle you win on this road adds up." if STEADY.has(id) else "Any win counts." if id == "feat_swift" else "Do it in one battle, and win that battle."

static func is_feat(id) -> bool:
	return FEATS.has(id)

static func gift_of(db, e, id: String) -> String:
	if not is_feat(id):
		return e["gift"]
	var ii = Prestige.tiered_id(e["gift"], 1)
	return ii if Prestige.materialize(db, ii) else e["gift"]

# ---------- the run ----------
static func take(run, goal: Dictionary):
	run.state["goal_asked"] = true
	if goal.is_empty():
		return
	run.state["goal"] = {"id": goal["id"], "n": int(goal["n"]), "have": 0, "best": 0, "text": goal["text"], "gift": goal["gift"], "done": false}

static func active(state) -> bool:
	return typeof(state.get("goal")) == TYPE_DICTIONARY and not state["goal"].is_empty()

static func running(state) -> bool:
	return active(state) and not state["goal"]["done"]

# The gift while you play under it ([] before the goal is reached): AdventureRun.season_powers.
static func powers(state) -> Array:
	return [str(state["goal"]["gift"])] if active(state) and state["goal"]["done"] else []

# How much more Nexus the enemies have because you have your gift, in percent (AdventureRun.encounter_config).
static func harder(run) -> int:
	return 0 if powers(run.state).is_empty() else int(ANSWER["boosted" if RunPressure.boosted(run) else "balanced"].get(run.answer_row(), 0))

# What the battle must count (side config "goal", goal_watch.gd).
static func watch(db, champ_id) -> Dictionary:
	var e = entry(champ_id)
	return {"counter": str(e.get("counter", "")), "clan": str(e.get("clan", "")), "champion": str(db.champions.get(champ_id, {}).get("card", ""))}

# How far the goal is with the battle `game` under way (null outside one): {"have", "n", "met"}. A feat starts again in
# every battle; feat_swift's "have" is the round.
static func standing(state, game = null, stop_type := "") -> Dictionary:
	var g = state["goal"]
	var live = 0
	if game != null and g["id"] == "feat_swift":
		return {"have": int(game.round_num), "n": int(g["n"]), "met": ["elite", "boss"].has(stop_type) and int(game.round_num) <= int(g["n"])}
	if game != null and game.aim != null:
		live = int(game.aim.value(WATCHED[g["id"]]))
	var have = int(g["have"]) + live if STEADY.has(g["id"]) else live if game != null else int(g["best"])
	return {"have": have, "n": int(g["n"]), "met": have >= int(g["n"])}

# A battle was won: what it brought goes to the goal. Returns the goal when this reached it, else {}.
# (Before AdventureRun.finish_combat, while the run still stands at the battle's stop.)
static func after_win(run, game) -> Dictionary:
	var s = run.state
	if not running(s) or game.winner != 0 or (game.aim == null and s["goal"]["id"] != "feat_swift"):
		return {}
	var g = s["goal"]
	var stop = run.current_node()
	var now = standing(s, game, str(stop.get("type", "")) if stop != null else "")
	if STEADY.has(g["id"]):
		g["have"] = now["have"]
	elif g["id"] != "feat_swift":
		g["best"] = max(int(g["best"]), now["have"])
	if not now["met"]:
		return {}
	g["done"] = true
	g["foe"] = str(stop.get("name", "")) if stop != null else ""
	return g

# ---------- the profile ----------
# A finished run: writes the reached goal down for its champion and returns what the first time pays ({} = nothing new).
static func settle(profile, state) -> Dictionary:
	if not active(state) or not state["goal"]["done"]:
		return {}
	if typeof(profile.get("personal_goals")) != TYPE_DICTIONARY:
		profile["personal_goals"] = {}
	var champ = str(state.get("champion_id", ""))
	var had = reached(profile, champ)
	if had.has(state["goal"]["id"]):
		return {}
	profile["personal_goals"][champ] = had + [state["goal"]["id"]]
	return FIRST.duplicate()

static func reached(profile, champ_id) -> Array:
	var all = profile.get("personal_goals", {}) if profile != null else {}
	var list = all.get(str(champ_id), []) if typeof(all) == TYPE_DICTIONARY else []
	return list.duplicate() if typeof(list) == TYPE_ARRAY else []
