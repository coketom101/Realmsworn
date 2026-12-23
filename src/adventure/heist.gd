extends RefCounted
# Heist runs (2026-12-22, Thomas's list of new modes): a short map with a vault near its end. After every fight you win
# you may lift one piece of loot into your bag, and every fight, every loud piece and every long battle raises the
# ALARM, which makes the enemies still ahead stronger. From the second win on you may leave at any stop: while the
# place is quiet you slip out without a fight, later the captain of the guard waits at the way out. Get out and the
# whole bag is paid; a lost fight costs the dearest piece (when a revive gets you up again) or, without one, the whole
# bag (XP and the relics found on the way stay yours, as in any run).
# Rules only, no UI (that is src/ui/heist_ui.gd). Numbers, loot and jobs: assets/heists/heists.json; the modes that use
# them: content/base/modes/heists.json (kind "heist"). Everything rolled comes from the run's seed, so a run code
# replays the same job and the same loot. Everything of a run lives in state["heist"] = {"alarm", "bag": [{"id", "depth",
# "pays", ("relic")}], "loot" (the mode's worth multiplier), ("power_per": stronger enemies too, % per alarm point), "job", ("rise": what the last win added, with the reasons)}.
# AdventureRun asks: cast (a run starts), on_win, percent/dress_enemy (encounter_config), offer/take (its "haul" reward),
# leave (enter the way out), xp_share. Progression.apply_run asks settle, which pays the bag or empties it.
const RunStory = preload("res://src/progression/run_story.gd")
const FILE = "res://assets/heists/heists.json"
const KIND = "heist"     # the mode kind and the state's key
const OFFER = "haul"     # the reward kind of a loot page
const EXIT = "way_out"   # the id of the map's last stop
const VAULT = "vault"    # and of the vault

static var _data = null

static func data() -> Dictionary:
	if _data == null:
		_data = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	return _data

# ---------- the job and its map (MapGenerator, Modes) ----------
# The job of a seed: one of the nine regions' places.
static func job_of(seed_value) -> Dictionary:
	var jobs = data()["jobs"]
	return jobs[_hash("job|%d" % int(seed_value)) % jobs.size()]

static func job(state) -> Dictionary:
	for j in data()["jobs"]:
		if j["id"] == str(state.get("heist", {}).get("job", "")):
			return j
	return data()["jobs"][0]

# What the generator is told: the place's own name, words and region.
static func opts(mode, seed_value) -> Dictionary:
	var j = job_of(seed_value)
	return {"heist": true, "name": "%s: %s" % [mode.get("name", "Heist"), j["name"]], "description": j["text"], "region": j["region"]}

# Stop types per column: in quietly, someone inside, then deeper. Seven or eight stops with three fights before the vault.
static func layout() -> Array:
	return [["power"], ["encounter"], ["champion"], ["elite", "encounter"], ["shop", "healer"], ["encounter", "elite"],
		["power", "champion_item"], ["boss"], ["elite"]]

# Enemies of the job's own region first, where the loaded adventures have some.
static func locals(src, region) -> void:
	for kind in ["encounter", "elite", "boss"]:
		var own = src[kind].filter(func(e): return str(e.get("home", "")) == region)
		if own.size() >= 2:
			src[kind] = own

# The finished map's own words: the vault and the way out.
static func dress_map(nodes) -> void:
	var words = {"n0_0": ["Case the Place", "Watch the doors, learn the rounds, and find what will help."], "n2_0": ["Inside Help", "Someone on the inside has a grudge and a spare key."],
		"n4_0": ["The Fence", "Spend your gold here. For a little more, the fence can also calm the watch down."], "n4_1": ["The Attic", "Rest here, or lie low until they stop looking."],
		"n6_0": ["The Guard's Locker", "Nobody will miss it tonight."], "n6_1": ["The Armoury", "Choose an item for one of your champion cards."]}
	var names = {}
	for n in nodes:
		if words.has(n["id"]):
			n["name"] = words[n["id"]][0]
			n["description"] = words[n["id"]][1]
		if n["type"] == "boss":
			names[n["id"]] = VAULT
			n["description"] = "It guards the vault. Beat it for a champion item, a power and the best loot in the place."
		elif n["next"].is_empty():
			names[n["id"]] = EXIT
			n["name"] = "The Captain of the Guard"
			n["description"] = "The last door out. While the place is quiet, nobody stands here."
			n["reward"] = {}
			n["enemy"]["fixed"] = true
			n["enemy"]["mission"] = "none"   # a straight fight: no mission and no wild monster between you and the door
			n["enemy"]["monster"] = "none"
	for n in nodes:
		n["id"] = names.get(n["id"], n["id"])
		n["next"] = n["next"].map(func(id): return names.get(id, id))

