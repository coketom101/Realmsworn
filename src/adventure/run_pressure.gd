extends RefCounted
# Enemy pressure (enemy rules 8, 2026-12-12, Thomas: "go through the gameplay, rate its engagement out of 10 and keep
# working till it reaches that rating"). Measured with tools/engagement_check.py on the game's default settings, your
# Nexus low point in a battle was 89-97% of where you started it at every stage of the game, a boss took you under
# half in 0-4% of fights and max-star runs won 100%: the enemy never bit back, so healers, Regen, revives and route
# choices did not matter. Power fantasy stays (you still win nearly every normal run); enemies grow with you and
# fight smarter, never by weakening your side.
#   ai floor  - elites and bosses play at least Normal AI (they block, trade and push lethal); a boss meeting a run
#               that has outgrown the threat curve plays Hard. The player's own setting still wins when higher, and
#               an enemy with its own ai_level keeps it.
#   overflow  - AdventureRun's threat (enemy stats from the powers you hold) stops growing at its "max". A run past
#               that point (max stars, a long road of powers) used to stomp every fight by round 3. The part of the
#               threat beyond its max (counted on the powers you started with plus an expected share per win, never
#               on the rewards you took) now keeps raising enemy unit/champion stats, effect numbers and Nexus, up to
#               OVER["max"] (Nightmares: NIGHTMARE_OVER; no extra Nexus while a Nightmare's opening ramp holds).
# Nothing here applies to prestige runs (their own enemy table), guided runs, battles saved before rules 8 or the
# Balanced setting (boosted()).

const PRESSURE_TUNING = 8
const AI_ORDER = ["easy", "normal", "hard"]
const ENCOUNTER_AFTER = 2
# overflow x = clamp((powers held - start) / per - max, 0, OVER.max) with the run's threat block; at x the enemy gets
# stats x (1 + stats * x), effects x (1 + effects * x), Nexus x (1 + nexus * x).
# Round 14 (2026-12-12): nexus 0.6 -> 1.0, so max-star runs on 5-star roads no longer end most fights by round 4
# (Crown of Ash, every 4th champion: 4.8 -> 5.1 rounds, more choices a battle; whole roster 94.8% won).
const OVER = {"stats": 0.4, "power": 0.7, "effects": 0.3, "nexus": 1.0, "max": 1.5, "hard_boss": 0.8, "boss_bias": 1.12}
# Power bias by stop type, for every run under rules 8 (after the road's first ENCOUNTER_AFTER wins for encounters):
# enemy units hit harder without lasting longer (Health is untouched), so fights stay short but enemies bite back.
const BIAS = {"encounter": 1.2, "elite": 1.2, "boss": 1.2}
# Plain fights on 3-star roads and harder (engagement round 6): a mid-level run met them with six or more powers and
# won in 4.9 rounds with its Nexus at 93% or better, so the road's many encounters asked little. After the road's
# first wins their enemies start with one more mana gem again (3-star road low point 93% -> 92%, 5-star 86% -> 83%).
# A Power bias of 1.1 and 20% more enemy Nexus were tried first: fights ran 0.2 rounds longer and bit no harder.
# Not in Nightmares (their own growth): there the gem only made fights shorter (4.9 -> 4.6 rounds).
const ROAD_ENCOUNTER = {"from": 3, "gems": 1}
# Nightmares (engagement rounds 5 and 7): past the threat top their enemies grow more Nexus than before (longer
# fights) and their bosses carry a small extra Power bias. Round 5's power 0.5 / nexus 0.6 / boss_bias 1.25 dropped the
# whole roster's max-star Nightmare Ashen Road from 76% to 67% of runs won (every 16th champion had said 78%); these
# numbers give 72% with boss fights 5.7 rounds long.
const NIGHTMARE_OVER = {"stats": 0.1, "power": 0.25, "effects": 0.1, "nexus": 0.45, "max": 1.5, "hard_boss": 0.6, "boss_bias": 1.25}

