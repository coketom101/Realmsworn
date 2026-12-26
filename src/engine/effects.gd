extends RefCounted
# Data-driven effect resolution. No content is executed as code.
# `c` is the combat engine. `ctx`: {player, source (uid or -1), target, event_unit, event_card, noncombat}
# Numbers in effects may be plain integers or value expressions (see value()).
const ItemRarity = preload("res://src/engine/item_rarity.gd")
const PowerFantasy = preload("res://src/engine/power_fantasy.gd")
const LastStand = preload("res://src/engine/last_stand.gd")
static var _lands = null

# (small_lands.gd preloads this file, so it is loaded on first use)
static func lands():
	if _lands == null:
		_lands = load("res://src/engine/small_lands.gd")
	return _lands

const MAX_REPEAT = 20
const MAX_DEPTH = 8

# ---------- values ----------
# Expressions are small JSON objects, never code:
#   5 | {"counter": name, "scope": "game"|"adventure"} | {"count": what} | {"stat": "power"|"health", "of": target}
#   {"round": true} | {"nexus": "own"|"enemy"} | {"random": [min, max]}
#   {"stacks": keyword, "of": target (default "self")} | {"spent": true} (stacks spent by spend_stacks)
#   {"stat": "cost", "of": target} (a unit's card cost) | {"stat": "equipped", "of": target} (1 if it carries equipment) | {"event_cost": true} (cost of the event card)
#   {"nexus_max": "own"|"enemy"} | {"event_amount": true} | {"mod": [a, b]} (a modulo b, never negative)
#   {"subtype_count": id, "in": "board"|"enemies"|"landmarks"|"hand"|"deck"|"dead"} (your cards of a subtype; default your board)
#   {"region_count": region name, "in": "board"|"hand"|"deck"|"dead"} (your cards that print that region)
#   {"copies_in_deck": card id} | {"nexus_power": true} | {"purse": true} | {"other_throne": true} (small_lands.gd)
#   {"add": [...]} {"mul": [...]} {"sub": [a, b]} {"div": [a, b]} {"min": [...]} {"max": [...]}
static func value(c, v, ctx, depth = 0) -> int:
	if typeof(v) == TYPE_INT:
		return v
	if typeof(v) == TYPE_FLOAT:
		return int(v)
	if typeof(v) != TYPE_DICTIONARY or depth > MAX_DEPTH:
		return 0
	var p = ctx["player"]
	if v.has("counter_steps"):
		# counter_added: how many multiples of `every` the event's counter passed (0 for another counter).
		if str(ctx.get("event_counter", "")) != str(v["counter_steps"]):
			return 0
		var every = max(1, value(c, v.get("every", 1), ctx, depth + 1))
		return int(floor(int(ctx.get("event_to", 0)) / float(every))) - int(floor(int(ctx.get("event_from", 0)) / float(every)))
	if v.has("counter"):
		if v.get("scope", "game") == "adventure":
			return int(c.players[p]["persist"]["counters"].get(v["counter"], 0))
		return int(c.players[p]["counters"].get(v["counter"], 0))
	if v.has("count"):
		return count(c, v["count"], p)
	if v.has("subtype_count"):
		return subtype_count(c, str(v["subtype_count"]), str(v.get("in", "board")), p)
	if v.has("region_count"):
		return region_count(c, str(v["region_count"]), str(v.get("in", "board")), p)
	if v.has("stacks"):
		var spec = v.get("of", "self")
		var st = targets(c, spec, ctx) if spec != "self" else [ctx.get("source", -1)]
		var su = c.find_unit(st[0]) if not st.is_empty() else null
		if su == null:
			# A unit that just died: its Last Breath reads the stacks it had.
			return int(ctx.get("source_stacks", {}).get(v["stacks"], 0)) if spec == "self" else 0
		return c.stacks_of(su, v["stacks"])
	if v.has("spent"):
		return int(ctx.get("spent", 0))
	if v.has("countdown"):
		# Chronicles (Mabyn): the countdown left on the source landmark ("self"), or -1.
		var lm = c.find_landmark(ctx.get("source", -1))
		return int(lm["countdown"]) if lm != null else -1
	if v.has("hand_distinct"):
		# Key Shards (Halja): how many different cards of a subtype are in your hand.
		var seen = {}
		for id in c.players[p]["hand"]:
			if c.db.materialize(id) and c.card(id).get("subtypes", []).has(str(v["hand_distinct"])):
				seen[c.db.base_of(c.db.strip_mods(str(id)))] = true
		return seen.size()
	if v.has("event_cost"):
		# The cost of the event card (the card discarded, played, cast or created), hand changes included.
		var ec = str(_event_card(c, ctx))
		return int(c.card(ec).get("cost", 0)) if ec != "" and c.db.materialize(ec) else 0
	if v.has("stat"):
		var ts = targets(c, v.get("of", "event_unit"), ctx)
		var u = c.find_unit(ts[0]) if not ts.is_empty() else null
		if u == null:   # a unit that just died: whether it carried equipment is still known
			return 1 if v["stat"] == "equipped" and v.get("of", "event_unit") == "event_unit" and str(ctx.get("event_equip", "")) != "" else 0
		if v["stat"] == "cost":
			return int(c.card(u["card"]).get("cost", 0))
		if v["stat"] == "equipped":
			return 1 if u["equip"] != "" else 0
		return c.power_of(u) if v["stat"] == "power" else max(0, c.health_of(u))
	if v.has("round"):
		return c.round_num
	if v.has("nexus"):
		return c.players[p if v["nexus"] == "own" else 1 - p]["nexus"]
	if v.has("nexus_max"):
		return c.players[p if v["nexus_max"] == "own" else 1 - p]["max_nexus"]
	if v.has("event_amount"):
		# How much the event moved: the damage a Nexus took (nexus_damaged), the healing past full (nexus_overheals),
		# the healing done (you_heal).
		return int(ctx.get("amount", 0))
	# The eight small lands (small_lands.gd): copies of a card in your deck, your Nexus's own Power, your coins, the
	# health of the throne you are not sitting on.
	if v.has("copies_in_deck"):
		return lands().copies_in_deck(c, p, str(v["copies_in_deck"]))
	if v.has("nexus_power"):
		return lands().keep_power(c, p)
	if v.has("purse"):
		return lands().purse(c, p)
	if v.has("other_throne"):
		return int(c.players[p].get("throne", {}).get("nexus", 0))
	if v.has("mod"):
		var m = value(c, v["mod"][1], ctx, depth + 1)
		return 0 if m == 0 else posmod(value(c, v["mod"][0], ctx, depth + 1), m)
	if v.has("random"):
		var lo = value(c, v["random"][0], ctx, depth + 1)
		var hi = value(c, v["random"][1], ctx, depth + 1)
		return lo + c.rng.next_int(max(1, hi - lo + 1))
	for op in ["add", "mul", "min", "max", "sub", "div"]:
		if v.has(op):
			var args = []
			for a in v[op]:
				args.append(value(c, a, ctx, depth + 1))
			if args.is_empty():
				return 0
			var out = args[0]
			for i in range(1, args.size()):
				match op:
					"add": out += args[i]
					"mul": out *= args[i]
					"min": out = min(out, args[i])
					"max": out = max(out, args[i])
					"sub": out -= args[i]
					"div": out = out / args[i] if args[i] != 0 else 0
			return out
	c.fail("Unknown value expression: " + str(v))
	return 0

static func count(c, what, p):
	match what:
		"allies": return c.players[p]["board"].size()
		"enemies": return c.players[1 - p]["board"].size()
		"hand": return c.players[p]["hand"].size()
		"enemy_hand": return c.players[1 - p]["hand"].size()
		"attack_token": return 1 if c.players[p]["attack_token"] else 0
		"deck": return c.players[p]["deck"].size()
		"enemy_deck": return c.players[1 - p]["deck"].size()
		"enemy_hand": return c.players[1 - p]["hand"].size()
		"landmarks": return c.players[p]["landmarks"].size()
		"equipped_allies": return c.equipped_ids(p).size()
		"dead_allies": return c.players[p]["dead"].size()
		"spell_mana": return c.players[p]["spell_mana"]
		"mana": return c.players[p]["mana"]
		"gems": return c.players[p]["gems"]
		"levelups": return int(c.players[p]["counters"].get("champion_levelups", 0))
		"fine_items": return ItemRarity.fine_items(c, p)
		"din": return max(0, c.din)
		"season": return c.season
		"masks": return c.players[p]["board"].filter(func(u): return u.has("mask_of")).size()
		"attackers": return c.attacks.size() if c.attacking_player == p else 0
		# 63 new champions (Mighty): your allies with 5 or more Power.
		"strong_allies": return c.players[p]["board"].filter(func(u): return c.power_of(u) >= 5).size()
		# The Forgotten One: keywords in your Notebook, marks waiting on the enemy board.
		"notebook": return c.players[p].get("notebook", []).size()
		"spots": return c.players[1 - p].get("spots", []).size()
	c.fail("Unknown count: " + str(what))
	return 0

# How many of your units (board), the enemy's units (enemies) or your cards in hand, deck or grave are of a subtype.
static func subtype_count(c, sub, where, p):
	var n = 0
	match where:
		"board", "enemies":
			for u in c.players[p if where == "board" else 1 - p]["board"]:
				if c.has_subtype(u, sub):
					n += 1
		"landmarks":
			# The Void War: your landmarks of a subtype (Vael'Kor's Rifts, Seralyth's Prisms).
			for lm in c.players[p]["landmarks"]:
				if c.db.materialize(lm["card"]) and c.card(lm["card"]).get("subtypes", []).has(sub):
					n += 1
		"hand", "deck", "dead":
			for id in c.players[p][where]:
				if c.db.materialize(id) and c.card(id).get("subtypes", []).has(sub):
					n += 1
		_:
			c.fail("Unknown subtype_count place: " + where)
	return n

# How many of your units (board) or cards in hand, deck or grave print a region (Allegiance, 63 new champions).
static func region_count(c, region, where, p):
	var n = 0
	match where:
		"board":
			for u in c.players[p]["board"]:
				if str(c.card(u["card"]).get("region", "")) == region:
					n += 1
		"hand", "deck", "dead":
			for id in c.players[p][where]:
				if c.db.materialize(id) and str(c.card(id).get("region", "")) == region:
					n += 1
		_:
			c.fail("Unknown region_count place: " + where)
	return n

# ---------- conditions ----------
static func conditions_met(c, conditions, ctx):
	for cond in conditions:
		if not condition(c, cond, ctx):
			return false
	return true

