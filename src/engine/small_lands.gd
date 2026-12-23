extends RefCounted
# The eight small lands (2026-12-22, ten champions for Gallowmere, Veilspire, Cinderforge, Thornhollow, Varrow Marches,
# Mirelight Fens, Oakhallow and Greywall). One rule each, called from small hooks in Combat, Effects, Heroics and
# BossGuard; everything is off until a card or power of theirs turns it on, so older battles replay the same.
#  - Tumble (Dominy): a card field "tumble": effects that happen when it is played and once more when the next card is.
#  - Overcharge (Averil): an Ultimate that never burns out; every use after the first costs Nexus health.
#  - Siege (Gudrun): puts a guard bar in front of any Nexus, batters it, and steals a power when it breaks.
#  - Bribe (Cosimo): a card field "bribe": N adventure gold more for its bribed effects (condition bribed).
#  - Two thrones (Eirlys): a second Nexus; you sit on one, and lose only when both have fallen.
#  - Rewrite (Osbert): a card in hand gets new words (an item with a "rewrite" rule; the card's text changes too).
#  - Climb (Maddoc): a unit with the card field "climbs" moves up the deck each Round Start, growing, and bursts out.
#  - Copies (Mudge): the value {"copies_in_deck": card id} and the trigger card_shuffled_in.
#  - Calms (Wendell): a champion with "calms" goes back to its first form at Round End; op boil_over levels it again.
#  - The Nexus fights (Berengar): it has Power and keywords, strikes back at attackers and joins your attacks.
const Effects = preload("res://src/engine/effects.gd")
const Heroics = preload("res://src/engine/heroics.gd")
const BossGuard = preload("res://src/engine/boss_guard.gd")

# ---------- Tumble ----------
# players[p].line: the cards played this round, oldest first. The last card's Tumble goes off when it is played, and the
# one before it Tumbles again. Counter tumbles (each time a card goes off again); trigger card_tumbles (that card).
const TUMBLE_ELSE = [{"op": "buff", "target": "strongest_ally", "power": 1, "health": 0, "duration": "permanent"}]
const TUMBLE_MAX = 10   # cards one push can set off again

static func note_play(c, p: int, id: String):
	if not c.db.cards.has(id):
		return
	var pl = c.players[p]
	if not pl.has("line"):
		pl["line"] = []
	pl["line"].append(c.db.strip_mods(id))
	if c.card(id).has("tumble"):
		Effects.run_list(c, c.card(id)["tumble"], {"player": p, "source": -1, "event_card": id}, 1)
	if pl["line"].size() > 1 and c.card(pl["line"][-2]).has("tumble"):
		_tumble_card(c, p, pl["line"][-2])

static func _tumble_card(c, p: int, id: String):
	c._count(p, "tumbles", 1)
	c.fx.append({"t": "tumble", "p": p, "card": id})
	c._log("P%d: %s tumbles again" % [p, c.card(id)["name"]])
	Effects.run_list(c, c.card(id).get("tumble", TUMBLE_ELSE), {"player": p, "source": -1, "event_card": id}, 1)
	c._broadcast(p, "card_tumbles", {"event_card": id})

# Op tumble: the last `count` cards played this round before the newest one Tumble again, newest first. Cards without a
# Tumble of their own give your strongest ally +1|+0. newest: starts with the newest card itself (Round End, attacks).
static func tumble(c, p: int, count: int, newest := false):
	var line = c.players[p].get("line", [])
	for i in range(min(count, TUMBLE_MAX)):
		var at = line.size() - (1 if newest else 2) - i
		if at < 0:
			return
		_tumble_card(c, p, line[at])

# ---------- Ultimates that never burn out ----------
# The side's Ultimate, made now when the battle came without one (Heroics off, a sim, a puzzle).
static func _ultimate_of(c, p: int) -> Dictionary:
	var pl = c.players[p]
	if not pl.has("ult"):
		var lead = ""
		for id in pl["hand"] + pl["deck"] + pl["board"].map(func(u): return u["card"]):
			if c.card(id).get("champion", false):
				lead = c.db.champion_root(id)
				break
		Heroics.setup(pl, {"ultimate": Heroics.ultimate_for(Heroics.champion_of(c.db, lead, "-"))})
	return pl["ult"]

# Op overcharge: from now on the Ultimate can be used again and again; each use after the first costs `toll` Nexus health.
static func overcharge(c, p: int, toll: int):
	var u = _ultimate_of(c, p)
	u["toll"] = min(int(u["toll"]), toll) if u.has("toll") else toll
	u["used"] = false

