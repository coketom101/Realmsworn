extends RefCounted
# Risk it for more (2026-12-25, Thomas: "after a win, take your reward or fight a harder battle to double it"). On the
# reward page of a won normal battle or elite you may put that reward on the line: a tougher foe steps up at once.
#   Win:  the reward opens again and then a second one like it, and the gold of the first win is paid once more.
#   Lose: the reward and its gold are gone and so is LOSS_PERCENT of your Nexus health. The adventure goes on: no revive
#         is used up, no last stand is spent, no Oath breaks and no grudge is born.
# You fight with the Nexus health the first battle left you, and both sides start GEMS mana gems ahead, so it is short.
# How often is yours to choose: `limit` times a map (more on a long road), whenever you like. Nothing is ever forced.
#
# The foe is an elite one that fits the road (src/adventure/foes.gd), hashed from the seed, never from the run's own
# random stream, and shown before you say yes. Its fight is a stop that is not on the map (AdventureRun.node(ID)), as the
# Hunter's and the rival's are; its enemy names "none" for every twist a battle stop can have.
#
# state["risk"] = {"used": n, "map": key of the map those were spent on, "fight": {"at": the stop, "offer": the reward at
# stake, "gold": what the first win paid}, "stop": the foe's stop}; "fight" and "stop" only while it is being fought.
# On only when main turned it on (AdventureRun.set_risk, main.risk_on(): setting risk_battles, the real game or
# main.risk_live). Sims: `risk` takes every chance, risk=wins to try numbers (simulate_adventure.gd).
# No UI here (src/ui/risk_ui.gd); tests: tests/suites/risk_it.gd.
const MapHunter = preload("res://src/adventure/map_hunter.gd")
const RunPressure = preload("res://src/adventure/run_pressure.gd")
const RunStory = preload("res://src/progression/run_story.gd")
const Rng = preload("res://src/engine/rng.gd")

const ID = "~risk"
const TYPES = ["encounter", "elite"]
const KINDS = ["card", "power", "item", "relic", "upgrade", "champion"]
static var GEMS = 2           # mana gems both sides start with on top of their own
const LOSS_PERCENT = 50       # of the Nexus health you went in with
const ELITES_FROM = 2         # easier roads have no elite foes of their own: they borrow those of the next
const LONG_ROAD = 18          # stops of a road with one more chance
const COLOR = Color("#ff9a5c")
const TWISTS = ["mission", "monster", "portent", "battlefield", "trial"]

# What the foe gets on top of an elite's strength (percent). The bot wins about four of five risks it takes healthy, with new
# champions and with finished ones (docs/balance/risk_it_2026-12-25.md); ordinary battles are won far more often.
static var HARDER = {"boosted": {"nexus": 120, "power": 75}, "balanced": {"nexus": 75, "power": 50}}

static func on(state) -> bool:
	return typeof(state.get("risk")) == TYPE_DICTIONARY and not state.has("guided")

# ---------- how many chances ----------
static func _map_key(run) -> String:   # an endless floor or a new chapter brings new chances
	return "%s|%d|%s" % [str(run.state.get("adventure", "")), int(run.state.get("floor", 1)), str(run.state.get("world", {}).get("chapter", 0))]

static func limit(run) -> int:
	return 3 if MapHunter.road_length(run.adventure()) >= LONG_ROAD else 2 if MapHunter.road_length(run.adventure()) >= 10 else 1

static func left(run) -> int:
	if not on(run.state):
		return 0
	var r = run.state["risk"]
	return max(0, limit(run) - (int(r.get("used", 0)) if str(r.get("map", "")) == _map_key(run) else 0))

