extends RefCounted
# Monster bounties (2026-12-22, Thomas picked the idea: "track a named monster over several runs, collecting clues to
# its weakness before the big hunt"). The monsters, tools, clue lines and numbers are assets/bounties/bounties.json
# (tools/bounties_batch1.py); the pages are src/ui/bounty_board.gd and src/ui/bounty_ui.gd. No UI here.
#
# How it goes:
#   The board (Quests > Bounties) shows three monsters and you track one. Every new adventure, with any champion, has
#   fresh tracks of it at two stops (three in its own land), picked from the run's seed: finish such a stop and you
#   find a clue. Clues change nothing in the run, so shared run codes need to know nothing about them.
#   One of six hunting tools is the monster's weak spot, rolled per case. The four clues rule out 2, 1, 1 and 1 of
#   the wrong ones, and each shows one of its powers. From two clues on you may set out; the fewer clues, the more it
#   pays and the less sure the tool.
#   The hunt is a short road of its own (mode kind "hunt"): you meet the monster half way (it gets away when beaten)
#   and again in its lair. The right tool takes its hide power away and hands you cards that wound it deeply; the
#   wrong one still gives you cards, but the hide stays. A wrong tool shows itself in the first fight: it is crossed
#   out for good, and you pick another one from your pack for the lair.
#   Slaying it pays the poster and its trophy relic, and it comes back to the board later, stronger and worth more.
#   A lost hunt costs nothing but the way: every clue stays.
#
# Save: profile["bounties"] = {"seed": n, "board": [monster ids], "tracking": id, "next": {"monster", "tool"},
#   "cases": {id: {"clues": n, "tried": [tools], "fails": n, "seen": clues shown}}, "slain": {id: times}, "log": [...]}.
# Run: state["tracks"] = {"monster", "stops": [stop ids], "found": [stop ids]};
#   state["bounty_hunt"] = {"monster", "tool", "weak", "crossed": [tools], "proven": bool, "pick": bool, "slain": bool, ...}.
const MapGenerator = preload("res://src/adventure/map_generator.gd")
const RunStory = preload("res://src/progression/run_story.gd")   # moments for the run's end page
const IntroFeatures = preload("res://src/progression/intro_features.gd")   # when a new player gets the board
const PATH = "res://assets/bounties/bounties.json"
const NONE = "none"        # no enemy effect, portent, trial or living ground on the monster's stops
const LOG_MAX = 30
const EASY_DANGER = 3      # the first posters stay at or under this danger

static var _data = {}

static func data() -> Dictionary:
	if _data.is_empty():
		var d = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_data = d if typeof(d) == TYPE_DICTIONARY else {"numbers": {}, "tools": [], "monsters": []}
	return _data

static func numbers() -> Dictionary:
	return data().get("numbers", {})

static func tools() -> Array:
	return data().get("tools", [])

static func tool_ids() -> Array:
	return tools().map(func(t): return str(t["id"]))

static func tool(id) -> Dictionary:
	for t in tools():
		if t["id"] == str(id):
			return t
	return {}

static func monster(id) -> Dictionary:
	for m in data().get("monsters", []):
		if m["id"] == str(id):
			return m
	return {}

static func mode_id() -> String:
	return str(data().get("mode", ""))

# A number from words: neighbouring keys give unrelated numbers (md5, not hash()).
static func _dice(key: String) -> int:
	return key.md5_text().substr(0, 7).hex_to_int()

# `list` in an order rolled from `key`.
static func _shuffled(list: Array, key: String) -> Array:
	var keyed = list.map(func(x): return [_dice("%s|%s" % [key, x]), x])
	keyed.sort()
	return keyed.map(func(e): return e[1])

