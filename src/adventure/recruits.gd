extends RefCounted
# Recruit your enemies (22 Dec 2026, Thomas): beat an elite and choose between its loot (the stop's reward choice) and
# having it join your deck. The gold of the win, a trial's pay and a grudge foe's trophy are yours either way; an Oath
# offered after the stop still follows. No UI here (src/ui/recruit_screen.gd); tests: tests/suites/recruits.gd.
#
# The recruit is the elite's captain: the biggest follower of the deck it fought you with, as one card that costs less,
# is bigger and carries the elite's own power while it stands on your side. A grudge foe (src/adventure/grudges.gd)
# brings back the power it took from you instead.
#
# The captain is a derived card: "<unit>@<power id>^<rank>". "<power id>^<rank>" is an item built on demand from the
# power (build(); Prestige.materialize calls it, so every place that knows prestige items knows recruits), its picture
# is the power's own (ArtFolder.file_stem). Nothing is stored as content and a kept battle (battle_freeze.gd) keeps the
# unit and the power underneath. The item has archetype ARCHETYPE: never offered, takes none of the card's item places
# and stays on its own copy when items spread to every copy.
#
# In battle (Combat._call_recruit) one recruit answers your call: if none has shown up by the Round Start of Round 3,
# one is drawn.
#
# On only when main turns it on (state "recruiting", setting "recruit_elites"; the real game, or a test/tool that sets
# main.recruits_live; sims: `recruit`). state["recruits"] = [{unit, card, name, power}] tells the story of the run.
const Foes = preload("res://src/adventure/foes.gd")
const Fusion = preload("res://src/engine/fusion.gd")

const SEP = "^"              # as Prestige.SEP: lists of items skip ids that hold it
const ITEM_SEP = "@"         # as CardDB.ITEM_SEP
const ARCHETYPE = "recruit"
const COLOR = Color("#8fe0a8")   # the recruit green on the stop preview and the choice page
# By the road's difficulty (Foes.tier_of): the rank's name in the item id (no digits: Prestige.tier_of reads those),
# the lowest tier it is for, what it adds to the captain and how much cheaper it comes.
const RANKS = {
	"recruit": {"tier": 1, "stats": 2, "cost": 1, "rarity": "rare"},
	"recruit_veteran": {"tier": 4, "stats": 3, "cost": 2, "rarity": "epic"},
	"recruit_warlord": {"tier": 10, "stats": 4, "cost": 2, "rarity": "legendary"},
}
# Powers fire on a side, units on themselves: a power's Game Start is the captain's arrival.
const AS_UNIT = {"game_start": "on_summon"}
# Triggers that mean the same on a unit in play as on a power (a power with another one is not carried).
const TRIGGERS = ["game_start", "round_start", "round_end", "ally_summoned", "ally_dies", "ally_kills", "ally_attacks", "ally_blocks",
	"ally_strikes_nexus", "ally_survives_damage", "ally_equipped", "ally_countdown_completes", "ally_forged", "ally_gains_stacks",
	"ally_barrier_breaks", "ally_wins_duel", "spell_cast", "card_played", "card_drawn", "card_created", "card_discarded", "enemy_plays",
	"enemy_dies", "enemy_attacks", "enemy_frostbitten", "enemy_nexus_damaged", "nexus_damaged", "you_heal", "champion_levels_up"]
# What a stop's power text opens with; the captain's card says only the rule.
const LABELS = ["Elite power. ", "Enemy power. ", "Nightmare elite. ", "Hidden trail guard. ", "Miniboss power. ", "Boss power. "]

# An elite that fought without a power of its own teaches its captain this one.
const PLAIN = "base:elite_shield_wall"

# ---------- the item ----------
static func is_recruit(item_id) -> bool:
	var s = str(item_id)
	return s.contains(SEP) and RANKS.has(s.get_slice(SEP, 1)) and not Fusion.is_item(s)

static func is_recruit_card(card_id) -> bool:
	return rank_of(card_id) != ""

# The rank a recruit's card wears ("" for any other card). A recruit fused into another card at the camp still counts.
static func rank_of(card_id) -> String:
	for part in str(card_id).get_slice("~", 0).replace(Fusion.INNER, ITEM_SEP).split(ITEM_SEP):
		if is_recruit(part):
			return part.get_slice(SEP, 1)
	return ""

static func rank_for(tier: int) -> String:
	var out = "recruit"
	for r in RANKS:
		if tier >= int(RANKS[r]["tier"]):
			out = r
	return out

# The power's rule without its label, as the captain's card says it.
static func words(power) -> String:
	var text = str(power.get("text", ""))
	for l in LABELS:
		text = text.trim_prefix(l)
	return text.replace("Game Start:", "When summoned:")

# True when a unit can carry the power: it has abilities and each means the same on a unit.
static func carries(power) -> bool:
	var list = power.get("abilities", [])
	return typeof(list) == TYPE_ARRAY and not list.is_empty() and not power.has("phase") \
		and list.all(func(a): return typeof(a) == TYPE_DICTIONARY and TRIGGERS.has(str(a.get("trigger", ""))))