# ---------- the offer ----------
# After a win opened its reward choice (AdventureRun.finish_combat): this one may be put on the line.
static func attach(run, n, reward: Dictionary) -> void:
	var state = run.state
	var offer = state.get("offer", {})
	if n == null or not on(state) or left(run) <= 0 or not TYPES.has(str(n.get("type", ""))) or n.get("hunter", false) or n.get("rival", false) or n.has("risk"):
		return
	if state.has("heist") or state.has("bounty_hunt") or not run.adventure().get("risk", true) or n.get("next", []).is_empty():
		return
	if state["status"] != "reward" or not KINDS.has(str(offer.get("kind", ""))) or str(offer.get("kind", "")) != str(reward.get("choose", "")) \
			or str(offer.get("pool", "")) != str(reward.get("pool", "")):
		return
	offer["risk"] = true

# Can the open reward be put on the line now? (A beaten elite's captain is settled first.)
static func can(run) -> bool:
	var offer = run.state.get("offer", {})
	return run.state.get("status", "") == "reward" and typeof(offer) == TYPE_DICTIONARY and bool(offer.get("risk", false)) \
		and offer.get("recruit", {}).is_empty() and left(run) > 0 and not foe_stop(run).is_empty()

static func fighting(run) -> bool:
	return str(run.state.get("node", "")) == ID

static func _dice(run, salt: String) -> Rng:   # MD5, not hash(): neighbouring keys roll alike with that one
	var key = "risk|%d|%s|%s|%s" % [int(run.state.get("seed", 0)), _map_key(run), str(run.state.get("node", "")), salt]
	var r = Rng.new(key.md5_text().substr(0, 7).hex_to_int() | 1)
	r.next_int(7)
	return r

# The stop of the foe that would step up here ({} when the stop has no enemy to go by).
static func foe_stop(run) -> Dictionary:
	if fighting(run):
		return run.state["risk"].get("stop", {})
	var n = run.current_node()
	if n == null or typeof(n.get("enemy")) != TYPE_DICTIONARY:
		return {}
	var foes = run.foes()
	var adv = run.adventure()
	var here = foes.playable(n["enemy"]).duplicate(true)
	here.erase("fallback")
	var was = str(here.get("foe", ""))
	var ids = foes.pool(adv if int(adv.get("difficulty", 1)) >= ELITES_FROM or adv.get("nightmare", false) else adv.merged({"difficulty": ELITES_FROM}, true), "elite")
	ids = ids.filter(func(id): return id != was) if adv.get("foes", true) else []
	var dice = _dice(run, "foe")
	var stop = {"id": ID, "type": "elite", "risk": true, "next": [], "reward": {}, "name": str(n.get("name", "Your foe")).split(",")[0], "description": "It got back up, and it is furious."}
	var enemy = here.duplicate(true)
	if not ids.is_empty():
		var total = 0
		for id in ids:
			total += foes.weight_of(id, adv)
		var pick = dice.next_int(max(1, total))
		for id in ids:
			pick -= foes.weight_of(id, adv)
			if pick < 0:
				enemy = foes.enemy_with({"nexus": here.get("nexus", 20)}, id)
				stop["name"] = str(run.db.foes[id].get("name", stop["name"]))
				stop["description"] = str(run.db.foes[id].get("description", "It saw you win, and it wants a turn."))
				break
	if run.db.foes.has(str(enemy.get("foe", ""))) and str(enemy["foe"]).get_slice(":", 0) != "base":   # its pack may be turned off half way
		enemy["fallback"] = here.duplicate(true)
	for e in [enemy, enemy.get("fallback", {})]:
		for k in ["loot", "phase"]:
			e.erase(k)
		for k in TWISTS:
			e[k] = "none"
	var effects = run.node_effect_pool("elite").filter(func(id): return not enemy.get("powers", []).has(id)) if adv.get("node_effects", true) else []
	enemy["effect"] = effects[dice.next_int(effects.size())] if not effects.is_empty() else "none"
	stop["enemy"] = enemy
	return stop