# ---------- the run ----------
static func on(state) -> bool:
	return typeof(state.get("heist")) == TYPE_DICTIONARY

# A run of this mode has begun.
static func cast(run) -> void:
	var g = run.state.get("generated", {})
	if str(run.state.get("mode", "")) == KIND and typeof(g) == TYPE_DICTIONARY and typeof(g.get("heist")) == TYPE_DICTIONARY:
		run.state["heist"] = {"alarm": 0, "bag": [], "job": str(g["heist"].get("job", "")), "loot": float(g["heist"].get("loot", 1.0))}
		if g["heist"].has("power_per"):
			run.state["heist"]["power_per"] = int(g["heist"]["power_per"])

static func alarm(state) -> int:
	return int(state.get("heist", {}).get("alarm", 0))

static func alarm_max() -> int:
	return int(data()["alarm"]["max"])

static func stage_at(level) -> Dictionary:
	var out = data()["stages"][0]
	for s in data()["stages"]:
		if int(level) >= int(s["from"]):
			out = s
	return out

static func stage(state) -> Dictionary:
	return stage_at(alarm(state))

static func quiet(state) -> bool:
	return alarm(state) <= int(data()["alarm"]["quiet_to"])

# Percent more Nexus every enemy still ahead starts with.
static func percent_at(level) -> int:
	return max(0, int(level) - int(data()["alarm"]["quiet_to"])) * int(data()["alarm"]["nexus_per"])

# How much stronger their units and effects are, in a mode whose alarm bites harder (its "power_per").
static func power_at(state, level) -> int:
	return max(0, int(level) - int(data()["alarm"]["quiet_to"])) * int(state["heist"].get("power_per", 0))

static func percent(state) -> int:
	return percent_at(alarm(state)) if on(state) else 0

static func _raise(state, by) -> void:
	state["heist"]["alarm"] = clamp(alarm(state) + int(by), 0, alarm_max())

# A stage's guards on the enemy's board and its extra mana gems.
static func dress_enemy(run, enemy) -> void:
	if not on(run.state):
		return
	var s = stage(run.state)
	if int(s["gems"]) > 0:
		enemy["gems"] = min(10, int(enemy.get("gems", 1)) + int(s["gems"]))
	var pct = power_at(run.state, alarm(run.state))
	if pct > 0:
		var pm = enemy.get("power_mult", {"unit_stats": 1.0, "champion_stats": 1.0, "effects": 1.0}).duplicate()
		for k in ["unit_stats", "champion_stats", "effects"]:
			pm[k] = float(pm.get(k, 1.0)) * (1.0 + pct / 100.0)
		enemy["power_mult"] = pm
	for i in range(int(s["guard"])):
		var g = guard_card(run.db, enemy, "%d|%s|%d" % [int(run.state.get("seed", 0)), run.state.get("node", ""), i])
		if g != "":
			enemy["board"] = enemy.get("board", []) + [g]

# A cheap follower of the enemy's own deck stands guard ("" when it has none).
static func guard_card(db, enemy, salt) -> String:
	var ids = {}
	for id in (enemy["cards"] if enemy.has("cards") else db.deck_list(enemy["deck"])):
		var c = db.cards.get(id, {})
		if c.get("type", "") == "unit" and not c.get("champion", false) and int(c.get("cost", 0)) in [2, 3]:
			ids[id] = true
	var list = ids.keys()
	list.sort()
	return list[_hash("guard|" + salt) % list.size()] if not list.is_empty() else ""

# A battle is won: the alarm goes up. `rounds` = how long it took (state combat "rounds", 0 = not known).
static func on_win(run, n) -> void:
	if not on(run.state) or n == null or typeof(run.state.get("fight")) == TYPE_DICTIONARY:
		return
	var a = data()["alarm"]
	var before = alarm(run.state)
	var why = [["The fight", int(a.get(str(n.get("type", "")), 1))]]
	var cmb = run.state.get("combat", {})
	if typeof(cmb) == TYPE_DICTIONARY and int(cmb.get("rounds", 0)) >= int(a["loud_from"]):
		why.append(["It took %d rounds" % int(cmb["rounds"]), int(a["loud"])])
	for w in why:
		_raise(run.state, w[1])
	run.state["heist"]["rise"] = {"from": before, "to": alarm(run.state), "why": why}
	run._log("Alarm %d" % alarm(run.state))