# ---------- the board ----------
static func book(profile: Dictionary) -> Dictionary:
	if typeof(profile.get("bounties")) != TYPE_DICTIONARY:
		profile["bounties"] = {}
	var b = profile["bounties"]
	for k in ["cases", "slain", "next"]:
		if typeof(b.get(k)) != TYPE_DICTIONARY:
			b[k] = {}
	for k in ["board", "log"]:
		if typeof(b.get(k)) != TYPE_ARRAY:
			b[k] = []
	if int(b.get("seed", 0)) == 0:
		b["seed"] = (int(Time.get_unix_time_from_system()) & 0x7fffffff) | 1
	return b

# Adventures a new player has to win before the board opens (0 = it is open).
static func wins_missing(profile: Dictionary) -> int:
	return IntroFeatures.wins_missing(profile, "bounties")

# The posters on the board, filled up to `posters`: the monsters you have slain least come first, the easier ones
# before you have slain any. The first poster is tracked until you choose another.
static func board(profile: Dictionary) -> Array:
	var b = book(profile)
	b["board"] = b["board"].filter(func(id): return not monster(id).is_empty())
	var fresh = b["slain"].is_empty()
	while b["board"].size() < int(numbers().get("posters", 3)):
		var pool = data().get("monsters", []).filter(func(m): return not b["board"].has(m["id"]))
		if pool.is_empty():
			break
		var best = null
		for m in pool:
			var key = [times_slain(profile, m["id"]), 1 if fresh and int(m["danger"]) > EASY_DANGER else 0,
				_dice("poster|%d|%s|%d" % [int(b["seed"]), m["id"], b["log"].size()])]
			if best == null or key < best[0]:
				best = [key, m["id"]]
		b["board"].append(best[1])
	if not b["board"].has(str(b.get("tracking", ""))) and not b["board"].is_empty():
		b["tracking"] = b["board"][0]
	return b["board"]

static func tracking(profile: Dictionary) -> String:
	board(profile)
	return str(book(profile).get("tracking", ""))

static func track(profile: Dictionary, id) -> bool:
	if not board(profile).has(str(id)):
		return false
	book(profile)["tracking"] = str(id)
	return true

static func times_slain(profile: Dictionary, id) -> int:
	return int(book(profile)["slain"].get(str(id), 0))

# How often it has come back stronger (numbers max_rank at most).
static func rank(profile: Dictionary, id) -> int:
	return min(times_slain(profile, id), int(numbers().get("max_rank", 5)))

# ---------- a case: the clues ----------
static func case_of(profile: Dictionary, id) -> Dictionary:
	var cases = book(profile)["cases"]
	if typeof(cases.get(str(id))) != TYPE_DICTIONARY:
		cases[str(id)] = {"clues": 0, "tried": [], "fails": 0, "seen": 0}
	return cases[str(id)]

static func clue_total() -> int:
	return numbers().get("rules_out", []).size()

static func clues(profile: Dictionary, id) -> int:
	return clampi(int(case_of(profile, id).get("clues", 0)), 0, clue_total())

static func _case_key(profile, id) -> String:
	return "case|%d|%s|%d" % [int(book(profile)["seed"]), id, times_slain(profile, id)]

# The tool it fears, rolled for this case (a slain monster comes back with another roll).
static func weakness(profile: Dictionary, id) -> String:
	var ids = tool_ids()
	return ids[_dice(_case_key(profile, id)) % ids.size()] if not ids.is_empty() else ""

# Clue n (1 to clue_total): the tools it rules out, a line for each, the power it shows, and (when only one tool is
# left after it) what it fears.
static func clue(profile: Dictionary, id, n: int) -> Dictionary:
	var weak = weakness(profile, id)
	var key = _case_key(profile, id)
	var wrong = _shuffled(tool_ids().filter(func(t): return t != weak), key)
	var steps = numbers().get("rules_out", [])
	var at = 0
	for i in range(n - 1):
		at += int(steps[i])
	var out = {"n": n, "rules_out": wrong.slice(at, at + int(steps[n - 1])), "lines": [], "power": power_shown(monster(id), n), "found": ""}
	for t in out["rules_out"]:
		var lines = tool(t).get("ruled_out", [""])
		out["lines"].append(str(lines[_dice("%s|line|%s" % [key, t]) % lines.size()]))
	if at + out["rules_out"].size() >= wrong.size():
		out["found"] = weak
		out["lines"].append(str(tool(weak).get("found", "")))
	return out

