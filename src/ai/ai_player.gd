extends RefCounted
# Opponent AI. Reads only public state and its own cards (hand and deck list, never the deck order or the
# opponent's hand or deck). Every judgement comes from card and effect data, so custom content is understood.
#
# Difficulty:
#   easy   - the heuristic, but it sometimes skips a play or a block (deterministic, from the battle state).
#   normal - scores each play from its effect data (generic target and effect evaluation), blocks by predicted trades
#            (ai_combat_math.gd: Quick Attack, Barrier, Overwhelm, Tough...), picks its attack on copies of the battle
#            against the defender's likely blocks, and checks combat tricks and answers to enemy spells on a copy of
#            the battle against simply passing.
#   hard   - look-ahead on Combat.clone() for every decision: its best plays (and a play followed by an attack),
#            attacks judged against the defender's best block plans, block plans, tricks and answers. The copies
#            are judged only on public things; the opponent in a copy blocks from its visible board and passes.
#
# Personalities (ai_personality.gd) weight the same evaluation: aggressive, defensive, control, combo, midrange,
# landmark, equipment, champion, boss (adapts to the damage race and its deck) and auto (reads its own deck).
# The evaluation also counts champion level-up progress and alternative wins (ai_goals.gd: win_game effects).
#
# Smarter enemy (2026-12-06, every level): on a full board it replaces its weakest unit or landmark with a clearly
# better card (Combat play "replace"); it swaps equipment for a clearly better piece; mill is worth more when the
# enemy deck will run dry before the game ends, or when its own cards read the enemy deck; discards cost less from
# a full hand; landmarks are worth what their countdown and round effects do; units and landmarks that hold a
# win_game effect are worth more on either side. Normal and hard also plan the whole round's mana (the play that
# leaves the best follow-ups), see lethal from spells to the Nexus plus the attack, and normal tries its best plays
# on a copy to see which ones move its own win conditions and level-ups along (hard already sees that).
#
# 2.1 champions (2026-12-07): pack keywords without an ai_value are valued from their data (curses negative); a unit
# card's When summoned effects (its own and its keywords') are scored with the unit on the board as a stand-in;
# a card's effects are scored in order (counters, keywords for all allies, Rally, Fortunes planted); position picks
# (centre, neighbours...), Balloons and pops, Prototype, Imprint/Sync, Swell, echo, Slumber, Engulf and Fortunes
# are understood; deaths that pay out (Last Breath, pops, Recur) cost less in trades, attacks see the attacker's own
# When I attack buffs and effects, and Dormant units wait while they grow.
#
# AI round 1 (2026-12-18): Normal picks its attack on copies of the battle the way Hard does (_normal_attack) and keeps
# its units home when no attack group is worth it; Normal and Hard respect the other side's open mana (trick_threat:
# a trade a cheap trick would turn around is worth less, in the attack heuristic, in blocks and, on copies, in
# _attack_value); blocks weigh the Nexus damage they stop by what the rest of the attack leaves (every level).
const SmallLands = preload("res://src/engine/small_lands.gd")
const TeamUlt = preload("res://src/engine/team_ult.gd")
const Effects = preload("res://src/engine/effects.gd")
const Personality = preload("res://src/ai/ai_personality.gd")
const CMath = preload("res://src/ai/ai_combat_math.gd")
const Giant = preload("res://src/engine/giant.gd")
const AIMonster = preload("res://src/ai/ai_monster.gd")
const Battlefield = preload("res://src/engine/battlefield.gd")
const Goals = preload("res://src/ai/ai_goals.gd")
const Missions = preload("res://src/ai/ai_mission.gd")
const DIFFICULTIES = ["easy", "normal", "hard"]
const LOOKAHEAD_CANDIDATES = 6
const REACTION_CANDIDATES = {"normal": 3, "hard": 6}
var personality = "midrange"
var difficulty = "normal"
var tuning = {}
var lookahead_runs = 0   # how many copies were played out (tests, tuning)
# classic: plays Normal/Hard as before AI round 1 (2026-12-18): heuristic Normal attacks and no read of open mana.
# Set for enemies raised above the player's own AI choice by a floor (power dial, enemy pressure), so the default
# road (Power Fantasy, Easy) keeps its win rates and only a chosen Normal or Hard gets harder (Thomas: power fantasy).
var classic = false
var deck_style = ""      # archetype read from its own deck (auto and boss)
var _w = {}              # the weights in use for this decision
var _landmark_depth = 0     # landmark effects that score landmarks do not recurse
var _plan_cache = {}     # per decision: what its own cards read (see _plan_reads)
const PLAN_CARDS = 8     # cards the round plan looks at (2^8 subsets)
const GOAL_CANDIDATES = 3   # plays normal tries on a copy for goal progress
# 2.1 champions (Expansion 1 regional, Drake Clans, Hollow Carnival, Neon Verge, The Worldspine, new Astralab):
# picks by position and status the scoring reads through the engine (they never roll).
const SAFE_SPECS = ["attacking_allies", "neighbours", "chosen_neighbours", "leftmost_ally", "rightmost_ally", "centre_ally",
	"strongest_other_ally", "weakest_other_ally", "frostbitten_allies", "stunned_allies", "frostbitten_enemies",
	"stunned_enemies", "weakest_ally_follower", "weakest_other_follower", "strongest_ally_follower", "all_ally_masks", "enemy_reflections", "copied_enemy", "team_champions"]
const STAND_IN = -2      # uid of a unit card being scored from hand, put on the board for the scoring only
var _granted = {}        # side -> keywords an earlier effect of the card being scored gives all its units
var _rallying = false    # the card being scored Rallies: its this-round attack buffs pay off now
var _planted = false     # the card being scored has just planted Fortunes (hexes) near the top of the enemy deck
var _death_depth = 0     # death payoffs that score effects do not recurse
var _picks = []          # every pick of the card being scored (throw_equipment reads the thrower and the target)
var _wake_depth = 0      # sleeper wake payoffs that score effects do not recurse

func _init(style = "midrange", level = "normal", extra_weights = {}):
	personality = style if Personality.STYLES.has(style) else "midrange"
	difficulty = level if DIFFICULTIES.has(level) else "normal"
	tuning = extra_weights if typeof(extra_weights) == TYPE_DICTIONARY else {}
	_w = Personality.weights(personality, tuning)

func weights():
	return _w

func choose(c, p):
	# Thinking never moves the battle's own dice: a roll taken here is not in the saved moves, so the battle would come
	# out differently when it is resumed or taken back (23 Dec sweep: "Add 1 to 6 Fortune" was rolled while scoring it).
	var dice = c.rng.state
	var action = _decide(c, p)
	c.rng.state = dice
	return action

func _decide(c, p):
	_prepare(c, p)
	if not c.choices.is_empty():
		return {"type": "choose", "player": p, "index": _pick_option(c, p, c.choices[0])}
	if c.phase == "mulligan":
		return {"type": "mulligan", "player": p, "indices": _mulligan(c, p)}
	if c.stand_side == p and c.phase == "main" and c.stack.is_empty():
		return _last_stand(c, p)
	var sight = _aim(c, p)
	if sight != null:
		return sight
	var plot = Missions.scheme(c, p) if c.phase == "main" else ""
	if plot != "":
		return {"type": "scheme", "player": p, "id": plot}
	if not c.monster.is_empty():   # a wild monster: whether its hits go for it (free, like aiming)
		var chase = AIMonster.hunt(get_script(), c, p)
		if chase != null:
			return chase
	if difficulty == "easy" and _slip(c, 3):
		# A slip on defence is a sloppy block (only blocks its blocker survives), never a free hit for the player:
		# an AI that lets every attack through feels broken (Thomas, 0.35 playtest).
		if _defending(c, p):
			return {"type": "block", "player": p, "blocks": _block_plan(c, p, "safe")}
		return {"type": "pass", "player": p}
	if difficulty == "hard":
		var deep = _choose_hard(c, p)
		if deep != null:
			return deep
	return _choose_normal(c, p)

# The final round of its own last stand (src/engine/last_stand.gd): it wins now or it falls, so it plays all it can,
# lets its Ultimate go and sends everyone in; nothing is kept back.
func _last_stand(c, p):
	if Giant.can_aim(c, p, Giant.CORE):   # (only a giant's core ends the battle)
		return {"type": "aim", "player": p, "part": Giant.CORE}
	if c.can_ultimate(p):
		var ways = _ultimates(c, p)
		var rallies = ways[-1]["effects"].any(func(e): return e["op"] == "rally")
		if not (rallies and c.players[p]["attack_token"]):
			return ways[-1]["action"]
	var best = _best_play(c, p)
	if best != null and best["score"] > 0.0:
		return best["action"]
	if c.can_attack(p):
		var group = _attackers(c, p)   # (with the enemies its Challengers pull)
		for u in c.players[p]["board"]:
			if c.can_be_attacker(u) and c.strike_power(u) > 0 and not group.any(func(a): return a["attacker"] == u["uid"]):
				group.append({"attacker": u["uid"]})
		if not group.is_empty():
			return {"type": "attack", "player": p, "attackers": group}
	return {"type": "pass", "player": p}

# Facing a giant (src/engine/giant.gd): which part its hits should land on. The core once this board can bring it
# down, else the part that falls soonest for what its plating and its power are worth. null = the aim is right.
const AIM_REACH = 1.5     # the core is worth going for when this many boards' worth of damage would finish it
const AIM_CORE_LOW = 6    # ...or when it is this low anyway
func _aim(c, p) -> Variant:
	var g = Giant.faced_by(c, p)
	if g.is_empty() or _defending(c, p):
		return null
	var want = Giant.CORE
	var nexus = int(c.players[1 - p]["nexus"])
	var reach = potential_damage(c, p) - Giant.plating(c, 1 - p) * c.players[p]["board"].size()
	if nexus > max(AIM_CORE_LOW, reach * AIM_REACH):
		var best = 0.0
		for i in Giant.standing(g):
			var part = g["parts"][i]
			var worth = (4.0 + 1.5 * int(part.get("plating", 0))) / max(1.0, float(part["hp"]))
			if worth > best:
				best = worth
				want = i
	return {"type": "aim", "player": p, "part": want} if Giant.can_aim(c, p, want) else null

# A giant's standing parts, as Nexus points still to be won from it (evaluate).
static func _parts_value(g) -> float:
	var out = 0.0
	for i in Giant.standing(g):
		out += 1.5 + 0.35 * int(g["parts"][i]["hp"])
	return out

static func _defending(c, p):
	return c.phase == "block" and c.stack.is_empty() and p != c.attacking_player

static func _reactive(c):
	return not c.stack.is_empty() or c.phase == "combat_response"

func _choose_normal(c, p):
	if _defending(c, p):
		var save = _best_play(c, p)
		if save != null and save["score"] >= 4.0:
			return save["action"]
		return {"type": "block", "player": p, "blocks": _blocks(c, p)}
	if _reactive(c) and difficulty != "easy":
		var answer = _best_reaction(c, p, REACTION_CANDIDATES["normal"])
		return answer if answer != null else {"type": "pass", "player": p}
	var best = _best_play(c, p)
	if best != null and best["score"] > 0.0:
		return best["action"]
	if c.can_attack(p):
		if difficulty == "normal" and not classic:
			return _normal_attack(c, p)
		var group = _attackers(c, p)
		if not group.is_empty():
			return {"type": "attack", "player": p, "attackers": group}
	return {"type": "pass", "player": p}

# Normal picks its attack the way Hard does, on copies of the battle: each attack group worth trying (the heuristic
# group, everyone, the safe attackers, all but the champions, the evasive ones) is played against the defender's
# likely block plans from its visible board, and the group that leaves the best position goes in; when no group is
# worth it, it keeps its units home (the round can still go on). The plain heuristic group attacked whenever any unit
# had a good-looking trade; judged on copies, Normal won 58% of games against the old Normal and 47% against the old
# Hard (the old Normal won 39% against it), at about 4 ms a decision (2026-12-18 AI round 1).
const NORMAL_ATTACK_PLANS = 2
const HOLD_ATTACK = 0.25   # an attack must leave the position at least this much better than not attacking
func _normal_attack(c, p):
	var att = _best_attack(c, p, NORMAL_ATTACK_PLANS)
	if att == null:
		var group = _attackers(c, p)
		return {"type": "attack", "player": p, "attackers": group} if not group.is_empty() else {"type": "pass", "player": p}
	if att["value"] - evaluate(c, p) + 0.3 * float(_w["aggression"]) <= HOLD_ATTACK:
		return {"type": "pass", "player": p}
	return att["action"]

const HARMFUL_KEYWORDS = ["corrupted", "vulnerable"]

# Easy mode mistakes: about 1 in `every` decisions, chosen from the battle state so replays repeat them.
func _slip(c, every):
	return (c.history.size() * 7 + c.round_num * 13) % every == 0

# ---------- personality ----------
# Sets the weights for this decision. auto and boss read their own deck once; boss also adapts to the race.
func _prepare(c, p):
	_plan_cache = {}
	if personality != "auto" and personality != "boss":
		_w = Missions.bend(c, p, _deck_clock(c, p, Personality.weights(personality, tuning)))
		return
	if deck_style == "":
		deck_style = read_deck_style(c, p)
	var w = Personality.weights(deck_style, {})
	if personality == "boss":
		w = Personality.blend(w, Personality.weights("boss", {}), 0.5)
		var race = race_turns(c, p)
		if race[0] + 1 <= race[1]:
			w = Personality.blend(w, Personality.weights("aggressive", {}), 0.5)   # it wins the race: press
		elif race[1] < race[0]:
			w = Personality.blend(w, Personality.weights("defensive", {}), 0.5)    # it loses the race: wall up
		if c.players[p]["nexus"] * 2 <= c.players[p]["max_nexus"]:
			w["aggression"] = float(w["aggression"]) * 1.2                          # wounded bosses get desperate
	for k in tuning:
		if w.has(k) and (typeof(tuning[k]) == TYPE_INT or typeof(tuning[k]) == TYPE_FLOAT):
			w[k] = float(tuning[k])
	_w = Missions.bend(c, p, _deck_clock(c, p, w))

# Deck exhaustion: a side whose deck is running out must win soon (press harder); against a side that is
# running out, it pays to stall (guard the Nexus instead). Deck sizes are public.
static func _deck_clock(c, p, w):
	var mine = cards_left(c, p)
	var theirs = cards_left(c, 1 - p)
	if mine < 10 and mine + 3 <= theirs:
		w["aggression"] = float(w["aggression"]) * (1.0 + 0.08 * (10 - mine))
		w["chump"] = float(w["chump"]) * 0.8
		# Its deck runs out before its attackers can finish the enemy: everything goes into the race.
		if race_turns(c, p)[0] >= mine:
			w["aggression"] = float(w["aggression"]) * 1.5
			w["safety"] = float(w["safety"]) * 0.7
	elif theirs < 10 and theirs + 3 <= mine:
		w["safety"] = float(w["safety"]) * (1.0 + 0.06 * (10 - theirs))
		w["aggression"] = float(w["aggression"]) * 0.85
	return w

# Which archetype its own cards show (deck list, hand and board; never the deck order).
static func read_deck_style(c, p):
	var me = c.players[p]
	var ids = me["deck"] + me["hand"] + me["dead"]
	for u in me["board"]:
		ids.append(u["card"])
	for l in me["landmarks"]:
		ids.append(l["card"])
	var n = max(1, ids.size())
	var counts = {"landmark": 0, "equipment": 0, "spell": 0, "champion": 0, "combo_ops": 0}
	var unit_cost = 0
	var units = 0
	for id in ids:
		if not c.db.cards.has(id):
			continue
		var info = c.card(id)
		match info["type"]:
			"landmark": counts["landmark"] += 1
			"equipment": counts["equipment"] += 1
			"spell":
				counts["spell"] += 1
				var text = JSON.stringify(info.get("effects", []))
				for op in ["\"draw\"", "\"gain_spell_mana\"", "\"copy_spell\"", "\"copy_to_hand\"", "\"foresee\"", "\"conjure\""]:
					if text.contains(op):
						counts["combo_ops"] += 1
			"unit":
				units += 1
				unit_cost += int(info["cost"])
		if info.get("champion", false):
			counts["champion"] += 1
	if counts["landmark"] >= 4 or counts["landmark"] * 8 >= n:
		return "landmark"
	if counts["equipment"] >= 4 or counts["equipment"] * 8 >= n:
		return "equipment"
	if counts["spell"] * 100 >= n * 45:
		return "combo" if counts["combo_ops"] >= 4 else "control"
	if counts["champion"] >= 4:
		return "champion"
	if units > 0 and float(unit_cost) / units <= 2.6:
		return "aggressive"
	return "midrange"

# Rounds each side needs to finish the other with the power on board now: [p's clock, the enemy's clock].
static func race_turns(c, p):
	var out = []
	for side in [p, 1 - p]:
		var power = 0
		for u in c.players[side]["board"]:
			if not c.has_kw(u, "immobile"):
				power += c.strike_power(u)
		var target = Missions.wall(c, 1 - side)
		out.append(99 if power <= 0 else int(ceil(float(target) / power)))
	return out

