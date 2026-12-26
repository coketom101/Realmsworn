extends RefCounted
# A choice of final boss (2026-12-25, Thomas: "near the end of an adventure, pick one of two final bosses, each with a
# different prize"). Two bosses hold the last stop of a normal adventure: its own, and a challenger who ends another
# road about as hard. You see both from the start of the run and pick one when you get there (src/ui/boss_choice_ui.gd).
#
#   - The challenger brings its own name, words, deck, powers, second phase and battle music. The stop keeps its place
#     and its Nexus, and pays what the end of this road always pays, so neither boss is a loss.
#   - On top each boss has a prize of its own (PRIZES). One is something to keep (a treasure, a relic, forge materials),
#     the other makes the whole run pay more; quick runs have two that pay by length.
#   - Secret bosses stay secret: they are no part of this, and never come as a challenger.
#
# Run state: "boss_choice" {"at": stop id, "own": the own boss's name, "other": the challenger, "picked": 0 own, 1
# challenger, -1 not chosen yet}. "other" holds the fields of the stop it fills (FIELDS), and "from" and "road", the name
# and id of its own road. Until you pick it the stop on the run's map is the own boss, complete, so everything that reads
# a stop by its name or enemy just works and a run that never chooses (tools, sims) meets the road's own boss. The prize
# is the stop's "prize": finish_combat asks tail()/won(), and Progression.apply_run pays state["boss_prize"] (percent).
# Rolled from the run seed and content alone (never from the profile), so shared runs match. A run gets one only when
# main turns it on (AdventureRun.set_boss_choice, setting "boss_choice", the real game or main.boss_choice_live); sims
# `bosses`.
# An adventure opts out with "boss_choice": false: it has no choice and lends no challenger.
const Rng = preload("res://src/engine/rng.gd")
const RunPacing = preload("res://src/adventure/run_pacing.gd")
const ShortRoad = preload("res://src/adventure/short_road.gd")
const IntroFeatures = preload("res://src/progression/intro_features.gd")
const RunStory = preload("res://src/progression/run_story.gd")
const RelicForge = preload("res://src/progression/relic_forge.gd")

const FIELDS = ["name", "description", "enemy", "music", "music_region", "prize"]   # what a boss brings to the stop
const SPREAD = 1            # a challenger's road is at most this many stars easier or harder
const NOT_OURS = ["custom"]   # packs that lend no challengers: your own studio adventures may be anything
const PERCENT = 50          # what "teaching" and "purse" add
const MATERIALS = 3         # of the land's material beside the Crown Shard of "forge"
const PRIZES = {
	"treasure": {"group": "keep", "icon": "gem", "name": "A second treasure", "text": "Choose one more treasure for your Treasure Vault."},
	"relic": {"group": "keep", "icon": "relic", "name": "A fine relic", "text": "Choose one more relic, epic or better."},
	"forge": {"group": "keep", "icon": "stone", "name": "Forge materials", "text": "{mats} for the Relic Forge."},
	"teaching": {"group": "pay", "icon": "level", "name": "A great lesson", "text": "+{n}% champion XP for the whole adventure."},
	"purse": {"group": "pay", "icon": "coin", "name": "A royal purse", "text": "+{n}% of every currency the adventure pays."},
}

# ---------- who and what ----------
static func fits(run) -> bool:
	var s = run.state
	var adv = run.adventure()
	return not s.has("generated") and not s.has("guided") and not s.has("bounty_hunt") and run.db.adventures.has(str(s.get("adventure", ""))) \
		and adv.get("boss_choice", true) and not ShortRoad.final_boss(adv).is_empty()

static func _dice(run) -> Rng:   # MD5, not hash(): neighbouring seeds roll alike with that one
	var r = Rng.new(("bosses|%d|%s" % [int(run.state.get("seed", 0)), str(run.state.get("adventure", ""))]).md5_text().substr(0, 7).hex_to_int() | 1)
	r.next_int(7)
	return r

# Everything an enemy needs is loaded (content packs can be switched off).
static func playable(db, enemy) -> bool:
	if typeof(enemy) != TYPE_DICTIONARY:
		return false
	if enemy.has("deck") and not db.decks.has(str(enemy["deck"])):
		return false
	return enemy.get("cards", []).all(func(id): return db.materialize(id)) and enemy.get("powers", []).all(func(id): return db.ability_source(id) != null)

