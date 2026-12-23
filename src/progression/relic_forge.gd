extends RefCounted
# The Relic Forge (2026-12-22, Thomas: "bosses drop materials, and you design your own relic by choosing its parts").
# Rules only, no UI (the page is src/ui/forge_screen.gd, the pictures src/ui/forge_art.gd).
#
# A forged relic is built from parts, and its id says which: "forge:<moment>.<rune>.<binding>[.<second rune>]", such as
# "forge:horn.flame.blood". It is never content: build() makes the relic from its id (CardDB.ability_source and sync()
# put it in db.relics), so it is owned, levelled ("+3"), equipped and frozen in battles like every other relic, and a
# change to the tables here reaches every forged relic there is. Lists of relics to give away or browse must skip
# is_forged ids.
#
#   moment   when it works; a vessel (horn, lantern ...). `pace` is how rare the moment is.
#   rune     what it does; a gem with one effect per strength step (0 weakest .. 5).
#   binding  a condition or a price that makes it one step stronger ("plain" has neither).
#   crown    a second, different rune one step weaker; needs a Crown Shard and makes the relic legendary.
# Strength step = the moment's pace + 1 for a binding. A `slow` rune (cards, units, whole-board effects) starts at
# pace 1 and works once a round in a moment that can come `many` times a round.
#
# Boss materials are currencies on the profile (materials(); keys "forge_*"), kept in the run (state "forge_mats") as
# bosses fall and paid at its end, win or lose (Progression.apply_run). The player's own names are in profile["forged"].
const Portents = preload("res://src/adventure/portents.gd")
const Giants = preload("res://src/adventure/giants.gd")

const PREFIX = "forge:"
const STEPS = 6
const NAME_MAX = 28
const TRADE = 2          # this many of one material make 1 of another
const CROWN = "forge_crown"
const COST = {"moment": 4, "rune": 5, "binding": 3, "second": 4}
const MELT_PERCENT = 50
const FINAL_MIN = 4      # materials of a road's last boss before its difficulty
const MID = 2
const SECRET = 3
const EXTRA = 2          # a last boss also drops this many of another material

const MATERIALS = {
	"forge_cinder": {"name": "Cinderstone", "art": "mat_cinder", "colour": "#ff8a4a"},
	"forge_rime": {"name": "Rimeglass", "art": "mat_rime", "colour": "#8fd8ff"},
	"forge_iron": {"name": "Titan Iron", "art": "mat_iron", "colour": "#9fb2cc"},
	"forge_shade": {"name": "Grave Silk", "art": "mat_shade", "colour": "#8fe0b0"},
	"forge_star": {"name": "Starmetal", "art": "mat_star", "colour": "#c0a4ff"},
	"forge_amber": {"name": "Wild Amber", "art": "mat_amber", "colour": "#ffc04a"},
	CROWN: {"name": "Crown Shard", "art": "mat_crown", "colour": "#ffd76a"},
}
const COMMON = ["forge_cinder", "forge_rime", "forge_iron", "forge_shade", "forge_star", "forge_amber"]
# Which material the bosses of a land carry (the lands of assets/region_icons; tests check that none is missing).
const LANDS = {
	"forge_cinder": ["Crimson Reach", "Cinderholt", "Cinderforge", "The Drake Clans", "The Hellbreak"],
	"forge_rime": ["Frostmere", "Varrow Marches", "Veilspire", "The Void War"],
	"forge_iron": ["Iron Dominion", "Gearhaven", "Greywall", "Neon Verge", "The Worldspine"],
	"forge_shade": ["Hollowfen", "Gallowmere", "The Gaslit Veil", "The Gilded Necropolis", "Reign of Torment", "The Forgotten One"],
	"forge_star": ["Starweald", "The Starfall", "Hikari Academy", "Order of the Eternal Light", "The Final Revelation"],
	"forge_amber": ["Thornwild", "Saltspire", "Mirelight Fens", "Thornhollow", "Oakhallow", "The Moonward Isles", "The Ashfall Frontier",
		"The Hollow Carnival"],
}