# Engagement round 26 (enemy rules 14): past the threat top, max-star fights ended in 5.0 rounds on the 5-star road
# and 4.6 in Nightmares (target 5-8): the enemy Nexus there grows faster with overflow (LONGER_NEXUS replaces the
# table's "nexus"), and Nightmare encounter/elite Power bias eases a little (NIGHTMARE_LEAD_BIAS_V14) so longer fights
# don't simply cost more runs.
const LONG_TUNING = 14
const LONGER_NEXUS = {"normal": 1.5, "nightmare": 1.3}
static func over_nexus(run, t) -> float:
	if run.enemy_tuning() < LONG_TUNING:
		return float(t["nexus"])
	return float(LONGER_NEXUS["nightmare" if run.adventure().get("nightmare", false) else "normal"])

static func applies(run) -> bool:
	return run.enemy_tuning() >= PRESSURE_TUNING and run.prestige_tier() <= 0 and not run.state.has("guided") and boosted(run)

# Pressure answers the player's boosted power (Power Fantasy and above). The Balanced setting (and any custom choice
# whose Champions dial is below Power Fantasy, or the classic Normal level) is tuned for close fights on its own
# (tools/balance_loop.py), so it is left as it is: under it, pressure dropped max-star normal runs from 83% to 10%.
const BOOSTED_STEPS = ["power_fantasy", "heroic", "mythic"]
static func boosted(run) -> bool:
	var cmb = run.state.get("combat", {})
	var dials = cmb.get("power_dials", {} if cmb.has("power_fantasy") else run.state.get("power_dials", {}))
	if typeof(dials) == TYPE_DICTIONARY and not dials.is_empty():
		return str(dials.get("steps", {}).get("base:dial_champions", "")) in BOOSTED_STEPS
	var level = str(cmb.get("power_fantasy", run.state.get("power_fantasy", "")))
	return level != "" and level != "base:power_normal"

static func table(run) -> Dictionary:
	return NIGHTMARE_OVER if run.adventure().get("nightmare", false) else OVER

# How far the run is past the top of the threat curve (0 = not past it).
static func overflow(run) -> float:
	var sfp = run.enemy_scaling().get("stats_from_powers", null)
	if sfp == null or float(sfp["per"]) <= 0.0:
		return 0.0
	var raw = (counted_powers(run) - float(sfp["start"])) / float(sfp["per"])
	return clamp(raw - max(0.0, float(sfp["max"])), 0.0, float(table(run)["max"]))

# The powers the enemy grows on: the ones the run started with plus every power reward offered since, taken or
# skipped (stats "power_offers"; shop powers never count). With the powers really held, every reward taken grew the
# enemy: under rules 8 max-star runs that skipped every reward won 100% and runs that took them 92% (engagement
# round 2). AdventureRun's own threat and Nexus growth count the same way while pressure applies; otherwise (Balanced,
# old saves without start_powers) the powers held, as before.
static func counted_powers(run) -> float:
	if not applies(run) or not run.state.has("start_powers"):
		return float(run.state.get("powers", []).size()) - balanced_star_discount(run)
	return float(run.state["start_powers"]) + float(run.state.get("stats", {}).get("power_offers", 0))

# Enemy rules 17 (18 Dec 2026, Thomas's "stars make you weaker on Balanced"): on Balanced (player power below Power
# Fantasy) a star power is dialled down (effects x0.6, asleep until Round 3) but counted as a whole power held, so
# each one grew the enemy's Nexus and threat by more than it gave: the whole roster won 75% of Balanced Ashen Road
# runs with no stars, 64% with one, 56% with three (tools/balance_sweep.py, every 2nd champion, level 30). Now the
# n-th star power counts BALANCED_STAR_WEIGHTS[n] of a power there (the last weight for any beyond): the first stars
# add little threat, so each one is a clear gain, and the later ones more, so max-star fights stay real.
const BALANCED_STARS_TUNING = 17
const BALANCED_STAR_WEIGHTS = [0.15, 0.15, 0.15, 0.25, 0.25, 0.4]
static func balanced_star_discount(run) -> float:
	if run.enemy_tuning() < BALANCED_STARS_TUNING or boosted(run) or run.prestige_tier() > 0:
		return 0.0
	var stars = 0
	for id in run.state.get("powers", []):
		if run.db.power_kind(id) == "star":
			stars += 1
	var off = 0.0
	for i in range(stars):
		off += 1.0 - float(BALANCED_STAR_WEIGHTS[min(i, BALANCED_STAR_WEIGHTS.size() - 1)])
	return off