static func condition(c, cond, ctx):
	var ev = c.find_unit(ctx.get("event_unit", -1))
	var p = ctx["player"]
	match cond["type"]:
		"damage_is_noncombat":
			return ctx.get("noncombat", false)
		"event_unit_is_champion":
			return ev != null and c.is_champion(ev)
		"event_unit_has_keyword":
			if ev == null:
				return ctx.get("event_keywords", []).has(cond["keyword"])   # a unit that just died
			return c.has_kw(ev, cond["keyword"])
		"event_is_other":
			return ctx.get("event_unit", -1) != ctx.get("source", -2)
		"event_card_is":
			return c.db.base_of(_event_card(c, ctx)) == cond["card"]
		"event_card_type":
			var id = _event_card(c, ctx)
			return id != "" and c.card(id)["type"] == cond["card_type"]
		"event_card_region":
			# 63 new champions (Allegiance): the event card prints that region.
			var rid = _event_card(c, ctx)
			return rid != "" and str(c.card(rid).get("region", "")) == str(cond.get("region", ""))
		"event_card_subtype":
			var sid = _event_card(c, ctx)
			return sid != "" and c.card(sid).get("subtypes", []).has(cond.get("subtype", ""))
		"event_unit_subtype":   # the unit itself: a kill's event_card is what it killed
			return ev != null and c.card(ev["card"]).get("subtypes", []).has(cond.get("subtype", ""))
		"event_unit_survives":
			return ev != null and c.health_of(ev) > 0
		"event_unit_is_ally":
			return ev != null and ev["owner"] == p
		"source_is_champion":
			var s = c.find_unit(ctx.get("source", -1))
			return s != null and c.is_champion(s)
		"source_is_attacking":
			for a in c.attacks:
				if a["attacker"] == ctx.get("source", -1):
					return true
			return false
		"event_card_is_champion":
			var cid = _event_card(c, ctx)
			return cid != "" and c.db.cards.has(cid) and c.card(cid).get("champion", false)
		"event_unit_has_stacks":
			if ev == null:
				return int(ctx.get("event_stacks", {}).get(cond["keyword"], 0)) >= value(c, cond.get("value", 1), ctx)
			return c.stacks_of(ev, cond["keyword"]) >= value(c, cond.get("value", 1), ctx)
		"champion_on_board":
			for u in c.players[p]["board"]:
				if c.is_champion(u) and (not cond.has("card") or c.db.base_of(u["card"]) == cond["card"] or c.card(u["card"]).get("base", "") == cond["card"]):
					return true
			return false
		"compare":
			var a = value(c, cond["left"], ctx)
			var b = value(c, cond["right"], ctx)
			match cond.get("op", ">="):
				">=": return a >= b
				">": return a > b
				"<=": return a <= b
				"<": return a < b
				"==": return a == b
				"!=": return a != b
			return false
		"on_beat":
			# Cadence: the card being played is On the Beat (Combat._cadence).
			return c.players[p].get("on_beat", false)
		"season_is":
			return c.season >= 0 and c.SEASONS[c.season].to_lower() == str(cond.get("season", "")).to_lower()
		"counter_at_least":
			return value(c, {"counter": cond["counter"], "scope": cond.get("scope", "game")}, ctx) >= value(c, cond["value"], ctx)
		"round_at_least":
			return c.round_num >= int(cond["value"])
		"event_rarity_at_least":
			# A Talisman's roll (talisman_rolled): 0 common, 1 rare, 2 epic, 3 legendary.
			return int(ctx.get("rarity", -1)) >= ItemRarity.rank(cond.get("rarity", "common"))
		"source_has_status":
			# 63 new champions batch 2 (Slumber): the source unit is Frostbitten or Stunned right now.
			var su = c.find_unit(ctx.get("source", -1))
			if su == null:
				return false
			return su.get("frozen", false) if str(cond.get("status", "")) == "frostbitten" else su.get("stunned", false)
		"top_card_type":
			# 63 new champions batch 2 (Augury): the top card of your deck is a unit / spell / ...
			var deck = c.players[p]["deck"]
			return deck.size() > 0 and c.card(deck[0])["type"] == str(cond.get("card_type", ""))
		"played_from_edge":
			# Edgeplay (Dace): the card just played came from the leftmost or rightmost place in hand.
			return bool(c.players[ctx["player"]].get("edge_play", false))
		"surged":
			# Surge (Ivo): its extra Surge cost was paid when the card was played.
			return bool(c.players[ctx["player"]].get("surged", false))
		"bribed":
			# Bribe (Cosimo): the gold of the card just played was paid.
			return bool(c.players[ctx["player"]].get("bribed", false))
		"on_throne":
			# Two thrones (Eirlys): you sit on throne 1 (your own Nexus) or 2.
			return c.players[p].has("throne") and lands().seat_of(c, p) == int(cond.get("seat", 1))
		"holds_regalia":
			# The Regalia (Aurenne): side own (default) or enemy holds the crown right now.
			return c.regalia == (1 - p if str(cond.get("side", "own")) == "enemy" else p)
		"took_path":
			# Branching level-ups: a champion on this side levelled up along that path this battle.
			return c.players[p].get("paths", []).has(str(cond.get("path", "")))
		"chance":
			return c.rng.next_int(100) < int(cond["percent"])
		"not":
			return not condition(c, cond["condition"], ctx)
		"any":
			for sub in cond["conditions"]:
				if condition(c, sub, ctx):
					return true
			return false
	c.fail("Unknown condition: " + str(cond["type"]))
	return false

static func _event_card(c, ctx):
	if ctx.has("event_card"):
		return ctx["event_card"]
	var ev = c.find_unit(ctx.get("event_unit", -1))
	return ev["card"] if ev != null else ""

# ---------- targets ----------
static func targets(c, spec, ctx):
	var p = ctx["player"]
	match spec:
		"chosen":
			return [ctx.get("target", -1)]
		"chosen2", "chosen3":
			# the second or third pick of a multi-target spell (-1 when it was lost)
			var picks = ctx.get("targets", [])
			var at = 1 if spec == "chosen2" else 2
			return [picks[at]] if at < picks.size() else []
		"all_chosen":
			var picks = ctx.get("targets", [ctx.get("target", -1)])
			return picks.filter(func(t): return t != -1)
		"self":
			return [ctx.get("source", -1)]
		"event_unit":
			return [ctx.get("event_unit", -1)]
		"all_allies":
			return c.board_ids(p)
		"all_enemies":
			return c.board_ids(1 - p)
		"all_units":
			return c.board_ids(p) + c.board_ids(1 - p)
		"other_allies":
			var ids = c.board_ids(p)
			ids.erase(ctx.get("source", -1))
			return ids
		"all_equipped_allies":
			return c.equipped_ids(p)
		"all_ally_landmarks":
			return c.landmark_ids(p)
		"all_enemy_landmarks":
			return c.landmark_ids(1 - p)
		# Your other landmark closest to going off (lowest countdown left; ties: the oldest). Ottoline's charges.
		"soonest_ally_landmark":
			var best = []
			var low = 0
			for l in c.players[p]["landmarks"]:
				if l["uid"] == ctx.get("source", -1) or int(l["countdown"]) <= 0:
					continue
				if best.is_empty() or int(l["countdown"]) < low:
					best = [l["uid"]]
					low = int(l["countdown"])
			return best
		"random_enemy":
			return _random_one(c, c.board_ids(1 - p))
		"random_ally":
			return _random_one(c, c.board_ids(p))
		"ally_champions":
			return c.board_ids(p).filter(func(uid): return c.is_champion(c.find_unit(uid)))
		# The two champions of the Team Ultimate being let go (team_ult.gd); anywhere else, your champions.
		"team_champions":
			var pair = ctx.get("team", []).filter(func(uid): return c.find_unit(uid) != null)
			return pair if not ctx.get("team", []).is_empty() else targets(c, "ally_champions", ctx)
		# Six-star rework: enemies with a status, and your allies in the current attack.
		"frostbitten_enemies":
			return c.board_ids(1 - p).filter(func(uid): return c.find_unit(uid).get("frozen", false))
		"stunned_enemies":
			return c.board_ids(1 - p).filter(func(uid): return c.find_unit(uid).get("stunned", false))
		# 63 new champions batch 2 (Slumber): your own Frostbitten or Stunned allies.
		"frostbitten_allies":
			return c.board_ids(p).filter(func(uid): return c.find_unit(uid).get("frozen", false))
		"stunned_allies":
			return c.board_ids(p).filter(func(uid): return c.find_unit(uid).get("stunned", false))
		"attacking_allies":
			var ids = []
			for a in c.attacks:
				if c.attacking_player == p and c.find_unit(a["attacker"]) != null:
					ids.append(a["attacker"])
			return ids
		"strongest_ally":
			return _extreme(c, c.board_ids(p), true)
		"weakest_ally":
			return _extreme(c, c.board_ids(p), false)
		"strongest_other_ally":
			return _extreme(c, _other_allies(c, p, ctx), true)
		"weakest_other_ally":
			return _extreme(c, _other_allies(c, p, ctx), false)
		"strongest_enemy":
			return _extreme(c, c.board_ids(1 - p), true)
		# Annis's Distorted copies: the enemy unit of the same card as the unit with this ability (its original).
		"copied_enemy":
			var me = c.find_unit(ctx.get("source", -1))
			if me == null:
				return []
			var orig = c.find_unit(int(me.get("copied_from", -1)))
			if orig != null and orig["owner"] != p and not orig["doomed"]:
				return [orig["uid"]]
			var mine_base = c.db.base_of(me["card"])
			return _extreme(c, c.board_ids(1 - p).filter(func(uid): return c.db.base_of(c.find_unit(uid)["card"]) == mine_base), true)
		"weakest_enemy":
			return _extreme(c, c.board_ids(1 - p), false)
		# Followers: units that are not champions.
		"strongest_enemy_follower":
			return _extreme(c, _followers(c, 1 - p), true)
		"weakest_enemy_follower":
			return _extreme(c, _followers(c, 1 - p), false)
		"random_enemy_follower":
			return _random_one(c, _followers(c, 1 - p))
		"weakest_ally_follower":
			return _extreme(c, _followers(c, p), false)
		"weakest_other_follower":
			# never the source, nor another copy of its card: two that offer and revive each other would never stop
			var me = c.find_unit(ctx.get("source", -1))
			var mine = "" if me == null else c.db.base_of(me["card"])
			return _extreme(c, _followers(c, p).filter(func(uid): return c.db.base_of(c.find_unit(uid)["card"]) != mine), false)
		"strongest_ally_follower":
			return _extreme(c, _followers(c, p), true)
		"own_nexus":
			return ["nexus%d" % p]
		"enemy_nexus":
			return ["nexus%d" % (1 - p)]
		# "it" in a list of effects: the units the last effect before this one summoned or reached (spare star sets).
		"reached":
			return ctx.get("reached", []).filter(func(uid): return c.find_unit(uid) != null)
		"summoned":
			var sid = ctx.get("summoned", -1)
			return [sid] if c.find_unit(sid) != null else []
		"all_ally_masks":
			return c.board_ids(p).filter(func(uid): return c.find_unit(uid).has("mask_of"))
		"enemy_reflections":
			return c.board_ids(1 - p).filter(func(uid): return int(c.find_unit(uid).get("reflector", -1)) == p)
		# Position (63 new champions): the board keeps play order, left to right.
		"neighbours":
			return c.neighbour_ids(ctx.get("source", -1))
		"event_neighbours":
			return c.neighbour_ids(ctx.get("event_unit", -1))
		"chosen_neighbours":
			var ct = ctx.get("target", -1)
			return c.neighbour_ids(ct) if typeof(ct) == TYPE_INT else []
		"leftmost_ally":
			var lids = c.board_ids(p)
			return [] if lids.is_empty() else [lids[0]]
		"rightmost_ally":
			var rids = c.board_ids(p)
			return [] if rids.is_empty() else [rids[rids.size() - 1]]
		"centre_ally":
			var cids = c.board_ids(p)
			return [] if cids.is_empty() else [cids[(cids.size() - 1) / 2]]
	c.fail("Unknown target: " + str(spec))
	return []