# Paces come from tools/forge_sim.gd (times a battle: horn, banner, tome 6; trophy 5; hourglass, lantern 5; urn, armlet,
# dagger 3; bulwark 2; diadem, key 1; chalice when a battle goes badly).
# trigger: engine trigger. head: how the text starts ("Round Start:" takes a capital after it, "When ...," does not).
# unit: the event has a living ally, which one-ally runes strengthen instead of your strongest ally.
const MOMENTS = {
	"horn": {"name": "Horn", "label": "When an ally attacks", "trigger": "ally_attacks", "head": "When an ally attacks,", "pace": 0, "many": true, "unit": true, "mat": "forge_cinder"},
	"standard": {"name": "Banner", "label": "When you summon an ally", "trigger": "ally_summoned", "head": "When you summon an ally,", "pace": 0, "many": true, "unit": true, "mat": "forge_amber"},
	"tome": {"name": "Tome", "label": "When you cast a spell", "trigger": "spell_cast", "head": "When you cast a spell,", "pace": 0, "many": true, "mat": "forge_star"},
	"urn": {"name": "Urn", "label": "When an ally dies", "trigger": "ally_dies", "head": "When an ally dies,", "pace": 1, "many": true, "mat": "forge_shade"},
	"trophy": {"name": "Trophy", "label": "When an enemy dies", "trigger": "enemy_dies", "head": "When an enemy dies,", "pace": 0, "many": true, "mat": "forge_cinder"},
	"shield": {"name": "Bulwark", "label": "When an ally blocks", "trigger": "ally_blocks", "head": "When an ally blocks,", "pace": 1, "many": true, "unit": true, "mat": "forge_iron"},
	"armlet": {"name": "Armlet", "label": "When an ally survives damage", "trigger": "ally_survives_damage", "head": "When an ally survives damage,", "pace": 1, "many": true, "unit": true, "mat": "forge_iron"},
	"dagger": {"name": "Dagger", "label": "When you strike the Nexus", "trigger": "ally_strikes_nexus", "head": "When an ally strikes the enemy Nexus,", "pace": 1, "many": true, "unit": true, "mat": "forge_rime"},
	"gauntlet": {"name": "Gauntlet", "label": "When you equip an ally", "trigger": "ally_equipped", "head": "When you equip an ally,", "pace": 1, "many": true, "unit": true, "mat": "forge_iron"},
	"hourglass": {"name": "Hourglass", "label": "Each Round Start", "trigger": "round_start", "head": "Round Start:", "pace": 0, "mat": "forge_star"},
	"lantern": {"name": "Lantern", "label": "Each Round End", "trigger": "round_end", "head": "Round End:", "pace": 0, "mat": "forge_shade"},
	"crown": {"name": "Diadem", "label": "When your champion levels up", "trigger": "champion_levels_up", "head": "When your champion levels up,", "pace": 3, "unit": true, "mat": "forge_star"},
	"chalice": {"name": "Chalice", "label": "When your Nexus first falls to half", "trigger": "nexus_half", "head": "When your Nexus first falls to half health,", "pace": 4, "mat": "forge_rime"},
	"key": {"name": "Key", "label": "Game Start", "trigger": "game_start", "head": "Game Start:", "pace": 3, "mat": "forge_amber"},
}
# `noun`: "Horn of Flame". slow: see above.
const RUNES = {
	"might": {"noun": "Might", "label": "Strengthen one ally", "mat": "forge_iron"},
	"legion": {"noun": "Legions", "label": "Strengthen all allies", "slow": true, "mat": "forge_amber"},
	"flame": {"noun": "Flame", "label": "Burn an enemy", "mat": "forge_cinder"},
	"storm": {"noun": "Storms", "label": "Damage all enemies", "slow": true, "mat": "forge_star"},
	"siege": {"noun": "Siege", "label": "Hit the enemy Nexus", "mat": "forge_cinder"},
	"mending": {"noun": "Mending", "label": "Heal your Nexus", "mat": "forge_amber"},
	"guard": {"noun": "Warding", "label": "Protect your allies", "mat": "forge_iron"},
	"frost": {"noun": "Frost", "label": "Frostbite enemies", "slow": true, "mat": "forge_rime"},
	"insight": {"noun": "Insight", "label": "Draw cards", "slow": true, "mat": "forge_star"},
	"brood": {"noun": "Wisps", "label": "Summon Wisps", "slow": true, "mat": "forge_shade"},
	"spark": {"noun": "Sparks", "label": "Gain mana", "mat": "forge_rime"},
	"haste": {"noun": "Haste", "label": "Cheaper cards", "slow": true, "mat": "forge_amber"},
	"wither": {"noun": "Decay", "label": "Wither enemies", "mat": "forge_shade"},
	"return": {"noun": "Return", "label": "Revive fallen allies", "slow": true, "mat": "forge_shade"},
	"crownsworn": {"noun": "Heroes", "label": "Strengthen champions", "mat": "forge_cinder"},
}
# tail: the sentence it adds. cond: engine conditions. price: Nexus health paid each time, by the moment's pace.
const BINDINGS = {
	"plain": {"adj": "", "label": "No binding", "hint": "It always works", "mat": ""},
	"blood": {"adj": "Blooded", "label": "Blood price", "hint": "It costs Nexus health each time", "mat": "forge_cinder"},
	"patient": {"adj": "Patient", "label": "Slow to wake", "hint": "From Round 4", "tail": "From Round 4.", "mat": "forge_iron",
		"cond": [{"type": "round_at_least", "value": 4}]},
	"swift": {"adj": "Swift", "label": "Quick to fade", "hint": "In Rounds 1 to 3", "tail": "In Rounds 1 to 3.", "mat": "forge_amber",
		"cond": [{"type": "compare", "left": {"round": true}, "op": "<=", "right": 3}]},
	"lone": {"adj": "Lonely", "label": "For the few", "hint": "With 2 or fewer allies", "tail": "Only with 2 or fewer allies.", "mat": "forge_shade",
		"cond": [{"type": "compare", "left": {"count": "allies"}, "op": "<=", "right": 2}]},
	"crowd": {"adj": "Festive", "label": "For the many", "hint": "With 4 or more allies", "tail": "Only with 4 or more allies.", "mat": "forge_amber",
		"cond": [{"type": "compare", "left": {"count": "allies"}, "op": ">=", "right": 4}]},
	"first": {"adj": "Sworn", "label": "Once a round", "hint": "Only the first time each round", "tail": "Once a round.", "mat": "forge_star"},
	"token": {"adj": "Warlord's", "label": "On the attack", "hint": "With the attack token", "tail": "Only with the attack token.", "mat": "forge_iron",
		"cond": [{"type": "compare", "left": {"count": "attack_token"}, "op": ">=", "right": 1}]},
	"champion": {"adj": "Champion's", "label": "After a level-up", "hint": "Once your champion has levelled up", "tail": "After your champion levels up.", "mat": "forge_rime",
		"cond": [{"type": "compare", "left": {"count": "levelups"}, "op": ">=", "right": 1}]},
}
const PRICE = [1, 2, 3, 4, 4]