# What the next use costs in Nexus health (0: nothing).
static func ultimate_toll(c, p: int) -> int:
	var u = c.players[p].get("ult", {})
	return int(u["toll"]) if u.has("toll") and int(u.get("fired", 0)) > 0 else 0

# Op charge_ultimate: `percent` of a full charge.
static func charge_ultimate(c, p: int, percent: int):
	var u = _ultimate_of(c, p)
	if u["used"] or percent <= 0:
		return
	var was = int(u["points"])
	u["points"] = min(int(u["need"]), was + ceili(int(u["need"]) * percent / 100.0))
	if was < int(u["need"]) and int(u["points"]) >= int(u["need"]):
		c.fx.append({"t": "ult_ready", "p": p})
		c._log("P%d: %s is ready" % [p, u["name"]])

# An Ultimate with a toll was used (Heroics.unleash).
static func ultimate_paid(c, p: int):
	var u = c.players[p]["ult"]
	var toll = ultimate_toll(c, p)
	u["fired"] = int(u.get("fired", 0)) + 1
	u["used"] = false
	if toll > 0:
		c.damage_nexus(p, toll)

# ---------- guard bars and stolen powers ----------
# Op raise_guard: the enemy Nexus stands behind a guard bar of `pips` (a boss keeps its own).
static func raise_guard(c, p: int, pips: int):
	var foe = c.players[1 - p]
	if foe.has("guard") or pips <= 0:
		return
	var g = Heroics.data().get("guard", {}).duplicate()
	g["pips"] = pips
	g["more"] = 1
	BossGuard.setup(foe, {"guard": g})
	c.fx.append({"t": "guard_back", "p": 1 - p, "max": pips})
	c._log("P%d: %d guard to break" % [1 - p, pips])

# Op steal_power: up to `count` of the enemy's powers become yours; what they do at Game Start happens now. Second-phase
# powers stay where they are. A power taken from a boss is yours for the adventure (AdventureRun reads persist
# "powers_stolen"). Counter powers_stolen. Returns how many were taken.
static func steal_powers(c, p: int, count: int) -> int:
	var foe = c.players[1 - p]
	var got = 0
	for i in range(count):
		var can = []
		for at in range(foe["powers"].size()):
			var src = c.db.ability_source(foe["powers"][at])
			if src != null and int(src.get("phase", 1)) <= 1 and not src.get("abilities", []).is_empty():
				can.append(at)
		if can.is_empty():
			break
		var id = str(foe["powers"].pop_at(can[c.rng.next_int(can.size())]))
		var source = c.db.ability_source(id)
		c.players[p]["powers"].append(id)
		got += 1
		c._count(p, "powers_stolen", 1)
		c.players[p]["persist"]["powers_stolen"] = c.players[p]["persist"].get("powers_stolen", []) + [id]
		c.fx.append({"t": "power_stolen", "p": p, "power": id, "name": str(source.get("name", id))})
		c._log("P%d: steals the power %s" % [p, source.get("name", id)])
		var list = source["abilities"]
		for k in range(list.size()):
			if list[k]["trigger"] == "game_start":
				c.events.append({"ability": list[k], "ctx": {"player": p, "source": -1, "power": id}, "key": "%s:%d" % [id, k], "adv_key": "%s:%d" % [id, k]})
	return got

# ---------- Bribes ----------
# players[p].purse: the coins this side can spend in the battle (config "purse": the run's gold), POCKET elsewhere.
# What is spent leaves the run's gold when the battle is won (AdventureRun.finish_combat, persist "purse_left").
const POCKET = 15

static func purse(c, p: int) -> int:
	return int(c.players[p].get("purse", POCKET))

static func fill_purse(c, p: int, n: int):
	c.players[p]["purse"] = max(0, purse(c, p) + n)

# A card with a Bribe was played: pay it when there is enough gold.
static func pay_bribe(c, p: int, cost: int) -> bool:
	if cost <= 0 or purse(c, p) < cost:
		return false
	fill_purse(c, p, -cost)
	c.players[p]["persist"]["purse_left"] = purse(c, p)
	c._count(p, "bribes", 1)
	c._count(p, "bribe_gold", cost)
	c.fx.append({"t": "bribe", "p": p, "gold": cost})
	c._log("P%d: bribes with %d gold" % [p, cost])
	return true

# ---------- Two thrones ----------
# players[p].nexus / max_nexus are always the throne you sit on; players[p].throne = {"nexus", "max", "seat"} is the
# other one, and "seat" the number (1 or 2) of the one you sit on. Condition on_throne {seat}.
# A deck that holds a card with "thrones" N starts the battle with the second one, at N percent of the Nexus.
static func throne_deck(c, p: int):
	var percent = 0
	for id in c.players[p]["deck"]:
		percent = max(percent, int(c.card(id).get("thrones", 0)))
	if percent > 0:
		second_throne(c, p, percent)