# ---------- the loot ----------
# The three pieces a win offers: one of each noise, or what the vault holds. Rolled from the seed and the stop.
static func offer(run) -> Array:
	if str(run.state.get("node", "")) == VAULT:
		return data()["vault"].map(func(p): return p["id"])
	var out = []
	for noise in [0, 1, 2]:
		var pool = data()["loot"].filter(func(p): return int(p["noise"]) == noise)
		out.append(pool[_hash("loot|%d|%s|%d" % [int(run.state.get("seed", 0)), run.state.get("node", ""), noise]) % pool.size()]["id"])
	return out

# Is a loot page due after this win? (Never at the way out: you are leaving.)
static func offers_at(run, n) -> bool:
	return on(run.state) and n != null and str(n.get("id", "")) != EXIT

static func piece(id) -> Dictionary:
	for p in data()["loot"] + data()["vault"]:
		if p["id"] == str(id):
			return p
	return {}

# What a piece is worth if you lift it now: {currency: amount}, more the deeper you are.
static func worth(run, id) -> Dictionary:
	var depth = data()["depth"]
	var d = 1.0 if str(run.state.get("node", "")) == VAULT else float(depth[clamp(int(run.state["stats"]["wins"]) - 1, 0, depth.size() - 1)])
	var out = {}
	for k in piece(id).get("pays", {}):
		var times = d * float(run.state["heist"].get("loot", 1.0))
		out[k] = max(1, int(round(float(piece(id)["pays"][k]) * times)))
	return out

# The relic inside the vault's reliquary: a fixed roll of the seed among rare and epic relics this champion can wear.
static func relic_of(run) -> String:
	var ids = run.db.relics.keys().filter(func(id):
		var r = run.db.relics[id]
		return str(r.get("rarity", "")) in ["rare", "epic"] and not str(id).contains("+") and r.get("universal", false) and not r.get("trophy", false) and run.why_no_relic(id) == "")
	ids.sort()
	return ids[_hash("relic|%d" % int(run.state.get("seed", 0))) % ids.size()] if not ids.is_empty() else ""

static func take(run, id) -> void:
	var p = piece(id)
	if p.is_empty() or not on(run.state):
		return
	var got = {"id": str(id), "pays": worth(run, id)}
	if p.get("relic", false):
		got["relic"] = relic_of(run)
	run.state["heist"]["bag"].append(got)
	_raise(run.state, int(p["noise"]))
	run._log("Lifted: %s (alarm %d)" % [p["name"], alarm(run.state)])

# Everything in the bag: {currency: amount}.
static func bag_total(state) -> Dictionary:
	var out = {}
	for b in state.get("heist", {}).get("bag", []):
		for k in b.get("pays", {}):
			out[k] = int(out.get(k, 0)) + int(b["pays"][k])
	return out

static func bag_relics(state) -> Array:
	return state.get("heist", {}).get("bag", []).map(func(b): return str(b.get("relic", ""))).filter(func(r): return r != "")

# One number for "best haul": stardust counts 1, the scarcer things more.
const VALUE = {"stardust": 1.0, "gemstones": 2.0, "fragments": 2.5, "star_crystals": 40.0}
static func bag_value(state) -> int:
	var v = 0.0
	for b in state.get("heist", {}).get("bag", []):
		v += piece_value(b)
	return int(round(v))

static func piece_value(b: Dictionary) -> float:
	var v = 40.0 if str(b.get("relic", "")) != "" else 0.0
	for k in b.get("pays", {}):
		v += float(VALUE.get(k, 1.0)) * int(b["pays"][k])
	return v

# The dearest piece in the bag: what a lost fight would cost you ({} with an empty bag).
static func dearest(state) -> Dictionary:
	var best = {}
	for b in state.get("heist", {}).get("bag", []):
		if best.is_empty() or piece_value(b) > piece_value(best):
			best = b
	return best

# Beaten, but up again (a revive): you got away, and the dearest piece did not.
static func on_revive(run) -> void:
	var b = dearest(run.state)
	if b.is_empty():
		return
	run.state["heist"]["bag"].erase(b)
	run._log("Dropped: " + str(piece(b["id"]).get("name", "")))
	RunStory.note(run.state, "heist_drop", {"name": str(piece(b["id"]).get("name", ""))}, "heist:" + str(b["id"]))