# The power clue n shows: its two powers, its hide in between, its rage last.
static func power_shown(m: Dictionary, n: int) -> String:
	var order = powers_of(m)
	return str(order[n - 1]) if n >= 1 and n <= order.size() else ""

static func powers_of(m: Dictionary) -> Array:
	return [m["powers"][0], m["hide"], m["powers"][1], m["rage"]] if not m.is_empty() else []

static func powers_known(profile: Dictionary, id) -> Array:
	return powers_of(monster(id)) if times_slain(profile, id) > 0 else powers_of(monster(id)).slice(0, clues(profile, id))

# Tools you know are wrong: ruled out by a clue or tried on a hunt.
static func ruled_out(profile: Dictionary, id) -> Array:
	var out = []
	for n in range(1, clues(profile, id) + 1):
		out += clue(profile, id, n)["rules_out"]
	for t in case_of(profile, id).get("tried", []):
		if not out.has(t):
			out.append(t)
	return out

static func tools_left(profile: Dictionary, id) -> Array:
	var gone = ruled_out(profile, id)
	return tool_ids().filter(func(t): return not gone.has(t))

static func can_hunt(profile: Dictionary, id) -> bool:
	return clues(profile, id) >= int(numbers().get("hunt_at", 2))

# Percent more pay for setting out before every clue is in.
static func early_percent(profile: Dictionary, id) -> int:
	return int(numbers().get("early", {}).get(str(clues(profile, id)), 0))

# What slaying it pays (a reward bundle, Progression.apply_run), its rank and early pay included.
static func pay(profile: Dictionary, id) -> Dictionary:
	var danger = int(monster(id).get("danger", 3))
	var mult = (1.0 + rank(profile, id) * int(numbers().get("rank_pay", 0)) / 100.0) * (1.0 + early_percent(profile, id) / 100.0)
	var out = {"fragments": 15 + 5 * danger, "gemstones": 20 + 15 * danger, "stardust": 40 + 25 * danger, "wild_fragments": 2 * danger}
	for k in out:
		out[k] = int(round(out[k] * mult))
	out["star_crystals"] = 2 if danger >= 5 else 1
	return out

# ---------- fresh tracks in a run ----------
# At a new run's start (main, setting monster_bounties): marks the stops where the tracked monster left tracks.
static func mark(profile: Dictionary, run) -> Array:
	run.state.erase("tracks")
	if wins_missing(profile) > 0 or run.state.has("guided") or is_hunt(run) or run.adventure().has("ladder"):
		return []
	var id = tracking(profile)
	var missing = clue_total() - clues(profile, id)
	if monster(id).is_empty() or missing <= 0:
		return []
	var home = monster(id)["regions"].has(str(run.adventure().get("region", "")))
	var stops = track_stops(run.adventure(), min(missing, int(numbers().get("home_tracks" if home else "tracks", 2))), "%d|%s" % [int(run.state.get("seed", 0)), id])
	if not stops.is_empty():
		run.state["tracks"] = {"monster": id, "stops": stops, "found": []}
	return stops

# `count` stops in different columns of the map: never the first ones, a boss, a hidden stop or the end of a road.
static func track_stops(adv: Dictionary, count: int, key: String) -> Array:
	var first = adv.get("start", {}).get("nodes", [])
	var columns = {}
	for n in adv.get("nodes", []):
		if first.has(n["id"]) or n.has("secret") or n.get("next", []).is_empty() or str(n.get("type", "")) == "boss":
			continue
		var x = int(n.get("x", 0))
		columns[x] = columns.get(x, []) + [str(n["id"])]
	var out = []
	for x in _shuffled(columns.keys(), "tracks|" + key).slice(0, count):
		out.append(_shuffled(columns[x], "track_stop|" + key)[0])
	return out