static func second_throne(c, p: int, percent: int):
	var pl = c.players[p]
	if pl.has("throne"):
		return
	var health = max(1, int(round(int(pl["max_nexus"]) * percent / 100.0)))
	pl["throne"] = {"nexus": health, "max": health, "seat": 1}
	c.fx.append({"t": "throne", "p": p, "seat": 1, "why": "raised"})
	c._log("P%d: a second throne of %d health" % [p, health])

static func seat_of(c, p: int) -> int:
	return int(c.players[p]["throne"]["seat"]) if c.players[p].has("throne") else 1

static func can_change_throne(c, p: int) -> bool:
	var pl = c.players[p]
	return pl.has("throne") and int(pl["throne"]["nexus"]) > 0 and int(pl["throne"].get("round", -1)) != c.round_num and c.phase == "main" \
		and p == c.priority and c.choices.is_empty() and c.stack.is_empty() and not BossGuard.broken(c, p)

# Sits on the other throne. free: an effect moved you, so you may still change by yourself this round.
static func change_throne(c, p: int, why: String, free := true) -> bool:
	var pl = c.players[p]
	if not pl.has("throne") or int(pl["throne"]["nexus"]) <= 0:
		return false
	var t = pl["throne"]
	var other = {"nexus": pl["nexus"], "max": pl["max_nexus"], "seat": 3 - int(t["seat"]), "round": int(t.get("round", -1)) if free else c.round_num}
	pl["nexus"] = int(t["nexus"])
	pl["max_nexus"] = int(t["max"])
	pl["throne"] = other
	c.fx.append({"t": "throne", "p": p, "seat": other["seat"], "why": why})
	c._log("P%d: moves to throne %d (%d health)" % [p, other["seat"], pl["nexus"]])
	c._count(p, "thrones_changed", 1)
	c._broadcast(p, "throne_changed", {})
	return true

# The throne you sit on has no health left: the other one takes over while it stands.
static func throne_fell(c, p: int):
	if not change_throne(c, p, "fell"):
		return
	c._count(p, "thrones_fallen", 1)
	c._broadcast(p, "throne_falls", {})

# What an adventure carries on after the battle: the healthier of the two, never more than your own Nexus holds.
static func nexus_after(pl: Dictionary) -> int:
	if not pl.has("throne") or int(pl["nexus"]) <= 0:
		return int(pl["nexus"])
	var own = int(pl["max_nexus"] if int(pl["throne"]["seat"]) == 1 else pl["throne"]["max"])
	return min(own, max(int(pl["nexus"]), int(pl["throne"]["nexus"])))

# ---------- Rewrite ----------
# Kinds of rewriting -> the item that does it (content/packs/expansion1/items). "smaller" is for enemy cards.
const INK = {"bigger": "expansion1:ink_bigger", "wider": "expansion1:ink_wider", "again": "expansion1:ink_again", "smaller": "expansion1:ink_smaller"}
const REWRITE_OPTIONS = 3
const REWRITES = {"bigger": ["bigger"], "wider": ["wider"], "again": ["again"], "bigger_or_wider": ["bigger", "wider"],
	"any": ["bigger", "wider", "again"], "smaller": ["smaller"]}

# The card `id` with that rewriting, "" when it would change nothing.
static func rewritten(db, id: String, kind: String) -> String:
	if not INK.has(kind) or not db.items.has(INK[kind]):
		return ""
	var out = db.with_item(id, INK[kind])
	if out == "":
		return ""
	var a = db.cards[id]
	var b = db.cards[out]
	for key in ["effects", "abilities", "tumble"]:
		if JSON.stringify(_plain(a.get(key, []))) != JSON.stringify(_plain(b.get(key, []))):
			return out
	return ""

# (an effect without the tag that says which item it came from)
static func _plain(v):
	if typeof(v) == TYPE_ARRAY:
		return v.map(func(x): return _plain(x))
	if typeof(v) == TYPE_DICTIONARY:
		var out = {}
		for k in v:
			if k != "item":
				out[k] = _plain(v[k])
		return out
	return v