# ---------- position value (public information only) ----------
func evaluate(c, p):
	if c.phase == "over":
		return 1000.0 if c.winner == p else (-1000.0 if c.winner == 1 - p else -500.0)
	var w = _w
	var me = c.players[p]
	var foe = c.players[1 - p]
	var score = 0.0
	for u in me["board"]:
		score += _value(c, u) * float(w["board"]) + 5.0 * float(w["champion"]) * Goals.level_fraction(c, u)
	for u in foe["board"]:
		score -= _value(c, u) * (0.6 + 0.4 * float(w["safety"])) + 4.0 * Goals.level_fraction(c, u)
	for l in me["landmarks"]:
		score += _landmark_value(c, l) * float(w["landmark"])
	for l in foe["landmarks"]:
		score -= _landmark_value(c, l)
	score += float(w["safety"]) * _nexus_value(me["nexus"]) - float(w["aggression"]) * _nexus_value(foe["nexus"])
	if foe.has("giant"):
		score -= float(w["aggression"]) * _parts_value(foe["giant"])
	if not c.monster.is_empty():
		score += AIMonster.value(get_script(), c, p)
	score += 0.7 * float(w["cards"]) * me["hand"].size() - 0.7 * foe["hand"].size()
	score += 0.3 * float(w["spells"]) * me["spell_mana"]
	# Alternative wins: progress toward its own win_game effects (the enemy's are judged without its hand).
	score += 25.0 * pow(Goals.win_progress(c, p), 2) - 25.0 * pow(_public_win_progress(c, 1 - p), 2)
	# Deck exhaustion: a side that cannot draw loses.
	score += _deck_pressure(cards_left(c, 1 - p)) - _deck_pressure(cards_left(c, p))
	# A deck-out plan (its cards read the enemy deck): every card gone from the enemy deck is progress.
	if _plan_reads(c, p, "enemy_deck"):
		score += 0.3 * max(0, 30 - foe["deck"].size())
	# Lethal threats on the board (half of it when it is a mission's caravan that would fall).
	if potential_damage(c, 1 - p) >= Missions.wall(c, p):
		score -= (5.0 if Missions.Mission.shields(c, p) else 10.0) * float(w["safety"])
	if potential_damage(c, p) >= Missions.wall(c, 1 - p):
		score += 5.0 * float(w["aggression"])
	score += Missions.position(c, p)
	score += _reserve_value(c, p)
	# A second throne is half a Nexus more to break; a Nexus that fights is a body on the table.
	for side in [p, 1 - p]:
		var pl = c.players[side]
		if pl.has("throne") or pl.has("keep"):
			var worth = 0.6 * _nexus_value(max(0, int(pl.get("throne", {}).get("nexus", 0)))) + 0.8 * SmallLands.keep_power(c, side)
			score += worth if side == p else -worth
	return score

const ENDLESS = 99
# Cards a side can still draw before it runs out: an adventure's hero never does (Combat.never_dry).
static func cards_left(c, p) -> int:
	return ENDLESS if c.never_dry(p) else c.players[p]["deck"].size()

static func _deck_pressure(n):
	if n > 10:
		return 0.0
	return 0.3 * (10 - n) + (1.5 * (6 - n) if n <= 5 else 0.0)

# The enemy's alternative win progress, read without its hidden hand.
static func _public_win_progress(c, side):
	var hand = c.players[side]["hand"]
	c.players[side]["hand"] = []
	var out = Goals.win_progress(c, side)
	c.players[side]["hand"] = hand
	return out

# Keeping mana open is worth a little when it holds a Fast or Burst spell it can still cast (own hand only).
func _reserve_value(c, p):
	var me = c.players[p]
	if c.phase == "over" or me["hand"].is_empty():
		return 0.0
	var pool = me["mana"] + me["spell_mana"]
	for id in me["hand"]:
		var info = c.card(id)
		if info["type"] == "spell" and info.get("speed", "slow") in ["fast", "burst"] and int(info["cost"]) <= pool:
			return 0.6 * float(_w["hold"])
	return 0.0

# Nexus health is worth more as it runs low: points above 12 count 0.5, 6-12 count 0.8, the last 5 count 1.2,
# with extra steps at 5 and 2 (one good attack from death).
static func _nexus_value(n):
	var v = 0.5 * max(0, n - 12) + 0.8 * clamp(n - 5, 0, 7) + 1.2 * clamp(n, 0, 5)
	return v - (4.0 if n <= 5 else 0.0) - (6.0 if n <= 2 else 0.0)

# Damage side `att_side` could deal to the other Nexus next attack with its board as it is (public).
# The defender is assumed to block the biggest blockable attackers, one blocker each.
static func potential_damage(c, att_side):
	var hits = []
	var elusive_hits = 0
	for u in c.players[att_side]["board"]:
		if c.has_kw(u, "immobile"):
			continue
		var dmg = CMath.unblocked_damage(c, u)
		if dmg <= 0:
			continue
		if c.has_kw(u, "elusive"):
			elusive_hits += dmg
		else:
			hits.append(dmg)
	var blockers = 0
	var elusive_blockers = 0
	for b in c.players[1 - att_side]["board"]:
		if b["stunned"] or c.has_kw(b, "immobile") or c.has_kw(b, "cant_block"):
			continue
		blockers += 1
		if c.has_kw(b, "elusive") or c.has_kw(b, "spirit"):
			elusive_blockers += 1
	hits.sort()
	hits.reverse()
	var total = 0
	for i in range(hits.size()):
		if i >= blockers:
			total += hits[i]
	if elusive_blockers == 0:
		total += elusive_hits
	return total

func _value(c, u):
	var power = float(c.strike_power(u)) if not u["frozen"] else 0.5 * float(u["power"])
	var v = 0.9 * power + 0.8 * max(0, c.health_of(u)) + _keyword_value(c, u)
	if not u.get("silenced", false):
		v += _recurring_abilities(c.card(u["card"]))
	if u["equip"] != "":
		v += 1.0 * float(_w.get("equipment", 1.0))
	if c.is_champion(u):
		v += 3.0 * float(_w.get("champion", 1.0))
	if not u.get("silenced", false):
		v += Goals.win_threat(c, u["owner"], u["card"], u["uid"])
	if c.has_kw(u, "ephemeral") or u["doomed"]:
		v *= 0.4
	return v

# Abilities that keep giving value while the unit lives (not its one-time Play/Summon effects).
static func _recurring_abilities(info):
	var n = 0.0
	for ab in info.get("abilities", []):
		if not ab.get("trigger", "") in ["on_summon", "on_play", "game_start"]:
			n += 1.0
	return n

func _landmark_value(c, l):
	return _landmark_worth(c, l["owner"], l["card"], l["countdown"])

# A landmark is worth what it does: its round effects, its countdown payoff (sooner is worth more) and any
# win condition it holds, from its owner's point of view.
func _landmark_worth(c, owner, card_id, countdown):
	if not c.db.cards.has(card_id):
		return 1.5
	var info = c.card(card_id)
	var v = 1.5 + 0.8 * _recurring_abilities(info)
	if _landmark_depth > 0:
		return v
	_landmark_depth += 1
	v += 0.5 * clamp(_ability_effects_score(c, owner, info, ["round_start", "round_end"]), -2.0, 6.0)
	if countdown > 0:
		var payoff = clamp(_ability_effects_score(c, owner, info, ["on_countdown"]), 0.0, 12.0)
		v += (3.0 + payoff) / max(1, countdown)
	_landmark_depth -= 1
	return v + Goals.win_threat(c, owner, card_id, -1)

# Keywords are worth their keywords.json "ai_value" (or the built-in combat table), once per stack for
# stacking keywords; curses (negative values) lower a unit's worth.
static func _keyword_value(c, u):
	var total = 0.0
	for kw in c.keywords_of(u):
		var w = CMath.keyword_worth(c, kw)
		total += w * (c.stacks_of(u, kw) if c.is_stacking(kw) else 1)
	return total

static func _harmful(c, kw):
	return HARMFUL_KEYWORDS.has(kw) or c.db.keywords.get(kw, {}).get("harmful", false) or CMath.keyword_worth(c, kw) < 0.0

# What a unit card is worth on side p's board, from its card data (for plays, summons, transforms).
func _card_unit_value(c, p, card_id):
	if not c.db.cards.has(card_id):
		return 0.0
	var info = c.card(card_id)
	if info.get("type", "") != "unit":
		return 0.5 + float(info.get("cost", 0)) * 0.5
	var stats = c.shown_stats(p, card_id)
	var mods = c.db.mods_of(card_id)
	var v = 0.9 * (stats[0] + mods["p"]) + 0.8 * (stats[1] + mods["h"])
	for kw in info.get("keywords", []):
		v += CMath.keyword_worth(c, kw)
	v += _recurring_abilities(info)
	v += _sleeper_bonus(c, p, info, v)
	if info.get("champion", false):
		v += 3.0 * float(_w["champion"])
	if info.get("keywords", []).has("ephemeral"):
		v *= 0.5
	return v

# A sleeper (0|6 Immobile with Thaw that wakes into a giant) is worth part of what it wakes into, less for each
# stack it still has to lose.
func _sleeper_bonus(c, p, info, now):
	if _wake_depth > 0:
		return 0.0
	for ab in info.get("abilities", []):
		if typeof(ab) != TYPE_DICTIONARY or ab.get("trigger", "") != "on_stacks_gone":
			continue
		for fx in ab.get("effects", []):
			if typeof(fx) == TYPE_DICTIONARY and fx.get("op", "") == "transform" and fx.get("target", "") == "self":
				_wake_depth += 1
				var woken = _card_unit_value(c, p, fx.get("card", ""))
				_wake_depth -= 1
				var stacks = 0
				for n in info.get("stacks", {}).values():
					stacks += int(n)
				return max(0.0, woken - now) * 0.6 / (1.0 + 0.35 * max(1, stacks))
	return 0.0

# ---------- look-ahead (hard; normal uses it for combat tricks and answers) ----------
# Plays `action` on a copy and lets it settle: spells resolve, the opponent blocks from its visible board,
# combat finishes. Returns the copy, or null if the action is not legal.
func _simulate(c, p, action) -> Variant:
	var s = _copy(c)
	s.players[1 - p]["snares"] = []   # the other side's Snares are hidden: the look-ahead must not spring them
	if not s.apply(action):
		return null
	_run_out(s)
	return s

# A copy whose random numbers come from another stream, so look-ahead never peeks at real future rolls.
func _copy(c):
	var s = c.clone()
	s.rng.state = (c.rng.state * 48271 + 7) & 0x7fffffff
	for pl in s.players:   # a side that would lose has lost, for the look-ahead: a last stand to come is not planned for
		if pl.has("stand") and pl["stand"]["state"] == "ready":
			pl.erase("stand")
	lookahead_runs += 1
	return s

func _run_out(s):
	var guard = 0
	while s.phase != "over" and guard < 40:
		guard += 1
		if not s.choices.is_empty():
			var who = s.choices[0]["player"]
			s.apply({"type": "choose", "player": who, "index": _pick_option(s, who, s.choices[0], false)})
			continue
		if s.stack.is_empty() and s.attacks.is_empty():
			break
		if s.phase == "block" and s.stack.is_empty() and s.priority != s.attacking_player:
			var defender = s.priority
			if not s.apply({"type": "block", "player": defender, "blocks": _blocks(s, defender)}):
				break
			continue
		if not s.apply({"type": "pass", "player": s.priority}):
			break

func _choose_hard(c, p) -> Variant:
	if _defending(c, p):
		return _hard_defend(c, p)
	if _reactive(c):
		var answer = _best_reaction(c, p, REACTION_CANDIDATES["hard"])
		return answer if answer != null else {"type": "pass", "player": p}
	if c.phase != "main" or c.priority != p:
		return null
	return _hard_main(c, p)

# The best few plays by the heuristic: [{action, h}], best first.
func _top_plays(c, p, n):
	var plays = []
	for a in _play_actions(c, p):
		var info = c.card(c.players[p]["hand"][a["index"]])
		plays.append({"action": a, "h": _score_action(c, p, info, a), "type": info["type"]})
	plays.sort_custom(func(x, y): return x["h"] > y["h"])
	if not (c.phase == "main" and c.stack.is_empty() and c.priority == p) or plays.size() <= n:
		return plays.slice(0, n)
	# In its own main phase: the best n by their own score, plus the two that leave the best round plan.
	_add_plan(c, p, plays, "h")
	var out = plays.slice(0, n)
	var planned = plays.duplicate()
	planned.sort_custom(func(x, y): return x["h"] + x.get("rest", 0.0) > y["h"] + y.get("rest", 0.0))
	for e in planned.slice(0, 2):
		if not out.has(e):
			out.append(e)
	return out

func _hard_main(c, p):
	var base = evaluate(c, p)
	var options = []
	var can_attack = c.can_attack(p)
	var followups = 0
	for entry in _top_plays(c, p, LOOKAHEAD_CANDIDATES):
		if entry["h"] < -2.0:
			continue
		var s = _simulate(c, p, entry["action"])
		if s == null:
			continue
		# The look-ahead sees what happens now; a little of the heuristic keeps longer-term value (champions, draws).
		var score = evaluate(s, p) - base + 0.25 * entry["h"] + 0.1 * entry.get("rest", 0.0)
		# Set up an attack: play, the opponent passes (it may not; a small discount), then the best attack.
		if can_attack and followups < 2 and s.phase == "main" and s.priority == 1 - p and s.stack.is_empty():
			followups += 1
			var s2 = _copy(s)
			if s2.apply({"type": "pass", "player": 1 - p}) and s2.can_attack(p):
				var group = _attackers(s2, p)
				var v = null if group.is_empty() else _attack_value(s2, p, group, 2)
				if v != null:
					score = max(score, v - base + 0.25 * entry["h"] - 0.5)
		options.append({"action": entry["action"], "score": score})
	if c.can_move(p):
		var sm = _simulate(c, p, {"type": "move", "player": p})
		if sm != null:
			options.append({"action": {"type": "move", "player": p}, "score": evaluate(sm, p) - base})
	var seat = _throne_option(c, p)
	if seat != null:
		options.append({"action": seat["action"], "score": seat["score"]})
	var ult = _ultimate_option(c, p)
	if ult != null:
		var su = _simulate(c, p, ult["action"])
		if su != null:
			options.append({"action": ult["action"], "score": max(evaluate(su, p) - base, 0.5 * ult["score"])})
	if can_attack:
		var att = _best_attack(c, p)
		if att != null:
			options.append({"action": att["action"], "score": att["value"] - base + 0.3 * float(_w["aggression"])})
	var best = null
	for o in options:
		if best == null or o["score"] > best["score"]:
			best = o
	if best == null or best["score"] <= HOLD_ATTACK:
		return {"type": "pass", "player": p}
	return best["action"]

# Attack groups judged against the defender's block plans: [{action, value}] best, or null.
func _best_attack(c, p, plans = 3) -> Variant:
	var best = null
	for group in _attack_options(c, p):
		var v = _attack_value(c, p, group, plans)
		if v == null:
			continue
		if best == null or v > best["value"]:
			best = {"action": {"type": "attack", "player": p, "attackers": group}, "value": v}
	return best

# Value of attacking with `group`: mostly the defender's best answer from its visible board, partly its likely one.
func _attack_value(c, p, group, plans = 3) -> Variant:
	var s0 = _copy(c)
	if not s0.apply({"type": "attack", "player": p, "attackers": group}):
		return null
	while not s0.choices.is_empty() and s0.phase != "over":
		var who = s0.choices[0]["player"]
		s0.apply({"type": "choose", "player": who, "index": _pick_option(s0, who, s0.choices[0], false)})
	if s0.phase != "block" or not s0.stack.is_empty():
		_run_out(s0)
		return evaluate(s0, p)
	var values = []
	var trick = trick_threat(s0, 1 - p)
	for plan in _block_options(s0, 1 - p, plans):
		var s = _copy(s0)
		if not s.apply({"type": "block", "player": 1 - p, "blocks": plan}):
			continue
		var st = _trick_copy(s, trick) if trick["chance"] > 0.0 else null
		_run_out(s)
		var v = evaluate(s, p)
		if st != null:
			_run_out(st)
			v -= trick["chance"] * max(0.0, v - evaluate(st, p))
		values.append(v)
	if values.is_empty():
		return null
	var worst = values.min()
	return 0.6 * worst + 0.4 * values[0]

# The defender's likely trick after blocks, on a copy: +X|+X this round on the blocker whose fight it turns around
# most (the attacker it would kill or the blocker it would save, the most valuable first). null when no fight turns.
func _trick_copy(s, trick) -> Variant:
	var best = null
	var best_v = 0.0
	for a in s.attacks:
		if a["blocker"] == -1:
			continue
		var att = s.find_unit(a["attacker"])
		var blk = s.find_unit(a["blocker"])
		if att == null or blk == null:
			continue
		var before = CMath.duel(s, att, blk)
		var after = CMath.duel(s, att, blk, Vector2i.ZERO, trick["bonus"])
		var v = (_value(s, att) if after["att_dies"] and not before["att_dies"] else 0.0) \
			+ (_value(s, blk) if before["blk_dies"] and not after["blk_dies"] else 0.0)
		if v > best_v:
			best_v = v
			best = blk["uid"]
	if best == null:
		return null
	var t = _copy(s)
	var u = t.find_unit(best)
	u["power_temp"] += trick["bonus"].x
	u["health_temp"] += trick["bonus"].y
	return t

func _hard_defend(c, p):
	var best = null
	for plan in _block_options(c, p, 5):
		var action = {"type": "block", "player": p, "blocks": plan}
		var s = _simulate(c, p, action)
		if s != null:
			var v = evaluate(s, p)
			if best == null or v > best["score"]:
				best = {"action": action, "score": v}
	# A trick before blocking (Stun or Frostbite an attacker, a Barrier...) must beat the best block clearly.
	for entry in _top_plays(c, p, 4):
		if entry["h"] < -1.0:
			continue
		var s = _simulate(c, p, entry["action"])
		if s != null:
			var v = evaluate(s, p) + 0.1 * entry["h"]
			if best == null or v > best["score"] + 1.0:
				best = {"action": entry["action"], "score": v}
	return best["action"] if best != null else {"type": "block", "player": p, "blocks": _blocks(c, p)}