# Your units other than the source, the chosen target and (inside a graft) the donor.
static func _other_allies(c, p, ctx):
	var skip = [ctx.get("source", -1), ctx.get("target", -1), ctx.get("exclude", -1)]
	return c.board_ids(p).filter(func(uid): return not skip.has(uid))

static func _followers(c, side):
	return c.board_ids(side).filter(func(uid): return not c.is_champion(c.find_unit(uid)))

static func _random_one(c, ids):
	return [] if ids.is_empty() else [ids[c.rng.next_int(ids.size())]]

# Op discord: enemies of side p strike each other. Counter discord_double (Mirror Law) makes the fighter strike twice;
# a kill counts discord_kills and fires discord_kill (event_card: the dead unit's card, event_unit: the fighter).
# create with improve_*: the held copy (same base card) gets better instead of a new one arriving. True when one was
# held (then nothing is created). The cost only goes down while the card costs more than 0.
static func _improve_held(c, p, effect, ctx):
	if not (effect.has("improve_cost") or effect.has("improve_power") or effect.has("improve_health")):
		return false
	var base = c.db.base_of(str(effect["card"]))
	var hand = c.players[p]["hand"]
	for i in range(hand.size()):
		if c.db.base_of(hand[i]) != base:
			continue
		var cost = value(c, effect.get("improve_cost", 0), ctx)
		if cost < 0:
			cost = -min(-cost, int(c.card(hand[i]).get("cost", 0)))
		var is_unit = c.card(hand[i]).get("type", "") == "unit"
		var pw = value(c, effect.get("improve_power", 0), ctx) if is_unit else 0
		var hp = value(c, effect.get("improve_health", 0), ctx) if is_unit else 0
		c.change_hand_card(p, i, cost, pw, hp)
		return true
	return false

# summon with improve_*: your copies of that unit on the board grow instead of a new one arriving. True when there was one.
static func _improve_present(c, p, effect, ctx):
	if not (effect.has("improve_power") or effect.has("improve_health")):
		return false
	var base = c.db.base_of(str(effect["card"]))
	var found = false
	for u in c.players[p]["board"].duplicate():
		if c.db.base_of(u["card"]) != base or u.get("doomed", false):
			continue
		found = true
		var pw = value(c, effect.get("improve_power", 0), ctx)
		var hp = value(c, effect.get("improve_health", 0), ctx)
		run(c, {"op": "buff", "target": "event_unit", "power": pw, "health": hp, "duration": "permanent"},
			_with_event(ctx, u["uid"]))
	return found

static func _with_event(ctx, uid):
	var out = ctx.duplicate()
	out["event_unit"] = uid
	return out

static func _discord(c, p, fighter_spec, ctx):
	var alive = func(uid):
		var o = c.find_unit(uid)
		return o != null and not o["doomed"] and c.health_of(o) > 0
	var fighters = c.board_ids(1 - p) if fighter_spec == "all_enemies" else targets(c, fighter_spec, ctx)
	var back = fighter_spec != "all_enemies"
	var strikes = 2 if int(c.players[p]["counters"].get("discord_double", 0)) > 0 else 1
	for fid in fighters:
		if typeof(fid) != TYPE_INT or not alive.call(fid):
			continue
		var f = c.find_unit(fid)
		if f["owner"] == p:
			continue
		var others = c.board_ids(f["owner"]).filter(func(uid): return uid != fid and alive.call(uid))
		if others.is_empty():
			continue
		var v = c.find_unit(others[c.rng.next_int(others.size())])
		for s in range(strikes):
			if not alive.call(v["uid"]) or c.power_of(f) <= 0:
				break
			c.fx.append({"t": "strike", "src": f["uid"], "dst": v["uid"], "amount": c.damage_unit(v, c.power_of(f), true), "hp": c.health_of(v), "card": f["card"]})
		if not alive.call(v["uid"]):
			c.discord_kill(p, v["card"], f["uid"])
		elif back and alive.call(fid) and c.power_of(v) > 0:
			c.fx.append({"t": "strike", "src": v["uid"], "dst": f["uid"], "amount": c.damage_unit(f, c.power_of(v), true), "hp": c.health_of(f), "card": v["card"]})
			if not alive.call(fid):
				c.discord_kill(p, f["card"], v["uid"])

# Highest (or lowest) power; ties go to the unit played first, so results are deterministic.
static func _extreme(c, ids, highest):
	var best = -1
	var best_power = 0
	for uid in ids:
		var pw = c.power_of(c.find_unit(uid))
		if best == -1 or (highest and pw > best_power) or (not highest and pw < best_power):
			best = uid
			best_power = pw
	return [] if best == -1 else [best]

# ---------- effects ----------
# Ops whose amount is a size the Power Fantasy level scales (Combat.effect_amount). Draws, mana and counts never scale.
const SCALED_OPS = ["damage", "heal", "drain", "forge"]
const TARGETED_OPS = ["damage", "heal", "drain", "buff", "grant_keyword", "remove_keyword", "frostbite", "stun", "kill",
	"advance_countdown", "destroy_landmark", "silence", "recall", "transform", "create_copy", "obliterate", "set_stats", "forge",
	"add_stacks", "cleanse", "steal_unit", "capture", "duel", "swap_stats", "unequip", "copy_landmark"]

# Hand positions an effect changes. Picks of one card are deterministic apart from the random one.
static func hand_indices(c, which, p):
	var hand = c.players[p]["hand"]
	var all = range(hand.size())
	match which:
		"hand":
			return all
		"hand_units":
			return all.filter(func(i): return c.card(hand[i])["type"] == "unit")
		"hand_spells":
			return all.filter(func(i): return c.card(hand[i])["type"] == "spell")
		"hand_champions":
			return all.filter(func(i): return c.card(hand[i]).get("champion", false))
		"random_hand_card":
			return [] if hand.is_empty() else [c.rng.next_int(hand.size())]
		"hand_edges":
			# Edgeplay (Dace): the leftmost and rightmost cards in hand.
			return [] if hand.is_empty() else ([0] if hand.size() == 1 else [0, hand.size() - 1])
	# "hand_subtype:<id>": the cards in your hand of that subtype (content/base/subtypes.json).
	if str(which).begins_with("hand_subtype:"):
		var sub = str(which).get_slice(":", 1)
		return all.filter(func(i): return c.card(hand[i]).get("subtypes", []).has(sub))
	match which:
		"newest_hand_card":
			return [] if hand.is_empty() else [hand.size() - 1]
		"costliest_hand_card", "costliest_hand_unit":
			var best = -1
			for i in all:
				if which == "costliest_hand_unit" and c.card(hand[i])["type"] != "unit":
					continue
				if best == -1 or c.card(hand[i])["cost"] > c.card(hand[best])["cost"]:
					best = i
			return [] if best == -1 else [best]
	c.fail("Unknown hand cards: " + str(which))
	return []

# Runs a list of effects in order. When one of them asks a player to choose (Foresee, Conjure), the rest
# of the list waits and runs after the choice (Combat.defer); the rest of the engine carries on.
static func run_list(c, list, ctx, depth = 0):
	for i in range(list.size()):
		run(c, list[i], ctx, depth)
		c._check_deaths()
		if c.choice_open():
			c.defer(list.slice(i + 1), ctx)
			break
	if depth == 0:
		c.close_choices()

# A spell effect a card item added carries "item": while it runs, ctx says so (power dials: Combat.effect_source).
# One the card fused into this spell brought carries "fused": its numbers follow that card's sheet entry (fusion.gd).
static func run(c, effect, ctx, depth = 0):
	if effect.has("fused") and ctx.get("sheet_card") != effect["fused"]:
		var own = ctx.get("sheet_card")
		ctx["sheet_card"] = effect["fused"]
		run(c, effect, ctx, depth)
		if own == null:
			ctx.erase("sheet_card")
		else:
			ctx["sheet_card"] = own
		return
	if not effect.has("item") or ctx.has("item"):
		_run(c, effect, ctx, depth)
		return
	ctx["item"] = effect["item"]
	_run(c, effect, ctx, depth)
	ctx.erase("item")

# Ops that bring units to your side: target "reached" is then who came.
const ARRIVAL_OPS = {"summon": true, "summon_copy": true, "recruit": true, "revive": true}

static func _run(c, effect, ctx, depth = 0):
	var there = c.board_ids(ctx["player"]) if ARRIVAL_OPS.has(effect["op"]) else null
	_run_op(c, effect, ctx, depth)
	if there != null:
		var came = c.board_ids(ctx["player"]).filter(func(uid): return not there.has(uid))
		if not came.is_empty():
			ctx["reached"] = came