# Engagement round 24 (enemy rules 12): the enemy Nexus used to grow by 6% for every support champion you held and
# 2% for every card item in your deck, so taking a support, an item or a card that came with items made the rest of
# the road harder, and a sim that skipped every reward won more runs (2-star road 98.6% vs 93.1%). Now the growth
# from those comes with your wins instead, at the pace a run that takes them gathers them (supports and items gained
# per win, measured over 72 runs per road), plus what you started with. Taking a reward never raises the enemy.
const HELD_TUNING = 12
# ... and in the same round "draw a champion" effects (Champion's Call at level 15) pick your own champion before a
# support (Combat "lead"): runs that took a support drew theirs more often, so 3-star road bosses left you at 77% of
# your Nexus (71% before) and Nightmare bosses at 76.5% (72%). To keep that bite, bosses on 3- and 4-star roads take
# the 2-star road's extra gem (LEAD_BOSS_ROADS) and Nightmare bosses one more (LEAD_NIGHTMARE_BOSS_GEMS).
const LEAD_BOSS_ROADS = [2, 3, 4]
const LEAD_NIGHTMARE_BOSS_GEMS = 1
# Plain fights and elites on 3- and 4-star roads cost you 1.6 / 3.0 Nexus (2.6 / 4.8 before) with the same enemy Nexus:
# their enemy units hit harder (LEAD_BIAS on top of the stop's Power bias; Health untouched, so fights stay short).
const LEAD_BIAS = 1.6
const LEAD_ELITE_GEMS = 1
# Engagement round 25 (enemy rules 13): with your champion drawn first, the whole roster won 80.8% of max-star
# Nightmare Ashen Road runs (72.5% before round 24). Once the Nightmare's opening ramp is over its enemies hit harder.
const NIGHTMARE_LEAD_TUNING = 13
const NIGHTMARE_LEAD_BIAS = {"encounter": 1.3, "elite": 1.3, "boss": 1.15}
const NIGHTMARE_LEAD_BIAS_V14 = {"encounter": 1.2, "elite": 1.2, "boss": 1.15}
static func nightmare_lead(run) -> bool:
	return run.enemy_tuning() >= NIGHTMARE_LEAD_TUNING and run.adventure().get("nightmare", false) and not ramping(run)

# From enemy rules 14 (round 26) 5-star roads and harder too: the whole roster won 97.2% of max-star Crown of Ash
# runs (94.8% before round 24) with bosses costing 4.7 Nexus.
static func lead_road(run) -> bool:
	if run.adventure().get("nightmare", false) or run.enemy_tuning() < HELD_TUNING:
		return false
	var d = int(run.adventure().get("difficulty", 1))
	return d in [3, 4] or (d >= 5 and run.enemy_tuning() >= LONG_TUNING)
const SUPPORTS_PER_WIN = 0.16
const ITEMS_PER_WIN = [2.4, 2.4, 2.5, 2.6, 3.5, 4.5]   # by road difficulty (1-5, more = 5)
const NIGHTMARE_ITEMS_PER_WIN = 3.8