# Op rewrite. rewrite: one of REWRITES, which kinds can come up. ask: you choose among up to three rewritten cards of your hand (at random
# from what fits); otherwise one of them happens. enemy: a random card in the enemy's hand gets smaller numbers.
static func rewrite(c, p: int, which: String, ask: bool, enemy: bool, newest: bool):
	var who = 1 - p if enemy else p
	var hand = c.players[who]["hand"]
	var can = []
	for i in range(hand.size()):
		if newest and i < hand.size() - 1:
			continue
		for kind in REWRITES.get(which, []):
			var id = rewritten(c.db, hand[i], str(kind))
			if id != "":
				can.append([hand[i], id])
	var picks = []
	while not can.is_empty() and picks.size() < (REWRITE_OPTIONS if ask else 1):
		var one = can.pop_at(c.rng.next_int(can.size()))
		if not picks.any(func(x): return x[1] == one[1]):
			picks.append(one)
	if picks.is_empty():
		return
	if picks.size() == 1:
		put_rewritten(c, who, picks[0][0], picks[0][1], p)
		return
	c._ask(p, "rewrite", picks.map(func(x): return x[1]))
	c.choices.back()["from"] = picks.map(func(x): return x[0])

# The rewritten card takes the place of the plain one. by: the side that did it (counter rewrites, trigger card_rewritten).
static func put_rewritten(c, who: int, from: String, into: String, by: int):
	var at = c.players[who]["hand"].find(from)
	if at == -1:
		return
	c.players[who]["hand"][at] = into
	c.fx.append({"t": "rewrite", "p": who, "index": at, "card": into})
	c._log("P%d: a card is rewritten" % who)
	c._count(by, "rewrites", 1)
	c._broadcast(by, "card_rewritten", {"event_card": into})

# ---------- Climb ----------
# Each Round Start every unit with "climbs" N in your deck moves N cards up (counter climb_more adds to N) and grows by
# "climb_growth" [Power, Health] (default 1, 1). At the top, or when drawn, it bursts out: it is summoned for free.
# Counters climbs, bursts; trigger beast_bursts (that unit).
# A battle starts with every such beast at the bottom of the shuffled deck, so none is dealt or bursts out in Round 1.
static func herd_below(c, deck: Array) -> Array:
	var beasts = deck.filter(func(id): return c.card(id).has("climbs"))
	return deck if beasts.is_empty() else deck.filter(func(id): return not c.card(id).has("climbs")) + beasts

# steps: op climb with a number moves every beast that far instead of its own Climb.
static func climb(c, p: int, steps := -1):
	var pl = c.players[p]
	if not pl["deck"].any(func(id): return c.card(id).has("climbs")):
		return
	var deck = pl["deck"]
	for i in range(deck.size()):   # (from the top down, so no beast is moved twice)
		var info = c.card(deck[i])
		if not info.has("climbs"):
			continue
		var up = max(0, (steps if steps >= 0 else int(info["climbs"])) + int(pl["counters"].get("climb_more", 0)))
		var by = info.get("climb_growth", [1, 1])
		var grown = c.db.with_mods(deck[i], 0, int(by[0]), int(by[1]))   # (the board scales them with the card)
		deck.remove_at(i)
		deck.insert(max(0, i - up), grown)
		c._count(p, "climbs", 1)
		c.fx.append({"t": "climb", "p": p, "card": c.db.strip_mods(grown), "left": max(0, i - up)})
	# The road is narrow: one beast comes out each time the herd moves (the next one is on top, and comes when drawn).
	if not deck.is_empty() and c.card(deck[0]).has("climbs") and c.has_room(p):
		burst(c, p, deck.pop_front())

# The beast leaves the deck for the board. False when it can't come in (then it is gone).
static func burst(c, p: int, id: String) -> bool:
	var u = c.summon(p, id)
	if u == null:
		return false
	c._count(p, "bursts", 1)
	c.fx.append({"t": "keyword", "uid": u["uid"], "kw": "climb"})
	c._log("P%d: %s bursts out of the deck" % [p, c.card(id)["name"]])
	c._broadcast(p, "beast_bursts", {"event_unit": u["uid"], "event_card": id})
	return true

# Op herd: `count` copies of the card go to the bottom of your deck (keep: the unit that just died keeps its extra stats).
static func herd(c, p: int, id: String, count: int):
	if not c.db.materialize(id):
		return
	for i in range(count):
		c.players[p]["deck"].append(id)
		c.fx.append({"t": "cards", "how": "shuffle", "p": p, "card": c.db.strip_mods(id)})

static func copies_in_deck(c, p: int, id: String) -> int:
	return c.players[p]["deck"].filter(func(x): return c.db.base_of(x) == id).size()