static func _run_op(c, effect, ctx, depth = 0):
	if depth > MAX_DEPTH:
		c.fail("Effects nested too deeply")
		return
	if not conditions_met(c, effect.get("conditions", []), ctx):
		return
	var p = ctx["player"]
	var amount = value(c, effect.get("amount", 0), ctx)
	if SCALED_OPS.has(effect["op"]):
		# A spell effect a card item added carries "item" (power dials: Combat.effect_source).
		amount = c.effect_amount(p, amount, ctx)
	# keyword rules spells.damage / gloom.spell_damage: your spells hit harder
	if ctx.get("spell", false) and effect["op"] in ["damage", "drain"] and amount > 0:
		amount += c.spell_bonus(p)
		# spells.double: your spells' damage and drain count twice (once however many copies of the rule).
		if int(c.players[p].get("kw_rules", c.NO_RULES)["allies"].get("spells.double", 0)) > 0:
			amount *= 2
	match effect["op"]:
		"draw":
			# side "enemy": the opponent draws. card: draw that card from the deck (if there is one).
			var who = 1 - p if effect.get("side", "own") == "enemy" else p
			# unless_in_hand: nothing is drawn when a champion card is already in that hand (the level reward
			# "start with your champion in hand" must not add a second copy to a 5-star power's draw).
			# With a lead (Combat "lead": your adventure's champion) only a lead champion in hand counts.
			var led = not c.players[who].get("lead", []).is_empty()
			if effect.get("unless_in_hand", false) and c.players[who]["hand"].any(func(id): return c.card(id).get("champion", false) and (not led or c.is_lead(who, id))):
				amount = 0
			# Power dials (star_cards_round): star powers draw or create only so many cards a round on the lower steps.
			var star_cap = c.star_cards_left(p) if who == p and c.effect_source(ctx) == "star" else -1
			if star_cap >= 0:
				amount = min(amount, star_cap)
			for i in range(amount):
				if star_cap >= 0:
					c.use_star_card(p)
				var wanted = effect.get("card", "")
				# subtype: draw the first card of that subtype in the deck (nothing more once there is none).
				if effect.get("subtype", "") != "":
					wanted = ""
					for id in c.players[who]["deck"]:
						if c.db.materialize(id) and c.card(id).get("subtypes", []).has(effect["subtype"]):
							wanted = c.db.base_of(id)
							break
					if wanted == "":
						break
				# champion: true draws the first champion card in the deck (nothing if there is none).
				if effect.get("champion", false):
					wanted = ""
					for id in c.players[who]["deck"]:   # a lead champion first (support champions after)
						if led and c.card(id).get("champion", false) and c.is_lead(who, id):
							wanted = c.db.base_of(id)
							break
					for id in c.players[who]["deck"]:
						if wanted == "" and c.card(id).get("champion", false):
							wanted = c.db.base_of(id)
							break
					if wanted == "":
						break
				c.draw_card(who, false, wanted)
		"summon":
			# side: "own" (default), "enemy" (a gift for the opponent) or "fewer" (whichever side has fewer units, ties: own).
			var who = p
			match effect.get("side", "own"):
				"enemy":
					who = 1 - p
				"fewer":
					who = 1 - p if c.players[1 - p]["board"].size() < c.players[p]["board"].size() else p
			# improve_power / improve_health (2-star tools): when your side already has that unit, each copy there
			# grows instead and nothing new is summoned.
			if who == p and _improve_present(c, p, effect, ctx):
				return
			for i in range(max(1, value(c, effect.get("count", 1), ctx))):
				# a landmark card is placed (it takes a board slot like a unit)
				if c.db.cards.has(c.db.strip_mods(str(effect["card"]))) and c.card(c.db.strip_mods(str(effect["card"])))["type"] == "landmark":
					c.place_landmark(who, c.db.strip_mods(str(effect["card"])))
					continue
				var su = c.summon(who, effect["card"])
				if su != null:
					ctx["summoned"] = su["uid"]   # target "summoned": the unit this list just summoned (Knotted bonuses)
		"create":
			# fleeting: the copies arrive Fleeting (they leave the hand at Round End if not played).
			# improve_cost / improve_power / improve_health (2-star tools, 2026-12-10): when you already hold a copy
			# of the card, that copy gets better instead (cost down while it costs more than 0, stats up) and no new
			# copy is made, so a recurring maker never clogs the hand.
			if _improve_held(c, p, effect, ctx):
				return
			var star_left = c.star_cards_left(p) if c.effect_source(ctx) == "star" else -1
			for i in range(max(1, value(c, effect.get("count", 1), ctx))):
				if star_left == 0:
					break
				if star_left > 0:
					star_left -= 1
					c.use_star_card(p)
				c.create_in_hand(p, effect["card"], effect.get("fleeting", false))
		"discord":
			# Sow Discord (Annis): the fighter (default the strongest enemy; "all_enemies": each enemy in turn, with no
			# strike back) strikes another random enemy, which strikes back if it lives. amount: how many times.
			# The enemies' fight is their free attack on the board (fx "discord" plays it as an attack). rally true: you
			# also get a free attack.
			for i in range(max(1, value(c, effect.get("amount", 1), ctx))):
				_discord(c, p, str(effect.get("fighter", "strongest_enemy")), ctx)
			if effect.get("rally", false):
				c.players[p]["attack_token"] = true
		"distort":
			# A copy of an enemy unit's card with an item on it (Annis's Distorted copies). of: the unit(s) to copy
			# (or "event_card", the card of the event); onto "hand" (default), "board" (summoned), "self" (the unit
			# with this ability becomes the copy) or "unit" (your units named by `into` become it). count: copies of each.
			# copied_from (on the copy unit): the uid it copied, so target copied_enemy finds that very unit.
			# Copies never copy again (a Distorted copy's own distort does nothing), and champions are never
			# copied (one of each champion; a copied Annis or Changeling would copy itself without end).
			var cards = []
			var from = []
			var src_unit = c.find_unit(ctx.get("source", -1))
			# a copy's Last Breath: the source is gone, and the event card (the dead unit's) wears the item
			var dead_copy = src_unit == null and typeof(ctx.get("source", -1)) == TYPE_INT and int(ctx.get("source", -1)) >= 0 \
				and ctx.get("event_unit", -2) == ctx.get("source") and effect.has("item") \
				and c.db.items_on(str(ctx.get("event_card", ""))).has(effect["item"])
			if dead_copy or (src_unit != null and src_unit.has("copied_from")):
				pass
			elif str(effect.get("of", "strongest_enemy")) == "event_card":
				if ctx.has("event_card"):
					cards.append(str(ctx["event_card"]))
					from.append(-1)
			else:
				for t in targets(c, effect.get("of", "strongest_enemy"), ctx):
					var ou = c.find_unit(t) if typeof(t) == TYPE_INT else null
					if ou != null and not c.is_champion(ou):
						cards.append(ou["card"])
						from.append(ou["uid"])
			for ci in range(cards.size()):
				var base_card = cards[ci]
				var copy = c.db.strip_mods(base_card)
				if effect.has("item"):
					var with = c.db.with_item(copy, effect["item"])
					if with != "":
						copy = with
				match str(effect.get("onto", "hand")):
					"board":
						for i in range(max(1, value(c, effect.get("count", 1), ctx))):
							if c.db.materialize(copy):
								var nu = c.summon(p, copy)
								if nu != null:
									nu["copied_from"] = from[ci]
									# ephemeral (Thomas, 2026-12-08): the copy is a passing shade, not a board slot
									if effect.get("ephemeral", false) and not c.has_kw(nu, "ephemeral"):
										nu["keywords"].append("ephemeral")
					"self", "unit":
						# self: the unit with this ability becomes the copy; unit: each of your units named by `into`
						# (a target spec such as chosen or weakest_ally_follower). The new copy acts as if just
						# summoned (its When summoned effects and the copy's item run).
						var who = [ctx.get("source", -1)] if str(effect.get("onto")) == "self" else targets(c, effect.get("into", "chosen"), ctx)
						for wid in who:
							var me = c.find_unit(wid) if typeof(wid) == TYPE_INT else null
							# your champions never turn into copies (they would lose their forms)
							if me != null and me["owner"] == p and not me["doomed"] and not c.is_champion(me) and c.db.materialize(copy):
								c.transform(me, copy)
								me["copied_from"] = from[ci]
								c.fx.append({"t": "turn", "uid": me["uid"], "how": "distort"})   # UI only (battle_fx.gd)
								c.queue_summon_effects(me)
						break
					_:
						for i in range(max(1, value(c, effect.get("count", 1), ctx))):
							c.create_in_hand(p, copy)
		"ring":
			# Ring Chimes straight from your deck (the top-most first; no replacement draw). all: every Chime there.
			var deck = c.players[p]["deck"]
			var left = 9999 if effect.get("all", false) else value(c, effect.get("count", 1), ctx)
			while left > 0:
				var at = -1
				for i in range(deck.size()):
					if c.card(deck[i]).get("chime", false):
						at = i
						break
				if at == -1:
					break
				c.ring_chime(p, deck.pop_at(at))
				left -= 1
		"shuffle_into_deck":
			# side "enemy": into the opponent's deck (Hexes and other curse cards). within N: among the top N cards.
			var into_side = 1 - p if effect.get("side", "own") == "enemy" else p
			# together: the copies go in as one stack at one place (Celandine's Chimes: draw one, the rest ring too).
			var spot = -1
			var copies = max(1, value(c, effect.get("count", 1), ctx))
			if c.rules_at_least(c.CHIME_RULES) and c.card(effect["card"]).get("chime", false):
				copies = min(copies, c.CHIME_ROOM - c.chimes_in_deck(into_side))
			for i in range(copies):
				var deck = c.players[into_side]["deck"]
				var span = deck.size() + 1
				if effect.has("within"):
					span = clamp(value(c, effect["within"], ctx), 1, deck.size() + 1)
				if spot == -1 or not effect.get("together", false):
					spot = c.rng.next_int(span)
				deck.insert(spot, effect["card"])
				c.fx.append({"t": "cards", "how": "shuffle", "p": into_side, "card": effect["card"]})   # UI only: it flies into the deck
				if into_side == p:
					c._broadcast(p, "card_shuffled_in", {"event_card": effect["card"]})
		"rally":
			c.players[p]["attack_token"] = true
		"share_keywords":
			# The target units (with_subtype / with_keyword narrow them) each get every keyword any of them has
			# for good. Harmful keywords (keywords.json "harmful") and Ephemeral are never shared.
			var group = _filtered_units(c, effect, ctx)
			var pool = []
			for u in group:
				for k in u["keywords"]:
					var kd = c.db.keywords.get(k, {})
					if not pool.has(k) and k != "ephemeral" and not kd.get("harmful", false) and not c.is_stacking(k):
						pool.append(k)
			for u in group:
				for k in pool:
					if not u["keywords"].has(k):
						u["keywords"].append(k)
		"mirror_strongest":
			# Each target unit takes the Power, Health and keywords of the strongest other unit on its side that
			# matches the same with_subtype / with_keyword filter (it never shrinks).
			for u in _filtered_units(c, effect, ctx):
				var best = null
				for o in c.players[u["owner"]]["board"]:
					if o["uid"] == u["uid"] or not _passes(c, effect, o):
						continue
					if best == null or c.power_of(o) > c.power_of(best):
						best = o
				if best == null:
					continue
				u["power"] += max(0, c.plain_power(best) - c.plain_power(u))
				u["health"] += max(0, c.health_of(best) - c.health_of(u))
				for k in best["keywords"]:
					var kd2 = c.db.keywords.get(k, {})
					if not u["keywords"].has(k) and k != "ephemeral" and not kd2.get("harmful", false) and not c.is_stacking(k):
						u["keywords"].append(k)
		"echo":
			# This side's events of a trigger go off `amount` more times for the rest of the battle (Combat.add_echo).
			c.add_echo(p, str(effect.get("trigger", "")), max(1, amount))
		"keyword_rule":
			# Twists how a keyword works for this side (Combat.KEYWORD_RULES): on "allies" (your units, default) or
			# "enemies" (units of the other side), for the rest of the battle.
			# nexus.shield: the next blow that would take your Nexus to 0 leaves it at 1 instead (per amount; the
			# same shield as Girlfriend mode's Heart Shield, Combat.damage_nexus).
			if "%s.%s" % [effect["keyword"], effect["rule"]] == "nexus.shield":
				var side = 1 - p if effect.get("on", "allies") == "enemies" else p
				c.players[side]["heart_shield"] = int(c.players[side].get("heart_shield", 0)) + max(1, amount)
				return
			c.add_keyword_rule(p, "%s.%s" % [effect["keyword"], effect["rule"]], amount, effect.get("on", "allies"))
		"mill":
			# Removes cards from the top of a deck. An empty deck loses at its next draw.
			# bottom: true buries cards from the bottom of the deck instead (Bury); leave: never takes the deck below that.
			var side = 1 - p if effect.get("side", "enemy") == "enemy" else p
			var bottom = effect.get("bottom", false)
			var leave = max(0, value(c, effect.get("leave", 0), ctx))
			for i in range(amount):
				if c.players[side]["deck"].size() <= leave or c.players[side]["deck"].is_empty():
					break
				var milled = c.players[side]["deck"].pop_back() if bottom else c.players[side]["deck"].pop_front()
				c.to_grave(side, milled, "bury" if bottom else "mill")
				c.fx.append({"t": "cards", "how": "bury" if bottom else "mill", "p": side, "card": c.db.strip_mods(milled)})   # UI only
				if bottom:
					c._count(p, "cards_buried", 1)
				# wash_up (Flotsam): a milled unit washes up on your side as an Ephemeral copy (counter washed_up).
				if effect.get("wash_up", false) and c.db.materialize(milled) and c.card(milled)["type"] == "unit":
					if c.summon_copy(p, milled, true, "") != null:
						c._count(p, "washed_up", 1)
		"gain_gold":
			# Adventure gold, paid after the battle if you win it (AdventureRun.finish_combat); counts gold_gained.
			var store = c.players[p]["persist"]["counters"]
			store["gold_won"] = int(store.get("gold_won", 0)) + max(0, amount)
			c._count(p, "gold_gained", max(0, amount))
		"win_game":
			# Power dials (alt_win_round): on the lower Champions steps an alternative win before that round waits for
			# its Round Start (Combat._start_round), so Balanced games are never won outright in the first rounds.
			var floor_round = int(c.dial_rule(p, "alt_win_round", 0))
			if floor_round > c.round_num:
				if not c.players[p].has("pending_win"):
					c.players[p]["pending_win"] = str(effect.get("reason", "special victory"))
					c._log("P%d: %s - the win comes at Round %d" % [p, c.players[p]["pending_win"], floor_round])
				return
			c.declare_winner(p, effect.get("reason", "special victory"))
		"refill_mana":
			c.players[p]["mana"] = min(c.players[p]["gems"], c.players[p]["mana"] + amount)
		"gain_gem":
			# Counts gems_gained; gems past 10 become Rings (counter rings, 63 new champions batch 3).
			# Power dials: early gems from star powers / adventure powers may wait for a later round (Combat.hold_gems).
			if c.hold_gems(p, amount, c.effect_source(ctx)):
				return
			var before = c.players[p]["gems"]
			c.players[p]["gems"] = min(10, before + amount)
			c._count(p, "gems_gained", c.players[p]["gems"] - before)
			if before + amount > 10:
				c._count(p, "rings", before + amount - max(10, before))
		"swell":
			# Swell: raises your Nexus and its maximum by the amount (counters swells: times, swelled: total).
			if amount > 0:
				c.players[p]["max_nexus"] += amount
				c.players[p]["nexus"] += amount
				c._count(p, "swells", 1)
				c._count(p, "swelled", amount)
		"iterate":
			# Prototype: every unit with the keyword in your hand and deck gets +power|+health (counter iterations).
			var kw = str(effect.get("keyword", ""))
			var ip = value(c, effect.get("power", 1), ctx)
			var ih = value(c, effect.get("health", 1), ctx)
			var hand = c.players[p]["hand"]
			for i in range(hand.size()):
				var hc = c.card(hand[i])
				if hc["type"] == "unit" and hc.get("keywords", []).has(kw):
					c.change_hand_card(p, i, 0, ip, ih)
			var deck = c.players[p]["deck"]
			for i in range(deck.size()):
				var dc = c.card(deck[i])
				if dc["type"] == "unit" and dc.get("keywords", []).has(kw):
					var nid = c.db.with_mods(deck[i], 0, ip, ih)
					if nid != "":
						deck[i] = nid
			c._count(p, "iterations", 1)
		"tax":
			# Raises the cost of cards in the enemy's hand (cards: a hand selector read on the enemy side). Counter "tithed".
			var foe = 1 - p
			var picked = hand_indices(c, effect.get("cards", "random_hand_card"), foe)
			for i in picked:
				c.change_hand_card(foe, i, max(0, amount), 0, 0)
				# UI only: the taxed card (hidden when it is in the enemy's hand) and by how much
				c.fx.append({"t": "cards", "how": "tax", "p": foe, "card": c.db.strip_mods(c.players[foe]["hand"][i]), "amount": max(0, amount)})
			c._count(p, "tithed", picked.size())
		"shatter_gem":
			# The enemy loses mana gems (never below 1); unspent mana above the new gem count goes too. Counter "gems_shattered".
			var them = c.players[1 - p]
			var lost = min(max(0, amount), max(0, them["gems"] - 1))
			them["gems"] -= lost
			them["mana"] = min(them["mana"], them["gems"])
			c._count(p, "gems_shattered", lost)
		"gain_spell_mana":
			c.players[p]["spell_mana"] = min(c.MAX_SPELL_MANA, c.players[p]["spell_mana"] + amount)
		"revive":
			# Summons the most recently dead allies, newest first. ephemeral: they come back Ephemeral.
			# keep: a ghost; the dead card stays in the grave (the same ally can haunt again).
			var dead = c.players[p]["dead"]
			var keep = effect.get("keep", false)
			for i in range(max(1, value(c, effect.get("count", 1), ctx))):
				if dead.is_empty() or (keep and i >= dead.size()):
					break
				var rid = dead[dead.size() - 1 - i] if keep else dead.pop_back()
				if effect.get("ephemeral", false):
					c.summon_copy(p, rid, true, "")
				else:
					c.summon(p, rid)
		"add_counter":
			# Power dials (counters_star): star powers' counts (level-up head starts) are scaled, never below 1.
			var cm = c.dial_rule(p, "counters_star")
			if cm != null and amount > 0 and c.effect_source(ctx) == "star":
				amount = max(1, PowerFantasy.scale(amount, float(cm)))
			if effect.get("scope", "game") == "adventure":
				var store = c.players[p]["persist"]["counters"]
				store[effect["counter"]] = int(store.get(effect["counter"], 0)) + amount
			else:
				# side "enemy": the count goes to the other player (a keyword planted on an enemy unit counting for you).
				var cp = 1 - p if effect.get("side", "own") == "enemy" else p
				var before = int(c.players[cp]["counters"].get(effect["counter"], 0))
				c._count(cp, effect["counter"], amount)
				# Trigger counter_added (Null's Void Shards): value {"counter_steps": name, "every": N} reads how many
				# multiples of N the count just passed.
				if amount > 0:
					c.counter_added(cp, str(effect["counter"]), before, amount, ctx)
		"repeat":
			var times = min(MAX_REPEAT, value(c, effect.get("times", 1), ctx))
			for i in range(times):
				run_list(c, effect["effects"], ctx, depth + 1)
				if c.choice_open():
					var rest = []
					for k in range(times - i - 1):
						rest.append_array(effect["effects"])
					c.defer(rest, ctx)
					return
		"sequence":
			run_list(c, effect["effects"], ctx, depth + 1)
		"choose_random":
			var options = effect["options"]
			# only_valid: skip options whose first effect's conditions fail (a keyword not learned yet...).
			if effect.get("only_valid", false):
				options = options.filter(func(o): return not o.is_empty() and conditions_met(c, o[0].get("conditions", []), ctx))
			if not options.is_empty():
				run_list(c, options[c.rng.next_int(options.size())], ctx, depth + 1)
		"choose_one":
			# The player picks which of the options happens (star powers: a champion's forms, seasons, orders...).
			c.ask_mode(p, effect["options"], str(effect.get("labels", "")).split("\n", false), ctx)
		"reduce_cost":
			# card: only copies of that card. deck: true also changes the copies still in your deck (for this battle).
			var only = effect.get("card", "")
			for i in hand_indices(c, effect.get("cards", "hand"), p):
				if only == "" or c.db.base_of(c.players[p]["hand"][i]) == only:
					c.change_hand_card(p, i, -amount, 0, 0)
			if effect.get("deck", false):
				c.change_deck_cards(p, only, -amount)
		"gain_power":
			# Gives this side a power or relic for the rest of the battle (unique: not if it has one already).
			var pid = effect.get("power_id", "")
			if c.db.ability_source(pid) != null and not (effect.get("unique", false) and c.players[p]["powers"].has(pid)):
				c.players[p]["powers"].append(pid)
		"lose_power":
			# Removes one copy of a power (default: the power whose ability is running).
			c.players[p]["powers"].erase(effect.get("power_id", ctx.get("power", "")))
		"buff_hand":
			var pw = c.effect_amount(p, value(c, effect.get("power", 0), ctx), ctx)
			var hp = c.effect_amount(p, value(c, effect.get("health", 0), ctx), ctx)
			for i in hand_indices(c, effect.get("cards", "hand"), p):
				if c.card(c.players[p]["hand"][i])["type"] == "unit":
					c.change_hand_card(p, i, 0, pw, hp)
		"give_item":
			for i in hand_indices(c, effect.get("cards", "hand"), p):
				var added = c.db.with_item(c.players[p]["hand"][i], effect.get("item", ""))
				if added != "":
					c.players[p]["hand"][i] = added
		"discard":
			# side "enemy": your opponent discards (Despair).
			c.discard(1 - p if effect.get("side", "own") == "enemy" else p, amount, effect.get("pick", "cheapest"))
		"execute":
			# Kills each enemy unit with amount Health or less (counter executions); then runs effects once per
			# executed unit (per_kill) with it as event_unit.
			var doomed = []
			for uid in c.board_ids(1 - p):
				var xu = c.find_unit(uid)
				if xu != null and not xu["doomed"] and c.health_of(xu) <= amount:
					xu["doomed"] = true
					doomed.append(uid)
					c.fx.append({"t": "zap", "p": p, "src": ctx.get("source", -1), "dst": uid, "amount": 0, "kind": "hurt"})   # UI only
			c._count(p, "executions", doomed.size())
			for uid in doomed:
				var sub = ctx.duplicate()
				sub["event_unit"] = uid
				run_list(c, effect.get("per_kill", []), sub, depth + 1)
		"toss":
			c.toss(p, amount)
		"copy_spell":
			c.copy_spell(p, ctx)
		"saga":
			c.sing_saga(p)
		"copy_to_hand":
			# Creates copies of the event card (the spell cast, card played or card discarded) in your hand,
			# with its items but not its hand changes. amount: the copies cost that much less.
			var ev = c.db.strip_mods(str(_event_card(c, ctx)))
			if ev != "" and c.db.materialize(ev):
				var copy_id = ev if amount <= 0 else c.db.with_mods(ev, -amount)
				for i in range(max(1, value(c, effect.get("count", 1), ctx))):
					c.create_in_hand(p, copy_id if copy_id != "" else ev, effect.get("fleeting", false))
		"foresee":
			c.foresee(p, amount)
		"spend_stacks":
			# Removes all of a stacking keyword from the targets, then runs the effects once per unit
			# with {"spent": n} as the number spent (nothing happens for a unit that had none).
			for t in targets(c, effect.get("target", "self"), ctx):
				var su = c.find_unit(t)
				var n = c.take_stacks(su, effect.get("keyword", ""))
				if n <= 0 and not effect.get("always", false):
					continue
				var sub = ctx.duplicate()
				sub["spent"] = n
				run_list(c, effect.get("effects", []), sub, depth + 1)
		"balloon":
			# Pop (Hollow Carnival): for each target unit, summon a Balloon (card, default beyond:balloon) that copies it;
			# when the Balloon dies, that unit's card's When summoned / When played abilities go off again (Combat._pop).
			# No target: a plain Balloon (it still pops and counts). count: how many per target.
			var bcard = str(effect.get("card", "beyond:balloon"))
			var n = max(1, value(c, effect.get("count", 1), ctx))
			if effect.has("target"):
				for t in targets(c, effect["target"], ctx):
					var tu = c.find_unit(t) if typeof(t) == TYPE_INT else null
					if tu != null:
						for i in range(n):
							c.make_balloon(p, tu["card"], bcard)
			else:
				for i in range(n):
					c.make_balloon(p, "", bcard)
		"summon_copy":
			# A copy of the event card (the unit that just died, the card played...).
			c.summon_copy(p, str(_event_card(c, ctx)), effect.get("ephemeral", false), effect.get("without", ""))
		"inherit":
			# The targets take the keywords and stacks of the unit that just died (ally_dies / enemy_dies).
			for t in targets(c, effect.get("target", "self"), ctx):
				c.inherit(c.find_unit(t), ctx.get("event_keywords", []), ctx.get("event_stacks", {}), effect.get("helpful", false))
		"steal_card":
			for i in range(max(1, amount)):
				c.steal_card(p, effect.get("from", "deck"))
		"recruit":
			var max_cost = value(c, effect["max_cost"], ctx) if effect.has("max_cost") else -1
			for i in range(max(1, value(c, effect.get("count", 1), ctx))):
				c.recruit(p, max_cost, effect.get("subtype", ""))
		"volley":
			c.volley(p, effect.get("card", ""), max(1, value(c, effect.get("count", 1), ctx)), c.effect_amount(p, value(c, effect.get("power", 0), ctx), ctx))
		"graft":
			# Fuses each donor (target) into a receiver (into, default your strongest other ally): the donor is
			# obliterated and the receiver keeps its Power, Health and keywords for good. Nothing happens without a receiver.
			for d in targets(c, effect.get("target", "chosen"), ctx):
				var donor = c.find_unit(d)
				if donor == null or donor["owner"] != p:
					continue
				var sub = ctx.duplicate()
				sub["exclude"] = d
				var into = targets(c, effect.get("into", "strongest_other_ally"), sub)
				if not into.is_empty() and into[0] != d:
					c.graft(donor, c.find_unit(into[0]))
		"pass_equipment":
			# Reliquary (Benedikt): the equipment of the ally that just died (ctx event_equip) passes to the target
			# (default your strongest ally), which gets +power|+health (Combat.pass_equipment).
			var heirs = targets(c, effect.get("target", "strongest_ally"), ctx)
			if not heirs.is_empty():
				c.pass_equipment(p, str(ctx.get("event_equip", "")), c.find_unit(heirs[0]),
					value(c, effect.get("power", 0), ctx), value(c, effect.get("health", 0), ctx))
		"throw_equipment":
			# Hellbreak: each thrower (default self: an equipped ally) throws its equipment at the target (default the
			# strongest enemy) for the equipment's Power (+Forge) + bonus. `then` runs on every unit hit (event_unit).
			# The equipment then leaves the thrower (into "hand", the default, or "destroy") unless keep is true or
			# one of its keywords is defined with "return_on_throw" (it flies back). Counts "throws"; ally_throws.
			for th in targets(c, effect.get("thrower", "self"), ctx):
				var tu = c.find_unit(th) if typeof(th) == TYPE_INT else null
				if tu == null or tu["owner"] != p or tu["equip"] == "":
					continue
				var gear = tu["equip"]
				var hit = c.effect_amount(p, c.equip_bonus(tu, "power") + value(c, effect.get("bonus", 0), ctx), ctx)
				var sub = ctx.duplicate()
				sub["source"] = tu["uid"]
				for t in targets(c, effect.get("target", "strongest_enemy"), sub):
					var hu = c.find_unit(t) if typeof(t) == TYPE_INT else null
					if hu == null:
						continue
					c.fx.append({"t": "zap", "p": p, "src": tu["uid"], "dst": hu["uid"], "amount": hit, "kind": "hurt"})   # UI only
					if hit > 0:
						_landed(c, hu, c.damage_unit(hu, hit, true))
					var then = sub.duplicate()
					then["event_unit"] = hu["uid"]
					then["event_card"] = gear
					run_list(c, effect.get("then", []), then, depth + 1)
				c.note_throw(p, tu, gear)
				var keep = effect.get("keep", false)
				for kw in c.card(gear).get("keywords", []):
					if c.db.keywords.get(kw, {}).get("return_on_throw", false):
						keep = true
				if not keep and c.find_unit(th) != null:
					c.unequip(tu, str(effect.get("into", "hand")), p)
		"equip_from_hand":
			# Hellbreak (Hot Swap): equips an equipment card from your hand onto each target ally for free (pick
			# costliest|cheapest|newest|random, subtype narrows it). Equipment it replaces goes back to your hand;
			# each replacement counts "equip_swaps". Copies already played this round are skipped.
			for t in targets(c, effect.get("target", "self"), ctx):
				var eu = c.find_unit(t) if typeof(t) == TYPE_INT else null
				if eu == null or eu["owner"] != p:
					continue
				var at = c.pick_hand_equipment(p, effect.get("pick", "costliest"), effect.get("subtype", ""), eu["equip"])
				if at < 0:
					continue
				var gear_id = c.players[p]["hand"][at]
				c.players[p]["hand"].remove_at(at)
				var swapped = eu["equip"] != ""
				c.equip(eu, gear_id)
				if swapped:
					c._count(p, "equip_swaps", 1)
		"din":
			# Stirs the Wyrm (Wenna): the Din starts (at least `at_least`) and moves by amount (effects never wake it).
			c.stir_din(value(c, effect.get("amount", 0), ctx), value(c, effect.get("at_least", 0), ctx))
		"season":
			# Almer: starts the Wheel (Spring) or turns it `amount` seasons on.
			if c.season < 0:
				c.start_season()
			elif value(c, effect.get("amount", 0), ctx) > 0:
				c.turn_season(value(c, effect.get("amount", 1), ctx))
		"masquerade":
			# Sabine: each target unit summons `count` Masks of itself (Combat.masquerade).
			for t in targets(c, effect.get("target", "self"), ctx):
				c.masquerade(c.find_unit(t), max(1, value(c, effect.get("count", 2), ctx)))
		"knot":
			# Tessaly: ties two hand cards into a Knot (pick "cheapest" or "unit_and_spell").
			c.knot_hand(p, effect.get("pick", "cheapest"))
		"gambit":
			# Corisande: its player secretly calls the enemy's next move; `pay` runs at Round End if the call came true.
			c.ask_gambit(p, effect.get("pay", []), ctx)
		"reflect":
			# Each target unit casts its Reflection onto the enemy's board (Combat.reflect).
			for t in targets(c, effect.get("target", "self"), ctx):
				c.reflect(c.find_unit(t))
		"outfit":
			# Gives each target unit a random ladder item of that rarity (Gilda's Outfit).
			for t in targets(c, effect.get("target", "chosen"), ctx):
				ItemRarity.outfit(c, c.find_unit(t), effect.get("rarity", "common"))
		"hone":
			# Raises items on the targets a rarity per step (amount, default 1). See ItemRarity.hone.
			var hu = []
			for t in targets(c, effect.get("target", "all_allies"), ctx):
				var u2 = c.find_unit(t)
				if u2 != null:
					hu.append(u2)
			ItemRarity.hone(c, hu, max(1, amount), effect.get("each", false), effect.get("all_items", false))
		"talisman":
			# Rolls a rarity and blesses an ally (count allies) with its stats and keywords. luck: extra Luck for this roll.
			ItemRarity.use_talisman(c, p, max(1, value(c, effect.get("count", 1), ctx)), value(c, effect.get("luck", 0), ctx))
		"regalia":
			# The Regalia (Aurenne): your side claims the crown (Combat.claim_regalia).
			c.claim_regalia(p)
		"ripen":
			# Ripen (Mabyn): stacks, countdowns and champion level counters of yours each go up by amount (default 1).
			c.ripen(p, max(1, amount))
		"coalesce":
			# Coalesce (Hettle): each target merges with two other copies of itself on your board (Combat.coalesce).
			# copies: how many other copies it takes in (Kindred: 1); keyword: the short id it loses (default coalesce).
			for t in targets(c, effect.get("target", "self"), ctx):
				c.coalesce(c.find_unit(t), max(1, value(c, effect.get("copies", 2), ctx)), str(effect.get("keyword", "coalesce")))
		"fuse":
			# Partners (Orsolya and Imre): your ally whose card is one of `host` takes in your ally whose card is `partner`.
			c.fuse(p, effect.get("host", []), str(effect.get("partner", "")))
		"mark_spot":
			# Spots (The Forgotten One): mark board positions with a keyword (Combat.mark_spot). side "enemy" (default)
			# or "own"; at "next_empty" (default), "all_empty", "random_empty"; count: how many marks (next/random).
			# target: units to mark where they stand instead (the mark springs on them at once). keep: the mark stays
			# after it springs.
			var kw = str(effect.get("keyword", ""))
			var keep = bool(effect.get("keep", false))
			var side = p if str(effect.get("side", "enemy")) == "own" else 1 - p
			if effect.has("target"):
				for t in targets(c, effect["target"], ctx):
					var su2 = c.find_unit(t)
					if su2 != null:
						c.spring_spot(su2, {"pos": -1, "kw": kw, "by": p, "keep": keep})
			else:
				var at = str(effect.get("at", "next_empty"))
				var times = 1 if at == "all_empty" else max(1, value(c, effect.get("count", 1), ctx))
				for i in range(times):
					var spots = c.spot_positions(side, at)
					if spots.is_empty():
						break
					for pos in spots:
						c.mark_spot(p, side, int(pos), kw, keep)
		"study":
			# Notebook (the Professor): write the keywords of the target units in your Notebook (Combat.study).
			for t in targets(c, effect.get("target", "all_enemies"), ctx):
				c.study(p, c.find_unit(t))
		"grant_studied":
			# Notebook: each target gains `count` (default 1) random keywords from your Notebook it lacks.
			# duration "round" or "permanent" (default).
			for t in targets(c, effect.get("target", "self"), ctx):
				var gu = c.find_unit(t)
				if gu == null:
					continue
				for i in range(max(1, value(c, effect.get("count", 1), ctx))):
					var gifts = c.studied_gifts(p, gu)
					if gifts.is_empty():
						break
					var pick = gifts[c.rng.next_int(gifts.size())]
					_on_target(c, {"op": "grant_keyword", "keyword": pick, "duration": effect.get("duration", "permanent")}, t, ctx, 1)
					c.fx.append({"t": "keyword", "uid": gu["uid"], "kw": pick})   # UI only
		"harmonize":
			# Harmonize (Aurick): followers whose costs add up to `total` (cheapest first) become one `card`.
			c.harmonize(p, value(c, effect.get("total", 0), ctx), str(effect.get("card", "")))
		"amalgam":
			# Amalgam (Ondine): the last `count` followers in your graveyard come back as one `card` with all their
			# Power, Health and printed keywords.
			c.amalgam(p, max(1, value(c, effect.get("count", 2), ctx)), str(effect.get("card", "")))
		"bide":
			# Bide (Wilmot): `card` waits `rounds` Round Starts, then its effects happen for free (units are summoned).
			c.bide(p, str(effect.get("card", "")), max(1, value(c, effect.get("rounds", 1), ctx)))
		"set_snare":
			# Snares (Brea): `card` (a spell with a snare field) is set face down for you, at most Combat.MAX_SNARES.
			if c.db.cards.has(str(effect.get("card", ""))) and c.players[p].get("snares", []).size() < c.MAX_SNARES:
				c.set_snare(p, str(effect["card"]))
		"extra_moves":
			# Signature Move (Ilyo): this side may use its champion's move `amount` more times each round.
			c.players[p]["extra_moves"] = int(c.players[p].get("extra_moves", 0)) + max(1, amount)
		"tumble":
			lands().tumble(c, p, max(1, value(c, effect.get("count", 1), ctx)), effect.get("newest", false))
		"overcharge":
			lands().overcharge(c, p, max(0, value(c, effect.get("toll", 0), ctx)))
		"charge_ultimate":
			lands().charge_ultimate(c, p, amount)
		"raise_guard":
			lands().raise_guard(c, p, amount)
		"batter":
			# Takes pips off the enemy Nexus's guard bar (nothing without one).
			c.BossGuard.wear(c, 1 - p, amount, "hit")
		"steal_power":
			# otherwise: what happens when the enemy has no power left to take.
			if lands().steal_powers(c, p, max(1, value(c, effect.get("count", 1), ctx))) == 0:
				run_list(c, effect.get("otherwise", []), ctx, depth + 1)
		"fill_purse":
			lands().fill_purse(c, p, amount)
		"second_throne":
			lands().second_throne(c, p, value(c, effect.get("percent", 50), ctx))
		"change_throne":
			lands().change_throne(c, p, "effect")
		"heal_throne":
			# The throne you are not sitting on heals (a fallen one stays fallen unless raise is true).
			var th = c.players[p].get("throne", {})
			if not th.is_empty() and (int(th["nexus"]) > 0 or effect.get("raise", false)):
				th["nexus"] = min(int(th["max"]), int(th["nexus"]) + c.effect_amount(p, amount, ctx))
		"rewrite":
			lands().rewrite(c, p, str(effect.get("rewrite", "any")), effect.get("ask", false),
				effect.get("side", "own") == "enemy", effect.get("newest", false))
		"climb":
			lands().climb(c, p, amount if effect.has("amount") else -1)
		"herd":
			var beast = str(effect.get("card", ""))
			if effect.get("same", false) and str(_event_card(c, ctx)) != "":
				beast = str(_event_card(c, ctx))   # the unit that just died, with the items on it
			lands().herd(c, p, beast, max(1, value(c, effect.get("count", 1), ctx)))
		"boil_over":
			for t in targets(c, effect.get("target", "self"), ctx):
				lands().boil_over(c, c.find_unit(t))
		"arm_nexus":
			lands().arm_nexus(c, p, c.effect_amount(p, value(c, effect.get("power", 0), ctx), ctx), str(effect.get("keyword", "")))
		"nexus_strike":
			for t in targets(c, effect.get("target", "weakest_enemy"), ctx):
				var nu2 = c.find_unit(t) if typeof(t) == TYPE_INT else null
				if nu2 != null:
					lands().nexus_strikes(c, p, nu2)
		"strike_together":
			# Each champion of a Team Ultimate strikes the target: a real strike, and the target doesn't strike back.
			for uid in targets(c, "team_champions", ctx):
				for t in targets(c, effect.get("target", "strongest_enemy"), ctx):
					var hitter = c.find_unit(uid)
					if hitter == null or hitter["doomed"]:
						break
					if typeof(t) == TYPE_STRING:
						if c.strike_power(hitter) > 0:
							c._strike_nexus(hitter, 0 if t == "nexus0" else 1)
						continue
					var struck = c.find_unit(t)
					if struck != null and not struck["doomed"] and c.health_of(struck) > 0 and struck != hitter:
						c._strike(hitter, struck)
		"unweave":
			# Unweave (Cyrene): the newest enemy spell on the stack is cancelled (it never resolves; with max_cost, only
			# a spell costing that much or less). Counter unwoven.
			c.unweave(p, value(c, effect["max_cost"], ctx) if effect.has("max_cost") else 99)
		"unveil":
			# Veiled (Maelis): the targets turn face up now, for free (Combat.unveil without the mana).
			for t in targets(c, effect.get("target", "all_allies"), ctx):
				var vu = c.find_unit(t)
				if vu != null and vu.has("veiled_card"):
					c.players[vu["owner"]]["mana"] += int(c.card(str(vu["veiled_card"])).get("veil", {}).get("cost", 0))
					c.unveil(vu)
		"spillover":
			# Spillover (Ivo): a random non-champion card under `below` cost leaves your deck and is played for free.
			for i in range(max(1, value(c, effect.get("count", 1), ctx))):
				c.spillover(p, value(c, effect.get("below", 99), ctx))
		"reprise":
			# Reprise (Pascal): a spell you cast this battle returns as a Fleeting copy costing amount less (count copies).
			for i in range(max(1, value(c, effect.get("count", 1), ctx))):
				if not c.reprise(p, str(effect.get("pick", "last")), max(0, amount)):
					break
		"conjure":
			c.conjure(p, effect.get("card_type", ""), effect.get("subtype", ""), value(c, effect["max_cost"], ctx) if effect.has("max_cost") else -1, effect.get("tokens", false))
		_:
			if TARGETED_OPS.has(effect["op"]):
				var list = targets(c, effect["target"], ctx)
				if effect["target"] != "reached" and not list.is_empty() and typeof(list[0]) == TYPE_INT:
					ctx["reached"] = list
				for t in list:
					# with_keyword: only the units among the targets that have that keyword.
					if effect.has("with_keyword") and typeof(t) == TYPE_INT:
						var tu = c.find_unit(t)
						if tu == null or not c.has_kw(tu, effect["with_keyword"]):
							continue
					# with_subtype / without_subtype: only (or never) the units of that subtype ("your Drakes").
					if (effect.has("with_subtype") or effect.has("without_subtype")) and typeof(t) == TYPE_INT:
						var su2 = c.find_unit(t)
						if su2 == null or (effect.has("with_subtype") and not c.has_subtype(su2, effect["with_subtype"])) \
								or (effect.has("without_subtype") and c.has_subtype(su2, effect["without_subtype"])):
							continue
					# max_power: only the units whose Power is at most this value ("every enemy with 3 or less Power").
					if effect.has("max_power") and typeof(t) == TYPE_INT:
						var mp = c.find_unit(t)
						if mp == null or c.power_of(mp) > value(c, effect["max_power"], ctx):
							continue
					# min_power: the same the other way round ("all allies with 5 or more Power").
					if effect.has("min_power") and typeof(t) == TYPE_INT:
						var least = c.find_unit(t)
						if least == null or c.power_of(least) < value(c, effect["min_power"], ctx):
							continue
					# without_keyword: skips the targets that have that keyword (Endure shrugs off Entropy).
					if effect.has("without_keyword") and typeof(t) == TYPE_INT:
						var wu = c.find_unit(t)
						if wu == null or c.has_kw(wu, effect["without_keyword"]):
							continue
					_on_target(c, effect, t, ctx, amount)
					# count_as: a counter that goes up by one for each target the effect reached.
					if effect.has("count_as"):
						c._count(p, effect["count_as"], 1)
				# everywhere: the buff also reaches matching unit cards in hand, in the deck and summoned later.
				if effect.get("everywhere", false) and c.EVERYWHERE_OPS.has(effect["op"]):
					_record_everywhere(c, effect, ctx, list, amount)
			else:
				c.fail("Unknown effect: " + str(effect["op"]))

