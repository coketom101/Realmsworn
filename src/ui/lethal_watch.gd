extends RefCounted
# Lethal watch (2026-12-25, Thomas): warns when the enemy's next attack could defeat you, and says so when an attack of
# yours wins the battle whatever the enemy blocks. No UI: it plays the attack out on a copy of the battle.
#   threat(game, me) -> {} or {"when": "now" | "next" | "start", "level": "sure" | "block", "damage", "units",
#       "health" (next: what you have left when it attacks), "plan", "without" (a boss's plan, see threat)}
#       now    the enemy still holds its attack this round;  next  it attacks next round
#       start  you would fall as the next round begins, before anyone attacks (its powers in play, an empty deck)
#       sure   not even your best blocks save you;  block  only blocking does
#   win(game, me)    -> {} or {"entries": the attack to send}: it wins against every way to block we know of
#   holds(game, me, entries) -> whether this attack, the one you lined up, wins like that too
#
# Only what you can see counts (_fair): the copy holds blank cards for the enemy's hand and both decks, no enemy
# Snares, plain figures for its Masks and Veiled cards, and its dice are its own. So a warning never tells what the
# enemy holds: it is about the units and powers on the table, and a card from its hand can still change it.
# What the screen makes of it: lethal_ui.gd.
const AIPlayer = preload("res://src/ai/ai_player.gd")
const EnemyPlans = preload("res://src/engine/enemy_plans.gd")
const CMath = preload("res://src/ai/ai_combat_math.gd")
const CombatPreview = preload("res://src/ui/combat_preview.gd")
const BLANK = "base:recruit"   # stands for every card you cannot see
const GUARD = 40               # moves a copy may take to finish a fight

# Whether there is anything to read now: a quiet moment of the main phase.
static func readable(game) -> bool:
	return game != null and game.phase == "main" and game.stack.is_empty() and game.choices.is_empty() \
		and game.error == "" and game.db.cards.has(BLANK)

static func _fair(game, me: int):
	var s = game.clone()
	s.rng.state = (int(game.rng.state) * 48271 + 11) & 0x7fffffff
	var foe = 1 - me
	for p in range(2):
		s.players[p]["deck"] = _blanks(game.players[p]["deck"].size())
	var them = s.players[foe]
	them["hand"] = _blanks(game.players[foe]["hand"].size())
	CombatPreview.hide(s, foe)
	if s.players[me].get("stand", {}).get("state", "") == "ready":   # falling into a last stand is still falling
		s.players[me].erase("stand")
	return s

static func _blanks(n: int) -> Array:
	var out = []
	out.resize(n)
	out.fill(BLANK)
	return out

# Everyone of side p who can attack, on living ground in the lanes that suit them best.
static func _all_in(s, p: int, ai) -> Array:
	var out = []
	for u in s.players[p]["board"]:
		if s.can_be_attacker(u) and out.size() < s.MAX_BOARD:
			out.append({"attacker": u["uid"], "challenge": -1})
	return ai._on_ground(s, p, out)

# The same attack with its weakest units pulling the other side's blockers out of the way (Challenger, Vulnerable);
# [] when nobody can be pulled.
static func _with_pulls(s, p: int, entries: Array) -> Array:
	var order = range(entries.size())
	order.sort_custom(func(a, b): return _hit(s, entries[a]) < _hit(s, entries[b]))
	var out = entries.duplicate(true)
	var taken = []
	for i in order:
		var u = s.find_unit(out[i]["attacker"])
		for d in s.players[1 - p]["board"]:
			if taken.has(d["uid"]) or not s.can_be_pulled(d) or not (s.has_kw(u, "challenger") or s.has_kw(d, "vulnerable")) or not _may_block(s, d):
				continue
			out[i]["challenge"] = d["uid"]
			taken.append(d["uid"])
			break
	return out if not taken.is_empty() else []

static func _may_block(s, d) -> bool:
	return not d["stunned"] and not s.has_kw(d, "immobile") and not s.has_kw(d, "cant_block")

static func _hit(s, e) -> int:
	return CMath.unblocked_damage(s, s.find_unit(e["attacker"]))

# A copy with p's attack declared and the other side to block, or null when it can't be sent.
static func _declared(s, p: int, entries: Array) -> Variant:
	if entries.is_empty():
		return null
	var c = s.clone()
	c.priority = p
	c.passes = 0
	if not c.apply({"type": "attack", "player": p, "attackers": entries}):
		return null
	_settle(c)
	return c

# Whatever waits for a choice takes the first one.
static func _settle(c):
	for i in range(GUARD):
		if c.phase == "over" or c.choices.is_empty() or not c.apply({"type": "choose", "player": c.choices[0]["player"], "index": 0}):
			return

# Whether p has won once these blocks are set and nobody casts anything.
static func _wins(declared, p: int, blocks: Dictionary) -> bool:
	if declared.phase == "over":
		return declared.winner == p
	var c = declared.clone()
	if not c.apply({"type": "block", "player": 1 - p, "blocks": blocks}):
		return false
	for i in range(GUARD):
		_settle(c)
		if c.phase == "over" or (c.phase == "main" and c.attacks.is_empty()):
			break
		if not c.apply({"type": "pass", "player": c.priority}):
			break
	return c.phase == "over" and c.winner == p