# Answers and combat tricks: with a spell on the stack or blocks declared, compares each Fast/Burst play
# against simply passing (both played out on copies). Returns the best play, or null to pass.
func _best_reaction(c, p, n) -> Variant:
	var plays = _top_plays(c, p, n)
	if plays.is_empty():
		return null
	var pass_state = _simulate(c, p, {"type": "pass", "player": p})
	if pass_state == null:
		return null
	var base = evaluate(pass_state, p)
	var best = null
	var best_gain = 0.75
	for entry in plays:
		if entry["h"] < -3.0:
			continue
		var s = _simulate(c, p, entry["action"])
		if s == null:
			continue
		var gain = evaluate(s, p) - base + 0.1 * entry["h"]
		if gain > best_gain:
			best = entry["action"]
			best_gain = gain
	return best

# Attack groups worth trying: the heuristic group, everyone, the safe attackers, all but the champions,
# and the evasive attackers alone.
func _attack_options(c, p):
	var out = []
	var seen = {}
	var heuristic = _attackers(c, p)
	var everyone = []
	var safe = []
	var no_champions = []
	var evasive = []
	for u in c.players[p]["board"]:
		if not c.can_be_attacker(u) or c.strike_power(u) <= 0:
			continue
		var entry = {"attacker": u["uid"]}
		everyone.append(entry)
		var risky = false
		for d in c.players[1 - p]["board"]:
			if c.can_block(d, u) and CMath.duel(c, u, d)["att_dies"]:
				risky = true
		if not risky:
			safe.append(entry)
		if not c.is_champion(u):
			no_champions.append(entry)
		var blockable = false
		for d in c.players[1 - p]["board"]:
			if c.can_block(d, u):
				blockable = true
		if not blockable:
			evasive.append(entry)
	for group in [heuristic, everyone, safe, no_champions, evasive]:
		if not c.field.is_empty() and group != heuristic:
			group = _on_ground(c, p, group)
		var key = JSON.stringify(group)
		if not group.is_empty() and not seen.has(key):
			seen[key] = true
			out.append(group)
	return out.slice(0, 4)

# Block plans worth trying, from p's side: the smart plan, no blocks, only safe blocks, trades, and a wall.
func _block_options(c, p, limit = 5):
	var out = []
	var seen = {}
	for mode in ["smart", "none", "safe", "trade", "wall"]:
		var plan = {} if mode == "none" else _block_plan(c, p, mode)
		var key = JSON.stringify(plan)
		if not seen.has(key):
			seen[key] = true
			out.append(plan)
	return out.slice(0, limit)

# ---------- choices ----------
# Foresee and Conjure: the AI prefers the strongest card it can play next round.
# Level-up paths: the form that suits its style best (hard: the form that leaves the best position).
func _pick_option(c, p, choice, deep = true):
	if choice.get("kind", "") == "path":
		return _pick_path(c, p, choice, deep)
	if choice.get("kind", "") == "mode":
		return _pick_mode(c, p, choice["lists"], int(choice["ctx"].get("source", -1)))
	if choice.get("kind", "") == "gambit":
		return choice["options"].find(gambit_call(c, p))
	var best = 0
	var best_score = -999.0
	var mana_next = min(c.MAX_GEMS, c.players[p]["gems"] + 1)
	for i in range(choice["options"].size()):
		var id = choice["options"][i]
		if not c.db.cards.has(id):
			continue
		var info = c.card(id)
		var score = float(info["cost"]) + (3.0 if info.get("champion", false) else 0.0)
		if info["type"] == "unit":
			score += 0.3 * _card_unit_value(c, p, id)
		if info["cost"] > mana_next:
			score -= 2.0 * (info["cost"] - mana_next)
		if score > best_score:
			best = i
			best_score = score
	return best

# Choose one: the list of effects that scores best on this board (the first one on a tie).
func _pick_mode(c, p, lists, source = -1):
	var best = 0
	var best_score = -999.0
	for i in range(lists.size()):
		var score = _score_list(c, p, lists[i], -1, [], source)
		if score > best_score:
			best = i
			best_score = score
	return best

# Gambit: a simple read of the enemy from public information (board, attack token, hand size, what it has played).
static func gambit_call(c, p):
	var e = 1 - p
	var foe = c.players[e]
	if foe["attack_token"] and not foe["board"].is_empty() and not c.players[e].get("scout_used", false):
		return "base:call_attack"
	if foe["hand"].is_empty():
		return "base:call_quiet"
	var k = foe["counters"]
	if int(k.get("spells_cast", 0)) > int(k.get("units_played", 0)) or c.has_room(e) == false:
		return "base:call_spell"
	return "base:call_unit"

# How much the AI likes a champion form, from its card data, so custom champions work too.
func path_score(c, card_id):
	var info = c.card(card_id)
	var pw = float(info.get("power", 0))
	var hp = float(info.get("health", 0))
	var score = pw + hp + 1.2 * info.get("keywords", []).size() + 2.0 * info.get("abilities", []).size()
	match personality:
		"aggressive":
			score += 0.6 * pw
		"defensive":
			score += 0.6 * hp
		"control", "combo":
			score += 1.0 * info.get("abilities", []).size()
	# A form that can level up again keeps more upside.
	if info.has("level_up") or info.has("level_paths"):
		score += 1.0
	return score

func _pick_path(c, p, choice, deep = true):
	var best = 0
	var best_score = -INF
	for i in range(choice["options"].size()):
		var score = path_score(c, choice["options"][i])
		if difficulty == "hard" and deep:
			# Try the level-up on a copy and judge the board it leaves (public information only).
			var s = c.clone()
			lookahead_runs += 1
			if s.apply({"type": "choose", "player": p, "index": i}):
				score += evaluate(s, p)
		if score > best_score:
			best = i
			best_score = score
	return best

func _mulligan(c, p):
	var swap = []
	var hand = c.players[p]["hand"]
	var champions_kept = 0
	for i in range(hand.size()):
		var info = c.card(hand[i])
		var cost = int(info["cost"])
		var keep = cost <= 3
		if info.get("champion", false) and (cost <= 4 or float(_w["champion"]) > 1.5) and champions_kept < 2:
			keep = true
			champions_kept += 1
		if float(_w["aggression"]) > 1.3 and cost == 3 and info["type"] != "unit":
			keep = false   # aggressive hands want early units
		if not keep:
			swap.append(i)
	return swap

# ---------- heuristic play scoring ----------
# Targets that are your own side (for effects whose target is a group rather than the chosen unit).
const ALLY_SPECS = ["self", "all_allies", "other_allies", "random_ally", "ally_champions", "team_champions", "strongest_ally", "weakest_ally", "all_equipped_allies", "attacking_allies", "strongest_other_ally", "weakest_other_ally", "neighbours", "leftmost_ally", "rightmost_ally", "centre_ally", "chosen_neighbours", "frostbitten_allies", "stunned_allies"]
const ENEMY_SPECS = ["all_enemies", "random_enemy", "strongest_enemy", "weakest_enemy", "frostbitten_enemies", "stunned_enemies"]
const MULTI_PICKS = {"chosen": 0, "chosen2": 1, "chosen3": 2, "all_chosen": -1}

func _best_play(c, p) -> Variant:
	var plays = []
	for a in _play_actions(c, p):
		var info = c.card(c.players[p]["hand"][a["index"]])
		plays.append({"action": a, "score": _score_action(c, p, info, a)})
	var mv = _move_option(c, p)
	var ult = _ultimate_option(c, p)
	if ult != null and (mv == null or ult["score"] >= mv["score"]):
		mv = ult
	var seat = _throne_option(c, p)
	if seat != null and (mv == null or seat["score"] >= mv["score"]):
		mv = seat
	if plays.is_empty():
		return mv
	var planning = difficulty != "easy" and c.phase == "main" and c.stack.is_empty() and c.priority == p
	if planning:
		_add_plan(c, p, plays, "score")
		_goal_lookahead(c, p, plays)
	var best = null
	for e in plays:
		# Plays are ranked with the follow-ups they leave room for, but each must still be worth playing alone.
		var rank = e["score"] + e.get("rest", 0.0)
		if best == null or rank > best["rank"]:
			best = {"action": e["action"], "score": e["score"], "rank": rank}
	if mv != null and mv["score"] > 0.0 and mv["score"] >= best["score"]:
		return mv
	return best

# The champion's Signature Move (Combat.can_move), scored like a Burst spell's effects: {action, score, rank} or null.
func _move_option(c, p) -> Variant:
	if not c.can_move(p):
		return null
	var mv = c.move_of(p)
	var v = _score_list(c, p, mv.get("effects", []), -1, [], c.move_source(p)["uid"]) - 0.25 * float(mv.get("cost", 0))
	return {"action": {"type": "move", "player": p}, "score": v, "rank": v}

# Two thrones (src/engine/small_lands.gd): sits on the other one when it is clearly healthier, or when changing sets
# something off and it is not much weaker: {action, score, rank} or null.
func _throne_option(c, p) -> Variant:
	if not SmallLands.can_change_throne(c, p):
		return null
	var here = int(c.players[p]["nexus"])
	var there = int(c.players[p]["throne"]["nexus"])
	var v = 0.15 * (there - here)
	if _listens(c, p, "throne_changed") and there * 2 > here:
		v = max(v, 0.0) + 1.5
	if v <= 0.6:
		return null
	return {"action": {"type": "throne", "player": p}, "score": v, "rank": v}

# The side's Ultimate (Combat.can_ultimate, src/engine/heroics.gd): {action, score, rank}, or null while it should
# wait. It comes once a battle, so it is kept until it does real work, and a Rally in it is kept until the attack is
# spent.
const ULTIMATE_MIN = 3.5
# A Team Ultimate (src/engine/team_ult.gd) this close to ready is worth holding the plain one back for, for as long as
# both champions stand.
const TEAM_NEAR = 0.7
func _ultimate_option(c, p) -> Variant:
	if not c.can_ultimate(p):
		return null
	var best = null
	for way in _ultimates(c, p):
		if not way["action"].has("with") and _team_soon(c, p):
			continue
		var v = _ultimate_score(c, p, way["effects"])
		if v != null and (best == null or v > best["score"]):
			best = {"action": way["action"], "score": v, "rank": v}
	return best

# What it can let go now: its champion's own Ultimate and one with every charged partner, [{action, effects}]; the plain
# one first.
func _ultimates(c, p) -> Array:
	var out = [{"action": {"type": "ultimate", "player": p}, "effects": c.players[p]["ult"]["effects"]}]
	for with in TeamUlt.ready(c, p):
		out.append({"action": {"type": "ultimate", "player": p, "with": with}, "effects": c.players[p]["team"]["partners"][with]["move"]["effects"]})
	return out

func _team_soon(c, p) -> bool:
	var t = c.players[p].get("team", {})
	if difficulty == "easy" or t.is_empty() or int(c.players[p]["nexus"]) <= 6 or TeamUlt.on_board(c, p, t["lead"]) == null:
		return false
	return t["partners"].keys().any(func(kind):
		var a = t["partners"][kind]
		return int(a["points"]) < int(a["need"]) and int(a["points"]) >= int(a["need"]) * TEAM_NEAR and TeamUlt.on_board(c, p, kind) != null)

# What letting these effects go now is worth, null while they should wait.
func _ultimate_score(c, p, effects) -> Variant:
	if effects.any(func(e): return e["op"] == "rally"):
		if c.players[p]["attack_token"] or not c.players[p]["board"].any(func(u): return c.can_be_attacker(u)):
			return null
	if effects.any(func(e): return e["op"] == "refill_mana") and c.players[p]["mana"] > 3 and not c.players[p]["hand"].is_empty():
		return null   # spend the mana first
	var v = _score_list(c, p, effects, -1, [], -1)
	v -= 0.4 * SmallLands.ultimate_toll(c, p)
	if v < ULTIMATE_MIN and c.players[p]["nexus"] > 6:
		return null
	return v

# A play's heuristic score; a replace play pays for the unit or landmark it obliterates.
func _score_action(c, p, info, a):
	var v = _score_play(c, p, info, a.get("target", -1), a.get("targets", []))
	if a.has("replace"):
		v -= _replace_cost(c, p, a["replace"])
	return v

# ---------- full board ----------
# Past MAX_PLAYS cards in one round it is going round in circles (a free unit and a free recall, cast for each other
# without end): it plays no more this round, so it attacks or passes and the battle goes on.
const MAX_PLAYS = 100

# The plays legal_actions lists, plus (on a full board) unit and landmark plays that obliterate one of its two
# least valuable units or landmarks to make room. Only cards clearly better than what they replace are tried.
func _play_actions(c, p):
	var out = []
	if int(c.players[p]["counters"].get("cards_played_round", 0)) >= MAX_PLAYS:
		return out
	for a in c.legal_actions(p):
		if a["type"] == "play":
			out.append(a)
	if c.has_room(p) or c.phase != "main" or not c.stack.is_empty():
		return out
	var victims = _replace_victims(c, p)
	if victims.is_empty():
		return out
	var hand = c.players[p]["hand"]
	for i in range(hand.size()):
		var info = c.card(hand[i])
		if not info["type"] in ["unit", "landmark"] or c.target_specs(info).size() > 1:
			continue
		var worth = _card_unit_value(c, p, hand[i]) if info["type"] == "unit" else _landmark_worth(c, p, hand[i], int(info.get("countdown", -1)))
		for v in victims:
			# A clear upgrade only: the new card at least doubles what it replaces and adds 4 or more.
			if worth < max(2.0 * v["value"], v["value"] + 4.0) or not c.can_play(p, i, v["uid"]):
				continue
			if c.needs_target(info):
				for t in c.target_options(p, info).slice(0, 4):
					if t != v["uid"]:
						out.append({"type": "play", "player": p, "index": i, "target": t, "replace": v["uid"]})
			else:
				out.append({"type": "play", "player": p, "index": i, "replace": v["uid"]})
	return out

# Its two least valuable units (never a champion) or landmarks: [{uid, value}], cheapest first.
func _replace_victims(c, p):
	var all = []
	for u in c.players[p]["board"]:
		if not c.is_champion(u) and not _in_combat(c, u["uid"]):
			all.append({"uid": u["uid"], "value": _value(c, u)})
	for l in c.players[p]["landmarks"]:
		all.append({"uid": l["uid"], "value": _landmark_value(c, l)})
	all.sort_custom(func(x, y): return x["value"] < y["value"])
	return all.slice(0, 2)

# What obliterating its own unit or landmark costs, on the play-score scale (units score about half their value).
func _replace_cost(c, p, uid):
	var u = c.find_unit(uid)
	if u != null:
		return 1.5 + 0.7 * _value(c, u) * float(_w["board"])
	var l = c.find_landmark(uid)
	return 1.5 + 0.7 * _landmark_value(c, l) * float(_w["landmark"]) if l != null else 0.0

# ---------- planning the round ----------
# Adds "rest" to each play: the best value of the other good cards it can still afford this round (units and
# landmarks need board room), and the lethal bonus when spells to the enemy Nexus plus its attack would finish
# the enemy. `key` names the score field of the entries.
func _add_plan(c, p, plays, key):
	if difficulty == "easy" or plays.is_empty():
		return
	var me = c.players[p]
	# The best play of each hand card (its score, face damage, cost and kind).
	var by_card = {}
	for e in plays:
		var a = e["action"]
		var i = a["index"]
		var sc = float(e[key])
		var info = c.card(me["hand"][i])
		var face = _face_damage(c, p, info, a.get("target", -1))
		if not by_card.has(i) or sc > by_card[i]["score"]:
			by_card[i] = {"i": i, "score": sc, "face": face, "cost": int(info["cost"]), "type": info["type"]}
	var cards = by_card.values().filter(func(x): return x["score"] > 0.0 or x["face"] > 0)
	cards.sort_custom(func(x, y): return x["score"] > y["score"])
	cards = cards.slice(0, PLAN_CARDS)
	var foe_nexus = c.players[1 - p]["nexus"]
	var swing = potential_damage(c, p) if me["attack_token"] and not Missions.Mission.shields(c, 1 - p) else 0
	var room = c.MAX_BOARD - me["board"].size() - me["landmarks"].size()
	for e in plays:
		var a = e["action"]
		var info = c.card(me["hand"][a["index"]])
		var cost = int(info["cost"])
		var is_spell = info["type"] in c.SPELL_MANA_TYPES
		var spell_left = max(0, me["spell_mana"] - cost) if is_spell else me["spell_mana"]
		var mana_left = me["mana"] - max(0, cost - me["spell_mana"]) if is_spell else me["mana"] - cost
		var room_left = room - (1 if info["type"] in ["unit", "landmark"] and not a.has("replace") else 0)
		var face = _face_damage(c, p, info, a.get("target", -1))
		var best = _best_rest(c, cards, a["index"], mana_left, spell_left, room_left, foe_nexus - face - swing)
		var rest = 0.6 * best["score"]
		# Lethal this round: this play is part of a set of Nexus hits (with the attack) that finishes the enemy.
		if face > 0 and best["lethal"]:
			rest += 60.0
		e["rest"] = rest

# The best subset of `cards` (not hand index `skip`) that fits the mana, spell mana and room left:
# {score, lethal}, lethal when its face damage reaches `need`.
func _best_rest(c, cards, skip, mana, spell_mana, room, need):
	var pool = cards.filter(func(x): return x["i"] != skip)
	var best = {"score": 0.0, "lethal": need <= 0}
	var n = pool.size()
	for mask in range(1, 1 << n):
		var unit_cost = 0
		var spell_cost = 0
		var bodies = 0
		var score = 0.0
		var face = 0
		for k in range(n):
			if mask & (1 << k) == 0:
				continue
			var x = pool[k]
			if x["type"] in c.SPELL_MANA_TYPES:
				spell_cost += x["cost"]
			else:
				unit_cost += x["cost"]
			if x["type"] in ["unit", "landmark"]:
				bodies += 1
			score += x["score"]
			face += x["face"]
		if unit_cost > mana or unit_cost + max(0, spell_cost - spell_mana) > mana or bodies > room:
			continue
		if face >= need and need > 0:
			best["lethal"] = true
		best["score"] = max(best["score"], score)
	return best