const NO_ALLIES_YET = "Nobody is on the board yet at Game Start"
# Parts that can't go together, and why (shown on the page).
const NOT_WITH = {
	"key": {"might": NO_ALLIES_YET, "flame": NO_ALLIES_YET, "storm": NO_ALLIES_YET, "frost": NO_ALLIES_YET, "wither": NO_ALLIES_YET,
		"guard": NO_ALLIES_YET, "return": "Nobody has fallen yet at Game Start"},
	"standard": {"brood": "A Wisp would call the next Wisp for ever", "return": "A revived ally would revive the next for ever"},
	"lantern": {"guard": "Barrier fades at Round End", "frost": "Frostbite fades at Round End", "brood": "Wisps fade at Round End"},
}
# The bindings each moment can take besides "plain" and "blood".
const BINDS = {
	"horn": ["patient", "swift", "lone", "crowd", "first", "champion"],
	"standard": ["patient", "swift", "lone", "crowd", "first", "token", "champion"],
	"tome": ["patient", "swift", "lone", "crowd", "first", "token", "champion"],
	"urn": ["patient", "swift", "lone", "crowd", "first", "token", "champion"],
	"trophy": ["patient", "swift", "lone", "crowd", "first", "token", "champion"],
	"shield": ["patient", "swift", "lone", "crowd", "first", "champion"],
	"armlet": ["patient", "swift", "lone", "crowd", "first", "token", "champion"],
	"dagger": ["patient", "swift", "lone", "crowd", "first", "champion"],
	"gauntlet": ["patient", "swift", "lone", "crowd", "token", "champion"],
	"hourglass": ["patient", "swift", "lone", "crowd", "token", "champion"],
	"lantern": ["patient", "swift", "lone", "crowd", "champion"],
	"crown": ["patient", "lone", "crowd"],
	"chalice": ["patient", "lone", "crowd"],
	"key": [],
}