# The blocks that keep the most damage off the defender's Nexus: every way to pair blockers with attackers.
static func best_blocks(c) -> Dictionary:
	var side = 1 - int(c.attacking_player)
	var held = c.attacks.map(func(a): return a["blocker"])
	var blockers = c.players[side]["board"].filter(func(b): return not held.has(b["uid"]))
	var best = {0: [0, {}]}   # blockers used (bits) -> [damage stopped, blocks]
	for a in c.attacks:
		var att = c.find_unit(a["attacker"])
		if att == null or a["was_blocked"] or a["blocker"] != -1:
			continue
		var raw = CMath.unblocked_damage(c, att)
		var next = best.duplicate()
		for i in range(blockers.size()):
			if not c.can_block(blockers[i], att):
				continue
			var stops = raw - int(CMath.duel(c, att, blockers[i])["nexus"])
			if stops <= 0:
				continue
			for used in best:
				var with = used | (1 << i)
				if with == used or best[used][0] + stops <= next.get(with, [-1])[0]:
					continue
				var plan = best[used][1].duplicate()
				plan[a["attacker"]] = blockers[i]["uid"]
				next[with] = [best[used][0] + stops, plan]
		best = next
	var top = best[0]
	for used in best:
		if best[used][0] > top[0]:
			top = best[used]
	return top[1]

# "" (it does not even win unblocked), "block" (blocks can stop it) or "sure".
static func _verdict(declared, p: int, ai) -> String:
	if declared == null or not _wins(declared, p, {}):
		return ""
	if declared.phase == "over":
		return "sure"
	var plans = [best_blocks(declared)]
	if not _wins(declared, p, plans[0]):
		return "block"
	for plan in ai._block_options(declared, 1 - p):   # what the enemy's own judgement would try: Lifesteal, trades...
		if not plan.is_empty() and not plans.has(plan) and not _wins(declared, p, plan):
			return "block"
	return "sure"

# The strongest thing side p's whole board can do: {"level", "entries", "declared"}.
static func _best_attack(s, p: int, ai) -> Dictionary:
	var out = {"level": "", "entries": [], "declared": null}
	var all = _all_in(s, p, ai)
	for entries in [all, _with_pulls(s, p, all)]:
		var d = _declared(s, p, entries)
		var v = _verdict(d, p, ai)
		if v == "sure" or (v == "block" and out["level"] == ""):
			out = {"level": v, "entries": entries, "declared": d}
		if v == "sure" or v == "":   # won already, or not even dangerous when nobody blocks (pulling only takes damage away)
			break
	return out

# A boss's announced plan (src/engine/enemy_plans.gd) lands on the way to the next round, so it is counted by itself; the
# answer then says what stopping it would change: "plan" its name, "without" the level that is left ("" safe).
static func threat(game, me: int) -> Dictionary:
	if not readable(game):
		return {}
	var s = _fair(game, me)
	var plan = EnemyPlans.open(s)
	var out = _threat(s, me)
	if out.is_empty() or out["when"] == "now" or plan.is_empty() or me != EnemyPlans.HERO:
		return out
	var calm = _fair(game, me)
	calm.players[EnemyPlans.FOE]["plans"]["now"] = {}
	out["plan"] = str(plan["name"])
	out["without"] = _threat(calm, me).get("level", "")
	return out

static func _threat(s, me: int) -> Dictionary:
	var foe = 1 - me
	var ai = AIPlayer.new()
	if s.players[foe]["attack_token"]:
		var now = _said(_best_attack(s, foe, ai), "now", foe)
		if not now.is_empty():
			return now
	# on to the next round, with nothing more played: its powers, countdowns and stuns run as they will
	var round_now = s.round_num
	for i in range(GUARD):
		_settle(s)
		if s.phase != "main" or s.round_num != round_now or not s.apply({"type": "pass", "player": s.priority}):
			break
	_settle(s)
	if s.phase == "over":
		return {"when": "start", "level": "sure", "damage": 0, "units": 0} if s.winner == foe else {}
	if s.phase != "main" or s.round_num == round_now or not s.players[foe]["attack_token"]:
		return {}
	var next = _said(_best_attack(s, foe, ai), "next", foe)
	if not next.is_empty():
		next["health"] = int(s.players[me]["nexus"])   # what the way there leaves of it
	return next

static func _said(best: Dictionary, when: String, p: int) -> Dictionary:
	if best["level"] == "":
		return {}
	var d = best["declared"]
	var damage = 0
	for a in d.attacks:
		var u = d.find_unit(a["attacker"])
		if u != null:
			damage += CMath.unblocked_damage(d, u)
	return {"when": when, "level": best["level"], "damage": damage, "units": best["entries"].size()}

static func win(game, me: int) -> Dictionary:
	if not readable(game) or not game.can_attack(me):
		return {}
	var best = _best_attack(_fair(game, me), me, AIPlayer.new())
	return {"entries": best["entries"]} if best["level"] == "sure" else {}

static func holds(game, me: int, entries: Array) -> bool:
	if not readable(game) or not game.can_attack(me):
		return false
	return _verdict(_declared(_fair(game, me), me, entries), me, AIPlayer.new()) == "sure"