# The item for "<power id>^<rank>" ({} when it cannot be built).
static func build(db, item_id) -> Dictionary:
	if not is_recruit(item_id):
		return {}
	var pid = str(item_id).get_slice(SEP, 0)
	var power = db.powers.get(pid, {})
	if power.is_empty() or not carries(power):
		return {}
	var rank = RANKS[str(item_id).get_slice(SEP, 1)]
	var abilities = power["abilities"].duplicate(true)
	for a in abilities:
		a["trigger"] = AS_UNIT.get(a["trigger"], a["trigger"])
	return {"id": str(item_id), "name": str(power.get("name", pid)), "rarity": rank["rarity"], "archetype": ARCHETYPE, "weight": 0,
		"applies_to": ["unit"], "power": int(rank["stats"]), "health": int(rank["stats"]), "cost": -int(rank["cost"]), "abilities": abilities,
		"carries": pid,
		"text": "Recruited elite: costs %d less and has +%d|+%d. %s" % [rank["cost"], rank["stats"], rank["stats"], words(power)]}

# What the item does to its card's face (CardDB._apply_item): "Elite Pillar Colossus", with the power's rule under its
# own words.
static func dress(c: Dictionary, item: Dictionary, db) -> void:
	c["name"] = "Elite " + str(c.get("name", "")).trim_prefix("The ")
	var rule = words(db.powers.get(str(item.get("carries", "")), {}))
	c["text"] = rule if str(c.get("text", "")) == "" else "%s %s" % [str(c["text"]), rule]

# ---------- the captain ----------
# The biggest follower of a deck: highest cost, then Power + Health, then the one it holds fewest of ("" when it has none).
static func captain(db, enemy) -> String:
	var count = {}
	var list = enemy.get("cards", db.decks.get(str(enemy.get("deck", "")), {}).get("cards", []))
	if typeof(list) == TYPE_DICTIONARY:
		count = list
	else:
		for id in list:
			count[str(id)] = int(count.get(str(id), 0)) + 1
	var best = ""
	var best_key = []
	for raw in count:
		var id = db.base_of(raw)
		var c = db.cards.get(id, {})
		if c.get("type", "") != "unit" or c.get("champion", false) or c.get("loot", false) or c.get("token", false):
			continue
		var key = [int(c.get("cost", 0)), int(c.get("power", 0)) + int(c.get("health", 0)), -int(count[raw]), id]
		if best == "" or key > best_key:
			best = id
			best_key = key
	return best

# The power the captain carries: the one a grudge foe took from you last, else the foe's own (the first it can carry).
static func power_of(db, n, enemy) -> String:
	var own = []
	if typeof(n.get("grudge")) == TYPE_DICTIONARY:
		own = n["grudge"].get("stolen", []).duplicate()
		own.reverse()
	for pid in own + enemy.get("powers", []):
		if carries(db.powers.get(str(pid), {})):
			return str(pid)
	return PLAIN if carries(db.powers.get(PLAIN, {})) else ""

# ---------- the offer ----------
static func on(run) -> bool:
	return bool(run.state.get("recruiting", false)) and not run.state.has("guided")

# What beating stop n could bring you: {card, unit, name, power}, or {} (not an elite, the feature is off, or its deck
# has no follower or its powers cannot be carried).
static func of_stop(run, n) -> Dictionary:
	if n == null or not on(run) or str(n.get("type", "")) != "elite" or n.get("hunter", false) or n.get("rival", false) or typeof(n.get("enemy")) != TYPE_DICTIONARY:
		return {}
	if str(n.get("reward", {}).get("choose", "")) == "":   # nothing to give up
		return {}
	var db = run.db
	var enemy = run.foes().playable(n["enemy"])
	var unit = captain(db, enemy)
	var pid = power_of(db, n, enemy)
	if unit == "" or pid == "":
		return {}
	var item = pid + SEP + rank_for(Foes.tier_of(run.adventure()))
	var id = db.with_item(unit, item)
	if id == "":
		return {}
	return {"card": id, "unit": unit, "name": str(n.get("name", "")).split(",")[0].strip_edges(), "power": pid}

# After the win's reward opened its choice: the recruit stands beside it (offer "recruit").
static func attach(run, recruit: Dictionary, reward: Dictionary) -> void:
	var offer = run.state.get("offer", {})
	if recruit.is_empty() or run.state["status"] != "reward" or str(offer.get("kind", "")) != str(reward.get("choose", "")) \
			or str(offer.get("pool", "")) != str(reward.get("pool", "")):
		return   # its loot had nothing to give: the page open now is a later one (an Oath)
	offer["recruit"] = recruit

static func offered(run) -> Dictionary:
	var r = run.state.get("offer", {}).get("recruit", {}) if run.state.get("status", "") == "reward" else {}
	if typeof(r) != TYPE_DICTIONARY or r.is_empty() or not run.db.materialize(str(r["card"])):   # (a run saved on this page)
		return {}
	return r

# What the elite says as it joins, by a stable hash.
const LINES = ["You beat us fairly. Now we fight for you.", "I would rather stand beside you than across from you.",
	"My banner is yours, champion.", "Spare my people and my blade is yours.", "Lead, and I will follow.",
	"Finally, someone worth following."]
const CALLS = ["You called? I am here.", "Let me show them what I showed you.", "Now they learn what you learned.", "Step aside. I know this work.",
	"For my new banner!"]

static func line(pool, salt) -> String:
	return pool[str(salt).md5_text().substr(0, 7).hex_to_int() % pool.size()]