# The enemy Nexus growth (percent) from support champions and card items, or -1 for the old count of those held.
static func held_percent(run, sc) -> float:
	if run.enemy_tuning() < HELD_TUNING or not applies(run) or not run.state.has("start_items"):
		return -1.0
	var wins = float(run.state.get("stats", {}).get("wins", 0))
	var adv = run.adventure()
	var per_win = NIGHTMARE_ITEMS_PER_WIN if adv.get("nightmare", false) \
		else float(ITEMS_PER_WIN[clamp(int(adv.get("difficulty", 1)), 0, ITEMS_PER_WIN.size() - 1)])
	var supports = float(run.state.get("start_supports", 0)) + SUPPORTS_PER_WIN * wins
	var items = float(run.state["start_items"]) + per_win * wins
	return float(sc["per_support"]) * supports + float(sc["per_item"]) * items

# Plain fights (engagement round 3): with harder-hitting units alone they still cost you about 5-8% of your Nexus
# (even enemy Power x3 moved them only a few points): the enemy came out too slowly to threaten. After the road's
# first ENCOUNTER_AFTER wins an encounter's enemy starts with ENCOUNTER_GEMS more mana gems, one more again for a run
# past the threat top (overflow ENCOUNTER_GEMS_OVER and up), so damage carries along the road and healers, Regen and
# the safer route are worth something.
const ENCOUNTER_GEMS = 1
# Bosses of runs still under the threat top (engagement round 5): the 2-star road's boss fights ran 8.7 rounds and
# your Nexus never fell below 90%: the boss came out too slowly to threaten (Power bias alone moved it little). They
# start with BOSS_GEMS more mana gems; runs past the top get Hard AI and overflow instead.
const BOSS_GEMS = 1
# Engagement round 17: bosses on the 2-star road still left you at 84% of your Nexus (target 80 or less) and the road
# won every probe run (a Power bias of 1.15 on top moved neither); its final and mid bosses start with one more gem.
const TWO_STAR_BOSS_GEMS = 1
# Engagement round 18: Nightmare bosses left max-star runs at 76% of their Nexus (target 70 or less) with only 19% of
# boss fights going under half; once the Nightmare's opening ramp is over they start with one more gem, and
# NIGHTMARE_OVER boss_bias goes 1.1 -> 1.25. Probe boss low 76 -> 72%, under half 19 -> 24%; whole roster (287) 72.5%
# of Nightmare Ashen Road runs won (71.8% before).
const NIGHTMARE_BOSS_GEMS = 1
const BOSS_GEMS_BELOW = 0.5
# ... from 2-star roads on: on the 1-star road (a new player's first) the extra gem dropped runs won from 88% to 79%.
const BOSS_GEMS_FROM = 2
const ENCOUNTER_GEMS_OVER = 0.5
# Elites (engagement round 11, route choices): a 3-star mid run that took every elite lost 2.2 Nexus there, the same
# as a plain fight (which gets gems from its second win, elites got none), and each elite's power offer grew the enemy
# for the rest of the road, so the elite route won fewer runs (94%) than the safe one (100%) for no bite. Now an elite
# on a 3-star road or harder starts with ELITE_GEMS more gems and hits harder (ELITE_BIAS) and its power offer is the spoils of that
# fight: it counts half toward the enemy's growth (AdventureRun.choose_reward, elite_offer_count).
const ELITE_GEMS = 2
const ELITE_BIAS = 1.35
const ELITE_FROM = 3
# 2-star road elites (engagement round 20): a third of their decks hold no card round 1's single mana can play, so
# about half of them did nothing in round 1 and the hard fight of the stretch opened on an empty table. One more gem
# (two mana in round 1), with the round-1 play swap (RunPacing.enemy_open_play), gives them an opening move.
const TWO_STAR_ELITE_GEMS = 1
const TWO_STAR_ELITE_BIAS = 1.0
# How much an elite's power offer counts toward the enemy's growth (1.0 = like any other offer). Not counting it at all
# softened every road's bosses (the usual route takes some elites: boss low point mid 72% -> 77%, late 77% -> 78%);
# half keeps the elite route's easier boss with less of that, and normal-road bosses carry OVER boss_bias 1.12 (the
# safe route meets a harder boss: route choices cost something both ways). Nightmares count it fully (tuned over the whole roster).
const ELITE_SPOILS_COUNT = 0.5
static func elite_offer_count(run) -> float:
	return ELITE_SPOILS_COUNT if applies(run) and not run.adventure().get("nightmare", false) else 1.0