# Fresh tracks at this stop, not looked at yet: the monster's id, else "".
static func tracks_at(state: Dictionary, stop_id) -> String:
	var t = state.get("tracks", {})
	return str(t["monster"]) if t.get("stops", []).has(str(stop_id)) and not t.get("found", []).has(str(stop_id)) else ""

# A stop is done (AdventureRun._finish_node): its tracks have been read.
static func after_stop(state: Dictionary, stop_id):
	if tracks_at(state, stop_id) != "":
		state["tracks"]["found"].append(str(stop_id))
		RunStory.note(state, "tracks", {"name": monster(state["tracks"]["monster"])["name"]}, "bounty:" + str(state["tracks"]["monster"]))

# Moves what the run has found out onto the profile: clues, and tools that turned out wrong. Safe to call at any time
# (main.save_run does), so an abandoned run keeps them. Returns true when the profile changed.
static func bank(profile: Dictionary, state: Dictionary) -> bool:
	var changed = false
	var t = state.get("tracks", {})
	var found = t.get("found", []).size() - int(t.get("banked", 0))
	if found > 0 and not monster(t["monster"]).is_empty():
		var c = case_of(profile, t["monster"])
		c["clues"] = min(clue_total(), int(c.get("clues", 0)) + found)
		t["banked"] = t["found"].size()
		changed = true
	var h = state.get("bounty_hunt", {})
	for tool_id in h.get("crossed", []):
		var tried = case_of(profile, h["monster"])["tried"]
		if not bool(h.get("slain", false)) and not tried.has(tool_id):
			tried.append(tool_id)
			changed = true
	return changed

# The next clue you have not been shown yet (about monster `only`, or any): {"monster", "clue"}, {} when there is none.
static func news(profile: Dictionary, only := "") -> Dictionary:
	for id in book(profile)["cases"]:
		if only != "" and id != only:
			continue
		var c = case_of(profile, id)
		if not monster(id).is_empty() and int(c.get("seen", 0)) < clues(profile, id):
			return {"monster": id, "clue": clue(profile, id, int(c["seen"]) + 1)}
	return {}

static func saw_news(profile: Dictionary, id):
	var c = case_of(profile, id)
	c["seen"] = min(clues(profile, id), int(c.get("seen", 0)) + 1)

# ---------- setting out ----------
# The monster and tool chosen on the board, for the next hunt.
static func prepare(profile: Dictionary, id, tool_id) -> String:
	var why = ""
	if not board(profile).has(str(id)):
		why = "That monster is not on your board."
	elif not can_hunt(profile, id):
		why = "Find %d more clue%s first." % [int(numbers()["hunt_at"]) - clues(profile, id), "" if int(numbers()["hunt_at"]) - clues(profile, id) == 1 else "s"]
	elif not tools_left(profile, id).has(str(tool_id)):
		why = "You know that tool does not work."
	book(profile)["next"] = {"monster": str(id), "tool": str(tool_id)} if why == "" else {}
	return why

static func why_not_hunt(profile: Dictionary) -> String:
	var n = book(profile)["next"]
	return "" if not monster(n.get("monster", "")).is_empty() and board(profile).has(n["monster"]) and can_hunt(profile, n["monster"]) else "Choose a monster on the bounty board first."

# The hunt's road (Modes.build). Without a choice made (tools, the content check) it hunts the board's first monster.
static func build_hunt(db, profile: Dictionary, opts: Dictionary, seed_value: int) -> Dictionary:
	var n = book(profile)["next"]
	var id = str(n.get("monster", ""))
	if monster(id).is_empty():
		id = tracking(profile)
	var tool_id = str(n.get("tool", ""))
	if tool(tool_id).is_empty():
		tool_id = tools_left(profile, id)[0]
	var hunt = {"monster": id, "tool": tool_id, "weak": weakness(profile, id), "known": ruled_out(profile, id), "rank": rank(profile, id)}
	return hunt_road(db, hunt, opts, seed_value, pay(profile, id))