# Everywhere (Combat.add_everywhere): which cards the entry reaches comes from the target and the effect's filters.
# all_allies: every unit of yours; ally_champions: your champions; all_ally_followers-style targets are not used;
# a single unit (self, event_unit, chosen, summoned...): that unit's card and every copy of it.
const EVERYWHERE_GROUPS = {"all_allies": {}, "other_allies": {}, "ally_champions": {"champion": true}}
# Enemy groups (Null's Unmaking): the entry goes to the other side, so every enemy unit card shrinks wherever it is.
const EVERYWHERE_ENEMY_GROUPS = {"all_enemies": {}}

static func _record_everywhere(c, effect, ctx, list, amount):
	var p = ctx["player"]
	var op = effect["op"]
	if op == "buff" and effect.get("duration", "round") != "permanent":
		return
	if op == "grant_keyword" and effect.get("duration", "permanent") != "permanent":
		return
	var tgt = str(effect.get("target", ""))
	var only = {}
	var side = p
	if EVERYWHERE_ENEMY_GROUPS.has(tgt):
		only = EVERYWHERE_ENEMY_GROUPS[tgt].duplicate()
		side = 1 - p
	elif EVERYWHERE_GROUPS.has(tgt):
		only = EVERYWHERE_GROUPS[tgt].duplicate()
	else:
		var first = null
		for t in list:
			first = c.find_unit(t) if typeof(t) == TYPE_INT else null
			if first != null:
				break
		if first == null or first["owner"] != p:
			return
		only["card"] = c.db.base_of(c.db.strip_mods(first["card"]))
	for k in ["with_subtype", "without_subtype", "with_keyword", "without_keyword"]:
		if effect.has(k):
			only[k] = effect[k]
	var entry = {"only": only, "power": 0, "health": 0}
	match op:
		"buff":
			entry["power"] = c.effect_amount(p, value(c, effect.get("power", 0), ctx), ctx)
			entry["health"] = c.effect_amount(p, value(c, effect.get("health", 0), ctx), ctx)
		"grant_keyword":
			entry["keyword"] = str(effect["keyword"])
			if c.is_stacking(entry["keyword"]):
				entry["stacks"] = max(1, value(c, effect.get("amount", 1), ctx))
		"add_stacks":
			if amount <= 0:
				return
			entry["keyword"] = str(effect["keyword"])
			entry["stacks"] = amount
	c.add_everywhere(side, entry, str(effect.get("scope", "game")))