# Elites on 3-star roads and harder (not Nightmares, which grow on their own) get ELITE_GEMS and ELITE_BIAS. On the
# 2-star road elites already cost a level-8 champion 6.4 Nexus (9.1 with the extras, and twice the elite losses).
static func hard_elite(run) -> bool:
	return float(run.adventure().get("difficulty", 1)) >= ELITE_FROM and not run.adventure().get("nightmare", false)

static func encounter_gems(run, node_type: String, x: float) -> int:
	if node_type == "elite":
		if hard_elite(run):
			return ELITE_GEMS + (LEAD_ELITE_GEMS if lead_road(run) else 0)
		var two_star_elite = int(run.adventure().get("difficulty", 1)) == 2 and not run.adventure().get("nightmare", false)
		return TWO_STAR_ELITE_GEMS if two_star_elite else 0
	if node_type == "boss":
		var hard_road = float(run.adventure().get("difficulty", 1)) >= BOSS_GEMS_FROM
		var two_star = int(run.adventure().get("difficulty", 1)) == 2 and not run.adventure().get("nightmare", false)
		if run.enemy_tuning() >= HELD_TUNING and not run.adventure().get("nightmare", false):   # round 24: 3- and 4-star roads too
			two_star = int(run.adventure().get("difficulty", 1)) in LEAD_BOSS_ROADS
		if run.adventure().get("nightmare", false) and not ramping(run):
			return NIGHTMARE_BOSS_GEMS + (LEAD_NIGHTMARE_BOSS_GEMS if run.enemy_tuning() >= HELD_TUNING else 0)
		return (BOSS_GEMS + (TWO_STAR_BOSS_GEMS if two_star else 0)) if hard_road and x < BOSS_GEMS_BELOW else 0
	if node_type != "encounter" or int(run.state.get("stats", {}).get("wins", 0)) < ENCOUNTER_AFTER or first_road(run):
		return 0
	return ENCOUNTER_GEMS + (1 if x >= ENCOUNTER_GEMS_OVER else 0)

# The lowest AI level an enemy at a stop of this type plays at ("" = no floor).
# A new player's first roads (difficulty under FIRST_ROAD_BELOW, engagement round 8): plain fights there keep the
# player's AI level and get no extra gems (the Power bias stays). A level-1 champion has no revive, so second wind
# never helps: over the whole roster the 1-star road fell from 99% of runs won to 77%, nearly all lost in plain fights.
const FIRST_ROAD_BELOW = 2
# Engagement round 28 (enemy rules 15, onboarding): on a new player's first road a level-1 deck needed 7.5 rounds for
# a boss and 8.8 for an elite (37% / 49% of them 8+ rounds), so the first hour dragged. Their enemies there have less
# Nexus (FIRST_ROAD_NEXUS) and hit a little harder (FIRST_ROAD_BIAS), so the danger stays.
const QUICK_TUNING = 15
const FIRST_ROAD_NEXUS = {"boss": 0.8, "elite": 0.8}
const FIRST_ROAD_BIAS = {"boss": 1.1, "elite": 1.25}
static func first_road(run) -> bool:
	return float(run.adventure().get("difficulty", 1)) < FIRST_ROAD_BELOW and not run.adventure().get("nightmare", false)

