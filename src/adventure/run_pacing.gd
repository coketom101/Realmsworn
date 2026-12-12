extends RefCounted
# Run pacing learned from studying Path of Champions runs at every star level (2026-12-11, Thomas: "watch path of
# champion runs for all star levels and bring what you see into our game"; notes in docs/designs/poc_runs_study.md).
# Our own rules and numbers, no UI, nothing copied:
#   recovery   - winning a mid-boss (a boss with stops after it) gives back a share of the Nexus health you have
#                lost: all of it on 1- and 2-star roads, less on harder ones, none in Nightmares. An adventure may set
#                "boss_recovery" (a percent; 0 turns it off).
#   regen      - a run number: Nexus health healed after every battle you win (not an event's fight). Champion
#                levels give it (progression "regen"), and relics/powers may add it (start_bonus/on_gain "regen").
#   openings   - on 1- and 2-star roads the first enemies open with a smaller hand, growing along the road
#                (enemy rules 7, OPENING_TUNING). An adventure may set "enemy_opening" [[wins below, cards], ...] or
#                false. Bosses, Nightmares, guided runs and enemies with a fixed hand keep the normal four.
#   boss pools - at run start each mid-boss may be swapped for the mid-boss in the same place of the road of another
#                adventure of about the same difficulty (same pack, Nightmare or not), so the first bosses change
#                from run to run. The stop keeps its own Nexus, reward and place; it takes the other boss's name,
#                words and enemy. An adventure (or a stop's enemy "fixed") opts out with "boss_pool": false.

const RECOVERY = {1: 100, 2: 100, 3: 60, 4: 50, 5: 40, 6: 25, 7: 15}   # percent of lost Nexus health by difficulty

static func recovery_percent(adv: Dictionary) -> int:
	if adv.has("boss_recovery"):
		return clamp(int(adv["boss_recovery"]), 0, 100)
	if adv.get("nightmare", false):
		return 0
	return int(RECOVERY.get(clamp(int(adv.get("difficulty", 1)), 1, 7), 0))

# Nexus health a mid-boss win gives back (before healing rules such as curses).
static func recovery_amount(adv: Dictionary, nexus: int, max_nexus: int) -> int:
	return int(ceil(float(max(0, max_nexus - nexus)) * recovery_percent(adv) / 100.0))

# ---------- openings ----------
const OPENING_TUNING = 7
# Playable openings (enemy rules 9, engagement round 13): your opening hand in adventures always holds a card you can
# play in round 1 (Combat side config "open_play"). Boosted presets only (Balanced is tuned on its own), not guided
# runs, which deal fixed hands.
const PLAYABLE_OPEN_TUNING = 9
static func playable_open(run) -> bool:
	return run.enemy_tuning() >= PLAYABLE_OPEN_TUNING and not run.state.has("guided") and RunPressure.boosted(run)
const NORMAL_HAND = 4
# Difficulty -> [[battles won before this one is below, opening cards], ...]; past the list the normal four.
const OPENINGS = {1: [[1, 2], [3, 3]], 2: [[2, 3]]}

# Enemies open with a round-1 play too (enemy rules 10, engagement round 20): on the 2-star road an elite played
# nothing in round 1 in about half its fights, and on the 1-star road half the plain fights opened with the enemy
# doing nothing. Same swap as yours (Combat._playable_opening); gentle openings keep their smaller hands, and an
# enemy whose deck has no one-mana play still has none (1-star plain fights idle 48% -> 25%, runs won unchanged).
const ENEMY_OPEN_TUNING = 10
static func enemy_open_play(run, node_type: String) -> bool:
	return node_type in ["elite", "boss", "encounter"] and run.enemy_tuning() >= ENEMY_OPEN_TUNING and not run.state.has("guided") \
		and RunPressure.boosted(run)

static func opening_cards(adv: Dictionary, node_type: String, wins: int) -> int:
	if node_type == "boss" or adv.get("nightmare", false):
		return NORMAL_HAND
	var steps = adv.get("enemy_opening", null)
	if typeof(steps) == TYPE_BOOL and not steps:
		return NORMAL_HAND
	if typeof(steps) != TYPE_ARRAY:
		steps = OPENINGS.get(int(adv.get("difficulty", 1)), [])
	for s in steps:
		if typeof(s) == TYPE_ARRAY and s.size() == 2 and wins < int(s[0]):
			return clamp(int(s[1]), 1, NORMAL_HAND)
	return NORMAL_HAND

# ---------- boss pools ----------
const POOL_SPREAD = 1   # adventures up to this many stars apart share mid-bosses

static func is_midboss(n) -> bool:
	return typeof(n) == TYPE_DICTIONARY and n.get("type", "") == "boss" and not n.get("next", []).is_empty() \
		and not n.has("secret") and not n.get("secret_boss", false)