static func is_forged(id) -> bool:
	return str(id).begins_with(PREFIX)

static func make_id(moment, rune, binding = "plain", second = "") -> String:
	return PREFIX + ".".join(PackedStringArray([moment, rune, binding] + ([second] if str(second) != "" else [])))

static func id_of(parts) -> String:
	return make_id(parts["moment"], parts["rune"], parts["binding"], parts["second"])

# The parts an id names: {moment, rune, binding, second}, or {} when it isn't a relic this forge can make.
static func parts_of(id) -> Dictionary:
	if not is_forged(id):
		return {}
	var bits = str(id).trim_prefix(PREFIX).split(".")
	if bits.size() < 3 or bits.size() > 4:
		return {}
	var parts = {"moment": bits[0], "rune": bits[1], "binding": bits[2], "second": bits[3] if bits.size() == 4 else ""}
	return parts if why_not(parts) == "" else {}

# ---------- which parts go together ----------
static func why_not_rune(moment, rune) -> String:
	return str(NOT_WITH.get(moment, {}).get(rune, ""))

static func why_not_binding(moment, runes, binding) -> String:
	if binding == "plain":
		return ""
	if binding == "blood":
		return "It would only pay back what it heals" if runes.has("mending") else ""
	if not BINDS.get(moment, []).has(binding):
		return "It doesn't fit this moment"
	if binding == "first" and slow_here(moment, runes):
		return "It already works once a round"
	return ""

# "" when the four parts make a relic, else the reason they don't.
static func why_not(parts) -> String:
	var m = str(parts.get("moment", ""))
	var r = str(parts.get("rune", ""))
	var b = str(parts.get("binding", ""))
	var s = str(parts.get("second", ""))
	if not MOMENTS.has(m) or not RUNES.has(r) or not BINDINGS.has(b) or (s != "" and not RUNES.has(s)):
		return "Choose every part"
	if s == r:
		return "The second rune must be a different one"
	for rune in runes_of(parts):
		var no = why_not_rune(m, rune)
		if no != "":
			return no
	return why_not_binding(m, runes_of(parts), b)

static func runes_of(parts) -> Array:
	return [parts["rune"]] + ([parts["second"]] if str(parts.get("second", "")) != "" else [])

static func _slow(runes) -> bool:
	return runes.any(func(r): return RUNES[r].get("slow", false))

# A slow rune in a moment that can come many times a round: the whole relic works once a round.
static func slow_here(moment, runes) -> bool:
	return bool(MOMENTS[moment].get("many", false)) and _slow(runes)

static func step_of(parts) -> int:
	var pace = int(MOMENTS[parts["moment"]]["pace"])
	if _slow(runes_of(parts)):
		pace = max(1, pace)
	return min(STEPS - 1, pace + (0 if parts["binding"] == "plain" else 1))

# Every design the forge can make, with or without a second rune (tests; "Surprise me" picks from the parts itself).
static func all_designs(crowned = false) -> Array:
	var out = []
	for m in MOMENTS:
		for r in RUNES:
			for b in BINDINGS:
				for s in (RUNES.keys() if crowned else [""]):
					var parts = {"moment": m, "rune": r, "binding": b, "second": s}
					if why_not(parts) == "":
						out.append(parts)
	return out