# Damage a play would deal to the enemy Nexus (spells and Play/Summon effects; Siege picks of the Nexus).
func _face_damage(c, p, info, target):
	var effects = info.get("effects", []).duplicate()
	for ab in info.get("abilities", []):
		if ab.get("trigger", "") in ["on_play", "on_summon"]:
			effects.append_array(ab.get("effects", []))
	var total = 0
	for e in effects:
		if typeof(e) != TYPE_DICTIONARY or not e.get("op", "") in ["damage", "drain"] or not e.get("conditions", []).is_empty():
			continue
		var spec = e.get("target", "chosen")
		if spec == "enemy_nexus" or (spec in ["chosen", "all_chosen"] and c.is_nexus_pick(target) and target == c.nexus_id(1 - p)):
			total += max(0, _amount(c, p, e, target))
	return total

# Normal: tries its best few plays on a copy and adds how far each moves its own win conditions and champion
# level-ups along (counters, kills, cards played), which the card-by-card scores cannot see.
func _goal_lookahead(c, p, plays):
	if difficulty != "normal" or not _has_goals(c, p):
		return
	var ranked = plays.duplicate()
	ranked.sort_custom(func(x, y): return x["score"] + x.get("rest", 0.0) > y["score"] + y.get("rest", 0.0))
	var before = _goal_value(c, p)
	for e in ranked.slice(0, GOAL_CANDIDATES):
		if e["score"] < -1.0:
			continue
		var s = _simulate(c, p, e["action"])
		if s == null:
			continue
		if s.phase == "over":
			e["score"] += 100.0 if s.winner == p else -50.0
			continue
		e["score"] += clamp(_goal_value(s, p) - before, -3.0, 6.0)

# Whether it has anything to work toward besides damage: a win_game effect or a champion that still levels.
func _has_goals(c, p):
	if Goals.win_progress(c, p) > 0.0:
		return true
	for u in c.players[p]["board"]:
		if c.is_champion(u) and c.level_progress(p, u["card"], u["kills"]) != null:
			return true
	for id in c.players[p]["hand"]:
		if c.db.cards.has(id) and (c.card(id).has("level_up") or c.card(id).has("level_paths")):
			return true
	return false

func _goal_value(c, p):
	var v = 25.0 * pow(Goals.win_progress(c, p), 2) + 6.0 * int(c.players[p]["counters"].get("champion_levelups", 0))
	for u in c.players[p]["board"]:
		v += 5.0 * Goals.level_fraction(c, u)
	return v

func _score_play(c, p, info, target, targets = []):
	# Bribe: the card is scored as if its gold is paid whenever the purse can pay it (that is how it will be played).
	# (thinking leaves the battle as it was, down to a key it did not have)
	var paid = c.players[p].get("bribed")
	c.players[p]["bribed"] = info.has("bribe") and SmallLands.purse(c, p) >= int(info["bribe"])
	var v = _score_play_raw(c, p, info, target, targets)
	# Tumble: once now and once more with the next card; the card before it tumbles too when this one lands.
	if info.has("tumble"):
		v += (1.5 if c.players[p]["mana"] > int(info["cost"]) else 1.0) * _score_list(c, p, info["tumble"], -1)
	var line = c.players[p].get("line", [])
	if not line.is_empty() and c.card(line[-1]).has("tumble"):
		v += 0.8 * _score_list(c, p, c.card(line[-1])["tumble"], -1)
	if paid == null:
		c.players[p].erase("bribed")
	else:
		c.players[p]["bribed"] = paid
	# Din: a card that would wake the Wyrm on you costs Nexus health and your two strongest units' attack.
	if c.din_wakes(info["id"]):
		v -= 8.0
	# Cadence: a card On the Beat sets off Beat clauses and on_beat abilities.
	if (_listens(c, p, "on_beat") or str(info.get("text", "")).contains("Beat:")) and c.would_be_on_beat(p, info):
		v += 1.5
	return v

func _score_play_raw(c, p, info, target, targets = []):
	# A Snare (Brea) is set face down for a later enemy move: worth a little more than its cost while there is room.
	if info.has("snare"):
		return 1.0 + 0.6 * float(info["cost"]) if c.players[p].get("snares", []).size() < c.MAX_SNARES else -1.0
	match info["type"]:
		"unit":
			var v = 1.0 + 0.5 * _card_unit_value(c, p, info["id"]) * float(_w["board"]) + 0.4 * float(info["cost"])
			if info.get("champion", false):
				v += 2.0 * float(_w["champion"])
				if not c.players[p]["board"].any(func(u): return c.is_champion(u)):
					v += 0.5 * float(_w["champion"])
			v += _ability_effects_score(c, p, info, ["on_play", "on_summon"])
			return v
		"landmark":
			# Keep most board slots free for units.
			if c.players[p]["landmarks"].size() >= int(_w["landmark_cap"]):
				return -1.0
			var lv = (0.5 + 0.5 * float(info["cost"]) + 0.5 * _landmark_worth(c, p, info["id"], int(info.get("countdown", -1)))) * float(_w["landmark"])
			return lv + _ability_effects_score(c, p, info, ["on_play", "on_summon"])
		"equipment":
			return _score_equipment(c, info, c.find_unit(target)) * float(_w["equipment"])
	# Spells are scored from their effect data, so custom spells are understood too.
	var total = -0.5 * info["cost"] + _score_list(c, p, info.get("effects", []), target, targets)
	# Patient personalities keep Fast and Burst removal for the enemy's turn and combat.
	if c.phase == "main" and c.stack.is_empty() and float(_w["hold"]) > 1.2 and info.get("speed", "slow") in ["fast", "burst"] \
			and c.players[1 - p]["attack_token"] and total > 0.0:
		total *= 0.6
	return total

func _ability_effects_score(c, p, info, triggers):
	var lists = []
	var aimed = {}   # place in lists -> an ability that picks its own targets (a spell fused into the card, fusion.gd)
	for ab in info.get("abilities", []):
		if ab.get("trigger", "") in triggers:
			if ab.has("aim"):
				aimed[lists.size()] = ab
			lists.append(ab.get("effects", []))
	# Pack keywords with their own When summoned effects (Engulf, Kiln, Clanbond, Imprint, Lullaby, Clockwork...).
	if info.get("type", "") == "unit":
		for kw in info.get("keywords", []):
			for ab in c.keyword_abilities(c.db.keywords.get(kw, {})):
				if typeof(ab) == TYPE_DICTIONARY and ab.get("trigger", "") in triggers:
					lists.append(ab.get("effects", []))
	if lists.is_empty():
		return 0.0
	var total = 0.0
	# A unit card's own When summoned effects are scored with the unit on the board (a stand-in on the right end),
	# so "grant me +1|+1", "the allies beside me" and "the ally in the centre" read the board it will land on.
	var stand_in = _stand_in(c, p, info) if info.get("type", "") == "unit" and "on_summon" in triggers else null
	for i in range(lists.size()):
		var me = STAND_IN if stand_in != null else -1
		var picks = c.aim_targets(aimed[i], {"player": p, "source": me}) if aimed.has(i) else []
		total += 0.6 * _score_list(c, p, lists[i], picks[0] if not picks.is_empty() else -1, picks if picks.size() > 1 else [], me)
	if stand_in != null:
		c.players[p]["board"].erase(stand_in)
	return total

# A copy of the unit a card in hand would be, put on the right end of p's board for scoring (uid STAND_IN). The
# caller takes it off again; nothing else sees it.
func _stand_in(c, p, info) -> Variant:
	if c.find_unit(STAND_IN) != null:
		return null
	var mods = c.db.mods_of(info["id"])
	var u = {"uid": STAND_IN, "owner": p, "spent": false, "card": c.db.strip_mods(info["id"]),
		"power": max(0, int(info.get("power", 0)) + mods["p"]), "health": max(1, int(info.get("health", 1)) + mods["h"]),
		"power_temp": 0, "health_temp": 0, "damage": 0, "keywords": [], "stacks": {},
		"keywords_temp": [], "keywords_equip": [], "equip": "", "equip_round": 0, "rival": -1,
		"frozen": false, "stunned": false, "doomed": false, "kills": 0, "silenced": false, "forge": 0}
	c._card_keywords(u, info)
	c.players[p]["board"].append(u)
	return u

# Scores a list of effects in order, as the engine runs them: later effects see the counters earlier ones raised
# ("add 3 to the Treasury, then deal damage equal to it"), the keywords earlier ones gave all allies or enemies
# ("grant all allies Fireproof, then deal 2 to every unit without it"), a Rally, and Fortunes just planted.
func _score_list(c, p, effects, target, targets = [], source = -1):
	var counters = c.players[p]["counters"]
	var saved = counters.duplicate()
	var outer = [_granted.duplicate(true), _rallying, _planted]
	var total = 0.0
	var outer_picks = _picks
	_picks = targets
	var first = true
	for e in effects:
		if typeof(e) != TYPE_DICTIONARY:
			continue
		var rider = not first
		first = false
		if rider and _nothing_to_hit(c, p, e, target, source):
			# A rider with nothing to reach ("Advance your landmarks 1" with none in play) costs nothing.
			pass
		elif targets.size() > 1 and e.get("target", "") in MULTI_PICKS and not e.has("thrower"):
			# each pick of a multi-target spell is scored as if it were the only target
			var one = e.duplicate()
			one["target"] = "chosen"
			var at = MULTI_PICKS[e["target"]]
			for t in (targets if at == -1 else ([targets[at]] if at < targets.size() else [])):
				total += _score_effect(c, p, one, t, 0, source)
		else:
			total += _score_effect(c, p, e, target, 0, source)
		if not e.get("conditions", []).is_empty():
			continue
		match e.get("op", ""):
			"add_counter":
				if e.get("scope", "game") != "adventure" and e.get("side", "own") == "own" and typeof(e.get("counter", "")) == TYPE_STRING:
					var n = 1 if _is_roll(e.get("amount", 1)) else Effects.value(c, e.get("amount", 1), {"player": p, "source": source, "target": target})
					counters[e["counter"]] = int(counters.get(e["counter"], 0)) + int(n)
			"grant_keyword":
				var spec = e.get("target", "chosen")
				if spec in ["all_allies", "all_enemies"] and not e.has("with_subtype") and not e.has("with_keyword"):
					var side = p if spec == "all_allies" else 1 - p
					var kws = _granted.get(side, []).duplicate()
					kws.append(e.get("keyword", ""))
					_granted[side] = kws
			"rally":
				_rallying = true
			"shuffle_into_deck":
				if e.get("side", "own") == "enemy" and int(e.get("within", 99)) <= 3:
					_planted = true
			"repeat", "choose_random":
				if JSON.stringify(e).contains("\"within\": 3") or JSON.stringify(e).contains("\"within\":3"):
					_planted = true
	_picks = outer_picks
	counters.clear()
	counters.merge(saved)
	_granted = outer[0]
	_rallying = outer[1]
	_planted = outer[2]
	return total

# Group riders that would reach nothing right now: no landmark to advance, no ally or enemy that passes the filters.
# (Everywhere buffs still reach cards in hand and deck, so they are scored as usual.)
const GROUP_SPECS = ["all_allies", "all_enemies", "all_units", "other_allies", "all_equipped_allies", "ally_champions"]
const LANDMARK_SPECS = ["all_ally_landmarks", "all_enemy_landmarks", "soonest_ally_landmark"]

func _nothing_to_hit(c, p, e, target, source):
	if e.get("everywhere", false) or not e.get("conditions", []).is_empty():
		return false
	var spec = str(e.get("target", ""))
	if spec in LANDMARK_SPECS:
		if spec == "all_enemy_landmarks":
			return c.landmark_ids(1 - p).is_empty()
		return c.landmark_ids(p).is_empty()
	if spec in GROUP_SPECS and e.get("op", "") in ["buff", "grant_keyword", "add_stacks", "remove_keyword", "heal", "frostbite", "stun"]:
		return _affected(c, p, e, target, source).is_empty()
	return false

static func _equip_worth(info):
	return 1.0 + float(info.get("power", 0)) + 0.8 * float(info.get("health", 0)) + info.get("keywords", []).size() + 1.5 * info.get("abilities", []).size()

func _score_equipment(c, info, u):
	if u == null or c.has_kw(u, "ephemeral"):
		return -1.0
	if u["equip"] != "":
		# A swap: the old piece goes back to hand (lost from a full hand) and its Forging is lost, so only a
		# clearly better piece is worth it.
		if c.db.strip_mods(u["equip"]) == c.db.strip_mods(info["id"]) or not c.db.cards.has(u["equip"]):
			return -1.0
		var old = c.card(u["equip"])
		var back = 0.4 * _equip_worth(old) if c.players[u["owner"]]["hand"].size() <= c.MAX_HAND else 0.0
		var gain = _equip_worth(info) - _equip_worth(old) + back - 1.0 * int(u.get("forge", 0)) - 1.5
		return gain if gain > 0.0 else -1.0
	var score = _equip_worth(info)
	if c.is_champion(u):
		score += 1.5 * float(_w["champion"])
	if c.has_kw(u, "elusive") or c.has_kw(u, "overwhelm"):
		score += 0.5
	if c.has_kw(u, "immobile"):
		score -= 1.0
	return score + 0.1 * c.power_of(u)

func _score_landmark_effect(c, p, e, target):
	var affected = [target]
	if e["target"] == "all_ally_landmarks":
		affected = c.landmark_ids(p)
	elif e["target"] == "all_enemy_landmarks":
		affected = c.landmark_ids(1 - p)
	elif e["target"] == "soonest_ally_landmark":
		affected = Effects.targets(c, "soonest_ally_landmark", {"player": p, "source": -1})
	var total = 0.0
	for uid in affected:
		var l = c.find_landmark(uid)
		if l == null:
			continue
		var mine = l["owner"] == p
		if e["op"] == "destroy_landmark":
			total += -(3.0 + _landmark_value(c, l)) if mine else 2.0 + _landmark_value(c, l)
		elif e["op"] == "copy_landmark":
			total += (1.5 + _landmark_value(c, l)) if c.has_room(p) else 0.0
		elif l["countdown"] > 0:
			total += 2.5 if mine else -2.5
	return total * (float(_w["landmark"]) if total > 0 else 1.0) if total != 0.0 else -1.0

# An amount decided by the battle's dice: reading it would roll them (and tell the AI the result).
static func _is_roll(v) -> bool:
	return typeof(v) == TYPE_DICTIONARY and JSON.stringify(v).contains("random")

# Amounts may be expressions; they are evaluated read-only (random values are ignored).
func _amount(c, p, e, target, key = "amount"):
	var v = e.get(key, 0)
	if _is_roll(v):
		return 1
	var n = Effects.value(c, v, {"player": p, "source": -1, "target": target})
	# Power Fantasy scales damage and healing sizes (public information)
	return c.effect_amount(p, n) if key == "amount" and Effects.SCALED_OPS.has(e.get("op", "")) else n

# Recalling your own unit pays off when it has a When summoned or Play effect to use again and you can afford to replay it.
func _worth_replaying(c, p, u):
	var card = c.card(u["card"])
	var replay = card.get("abilities", []).any(func(a): return a.get("trigger", "") in ["on_summon", "on_play"])
	return replay and c.players[p]["mana"] >= card.get("cost", 0)

# Triggers that side p's board, landmarks, equipment and powers listen to (for synergies such as self-damage).
func _listens(c, p, trigger):
	for u in c.players[p]["board"]:
		for ab in c.card(u["card"]).get("abilities", []):
			if ab.get("trigger", "") == trigger:
				return true
		# Pack keywords carry abilities of their own (Swell, Tamer, Hype...).
		for kw in c.keywords_of(u):
			for ab in c.keyword_abilities(c.db.keywords.get(kw, {})):
				if typeof(ab) == TYPE_DICTIONARY and ab.get("trigger", "") == trigger:
					return true
	for l in c.players[p]["landmarks"]:
		for ab in c.card(l["card"]).get("abilities", []):
			if ab.get("trigger", "") == trigger:
				return true
	for power_id in c.players[p]["powers"]:
		var src = c.db.ability_source(power_id)
		if src != null:
			for ab in src.get("abilities", []):
				if ab.get("trigger", "") == trigger:
					return true
	return false

# Whether side p's board, landmarks, equipment, hand or powers mention `needle` in their data (for example
# "enemy_deck": a deck-out plan). Cached for one decision.
func _plan_reads(c, p, needle):
	var key = "%d|%s" % [p, needle]
	if _plan_cache.has(key):
		return _plan_cache[key]
	var found = false
	var ids = c.players[p]["hand"].duplicate()
	for u in c.players[p]["board"]:
		ids.append(u["card"])
		if u["equip"] != "":
			ids.append(u["equip"])
	for l in c.players[p]["landmarks"]:
		ids.append(l["card"])
	for id in ids:
		if c.db.cards.has(id) and JSON.stringify(c.card(id).get("abilities", [])).contains(needle) or (c.db.cards.has(id) and JSON.stringify(c.card(id).get("effects", [])).contains(needle)):
			found = true
			break
	if not found:
		for power_id in c.players[p]["powers"]:
			var src = c.db.ability_source(power_id)
			if src != null and JSON.stringify(src.get("abilities", [])).contains(needle):
				found = true
				break
	_plan_cache[key] = found
	return found