# The adventure's mid-bosses in road order (fewest steps from the start first, then by id).
static func midbosses(adv: Dictionary) -> Array:
	var nodes = {}
	for n in adv.get("nodes", []):
		nodes[n["id"]] = n
	var depth = {}
	var queue = []
	for id in adv.get("start", {}).get("nodes", []):
		if nodes.has(id):
			depth[id] = 0
			queue.append(id)
	while not queue.is_empty():
		var id = queue.pop_front()
		for nx in nodes[id].get("next", []):
			if nodes.has(nx) and not depth.has(nx):
				depth[nx] = int(depth[id]) + 1
				queue.append(nx)
	var out = adv.get("nodes", []).filter(func(n): return is_midboss(n) and depth.has(n["id"]))
	out.sort_custom(func(a, b): return [int(depth[a["id"]]), str(a["id"])] < [int(depth[b["id"]]), str(b["id"])])
	return out

static func _pack(id: String) -> String:
	return id.split(":")[0] if ":" in id else ""

static func pool_on(adv: Dictionary) -> bool:
	return adv.get("boss_pool", true) and not adv.has("guided") and not adv.has("world")

# Other adventures whose mid-bosses can stand in for this one's: same pack, same Nightmare flag, difficulty within
# POOL_SPREAD, pool not turned off. Sorted by id so the roll never depends on load order.
static func partners(db, adv: Dictionary) -> Array:
	var out = []
	var me = str(adv.get("id", ""))
	for id in db.adventures:
		var other = db.adventures[id]
		if id == me or not pool_on(other) or _pack(id) != _pack(me):
			continue
		if bool(other.get("nightmare", false)) != bool(adv.get("nightmare", false)):
			continue
		if abs(int(other.get("difficulty", 1)) - int(adv.get("difficulty", 1))) > POOL_SPREAD:
			continue
		out.append(id)
	out.sort()
	return out

# The mid-bosses that may meet you at mid-boss place `slot` (the stop's own first): [node, ...].
static func choices(db, adv: Dictionary, slot: int) -> Array:
	var mine = midbosses(adv)
	if slot >= mine.size():
		return []
	var out = [mine[slot]]
	var names = {str(mine[slot].get("name", "")): true}
	for id in partners(db, adv):
		var theirs = midbosses(db.adventures[id])
		if slot < theirs.size() and not names.has(str(theirs[slot].get("name", ""))):
			names[str(theirs[slot].get("name", ""))] = true
			out.append(theirs[slot])
	return out

# Swaps the run's mid-bosses in `nodes` (the run's own copy) from the pools; returns how many changed.
static func cast(db, adv: Dictionary, nodes: Array, seed_text: String) -> int:
	if not pool_on(adv):
		return 0
	var mine = midbosses(adv)
	var changed = 0
	# Variety (engagement round 9): a mid-boss never brings the enemy the run's final or secret boss (or an earlier
	# mid-boss) plays; Undercity's Valve Master and Rift Below's Rift Herald used to play their final boss's deck first.
	var used = {}
	for n in nodes:
		if typeof(n) == TYPE_DICTIONARY and n.get("type", "") == "boss" and not is_midboss(n):   # final and secret bosses
			used[enemy_of(n)] = true
	for slot in range(mine.size()):
		var own = mine[slot]
		if own.get("enemy", {}).get("fixed", false):
			used[enemy_of(own)] = true
			continue
		var pick = choices(db, adv, slot)
		var fresh = pick.filter(func(b): return not used.has(enemy_of(b)))
		if not fresh.is_empty():
			pick = fresh
		if pick.size() < 2 and (pick.is_empty() or pick[0] == own):
			used[enemy_of(own)] = true
			continue
		var r = Rng.new(hash("%s|%s|boss_pool" % [seed_text, str(own["id"])]) & 0x7fffffff | 1)
		r.next_int(7)
		var other = pick[r.next_int(pick.size())]
		used[enemy_of(other)] = true
		if other == own:
			continue
		for n in nodes:
			if n.get("id", "") == own["id"]:
				_take(n, other)
				changed += 1
				break
	return changed

# Who a boss stop fights: its foe, else its enemy deck, else its inline list (by its first cards).
static func enemy_of(n: Dictionary) -> String:
	var e = n.get("enemy", {})
	if e.has("foe"):
		return "foe:" + str(e["foe"])
	if e.has("deck"):
		return "deck:" + str(e["deck"])
	return "list:" + JSON.stringify(e.get("cards", [])).left(120)

# The stop takes the other boss's name, words and enemy, keeping its own Nexus, reward, place and links.
static func _take(n: Dictionary, other: Dictionary):
	var nexus = n.get("enemy", {}).get("nexus", null)
	n["enemy"] = other.get("enemy", {}).duplicate(true)
	if nexus != null:
		n["enemy"]["nexus"] = nexus
	n["enemy"].erase("loot")   # treasures follow the stop's own adventure region
	n["name"] = other.get("name", n.get("name", ""))
	if other.has("description"):
		n["description"] = other["description"]
	n["pooled"] = true

const Rng = preload("res://src/engine/rng.gd")
const RunPressure = preload("res://src/adventure/run_pressure.gd")