# The units an effect's target names that pass its with_subtype / with_keyword filters (share_keywords, mirror_strongest).
static func _filtered_units(c, effect, ctx):
	var out = []
	for t in targets(c, effect.get("target", "all_allies"), ctx):
		var u = c.find_unit(t) if typeof(t) == TYPE_INT else null
		if u != null and _passes(c, effect, u):
			out.append(u)
	return out

static func _passes(c, effect, u):
	if effect.has("with_subtype") and not c.has_subtype(u, effect["with_subtype"]):
		return false
	if effect.has("with_keyword") and not c.has_kw(u, effect["with_keyword"]):
		return false
	return true

# Effects on a unit that fly from their source as a bolt of this colour (BattleFx "zap"; damage and drain are "hurt").
const LIFT_OPS = {"buff": true, "grant_keyword": true, "heal": true, "add_stacks": true, "set_stats": true}
const ZAP_KINDS = {"kill": "hurt", "recall": "magic", "obliterate": "curse", "transform": "magic", "swap_stats": "curse",
	"steal_unit": "curse", "capture": "curse", "stun": "stun", "frostbite": "frost", "silence": "curse", "unequip": "curse"}

# UI only (combo_finish.gd): what the bolt just reported really did. `at` is the unit or the side of the Nexus it hit:
# "hurt" the damage dealt, "foe" whose it was, "hp"/"nx" what that leaves. Returns `dealt`.
static func _landed(c, at, dealt: int) -> int:
	for i in range(c.fx.size() - 1, maxi(-1, c.fx.size() - 6), -1):   # (a hit reports its own small things after the bolt)
		var e = c.fx[i]
		if e.get("t") != "zap" or (e.get("nexus", -1) != at if typeof(at) == TYPE_INT else e.get("dst", -1) != at["uid"]):
			continue
		e["hurt"] = dealt
		e["foe"] = at if typeof(at) == TYPE_INT else at["owner"]
		e["nx" if typeof(at) == TYPE_INT else "hp"] = c.players[at]["nexus"] if typeof(at) == TYPE_INT else c.health_of(at)
		break
	return dealt