# The challengers for a road: [{"adventure", "stop"}], sorted by adventure id. Nobody this road already has.
static func challengers(db, adv: Dictionary, nodes: Array, champion := "", second := "") -> Array:
	var names = {}
	var decks = {}
	for n in adv.get("nodes", []) + nodes:   # (as the run has them, and as they were written)
		if n.get("type", "") == "boss" and typeof(n.get("enemy")) == TYPE_DICTIONARY:
			names[str(n["name"]).get_slice(",", 0)] = true
			decks[RunPacing.enemy_of(n)] = true
	var out = []
	var ids = db.adventures.keys()
	ids.sort()
	for id in ids:
		var other = db.adventures[id]
		if id == adv.get("id", "") or str(id).get_slice(":", 0) in NOT_OURS or other.get("generated", false) or other.has("guided") or not other.get("boss_choice", true):
			continue
		if bool(other.get("nightmare", false)) != bool(adv.get("nightmare", false)) or absi(int(other.get("difficulty", 1)) - int(adv.get("difficulty", 1))) > SPREAD:
			continue
		var boss = ShortRoad.final_boss(other)
		if boss.is_empty() or names.has(str(boss["name"]).get_slice(",", 0)) or decks.has(RunPacing.enemy_of(boss)) or not playable(db, boss.get("enemy")):
			continue
		var led_by = str(db.decks.get(str(boss["enemy"].get("deck", "")), {}).get("champion", ""))
		if led_by != "" and [champion, second].has(led_by):   # (nobody faces a champion that travels with you)
			continue   # nobody fights themselves at the end of the road
		out.append({"adventure": id, "stop": boss})
	return out

# The two prizes, own boss first.
static func _prizes(run, dice) -> Array:
	var groups = {"keep": [], "pay": []}
	for id in PRIZES:
		groups[PRIZES[id]["group"]].append(id)
	var pay = groups["pay"]
	dice.shuffle(pay)
	if ShortRoad.on(run.state):
		return pay.slice(0, 2)
	var keep = groups["keep"][dice.next_int(groups["keep"].size())]
	if (keep == "treasure" and not run.boss_loot_on()) or (keep == "forge" and not IntroFeatures.open_in(run.state, "forge")):
		keep = "relic"
	var out = [keep, pay[0]]
	dice.shuffle(out)
	return out

# Puts the choice on a run's map (AdventureRun.set_boss_choice, right after start()). Returns whether there is one.
static func cast(run) -> bool:
	run.state.erase("boss_choice")
	if not fits(run):
		return false
	var adv = run.adventure()
	var from = challengers(run.db, adv, run.db.adventures[adv["id"]].get("nodes", []), str(run.state.get("champion_id", "")), str(run.state.get("second_champion", "")))
	if from.is_empty():
		return false
	var dice = _dice(run)
	var pick = from[dice.next_int(from.size())]
	var prizes = _prizes(run, dice)
	var stop = ShortRoad.final_boss(adv)
	var road = run.db.adventures[pick["adventure"]]
	var theirs = {"prize": prizes[1], "from": str(road.get("name", "")), "road": pick["adventure"]}
	for k in FIELDS:
		if pick["stop"].has(k):
			theirs[k] = _copy(pick["stop"][k])
	theirs["enemy"].erase("loot")   # treasures follow the stop's own land
	if stop["enemy"].has("nexus"):
		theirs["enemy"]["nexus"] = stop["enemy"]["nexus"]
	if str(road.get("region", "")) != "" and not theirs.has("music_region"):
		theirs["music_region"] = str(road["region"])
	run.state["boss_choice"] = {"at": str(stop["id"]), "own": str(stop["name"]), "other": theirs, "picked": -1}
	_change(run, func(n): n["prize"] = prizes[0])
	return true

# ---------- choosing ----------
static func of(run) -> Dictionary:
	var c = run.state.get("boss_choice", {}) if run != null else {}
	return c if typeof(c) == TYPE_DICTIONARY else {}

# Is `id` the stop where you still have to choose?
static func open_at(run, id) -> bool:
	var c = of(run)
	return not c.is_empty() and c["at"] == str(id) and int(c["picked"]) < 0 and not run.state.get("completed", []).has(c["at"])