# The units an effect's target spec would hit, as [{u, share}] (share < 1 for a random pick). Never rolls.
func _affected(c, p, e, target, source = -1):
	var spec = e.get("target", "chosen")
	var ids = []
	var share = 1.0
	match spec:
		"chosen", "chosen2", "chosen3", "all_chosen":
			ids = [target]
		"self":
			ids = [source]
		"event_unit":
			ids = []
		"random_enemy", "random_ally":
			ids = c.board_ids(1 - p if spec == "random_enemy" else p)
			share = 1.0 / max(1, ids.size())
		"strongest_ally", "weakest_ally":
			ids = Effects._extreme(c, c.board_ids(p), spec == "strongest_ally")
		"strongest_enemy", "weakest_enemy":
			ids = Effects._extreme(c, c.board_ids(1 - p), spec == "strongest_enemy")
		"strongest_enemy_follower", "weakest_enemy_follower", "weakest_ally_follower", "weakest_other_follower", "strongest_ally_follower":
			ids = Effects.targets(c, spec, {"player": p, "source": source})
		"random_enemy_follower":
			ids = Effects._followers(c, 1 - p)
			share = 1.0 / max(1, ids.size())
		"all_allies", "all_enemies", "all_units", "other_allies", "all_equipped_allies", "ally_champions":
			ids = Effects.targets(c, spec, {"player": p, "source": source})
		_:
			# Position and status picks of the 2.1 champions (centre ally, neighbours, attacking allies...): the
			# engine's own picks, which never roll. A unit card still in hand is scored as a stand-in on the right
			# end of the board (_with_stand_in), where it lands.
			if SAFE_SPECS.has(spec):
				ids = Effects.targets(c, spec, {"player": p, "source": source, "target": target, "event_unit": -1})
	var out = []
	for uid in ids:
		if typeof(uid) != TYPE_INT:
			continue
		var u = c.find_unit(uid)
		if u == null:
			continue
		var granted = _granted.get(u["owner"], [])
		if e.has("with_keyword") and not c.has_kw(u, e["with_keyword"]) and not granted.has(e["with_keyword"]):
			continue
		if e.has("without_keyword") and (c.has_kw(u, e["without_keyword"]) or granted.has(e["without_keyword"])):
			continue
		if e.has("with_subtype") and not c.has_subtype(u, e["with_subtype"]):
			continue
		if e.has("without_subtype") and c.has_subtype(u, e["without_subtype"]):
			continue
		out.append({"u": u, "share": share})
	return out

func _in_combat(c, uid):
	for a in c.attacks:
		if a["attacker"] == uid or a["blocker"] == uid:
			return true
	return false

func _score_effect(c, p, e, target, depth = 0, source = -1):
	if depth > 3 or typeof(e) != TYPE_DICTIONARY:
		return 0.0
	var conds = e.get("conditions", [])
	var factor = 1.0
	if not conds.is_empty():
		var pr = Goals.conditions_progress(c, p, conds, source)
		factor = 1.0 if pr >= 1.0 else 0.25 + 0.5 * pr
	return factor * _score_op(c, p, e, target, depth, source)