# What a champion's own ability did to the other side: Nexus damage, and an enemy it finished (for the battle's story).
static func _deed(c, ctx, at, dealt: int) -> int:
	if c.tale != null and dealt > 0 and int(ctx.get("source", -1)) >= 0:
		var u = c.find_unit(int(ctx["source"]))
		if u != null and (at if typeof(at) == TYPE_INT else at["owner"]) != u["owner"]:
			if typeof(at) == TYPE_INT:
				c.deed(u, "dmg", dealt)
			elif c.health_of(at) <= 0:
				c.deed(u, "kills", 1)
	return dealt

static func _on_target(c, effect, t, ctx, amount):
	var p = ctx["player"]
	# Masquerade: an enemy effect aimed at a Mask is wasted and the Mask shatters.
	if typeof(t) == TYPE_INT:
		var mu = c.find_unit(t)
		if mu != null and mu.has("mask_of") and mu["owner"] != p:
			c.shatter_mask(mu)
			return
	if c.stand_side == p and effect["op"] in ["damage", "drain"]:   # a last stand's final round (what hurts your own side stays as it is)
		var hurt = c.find_unit(t) if typeof(t) == TYPE_INT else null
		if hurt["owner"] != p if hurt != null else str(t) == "nexus%d" % (1 - p):
			amount = LastStand.raised(c, p, amount)
	if typeof(t) == TYPE_STRING:
		var side = 0 if t == "nexus0" else 1
		if effect["op"] in ["damage", "drain"] and amount > 0:
			c.fx.append({"t": "zap", "p": p, "src": ctx.get("source", -1), "nexus": side, "amount": amount})   # UI only (battle_fx.gd)
			if c.tale != null:
				c.tale.blame(c, ctx)
		match effect["op"]:
			"damage":
				_deed(c, ctx, side, _landed(c, side, c.damage_nexus(side, amount, true, p)))
			"heal":
				var before = c.players[side]["nexus"]
				c.heal_nexus(side, amount)
				if c.players[side]["nexus"] > before and side == p:
					c.healed(p, -1, c.players[side]["nexus"] - before)
			"drain":
				c.heal_nexus(p, _deed(c, ctx, side, _landed(c, side, c.damage_nexus(side, amount, true, p))))
		return
	if effect["op"] == "advance_countdown":
		c.advance_countdown(c.find_landmark(t), amount)
		return
	if effect["op"] == "destroy_landmark":
		c.destroy_landmark(c.find_landmark(t))
		return
	if effect["op"] == "copy_landmark":
		# Plant a copy of that landmark on your side, with the same countdown left (Blueprint Copy).
		var src = c.find_landmark(t)
		if src != null:
			var nl = c.place_landmark(p, src["card"])
			if nl != null and int(src["countdown"]) > 0:
				nl["countdown"] = src["countdown"]
		return
	var u = c.find_unit(t)
	if u == null:
		return
	if (effect["op"] in ["damage", "drain"] and amount > 0) or ZAP_KINDS.has(effect["op"]):
		# UI only (battle_fx.gd): a bolt flies from the source to the unit it hurts, removes, seizes or changes
		c.fx.append({"t": "zap", "p": p, "src": ctx.get("source", -1), "dst": u["uid"], "amount": amount, "kind": ZAP_KINDS.get(effect["op"], "hurt")})
	elif LIFT_OPS.has(effect["op"]):
		# UI only (battle_fx.gd): which units a buff, keyword, heal or stacks reached, in order, and from what
		# (a unit, or the card that rang/was cast: a Chime, a Talisman), so each one lights up in turn
		c.fx.append({"t": "lift", "p": p, "src": ctx.get("source", -1), "dst": u["uid"], "op": effect["op"], "card": str(ctx.get("event_card", ""))})
	match effect["op"]:
		"damage":
			# spare_allies (Thyra's Hailfall): your own units take none of it but still count as surviving damage.
			if effect.get("spare_allies", false) and u["owner"] == p:
				c.spared_hit(u)
			else:
				_deed(c, ctx, u, _landed(c, u, c.damage_unit(u, amount, true)))
		"heal":
			var healed = min(u["damage"], max(0, amount))
			u["damage"] -= healed
			if healed > 0 and u["owner"] == p:
				c.healed(p, u["uid"], healed)
		"drain":
			c.heal_nexus(p, _deed(c, ctx, u, _landed(c, u, c.damage_unit(u, amount, true))))
		"buff":
			var suffix = "" if effect.get("duration", "round") == "permanent" else "_temp"
			var pw = value(c, effect.get("power", 0), ctx)
			var hp = value(c, effect.get("health", 0), ctx)
			# buffs.stay: round buffs (no stat lowered) on this side's units stay for good.
			if suffix != "" and pw >= 0 and hp >= 0 and c.kw_bonus(u, "buffs.stay") > 0:
				suffix = ""
			u["power" + suffix] += c.effect_amount(p, pw, ctx)
			u["health" + suffix] += c.effect_amount(p, hp, ctx)
		"set_stats":
			if effect.has("power"):
				u["power"] = value(c, effect["power"], ctx)
				u["power_temp"] = 0
			if effect.has("health"):
				u["health"] = max(1, value(c, effect["health"], ctx))
				u["health_temp"] = 0
				u["damage"] = 0
		"grant_keyword":
			var list = "keywords" if effect.get("duration", "permanent") == "permanent" else "keywords_temp"
			# buffs.stay: keywords given for a round (not harmful ones) stay for good.
			if list == "keywords_temp" and c.kw_bonus(u, "buffs.stay") > 0 \
					and not c.db.keywords.get(effect["keyword"], {}).get("harmful", false):
				list = "keywords"
			# A permanent grant of a stacking keyword adds stacks (amount, default 1).
			if list == "keywords" and c.is_stacking(effect["keyword"]):
				c.add_stacks(u, effect["keyword"], max(1, value(c, effect.get("amount", 1), ctx)))
			elif not u[list].has(effect["keyword"]):
				u[list].append(effect["keyword"])
			if effect["keyword"] == "rivalry" and c.rival_of(u) == null:
				c.mark_rival(u)
		"remove_keyword":
			c._remove_kw(u, effect["keyword"])
		"frostbite":
			if c.has_kw(u, "titanic"):
				return
			u["frozen"] = true
			if u["owner"] != p:
				c.frostbit_enemy(p, u["uid"])
			if c.kw_bonus(u, "frostbite.damage") > 0:
				c.damage_unit(u, c.kw_bonus(u, "frostbite.damage"), true)
		"stun":
			if c.has_kw(u, "titanic"):
				return
			u["stunned"] = true
			c.remove_from_combat(u["uid"])
			if c.kw_bonus(u, "stun.damage") > 0:
				c.damage_unit(u, c.kw_bonus(u, "stun.damage"), true)
		"forge":
			c.forge(u, max(1, amount))
		"kill":
			u["doomed"] = true
		"silence":
			c.silence(u)
		"unequip":
			# into: "hand" (back to its owner's hand, the default), "destroy" or "steal" (into your hand)
			c.unequip(u, str(effect.get("into", "hand")), p)
		"recall":
			c.recall(u)
		"obliterate":
			c.obliterate(u)
		"transform":
			c.transform(u, effect["card"], effect.get("keep", false))
		"create_copy":
			c.create_in_hand(p, u["card"])
		"add_stacks":
			# Adds (or with a negative amount removes) stacks of a stacking keyword.
			c.add_stacks(u, effect["keyword"], amount)
		"cleanse":
			# Removes harmful keywords (keywords.json "harmful": true, with their stacks), Frostbite and Stun.
			for kw in c.keywords_of(u):
				if c.db.keywords.has(kw) and c.db.keywords[kw].get("harmful", false):
					c._remove_kw(u, kw)
			u["frozen"] = false
			u["stunned"] = false
		"steal_unit":
			# until "round_end": a borrowed unit (a puppet) that goes home at Round End.
			# mark: a keyword the unit wears this round (Puppet), so cards can tell borrowed units apart.
			c.steal_unit(p, u, effect.get("until", ""), effect.get("mark", ""))
		"swap_stats":
			# Invert: the unit's Power and Health trade places (its damage is healed, this round's buffs fold in).
			c.swap_stats(u, p)
		"duel":
			# The fighter (default: the unit with this ability) strikes the target first. If the target dies, the fighter
			# wins (counter duels_won, then on_win runs with the fighter as event_unit); otherwise the target strikes back.
			var fs = targets(c, effect.get("fighter", "self"), ctx)
			var f = c.find_unit(fs[0]) if not fs.is_empty() else null
			if f == null or f["doomed"] or f["uid"] == u["uid"]:
				return
			var loser_kws = c.keywords_of(u)
			var loser_stacks = c.stack_counts(u)
			c.fx.append({"t": "strike", "src": f["uid"], "dst": u["uid"], "amount": c.damage_unit(u, c.power_of(f), true), "hp": c.health_of(u), "card": f["card"]})
			if u["doomed"] or c.health_of(u) <= 0:
				var wctx = ctx.duplicate()
				wctx["event_unit"] = f["uid"]
				wctx["event_keywords"] = loser_kws   # op inherit in on_win takes what the loser had
				wctx["event_stacks"] = loser_stacks
				run_list(c, effect.get("on_win", []), wctx, 1)
				c.won_duel(p, f["uid"])
			elif c.power_of(u) > 0:
				c.fx.append({"t": "strike", "src": u["uid"], "dst": f["uid"], "amount": c.damage_unit(f, c.power_of(u), true), "hp": c.health_of(f), "card": u["card"]})
		"capture":
			# holder (default: the unit with this ability) keeps the target until it leaves play
			var held = targets(c, effect.get("holder", "self"), ctx)
			c.capture(c.find_unit(held[0]) if not held.is_empty() else null, u)

# How many hand cards an effect would change, without rolling the random pick (for the AI).
static func hand_indices_preview(c, which, p):
	if which == "random_hand_card":
		return min(1, c.players[p]["hand"].size())
	return hand_indices(c, which, p).size()