static func hunt_road(db, hunt: Dictionary, opts: Dictionary, seed_value: int, reward: Dictionary) -> Dictionary:
	var m = monster(hunt["monster"])
	var o = opts.duplicate(true)
	o.merge({"hunt": true, "name": "The hunt for " + str(m["name"]), "region": str(m["regions"][0]), "description": str(m["about"]),
		"difficulty": clampi(int(m["danger"]), 1, 5)}, true)
	var adv = MapGenerator.new(db).generate(seed_value, o)
	for k in ["giants", "hunter", "rival", "night", "monsters"]:   # one monster on this road is enough, and a hunt is over before dark
		adv[k] = false
	adv["foes"] = "region"
	adv["hunt"] = hunt.duplicate(true)
	adv["rewards"] = {"win": reward, "loss": {"fragments": 4, "stardust": 10}}
	for n in adv["nodes"]:
		if n["type"] == "boss":
			_place(db, n, m, int(hunt.get("rank", 0)), n["next"].is_empty())
	return adv

static func _place(db, n: Dictionary, m: Dictionary, rank_now: int, lair: bool):
	var size = numbers().get("lair" if lair else "sighting", [30, 5])
	var nexus = (int(size[0]) + int(size[1]) * int(m["danger"])) * (1.0 + rank_now * int(numbers().get("rank_nexus", 0)) / 100.0)
	var enemy = {"nexus": int(round(nexus)), "powers": (m["powers"] if lair else m["powers"].slice(0, 1)) + [m["hide"]], "personality": "boss", "fixed": true,
		"bounty": m["id"], "phase": m["rage"] if lair else NONE}
	for k in ["effect", "portent", "battlefield", "trial", "mission"]:
		enemy[k] = NONE
	var foe = db.foes.get(str(m["foe"]), {})   # it leads the beasts of its land
	for k in ["cards", "personality", "ai_weights"]:
		if foe.has(k):
			enemy[k] = foe[k].duplicate() if typeof(foe[k]) in [TYPE_ARRAY, TYPE_DICTIONARY] else foe[k]
	if not enemy.has("cards"):
		for k in ["cards", "deck"]:
			if n["enemy"].has(k):
				enemy[k] = n["enemy"][k]
	n["enemy"] = enemy
	n["name"] = m["name"]
	n["description"] = str(m["growls"][1 if lair else 0])
	n["lair"] = lair
	n.erase("music_region")

# ---------- on the hunt ----------
static func is_hunt(run) -> bool:
	return run.adventure().has("hunt")

# The hunt's own notes in the run's state ({} for any other run).
static func hunt(run) -> Dictionary:
	if typeof(run.state.get("bounty_hunt")) == TYPE_DICTIONARY:
		return run.state["bounty_hunt"]
	if not is_hunt(run):
		return {}
	var h = run.adventure()["hunt"].duplicate(true)
	h.merge({"crossed": [], "proven": false, "pick": false, "slain": false})
	run.state["bounty_hunt"] = h
	return h

# The monster at a stop ({} for any other enemy).
static func of_enemy(enemy) -> Dictionary:
	return monster(enemy["bounty"]) if typeof(enemy) == TYPE_DICTIONARY and enemy.has("bounty") else {}

static func right_tool(h: Dictionary) -> bool:
	return str(h.get("tool", "")) == str(h.get("weak", ""))