# ---------- what a rune does ----------
# [what the text says, effects] of a rune at a strength step. unit: the moment's own ally is there to strengthen.
static func rune_effect(rune, step, unit, at_start = false) -> Array:
	var who = "it" if unit else "your strongest ally"
	var target = "event_unit" if unit else "strongest_ally"
	var s = clamp(int(step), 0, STEPS - 1)
	match rune:
		"might":
			var n = [[1, 0], [1, 1], [2, 1], [3, 3], [5, 5], [7, 7]][s]
			return ["grant %s +%d|+%d" % [who, n[0], n[1]], [_buff(target, n[0], n[1])]]
		"legion":
			var n = [[1, 0], [1, 0], [1, 1], [2, 1], [2, 2], [3, 3]][s]
			if at_start:
				n = [[1, 0], [1, 0], [1, 0], [1, 1], [2, 1], [2, 2]][s]
				var e = _buff("all_allies", n[0], n[1])
				e["everywhere"] = true
				return ["grant your allies +%d|+%d Everywhere" % n, [e]]
			return ["grant all allies +%d|+%d" % n, [_buff("all_allies", n[0], n[1])]]
		"crownsworn":
			var n = [[1, 0], [1, 1], [2, 2], [3, 3], [5, 5], [7, 7]][s]
			var e = _buff("ally_champions", n[0], n[1])
			if at_start:
				e["everywhere"] = true
			return ["grant your champions +%d|+%d%s" % [n[0], n[1], " Everywhere" if at_start else ""], [e]]
		"flame":
			var n = [1, 2, 3, 5, 7, 9][s]
			return ["deal %d to the strongest enemy" % n, [{"op": "damage", "target": "strongest_enemy", "amount": n}]]
		"storm":
			var n = [1, 1, 2, 3, 4, 5][s]
			return ["deal %d to all enemies" % n, [{"op": "damage", "target": "all_enemies", "amount": n}]]
		"siege":
			var n = [1, 2, 3, 6, 9, 12][s]
			return ["deal %d to the enemy Nexus" % n, [{"op": "damage", "target": "enemy_nexus", "amount": n}]]
		"mending":
			var n = [1, 2, 3, 6, 10, 14][s]
			return ["heal your Nexus %d" % n, [{"op": "heal", "target": "own_nexus", "amount": n}]]
		"guard":
			var all = s >= 3
			var n = [1, 0, 2, 0, 2, 4][s]
			var words = "grant %s " % ("all allies" if all else who)
			var fx = []
			if s > 0:
				words += "Barrier this round"
				fx.append({"op": "grant_keyword", "target": "all_allies" if all else target, "keyword": "barrier", "duration": "round"})
			if n > 0:
				words += "%s+0|+%d" % [" and " if s > 0 else "", n]
				fx.append(_buff("all_allies" if all else target, 0, n))
			return [words, fx]
		"frost":
			var all = s >= 3
			var n = [0, 0, 2, 0, 1, 3][s]
			var fx = [{"op": "frostbite", "target": "all_enemies" if all else "strongest_enemy"}]
			if n > 0:
				fx.append({"op": "damage", "target": "all_enemies" if all else "strongest_enemy", "amount": n})
			return ["Frostbite %s%s" % ["all enemies" if all else "the strongest enemy", " and deal %d to %s" % [n, "them" if all else "it"] if n > 0 else ""], fx]
		"insight":
			var n = [1, 1, 1, 2, 3, 4][s]
			var fx = [{"op": "draw", "amount": n}]
			if s == 2:
				fx.append({"op": "reduce_cost", "cards": "newest_hand_card", "amount": 1})
				return ["draw 1 and reduce its cost by 1", fx]
			return ["draw %d" % n, fx]
		"brood":
			var n = [1, 1, 2, 3, 4, 5][s]
			var e = {"op": "summon", "card": "base:wisp"}
			if n > 1:
				e["count"] = n
			return ["summon a Wisp" if n == 1 else "summon %d Wisps" % n, [e]]
		"spark":
			var mana = [1, 2, 3, 0, 3, 0][s]
			var gems = [0, 0, 0, 1, 1, 2][s]
			var words = []
			var fx = []
			if gems > 0:
				words.append("a mana gem" if gems == 1 else "%d mana gems" % gems)
				fx.append({"op": "gain_gem", "amount": gems})
			if mana > 0:
				words.append("%d spell mana" % mana)
				fx.append({"op": "gain_spell_mana", "amount": mana})
			return ["gain " + " and ".join(PackedStringArray(words)), fx]
		"haste":
			if s < 3:
				var n = 1 if s < 2 else 2
				return ["a random card in your hand costs %d less" % n, [{"op": "reduce_cost", "cards": "random_hand_card", "amount": n}]]
			var by = 1 if s < 5 else 2
			var fx = [{"op": "reduce_cost", "cards": "hand", "amount": by}]
			if s == 4:
				fx.push_front({"op": "draw", "amount": 1})
			return [("draw 1, then " if s == 4 else "") + "cards in your hand cost %d less" % by, fx]
		"wither":
			var all = s >= 3
			var n = [1, 1, 2, 1, 2, 3][s]
			return ["give %s Wither %d" % ["all enemies" if all else "the strongest enemy", n],
				[{"op": "add_stacks", "target": "all_enemies" if all else "strongest_enemy", "keyword": "wither", "amount": n}]]
		"return":
			if s < 2:
				return ["revive your last fallen ally as Ephemeral", [{"op": "revive", "count": 1, "ephemeral": true}]]
			var n = [0, 0, 1, 2, 3, 4][s]
			return ["revive your last fallen ally" if n == 1 else "revive your last %d fallen allies" % n, [{"op": "revive", "count": n}]]
	return ["", []]