# The stop as it stands with boss `i` on it (0 = the road's own), while the choice is open.
static func stop_with(run, i: int) -> Dictionary:
	var c = of(run)
	var n = run.node(c["at"]).duplicate(true)
	if i == 1:
		_fill(n, c["other"])
	return n

static func _copy(v) -> Variant:
	return v.duplicate(true) if typeof(v) == TYPE_DICTIONARY else v

# A grudge the own boss holds (src/adventure/grudges.gd) leaves with it.
static func _fill(n: Dictionary, entry: Dictionary) -> void:
	n.erase("grudge")
	for k in FIELDS:
		n.erase(k)
		if entry.has(k):
			n[k] = _copy(entry[k])

# Changes the stop on the run's own copy of the map.
static func _change(run, how: Callable) -> void:
	var at = of(run)["at"]
	var copy = run.state["map_nodes"].duplicate(false)   # shared with the content until something is cast on it
	for k in range(copy.size()):
		if copy[k]["id"] == at:
			copy[k] = copy[k].duplicate(true)
			how.call(copy[k])
	run.state["map_nodes"] = copy

# You choose boss `i`: it stands at the stop from now on. False when there is nothing to choose or you aren't there yet.
static func pick(run, i: int) -> bool:
	var c = of(run)
	if c.is_empty() or not i in [0, 1] or not open_at(run, c["at"]) or not run.available_nodes().has(c["at"]):
		return false
	if i == 1:
		if str(run.state.get("grudge", {}).get("stop", "")) == c["at"]:
			run.state.erase("grudge")   # it never met you on this road
		_change(run, func(n): _fill(n, c["other"]))
	c["picked"] = i
	run._log("You chose %s" % run.node(c["at"])["name"])
	return true

# You go in without having chosen (a tool, a sim): the road's own boss it is.
static func settle(run, id) -> void:
	if open_at(run, id):
		of(run)["picked"] = 0

# A saved run whose challenger's pack was switched off since goes on with the road's own boss.
static func mend(run) -> void:
	var c = of(run)
	if not c.is_empty() and int(c.get("picked", 0)) < 0 and not playable(run.db, c["other"]["enemy"]):
		run.state.erase("boss_choice")

# ---------- the prize ----------
static func prize_of(n) -> String:
	var id = str(n.get("prize", "")) if typeof(n) == TYPE_DICTIONARY else ""
	return id if PRIZES.has(id) else ""

# What "forge" gives at this stop.
static func materials(run, n) -> Dictionary:
	var region = str(n.get("music_region", run.adventure().get("region", "")))
	return {RelicForge.material_of(RelicForge.Portents.region_of({"region": region})): MATERIALS, RelicForge.CROWN: 1}

# {"id", "icon", "name", "text"} of a stop's prize, {} when it has none.
static func prize(run, n) -> Dictionary:
	var id = prize_of(n)
	if id == "":
		return {}
	var p = PRIZES[id]
	var mats = RelicForge.words(materials(run, n)) if id == "forge" else ""
	return {"id": id, "icon": p["icon"], "name": p["name"], "text": p["text"].format({"n": PERCENT, "mats": mats})}

# The extra choice at the end of the boss's reward ({} for prizes that are paid without one).
static func tail(n) -> Dictionary:
	match prize_of(n):
		"treasure": return {"choose": "loot", "count": 3, "copies": 1}
		"relic": return {"choose": "relic", "min_rarity": "epic", "count": 3}
	return {}

# The boss fell (AdventureRun.finish_combat).
static func won(run, n) -> void:
	match prize_of(n):
		"":
			return
		"forge":
			var kept = run.state.get("forge_mats", {})
			var got = materials(run, n)
			for key in got:
				kept[key] = int(kept.get(key, 0)) + got[key]
			run.state["forge_mats"] = kept
	run.state["boss_prize"] = prize_of(n)
	run.state["boss_prize_text"] = prize(run, n)["text"]   # for the results page
	var c = of(run)
	if int(c.get("picked", 0)) == 1:
		RunStory.note(run.state, "challenger", {"foe": str(n.get("name", "")).get_slice(",", 0), "other": str(c["own"]).get_slice(",", 0), "road": str(c["other"]["from"])})

# Percent more a finished run pays for `what` ("teaching": champion XP, "purse": currencies). Progression.apply_run.
static func percent(run_state, what: String) -> int:
	return PERCENT if run_state.get("status", "") == "won" and str(run_state.get("boss_prize", "")) == what else 0