# The monster's fight (AdventureRun.encounter_config): your hunting kit, and no hide against the right tool.
static func arm(run, n, config: Dictionary):
	var m = of_enemy(n.get("enemy"))
	var h = hunt(run)
	if m.is_empty() or h.is_empty():
		return
	var right = right_tool(h)
	if right:
		config["enemy"]["powers"].erase(m["hide"])
	var lair = bool(n.get("lair", false))
	var bite = 1.0 + (int(numbers()["bite"][1 if lair else 0]) + int(numbers()["rank_bite"]) * int(h.get("rank", 0))) / 100.0
	var mult = config["enemy"].get("power_mult", {"unit_stats": 1.0, "champion_stats": 1.0, "effects": 1.0}).duplicate()
	for k in mult:
		mult[k] = float(mult[k]) * bite
	config["enemy"]["power_mult"] = mult
	if lair:
		config["enemy"]["gems"] = min(10, int(config["enemy"].get("gems", 1)) + int(numbers()["lair_gems"]))
	var kit = str(tool(h["tool"]).get("kit" if right else "kit_dud", ""))
	if run.db.powers.has(kit) and not config["player"]["powers"].has(kit):
		config["player"]["powers"] = config["player"]["powers"] + [kit]
	config["bounty"] = {"monster": m["id"], "tool": h["tool"], "right": right, "lair": lair}

# After a won fight against it.
static func won(run, n):
	var m = of_enemy(n.get("enemy")) if n != null else {}
	var h = hunt(run)
	if m.is_empty() or h.is_empty() or typeof(run.state.get("fight")) == TYPE_DICTIONARY:
		return
	_tried(h)
	if bool(n.get("lair", false)):
		h["slain"] = true
		RunStory.note(run.state, "bounty", {"name": m["name"], "how": ("It feared the %s, and you had one with you." if right_tool(h) else "The %s did nothing to it. You brought it down all the same.") % tool_name(h["tool"])},
			"relic:" + str(m["trophy"]))
		h["pick"] = false
		if run.db.relics.has(m["trophy"]) and not run.state["relics_found"].has(m["trophy"]):
			run.state["relics_found"].append(m["trophy"])
	elif not bool(h["proven"]):
		h["pick"] = true

static func lost(run, n):
	if n != null and not of_enemy(n.get("enemy")).is_empty():
		_tried(hunt(run))

# The fight has shown whether the tool works.
static func _tried(h: Dictionary):
	if h.is_empty():
		return
	h["proven"] = right_tool(h)
	if not h["proven"] and not h["crossed"].has(h["tool"]):
		h["crossed"].append(h["tool"])

# The tools still worth trying on this hunt.
static func pack_tools(h: Dictionary) -> Array:
	return tool_ids().filter(func(t): return not h.get("known", []).has(t) and not h.get("crossed", []).has(t))

static func choose_tool(run, tool_id) -> bool:
	var h = hunt(run)
	if not bool(h.get("pick", false)) or not pack_tools(h).has(str(tool_id)):
		return false
	h["tool"] = str(tool_id)
	h["pick"] = false
	return true

# ---------- after the hunt ----------
# The finished run on the profile (main._apply_run_result). Returns what the end page says, {} for any other run.
static func settle(profile: Dictionary, state: Dictionary, now = 0) -> Dictionary:
	bank(profile, state)
	var h = state.get("bounty_hunt", {})
	if h.is_empty() or monster(h.get("monster", "")).is_empty():
		return {}
	var id = str(h["monster"])
	var b = book(profile)
	b["next"] = {}
	var out = {"monster": id, "slain": bool(h.get("slain", false)), "tool": str(h.get("tool", "")), "right": right_tool(h)}
	if not out["slain"]:
		case_of(profile, id)["fails"] = int(case_of(profile, id).get("fails", 0)) + 1
		return out
	b["slain"][id] = times_slain(profile, id) + 1
	b["cases"].erase(id)
	b["board"].erase(id)
	b["log"].append({"monster": id, "champion": str(state.get("champion_id", "")), "tool": out["tool"], "at": int(now)})
	while b["log"].size() > LOG_MAX:
		b["log"].pop_front()
	out["times"] = times_slain(profile, id)
	board(profile)
	return out

# ---------- words ----------
static func tool_name(id) -> String:
	return str(tool(id).get("name", "tool"))