static func _buff(target, power, health) -> Dictionary:
	return {"op": "buff", "target": target, "power": power, "health": health, "duration": "permanent"}

# ---------- the relic ----------
static func default_name(parts) -> String:
	var runes = runes_of(parts).map(func(r): return RUNES[r]["noun"])
	return ("%s %s of %s" % [BINDINGS[parts["binding"]]["adj"], MOMENTS[parts["moment"]]["name"], " and ".join(PackedStringArray(runes))]).strip_edges()

static func price_of(parts) -> int:
	return PRICE[int(MOMENTS[parts["moment"]]["pace"])] if parts["binding"] == "blood" else 0

# The relic these parts make (a relic entry like the content ones). `parts` must pass why_not.
static func build(parts, own_name = "") -> Dictionary:
	var m = MOMENTS[parts["moment"]]
	var b = BINDINGS[parts["binding"]]
	var step = step_of(parts)
	var at_start = parts["moment"] == "key"
	var words = []
	var effects = []
	var runes = runes_of(parts)
	for i in range(runes.size()):
		var made = rune_effect(runes[i], step - i, m.get("unit", false), at_start)
		words.append(made[0])
		effects.append_array(made[1])
	var ability = {"trigger": m["trigger"], "effects": effects}
	var text = " and ".join(PackedStringArray(words))
	if text.begins_with("Frostbite") or not str(m["head"]).ends_with(":"):
		text = "%s %s." % [m["head"], text]
	else:
		text = "%s %s%s." % [m["head"], text[0].to_upper(), text.substr(1)]
	var once = parts["binding"] == "first" or slow_here(parts["moment"], runes)
	if once:
		ability["restriction"] = {"per_round": 1}
		if parts["binding"] != "first":
			text += " Once a round."
	if b.has("cond"):
		ability["conditions"] = b["cond"].duplicate(true)
	if b.has("tail"):
		text += " " + b["tail"]
	var price = price_of(parts)
	if price > 0:
		# Never the last of your Nexus: with no more than the price left, it sleeps. `price`: levels don't raise it.
		ability["conditions"] = [{"type": "compare", "left": {"nexus": "own"}, "op": ">", "right": price}]
		effects.append({"op": "damage", "target": "own_nexus", "amount": price, "price": true})
		text += " Costs your Nexus %d." % price
	return {"id": id_of(parts),
		"name": own_name if own_name != "" else default_name(parts), "rarity": "legendary" if parts["second"] != "" else "epic",
		"archetype": "forged", "forged": true, "text": text, "abilities": [ability]}

# Puts the forged relic of an id into db.relics (named as it is there already, else by its parts). False: no such design.
static func materialize(db, id) -> bool:
	if db.relics.has(id):
		return true
	var parts = parts_of(id)
	if parts.is_empty():
		return false
	db.relics[id] = build(parts)
	return true