func _score_op(c, p, e, target, depth, source):
	var w = _w
	var u = c.find_unit(target)
	var mine = u != null and c.board_ids(p).has(target)
	var op = e.get("op", "")
	match op:
		"repeat", "sequence":
			var inner = 0.0
			for sub in e.get("effects", []):
				inner += _score_effect(c, p, sub, target, depth + 1, source)
			return inner * (1 if op == "sequence" else min(5, _amount(c, p, e, target, "times")))
		"choose_random":
			var avg = 0.0
			for option in e.get("options", []):
				for sub in option:
					avg += _score_effect(c, p, sub, target, depth + 1, source)
			return avg / max(1, e.get("options", []).size())
		"choose_one":
			var top = -999.0
			for option in e.get("options", []):
				var worth = 0.0
				for sub in option:
					worth += _score_effect(c, p, sub, target, depth + 1, source)
				top = max(top, worth)
			return top if top > -999.0 else 0.0
		"win_game":
			return 100.0
		"damage", "drain":
			var amt = _amount(c, p, e, target)
			var spec = e.get("target", "chosen")
			# Siege: a spell aimed at a Nexus scores as a hit on that Nexus
			if c.is_nexus_pick(target) and spec in ["chosen", "all_chosen"]:
				spec = "enemy_nexus" if target == c.nexus_id(1 - p) else "own_nexus"
			if spec == "enemy_nexus":
				var foe_n = c.players[1 - p]["nexus"]
				var hit = (_nexus_value(foe_n) - _nexus_value(foe_n - amt)) * float(w["aggression"])
				return hit + Missions.planks(c, 1 - p, amt) + (0.4 * amt if op == "drain" else 0.0) + (100.0 if amt >= foe_n else 0.0)
			if spec == "own_nexus":
				var own_n = c.players[p]["nexus"]
				return -(_nexus_value(own_n) - _nexus_value(own_n - amt)) * float(w["safety"]) - (100.0 if amt >= own_n else 0.0)
			var hits = _affected(c, p, e, target, source)
			if hits.is_empty():
				return amt * 0.5 if spec != "chosen" and spec != "self" else -1.0
			var total = 0.0
			for h in hits:
				# spare_allies (Hailfall): own units take none of it; a survival payoff is still worth a little.
				if e.get("spare_allies", false) and h["u"]["owner"] == p:
					total += 0.5 * h["share"]
					continue
				total += h["share"] * _damage_delta(c, p, h["u"], amt, spec == "chosen")
			return total + (0.4 * amt if op == "drain" else 0.0)
		"kill", "obliterate":
			if u == null and e.get("target", "chosen") == "chosen":
				return -5.0
			var tot = 0.0
			for h in _affected(c, p, e, target, source):
				var hu = h["u"]
				if hu["owner"] == p:
					if op == "obliterate":
						tot -= h["share"] * (_value(c, hu) + 2.0)
					# Sacrifice: worth it only for cheap non-champions when the rest of the card pays it back.
					elif c.is_champion(hu):
						tot -= 20.0
					else:
						# Offerings: a unit whose Last Breath pays out costs less to give up (Lamb of the Altar...).
						tot -= h["share"] * _loss(c, hu, _value(c, hu)) * 0.6 - (1.0 if _listens(c, p, "ally_dies") else 0.0)
				else:
					tot += h["share"] * _removal_gain(c, _value(c, hu) * (1.1 if op == "obliterate" else 1.0) + (Missions.candle(c, hu["owner"]) if op == "kill" else 0.0))
			return tot
		"silence", "recall":
			if u == null:
				return -1.0
			if mine:
				if op == "recall":
					return 1.5 if _worth_replaying(c, p, u) else -2.0
				var curses = 0.0
				for kw in c.keywords_of(u):
					if _harmful(c, kw):
						curses += 1.5
				return curses - 0.5 * _recurring_abilities(c.card(u["card"])) - 1.0
			if op == "recall":
				return _removal_gain(c, _value(c, u) * 0.6)
			var lost = 0.5 + _recurring_abilities(c.card(u["card"]))
			for kw in c.keywords_of(u):
				lost += max(0.0, CMath.keyword_worth(c, kw))
			return lost * 0.6
		"unequip":
			# Disarming: what the equipment gives its wearer (stats and keywords); a steal also puts it in our hand.
			if u == null or u["equip"] == "":
				return -1.0
			var gear = c.card(u["equip"])
			var worth = 1.0 + 0.9 * float(gear.get("power", 0)) + 0.7 * float(gear.get("health", 0)) + float(gear.get("keywords", []).size())
			if mine:
				return -worth
			return worth * (0.8 if e.get("into", "hand") == "hand" else 1.0) + (0.5 * worth if e.get("into", "hand") == "steal" else 0.0)
		"graft":
			# Fusing loses a body but keeps its stats: worth it for keywords the receiver lacks or to free a full board.
			if e.get("target", "chosen") != "chosen":
				return 1.0 if c.board_ids(p).size() >= 2 else 0.0
			if u == null or not mine or c.board_ids(p).size() < 2:
				return -2.0
			var gain = 0.5 + (1.5 if not c.has_room(p) else 0.0)
			for kw in c.keywords_of(u):
				gain += 0.0 if kw == "ephemeral" else 1.0
			return gain
		"revive":
			var dead = c.players[p]["dead"]
			var count = min(dead.size(), max(1, _amount(c, p, e, target, "count")))
			if count <= 0 or not c.has_room(p):
				return -1.0
			var rv = 0.0
			for i in range(count):
				rv += 0.6 * _card_unit_value(c, p, dead[dead.size() - 1 - i])
			return max(3.0 * count, rv)
		"mill":
			var n = _amount(c, p, e, target)
			if e.get("side", "enemy") == "enemy":
				var left = cards_left(c, 1 - p)
				n = min(n, max(0, left - Effects.value(c, e.get("leave", 0), {"player": p, "source": -1})))
				var mv = 0.5 * n + (3.0 if left <= n + 3 else 0.0)
				# A deck that will run dry before the game is likely over (from both damage clocks) loses the enemy
				# the game; its own cards that read the enemy deck (deck-out wins) make every card count.
				var race = race_turns(c, p)
				var rounds_left = clamp(min(race[0], race[1]) + 2, 3, 12)
				if left - n <= rounds_left:
					mv += 1.0 * n + (4.0 if left - n <= 1 else 0.0)
				if _plan_reads(c, p, "enemy_deck"):
					mv *= 2.0
				# Flotsam: milled units wash up on your side as Ephemeral copies (about half a deck is units).
				if e.get("wash_up", false) and c.has_room(p):
					mv += 0.5 * min(n, c.MAX_BOARD - c.players[p]["board"].size() - c.players[p]["landmarks"].size()) * 1.5
				return mv
			var deep = c.players[p]["board"].any(func(x): return c.has_kw(x, "deep"))
			return 0.4 * n if deep else -0.3 * n
		"gain_spell_mana":
			return 0.4 * _amount(c, p, e, target) * float(w["spells"])
		"gain_gem":
			return 1.2 * max(1, _amount(c, p, e, target)) if c.players[p]["gems"] < c.MAX_GEMS else 0.0
		"tax":
			var taxed = c.players[1 - p]["hand"].size()
			var many = e.get("cards", "random_hand_card") in ["hand", "hand_units", "hand_spells"]
			return 0.5 * max(1, _amount(c, p, e, target)) * (min(taxed, 4) if many else min(taxed, 1))
		"shatter_gem":
			return 1.6 * max(1, _amount(c, p, e, target)) if c.players[1 - p]["gems"] > 1 else 0.0
		"refill_mana":
			return 0.5
		"add_counter":
			# counter_added listeners (Null's Unmaking shrinks every enemy per 3 Void Shards) make each count worth more.
			var per = 1.5 if _goal_counter(c, p, e.get("counter", "")) else 0.4
			if _listens(c, p, "counter_added") or _listens(c, p, "count_raised"):
				per += 0.5
			return per * max(1, _amount(c, p, e, target))
		"advance_countdown", "destroy_landmark", "copy_landmark":
			return _score_landmark_effect(c, p, e, target)
		"heal":
			var spec2 = e.get("target", "chosen")
			var amt2 = _amount(c, p, e, target)
			if spec2 == "own_nexus":
				var room = c.players[p]["max_nexus"] - c.players[p]["nexus"]
				var over = 0.0
				if amt2 > room and _listens(c, p, "nexus_overheals"):
					over = 0.7 * (amt2 - room) * float(w["safety"])   # Swell: healing past full raises the Nexus
				return 0.6 * min(amt2, room) * float(w["safety"]) + over + (0.5 if _listens(c, p, "you_heal") else 0.0)
			if spec2 == "enemy_nexus":
				return -0.5 * amt2
			var healed = 0.0
			for h in _affected(c, p, e, target, source):
				var hu2 = h["u"]
				var heal = min(amt2, hu2["damage"]) * 0.6 * h["share"]
				healed += heal if hu2["owner"] == p else -heal
			return healed if healed != 0.0 else -0.5
		"frostbite", "stun":
			var fs = 0.0
			for h in _affected(c, p, e, target, source):
				fs += h["share"] * _disable_gain(c, p, h["u"], op)
			return fs if fs != 0.0 else -1.0
		"add_stacks":
			var kw3 = e.get("keyword", "")
			var kwv = CMath.keyword_worth(c, kw3)
			var amount = _amount(c, p, e, target)
			var spec3 = e.get("target", "chosen")
			if u != null and spec3 == "chosen":
				return (kwv * amount + _wake_gain(c, u, kw3, amount)) if mine else -kwv * amount
			var hits3 = _affected(c, p, e, target, source)
			var reach3 = _everywhere_reach(c, p, e, target, source, kwv * amount) if e.get("everywhere", false) else 0.0
			if hits3.is_empty():
				return reach3 if reach3 > 0.0 else -1.0
			var tot3 = reach3
			for h in hits3:
				var mine3 = h["u"]["owner"] == p
				tot3 += h["share"] * (kwv * amount * (1.0 if mine3 else -1.0) + (_wake_gain(c, h["u"], kw3, amount) if mine3 else 0.0))
			return tot3
		"spend_stacks":
			var spent = 0.0
			for sub in e.get("effects", []):
				spent += _score_effect(c, p, sub, target, depth + 1, source)
			return spent
		"cleanse":
			if u == null or not mine:
				return -1.0
			var bad = 1.0 if (u["frozen"] or u["stunned"]) else 0.0
			for kw in c.keywords_of(u):
				if _harmful(c, kw):
					bad += 1.5 * (c.stacks_of(u, kw) if c.is_stacking(kw) else 1)
			return bad if bad > 0.0 else -1.0
		"summon_copy":
			return 2.0 if c.has_room(p) else -1.0
		"inherit":
			return 1.5
		"steal_unit":
			if u == null and e.get("target", "chosen") != "chosen" and c.has_room(p):
				var hs = _affected(c, p, e, target, source).filter(func(h): return h["u"]["owner"] != p)
				u = hs[0]["u"] if not hs.is_empty() else null
				mine = false
			if u == null or mine or not c.has_room(p):
				return -5.0
			# A borrowed unit goes home at Round End: worth a swing this round, not a unit for good.
			return (0.9 if e.get("until", "") != "" else 1.8) * _value(c, u)
		"swap_stats":
			# Invert: a wall becomes a hammer. A 0-Power enemy dies.
			var sw = 0.0
			for h in _affected(c, p, e, target, source):
				var su2 = h["u"]
				var gain = 0.4 * (c.health_of(su2) - c.power_of(su2))
				if su2["owner"] == p:
					sw += h["share"] * (gain if c.power_of(su2) > 0 else -_value(c, su2))
				else:
					sw += h["share"] * (-gain + (_value(c, su2) if c.power_of(su2) <= 0 else 0.0))
			return sw if sw != 0.0 else -1.0
		"execute":
			var ex = 0.0
			for xid in c.board_ids(1 - p):
				var xu = c.find_unit(xid)
				if c.health_of(xu) <= _amount(c, p, e, target):
					ex += _value(c, xu)
			return ex
		"throw_equipment":
			# Hellbreak: the thrower's equipment hits for its Power (+bonus) and usually leaves it for the round.
			var tctx = {"player": p, "source": source, "event_unit": source, "target": target,
				"targets": _picks if not _picks.is_empty() else [target]}
			var tv = 0.0
			for th in Effects.targets(c, e.get("thrower", "self"), tctx):
				var tu = c.find_unit(th) if typeof(th) == TYPE_INT else null
				if tu == null or tu["equip"] == "":
					continue
				var hit = c.equip_bonus(tu, "power") + _amount(c, p, e, target, "bonus")
				for t in Effects.targets(c, e.get("target", "strongest_enemy"), tctx):
					var hu = c.find_unit(t) if typeof(t) == TYPE_INT else null
					if hu == null or hu["owner"] == p:
						continue
					tv += _damage_delta(c, p, hu, hit, e.get("target", "") == "chosen2" or e.get("target", "") == "chosen")
					# a hit that kills leaves nothing for the rider (Stun) to land on
					if not CMath.dies_to(c, hu, hit):
						for sub in e.get("then", []):
							tv += 0.6 * _score_effect(c, p, sub, hu["uid"], depth + 1, source)
				# Homing gear flies back; otherwise it goes back to hand (paid again later) or is destroyed.
				var keep = e.get("keep", false)
				for kw in c.card(tu["equip"]).get("keywords", []):
					if c.db.keywords.get(kw, {}).get("return_on_throw", false):
						keep = true
				if not keep:
					var gear = c.card(tu["equip"])
					tv -= (0.6 * _equip_worth(gear)) if str(e.get("into", "hand")) == "destroy" else (0.4 * float(gear.get("cost", 0)) + 0.5)
			return tv if tv != 0.0 else -1.0
		"equip_from_hand":
			# Hot Swap: a free equipment play from hand (its on_equip effects fire again).
			var best = -1.0
			for t in Effects.targets(c, e.get("target", "self"), {"player": p, "source": source, "event_unit": source, "target": target}):
				var eu = c.find_unit(t) if typeof(t) == TYPE_INT else null
				if eu == null or eu["owner"] != p:
					continue
				var at = c.pick_hand_equipment(p, e.get("pick", "costliest"), e.get("subtype", ""), eu["equip"])
				if at >= 0:
					var info = c.card(c.players[p]["hand"][at])
					best = max(best, _equip_worth(info) + 0.8 * float(info.get("cost", 0)))
			return best
		"duel":
			# The fighter strikes first; a target it cannot kill strikes back.
			var fl = Effects.targets(c, e.get("fighter", "self"), {"player": p, "source": source, "event_unit": source})
			var fu = c.find_unit(fl[0]) if not fl.is_empty() else null
			var fp = c.power_of(fu) if fu != null else 3
			var dv = 0.0
			for h in _affected(c, p, e, target, source):
				var du = h["u"]
				if du["owner"] == p:
					dv -= 3.0 * h["share"]
					continue
				dv += h["share"] * _damage_delta(c, p, du, fp, true)
				if fp >= c.health_of(du):
					for sub in e.get("on_win", []):
						dv += h["share"] * _score_effect(c, p, sub, -1, depth + 1, source)
				elif fu != null:
					dv -= h["share"] * (_value(c, fu) if c.power_of(du) >= c.health_of(fu) else 0.5 * c.power_of(du))
			return dv if dv != 0.0 else -1.0
		"capture":
			# The target leaves the board until its holder leaves play: removal that can come undone.
			if e.get("target", "chosen") != "chosen":
				var cap = 0.0
				for h in _affected(c, p, e, target, source):
					cap += h["share"] * (_removal_gain(c, 0.9 * _value(c, h["u"])) if h["u"]["owner"] != p else -_value(c, h["u"]))
				return cap if cap != 0.0 else -0.5
			if u == null or mine:
				return -5.0
			return _removal_gain(c, 0.9 * _value(c, u))
		"steal_card":
			var zone = c.players[1 - p]["hand" if e.get("from", "deck") == "hand" else "deck"]
			return 2.5 * min(zone.size(), max(1, _amount(c, p, e, target))) if c.players[p]["hand"].size() < 9 else -1.0
		"recruit":
			for id in c.players[p]["deck"]:
				if c.card(id)["type"] == "unit":
					return 3.0 * max(1, _amount(c, p, e, target, "count")) if c.has_room(p) else -1.0
			return 0.0
		"volley":
			if not c.has_room(p):
				return -1.0
			var blades = min(c.MAX_BOARD - c.players[p]["board"].size() - c.players[p]["landmarks"].size(), max(1, _amount(c, p, e, target, "count")))
			return 1.5 * blades + (2.0 if c.attacking_player == -1 and c.phase == "main" else 0.0)
		"grant_keyword":
			return _score_grant(c, p, e, target, depth, source)
		"remove_keyword":
			var kw2 = e.get("keyword", "")
			var rk = 0.0
			for h in _affected(c, p, e, target, source):
				if c.has_kw(h["u"], kw2):
					var worth = CMath.keyword_worth(c, kw2) * h["share"]
					rk += -worth if h["u"]["owner"] == p else worth
			return rk if rk != 0.0 else -1.0
		"buff":
			return _score_buff(c, p, e, target, source)
		"set_stats":
			var ss = 0.0
			for h in _affected(c, p, e, target, source):
				var hu3 = h["u"]
				var dp = (_amount(c, p, e, target, "power") - c.power_of(hu3)) if e.has("power") else 0
				var dh = (_amount(c, p, e, target, "health") - c.health_of(hu3)) if e.has("health") else 0
				var d = (0.9 * dp + 0.8 * dh) * h["share"]
				ss += d if hu3["owner"] == p else -d
			return ss if ss != 0.0 else -1.0
		"transform":
			var into = e.get("card", "")
			var tr = 0.0
			for h in _affected(c, p, e, target, source):
				var d2 = (_card_unit_value(c, h["u"]["owner"], into) - _value(c, h["u"])) * h["share"]
				tr += d2 if h["u"]["owner"] == p else -d2
			return tr if tr != 0.0 else -1.0
		"create_copy":
			return 0.4 * _card_unit_value(c, p, u["card"]) if u != null else -1.0
		"draw":
			var nd = _amount(c, p, e, target)
			if e.get("side", "own") == "enemy":
				var left2 = cards_left(c, 1 - p)
				if left2 <= nd:
					return 3.0
				# Fortunes just planted near the top of the enemy deck: making the enemy draw sets them off.
				return 1.0 * nd if _planted else -1.5 * nd
			var left3 = cards_left(c, p)
			if left3 <= nd:
				return -8.0    # drawing from an empty deck loses the game
			# A thin deck makes every extra draw a step toward losing by deck-out: compare what is left after the
			# draw with the rounds the game is likely to last (from both sides' damage clocks).
			var race = race_turns(c, p)
			var rounds_left = clamp(min(race[0], race[1]) + 2, 3, 12)
			var spare = left3 - nd - rounds_left
			var thin = 0.0 if spare >= 2 else 1.2 * (2 - spare)
			return (2.5 * float(w["cards"]) - thin) * nd if c.players[p]["hand"].size() < 8 else -1.0
		"rally":
			return 3.0 if not c.players[p]["attack_token"] and c.players[p]["board"].size() >= 2 else -2.0
		"summon":
			var side = e.get("side", "own")
			if side == "fewer" and c.players[1 - p]["board"].size() < c.players[p]["board"].size():
				side = "enemy"
			if side == "enemy":
				# A gift to the enemy: Fickle gifts wander back at Round Start (Agathe), anything else just helps them.
				var fickle = c.db.cards.has(e.get("card", "")) and c.card(e["card"]).get("keywords", []).has("fickle")
				return (0.8 if fickle else -1.5) * max(1, _amount(c, p, e, target, "count")) if c.has_room(1 - p) else -1.0
			if not c.has_room(p):
				return -1.0
			var cnt = max(1, _amount(c, p, e, target, "count"))
			return min(cnt, c.MAX_BOARD - c.players[p]["board"].size()) * (1.0 + 0.5 * _card_unit_value(c, p, e.get("card", "")))
		"create":
			if c.players[p]["hand"].size() >= 9:
				return -1.0
			return max(1, _amount(c, p, e, target, "count")) * (1.0 + 0.3 * _card_unit_value(c, p, e.get("card", ""))) + (0.5 if _listens(c, p, "card_created") else 0.0)
		"conjure":
			return 2.5
		"discord":
			# Enemies strike each other: worth the strongest enemy's Power while it has someone to hit, plus the free attack.
			var foes = c.board_ids(1 - p)
			var rally_v = 1.0 if e.get("rally", true) and not c.players[p]["attack_token"] and not c.players[p]["board"].is_empty() else 0.0
			if foes.size() < 2:
				return rally_v if rally_v > 0.0 else -1.0
			var top = 0
			for uid in foes:
				top = max(top, c.power_of(c.find_unit(uid)))
			return max(1, _amount(c, p, e, target)) * (1.0 + 0.6 * float(top)) * float(w["removal"]) + rally_v
		"distort":
			# A stronger copy of an enemy unit (in hand, on the board, or this unit becomes it).
			var best_v = -1.0
			for uid in c.board_ids(1 - p):
				best_v = max(best_v, _card_unit_value(c, p, c.find_unit(uid)["card"]))
			if best_v < 0.0:
				return -1.0
			if str(e.get("onto", "hand")) == "hand" and c.players[p]["hand"].size() >= 9:
				return -1.0
			return 1.5 + 0.5 * best_v
		"regalia":
			# The crown draws a card every Round Start until the enemy strikes your Nexus.
			return 0.0 if c.regalia == p else 2.5 * float(w["cards"])
		"ripen":
			# Stacks, countdowns and level counters each go up: worth more the more of them you have.
			var rv = 0.5 * float(c.players[p]["landmarks"].size())
			for uid in c.board_ids(p):
				var ru = c.find_unit(uid)
				rv += 0.5 * float(c.stack_counts(ru).size()) + (1.0 if c.is_champion(ru) else 0.0)
			return max(0.3, rv)
		"coalesce":
			return 2.0
		"fuse":
			return 3.0
		"harmonize":
			# Worth it when the followers it uses are cheap next to what it makes.
			var hsum = 0
			for uid in c.board_ids(p):
				var hu = c.find_unit(uid)
				if not c.is_champion(hu):
					hsum += int(c.card(hu["card"]).get("cost", 0))
			if hsum < int(e.get("total", 0)) or not c.db.cards.has(str(e.get("card", ""))):
				return -1.0
			return max(0.5, float(c.card(str(e["card"])).get("cost", 0)) - float(e.get("total", 0)) + 2.0)
		"amalgam":
			return 0.0 if c.players[p]["dead"].size() < (1 if c.rules_at_least(c.SPILL_RULES) else 2) else 3.0 * float(w["board"])
		"bide":
			return 0.6 * float(c.card(str(e.get("card", ""))).get("cost", 0)) if c.db.cards.has(str(e.get("card", ""))) else 0.0
		"spillover":
			return 2.0 if not c.players[p]["deck"].is_empty() else 0.0
		"unweave":
			# worth what the newest enemy spell on the stack costs; nothing to cancel is a wasted card
			for i in range(c.stack.size() - 1, -1, -1):
				if int(c.stack[i]["player"]) != p:
					var sc = int(c.card(str(c.stack[i]["card"])).get("cost", 0))
					return 1.2 * float(sc) if sc <= int(e.get("max_cost", 99)) else -1.0
			return -1.0
		"unveil":
			return 1.5
		"extra_moves":
			return 2.0 if not c.move_of(p).is_empty() else 0.5
		"set_snare":
			return 1.5 if c.players[p].get("snares", []).size() < c.MAX_SNARES else 0.0
		"reprise":
			if c.players[p].get("spent_spells", []).is_empty() or c.players[p]["hand"].size() >= 9:
				return -1.0
			return 1.5 * max(1, _amount(c, p, e, target, "count")) * float(w["spells"])
		"foresee":
			return 1.0 * float(w["spells"])
		"copy_spell":
			return 2.0 * float(w["spells"])
		"copy_to_hand":
			return 1.5 * float(w["spells"])
		"gain_power":
			return 3.0
		"lose_power":
			return -1.0
		"shuffle_into_deck":
			if e.get("side", "own") != "enemy":
				# Chimes ring for you when drawn (a blessing, and the draw is replaced), so each one is worth more.
				var own_id = str(e.get("card", ""))
				if c.db.cards.has(own_id) and c.card(own_id).get("chime", false):
					return 0.7 * max(1, _amount(c, p, e, target, "count"))
				return 0.3
			var planted = 0.8
			# Fortunes (hex cards): their effect goes off for you when the enemy draws them, sooner from near the top.
			var hex_id = str(e.get("card", ""))
			if c.db.cards.has(hex_id) and c.card(hex_id).get("hex", false) and depth < 3:
				var soon = 1.0 if int(e.get("within", 99)) <= 3 else 0.6
				planted += soon * 0.25 * max(0.0, _score_list(c, p, c.card(hex_id).get("effects", []), -1))
			return planted * max(1, _amount(c, p, e, target, "count"))
		"ring":
			# Rings Chimes from your own deck now: each is a blessing (scored as about one small buff).
			var chimes = 0
			for d in c.players[p]["deck"]:
				if c.card(d).get("chime", false):
					chimes += 1
			var rung = chimes if e.get("all", false) else min(chimes, max(1, _amount(c, p, e, target, "count")))
			return 1.2 * rung
		"reduce_cost", "buff_hand", "give_item":
			var n2 = Effects.hand_indices_preview(c, e.get("cards", "hand"), p)
			if op == "reduce_cost":
				return 0.8 * n2 * max(1, _amount(c, p, e, target))
			return 0.8 * n2
		"discard":
			if e.get("side", "own") == "enemy":
				return 1.8 * min(c.players[1 - p]["hand"].size(), _amount(c, p, e, target))
			var hand2 = c.players[p]["hand"]
			var lost2 = min(hand2.size(), _amount(c, p, e, target))
			# Discard decks: discards that level a champion or set off discard abilities pay for themselves.
			if _goal_counter(c, p, "cards_discarded"):
				return 1.0 * lost2
			if _listens(c, p, "card_discarded"):
				return -0.3 * lost2
			# The cheapest card goes first (unless the pick is random), and a full hand has cards it can't play
			# anyway: a discard costs less then.
			var per = 1.5
			if hand2.size() >= 8:
				per = 0.6
			elif e.get("pick", "cheapest") == "cheapest" and not hand2.is_empty() and hand2.all(func(id): return c.db.cards.has(id)):
				var cheapest = hand2.map(func(id): return int(c.card(id)["cost"])).min()
				per = 1.0 if cheapest <= 1 and hand2.size() >= 5 else 1.5
			return -per * lost2
		"toss":
			if cards_left(c, p) <= 8:
				return -0.5 * _amount(c, p, e, target)
			return 0.2
		"forge":
			if u != null and not mine:
				return -1.0
			return (1.5 if u != null and u["equip"] != "" else 1.0) * float(w["equipment"])
		"outfit":
			# A card item on a unit already on the board: worth about a +1|+1 buff per rarity.
			if u != null and not mine:
				return -1.0
			var ranks = {"common": 1.2, "rare": 2.0, "epic": 3.0, "legendary": 4.0}
			return ranks.get(e.get("rarity", "common"), 1.2) if not c.players[p]["board"].is_empty() else -1.0
		"hone":
			return 1.0 * max(1, _amount(c, p, e, target)) if not c.players[p]["board"].is_empty() else 0.0
		"talisman":
			return 2.0 * max(1, _amount(c, p, e, target, "count")) if not c.players[p]["board"].is_empty() else -1.0
		"masquerade":
			return 2.0 if c.has_room(p) else 0.0
		"season":
			return 1.0
		"knot":
			return 1.0 if c.players[p]["hand"].filter(func(id): return c.db.knot_part_ok(id)).size() >= 2 else 0.0
		"din":
			return 1.0
		"gambit":
			return 2.0
		"reflect":
			# The enemy gets a Vulnerable copy for a while; breaking it pays out the copy's stats and a card.
			if not c.has_room(1 - p) or c.players[p]["board"].is_empty():
				return -1.0
			if u == null:
				return 1.5 if e.get("target", "self") != "chosen" else -1.0
			return -1.0 if u["owner"] != p or u.has("reflection_of") else 1.5 + 0.1 * c.power_of(u)
		"balloon":
			return _score_balloon(c, p, e, target, depth, source)
		"iterate":
			# Prototype: every unit with the keyword in its hand and deck grows (its own cards: public to it).
			var kw4 = str(e.get("keyword", ""))
			var grown = 0
			for id in c.players[p]["hand"] + c.players[p]["deck"]:
				if c.db.cards.has(id) and c.card(id)["type"] == "unit" and c.card(id).get("keywords", []).has(kw4):
					grown += 1
			var each = 0.9 * _amount(c, p, e, target, "power") + 0.8 * _amount(c, p, e, target, "health")
			return min(8.0, 0.35 * each * grown) + (1.0 if _goal_counter(c, p, "iterations") else 0.0)
		"mirror_strongest":
			return _score_mirror(c, p, e, target, source)
		"swell":
			var sv = 0.7 * max(0, _amount(c, p, e, target)) * float(w["safety"])
			return sv + (1.0 if _goal_counter(c, p, "swells") or _goal_counter(c, p, "swelled") else 0.0)
		"echo":
			# Its own events of a trigger go off again for the rest of the battle: worth it when something listens.
			return (3.0 if _listens(c, p, str(e.get("trigger", ""))) else 1.0) * max(1, _amount(c, p, e, target))
		"saga":
			var saga = c.players[p].get("saga", {})
			return 1.5 * float(w["spells"]) if typeof(saga) == TYPE_DICTIONARY and not saga.is_empty() else 0.2
		"pass_equipment":
			return 1.5
		"gain_gold":
			return 0.2
		# the eight small lands (src/engine/small_lands.gd)
		"tumble":
			# (the card being scored has not joined the line yet: its own Tumble comes after)
			var line = c.players[p].get("line", [])
			var fell = 0.0
			for i in range(min(line.size(), max(1, _amount(c, p, e, target, "count")))):
				fell += _score_list(c, p, c.card(line[-1 - i]).get("tumble", SmallLands.TUMBLE_ELSE), -1) if depth < 3 else 1.0
			return fell
		"overcharge":
			return 4.0 if not c.players[p].get("ult", {}).has("toll") else 0.5
		"charge_ultimate":
			return 0.0 if c.players[p].get("ult", {}).get("used", false) else 0.06 * _amount(c, p, e, target)
		"raise_guard":
			return 1.0 if not c.players[1 - p].has("guard") else 0.0
		"batter":
			var bar = c.players[1 - p].get("guard", {})
			if bar.is_empty() or int(bar.get("left", 0)) <= 0:
				return 0.2
			return 0.9 * _amount(c, p, e, target) + (6.0 if _amount(c, p, e, target) >= int(bar["left"]) else 0.0)
		"steal_power":
			return 5.0 if not c.players[1 - p]["powers"].is_empty() else (_score_list(c, p, e.get("otherwise", []), -1) if depth < 3 else 1.0)
		"fill_purse":
			return 0.12 * _amount(c, p, e, target)
		"second_throne":
			return 5.0 * float(w["safety"]) if not c.players[p].has("throne") else 0.0
		"change_throne":
			return 1.0 if c.players[p].has("throne") else 0.0
		"heal_throne":
			var other = c.players[p].get("throne", {})
			return 0.0 if other.is_empty() else 0.4 * min(_amount(c, p, e, target), int(other["max"]) - int(other["nexus"]))
		"rewrite":
			return 2.0 if not c.players[1 - p if e.get("side", "own") == "enemy" else p]["hand"].is_empty() else 0.0
		"climb":
			return 2.0 if c.players[p]["deck"].any(func(id): return c.card(id).has("climbs")) else 0.0
		"herd":
			return 2.5
		"boil_over":
			return 2.0
		"arm_nexus":
			return 1.2 * _amount(c, p, e, target, "power") + (1.5 if e.has("keyword") else 0.0)
		"nexus_strike":
			return 0.8 * SmallLands.keep_power(c, p)
		"strike_together":
			var worth = 0.0
			for uid in Effects.targets(c, "team_champions", {"player": p, "source": source}):
				var hit = c.power_of(c.find_unit(uid))
				if e.get("target", "") == "enemy_nexus":
					worth += (100.0 if hit >= c.players[1 - p]["nexus"] else 0.9 * hit)
					continue
				for h in _affected(c, p, e, target, source):
					worth += h["share"] * _damage_delta(c, p, h["u"], hit, true)
			return worth
	return 0.5

# Removal on a small target is worth less to a patient style that saves it for threats.
func _removal_gain(c, value):
	var r = float(_w["removal"])
	if r < 1.0 and value < 5.0:
		return value * r
	return value