# ---------- the fight ----------
# Put the open reward on the line.
static func take(run) -> bool:
	if not can(run):
		return false
	var state = run.state
	var stop = foe_stop(run)
	var offer = state["offer"].duplicate(true)
	offer.erase("risk")
	var used = limit(run) - left(run) + 1
	state["risk"] = {"used": used, "map": _map_key(run), "stop": stop, "fight": {"at": str(state["node"]), "offer": offer, "gold": int(offer.get("gold_won", 0))}}
	state["stats"]["risks"] = int(state["stats"].get("risks", 0)) + 1
	run._log("Risked the reward: %s steps up" % stop["name"])
	run._fight_off_map(ID)
	return true

# What the foe has on top of an elite (percent), for AdventureRun.encounter_config.
static func harder(run, n) -> Dictionary:
	if n == null or not n.has("risk"):
		return {"nexus": 0, "power": 0}
	return HARDER["boosted" if RunPressure.boosted(run) else "balanced"]

# Both sides of the battle set-up start with more mana, so the fight is short.
static func dress(n, cfg: Dictionary) -> void:
	if n == null or not n.has("risk"):
		return
	for side in ["player", "enemy"]:
		cfg[side]["more_gems"] = GEMS
	cfg["risk"] = true

static func _back(run) -> Dictionary:
	var state = run.state
	var fight = state["risk"]["fight"]
	state["risk"].erase("fight")
	state["risk"].erase("stop")
	state["node"] = fight["at"]
	state["combat"] = {}
	return fight

# Won (AdventureRun._finish_node): the reward at stake opens again, and one more like it follows.
static func win(run) -> void:
	var foe = str(run.state["risk"]["stop"]["name"])
	var fight = _back(run)
	var state = run.state
	RunStory.note(state, "risk", {"foe": foe})
	var offer = fight["offer"]
	var more = {"choose": offer["kind"], "count": int(offer.get("count", 3)), "rolled": true, "doubled": 2, "without": offer["options"].duplicate(true)}
	for k in ["pool", "copies", "min_rarity", "target", "versions"]:
		if offer.has(k):
			more[k] = offer[k]
	if offer.has("items_per_card"):
		more["support_items"] = offer["items_per_card"]
	if typeof(offer.get("then")) == TYPE_DICTIONARY:
		more["then"] = offer["then"]
	offer["then"] = more
	offer["doubled"] = 1
	offer.erase("gold_won")
	state["offer"] = offer
	state["status"] = "reward"
	state["risk"]["pay"] = int(fight["gold"])
	run._log("The risk paid off: the reward is doubled")

# The first win's gold once more. It comes after the difficulty bonuses of finish_combat, which it already had.
static func pay(run) -> int:
	var gold = int(run.state["risk"].get("pay", 0)) if on(run.state) else 0
	if gold > 0:
		run.state["risk"].erase("pay")
		run.state["gold"] += gold
		run.state["stats"]["gold_earned"] += gold
	return gold

# Nexus health after a lost risk that began at `nexus`.
static func after_loss(nexus: int) -> int:
	return max(1, int(ceil(nexus * (100 - LOSS_PERCENT) / 100.0)))

# Lost (AdventureRun.finish_combat): no reward, its gold back, and part of your Nexus health. What else the stop had to
# give (an Oath, an Echo's power) is still yours.
static func lose(run) -> void:
	var foe = str(run.state["risk"]["stop"]["name"])
	var fight = _back(run)
	var state = run.state
	var gold = min(int(state["gold"]), int(fight["gold"]))
	state["gold"] -= gold
	state["nexus"] = after_loss(int(state["nexus"]))
	state["stats"]["risks_lost"] = int(state["stats"].get("risks_lost", 0)) + 1
	RunStory.note(state, "risk_lost", {"foe": foe})
	run._log("The risk was lost to %s: no reward, %d gold gone" % [foe, gold])
	state["notice"] = lost_text(foe, gold, int(state["nexus"]))
	run._after_offer(fight["offer"])

static func lost_text(foe: String, gold: int, nexus: int) -> String:
	return "%s won the risk. The reward%s gone, and your Nexus is down to %d. The road goes on." % [foe, (" and %d gold are" % gold) if gold > 0 else " is", nexus]