# The profile's forged relics in the db under the player's names. One that is no longer owned stays (a run may still
# carry it) under its plain name; level builds ("+3") are made again when asked for.
static func sync(db, profile):
	for id in db.relics.keys():
		if is_forged(id):
			db.relics.erase(id)
			if not str(id).contains("+"):
				db.relics[id] = build(parts_of(id))
	for id in owned_ids(profile):
		db.relics[id] = build(parts_of(id), own_name(profile, id))

static func owned_ids(profile) -> Array:
	var out = profile.get("relics", {}).keys().filter(func(id): return is_forged(id) and int(profile["relics"][id]) > 0 and not parts_of(id).is_empty())
	out.sort()
	return out

static func own_name(profile, id) -> String:
	var kept = profile.get("forged", {})
	var entry = kept.get(id, {}) if typeof(kept) == TYPE_DICTIONARY else {}
	return clean_name(entry.get("name", "")) if typeof(entry) == TYPE_DICTIONARY else ""

# A name a player typed: one line, trimmed, no BBCode brackets.
static func clean_name(text) -> String:
	var out = ""
	for ch in str(text):
		if ch.unicode_at(0) >= 32 and not "[]{}<>".contains(ch):
			out += ch
	return out.strip_edges().substr(0, NAME_MAX).strip_edges()

static func rename(db, profile, id, text):
	if typeof(profile.get("forged")) != TYPE_DICTIONARY:
		profile["forged"] = {}
	var name = clean_name(text)
	if name == "" or name == default_name(parts_of(id)):
		profile["forged"].erase(id)
	else:
		profile["forged"][id] = {"name": name}
	sync(db, profile)

# ---------- cost, forging, melting ----------
static func cost_of(parts) -> Dictionary:
	var out = {}
	_add(out, MOMENTS[parts["moment"]]["mat"], COST["moment"])
	_add(out, RUNES[parts["rune"]]["mat"], COST["rune"])
	if parts["binding"] != "plain":
		_add(out, BINDINGS[parts["binding"]]["mat"], COST["binding"])
	if str(parts.get("second", "")) != "":
		_add(out, RUNES[parts["second"]]["mat"], COST["second"])
		_add(out, CROWN, 1)
	return out

static func _add(d, key, n):
	d[key] = int(d.get(key, 0)) + int(n)

# "" when the design can be forged now, else why not. prog: a Progression.
static func why_cannot_forge(prog, parts) -> String:
	var no = why_not(parts)
	if no != "":
		return no
	if prog.owned(id_of(parts)) > 0:
		return "You have forged this one already"
	var cost = cost_of(parts)
	for key in cost:
		if prog.currency(key) < cost[key]:
			return "Not enough %s" % MATERIALS[key]["name"]
	return ""

# Pays for the relic and puts it in the collection. Returns its id, or "" when it can't be forged.
static func forge(prog, parts, name = "") -> String:
	if why_cannot_forge(prog, parts) != "":
		return ""
	var cost = cost_of(parts)
	for key in cost:
		_pay(prog, key, cost[key])
	var id = id_of(parts)
	prog.profile["relics"][id] = 1
	rename(prog.db, prog.profile, id, name)
	return id

static func _pay(prog, key, n):
	if not prog.profile.get("sandbox", false):
		prog.add_currency(key, -int(n))

static func melt_value(id) -> Dictionary:
	var parts = parts_of(id)
	var out = {}
	if not parts.is_empty():
		var cost = cost_of(parts)
		for key in cost:
			var n = int(cost[key]) * MELT_PERCENT / 100
			if n > 0:
				out[key] = n
	return out

# Breaks a forged relic up for part of its materials: it leaves every champion that wears it. {} when it isn't yours.
static func melt(prog, id) -> Dictionary:
	if not is_forged(id) or prog.owned(id) <= 0:
		return {}
	var back = melt_value(id)
	for key in back:
		if not prog.profile.get("sandbox", false):
			prog.add_currency(key, back[key])
	prog.profile["relics"].erase(id)
	for table in ["relic_ranks", "forged"]:
		if typeof(prog.profile.get(table)) == TYPE_DICTIONARY:
			prog.profile[table].erase(id)
	for champ in prog.profile.get("loadouts", {}):
		var worn = prog.profile["loadouts"][champ]
		for i in range(worn.size()):
			if str(worn[i]) == id:
				worn[i] = ""
	for champ in prog.profile.get("relic_builds", {}):
		for b in prog.profile["relic_builds"][champ]:
			b["relics"] = b["relics"].map(func(r): return "" if str(r) == id else r)
	sync(prog.db, prog.profile)
	return back