# ---------- calming them down ----------
# The attic (a healer stop): lie low in place of the rest. The fence (a shop): pay once per stop.
static func can_lie_low(run) -> bool:
	return on(run.state) and run.state["status"] == "healer" and alarm(run.state) > 0

static func lie_low(run) -> bool:
	if not can_lie_low(run):
		return false
	_raise(run.state, -int(data()["lay_low"]))
	run._log("Lay low: alarm %d" % alarm(run.state))
	run._finish_node()
	return true

static func bribe_price() -> int:
	return int(data()["bribe"]["gold"])

static func why_no_bribe(run) -> String:
	if not on(run.state) or run.state["status"] != "shop":
		return "There is nobody to bribe here."
	if str(run.state["heist"].get("bribed", "")) == str(run.state["node"]):
		return "They have taken your gold already."
	if alarm(run.state) <= 0:
		return "Nobody is looking for you."
	return "" if int(run.state["gold"]) >= bribe_price() else "You need %d gold." % bribe_price()

static func bribe(run) -> bool:
	if why_no_bribe(run) != "":
		return false
	run.state["gold"] = int(run.state["gold"]) - bribe_price()
	run.state["heist"]["bribed"] = str(run.state["node"])
	_raise(run.state, -int(data()["bribe"]["alarm"]))
	run._log("Bribed the watch: alarm %d" % alarm(run.state))
	return true

# ---------- leaving ----------
static func why_not_leave(run) -> String:
	if not on(run.state) or run.state["status"] != "map":
		return "You can only leave from the map."
	var left = int(data()["min_wins"]) - int(run.state["stats"]["wins"])
	return "" if left <= 0 else "Win %d more fight%s before you can leave." % [left, "" if left == 1 else "s"]

# Runs for it from anywhere on the map: straight to the way out. A quiet place lets you slip through.
static func leave(run) -> bool:
	if why_not_leave(run) != "":
		return false
	return go_out(run)

static func go_out(run) -> bool:
	run.state["heist"]["left_at"] = int(run.state["stats"]["wins"])
	if not quiet(run.state):
		return run._open_stop(EXIT)
	run.state["node"] = EXIT
	run.state["offer"] = {}
	run.state["heist"]["clean"] = true
	run._log("Slipped out unseen")
	run._finish_node()
	return true

# A short job pays a share of the map's completion XP: by fights won, of all five.
static func xp_share(state) -> float:
	return clamp(float(state["stats"]["wins"]) / 5.0, 0.2, 1.0) if on(state) else 1.0

# The run is over (Progression.apply_run, once): out with the bag, or caught without it. The vault's treasure and what
# you stole from its boss go the same way.
static func settle(state) -> void:
	if not on(state) or state["heist"].has("settled"):
		return
	var won = str(state.get("status", "")) == "won"
	state["heist"]["settled"] = "out" if won else "caught"
	if not won:
		state["loot_claimed"] = []
		return
	var pay = state["generated"].get("rewards", {}).get("win", {}).duplicate(true)
	var total = bag_total(state)
	for k in total:
		pay[k] = int(pay.get(k, 0)) + int(total[k])
	pay["relics"] = pay.get("relics", []) + bag_relics(state)
	state["generated"]["rewards"]["win"] = pay
	var best = dearest(state)
	if not best.is_empty():
		var n = state["heist"]["bag"].size()
		RunStory.note(state, "heist_out", {"name": str(piece(best["id"]).get("name", "")), "how": "You slipped out" if state["heist"].get("clean", false) else "You fought your way out",
			"n": "%d piece%s" % [n, "" if n == 1 else "s"], "value": bag_value(state)}, "heist:" + str(best["id"]))

# What the mode's record keeps of a finished run (Modes.finish).
static func record(r, state) -> Dictionary:
	var out = {"value": bag_value(state) if state["heist"].get("settled", "") == "out" else 0, "clean": bool(state["heist"].get("clean", false)),
		"vault": state.get("completed", []).has(VAULT)}
	out["best"] = out["value"] > int(r.get("best_haul", 0))
	if out["best"]:
		r["best_haul"] = out["value"]
	return out

static func _hash(text) -> int:
	return str(text).md5_text().substr(0, 7).hex_to_int()