# Plain fights on 2-star roads and harder (engagement round 19): until the run is past the threat top (where
# overflow already grows them), encounters after the road's first wins play Hard AI. Whole roster, one run each:
# Undercity (3 stars, level 15) fights 4.7 -> 5.0 rounds, 95.1 -> 94.8% won; Frostmere (2 stars, level 8) 5.5 -> 5.8
# rounds, 97.6 -> 96.5% won; probe choices a battle 8.1 -> 8.8 and 6.5 -> 6.9. More Nexus, Power or gems had only made
# these fights longer or shorter without biting (rounds 6 and 14). Past the threat top (5-star road, max stars) Hard
# encounters took 5 more probe runs of 72 and fights no longer, so they stay Normal there; Nightmares grow their own way.
# Engagement round 29 (decisions): late shops held about 7 wares and a 5-star run walked in with ~146 gold, so it
# bought everything in 1 shop of 4 (3-star roads 1 in 9) and the shop asked nothing. On 3-star roads and harder each
# shop also shows a SHOWPIECE: an epic-or-better power at SHOWPIECE_PRICE x the road's epic price. Buy it and you
# skip most of the rest; the enemy grows as for a power reward (SHOWPIECE_COUNTS), so it is a choice, not free power.
const SHOWPIECE_FROM = 3
const SHOWPIECE_PRICE = 1.5
const SHOWPIECE_COUNTS = 0.5
static func showpiece(run) -> bool:
	return applies(run) and float(run.adventure().get("difficulty", 1)) >= SHOWPIECE_FROM

# Healers that train (engagement round 32, AdventureRun.train): only for boosted player power, where in-battle
# healing left you at full Nexus at most healers; Balanced runs carry their damage and keep the plain healer.
static func healer_train(run) -> bool:
	return applies(run)

const ENCOUNTER_HARD_BELOW = 0.5
const ENCOUNTER_HARD_FROM = 2
static func ai_floor(run, node_type: String) -> String:
	if node_type == "boss":
		return "hard" if overflow(run) >= float(table(run)["hard_boss"]) else "normal"
	if node_type == "elite":
		return "normal"
	# encounters: Normal once you have won ENCOUNTER_AFTER battles (the road's first fights stay gentle)
	if first_road(run):
		return ""
	if int(run.state.get("stats", {}).get("wins", 0)) < ENCOUNTER_AFTER:
		return ""
	var hard_road = float(run.adventure().get("difficulty", 1)) >= ENCOUNTER_HARD_FROM and not run.adventure().get("nightmare", false)
	return "hard" if hard_road and overflow(run) < ENCOUNTER_HARD_BELOW else "normal"

# Adds the pressure to an enemy block built by AdventureRun.encounter_config (node_type: the stop's type; an event's
# own fight counts as an encounter).
static func apply(run, enemy: Dictionary, node_type: String):
	if not applies(run) or second_wind(run):
		return
	if run.enemy_tuning() >= QUICK_TUNING and first_road(run) and FIRST_ROAD_NEXUS.has(node_type):
		enemy["nexus"] = max(1, int(round(float(enemy["nexus"]) * float(FIRST_ROAD_NEXUS[node_type]))))
	var floor_level = ai_floor(run, node_type)
	if floor_level != "" and not enemy.has("ai_level"):
		enemy["ai_floor"] = floor_level
	var x = overflow(run)
	var gems = encounter_gems(run, node_type, x)
	if gems > 0:
		enemy["gems"] = min(10, int(enemy.get("gems", 1)) + gems)
	var bias = float(BIAS.get(node_type, 1.0))
	if node_type == "elite" and hard_elite(run):
		bias = ELITE_BIAS
	elif node_type == "elite" and encounter_gems(run, node_type, x) > 0:
		bias = TWO_STAR_ELITE_BIAS
	if node_type == "boss":
		bias *= float(table(run).get("boss_bias", 1.0))
	if node_type == "encounter" and int(run.state.get("stats", {}).get("wins", 0)) < ENCOUNTER_AFTER:
		bias = 1.0
	elif node_type == "encounter" and float(run.adventure().get("difficulty", 1)) >= ROAD_ENCOUNTER["from"] \
			and not run.adventure().get("nightmare", false):
		enemy["gems"] = min(10, int(enemy.get("gems", 1)) + int(ROAD_ENCOUNTER["gems"]))
	if run.enemy_tuning() >= QUICK_TUNING and first_road(run) and FIRST_ROAD_BIAS.has(node_type):
		bias *= float(FIRST_ROAD_BIAS[node_type])
	if node_type in ["encounter", "elite"] and bias > 1.0 and lead_road(run):
		bias *= LEAD_BIAS
	elif node_type in ["encounter", "elite", "boss"] and nightmare_lead(run):
		bias *= float((NIGHTMARE_LEAD_BIAS_V14 if run.enemy_tuning() >= LONG_TUNING else NIGHTMARE_LEAD_BIAS)[node_type])
	if trial_bites(run):
		enemy["gems"] = min(10, int(enemy.get("gems", 1)) + int(TRIAL["gems"]))
		bias *= float(TRIAL["bias"])
	if x <= 0.0 and bias == 1.0:
		return
	var t = table(run)
	var pm = enemy.get("power_mult", {"unit_stats": 1.0, "champion_stats": 1.0, "effects": 1.0}).duplicate()
	pm["unit_power"] = float(pm.get("unit_power", 1.0)) * bias
	if x <= 0.0:
		enemy["power_mult"] = pm
		return
	var st = 1.0 + float(t["stats"]) * x
	pm["unit_stats"] = float(pm.get("unit_stats", 1.0)) * st
	pm["champion_stats"] = float(pm.get("champion_stats", 1.0)) * st
	pm["effects"] = float(pm.get("effects", 1.0)) * (1.0 + float(t["effects"]) * x)
	pm["unit_power"] = float(pm.get("unit_power", 1.0)) * (1.0 + float(t["power"]) * x)
	enemy["power_mult"] = pm
	if not ramping(run):
		enemy["nexus"] = max(1, int(round(float(enemy["nexus"]) * (1.0 + over_nexus(run, t) * x))))