# Turns TRADE of one common material into 1 of another. Returns whether it did.
static func trade(prog, from, to) -> bool:
	if from == to or not COMMON.has(from) or not COMMON.has(to) or prog.currency(from) < TRADE:
		return false
	_pay(prog, from, TRADE)
	if not prog.profile.get("sandbox", false):
		prog.add_currency(to, 1)
	return true

# A relic's name in an old record: a forged one may have been melted since.
static func shown_name(db, id) -> String:
	if db.relics.has(id):
		return str(db.relics[id].get("name", id))
	var parts = parts_of(id)
	return default_name(parts) if not parts.is_empty() else str(id)

# ---------- what bosses drop ----------
# The material of a land; a land nobody lists (a random map's, a new pack's) has one by its name.
static func material_of(region) -> String:
	for key in LANDS:
		if LANDS[key].has(region):
			return key
	return COMMON[_roll(str(region), COMMON.size())]

static func _roll(key, sides) -> int:
	return key.md5_text().substr(0, 7).hex_to_int() % sides

# What the boss at stop `n` of this run carries, {material: amount}; {} for every other stop. The same on every look:
# it depends only on the road and the run's seed. run: an AdventureRun.
static func drop_of(run, n) -> Dictionary:
	if n == null or n.get("type", "") != "boss" or run.state.has("guided"):
		return {}
	var adv = run.adventure()
	var here = str(n.get("music_region", ""))
	var key = material_of(Portents.region_of({"region": here} if here != "" else adv))
	var out = {}
	var last = n.get("next", []).is_empty()
	var nightmare = bool(adv.get("nightmare", false))
	if last or n.get("secret_boss", false):
		_add(out, key, FINAL_MIN + (int(adv.get("difficulty", 1)) + 1) / 2 + max(0, int(run.state.get("prestige", 0))))
		var others = COMMON.filter(func(k): return k != key)
		_add(out, others[_roll("%s|forge|%s" % [run.state.get("seed", 0), n.get("id", "")], others.size())], EXTRA)
	else:
		_add(out, key, MID + (1 if nightmare else 0))
	if n.get("secret_boss", false):
		_add(out, key, SECRET)
	if n.get("secret_boss", false) or (last and nightmare) or not Giants.of_enemy(n.get("enemy")).is_empty():
		_add(out, CROWN, 1)
	return out

# A boss fell: its materials are kept in the run until it ends.
static func after_win(run, n):
	var got = drop_of(run, n)
	if got.is_empty():
		return
	var kept = run.state.get("forge_mats", {})
	for key in got:
		_add(kept, key, got[key])
	run.state["forge_mats"] = kept
	run.state["forge_drop"] = got   # what the last boss gave (the page after the battle says it once)

# The run's materials join the profile (Progression.apply_run). Returns them.
static func pay_run(prog, run_state) -> Dictionary:
	var got = {}
	var kept = run_state.get("forge_mats", {})
	for key in (kept if typeof(kept) == TYPE_DICTIONARY else {}):
		if MATERIALS.has(key) and int(kept[key]) > 0:
			got[key] = int(kept[key])
			prog.add_currency(key, got[key])
	return got

# "5 Cinderstone, 1 Crown Shard"
static func words(amounts) -> String:
	var out = []
	for key in MATERIALS:
		if int(amounts.get(key, 0)) > 0:
			out.append("%d %s" % [int(amounts[key]), MATERIALS[key]["name"]])
	return ", ".join(PackedStringArray(out))

# The materials with their amounts, for tiles and rows: [[key, amount]] in the forge's order.
static func rows(amounts) -> Array:
	return MATERIALS.keys().filter(func(k): return int(amounts.get(k, 0)) > 0).map(func(k): return [k, int(amounts[k])])