# What `amt` non-combat damage to unit u is worth to side p.
func _damage_delta(c, p, u, amt, chosen):
	var mine = u["owner"] == p
	if not mine and chosen and c.has_kw(u, "spellshield"):
		return -1.0
	if c.has_kw(u, "barrier"):
		return -0.5 if mine else 0.5
	var dealt = amt - (1 if c.has_kw(u, "tough") else 0)
	if dealt <= 0:
		return 0.0
	var lethal = dealt >= c.health_of(u)
	var delta = 0.0
	if lethal and not c.has_kw(u, "deathless"):
		delta = _value(c, u) + Missions.candle(c, u["owner"])
	elif lethal:
		delta = 0.5 + CMath.keyword_worth(c, "deathless")
	else:
		delta = 0.0 if c.has_kw(u, "regeneration") else 0.25 * dealt
	if mine:
		# Self-damage decks: a surviving ally may set off its own or its allies' damage abilities.
		if not lethal and (_listens(c, p, "ally_survives_damage") or _listens(c, p, "on_survive_damage") or _listens(c, p, "on_damaged")):
			return 1.5 + 0.2 * dealt
		return -5.0 if lethal else -delta
	return _removal_gain(c, delta) if lethal else delta

# Frostbite or Stun on unit u (side p's view).
func _disable_gain(c, p, u, op):
	if c.has_kw(u, "titanic"):
		return -0.5
	if u["owner"] == p:
		# Slumber and the like: a unit that grows while it is Frostbitten or Stunned wants it (2.1 Frostmere).
		return 1.5 if _wants_status(c, u) and not (u["frozen"] or u["stunned"]) else -1.5
	if op == "frostbite" and _listens(c, p, "enemy_frostbitten") and not u["frozen"]:
		return _disable_gain_plain(c, p, u, op) + 1.0   # Isveig counts every Frostbite she lands
	return _disable_gain_plain(c, p, u, op)

# Whether a unit's own or its keywords' abilities read its Frostbitten / Stunned status (source_has_status).
func _wants_status(c, u):
	var key = "status|%s|%s" % [u["card"], str(c.keywords_of(u))]
	if not _plan_cache.has(key):
		var text = JSON.stringify(c.card(u["card"]).get("abilities", []))
		for kw in c.keywords_of(u):
			text += JSON.stringify(c.keyword_abilities(c.db.keywords.get(kw, {})))
		_plan_cache[key] = text.contains("source_has_status")
	return _plan_cache[key]

func _disable_gain_plain(c, p, u, op):
	if u["frozen"] and op == "frostbite" or u["stunned"]:
		return -0.5
	var pw = float(c.power_of(u))
	for a in c.attacks:
		if a["attacker"] == u["uid"]:
			return pw + 3.0
		if a["blocker"] == u["uid"]:
			return pw + 1.5
	if c.phase == "main" and c.stack.is_empty():
		# Before its own attack: the unit blocks weakly (Frostbite) or not at all (Stun).
		if c.players[p]["attack_token"] and not c.players[p]["board"].is_empty():
			return 0.5 * pw + (1.0 if op == "stun" else 0.3)
		if op == "stun" and c.players[1 - p]["attack_token"]:
			return 0.6 * pw
	return -1.0

# Keywords that pay off when the unit attacks this round: the classic combat ones and pack keywords whose
# abilities go off on attack (Leap, Footfall, Overclock, Backdoor...).
const ATTACK_KEYWORDS = ["elusive", "overwhelm", "quick_attack", "double_attack", "fearsome", "challenger"]

static func _attack_keyword(c, kw):
	if ATTACK_KEYWORDS.has(kw):
		return true
	var info = c.db.keywords.get(kw, {})
	return typeof(info.get("abilities", [])) == TYPE_ARRAY and info.get("abilities", []).any(func(a): return typeof(a) == TYPE_DICTIONARY and a.get("trigger", "") == "on_attack")

# Pop (Hollow Carnival): each Balloon is a 1-cost Ephemeral body, and when it pops the card it copies does its
# When summoned / When played effects again. Popping counts toward win conditions and level-ups (counter "pops").
func _score_balloon(c, p, e, target, depth, source):
	var room = c.MAX_BOARD - c.players[p]["board"].size() - c.players[p]["landmarks"].size()
	if room <= 0:
		return -1.0
	var per = 1.0
	var of = []
	if e.has("target"):
		for h in _affected(c, p, e, target, source):
			of.append(h["u"]["card"])
		if of.is_empty():
			return -0.5
	else:
		of.append("")
	var total = 0.0
	var count = max(1, _amount(c, p, e, target, "count"))
	var made = 0
	for card_id in of:
		var payoff = 0.0
		if card_id != "" and c.db.cards.has(card_id) and depth < 2:
			payoff = 0.5 * clamp(_pop_payoff(c, p, card_id), 0.0, 8.0)
		for i in range(count):
			if made >= room:
				break
			made += 1
			total += per + payoff
	if _goal_counter(c, p, "pops") or _listens(c, p, "balloon_pops"):
		total += 1.2 * made
	return total

# What a card's When summoned / When played effects are worth again (a Balloon of it popping).
# A Balloon whose card makes Balloons of itself would score forever (Stack overflow in Battles > Simulation,
# 2026-12-11): payoffs nest POP_NEST deep at most.
const POP_NEST = 3
var _popping = 0
func _pop_payoff(c, p, card_id):
	if _popping >= POP_NEST:
		return 0.0
	_popping += 1
	var total = 0.0
	for ab in c.card(card_id).get("abilities", []):
		if typeof(ab) == TYPE_DICTIONARY and ab.get("trigger", "") in ["on_summon", "on_play"]:
			total += _score_list(c, p, ab.get("effects", []), -1)
	_popping -= 1
	return total

# Imprint / Sync: each target takes the stats and keywords of the strongest other ally that passes the filter.
func _score_mirror(c, p, e, target, source):
	var total = 0.0
	for h in _affected(c, p, e, target, source):
		var u = h["u"]
		var best = null
		for o in c.players[u["owner"]]["board"]:
			if o["uid"] == u["uid"]:
				continue
			if e.has("with_subtype") and not c.has_subtype(o, e["with_subtype"]):
				continue
			if e.has("with_keyword") and not c.has_kw(o, e["with_keyword"]):
				continue
			if best == null or c.power_of(o) > c.power_of(best):
				best = o
		if best == null:
			continue
		var gain = 0.9 * max(0, c.power_of(best) - c.power_of(u)) + 0.8 * max(0, c.health_of(best) - c.health_of(u))
		for kw in c.keywords_of(best):
			if not c.has_kw(u, kw) and not c.is_stacking(kw) and not _harmful(c, kw) and kw != "ephemeral":
				gain += max(0.0, CMath.keyword_worth(c, kw))
		total += h["share"] * (gain if u["owner"] == p else -gain)
	return total if total != 0.0 else -0.3

# ---------- deaths and attacks that pay off (2.1 champions) ----------
# What side u.owner gets back when u dies: its Last Breath effects (its own and its keywords': Eggbound, Splinter,
# Molt, Sporeburst...), a Balloon's pop, Recur (back on top of the deck). On the unit's worth scale.
func _death_payoff(c, u):
	if u.get("silenced", false) or _death_depth > 0:
		return 0.0
	_death_depth += 1
	var p = u["owner"]
	var total = 0.0
	var lists = []
	for ab in c.card(u["card"]).get("abilities", []):
		if typeof(ab) == TYPE_DICTIONARY and ab.get("trigger", "") in ["on_death", "last_breath"]:
			lists.append(ab.get("effects", []))
	for kw in c.keywords_of(u):
		var kinfo = c.db.keywords.get(kw, {})
		for ab in c.keyword_abilities(kinfo):
			if typeof(ab) == TYPE_DICTIONARY and ab.get("trigger", "") in ["on_death", "last_breath"]:
				lists.append(ab.get("effects", []))
		if kinfo.get("recur", false):
			total += 0.4 * _value(c, u)
	for effects in lists:
		total += 0.6 * _score_list(c, p, effects, -1, [], u["uid"])
	var of = str(u.get("pop_of", ""))
	if of != "" and c.db.cards.has(of):
		total += 0.6 * clamp(_pop_payoff(c, p, of), 0.0, 8.0) + (1.0 if _goal_counter(c, p, "pops") or _listens(c, p, "balloon_pops") else 0.0)
	_death_depth -= 1
	return max(0.0, total)

# What a unit loses its side by dying: its worth less what its death gives back (never below a fifth of it).
func _loss(c, u, worth):
	var key = "death|%d|%s|%d" % [u["uid"], u["card"], int(u.get("silenced", false))]
	if not _plan_cache.has(key):
		_plan_cache[key] = _death_payoff(c, u)
	return max(0.2 * worth, worth - _plan_cache[key]) + Missions.candle(c, u["owner"])

# This-round stats a unit gives itself when it attacks (Overclock, Trample, Strongman, Bloodrush...), so the
# trade predictor sees the attacker it will be. Public: the abilities are on the board.
func _attack_buff(c, u) -> Vector2i:
	var out = Vector2i.ZERO
	if u.get("silenced", false):
		return out
	var lists = []
	for ab in c.card(u["card"]).get("abilities", []):
		if typeof(ab) == TYPE_DICTIONARY and ab.get("trigger", "") == "on_attack":
			lists.append(ab)
	for kw in c.keywords_of(u):
		for ab in c.keyword_abilities(c.db.keywords.get(kw, {})):
			if typeof(ab) == TYPE_DICTIONARY and ab.get("trigger", "") == "on_attack":
				lists.append(ab)
	var ctx = {"player": u["owner"], "source": u["uid"]}
	for ab in lists:
		if Goals.conditions_progress(c, u["owner"], ab.get("conditions", []), u["uid"]) < 1.0:
			continue
		for e in ab.get("effects", []):
			if typeof(e) != TYPE_DICTIONARY or e.get("op", "") != "buff" or e.get("target", "") != "self" or _is_roll(e.get("power", 0)) or _is_roll(e.get("health", 0)):
				continue
			if Goals.conditions_progress(c, u["owner"], e.get("conditions", []), u["uid"]) < 1.0:
				continue
			out += Vector2i(int(Effects.value(c, e.get("power", 0), ctx)), int(Effects.value(c, e.get("health", 0), ctx)))
	return out

# What attacking gives up: a keyword that grows the unit every Round Start until it attacks (Dormant: it wakes
# and loses it). Patient styles wait longer; an aggressive one wakes its titans sooner.
func _attack_cost(c, u):
	var cost = 0.0
	for kw in c.keywords_of(u):
		var abilities = c.keyword_abilities(c.db.keywords.get(kw, {}))
		var grows = false
		var lost_on_attack = false
		for ab in abilities:
			if typeof(ab) != TYPE_DICTIONARY:
				continue
			for e in ab.get("effects", []):
				if typeof(e) != TYPE_DICTIONARY:
					continue
				if ab.get("trigger", "") == "round_start" and e.get("op", "") == "buff" and e.get("duration", "round") == "permanent":
					grows = true
				if ab.get("trigger", "") == "on_attack" and e.get("op", "") == "remove_keyword" and e.get("keyword", "") == kw:
					lost_on_attack = true
				# Waking counts toward a level-up or a win: then it is progress, not a cost.
				if ab.get("trigger", "") == "on_attack" and e.get("op", "") == "add_counter" and _goal_counter(c, u["owner"], str(e.get("counter", ""))):
					grows = false
		if grows and lost_on_attack:
			cost += 1.5 / max(0.5, float(_w["aggression"]))
	return cost

# What a unit's own When I attack effects (and its keywords') are worth to its side, besides self-buffs.
func _attack_payoff(c, u):
	if u.get("silenced", false):
		return 0.0
	var total = 0.0
	var lists = []
	for ab in c.card(u["card"]).get("abilities", []):
		if typeof(ab) == TYPE_DICTIONARY and ab.get("trigger", "") == "on_attack":
			lists.append(ab)
	for kw in c.keywords_of(u):
		for ab in c.keyword_abilities(c.db.keywords.get(kw, {})):
			if typeof(ab) == TYPE_DICTIONARY and ab.get("trigger", "") == "on_attack":
				lists.append(ab)
	for ab in lists:
		var effects = ab.get("effects", []).filter(func(e): return typeof(e) == TYPE_DICTIONARY and not (e.get("op", "") == "buff" and e.get("target", "") == "self"))
		var f = Goals.conditions_progress(c, u["owner"], ab.get("conditions", []), u["uid"])
		total += (1.0 if f >= 1.0 else 0.4 * f) * 0.6 * _score_list(c, u["owner"], effects, -1, [], u["uid"])
	return clamp(total, -3.0, 6.0)

func _score_grant(c, p, e, target, depth, source):
	var kw = e.get("keyword", "")
	if c.is_stacking(kw):
		return _score_effect(c, p, {"op": "add_stacks", "target": e.get("target", "chosen"), "keyword": kw, "amount": e.get("amount", 1)}, target, depth + 1, source)
	var spec = e.get("target", "chosen")
	if kw == "fickle":
		# Fickle on an enemy: it crosses over to you once the enemy has more units than you. On your own units: a risk.
		var ahead = c.players[1 - p]["board"].size() > c.players[p]["board"].size()
		var gain = 0.0
		for h in _affected(c, p, e, target, source):
			if not c.has_kw(h["u"], kw):
				gain += h["share"] * (0.6 if ahead else 0.3) * _value(c, h["u"]) * (1.0 if h["u"]["owner"] != p else -1.0)
		return gain if gain != 0.0 else -1.0
	var permanent = e.get("duration", "permanent") == "permanent"
	if _harmful(c, kw) and spec != "chosen":
		var foes = c.board_ids(1 - p).size()
		return -1.0 if foes == 0 else (1.5 * foes if spec == "all_enemies" else 2.0)
	var u = c.find_unit(target)
	if u != null and spec == "chosen" and _harmful(c, kw):
		if u["owner"] == p or c.has_kw(u, kw):
			return -2.0
		# Corrupted kills a 1-health unit at the next Round Start; otherwise it is slow attrition.
		return _value(c, u) if c.health_of(u) <= 1 else 1.0 + 0.4 * _value(c, u)
	var worth = max(0.2, CMath.keyword_worth(c, kw))
	var total = _everywhere_reach(c, p, e, target, source, worth) if permanent and e.get("everywhere", false) else 0.0
	for h in _affected(c, p, e, target, source):
		var hu = h["u"]
		if hu["owner"] != p or c.has_kw(hu, kw):
			continue
		if _in_combat(c, hu["uid"]):
			total += h["share"] * (2.5 + 2.0 * worth)
		elif permanent:
			total += h["share"] * worth
		elif (c.players[p]["attack_token"] or _rallying) and c.phase == "main" and _attack_keyword(c, kw):
			total += h["share"] * (0.8 if _rallying else 0.5) * worth
	return total if total > 0.0 else -1.0

func _score_buff(c, p, e, target, source):
	var permanent = e.get("duration", "round") == "permanent"
	var hits = _affected(c, p, e, target, source)
	var reach = 0.0
	if permanent and e.get("everywhere", false):
		var dp0 = c.effect_amount(p, _amount(c, p, e, target, "power"))
		var dh0 = c.effect_amount(p, _amount(c, p, e, target, "health"))
		reach = _everywhere_reach(c, p, e, target, source, 0.9 * dp0 + 0.8 * dh0)
	if hits.is_empty():
		return reach if reach > 0.0 else -1.0
	var total = reach
	for h in hits:
		var hu = h["u"]
		var dp = c.effect_amount(p, _amount(c, p, e, target, "power"))
		var dh = c.effect_amount(p, _amount(c, p, e, target, "health"))
		var d = 0.0
		if permanent:
			d = 0.9 * dp + 0.8 * dh
		elif _in_combat(c, hu["uid"]):
			d = _combat_swing(c, p, hu, Vector2i(dp, dh))
		elif (c.players[p]["attack_token"] or _rallying) and c.phase == "main":
			d = (0.6 if _rallying else 0.4) * (dp + dh)
		else:
			d = 0.15 * (dp + dh)
		total += h["share"] * (d if hu["owner"] == p else -d)
	return total

# Sleepers (Thyra's Thaw and the like): taking stacks off one of your units whose "when the last one goes" ability
# wakes it (transform, Frostbite all...) brings that payoff closer; taking the last ones off pays it now.
func _wake_gain(c, u, kw, amount):
	if amount >= 0 or _wake_depth > 0 or not c.has_kw(u, kw):
		return 0.0
	var payoff = _wake_payoff(c, u, kw)
	if payoff <= 0.0:
		return 0.0
	var left = c.stacks_of(u, kw)
	if left <= -amount:
		return payoff
	return payoff * float(-amount) / float(left + 1)

func _wake_payoff(c, u, kw):
	var total = 0.0
	_wake_depth += 1
	for ab in c.card(u["card"]).get("abilities", []):
		if typeof(ab) != TYPE_DICTIONARY or ab.get("trigger", "") != "on_stacks_gone":
			continue
		for fx in ab.get("effects", []):
			if typeof(fx) != TYPE_DICTIONARY:
				continue
			if fx.get("op", "") == "transform" and fx.get("target", "") == "self":
				total += max(0.0, _card_unit_value(c, u["owner"], fx.get("card", "")) - _value(c, u))
			else:
				total += max(0.0, _score_effect(c, u["owner"], fx, u["uid"], 1, u["uid"]))
	_wake_depth -= 1
	return total

# Everywhere buffs (Combat.add_everywhere) also reach the matching unit cards in hand and in the deck, so a buff for
# "your drakes" or "Hinako" is worth something while they are still in hand. Which cards it reaches follows
# Effects._record_everywhere; a card in hand counts most, deck cards less (they may never be drawn).
func _everywhere_reach(c, p, e, target, source, per_card):
	if per_card <= 0.0:
		return 0.0
	var spec = str(e.get("target", ""))
	var only = {}
	if Effects.EVERYWHERE_GROUPS.has(spec):
		only = Effects.EVERYWHERE_GROUPS[spec].duplicate()
	else:
		var u = c.find_unit(source if spec == "self" else target)
		if u == null or u["owner"] != p or u["uid"] == STAND_IN:
			return 0.0
		only["card"] = c.db.base_of(c.db.strip_mods(u["card"]))
	for k in ["with_subtype", "without_subtype", "with_keyword", "without_keyword"]:
		if e.has(k):
			only[k] = e[k]
	var entry = {"only": only}
	var in_hand = 0
	for id in c.players[p]["hand"]:
		if c.everywhere_fits(entry, id):
			in_hand += 1
	var in_deck = 0
	for id in c.players[p]["deck"]:
		if c.everywhere_fits(entry, id):
			in_deck += 1
	return per_card * (0.8 * in_hand + 0.3 * min(in_deck, 5))