# ---------- Calms ----------
# Round End: a champion whose card has "calms" goes back to its first form, and the counters its level-ups read start
# again. For each form it had climbed it keeps "calms" {"power", "health"} for good. Trigger on_calm (that unit).
static func calm(c, p: int):
	for u in c.players[p]["board"].duplicate():
		var info = c.card(u["card"])
		if typeof(info.get("calms")) != TYPE_DICTIONARY or u.has("mask_of"):
			continue
		var root = c.db.champion_root(u["card"])
		var steps = int(u.get("boiled", 0))
		var at = root
		while at != "" and at != c.db.base_of(u["card"]) and steps < 12:
			c.players[p]["counters"].erase(str(c.card(at).get("level_up", {}).get("counter", "")))
			at = str(c.card(at).get("level_up", {}).get("into", ""))
			steps += 1
		c.players[p]["counters"].erase(str(c.card(root).get("level_up", {}).get("counter", "")))
		u.erase("boiled")
		if steps == 0:
			continue
		if c.db.base_of(u["card"]) != root:
			c.transform(u, root)
		u["power"] += c.effect_amount(p, int(info["calms"].get("power", 0))) * steps
		u["health"] += c.effect_amount(p, int(info["calms"].get("health", 0))) * steps
		c.fx.append({"t": "keyword", "uid": u["uid"], "kw": "calms"})
		c._log("%s calms down" % c.card(u["card"])["name"])
		c._queue_unit(u, "on_calm", {})

# Op boil_over: the unit counts as levelling up once more without a new form (your champion_levels_up powers fire).
static func boil_over(c, u):
	if u == null:
		return
	u["boiled"] = int(u.get("boiled", 0)) + 1
	c._count(u["owner"], "champion_levelups", 1)
	c.fx.append({"t": "keyword", "uid": u["uid"], "kw": "calms"})
	c._log("%s boils over" % c.card(u["card"])["name"])
	c._broadcast(u["owner"], "champion_levels_up", {"event_unit": u["uid"], "path": ""})

# ---------- The Nexus fights ----------
# players[p].keep = {"power", "keywords"}. It strikes every unit that strikes it, and strikes the weakest enemy when you
# attack (with nobody there, the enemy Nexus). Keywords: overwhelm (what is left over hits the enemy Nexus), lifesteal,
# double_attack (it joins your attack twice), quick_attack (it answers before the blow lands). Counter nexus_blows; trigger nexus_strikes_unit (the unit).
const KEEP_KEYWORDS = ["overwhelm", "lifesteal", "double_attack", "quick_attack"]

static func arm_nexus(c, p: int, power: int, keyword: String):
	var pl = c.players[p]
	if not pl.has("keep"):
		pl["keep"] = {"power": 0, "keywords": []}
	pl["keep"]["power"] = max(0, int(pl["keep"]["power"]) + power)
	if keyword in KEEP_KEYWORDS and not pl["keep"]["keywords"].has(keyword):
		pl["keep"]["keywords"].append(keyword)
	c.fx.append({"t": "keep", "p": p, "power": pl["keep"]["power"]})

static func keep_power(c, p: int) -> int:
	return int(c.players[p].get("keep", {}).get("power", 0))

static func keep_has(c, p: int, keyword: String) -> bool:
	return c.players[p].get("keep", {}).get("keywords", []).has(keyword)

static func nexus_strikes(c, p: int, u):
	var power = keep_power(c, p)
	if power <= 0 or c.players[p]["nexus"] <= 0:
		return
	c._count(p, "nexus_blows", 1)
	if u == null:
		c.fx.append({"t": "zap", "p": p, "src": -1, "nexus": 1 - p, "amount": power})
		_keep_heals(c, p, c.damage_nexus(1 - p, power, false, p))
		return
	var over = max(0, power - max(0, c.health_of(u))) if keep_has(c, p, "overwhelm") and not c.has_kw(u, "barrier") else 0
	c.fx.append({"t": "zap", "p": p, "src": -1, "dst": u["uid"], "amount": power, "kind": "hurt"})
	_keep_heals(c, p, c.damage_unit(u, power, false))
	c._broadcast(p, "nexus_strikes_unit", {"event_unit": u["uid"], "event_card": u["card"]})
	if over > 0:
		_keep_heals(c, p, c.damage_nexus(1 - p, over, false, p))

static func _keep_heals(c, p: int, dealt: int):
	if dealt > 0 and keep_has(c, p, "lifesteal"):
		c.heal_nexus(p, dealt)

# Side p declared an attack: its Nexus joins in.
static func nexus_joins(c, p: int):
	for i in range(2 if keep_has(c, p, "double_attack") else 1):
		var ids = Effects.targets(c, "weakest_enemy", {"player": p})
		nexus_strikes(c, p, c.find_unit(ids[0]) if not ids.is_empty() else null)
		c._check_deaths()