# Battle trials (engagement round 21, enemy rules 11): a trial added one enemy power for its gold, and taking every
# trial won as many runs as taking none or more (the gold bought power), so the choice cost nothing. A trial's enemy
# now also starts with TRIAL gems and Power bias.
const TRIAL = {"gems": 1, "bias": 1.15}
const TRIAL_TUNING = 11
static func trial_bites(run) -> bool:
	return run.enemy_tuning() >= TRIAL_TUNING and run.trial_taken(run.current_node()) \
		and typeof(run.state.get("fight")) != TYPE_DICTIONARY

# Second wind (engagement round 4): a battle you lost and retry with a revive is fought without this pressure (no AI
# floor, Power bias, overflow or extra gems; the road's own threat and Nexus growth stay). Pressure bit the weaker
# champions hardest: on the 3-star road the ten weakest won 46% of runs under it (95% before), nearly all lost at the
# final boss. The first try keeps the bite, a loss still costs the revive, but it no longer ends the run.
# The retry also starts from at least this share of your Nexus (a revive used to keep the Nexus you lost with, which
# after a pressured road often left too little for the retry to matter).
const SECOND_WIND_NEXUS = 0.5
static func second_wind(run) -> bool:
	var at = str(run.state.get("node", ""))
	return at != "" and str(run.state.get("second_wind", "")) == at

# A Nightmare's opening ramp (enemy rules 5) still holds back the enemy Nexus growth: the first battles are fought with
# the bare starting deck, so the overflow adds no Nexus there either (stats and Power still apply).
static func ramping(run) -> bool:
	var sc = run.enemy_scaling()
	if not sc.has("ramp_start"):
		return false
	var wins = int(run.state.get("stats", {}).get("wins", 0))
	return float(sc["ramp_start"]) + float(sc.get("ramp_per_win", 0)) * wins < float(sc["max"])

# The AI level to play an enemy at: its own ai_level, else the player's level raised to the stop's floor.
static func level_with_floor(level: String, enemy_cfg) -> String:
	if typeof(enemy_cfg) != TYPE_DICTIONARY or enemy_cfg.has("ai_level") or not enemy_cfg.has("ai_floor"):
		return level
	var f = str(enemy_cfg["ai_floor"])
	return f if AI_ORDER.find(f) > AI_ORDER.find(level) else level