# How much a temporary +X|+Y on a unit in combat changes the trade it is in (side p's view).
func _combat_swing(c, p, u, bonus):
	for a in c.attacks:
		var att = c.find_unit(a["attacker"])
		var blk = c.find_unit(a["blocker"])
		if att == null:
			continue
		if a["attacker"] == u["uid"] or a["blocker"] == u["uid"]:
			var is_att = a["attacker"] == u["uid"]
			var before = CMath.duel(c, att, blk)
			var after = CMath.duel(c, att, blk, bonus if is_att else Vector2i.ZERO, Vector2i.ZERO if is_att else bonus)
			var att_side = att["owner"]
			var before_v = _trade_value(c, p, att, blk, before)
			var after_v = _trade_value(c, p, att, blk, after)
			return after_v - before_v + 0.2 * (bonus.x + bonus.y)
	return 0.2 * (bonus.x + bonus.y)

# A predicted trade's worth to side p: units lost on each side and Nexus damage.
func _trade_value(c, p, att, blk, out):
	var v = 0.0
	var sign = 1.0 if att["owner"] == p else -1.0
	if out["att_dies"]:
		v -= sign * _value(c, att)
	if blk != null and out["blk_dies"]:
		v += sign * _value(c, blk)
	var foe_n = Missions.wall(c, 1 - att["owner"])
	v += sign * (_nexus_value(foe_n) - _nexus_value(foe_n - out["nexus"]) + Missions.planks(c, 1 - att["owner"], out["nexus"]))
	return v

# Counters that side p's champions level up with or its win conditions read.
func _goal_counter(c, p, counter):
	if counter == "":
		return false
	var ids = []
	for u in c.players[p]["board"]:
		ids.append(u["card"])
	ids.append_array(c.players[p]["hand"])
	for id in ids:
		if not c.db.cards.has(id):
			continue
		var info = c.card(id)
		if str(info.get("level_up", {}).get("counter", "")) == counter:
			return true
		for path in info.get("level_paths", []):
			if str(path.get("counter", "")) == counter:
				return true
		if JSON.stringify(info.get("abilities", [])).contains("\"" + counter + "\""):
			return true
	return false

# ---------- the other side's tricks ----------
# What a side might do in a fight with the mana it has left, read from public things only: its unspent mana and
# spell mana and how many cards it holds (never which cards). {chance, bonus}: the chance it holds a combat trick
# it can cast now, and the trick as +X|+X on one of its units. Normal and Hard respect open mana (a trade that a
# cheap trick turns around is worth less); Easy walks into tricks, as a beginner does.
const TRICK_PER_CARD = 0.1
const TRICK_MAX = 0.45
func trick_threat(c, side):
	if difficulty == "easy" or classic:
		return {"chance": 0.0, "bonus": Vector2i.ZERO}
	var them = c.players[side]
	var open = int(them["mana"]) + int(them["spell_mana"])
	var cards = them["hand"].size()
	if open <= 0 or cards == 0:
		return {"chance": 0.0, "bonus": Vector2i.ZERO}
	var size = 1 + int(open >= 3) + int(open >= 6)
	var chance = min(TRICK_MAX, TRICK_PER_CARD * cards) * (0.6 if open == 1 else 1.0)
	return {"chance": chance, "bonus": Vector2i(size, size)}

# ---------- blocks ----------
func _blocks(c, p):
	return _block_plan(c, p, "smart")

# Block plans from side p's view, judged with the trade predictor:
#   smart - the best trades and chump blocks that the Nexus damage they stop pays for; never dies to lethal
#   safe  - only blocks where the blocker survives
#   trade - blocks that kill the attacker, even if the blocker dies too
#   wall  - stop as much damage as possible (biggest attackers first, cheapest blockers)
func _block_plan(c, p, mode):
	var result = {}
	var used = []
	var open = []
	for a in c.attacks:
		if a["blocker"] != -1:
			used.append(a["blocker"])
	for a in c.attacks:
		var att = c.find_unit(a["attacker"])
		if att != null and not a["was_blocked"] and a["blocker"] == -1:
			open.append(att)
	if open.is_empty():
		return result
	var nexus = Missions.wall(c, p)
	var incoming = 0
	for att in open:
		incoming += CMath.unblocked_damage(c, att)
	var safety = float(_w["safety"])
	var chump = float(_w["chump"])
	var trick = trick_threat(c, 1 - p) if mode == "smart" else {"chance": 0.0}
	var pairs = []
	for att in open:
		var raw = CMath.unblocked_damage(c, att)
		for b in c.players[p]["board"]:
			if used.has(b["uid"]) or not c.can_block(b, att):
				continue
			var out = CMath.duel(c, att, b)
			var stopped = raw - out["nexus"]
			var kill = _loss(c, att, _value(c, att)) if out["att_dies"] and not c.has_kw(att, "ephemeral") else 0.0
			var lost = _loss(c, b, _value(c, b)) if out["blk_dies"] else 0.0
			match mode:
				"safe":
					if out["blk_dies"]:
						continue
				"trade":
					if not out["att_dies"] or c.has_kw(att, "ephemeral"):
						continue
				"wall":
					pairs.append({"att": att["uid"], "blk": b["uid"], "score": stopped * 10.0 - lost, "stopped": stopped})
					continue
			var pr = {"att": att["uid"], "blk": b["uid"], "stopped": stopped, "kill": kill, "lost": lost,
				"gate": Missions.planks(c, p, raw) - Missions.planks(c, p, out["nexus"]),
				"chump": out["blk_dies"] and not out["att_dies"]}
			# The attacker's open mana: a trick on the attacker may turn a good block into a lost blocker.
			if trick["chance"] > 0.0:
				var ot = CMath.duel(c, att, b, trick["bonus"])
				pr["trick"] = {"stopped": raw + trick["bonus"].x - ot["nexus"],
					"kill": _loss(c, att, _value(c, att)) if ot["att_dies"] and not c.has_kw(att, "ephemeral") else 0.0,
					"lost": _loss(c, b, _value(c, b)) if ot["blk_dies"] else 0.0, "chump": ot["blk_dies"] and not ot["att_dies"]}
			pairs.append(pr)
	var blocked_damage = 0
	if mode == "wall":
		pairs.sort_custom(func(x, y): return x["score"] > y["score"])
		for pr in pairs:
			if result.has(pr["att"]) or used.has(pr["blk"]):
				continue
			result[pr["att"]] = pr["blk"]
			used.append(pr["blk"])
			blocked_damage += pr["stopped"]
	else:
		# One block at a time, best first. The Nexus damage a block stops is worth what it is worth after the rest of
		# the attack lands (two big attackers at 20 Nexus: a chump block that keeps it off 3 is worth a lot more than
		# 10 points off a full Nexus), so each pick is judged against the damage still coming in.
		var left = pairs.duplicate()
		while not left.is_empty():
			var after = nexus - (incoming - blocked_damage)
			var best = null
			for pr in left:
				if result.has(pr["att"]) or used.has(pr["blk"]):
					continue
				pr["score"] = _block_score(pr, after, safety, chump)
				if pr.has("trick"):
					pr["score"] -= trick["chance"] * max(0.0, pr["score"] - _block_score(pr["trick"], after, safety, chump))
				if best == null or pr["score"] > best["score"]:
					best = pr
			if best == null or (mode == "smart" and best["score"] <= 0.3):
				break
			left.erase(best)
			result[best["att"]] = best["blk"]
			used.append(best["blk"])
			blocked_damage += best["stopped"]
	# Never take lethal when blocks can prevent it: add the blocks that stop the most damage.
	if mode in ["smart", "wall"] and incoming - blocked_damage >= nexus:
		var by_stop = pairs.duplicate()
		by_stop.sort_custom(func(x, y): return x["stopped"] > y["stopped"])
		for pr in by_stop:
			if incoming - blocked_damage < nexus:
				break
			if result.has(pr["att"]) or used.has(pr["blk"]) or pr["stopped"] <= 0:
				continue
			result[pr["att"]] = pr["blk"]
			used.append(pr["blk"])
			blocked_damage += pr["stopped"]
	return result

# A block's worth when `after` is the Nexus left once the attack not yet blocked lands.
func _block_score(pr, after, safety, chump):
	var stop_value = (_nexus_value(after + pr["stopped"]) - _nexus_value(after)) * safety
	if pr["chump"]:
		stop_value *= chump   # a chump block: only the damage it stops pays for it
	return pr["kill"] + stop_value + pr.get("gate", 0.0) - pr["lost"]

# ---------- attacks ----------
# The attack group by predicted trades: each attacker is matched against the defender's best block for it
# (from the defender's visible board); it joins when the trade or the Nexus damage it brings is worth it.
func _attackers(c, p):
	var foe = 1 - p
	var cands = []
	for u in c.players[p]["board"]:
		if c.can_be_attacker(u) and c.strike_power(u) > 0:
			cands.append(u)
	if cands.is_empty():
		return []
	var foe_nexus = Missions.wall(c, foe)
	var aggression = float(_w["aggression"])
	var trick = trick_threat(c, foe)
	var worth = {}
	var loss = {}     # what a death costs its side, less what the death gives back (Last Breath, pops)
	var bonus = {}    # this-round stats an attacker gives itself when it attacks
	for u in c.players[p]["board"] + c.players[foe]["board"]:
		worth[u["uid"]] = _value(c, u)
		loss[u["uid"]] = _loss(c, u, worth[u["uid"]])
	for u in cands:
		bonus[u["uid"]] = _attack_buff(c, u)
	var blockers = []
	for d in c.players[foe]["board"]:
		if not d["stunned"] and not c.has_kw(d, "immobile") and not c.has_kw(d, "cant_block"):
			blockers.append(d)
	# Challenger and Vulnerable: pull the enemy that gives the best trade.
	var pulled = []
	var challenge = {}
	for u in cands:
		var best_d = null
		var best_gain = 0.0
		for d in c.players[foe]["board"]:
			if pulled.has(d["uid"]) or not c.can_be_pulled(d) or not (c.has_kw(u, "challenger") or c.has_kw(d, "vulnerable")):
				continue
			var out = CMath.duel(c, u, d, bonus[u["uid"]], Vector2i.ZERO, true)
			var gain = (loss[d["uid"]] if out["blk_dies"] else 0.0) - (loss[u["uid"]] if out["att_dies"] else 0.0)
			if gain > best_gain:
				best_gain = gain
				best_d = d
		if best_d != null:
			challenge[u["uid"]] = best_d["uid"]
			pulled.append(best_d["uid"])
	# All in when the damage that gets through is lethal.
	var total = 0
	for u in cands:
		total += CMath.unblocked_damage(c, u)
	var free_blockers = blockers.filter(func(d): return not pulled.has(d["uid"]))
	var all_in = total >= foe_nexus and potential_damage(c, p) >= foe_nexus
	# Strongest attackers first meet the defender's best blocker.
	cands.sort_custom(func(x, y): return worth[x["uid"]] > worth[y["uid"]])
	var taken = []
	var group = []
	var threshold = 0.6 - 0.6 * aggression
	for u in cands:
		var entry = {"attacker": u["uid"]}
		var gain = 0.0
		if challenge.has(u["uid"]):
			entry["challenge"] = challenge[u["uid"]]
			var d = c.find_unit(challenge[u["uid"]])
			var out = CMath.duel(c, u, d, bonus[u["uid"]])
			gain = (loss[d["uid"]] if out["blk_dies"] else 0.0) - (loss[u["uid"]] if out["att_dies"] else 0.0) + 0.5
			if trick["chance"] > 0.0:
				var ct = CMath.duel(c, u, d, bonus[u["uid"]], trick["bonus"])
				var gain_ct = (loss[d["uid"]] if ct["blk_dies"] else 0.0) - (loss[u["uid"]] if ct["att_dies"] else 0.0) + 0.5
				gain -= trick["chance"] * max(0.0, gain - gain_ct)
		else:
			var raw = CMath.duel(c, u, null, bonus[u["uid"]])["nexus"]
			var hit_value = (_nexus_value(foe_nexus) - _nexus_value(foe_nexus - raw)) * aggression + Missions.planks(c, foe, raw)
			# The defender's best block against this attacker (by the defender's own trade value).
			var best_def = null
			var best_def_score = 0.3
			for d in free_blockers:
				if taken.has(d["uid"]) or not c.can_block(d, u):
					continue
				var out2 = CMath.duel(c, u, d, bonus[u["uid"]])
				var def_score = (loss[u["uid"]] if out2["att_dies"] else 0.0) - (loss[d["uid"]] if out2["blk_dies"] else 0.0) \
					+ 0.8 * (raw - out2["nexus"]) * (0.5 if out2["blk_dies"] and not out2["att_dies"] else 1.0)
				if def_score > best_def_score:
					best_def_score = def_score
					best_def = {"d": d, "out": out2}
			if best_def == null:
				gain = hit_value
			else:
				taken.append(best_def["d"]["uid"])
				var o = best_def["out"]
				gain = (loss[best_def["d"]["uid"]] if o["blk_dies"] else 0.0) - (loss[u["uid"]] if o["att_dies"] else 0.0) \
					+ (_nexus_value(foe_nexus) - _nexus_value(foe_nexus - o["nexus"])) * aggression + Missions.planks(c, foe, o["nexus"])
				# The defender's open mana: a trick on its blocker may turn the trade around.
				if trick["chance"] > 0.0:
					var ot = CMath.duel(c, u, best_def["d"], bonus[u["uid"]], trick["bonus"])
					var gain_t = (loss[best_def["d"]["uid"]] if ot["blk_dies"] else 0.0) - (loss[u["uid"]] if ot["att_dies"] else 0.0) \
						+ (_nexus_value(foe_nexus) - _nexus_value(foe_nexus - ot["nexus"])) * aggression + Missions.planks(c, foe, ot["nexus"])
					gain -= trick["chance"] * max(0.0, gain - gain_t)
		if c.has_kw(u, "ephemeral"):
			gain += 1.0     # it dies at Round End anyway
		# Its own When I attack effects (Footfall, Breath, Hurl, Backdoor...) go off just by attacking.
		gain += _attack_payoff(c, u) - _attack_cost(c, u)
		if all_in or gain > threshold:
			group.append(entry)
	# Support helps the ally attacking to its right, so Support units go first, each before a non-Support ally.
	var helpers = group.filter(func(e): return c.has_kw(c.find_unit(e["attacker"]), "support"))
	if not helpers.is_empty() and helpers.size() < group.size():
		var others = group.filter(func(e): return not helpers.has(e))
		var ordered = []
		for i in range(max(helpers.size(), others.size())):
			if i < helpers.size():
				ordered.append(helpers[i])
			if i < others.size():
				ordered.append(others[i])
		group = ordered
	return _on_ground(c, p, group)

# Living ground (src/engine/battlefield.gd): puts an attack group in the lanes that suit it best. Each attacker is
# worth something on each ground (the damage it brings when nobody blocks, and the trade the defender would pick, or
# the enemy it challenges), and the best way to share out the lanes, two attackers each, wins.
func _on_ground(c, p, group):
	if c.field.is_empty() or group.is_empty():
		return group
	var lanes = c.field["lanes"]
	var worth = []
	for e in group:
		var by_kind = {}
		for kind in lanes:
			if not by_kind.has(kind):
				by_kind[kind] = _ground_worth(c, p, e, kind)
		worth.append(by_kind)
	var best = _share_lanes(worth, lanes, 0, [0, 0, 0])
	var out = []
	for i in range(group.size()):
		var e = group[i].duplicate()
		e["lane"] = best["to"][i]
		out.append(e)
	return out

func _share_lanes(worth, lanes, i, held) -> Dictionary:
	if i >= worth.size():
		return {"v": 0.0, "to": []}
	var best = {"v": -INF, "to": []}
	for lane in range(lanes.size()):
		if held[lane] >= Battlefield.ROOM:
			continue
		held[lane] += 1
		var rest = _share_lanes(worth, lanes, i + 1, held)
		held[lane] -= 1
		var v = worth[i][lanes[lane]] + rest["v"]
		if v > best["v"]:
			best = {"v": v, "to": [lane] + rest["to"]}
	return best

func _ground_worth(c, p, entry, kind) -> float:
	var u = c.find_unit(entry["attacker"])
	var foe_nexus = c.players[1 - p]["nexus"]
	var own = _loss(c, u, _value(c, u))
	var pulled = c.find_unit(entry.get("challenge", -1))
	var free = CMath.duel(c, u, null, Vector2i.ZERO, Vector2i.ZERO, false, kind)
	var open = _nexus_value(foe_nexus) - _nexus_value(foe_nexus - free["nexus"]) - (own if free["att_dies"] else 0.0)
	var worst = open
	for d in ([pulled] if pulled != null else c.players[1 - p]["board"]):
		if pulled == null and not c.can_block(d, u):
			continue
		var out = CMath.duel(c, u, d, Vector2i.ZERO, Vector2i.ZERO, pulled != null, kind)
		var v = (_loss(c, d, _value(c, d)) if out["blk_dies"] else 0.0) - (own if out["att_dies"] else 0.0) \
			+ _nexus_value(foe_nexus) - _nexus_value(foe_nexus - out["nexus"])
		if pulled != null:
			return v
		worst = min(worst, v)
	return 0.4 * open + 0.6 * worst