# What a stop of the map means for the bounty ("" for most): fresh tracks, or the monster itself.
static func stop_text(run, n: Dictionary) -> String:
	var tracked = tracks_at(run.state, n["id"])
	if tracked != "":
		return "Fresh tracks of %s. Finish this stop to find a clue." % monster(tracked)["name"]
	var m = of_enemy(n.get("enemy"))
	var h = hunt(run)
	if m.is_empty() or h.is_empty():
		return ""
	var bring = "You bring the %s. " % tool_name(h["tool"])
	if not bool(n.get("lair", false)):
		return bring + "This fight shows whether %s fears it. Beaten here, it flees to its lair." % m["name"]
	return bring + ("It fears it: its hide is open." if h["proven"] else "Slay it here to earn the bounty.")

# One line over the map ("" = nothing to say): how many fresh tracks wait on this road, or how the hunt stands.
static func map_text(run) -> String:
	var state = run.state
	var t = state.get("tracks", {})
	var left = t.get("stops", []).filter(func(id): return not state.get("completed", []).has(id)).size()
	if left > 0:
		return "Fresh tracks of %s: %d stop%s on this road." % [monster(t["monster"]).get("name", ""), left, "" if left == 1 else "s"]
	var h = hunt(run)
	if h.is_empty() or bool(h["slain"]):
		return ""
	return "%s fears the %s. Track it to its lair." % [monster(h["monster"])["name"], tool_name(h["tool"])] if h["proven"] \
		else "You hunt %s with the %s." % [monster(h["monster"])["name"], tool_name(h["tool"])]

# The same in two or three words, for its chip on the map (src/ui/map_notes.gd).
static func map_short(run) -> String:
	var state = run.state
	var t = state.get("tracks", {})
	var left = t.get("stops", []).filter(func(id): return not state.get("completed", []).has(id)).size()
	if left > 0:
		return "Tracks: %d stop%s" % [left, "" if left == 1 else "s"]
	var h = hunt(run)
	return "" if h.is_empty() or bool(h["slain"]) else "Hunting %s" % monster(h["monster"])["name"]

# What the monster does at a moment of its fight (the speech bubble; it growls, it doesn't talk). The first meeting
# shows at once whether the tool works.
static func speech(run, n, moment: String) -> String:
	var m = of_enemy(n.get("enemy")) if n != null else {}
	var h = hunt(run)
	if m.is_empty() or h.is_empty():
		return ""
	var with = tool_name(h["tool"])
	match moment:
		"intro":
			if h["proven"]:
				return "It knows the %s. It will not run this time, and its hide lies open." % with
			if right_tool(h):
				return "It sees the %s and shrinks back. Its hide lies open!" % with
			return "It sniffs at the %s and comes on. Its hide holds." % with
		"phase":
			return str(m["growls"][1])
		"defeat":
			return "It falls, and the ground shakes." if bool(n.get("lair", false)) else "It breaks away, bleeding, toward its lair."
		"win":
			return "It turns its back on you and walks off."
	return ""

# The end page's lines, [tag, text], for the finished run's state.
static func result_lines(db, state: Dictionary) -> Array:
	var out = []
	var r = state.get("result", {}).get("bounty", {})
	if typeof(r) == TYPE_DICTIONARY and not monster(r.get("monster", "")).is_empty():
		var m = monster(r["monster"])
		if r["slain"]:
			out.append(["BOUNTY PAID", "%s is slain. Its trophy is yours: %s. It will be back on the board some day, stronger and worth more." % [m["name"],
				db.relics.get(m["trophy"], {}).get("name", "a trophy relic")]])
		else:
			out.append(["THE HUNT", "%s got away. You keep every clue: set out again when you are ready." % m["name"]])
	var found = state.get("tracks", {}).get("found", []).size()
	if found > 0:
		out.append(["CLUES", "You found %d clue%s about %s. See Quests > Bounties." % [found, "" if found == 1 else "s", monster(state["tracks"]["monster"]).get("name", "")]])
	return out
