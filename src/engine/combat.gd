extends RefCounted
# Deterministic combat engine with no UI dependencies.
# State changes only through apply(action). Units and landmarks are plain Dictionaries.
const Rng = preload("res://src/engine/rng.gd")
const Effects = preload("res://src/engine/effects.gd")
const Heroics = preload("res://src/engine/heroics.gd")
const TeamUlt = preload("res://src/engine/team_ult.gd")
const SmallLands = preload("res://src/engine/small_lands.gd")
const LastStand = preload("res://src/engine/last_stand.gd")
const BossGuard = preload("res://src/engine/boss_guard.gd")
const Giant = preload("res://src/engine/giant.gd")
const Timing = preload("res://src/engine/timing.gd")
const Battlefield = preload("res://src/engine/battlefield.gd")
const Monster = preload("res://src/engine/monster.gd")
const BattleTale = preload("res://src/engine/battle_tale.gd")
const GoalWatch = preload("res://src/engine/goal_watch.gd")
const Mission = preload("res://src/engine/mission.gd")
const EnemyPlans = preload("res://src/engine/enemy_plans.gd")
const TurnTide = preload("res://src/engine/turn_tide.gd")
const PowerFantasy = preload("res://src/engine/power_fantasy.gd")
const PowerDials = preload("res://src/engine/power_dials.gd")
const Recruits = preload("res://src/adventure/recruits.gd")
const ItemRarity = preload("res://src/engine/item_rarity.gd")
const RelicRanks = preload("res://src/progression/relic_ranks.gd")
const MAX_BOARD = 6
const MAX_HAND = 10
const MAX_GEMS = 10
const MAX_SPELL_MANA = 3
const SPELL_MANA_TYPES = ["spell", "equipment"]
const DEEP_THRESHOLD = 15
const MAX_FORMS = 6
const MAX_TARGET_COMBOS = 36  # legal_actions lists at most this many multi-target plays per card

var db
var rng
var players = []
var round_num = 0
var priority = 0
var phase = "mulligan"  # mulligan, main, block, combat_response, over
var winner = -1         # 0, 1, or 2 for a draw
var attacks = []        # [{attacker: uid, blocker: uid or -1, was_blocked: bool}]
var attacking_player = -1
var stack = []          # [{player, card, target}]
var passes = 0
var next_uid = 1
var events = []         # pending triggered abilities
var history = []        # applied actions, for replay
var log_lines = []
var first_attacker = 0  # who has the attack token in round 1 (0 you, 1 the enemy); it alternates after
var fx = []              # what happened, for the UI's animations: {t: play|cast|strike, ...}; not game state
var tale = null         # what the battle's story needs (battle_tale.gd), for the run's end page; null on look-ahead copies
var aim = null          # what the run's personal goal counts (goal_watch.gd); null without one and on look-ahead copies
var error = ""
var max_effect_steps = 2500   # triggers one move may set off; what is left of a longer chain fades away
var chains_cut = 0            # how often that happened (tools report it: a card that never stops is a content bug)
var _resolving = false
var sandbox = false      # allows "sandbox" actions (testing tools); set from the battle config
# Pending choices (Foresee, Conjure): [{player, kind, options, then: [{effects, ctx}], resume, open}].
# While one is pending only its player may act, with a "choose" action.
var choices = []
const CONJURE_OPTIONS = 3
const GLOOM_NEXUS = 10
const EVOLVE_KEYWORDS = 6
const EVOLVE_KEYWORDS_NEW = 5   # KW_RULES: the Evolve unit's own keywords count too
const BLOCK_NEEDS = 3         # Fearsome (Power) and Brash (Health): what a blocker needs...
const BLOCK_NEEDS_NEW = 4       # ...under KW_RULES
const LEGACY_CAP = 10    # Legacy remembers at most this much extra Power and Health per card
const VOLLEY_CARD = "base:volley_blade"
# Rules version. Battles are rebuilt from their seed and moves (resume, undo, match replays), so a battle keeps
# the rules it started with: config "rules" (missing = 1, the rules before versioning). Raise RULES when a rule
# change would make old saved moves replay differently, and gate the new behaviour with rules_at_least(n).
# Rules 2 (overhaul, 2026-12-06): one champion of each kind on a board; extra copies in hand become its champion spell.
# Rules 3 (2026-12-06): combat tricks go back and forth (after spells resolve in a fight both sides may answer again;
# the fight starts when both pass in a row), a copied spell keeps every target it was cast on, and a Nexus at 0 ends
# the game at once, between two triggers of the same chain.
# Rules 4 = KW_RULES (keyword buffs, 2026-12-06): stronger engine keywords (Challenger strikes its pick first, Fearsome/Brash 4,
# Overwhelm +1 to the Nexus, Fated every time, Hallowed for good, Lurk in the deck too, Gloom at half Nexus, Augment
# +1|+1, Evolve counts itself at 5, Attune 2, Regeneration grows, Fury +2|+2, Formidable grows, Vulnerable takes +1)
# and the keyword abilities in keywords.json (a keyword's "abilities_before" keeps the old ones for older battles).
# Rules 5 (2.6 playtest, Thomas, 2026-12-09): one champion of each KIND in play (CardDB.champion_kind: all its forms,
# masks and stances), checked when anything enters the board, not only when it is played; while it is in play every
# other copy in hand AND deck stands in as its champion spell, and they come back as the champion (in the form it last
# had in play, so levelled) once it leaves play (_one_in_play).
# Rules 6 (2026-12-10, Thomas: fix the design-space champions): Reprise never brings back a spell that Reprises (a
# free copy of One More Time used to draw the whole deck), and Spillover plays a copy, leaving the deck card in place.
# Rules 7 (2026-12-10, Thomas: smooth first fights): a side config "spare_deck": n (AdventureRun gives your side 10 in
# every adventure battle) refills the deck once with n cards of the starting deck the first time it runs dry, like
# the Balanced dial's deck_refill (the larger of the two counts). A battle saved under rules 6 replays without it.
# Rules 8 (2026-12-24): a deck holds at most CHIME_ROOM Chimes. With six stars Celandine's grew into the thousands, and
# ringing them all ran into the limit on one move's triggers, which stopped the battle for good.
# Rules 9 (2026-12-27, Thomas: keep the players' decks topped up at all times, the enemies still run out): a side config
# "top_up": n (AdventureRun and LairRun give your side one) fills an empty deck up with n cards of the starting deck
# every time, not once, so that side never loses by running out of cards (never_dry, _top_up).
const RULES = 9
const KW_RULES = 4
const ONE_RULES = 5
const SPILL_RULES = 6
const SPARE_RULES = 7
const CHIME_RULES = 8
const CHIME_ROOM = 200
const TOP_UP_RULES = 9
const TOP_UPS_A_ROUND = 3   # an endless deck fills up at most this often a round, so a chain of draws still ends
var rules = RULES
const CHAMPION_ECHO = "base:champion_echo"   # what a spare copy becomes when its champion has no champion spell yet
const REFLECTION_CARD = "base:reflection"   # Reflect: the copy a unit casts onto the enemy's board
const DIN_WAKE = 20      # Din: the sleeping Wyrm wakes when the Din reaches this
const WYRM_BITE = 6      # ...and deals this much to the Nexus of the player whose card woke it
const GAMBIT_CALLS = ["base:call_attack", "base:call_spell", "base:call_unit", "base:call_quiet"]
var din = -1   # the shared Din meter (Wenna); -1 while the Wyrm has not stirred this battle
var season = -1   # the Wheel of seasons (Almer): -1 until started, then 0 Spring, 1 Summer, 2 Autumn, 3 Winter
const SEASONS = ["Spring", "Summer", "Autumn", "Winter"]
# Puzzles (src/content/puzzles.gd, config "round_limit"): when Round End of this round passes with no winner, the
# enemy wins (0 = no limit). A side with "draw_safe" draws nothing from an empty deck instead of losing, and a side
# with "hand_exact" starts with exactly its "hand" (no opening draw up to 4).
var round_limit = 0
# Golden foes (src/adventure/gilded.gd, config "flee_round"): when Round End of this round passes with no winner, the
# enemy flees. The battle ends with you as the winner (the run goes on) and `fled` true (no golden reward). 0 = never.
var flee_round = 0
var fled = false
var stand_side = -1   # the side fighting its last stand's final round (src/engine/last_stand.gd), -1 = nobody
var field = {}   # a living battlefield: lanes that burn, freeze or flood (src/engine/battlefield.gd); {} = plain ground
var mission = {}   # a battle with a mission (src/engine/mission.gd, config "mission"); {} = none
var monster = {}   # a wild monster that attacks both sides (src/engine/monster.gd); {} = none
var regalia = -1   # the Regalia (Aurenne): the player holding the crown, -1 while nobody has claimed it this battle
var _timed = {}   # the pair striking now had a well-timed tap, in battles from before 25 Dec 2026 (timing.gd); only set inside _resolve_combat
var _round_starting = false   # true while Round Start runs (a Volley then does not start a free attack)

func _init(card_db, seed_value = 1):
	db = card_db
	rng = Rng.new(seed_value)

# A side config "lead": [champion card ids] names the champions the deck is built around (an adventure's champion and
# its duo partner, AdventureRun.lead_cards). Effects that draw "a champion" draw one of those first, so support
# champions in the deck never crowd yours out (engagement round 24). Kinds, so every form counts.
func _lead_kinds(ids) -> Array:
	var out = []
	if typeof(ids) != TYPE_ARRAY:
		return out
	for id in ids:
		var k = db.champion_kind(str(id))
		if k != "" and not out.has(k):
			out.append(k)
	return out

func is_lead(p, id) -> bool:
	var lead = players[p].get("lead", [])
	return not lead.is_empty() and lead.has(db.champion_kind(str(id)))

func rules_at_least(n) -> bool:
	return rules >= n

# The keyword buffs (rules 4) are on in this battle.
func kw_buffs_on() -> bool:
	return rules >= KW_RULES

# A copy of the whole battle for AI look-ahead. Changes to the copy never touch this battle.
# The copy has no history or log; its random numbers continue from the same state.
const CLONE_FIELDS = ["players", "round_num", "priority", "phase", "winner", "attacks", "attacking_player", "stack", "passes",
	"next_uid", "events", "choices", "sandbox", "max_effect_steps", "chains_cut", "error", "first_attacker", "din", "season", "rules", "regalia", "round_limit",
	"flee_round", "fled", "field", "stand_side", "mission", "monster"]

func clone():
	var c = get_script().new(db, 1)
	c.rng.state = rng.state
	for key in CLONE_FIELDS:
		var v = get(key)
		c.set(key, v.duplicate(true) if typeof(v) == TYPE_ARRAY or typeof(v) == TYPE_DICTIONARY else v)
	return c

# config: {player: {deck, nexus, powers}, enemy: {...}}
# config "power_fantasy": a Power Fantasy level id (see power_fantasy.gd); a side's "power" block overrides its numbers.
func setup(config):
	players = []
	tale = BattleTale.new()
	aim = null
	for side in ["player", "enemy"]:
		var s = config[side]
		var deck = s["cards"].duplicate() if s.has("cards") else db.deck_list(s["deck"])
		deck = _with_items(db.materialize_all(deck), s.get("items", []))
		if not s.get("no_shuffle", false):
			rng.shuffle(deck)
			deck = SmallLands.herd_below(self, deck)
		# "bottom": cards placed under the shuffled deck (a boss guards its loot there; steal_card "loot" finds it).
		deck.append_array(db.materialize_all(s.get("bottom", [])))
		var mult = s.get("power_mult", {})
		var pf
		if typeof(config.get("power_dials")) == TYPE_DICTIONARY and not config["power_dials"].is_empty():
			# Power dials (power_dials.gd): a frozen block per side; the enemy dial carries its own strength.
			pf = PowerDials.side(config["power_dials"], side, s.get("power", {}), mult)
		else:
			if side == "enemy":   # config "enemy_strength": 0.85 = enemy stats and effects at 85% (power_fantasy.gd)
				mult = PowerFantasy.with_strength(mult, float(config.get("enemy_strength", 1.0)))
			pf = PowerFantasy.side(db, config.get("power_fantasy", ""), side, s.get("power", {}), mult)
		var bias = s.get("power_mult", {})
		if typeof(bias) == TYPE_DICTIONARY and float(bias.get("unit_power", 1.0)) != 1.0:
			pf = pf.duplicate()
			pf["power_bias"] = float(bias["unit_power"])
		players.append({"nexus": PowerFantasy.scale(int(s.get("nexus", 20)), pf["nexus"]),
			"max_nexus": PowerFantasy.scale(int(s.get("max_nexus", s.get("nexus", 20))), pf["nexus"]), "pf": pf,
			"deck": deck, "hand": [], "board": [], "landmarks": [], "gems": 0, "mana": 0, "spell_mana": 0,
			"attack_token": false, "scout_used": false, "powers": s.get("powers", []).duplicate(),
			"counters": {}, "uses": {}, "equip_locked": {}, "mulligan_done": false, "decked": false, "dead": [], "grave": [], "paths": [],
			"kw_rules": {"allies": {}, "enemies": {}}, "treasure": str(s.get("treasure", "")), "everywhere": [],
			"persist": _persist(s.get("persist", {})), "heart_shield": max(0, int(s.get("heart_shield", 0))),
			"lead": _lead_kinds(s.get("lead", []))})
		if typeof(s.get("called")) == TYPE_ARRAY:   # cards that come by themselves, one each round (_call_waiting)
			players[-1]["called"] = s["called"].duplicate()
		Heroics.setup(players[-1], s)
		TeamUlt.setup(players[-1], s)
		LastStand.setup(players[-1], s)
		if s.has("purse"):   # the run's gold, for Bribes (small_lands.gd)
			players[-1]["purse"] = max(0, int(s["purse"]))
		Giant.setup(players[-1], s)
		Timing.setup(players[-1], s)
		EnemyPlans.setup(players[-1], s)
		TurnTide.setup(players[-1], s)
	sandbox = config.get("sandbox", false)
	round_limit = max(0, int(config.get("round_limit", 0)))
	flee_round = max(0, int(config.get("flee_round", 0)))
	Battlefield.setup(self, config.get("battlefield"))
	Monster.setup(self, config.get("monster"))
	for p in range(2):
		if config["player" if p == 0 else "enemy"].get("draw_safe", false):
			players[p]["draw_safe"] = true
		SmallLands.throne_deck(self, p)
		_dial_relics(p)
		# Power dials deck_refill and (rules 7) the adventure's spare deck: the starting deck, for one refill (draw_card).
		var refill = int(dial_rule(p, "deck_refill", 0))
		if int(config.get("rules", 1)) >= SPARE_RULES:
			refill = max(refill, int(config.get("player" if p == 0 else "enemy", {}).get("spare_deck", 0)))
		if refill > 0:
			var start = players[p]["deck"].duplicate()
			start.sort()
			players[p]["refill_from"] = start
			players[p]["refill_count"] = refill
		var top_up = int(config.get("player" if p == 0 else "enemy", {}).get("top_up", 0))
		if top_up > 0 and int(config.get("rules", 1)) >= TOP_UP_RULES and not players[p]["deck"].is_empty():
			var whole = players[p]["deck"].duplicate()
			whole.sort()
			players[p]["refill_from"] = whole
			players[p]["top_up"] = top_up
		# Power dials difficulty tier: starting mana gems (the first Round Start adds one more as usual).
		players[p]["gems"] = int(players[p]["pf"].get("start_gems", 0))
	rules = clamp(int(config.get("rules", 1)), 1, RULES)
	# Power Fantasy keyword rules (rules 4): a level can make one side's keywords stronger (power_levels.json).
	if rules >= KW_RULES:
		for p in range(2):
			var kr = players[p]["pf"].get("keyword_rules", {})
			for key in kr:
				add_keyword_rule(p, key, kr[key])
	if typeof(config.get("power_dials")) == TYPE_DICTIONARY and not config["power_dials"].is_empty():
		_log("Power: " + str(config["power_dials"].get("name", "")))
	elif players[0]["pf"]["level"] != "":
		_log("Power Fantasy: " + players[0]["pf"]["name"])
	# config "first": 0 (you, the default), 1 (the enemy) or "random" (decided by the seed)
	var first = config.get("first", 0)
	first_attacker = rng.next_int(2) if str(first) == "random" else clamp(int(first), 0, 1)
	# Optional starting state (encounters and sandbox): gems at round 1, spell mana, fixed hand, starting board.
	for p in range(2):
		var s = config["player" if p == 0 else "enemy"]
		var pl = players[p]
		if s.has("gems"):
			pl["gems"] = clamp(int(s["gems"]) - 1, 0, MAX_GEMS - 1)
		pl["gems"] = clamp(pl["gems"] + int(s.get("more_gems", 0)), 0, MAX_GEMS - 1)   # on top of whatever it starts with
		pl["spell_mana"] = clamp(int(s.get("spell_mana", 0)), 0, MAX_SPELL_MANA)
		for id in s.get("hand", []):
			if db.materialize(id) and pl["hand"].size() < MAX_HAND:
				pl["hand"].append(id)
		for id in s.get("board", []):
			if db.materialize(id):
				var c = card(id)
				if c["type"] == "unit":
					summon(p, id)
				elif c["type"] == "landmark":
					place_landmark(p, id)
		if not s.get("hand_exact", false):
			# "open_cards": a smaller opening hand (AdventureRun gentle openings on low-star roads, RunPacing)
			for i in range(max(0, clamp(int(s.get("open_cards", 4)), 1, 4) - pl["hand"].size())):
				draw_card(p, true)
			if s.get("open_play", false):
				_playable_opening(p, max(1, int(s.get("gems", 1))) + int(s.get("more_gems", 0)))
			if not s.get("open_champion", []).is_empty():
				pl["open_champion"] = _lead_kinds(s["open_champion"])
				_champion_opening(p)
	Mission.setup(self, config.get("mission", {}))
	if config["player"].has("goal"):
		aim = GoalWatch.new()
		aim.setup(self, 0, config["player"]["goal"])
	events = []   # a starting board does not trigger Summon abilities

# Side config "open_play" (AdventureRun, RunPacing.playable_open, engagement round 13): an opening hand with nothing
# that costs the round-1 mana or less swaps its costliest card for the first such card from the top of the deck, so
# round 1 always has a play (a third of low-star battles opened with none). No random draw is used; the mulligan
# still follows.
func _playable_opening(p, mana) -> void:
	var pl = players[p]
	# A card round 1 can surely use: a unit or landmark, or a spell that needs no target (the board is empty then).
	var playable = func(id):
		var c = card(id)
		var t = str(c.get("type", ""))
		return play_cost(p, c) <= mana and (t in ["unit", "landmark"] or (t == "spell" and target_spec(c) == ""))
	if pl["hand"].is_empty() or pl["hand"].any(playable):
		return
	var at = -1
	for i in range(pl["deck"].size()):
		if playable.call(pl["deck"][i]):
			at = i
			break
	if at == -1:
		return
	var worst = 0
	for i in range(pl["hand"].size()):
		if int(card(pl["hand"][i])["cost"]) > int(card(pl["hand"][worst])["cost"]):
			worst = i
	var out = pl["hand"][worst]
	pl["hand"][worst] = pl["deck"][at]
	pl["deck"][at] = out
	_log("P%d: the opening hand trades %s for a card it can play in round 1" % [p, card(out).get("name", out)])

# Side config "open_champion" [champion cards] (an adventure with two champions, src/adventure/pair_run.gd): an opening
# hand without one of them swaps its costliest card for the first one in the deck, and again after the mulligan. No
# random draw is used.
func _champion_opening(p) -> void:
	var pl = players[p]
	var wanted = func(id): return pl["open_champion"].has(db.champion_kind(str(id)))
	if pl["hand"].is_empty() or pl["hand"].any(wanted):
		return
	for i in range(pl["deck"].size()):
		if not wanted.call(pl["deck"][i]):
			continue
		var worst = 0
		for k in range(pl["hand"].size()):
			if int(card(pl["hand"][k])["cost"]) > int(card(pl["hand"][worst])["cost"]):
				worst = k
		var out = pl["hand"][worst]
		pl["hand"][worst] = pl["deck"][i]
		pl["deck"][i] = out
		return

# Encounter card items: [{card, item}] puts the item on every copy of that card in the deck.
func _with_items(deck, list):
	for entry in list:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		for i in range(deck.size()):
			if db.base_of(deck[i]) == entry.get("card", ""):
				var id = db.with_item(deck[i], entry.get("item", ""))
				if id != "":
					deck[i] = id
	return deck

# Adventure-wide counters and once-per-adventure uses travel in and out of a battle here.
func _persist(src):
	var out = src.duplicate(true)
	for key in ["counters", "uses", "legacy", "outfit"]:
		if typeof(out.get(key)) != TYPE_DICTIONARY:
			out[key] = {}
	if out.has("everywhere") and typeof(out["everywhere"]) != TYPE_ARRAY:
		out.erase("everywhere")
	return out

# ---------- queries ----------
func card(card_id):
	return db.cards[card_id]

func find_unit(uid) -> Variant:
	if typeof(uid) != TYPE_INT:
		return null
	for pl in players:
		for u in pl["board"]:
			if u["uid"] == uid:
				return u
	return null

func find_landmark(uid) -> Variant:
	if typeof(uid) != TYPE_INT:
		return null
	for pl in players:
		for l in pl["landmarks"]:
			if l["uid"] == uid:
				return l
	return null

func board_ids(p):
	var out = []
	for u in players[p]["board"]:
		out.append(u["uid"])
	return out

# The units beside a unit on its own side (position, 63 new champions): the one played just before and just after.
func neighbour_ids(uid):
	var u = find_unit(uid)
	if u == null:
		return []
	var ids = board_ids(u["owner"])
	var i = ids.find(uid)
	var out = []
	if i > 0:
		out.append(ids[i - 1])
	if i >= 0 and i + 1 < ids.size():
		out.append(ids[i + 1])
	return out

func equipped_ids(p):
	var out = []
	for u in players[p]["board"]:
		if u["equip"] != "":
			out.append(u["uid"])
	return out

func landmark_ids(p):
	var out = []
	for l in players[p]["landmarks"]:
		out.append(l["uid"])
	return out

func countdown_ids(p):
	var out = []
	for l in players[p]["landmarks"]:
		if l["countdown"] > 0:
			out.append(l["uid"])
	return out

# Units and landmarks share the board slots.
func has_room(p):
	return players[p]["board"].size() + players[p]["landmarks"].size() < MAX_BOARD

func has_kw(u, kw):
	return u["keywords"].has(kw) or u["keywords_temp"].has(kw) or u["keywords_equip"].has(kw) or int(u.get("stacks", {}).get(kw, 0)) > 0

func keywords_of(u):
	var out = []
	for list_name in ["keywords", "keywords_temp", "keywords_equip"]:
		for kw in u[list_name]:
			if not out.has(kw):
				out.append(kw)
	for kw in u.get("stacks", {}):
		if not out.has(kw) and int(u["stacks"][kw]) > 0:
			out.append(kw)
	return out

# ---------- stacking keywords ----------
# A stacking keyword (keywords.json "stacking": true) has a count on the unit: Sunder 3, Bloom 2...
# Stacks live in u["stacks"]; a temporary or equipment grant of the keyword adds one more while it lasts.
func is_stacking(kw):
	return db.keywords.has(kw) and db.keywords[kw].get("stacking", false)

func stacks_of(u, kw):
	if u == null:
		return 0
	var n = int(u.get("stacks", {}).get(kw, 0))
	if u["keywords_temp"].has(kw):
		n += 1
	if u["keywords_equip"].has(kw):
		n += 1
	return n

# Every stacking keyword on a unit with its count (for Last Breath effects that read a unit that has died).
func stack_counts(u):
	var out = {}
	for kw in keywords_of(u):
		if is_stacking(kw):
			out[kw] = stacks_of(u, kw)
	return out

# MAX_STACKS: keywords that pass on when a unit dies (Vrell's Hive) double their stacks with every death. Without a
# limit a swarm held billions of them, and one "summon a Broodling per stack" locked the game up (2026-12-23).
const MAX_STACKS = 999

func add_stacks(u, kw, n):
	if u == null or n == 0:
		return
	if not u.has("stacks"):
		u["stacks"] = {}
	if n > 0:
		n += kw_bonus(u, str(kw) + ".stacks")   # keyword rule: more stacks each time some are added
	var before = int(u["stacks"].get(kw, 0))
	var v = clampi(before + n, 0, MAX_STACKS)
	if v == 0 and before > 0:
		# Queued while the last stack is still there, so the keyword's own on_stacks_gone ability (Crew) runs too.
		_queue_unit(u, "on_stacks_gone", {"keyword": kw})
	if v == 0:
		u["stacks"].erase(kw)
	else:
		u["stacks"][kw] = v
	if v < before:
		# keywords.json "loss_counter": every stack lost counts for the unit's owner (Thaw melting adds Meltwater).
		var kd = db.keywords.get(kw)
		if kd != null and kd.get("loss_counter", "") != "":
			_count(u["owner"], str(kd["loss_counter"]), before - v)
		# The unit's last stack of a keyword is gone (a Sleeper's last Thaw melts and it wakes): queued above.
	if n > 0:
		_count(u["owner"], "stacks_added", n)
		_broadcast(u["owner"], "ally_gains_stacks", {"event_unit": u["uid"]})

# Removes all stored stacks of a keyword and returns how many there were.
func take_stacks(u, kw):
	if u == null:
		return 0
	var n = int(u.get("stacks", {}).get(kw, 0))
	if u.has("stacks"):
		u["stacks"].erase(kw)
	return n

# Stats that stacking keywords give per stack (keywords.json "stat_per_stack": {"power": 1, "health": 0}),
# and keywords whose stats follow a count ("stat_from_count": {"count": "hand", "minus": 3, "power": 1, "health": 0}:
# +power|+health for each of the owner's counted things beyond `minus`).
func _stack_stat(u, stat):
	var total = 0
	for kw in keywords_of(u):
		var kd = db.keywords.get(kw)
		if kd != null and kd.has("stat_from_count"):
			var rule = kd["stat_from_count"]
			var n = max(0, int(Effects.count(self, rule.get("count", "hand"), u["owner"])) - int(rule.get("minus", 0)))
			total += n * int(rule.get(stat, 0))
	for kw in u.get("stacks", {}):
		var k = db.keywords.get(kw)
		if k != null and k.has("stat_per_stack"):
			total += int(k["stat_per_stack"].get(stat, 0)) * stacks_of(u, kw)
	return total

# Sets a unit's keywords from a card: plain keywords go in the list, stacking ones become stacks
# (one each, or the card's "stacks" count).
func _card_keywords(u, c, keep_stacks = false):
	u["keywords"] = []
	if not keep_stacks:
		u["stacks"] = {}
	var counts = c.get("stacks", {})
	for kw in c.get("keywords", []):
		if is_stacking(kw):
			u["stacks"][kw] = max(int(u["stacks"].get(kw, 0)), int(counts.get(kw, 1)))
		elif not u["keywords"].has(kw):
			u["keywords"].append(kw)
	for kw in counts:
		if is_stacking(kw):
			u["stacks"][kw] = max(int(u["stacks"].get(kw, 0)), int(counts[kw]))

# Hone (ItemRarity): an item on one of your units just went up to rarity r (1 rare .. 3 legendary).
func honed(u, r):
	_count(u["owner"], "hones", 1)
	_broadcast(u["owner"], "ally_honed", {"event_unit": u["uid"], "rarity": r})

func chimes_in_deck(p) -> int:
	return players[p]["deck"].filter(func(id): return card(id).get("chime", false)).size()

# A Chime rings (drawn, or taken from the deck by op ring): its effects run for p, counters chimes_rung and
# chimes_rung_round, trigger chime_rung (event_card = the Chime).
func ring_chime(p, id):
	_count(p, "chimes_rung", 1)
	_count(p, "chimes_rung_round", 1)
	_log("P%d: a Chime rings" % p)
	fx.append({"t": "cards", "how": "chime", "p": p, "card": id})   # UI only
	Effects.run_list(self, card(id).get("effects", []), {"player": p, "source": -1, "event_card": id}, 1)
	_broadcast(p, "chime_rung", {"event_card": id})

# A Talisman (ItemRarity.use_talisman) landed on a unit with rarity r (0 common .. 3 legendary).
func talisman_landed(p, u, r):
	_count(p, "talismans", 1)
	_broadcast(p, "talisman_rolled", {"event_unit": u["uid"], "rarity": r})

# Rivalry: marks the strongest enemy (ties: the one played first) as this unit's Rival.
func mark_rival(u):
	if u == null or not has_kw(u, "rivalry"):
		return
	u["rival"] = -1
	var best = -1
	for e in players[1 - u["owner"]]["board"]:
		if best == -1 or power_of(e) > power_of(find_unit(best)):
			best = e["uid"]
	u["rival"] = best
	if best != -1:
		fx.append({"t": "keyword", "uid": u["uid"], "kw": "rivalry", "at_uid": best})
		_log("%s marks %s as its Rival" % [card(u["card"])["name"], card(find_unit(best)["card"])["name"]])

func rival_of(u) -> Variant:
	if u == null or not has_kw(u, "rivalry"):
		return null
	var r = find_unit(u.get("rival", -1))
	return r if r != null and r["owner"] != u["owner"] else null

func is_champion(u):
	return card(u["card"]).get("champion", false)

func equip_bonus(u, stat):
	if u["equip"] == "":
		return 0
	return card(u["equip"]).get(stat, 0) + (u.get("forge", 0) if stat == "power" else 0)

func power_of(u):
	var n = plain_power(u)
	return LastStand.raised(self, u["owner"], n) if stand_side == u["owner"] else n   # a last stand's final round

# Its Power before a last stand doubles it.
func plain_power(u):
	if u["frozen"]:
		return 0
	return max(0, u["power"] + u["power_temp"] + equip_bonus(u, "power") + _deep_bonus(u) + _gloom_bonus(u) + _stack_stat(u, "power") + _rule_power(u))

# Keyword rules that raise Power while a keyword is on the unit (ephemeral.power, barrier.power).
func _rule_power(u):
	var n = 0
	if has_kw(u, "ephemeral"):
		n += kw_bonus(u, "ephemeral.power")
	if has_kw(u, "barrier"):
		n += kw_bonus(u, "barrier.power")
	return n

# ---------- keyword rules (overhaul Phase 1, 2026-12-06) ----------
# Relics, powers and items twist how keywords work for one side with the op keyword_rule, which adds to a number
# "<keyword>.<rule>" in players[p]["kw_rules"]["allies"] (your units) or ["enemies"] (the other side's units).
# The engine-run keywords read kw_bonus. Rules (Vocabulary.KEYWORD_RULES): impact.damage, corrupted.damage,
# wither.amount, gloom.power, gloom.threshold, gloom.spell_damage, tough.amount, fury.power, fury.health,
# lifesteal.extra, regeneration.grow, overwhelm.extra, vulnerable.damage, frostbite.damage, stun.damage,
# frostbite.shatter (a Frostbitten unit dealt damage dies), deep.threshold (Deep works with more cards left), ephemeral.power, barrier.power, <any stacking keyword>.stacks (more stacks each time some are added),
# spells.damage (your spells' damage and drain, no keyword needed), reign.hit_cap (no hit deals more to your units),
# reign.nexus_cap (nor to your Nexus), reign.free_cards (your first cards each round cost 0).
# (the rule list itself lives in src/content/vocabulary.gd KEYWORD_RULES)

# The rule number for a unit: its owner's rule for allies plus the other side's rule for enemies.
func kw_bonus(u, key) -> int:
	if u == null:
		return 0
	var o = int(u["owner"])
	var mine = players[o].get("kw_rules", NO_RULES)
	var theirs = players[1 - o].get("kw_rules", NO_RULES)
	if mine["allies"].is_empty() and theirs["enemies"].is_empty():
		return 0
	return int(mine["allies"].get(key, 0)) + int(theirs["enemies"].get(key, 0))
const NO_RULES = {"allies": {}, "enemies": {}}

func add_keyword_rule(p, key, amount, on = "allies"):
	if not players[p].has("kw_rules"):
		players[p]["kw_rules"] = {"allies": {}, "enemies": {}}
	var book = players[p]["kw_rules"]["enemies" if on == "enemies" else "allies"]
	book[key] = int(book.get(key, 0)) + int(amount)
	if int(book[key]) == 0:
		book.erase(key)

# Extra damage for one of your spells (spells.damage, and gloom.spell_damage while your Nexus is low enough).
func spell_bonus(p) -> int:
	var own = players[p].get("kw_rules", NO_RULES)["allies"]
	if own.is_empty():
		return 0
	var n = int(own.get("spells.damage", 0))
	if players[p]["nexus"] <= gloom_line(p) + int(own.get("gloom.threshold", 0)):
		n += int(own.get("gloom.spell_damage", 0))
	return n

# Formidable units strike with their Health instead of their Power.
# In a fight on living ground the lane changes it (battlefield.gd), then a well-timed tap of an old battle (timing.gd).
func strike_power(u):
	var n = base_strike(u) if field.is_empty() else Battlefield.strike(base_strike(u), ground_of(u))
	return Timing.power(self, _timed, n) if not _timed.is_empty() and _timed["uid"] == u["uid"] else n

# The ground a fighting unit stands on: "", "fire", "ice" or "flood".
func ground_of(u) -> String:
	return "" if field.is_empty() or attacks.is_empty() else Battlefield.under(self, u["uid"])

func base_strike(u):
	if has_kw(u, "formidable"):
		var n = 0 if u["frozen"] else max(0, health_of(u))
		return LastStand.raised(self, u["owner"], n) if stand_side == u["owner"] else n
	return power_of(u)

# Gloom: +2|+0 while its owner's Nexus has 10 or less health (rules 4: or half its maximum, gloom_line).
func _gloom_bonus(u):
	if not has_kw(u, "gloom") or players[u["owner"]]["nexus"] > gloom_line(u["owner"]) + kw_bonus(u, "gloom.threshold"):
		return 0
	return 2 + kw_bonus(u, "gloom.power")

# The Nexus health at or under which Gloom wakes: 10 (rules 4: or half the Nexus's maximum, if that is more).
func gloom_line(p) -> int:
	if rules < KW_RULES:
		return GLOOM_NEXUS
	return max(GLOOM_NEXUS, int(players[p]["max_nexus"]) / 2)

# Challenger and Vulnerable cannot pull a Titanic unit.
func can_be_pulled(u):
	return not has_kw(u, "titanic")

func health_of(u):
	return u["health"] + u["health_temp"] + equip_bonus(u, "health") + _deep_bonus(u) + _stack_stat(u, "health") - u["damage"]

# Deep: +3|+3 while its owner's deck has 15 or fewer cards.
func _deep_bonus(u):
	return 3 if has_kw(u, "deep") and players[u["owner"]]["deck"].size() <= DEEP_THRESHOLD + kw_bonus(u, "deep.threshold") else 0

# How close a champion card is to levelling up: {value, needed, counter, into}, or null if it never levels.
# A card with level_paths also gets "paths": the progress of each path open to this side (see level_paths),
# and the top-level numbers are those of the path closest to finishing.
func level_progress(p, card_id, kills = 0) -> Variant:
	var c = card(card_id)
	if c.has("level_paths"):
		var list = []
		var best = null
		for path in c["level_paths"]:
			if not path_open(p, path):
				continue
			var one = _rule_progress(p, path, kills)
			one["path"] = str(path["id"])
			one["name"] = str(path.get("name", ""))
			list.append(one)
			if best == null or float(one["value"]) / one["needed"] > float(best["value"]) / best["needed"]:
				best = one
		if best == null:
			return null
		var out = best.duplicate()
		out["paths"] = list
		return out
	var rule = c.get("level_up", {})
	if rule.is_empty():
		return null
	return _rule_progress(p, rule, kills)

func _rule_progress(p, rule, kills):
	var value = kills if rule["counter"] == "self_kills" else players[p]["counters"].get(rule["counter"], 0)
	var needed = max(1, PowerFantasy.scale(int(rule["at_least"]), pf(p)["level_up_needed"]))
	return {"value": value, "needed": needed, "counter": rule["counter"], "into": rule["into"]}

# Branching level-ups: a card's level_paths lists several forms it can become, each with its own
# counter. A path can be closed by "requires_power" (a star power or relic power the side must have,
# so constellations can unlock paths) or by "conditions" (effect-engine conditions checked on the unit).
func path_open(p, path, u = null):
	var need = str(path.get("requires_power", ""))
	if need != "" and not players[p]["powers"].has(need):
		return false
	var conds = path.get("conditions", [])
	if conds.is_empty():
		return true
	var uid = -1 if u == null else u["uid"]
	return Effects.conditions_met(self, conds, {"player": p, "source": uid, "event_unit": uid})

# The paths a unit has completed right now (in content order).
func ready_paths(u):
	var out = []
	var p = u["owner"]
	for path in card(u["card"]).get("level_paths", []):
		if path_open(p, path, u):
			var pr = _rule_progress(p, path, u["kills"])
			if pr["value"] >= pr["needed"]:
				out.append(path)
	return out

func can_afford(p, c):
	var pool = players[p]["mana"]
	if c["type"] in SPELL_MANA_TYPES:
		pool += players[p]["spell_mana"]
	return pool >= play_cost(p, c)

# What a card costs to play now: Shoulder N (card field "shoulder", Hilde) makes it 1 cheaper per ally on your board,
# up to N.
func play_cost(p, c):
	var free = int(players[p].get("kw_rules", NO_RULES)["allies"].get("reign.free_cards", 0))
	if free > 0 and int(players[p]["counters"].get("cards_played_round", 0)) < free:
		return 0
	var cost = int(c["cost"])
	if c.has("shoulder"):
		cost -= min(int(c["shoulder"]), players[p]["board"].size())
	return max(0, cost)

func target_spec(c):
	if c["type"] == "equipment":
		return "ally_unit"
	return c.get("target", "")

func needs_target(c):
	return not target_specs(c).is_empty()

# Multi-target cards list one target kind per pick in "targets" (2 or 3, chosen in order, all different);
# their effects name them "chosen" (first), "chosen2", "chosen3" or "all_chosen".
func target_specs(c):
	var many = c.get("targets", [])
	if typeof(many) == TYPE_ARRAY and not many.is_empty():
		return many
	var one = target_spec(c)
	return [] if one == "" else [one]

func target_options(p, c, slot = 0):
	var specs = target_specs(c)
	if slot < 0 or slot >= specs.size():
		return []
	var out = _options_for(p, specs[slot])
	# target_subtype: a unit pick only takes units of that subtype ("an allied Drake").
	var sub = str(c.get("target_subtype", ""))
	if sub != "" and specs[slot].ends_with("_unit"):
		out = out.filter(func(uid): return has_subtype(find_unit(uid), sub))
	# Siege (a printed keyword, or one an item adds): a spell that picks an enemy unit may pick the enemy Nexus.
	if c.get("type", "") == "spell" and c.get("keywords", []).has("siege") and specs[slot] in ["enemy_unit", "any_unit"]:
		out = out + [nexus_id(1 - p)]
	return out

# A Siege pick of a side's Nexus is the number -10 - side (play actions, the stack and the UI keep whole-number
# targets, where -1 means none); effects then see it as "nexus0" / "nexus1" (see nexus_target).
const NEXUS_PICK = -10
static func nexus_id(side):
	return NEXUS_PICK - side

static func is_nexus_pick(t):
	return typeof(t) == TYPE_INT and (t == NEXUS_PICK or t == NEXUS_PICK - 1)

# What effects receive for a target: the Nexus string for a Siege pick, else the pick itself.
static func nexus_target(t):
	return "nexus%d" % (NEXUS_PICK - t) if is_nexus_pick(t) else t

# Whether a unit is of a subtype (content/base/subtypes.json; the card's "subtypes" list).
func has_subtype(u, sub) -> bool:
	return u != null and card(u["card"]).get("subtypes", []).has(sub)

# Whether every pick of a multi-target card can get its own different target.
func _targets_fillable(p, c):
	var specs = target_specs(c)
	var used = {}
	for i in range(specs.size()):
		var found = false
		for t in target_options(p, c, i):
			if not used.has(t):
				used[t] = true
				found = true
				break
		if not found:
			return false
	return true

func _options_for(p, spec):
	match spec:
		"any_unit":
			return board_ids(p) + board_ids(1 - p)
		"ally_unit":
			return board_ids(p)
		"enemy_unit":
			return board_ids(1 - p)
		"any_landmark":
			return landmark_ids(p) + landmark_ids(1 - p)
		"ally_landmark":
			return landmark_ids(p)
		"enemy_landmark":
			return landmark_ids(1 - p)
		"ally_countdown":
			return countdown_ids(p)
		"any_equipped_unit":
			return _equipped(board_ids(p) + board_ids(1 - p))
		"ally_equipped_unit":
			return _equipped(board_ids(p))
		"enemy_equipped_unit":
			return _equipped(board_ids(1 - p))
	return []

# The units among `uids` that carry equipment (target kinds *_equipped_unit, for spells that disarm).
func _equipped(uids):
	return uids.filter(func(uid): return find_unit(uid)["equip"] != "")

# Empty string means the card can be played now; otherwise a reason for the player.
# replace: with a full board, the uid of your own unit or landmark to obliterate to make room (as in "play" actions).
func why_not_playable(p, hand_index, replace = -1):
	if phase == "over":
		return "The game is over."
	if not choices.is_empty():
		return "A choice must be made first."
	if phase == "mulligan":
		return "Finish the mulligan first."
	if p != priority:
		return "It is not your turn to act."
	if BossGuard.broken(self, p):
		return "Broken: no cards until the round ends."
	if hand_index < 0 or hand_index >= players[p]["hand"].size():
		return "No such card."
	var id = players[p]["hand"][hand_index]
	var c = card(id)
	if not can_afford(p, c):
		return "Not enough mana: %s costs %d." % [c["name"], c["cost"]]
	var quiet = phase == "main" and stack.is_empty()
	if c["type"] != "spell" and not quiet:
		return "Only spells can be played during combat or while a spell is waiting."
	if c["type"] == "spell" and c["speed"] in ["slow", "focus"] and not quiet:
		return "Slow and Focus spells can't be played now."
	if _champion_already_out(p, id):
		return "%s is already on your board." % c["name"]
	if c["type"] in ["unit", "landmark"] and not has_room(p) and not replace_options(p).has(replace):
		return "Your board is full: choose an ally to replace."
	if c["type"] == "equipment" and _hand_count(p, db.strip_mods(id)) <= players[p]["equip_locked"].get(db.strip_mods(id), 0):
		return "That equipment was already played this round."
	if needs_target(c) and (target_options(p, c).is_empty() or not _targets_fillable(p, c)):
		return "There is no valid target for %s." % c["name"]
	if c.has("snare") and players[p].get("snares", []).size() >= MAX_SNARES:
		return "You already have %d Snares set." % MAX_SNARES
	return ""

# Every way to fill a multi-target card's picks with different targets, in order.
func _target_combos(p, c):
	var combos = [[]]
	for slot in range(target_specs(c).size()):
		var next = []
		for done in combos:
			for t in target_options(p, c, slot):
				if not done.has(t):
					next.append(done + [t])
		combos = next
	return combos

func _hand_count(p, clean_id):
	return players[p]["hand"].filter(func(x): return db.strip_mods(x) == clean_id).size()

func can_play(p, hand_index, replace = -1):
	return why_not_playable(p, hand_index, replace) == ""

# A full board: what you can obliterate to make room for a new unit or landmark (your units, then landmarks).
func replace_options(p):
	if has_room(p):
		return []
	return board_ids(p) + players[p]["landmarks"].map(func(l): return l["uid"])

# True when the card at hand_index could be played only by replacing something on a full board.
func needs_replace(p, hand_index):
	if has_room(p) or hand_index < 0 or hand_index >= players[p]["hand"].size():
		return false
	var opts = replace_options(p)
	return not can_play(p, hand_index) and not opts.is_empty() and can_play(p, hand_index, opts[0])

# ---------- Signature Move (Ilyo, 2026-12-08) ----------
# A champion card with "move": {"name", "cost", "text", "effects"} gives its side one Signature Move each round while
# that champion is on the board: action {"type": "move", "player": p}. It resolves at once like a Burst spell (you keep
# priority), costs mana and takes no target (its effects pick their own). Counter moves, trigger signature_move.
# Op extra_moves gives a side more moves each round.
func move_source(p) -> Variant:
	for u in players[p]["board"]:
		if is_champion(u) and card(u["card"]).has("move"):
			return u
	return null

func move_of(p) -> Dictionary:
	var u = move_source(p)
	return {} if u == null else card(u["card"])["move"]

# Moves left this round: one, plus players[p].extra_moves (op extra_moves).
func moves_left(p) -> int:
	var used = int(players[p].get("moves_used", 0)) if int(players[p].get("moved_round", -1)) == round_num else 0
	return 1 + int(players[p].get("extra_moves", 0)) - used

func can_move(p):
	if phase != "main" or p != priority or not choices.is_empty() or not stack.is_empty() or BossGuard.broken(self, p):
		return false
	if moves_left(p) <= 0:
		return false
	var mv = move_of(p)
	return not mv.is_empty() and players[p]["mana"] >= int(mv.get("cost", 0))

func _move(p):
	if not can_move(p):
		return false
	var u = move_source(p)
	var mv = card(u["card"])["move"]
	players[p]["mana"] -= int(mv.get("cost", 0))
	if int(players[p].get("moved_round", -1)) != round_num:
		players[p]["moved_round"] = round_num
		players[p]["moves_used"] = 0
	players[p]["moves_used"] = int(players[p]["moves_used"]) + 1
	_count(p, "moves", 1)
	fx.append({"t": "keyword", "uid": u["uid"], "kw": "move"})
	_log("P%d: %s uses %s" % [p, card(u["card"])["name"], str(mv.get("name", "a Signature Move"))])
	Effects.run_list(self, mv.get("effects", []), {"player": p, "source": u["uid"]})
	_broadcast(p, "signature_move", {"event_unit": u["uid"]})
	return true

# ---------- Ultimates (src/engine/heroics.gd, 2026-12-22) ----------
# with: the partner (its champion kind) of a Team Ultimate (src/engine/team_ult.gd), "" for the champion's own.
func can_ultimate(p, with = "") -> bool:
	if with != "" and not TeamUlt.ready(self, p).has(with):
		return false
	return phase == "main" and p == priority and choices.is_empty() and stack.is_empty() and Heroics.ready(self, p) and not BossGuard.broken(self, p) \
		and players[p]["nexus"] > SmallLands.ultimate_toll(self, p)

func _ultimate(p, with = "") -> bool:
	if not can_ultimate(p, with):
		return false
	if with != "":
		TeamUlt.unleash(self, p, with)
	else:
		Heroics.unleash(self, p)
	_resolve_events()
	_check_winner()
	return true

func can_attack(p):
	if not choices.is_empty() or phase != "main" or p != priority or not stack.is_empty() or not players[p]["attack_token"] or BossGuard.broken(self, p):
		return false
	for u in players[p]["board"]:
		if can_be_attacker(u):
			return true
	return false

func can_be_attacker(u):
	return not u["stunned"] and not has_kw(u, "immobile") and not _no_attack(u)

# Shy (The Forgotten One): a keyword with "no_attack": true keeps its unit from attacking (it can still block).
func _no_attack(u) -> bool:
	for kw in keywords_of(u):
		if db.keywords.get(kw, {}).get("no_attack", false):
			return true
	return false

func can_block(blocker, attacker):
	if blocker["stunned"] or has_kw(blocker, "immobile") or has_kw(blocker, "cant_block"):
		return false
	if has_kw(attacker, "elusive") and not (has_kw(blocker, "elusive") or has_kw(blocker, "spirit")):
		return false
	var need = BLOCK_NEEDS_NEW if rules >= KW_RULES else BLOCK_NEEDS
	if has_kw(attacker, "fearsome") and power_of(blocker) < need:
		return false
	if has_kw(attacker, "brash") and health_of(blocker) < need:
		return false
	return true

# Single-card and single-block actions. Attack groups are built by the caller.
func legal_actions(p):
	var out = []
	if phase == "over":
		return out
	if phase == "mulligan":
		if not players[p]["mulligan_done"]:
			out.append({"type": "mulligan", "player": p, "indices": []})
		return out
	if not choices.is_empty():
		if choices[0]["player"] == p:
			for i in range(choices[0]["options"].size()):
				out.append({"type": "choose", "player": p, "index": i})
		return out
	if p != priority:
		return out
	for i in range(players[p]["hand"].size()):
		if not can_play(p, i):
			continue
		var c = card(players[p]["hand"][i])
		if target_specs(c).size() > 1:
			for pick in _target_combos(p, c).slice(0, MAX_TARGET_COMBOS):
				out.append({"type": "play", "player": p, "index": i, "target": pick[0], "targets": pick})
		elif needs_target(c):
			for t in target_options(p, c):
				out.append({"type": "play", "player": p, "index": i, "target": t})
		else:
			out.append({"type": "play", "player": p, "index": i})
	if can_move(p):
		out.append({"type": "move", "player": p})
	if can_ultimate(p):
		out.append({"type": "ultimate", "player": p})
		for with in TeamUlt.ready(self, p):
			out.append({"type": "ultimate", "player": p, "with": with})
	if SmallLands.can_change_throne(self, p):
		out.append({"type": "throne", "player": p})
	for id in EnemyPlans.own_options(self, p):   # your own schemes, playing as a boss
		out.append({"type": "scheme", "player": p, "id": id})
	if phase == "block" and stack.is_empty() and p != attacking_player:
		out.append({"type": "block", "player": p, "blocks": {}})
	else:
		out.append({"type": "pass", "player": p})
	return out

# ---------- actions ----------
func apply(action):
	if phase == "over":
		return false
	var p = action.get("player", -1)
	if p != 0 and p != 1:
		return false
	var ok = false
	if not choices.is_empty() and action.get("type", "") != "choose":
		return false
	match action.get("type", ""):
		"mulligan":
			ok = _mulligan(p, action.get("indices", []))
		"play":
			ok = _play(p, action.get("index", -1), action.get("target", -1), action.get("targets", []), action.get("replace", -1), bool(action.get("surge", true)), bool(action.get("bribe", true)))
		"attack":
			ok = _attack(p, action.get("attackers", []))
		"block":
			ok = _block(p, action.get("blocks", {}))
		"pass":
			ok = _pass(p, action.get("timing", []))
		"sandbox":
			ok = _sandbox(p, action)
		"choose":
			ok = _choose(p, int(action.get("index", -1)))
		"move":
			ok = _move(p)
		"ultimate":
			ok = _ultimate(p, str(action.get("with", "")))
		"throne":
			ok = SmallLands.can_change_throne(self, p) and SmallLands.change_throne(self, p, "chosen", false)
			_resolve_events()
		"aim":   # giant bosses: which part of the giant your hits land on
			ok = Giant.aim(self, p, int(action.get("part", Giant.CORE)))
		"hunt":   # wild monsters: whether your hits on the enemy Nexus go for the monster first
			ok = Monster.hunt(self, p, bool(action.get("on", true)))
		"scheme":   # playing as a boss: announces one of your schemes, or bluffs to another (enemy_plans.gd)
			ok = EnemyPlans.announce_own(self, p, str(action.get("id", "")))
			_resolve_events()
	if ok and action["type"] in ["play", "attack", "pass", "ultimate", "move"]:
		EnemyPlans.acted(self, p)
	if ok:
		history.append(action.duplicate(true))
		_settle()
		for side in range(2):
			if players[side].has("team"):
				TeamUlt.tell(self, side)
	return ok

func _mulligan(p, indices):
	var pl = players[p]
	if phase != "mulligan" or pl["mulligan_done"]:
		return false
	var chosen = []
	for i in indices:
		if i < 0 or i >= pl["hand"].size() or chosen.has(i):
			return false
		chosen.append(i)
	chosen.sort()
	chosen.reverse()
	var back = []
	for i in chosen:
		back.append(pl["hand"][i])
		pl["hand"].remove_at(i)
	for i in range(back.size()):
		draw_card(p, true)
	pl["deck"].append_array(back)
	if not back.is_empty():
		rng.shuffle(pl["deck"])
	if pl.has("open_champion"):
		_champion_opening(p)
	pl["mulligan_done"] = true
	if players[0]["mulligan_done"] and players[1]["mulligan_done"]:
		phase = "main"
		for side in range(2):
			_fire_powers(side, "game_start", {})
		_resolve_events()
		_start_round()
	return true

func _pay(p, c):
	var pl = players[p]
	var cost = play_cost(p, c)
	if pl.has("ult"):
		Heroics.charge(self, p, Heroics.SPENT, cost)
	if pl.has("team"):
		TeamUlt.charge(self, p, Heroics.SPENT, cost)
	if c["type"] in SPELL_MANA_TYPES:
		var from_bank = min(cost, pl["spell_mana"])
		pl["spell_mana"] -= from_bank
		cost -= from_bank
	pl["mana"] -= cost

# surge false: a Surge card is played without its extra cost (the player turned Surge off in the battle bar).
# bribe false: the same for the gold of a Bribe card.
func _play(p, index, target, targets = [], replace = -1, surge = true, bribe = true):
	if not can_play(p, index, replace):
		return false
	var id = players[p]["hand"][index]
	var c = card(id)
	var specs = target_specs(c)
	if specs.size() > 1:
		if typeof(targets) != TYPE_ARRAY or targets.size() != specs.size():
			return false
		for i in range(specs.size()):
			if not target_options(p, c, i).has(targets[i]) or targets.find(targets[i]) != i:
				return false
		target = targets[0]
	else:
		targets = []
	if replace != -1 and (target == replace or (typeof(targets) == TYPE_ARRAY and targets.has(replace))):
		return false
	if needs_target(c) and not target_options(p, c).has(target):
		return false
	# A full board: the chosen ally or landmark is obliterated first (no Last Breath), as the rules for a full board say.
	if c["type"] in ["unit", "landmark"] and not has_room(p):
		var gone = find_unit(replace)
		if gone != null:
			obliterate(gone)
		else:
			var l = find_landmark(replace)
			players[p]["landmarks"].erase(l)
			_log("%s is obliterated" % card(l["card"])["name"])
	_pay(p, c)
	# Edgeplay (Dace): was it the leftmost or rightmost card in hand? Surge (Ivo): pay the extra cost if there is mana.
	players[p]["edge_play"] = index == 0 or index == players[p]["hand"].size() - 1
	if players[p]["edge_play"]:
		_count(p, "edge_plays", 1)
	players[p]["surged"] = false
	if c.has("surge") and surge:
		var extra = {"type": c["type"], "cost": int(c["surge"])}
		if can_afford(p, extra):
			_pay(p, extra)
			players[p]["surged"] = true
			_count(p, "surges", 1)
	players[p]["bribed"] = c.has("bribe") and bribe and SmallLands.pay_bribe(self, p, int(c["bribe"]))
	players[p]["hand"].remove_at(index)
	_cadence(p, c)
	# Hand changes end here: a unit keeps its stat changes (see summon) but not Fleeting; other cards go back to plain.
	if c["type"] != "unit":
		id = db.strip_mods(id)
	elif db.is_fleeting(id):
		id = db.with_fleeting(id, false)
	passes = 0
	_log("P%d: played %s" % [p, c["name"]])
	fx.append({"t": "play", "p": p, "card": id, "type": c["type"]})
	if c["type"] == "unit":
		var u = summon(p, id)
		_queue_unit(u, "on_play", {})
		_note_play(p, id, u["uid"] if u != null else -1)
		_resolve_events()
		priority = 1 - p
	elif c["type"] == "landmark":
		var l = place_landmark(p, id)
		_queue_landmark(l, "on_play", {})
		_note_play(p, id)
		_resolve_events()
		priority = 1 - p
	elif c["type"] == "equipment":
		equip(find_unit(target), id)
		_note_play(p, id)
		_resolve_events()
		priority = 1 - p
	elif c.has("snare"):
		set_snare(p, id)
		_note_play(p, id)
		_resolve_events()
	elif c["speed"] in ["burst", "focus"]:
		_champion_spell(p, c)
		_cast({"player": p, "card": id, "target": target, "targets": targets})
		_note_play(p, id)
		_resolve_events()
		_check_winner()
	else:
		_champion_spell(p, c)
		stack.append({"player": p, "card": id, "target": target, "targets": targets})
		_note_play(p, id)
		_resolve_events()
		priority = 1 - p
	return true

static func region_counter(region) -> String:
	return "played_" + region.to_lower().replace(" ", "_").replace("'", "")

# Counts a played card for both sides and tells them (card_played for its owner, enemy_plays for the other side).
# event_unit is the unit it put on the board (-1 for other cards).
func _note_play(p, id, uid = -1):
	for key in ["cards_played", "cards_played_round"]:
		_count(p, key, 1)
		_count(1 - p, "enemy_" + key, 1)
	if db.cards.has(id) and card(id)["type"] == "unit":
		_count(p, "units_played", 1)
	# Allegiance (63 new champions): cards played per region, counter played_<region> ("played_iron_dominion").
	if db.cards.has(id) and str(card(id).get("region", "")) != "":
		_count(p, region_counter(str(card(id)["region"])), 1)
	if db.cards.has(id) and card(id).has("knot_parts"):
		_count(p, "knots_played", 1)
		_broadcast(p, "knot_played", {"event_card": id, "event_unit": uid})
	if din >= 0:
		_add_din(p, din_of(id))
	_recap_play(p, id)
	SmallLands.note_play(self, p, id)
	EnemyPlans.card_played(self, p)
	TurnTide.card_played(self, p)
	var info = {"event_card": id, "event_unit": uid}
	_broadcast(p, "card_played", info)
	_broadcast(1 - p, "enemy_plays", info.duplicate())
	if players[p].has("chains"):
		Heroics.chain(self, p)

# Run recaps: how often each card (by its base id) was played this battle, in players[p]["plays"].
func _recap_play(p, id):
	var base = db.base_of(str(id))
	if not players[p].has("plays"):
		players[p]["plays"] = {}
	if not players[p]["plays"].has(base):
		_count(p, "different_cards", 1)   # Exhibit (63 new champions batch 3): different cards played this battle
	players[p]["plays"][base] = int(players[p]["plays"].get(base, 0)) + 1
	if tale != null:
		tale.played(self, p, base)

func _cast(item):
	var c = card(item["card"])
	to_grave(item["player"], item["card"], "cast")   # resolved or fizzled, the card has left play
	var t = item["target"]
	var many = item.get("targets", [])
	if many.size() > 1:
		# each pick is checked on its own: a lost or shielded target drops out, the spell fizzles only when none is left
		var specs = target_specs(c)
		var kept = []
		for i in range(many.size()):
			kept.append(_check_target(item, c, specs[min(i, specs.size() - 1)], many[i]))
		if kept.all(func(x): return x == -1):
			_log(c["name"] + " fizzles")
			return
		many = kept
		t = many[0]
	elif needs_target(c):
		t = _check_target(item, c, target_spec(c), t)
		if t == -1:
			return
	var ctx = {"player": item["player"], "source": -1, "target": nexus_target(t), "spell": true, "sheet_card": str(item["card"])}
	if many.size() > 1:
		ctx["targets"] = many.map(func(x): return nexus_target(x))
	fx.append({"t": "cast", "p": item["player"], "card": item["card"], "target": t})
	Effects.run_list(self, c["effects"], ctx)
	_count(item["player"], "spells_cast", 1)
	_count(item["player"], "spells_cast_round", 1)
	var cast_info = {"event_card": item["card"], "event_unit": t if typeof(t) == TYPE_INT and not is_nexus_pick(t) else -1, "event_target": nexus_target(t)}
	if many.size() > 1:
		cast_info["event_targets"] = ctx["targets"].duplicate()   # every pick of a multi-target spell (copy_spell)
	players[item["player"]]["saga"] = cast_info.duplicate(true)   # Saga: the last spell cast this round
	# Reprise (Pascal): every spell cast this battle, oldest first (plain card ids); op reprise reads it.
	if not players[item["player"]].has("spent_spells"):
		players[item["player"]]["spent_spells"] = []
	players[item["player"]]["spent_spells"].append(db.base_of(db.strip_mods(str(item["card"]))))
	_broadcast(item["player"], "spell_cast", cast_info)
	_resolve_events()
	_check_winner()

# Champion spells (card field champion_spell_of) call their champion: when played, a copy of the champion
# in your deck moves to the top; if there is none in your deck, hand or board, one is shuffled into the deck.
func _champion_spell(p, c):
	var champ = str(c.get("champion_spell_of", ""))
	if champ == "" or not db.cards.has(champ):
		return
	var family = {champ: true}
	var todo = [champ]
	while not todo.is_empty() and family.size() <= MAX_FORMS * 3:
		for form in db.level_forms(card(todo.pop_back())):
			if form != "" and db.cards.has(form) and not family.has(form):
				family[form] = true
				todo.append(form)
	var pl = players[p]
	for i in range(pl["deck"].size()):
		if family.has(db.base_of(pl["deck"][i])):
			pl["deck"].push_front(pl["deck"].pop_at(i))
			_log("P%d: %s calls %s to the top of the deck" % [p, c["name"], card(champ)["name"]])
			fx.append({"t": "champion_call", "p": p, "card": champ, "how": "top"})
			return
	for id in pl["hand"]:
		if family.has(db.base_of(id)):
			return
	for u in pl["board"]:
		if family.has(db.base_of(u["card"])):
			return
	pl["deck"].insert(rng.next_int(pl["deck"].size() + 1), champ)
	_log("P%d: %s shuffles %s into the deck" % [p, c["name"], card(champ)["name"]])
	fx.append({"t": "champion_call", "p": p, "card": champ, "how": "shuffle"})

# One target of a spell as it resolves: the target, or -1 when it is gone or SpellShield stops the spell.
func _check_target(item, c, spec, t):
	if is_nexus_pick(t):
		return t   # Siege: a Nexus can't leave the board, so the spell always lands
	if spec.ends_with("_unit"):
		var u = find_unit(t)
		if u == null:
			_log(c["name"] + " fizzles")
			return -1
		if board_ids(1 - item["player"]).has(t) and has_kw(u, "spellshield"):
			_remove_kw(u, "spellshield")
			_log("SpellShield blocks " + c["name"])
			return -1
		# Fated: the first time each round (rules 4: every time) an ally targets it, it gets +1|+1.
		if board_ids(item["player"]).has(t) and has_kw(u, "fated") and (rules >= KW_RULES or u.get("fated_round", 0) != round_num):
			u["fated_round"] = round_num
			u["power"] += 1
			u["health"] += 1
	elif find_landmark(t) == null:
		_log(c["name"] + " fizzles")
		return -1
	return t

func _attack(p, list):
	if not can_attack(p) or list.is_empty() or list.size() > MAX_BOARD:
		return false
	var used = []
	var pulled = []
	var built = []
	for entry in list:
		var u = find_unit(entry.get("attacker", -1))
		if u == null or not board_ids(p).has(u["uid"]) or used.has(u["uid"]) or not can_be_attacker(u):
			return false
		used.append(u["uid"])
		var forced = entry.get("challenge", -1)
		if forced != -1:
			var d = find_unit(forced)
			if d == null or not board_ids(1 - p).has(forced) or pulled.has(forced):
				return false
			if not (has_kw(u, "challenger") or has_kw(d, "vulnerable")) or not can_be_pulled(d):
				return false
			pulled.append(forced)
		built.append({"attacker": u["uid"], "blocker": forced, "was_blocked": forced != -1, "forced": forced != -1,
			"challenged": forced != -1 and has_kw(u, "challenger"), "lane": int(entry.get("lane", -1))})
	# Oathbound: when one of your champions attacks, your Oathbound allies join the attack.
	var champion_attacks = false
	for uid in used:
		if is_champion(find_unit(uid)):
			champion_attacks = true
	if champion_attacks:
		for u in players[p]["board"]:
			if has_kw(u, "oathbound") and not used.has(u["uid"]) and can_be_attacker(u) and built.size() < MAX_BOARD:
				used.append(u["uid"])
				built.append({"attacker": u["uid"], "blocker": -1, "was_blocked": false, "forced": false})
				fx.append({"t": "keyword", "uid": u["uid"], "kw": "oathbound"})
	if field.is_empty():
		for a in built:
			a.erase("lane")
	else:   # living ground: each attacker in its lane, fighting from left to right
		built = Battlefield.line_up(built)
		used = built.map(func(a): return a["attacker"])
	var all_scout = true
	var names = []
	for uid in used:
		var attacker = find_unit(uid)
		names.append(card(attacker["card"])["name"])
		if not has_kw(attacker, "scout"):
			all_scout = false
	if all_scout and not players[p]["scout_used"]:
		players[p]["scout_used"] = true  # token is kept for one more attack
	else:
		players[p]["attack_token"] = false
	attacks = built
	attacking_player = p
	phase = "block"
	passes = 0
	priority = 1 - p
	_log("P%d: attacked with %s" % [p, ", ".join(PackedStringArray(names))])
	_count(p, "attacks", 1)
	_count(p, "attacks_round", 1)
	if players[p].has("keep"):
		SmallLands.nexus_joins(self, p)
	for i in range(used.size()):
		var uid = used[i]
		EnemyPlans.fights(self, uid)
		_queue_unit(find_unit(uid), "on_attack", {})
		_broadcast(p, "ally_attacks", {"event_unit": uid})
		_broadcast(1 - p, "enemy_attacks", {"event_unit": uid})
		# Support: an attacker helps the ally attacking to its right (the next one in the attack order).
		if i + 1 < used.size() and has_kw(find_unit(uid), "support"):
			_queue_unit(find_unit(uid), "on_support", {"event_unit": used[i + 1]})
	# Lurk: units with Lurk in hand (rules 4: and in the deck) grow each time you attack.
	var hand = players[p]["hand"]
	for i in range(hand.size()):
		if card(hand[i])["type"] == "unit" and card(hand[i]).get("keywords", []).has("lurk"):
			change_hand_card(p, i, 0, 1, 0)
	if rules >= KW_RULES:
		var deck = players[p]["deck"]
		for i in range(deck.size()):
			if card(deck[i])["type"] == "unit" and card(deck[i]).get("keywords", []).has("lurk"):
				var grown = db.with_mods(deck[i], 0, 1, 0)
				if grown != "":
					deck[i] = grown
	_resolve_events()
	return true

func _block(p, blocks):
	if phase != "block" or p != priority or p == attacking_player or not stack.is_empty():
		return false
	var used = []
	for a in attacks:
		if a["blocker"] != -1:
			used.append(a["blocker"])
	var plan = {}
	for key in blocks:
		var attacker_uid = int(key)
		var b = find_unit(blocks[key])
		var att = find_unit(attacker_uid)
		var slot = null
		for a in attacks:
			if a["attacker"] == attacker_uid:
				slot = a
		if slot == null or att == null or b == null or slot["was_blocked"]:
			return false
		if not board_ids(p).has(b["uid"]) or used.has(b["uid"]) or not can_block(b, att):
			return false
		used.append(b["uid"])
		plan[attacker_uid] = b["uid"]
	for a in attacks:
		if plan.has(a["attacker"]):
			a["blocker"] = plan[a["attacker"]]
			a["was_blocked"] = true
			var blocker = find_unit(a["blocker"])
			var blocked = find_unit(a["attacker"])
			_log("P%d: %s blocks %s" % [p, card(blocker["card"])["name"], card(blocked["card"])["name"]])
			_count(p, "blocks", 1)
			EnemyPlans.fights(self, blocker["uid"])
			TurnTide.blocked(self, p)
			_queue_unit(blocker, "on_block", {"event_unit": blocked["uid"]})
			_broadcast(p, "ally_blocks", {"event_unit": blocker["uid"]})
	if plan.is_empty():
		_log("P%d: declared no new blocks" % p)
	phase = "combat_response"
	priority = attacking_player
	# Rules 3: declaring blocks is the defender's pass, so the fight starts when the attacker passes too.
	passes = 1 if rules_at_least(3) else 0
	return true

func _pass(p, timing = []):
	if p != priority or phase == "mulligan":
		return false
	# The defender must declare blocks (possibly none) instead of passing.
	if phase == "block" and stack.is_empty() and p != attacking_player:
		return false
	if not stack.is_empty():
		var first_caster = stack[0]["player"]
		while not stack.is_empty() and phase != "over":
			_cast(stack.pop_back())
		passes = 0
		if phase == "combat_response":
			if rules_at_least(3) and _fight_left():
				# Rules 3: both sides may answer again; the fight starts when both pass in a row.
				priority = 1 - first_caster
			else:
				_resolve_combat()
		elif phase == "main":
			priority = 1 - first_caster
		elif phase == "block":
			priority = 1 - attacking_player
		return true
	if phase == "combat_response":
		if rules_at_least(3):
			passes += 1
			if passes < 2 and _fight_left():
				_log("P%d: passed" % p)
				priority = 1 - p
				return true
		_resolve_combat(timing if typeof(timing) == TYPE_ARRAY else [])
		return true
	_log("P%d: passed" % p)
	passes += 1
	if passes >= 2:
		_end_round()
	else:
		priority = 1 - p
	return true

# ---------- combat ----------
# Whether any attacker is still in the fight (rules 3: with none left there is nothing to wait for).
func _fight_left() -> bool:
	return attacks.any(func(a): return find_unit(a["attacker"]) != null)

func remove_from_combat(uid):
	var kept = []
	for a in attacks:
		if a["attacker"] == uid:
			continue
		if a["blocker"] == uid:
			a["blocker"] = -1
		kept.append(a)
	attacks = kept

func _resolve_combat(timing = []):
	var defender = 1 - attacking_player
	var pair = -1
	for a in attacks.duplicate():
		pair += 1
		if phase == "over":
			break
		var att = find_unit(a["attacker"])
		if att == null:
			continue
		_antidote_pair(att, find_unit(a["blocker"]))   # Antidote (The Forgotten One) before any strike
		if not timing.is_empty():
			_timed = Timing.of_pair(self, timing, pair, att)
		var quick = has_kw(att, "quick_attack") or challenger_first(att, a)
		var twice = has_kw(att, "double_attack")
		if quick or twice:
			_strike_attacker(a, defender)
			_check_deaths()
			att = find_unit(a["attacker"])
			var blk = find_unit(a["blocker"])
			if blk != null and att != null:
				_strike(blk, att)
			if twice and att != null and find_unit(a["attacker"]) != null:
				_strike_attacker(a, defender)
		else:
			var blk = find_unit(a["blocker"])
			var back = 0 if blk == null else strike_power(blk)
			_strike_attacker(a, defender)
			if blk != null:
				_strike(blk, att, back)
		_timed = {}
		if not field.is_empty():
			Battlefield.fought(self, a)
		_check_deaths()
		_resolve_events()
		_check_winner()
	attacks = []
	attacking_player = -1
	if phase != "over":
		phase = "main"
		passes = 0
		priority = defender

# Challenger (rules 4): strikes the enemy it pulled into the block first, as if it had Quick Attack.
func challenger_first(att, a) -> bool:
	return rules >= KW_RULES and a.get("challenged", false) and a["blocker"] != -1 and has_kw(att, "challenger")

# Overwhelm (rules 4): every hit an Overwhelm unit lands on the enemy Nexus deals 1 more.
func overwhelm_extra(att) -> int:
	return (1 if rules >= KW_RULES else 0) + kw_bonus(att, "overwhelm.extra")

func _strike_attacker(a, defender):
	var att = find_unit(a["attacker"])
	if att == null:
		return
	if att.has("mask_of"):
		shatter_mask(att)   # a Mask never deals damage: it shatters the moment it strikes
		return
	var blk = find_unit(a["blocker"])
	var flows = has_kw(att, "overwhelm") or ground_of(att) == "flood"   # what is left of the strike goes on to the Nexus
	if blk != null:
		var lethal = max(0, health_of(blk))
		var power = strike_power(att)
		var excess = 0
		var rampage = has_kw(att, "rampage")
		if flows or rampage:
			var needed = lethal + ((1 + kw_bonus(blk, "tough.amount")) if has_kw(blk, "tough") else 0)
			if has_kw(blk, "barrier"):
				needed = power
			excess = max(0, power - needed)
		_strike(att, blk, power - excess)
		if excess > 0 and rampage:
			excess = _rampage(att, blk, excess)
		if excess > 0 and flows:
			_from_unit(att)
			var over = damage_nexus(defender, excess + (overwhelm_extra(att) if has_kw(att, "overwhelm") else 0), false, att["owner"])
			deed(att, "dmg", over)
			_lifesteal(att, over)
		if has_kw(att, "impact") and power > 0:
			damage_nexus(defender, 1 + kw_bonus(att, "impact.damage"), false, att["owner"])
	elif not a["was_blocked"] or flows:
		if strike_power(att) <= 0:
			return
		var answers = players[defender].has("keep")   # a Nexus that fights (small_lands.gd)
		if answers and SmallLands.keep_has(self, defender, "quick_attack"):
			answers = false
			SmallLands.nexus_strikes(self, defender, att)
			if health_of(att) <= 0:
				return
		_strike_nexus(att, defender)
		if answers:
			SmallLands.nexus_strikes(self, defender, att)

# What a champion does by itself, for the battle's story (battle_tale.gd heroes; no rule reads it).
func deed(u, key: String, n: int):
	if tale != null and u != null and n > 0:
		var kind = db.champion_kind(u["card"])
		if kind != "":
			tale.deed(u["owner"], kind, key, n)

# The next hit on a Nexus is this unit's (only the run's story asks, battle_tale.gd).
func _from_unit(u):
	if tale != null:
		tale.from = "card:" + db.base_of(u["card"])

# A unit's strike lands on the Nexus of side `defender`: in an attack nobody blocked, or as a Team Ultimate.
func _strike_nexus(att, defender):
	var caravan = Mission.shields(self, defender)
	_from_unit(att)
	var dealt = damage_nexus(defender, strike_power(att) + (overwhelm_extra(att) if rules >= KW_RULES and has_kw(att, "overwhelm") else 0), false, att["owner"])
	fx.append({"t": "strike", "src": att["uid"], "nexus": defender, "amount": dealt, "nx": players[defender]["nexus"],
		"card": att["card"], "blade": att.get("volley", false), "p": att["owner"]})
	if caravan:
		fx[-1]["caravan"] = true   # UI: the blow lands on the caravan, not on your Nexus gem
	deed(att, "dmg", dealt)
	_lifesteal(att, dealt)
	_formidable_grows(att)
	if has_kw(att, "impact"):
		damage_nexus(defender, 1 + kw_bonus(att, "impact.damage"), false, att["owner"])
	_queue_unit(att, "on_nexus_strike", {})
	if regalia == defender:
		claim_regalia(att["owner"])   # striking the holder's Nexus takes the crown
	_count(att["owner"], "nexus_strikes", 1)
	_count(att["owner"], "nexus_strikes_round", 1)
	_broadcast(att["owner"], "ally_strikes_nexus", {"event_unit": att["uid"]})
	_after_strike(att)

# Rampage (63 new champions): the damage left over after killing the blocker hits the strongest other enemy. Returns
# what is still left after that (an Overwhelm unit sends it on to the Nexus).
func _rampage(att, blk, excess) -> int:
	var best = null
	for u in players[1 - int(att["owner"])]["board"]:
		if u["uid"] == blk["uid"] or health_of(u) <= 0:
			continue
		if best == null or power_of(u) > power_of(best):
			best = u
	if best == null:
		return excess
	var room = max(0, health_of(best)) + ((1 + kw_bonus(best, "tough.amount")) if has_kw(best, "tough") else 0)
	if has_kw(best, "barrier"):
		room = excess
	var hit = min(excess, max(1, room))
	_count(att["owner"], "rampage_damage", hit)
	fx.append({"t": "zap", "p": att["owner"], "src": att["uid"], "dst": best["uid"], "amount": hit, "kind": "hurt"})   # UI only
	damage_unit(best, hit, false)
	return excess - hit

func _strike(source, target, amount = -1):
	if source.has("mask_of"):
		shatter_mask(source)
		return
	if amount < 0:
		amount = strike_power(source)
	if strike_power(source) <= 0:
		return
	# Rivalry: double damage when striking its Rival.
	if rival_of(source) == target:
		amount *= 2
	var dealt = damage_unit(target, amount, false)
	fx.append({"t": "strike", "src": source["uid"], "dst": target["uid"], "amount": dealt, "hp": health_of(target),
		"card": source["card"], "blade": source.get("volley", false), "p": source["owner"]})
	_lifesteal(source, dealt)
	_formidable_grows(source)
	_queue_unit(source, "on_strike", {})
	_queue_unit(source, "on_strike_unit", {"event_unit": target["uid"], "event_card": target["card"]})   # Bane
	_queue_unit(target, "on_struck", {"event_unit": source["uid"]})
	if health_of(target) <= 0:
		_count(source["owner"], "ally_kills", 1)
		source["kills"] += 1
		deed(source, "kills", 1)
		if has_kw(source, "fury"):
			var fury = 2 if rules >= KW_RULES else 1
			source["power"] += fury + kw_bonus(source, "fury.power")
			source["health"] += fury + kw_bonus(source, "fury.health")
		# the card it killed (Seal copies it) and its keywords and stacks (op inherit: Vorath keeps what he kills)
		_queue_unit(source, "on_kill", {"event_card": target["card"], "event_keywords": keywords_of(target),
			"event_stacks": stack_counts(target)})
		_broadcast(source["owner"], "ally_kills", {"event_unit": source["uid"], "event_card": target["card"]})
	_after_strike(source)

# Formidable (rules 4): it grows +0|+1 each time it strikes a unit or the Nexus (it strikes with its Health).
func _formidable_grows(u):
	if rules >= KW_RULES and has_kw(u, "formidable"):
		u["health"] += 1

func _after_strike(u):
	# Applied at the next death check, so simultaneous strikes still land.
	if has_kw(u, "ephemeral"):
		u["spent"] = true

func _lifesteal(u, dealt):
	if has_kw(u, "lifesteal") and dealt > 0:
		heal_nexus(u["owner"], dealt + kw_bonus(u, "lifesteal.extra"))

# ---------- state changes ----------
func summon(p, card_id) -> Variant:
	if not has_room(p):
		return null
	# Rules 5: a champion whose kind is already in play doesn't come in (a revive, a recruit, a summon effect).
	if rules >= ONE_RULES and _kind_in_play(p, db.strip_mods(card_id)):
		_log("P%d: %s is already in play" % [p, card(db.strip_mods(card_id))["name"]])
		return null
	# Veiled (Maelis): a card with "veil" {"cost", "as"} comes in face down as its "as" stand-in, holding the real card.
	var veil = card(db.strip_mods(card_id)).get("veil", {})
	if typeof(veil) == TYPE_DICTIONARY and db.cards.has(str(veil.get("as", ""))):
		var fig = summon(p, str(veil["as"]))
		if fig != null:
			fig["veiled_card"] = db.strip_mods(card_id)
			_count(p, "veiled", 1)
		return fig
	# Stat changes made in hand become the unit's own stats; the unit uses the plain card.
	var mods = db.mods_of(card_id)
	card_id = db.strip_mods(card_id)
	var c = card(card_id)
	var u = {"uid": next_uid, "owner": p, "spent": false, "card": card_id, "power": max(0, base_stat(p, card_id, "power", mods["p"])),
		"health": max(1, base_stat(p, card_id, "health", mods["h"])),
		"power_temp": 0, "health_temp": 0, "damage": 0, "keywords": [], "stacks": {},
		"keywords_temp": [], "keywords_equip": [], "equip": "", "equip_round": 0, "rival": -1,
		"frozen": false, "stunned": false, "doomed": false, "kills": 0, "silenced": false, "forge": 0}
	_card_keywords(u, c)
	_apply_everywhere(p, u)
	next_uid += 1
	players[p]["board"].append(u)
	# Legacy: copies start with the stats this card kept from earlier battles of the adventure.
	if has_kw(u, "legacy"):
		var kept = players[p]["persist"].get("legacy", {}).get(db.base_of(card_id), {})
		u["power"] += int(kept.get("p", 0))
		u["health"] += int(kept.get("h", 0))
	mark_rival(u)
	_spot_arrival(p, u)       # Spots (The Forgotten One): a marked position springs on the unit that arrives there
	_note_keywords(1 - p, u)  # Notebook (The Forgotten One): the other side writes down this unit's keywords
	if has_kw(u, "attune"):
		players[p]["spell_mana"] = min(MAX_SPELL_MANA, players[p]["spell_mana"] + (2 if rules >= KW_RULES else 1))
		fx.append({"t": "keyword", "uid": u["uid"], "kw": "attune"})
	_queue_unit(u, "on_summon", {})
	if aim != null:
		aim.summoned(self, u)
	_broadcast(p, "ally_summoned", {"event_unit": u["uid"]})
	return u

# Removes all keywords, abilities and buffs printed on the card; stat changes and equipment stay.
func silence(u):
	u["silenced"] = true
	u["keywords"] = []
	u["keywords_temp"] = []
	u["stacks"] = {}
	u["rival"] = -1
	_log("%s is silenced" % card(u["card"])["name"])

# Returns a unit to its owner's hand as a fresh card. Equipment goes back to hand too.
func recall(u):
	var p = u["owner"]
	players[p]["board"].erase(u)
	remove_from_combat(u["uid"])
	if u["equip"] != "":
		_return_equipment(p, u["equip"], u["equip_round"])
	add_to_hand(p, u["card"])
	fx.append({"t": "gone", "uid": u["uid"], "how": "recall"})   # UI only (battle_fx.gd)
	_log("%s is recalled" % card(u["card"])["name"])
	release_captured(u)

# The discard pile (deck_viewer.gd): cards that left play other than fallen units ("dead", which revives read):
# spells cast, discards, tosses and mills, countered spells and faded Fleeting cards, as {card, how}. Public
# information on both sides, and read only by the battle's deck view: no rule looks at it.
func to_grave(p, id, how):
	if not players[p].has("grave"):
		players[p]["grave"] = []
	players[p]["grave"].append({"card": db.strip_mods(str(id)), "how": how})

# Removes a unit with no Last Breath or death triggers.
func obliterate(u):
	players[u["owner"]]["board"].erase(u)
	remove_from_combat(u["uid"])
	fx.append({"t": "gone", "uid": u["uid"], "how": "obliterate"})   # UI only (battle_fx.gd)
	_log("%s is obliterated" % card(u["card"])["name"])
	release_captured(u)

# Becomes a different card: new base stats and keywords, buffs and damage kept.
func transform(u, into, keep = false):
	# keep (The Forgotten One, growing up): the unit keeps every keyword and stack it has as well as the new card's.
	var kept_kw = u["keywords"].duplicate() if keep else []
	var kept_stacks = u["stacks"].duplicate() if keep else {}
	# A champion changing form (a stance swap) keeps the items on its card.
	if card(into).get("champion", false):
		for item_id in db.items_on(u["card"]):
			var kept = db.with_item(into, item_id)
			if kept != "":
				into = kept
	var old = card(u["card"])
	var next_card = card(into)
	_restat(u, u["card"], into)
	_card_keywords(u, next_card)
	for kw in kept_kw:
		if not u["keywords"].has(kw):
			u["keywords"].append(kw)
	for kw in kept_stacks:
		u["stacks"][kw] = max(int(u["stacks"].get(kw, 0)), int(kept_stacks[kw]))
	u["card"] = into
	u["silenced"] = false
	_log("%s transforms into %s" % [old["name"], next_card["name"]])


# Hellbreak: an ally threw its equipment (op throw_equipment). Counts "throws" and fires ally_throws.
func note_throw(p, u, gear):
	_count(p, "throws", 1)
	_broadcast(p, "ally_throws", {"event_unit": u["uid"], "event_card": gear})


# A unit carries one equipment; a replaced one goes back to its owner's hand.
func equip(u, equip_id):
	if u == null:
		return
	var p = u["owner"]
	var old_id = u["equip"]
	var old_round = u["equip_round"]
	u["equip"] = equip_id
	u["equip_round"] = round_num
	u["keywords_equip"] = card(equip_id).get("keywords", []).duplicate()
	if old_id != "":
		u["forge"] = 0   # Forging belongs to the equipment that was on the unit
		_return_equipment(p, old_id, old_round)
		# Swapping equipment never kills the wearer.
		var max_health = u["health"] + u["health_temp"] + equip_bonus(u, "health")
		u["damage"] = min(u["damage"], max(0, max_health - 1))
	_log("P%d: equipped %s on %s" % [p, card(equip_id)["name"], card(u["card"])["name"]])
	_count(p, "allies_equipped", 1)
	_queue_unit(u, "on_equip", {"event_card": equip_id})
	_broadcast(p, "ally_equipped", {"event_unit": u["uid"], "event_card": equip_id})

# The hand index of an equipment card op equip_from_hand may put on a unit (-1 for none): pick costliest|cheapest|
# newest|random, subtype narrows it, `worn` (the unit's own equipment) is skipped, and so are copies already played
# this round (equip_locked).
func pick_hand_equipment(p, pick, subtype, worn) -> int:
	var hand = players[p]["hand"]
	var ok = []
	for i in range(hand.size()):
		var c = card(hand[i])
		var clean = db.strip_mods(hand[i])
		if c.get("type", "") != "equipment" or (worn != "" and clean == db.strip_mods(worn)):
			continue
		if subtype != "" and not c.get("subtypes", []).has(subtype):
			continue
		if _hand_count(p, clean) <= int(players[p]["equip_locked"].get(clean, 0)):
			continue
		ok.append(i)
	if ok.is_empty():
		return -1
	match pick:
		"random":
			return ok[rng.next_int(ok.size())]
		"newest":
			return ok[ok.size() - 1]
	var best = ok[0]
	for i in ok:
		var cost = int(card(hand[i]).get("cost", 0))
		var best_cost = int(card(hand[best]).get("cost", 0))
		if (pick == "cheapest" and cost < best_cost) or (pick != "cheapest" and cost > best_cost):
			best = i
	return best

# Takes a unit's equipment off (op unequip). into: "hand" (back to its owner's hand), "destroy" (gone for good) or
# "steal" (into the hand of `taker`). The unit loses what the equipment gave it, so it can die of lost Health.
func unequip(u, into = "hand", taker = -1) -> bool:
	if u == null or u["equip"] == "":
		return false
	var p = u["owner"]
	var gear = u["equip"]
	var gear_round = u["equip_round"]
	u["equip"] = ""
	u["equip_round"] = 0
	u["keywords_equip"] = []
	u["forge"] = 0   # Forging belongs to the equipment
	match into:
		"destroy":
			_log("%s's %s is destroyed" % [card(u["card"])["name"], card(gear)["name"]])
		"steal":
			var to = 1 - p if taker < 0 else taker
			if players[to]["hand"].size() >= MAX_HAND:
				_log("P%d: hand full; %s is lost" % [to, card(gear)["name"]])
			else:
				players[to]["hand"].append(gear)
				_log("P%d: takes %s from %s" % [to, card(gear)["name"], card(u["card"])["name"]])
		_:
			_return_equipment(p, gear, gear_round)
			_log("%s's %s goes back to hand" % [card(u["card"])["name"], card(gear)["name"]])
	return true

# Armed: the card prints a keyword whose definition has "plant_when_drawn": true and is a landmark.
func _armed(id) -> bool:
	var c = card(id)
	if c.get("type", "") != "landmark":
		return false
	for kw in c.get("keywords", []):
		if db.keywords.get(kw, {}).get("plant_when_drawn", false):
			return true
	return false

# Recur: a follower with a keyword whose definition has "recur": true (astra_rev:recur). Champions never recur.
func _recurs(u) -> bool:
	if card(u["card"]).get("champion", false):
		return false
	for kw in keywords_of(u):
		if db.keywords.get(kw, {}).get("recur", false):
			return true
	return false

# Reliquary (op pass_equipment): the equipment a dying ally wore (back in its owner's hand by now) is taken out of the
# hand again and equipped to `u` for free, and `u` gets +power|+health. Returns false when it isn't in hand any more.
func pass_equipment(p, gear, u, power, health) -> bool:
	if gear == "" or u == null or u["owner"] != p:
		return false
	var hand = players[p]["hand"]
	var at = hand.rfind(gear)
	if at == -1:
		return false
	hand.remove_at(at)
	var locked = players[p]["equip_locked"]
	if int(locked.get(gear, 0)) > 0:
		locked[gear] = int(locked[gear]) - 1
	u["power"] += power
	u["health"] += health
	equip(u, gear)
	_count(p, "equipment_passed", 1)
	_log("P%d: %s passes to %s" % [p, card(gear)["name"], card(u["card"])["name"]])
	return true

func _return_equipment(p, equip_id, equipped_round):
	if players[p]["hand"].size() >= MAX_HAND:
		_log("P%d: hand full; %s is lost" % [p, card(equip_id)["name"]])
		return
	players[p]["hand"].append(equip_id)
	# Each equipment can be played at most once per round.
	if equipped_round == round_num:
		var locked = players[p]["equip_locked"]
		locked[equip_id] = locked.get(equip_id, 0) + 1

func place_landmark(p, card_id) -> Variant:
	if not has_room(p):
		return null
	# Terrain (Raskol): one Terrain at a time on the whole table; a new one levels every other.
	if card(card_id).get("subtypes", []).has("terrain"):
		for side in range(2):
			for old in players[side]["landmarks"].duplicate():
				if card(old["card"]).get("subtypes", []).has("terrain"):
					destroy_landmark(old)
		_count(p, "terrains", 1)
	var l = {"uid": next_uid, "owner": p, "card": card_id, "countdown": card(card_id).get("countdown", -1)}
	next_uid += 1
	players[p]["landmarks"].append(l)
	_queue_landmark(l, "on_summon", {})
	return l

func advance_countdown(l, amount):
	if l == null or amount <= 0 or l["countdown"] <= 0 or find_landmark(l["uid"]) == null:
		return
	l["countdown"] = max(0, l["countdown"] - amount)
	fx.append({"t": "countdown", "uid": l["uid"], "p": l["owner"], "card": l["card"], "left": l["countdown"]})   # UI only
	if l["countdown"] > 0:
		return
	var p = l["owner"]
	_log("P%d: %s finished its countdown" % [p, card(l["card"])["name"]])
	_count(p, "countdowns_completed", 1)
	_count(p, "countdowns_round", 1)
	_queue_landmark(l, "on_countdown", {})
	_broadcast(p, "ally_countdown_completes", {"event_card": l["card"]})
	destroy_landmark(l)

func destroy_landmark(l):
	if l == null or find_landmark(l["uid"]) == null:
		return
	_queue_landmark(l, "on_death", {})
	players[l["owner"]]["landmarks"].erase(l)
	_broadcast(l["owner"], "landmark_destroyed", {"event_card": l["card"]})

func add_to_hand(p, card_id):
	if players[p]["hand"].size() < MAX_HAND:
		players[p]["hand"].append(card_id)

# Rules 9: this side's deck fills up again whenever it runs dry (side config "top_up"), so it never runs out of cards.
func never_dry(p) -> bool:
	return players[p].has("top_up")

# An empty deck that never runs dry gets its next cards, a random handful of the starting deck. It happens as soon as
# the last card is gone (_settle), and in the middle of a longer draw (draw_card).
func _top_up(p):
	var pl = players[p]
	if not pl["deck"].is_empty() or phase == "over":
		return
	var at = pl.get("top_ups", [round_num, 0])   # [round, times in it]
	if int(at[0]) != round_num:
		at = [round_num, 0]
	if at[1] >= TOP_UPS_A_ROUND:
		return   # the next cards come next round; until then a draw finds nothing, and that costs nothing
	pl["top_ups"] = [round_num, at[1] + 1]
	pl["refills"] = int(pl.get("refills", 0)) + 1
	var back = pl["refill_from"].duplicate()
	rng.shuffle(back)
	pl["deck"] = back.slice(0, int(pl["top_up"]))
	_log("P%d: the deck ran dry - %d cards from the starting deck return" % [p, pl["deck"].size()])
	for id in pl["deck"]:
		fx.append({"t": "cards", "how": "top_up", "p": p, "card": db.strip_mods(id)})   # UI only

# `quiet`: opening hands and mulligans do not count as draws for triggers.
# `wanted`: draw the first copy of that card in the deck instead of the top card (nothing if there is none).
func draw_card(p, quiet = false, wanted = ""):
	var pl = players[p]
	if never_dry(p):
		if wanted == "":
			_top_up(p)
	elif pl["deck"].is_empty() and wanted == "" and pl.has("refill_from") and not pl.get("refilled", false):
		# Power dials (deck_refill) and the adventure's spare deck (rules 7): the first time the deck runs dry, cards
		# from the starting deck come back once.
		# Balanced fights last longer than a 20-card deck was built for, so it never loses a battle it is winning that way.
		pl["refilled"] = true
		var back = pl["refill_from"].duplicate()
		rng.shuffle(back)
		pl["deck"] = back.slice(0, int(pl.get("refill_count", dial_rule(p, "deck_refill", 0))))
		_log("P%d: the deck ran dry - %d cards from the starting deck return" % [p, pl["deck"].size()])
	if pl["deck"].is_empty():
		if wanted == "" and not pl.get("draw_safe", false) and not never_dry(p):
			pl["decked"] = true
		return
	var at = 0
	if wanted != "":
		at = -1
		for i in range(pl["deck"].size()):
			if db.base_of(pl["deck"][i]) == wanted or pl["deck"][i] == wanted:
				at = i
				break
		if at == -1:
			return
	var id = pl["deck"].pop_at(at)
	# Talismans are used the moment they are drawn (free, with an ally on board) and replaced with another draw.
	# Opening hands and mulligans skip them: they go to the bottom of the deck.
	if card(id).get("talisman", false) and (quiet or not pl["board"].is_empty()):
		if quiet:
			pl["deck"].append(id)
			if pl["deck"].any(func(x): return not card(x).get("talisman", false)):
				draw_card(p, quiet, wanted)
			return
		_count(p, "talismans_drawn", 1)
		_log("P%d draws a Talisman" % p)
		Effects.run_list(self, card(id).get("effects", []), {"player": p, "source": -1, "event_card": id}, 1)
		draw_card(p, quiet, wanted)
		return
	# Chimes (card field "chime", Celandine's deck) ring the moment they are drawn: their effects run for the drawer,
	# then the drawer draws again (only while a card that is not a Chime is left, so a deck of Chimes never decks
	# you). Opening hands put them at the bottom.
	if card(id).get("chime", false):
		if quiet:
			pl["deck"].append(id)
			if pl["deck"].any(func(x): return not card(x).get("chime", false)):
				draw_card(p, quiet, wanted)
			return
		ring_chime(p, id)
		# chime_pull N: a drawn Chime pulls N more Chimes from anywhere in the deck, and they ring too (they pull none).
		for i in range(int(card(id).get("chime_pull", 0))):
			var others = []
			for j in range(pl["deck"].size()):
				if card(pl["deck"][j]).get("chime", false):
					others.append(j)
			if others.is_empty():
				break
			ring_chime(p, pl["deck"].pop_at(others[rng.next_int(others.size())]))
		if pl["deck"].any(func(x): return not card(x).get("chime", false)):
			draw_card(p, quiet)   # a wanted Chime was this one; the replacement is the top card
		return
	# Hex cards (card field "hex") planted by the opponent go off when drawn: their effects run for the player who
	# planted them (the opponent of the drawer), then the drawer draws again. Opening hands put them at the bottom.
	if card(id).get("hex", false):
		if quiet:
			pl["deck"].append(id)
			if pl["deck"].any(func(x): return not card(x).get("hex", false)):
				draw_card(p, quiet, wanted)
			return
		_count(1 - p, "hexes_burst", 1)
		_log("P%d draws a Hex: %s" % [p, card(id)["name"]])
		Effects.run_list(self, card(id).get("effects", []), {"player": 1 - p, "source": -1, "event_card": id}, 1)
		_broadcast(1 - p, "hex_bursts", {"event_card": id})
		draw_card(p, quiet, wanted)
		return
	# Armed (a keyword whose definition has "plant_when_drawn", expansion1:armed): a landmark that plants itself on the
	# board the moment it is drawn. With no room it goes to hand, unless the counter "bombs_go_off_when_jammed" is set:
	# then it goes off at once (its When my countdown ends effects run and it counts as a countdown that ended).
	if not quiet and _armed(id):
		if has_room(p):
			var al = place_landmark(p, id)
			_count(p, "bombs_planted", 1)
			fx.append({"t": "keyword", "uid": al["uid"], "kw": "armed"})   # UI only
			_log("P%d: %s is drawn and plants itself" % [p, card(id)["name"]])
			_broadcast(p, "card_drawn", {"event_card": id})
			_broadcast(1 - p, "enemy_draws", {})
			return
		if int(pl["counters"].get("bombs_go_off_when_jammed", 0)) > 0:
			_log("P%d: no room for %s; it goes off at once" % [p, card(id)["name"]])
			_count(p, "countdowns_completed", 1)
			_count(p, "countdowns_round", 1)
			_queue_abilities(id, "on_countdown", {}, p, -1, "jam%d" % next_uid)
			next_uid += 1
			_broadcast(p, "ally_countdown_completes", {"event_card": id})
			return
	# Climb (Maddoc): a war beast that is drawn bursts out at once (it is the card you drew).
	if not quiet and card(id).has("climbs") and has_room(p) and SmallLands.burst(self, p, id):
		return
	# Recur: a follower that went back to the top of the deck on death comes straight back into play when drawn.
	if not quiet and pl.get("recurring", []).has(id) and has_room(p):
		pl["recurring"].erase(id)
		var ru = summon(p, id)
		if ru != null:
			_count(p, "recurs", 1)
			fx.append({"t": "keyword", "uid": ru["uid"], "kw": "recur"})   # UI only
			_log("P%d: %s recurs" % [p, card(id)["name"]])
			_broadcast(p, "ally_recurs", {"event_unit": ru["uid"], "event_card": id})
			return
	if pl["hand"].size() < MAX_HAND:
		pl["hand"].append(id)
		if not quiet:
			_count(p, "cards_drawn", 1)
			_broadcast(p, "card_drawn", {"event_card": id})
			_broadcast(1 - p, "enemy_draws", {})
	else:
		_log("P%d: hand full; a card is obliterated" % p)
		if not quiet:
			_broadcast(1 - p, "enemy_overdraws", {})

# Cards made by effects (Create, copies, Conjure). Augment allies grow each time.
# fleeting: the card arrives Fleeting (it leaves the hand at Round End if it was not played).
func create_in_hand(p, card_id, fleeting = false):
	if fleeting:
		var fid = db.with_fleeting(card_id)
		if fid != "":
			card_id = fid
	if not db.materialize(card_id) or players[p]["hand"].size() >= MAX_HAND:
		return
	players[p]["hand"].append(card_id)
	_count(p, "cards_created", 1)
	for u in players[p]["board"]:
		if has_kw(u, "augment"):
			u["power"] += 1
			if rules >= KW_RULES:
				u["health"] += 1
	_broadcast(p, "card_created", {"event_card": card_id})

# Event hooks used by Effects for heals and Frostbite.
# amount is how much was healed (value event_amount); uid -1 is the Nexus.
func healed(p, uid, amount = 0):
	_broadcast(p, "you_heal", {"event_unit": uid, "amount": amount})

func frostbit_enemy(p, uid):
	_broadcast(p, "enemy_frostbitten", {"event_unit": uid})

# Changes a card in hand (cost, power, health); see CardDB.with_mods.
func change_hand_card(p, index, cost, power, health):
	var hand = players[p]["hand"]
	if index < 0 or index >= hand.size():
		return
	var id = db.with_mods(hand[index], cost, power, health)
	if id != "":
		hand[index] = id
		if cost != 0 or power != 0 or health != 0:
			fx.append({"t": "hand", "p": p, "index": index, "cost": cost, "power": power, "health": health})   # UI only

# Changes the cost of cards still in the deck (only copies of `only`, or all when it is ""), for this battle.
func change_deck_cards(p, only, cost):
	var deck = players[p]["deck"]
	for i in range(deck.size()):
		if only == "" or db.base_of(deck[i]) == only:
			var id = db.with_mods(deck[i], cost, 0, 0)
			if id != "":
				deck[i] = id

func discard(p, amount, pick = "cheapest"):
	var hand = players[p]["hand"]
	for n in range(amount):
		if hand.is_empty():
			return
		var i = 0
		match pick:
			"random":
				i = rng.next_int(hand.size())
			"costliest", "cheapest":
				for k in range(hand.size()):
					var ck = card(hand[k])["cost"]
					var ci = card(hand[i])["cost"]
					if (pick == "costliest" and ck > ci) or (pick == "cheapest" and ck < ci):
						i = k
		var id = hand[i]
		hand.remove_at(i)
		to_grave(p, id, "discard")
		fx.append({"t": "cards", "how": "discard", "p": p, "card": db.strip_mods(id)})   # UI only (battle_fx.gd)
		_log("P%d: discarded %s" % [p, card(id)["name"]])
		_count(p, "cards_discarded", 1)
		_count(1 - p, "enemy_discards", 1)
		_broadcast(p, "card_discarded", {"event_card": db.strip_mods(id)})
		_broadcast(1 - p, "enemy_discards", {"event_card": db.strip_mods(id)})

# Toss: obliterates non-champion cards from the bottom of the deck.
func toss(p, amount):
	var deck = players[p]["deck"]
	var i = deck.size() - 1
	var done = 0
	while i >= 0 and done < amount:
		if not card(deck[i]).get("champion", false):
			to_grave(p, deck[i], "toss")
			deck.remove_at(i)
			done += 1
		i -= 1
	if done > 0:
		_count(p, "cards_tossed", done)
		_log("P%d: tossed %d" % [p, done])

# Forge: the unit's equipment gets +N|+0 (a unit with no equipment gets it itself).
func forge(u, amount):
	if u["equip"] != "":
		u["forge"] = u.get("forge", 0) + amount
	else:
		u["power"] += amount
	_count(u["owner"], "forges", 1)
	_broadcast(u["owner"], "ally_forged", {"event_unit": u["uid"]})

# Casts the spell from a spell_cast event again, on the same target. Copies never count as casts
# and cannot copy themselves, so a copy can never chain into more copies.
func copy_spell(p, ctx):
	if ctx.get("copy", false) or not db.cards.has(ctx.get("event_card", "")):
		return
	var c = card(ctx["event_card"])
	if c["type"] != "spell":
		return
	var t = ctx.get("event_target", -1)
	var copy_ctx = {"player": p, "source": -1, "target": t, "copy": true, "spell": true}
	var many = ctx.get("event_targets", [])
	if rules_at_least(3) and typeof(many) == TYPE_ARRAY and many.size() > 1:
		# Rules 3: a copy of a multi-target spell keeps every pick; picks that are gone drop out (-1), and the copy
		# fizzles only when none is left.
		var kept = many.map(func(x): return x if typeof(x) != TYPE_INT or x < 0 or find_unit(x) != null or find_landmark(x) != null else -1)
		if kept.all(func(x): return typeof(x) == TYPE_INT and x == -1):
			_log(c["name"] + " copy fizzles")
			return
		copy_ctx["targets"] = kept
		copy_ctx["target"] = kept[0]
	elif needs_target(c) and typeof(t) == TYPE_INT and find_unit(t) == null and find_landmark(t) == null:
		_log(c["name"] + " copy fizzles")
		return
	_log("P%d: casts a copy of %s" % [p, c["name"]])
	Effects.run_list(self, c["effects"], copy_ctx, 1)

# Saga (63 new champions batch 2): cast the last spell you cast this round again, free, on the same targets
# (a copy: it never counts as a cast and can't be sung again). Nothing happens when no spell was cast this round.
func sing_saga(p):
	var s = players[p].get("saga", {})
	if typeof(s) != TYPE_DICTIONARY or s.is_empty():
		return
	players[p].erase("saga")
	_count(p, "sagas", 1)
	copy_spell(p, s.duplicate(true))

# Foresee N: look at the top N cards of your deck and choose one to put on top.
func foresee(p, amount):
	var deck = players[p]["deck"]
	var n = min(max(0, amount), deck.size())
	_count(p, "foresees", 1)
	_broadcast(p, "foreseen", {})
	if n >= 2:
		_ask(p, "top", deck.slice(0, n))

# Conjure: choose one of three different cards (optionally of a type, subtype or at most a cost) to create.
func conjure(p, card_type, subtype, max_cost, tokens = false):
	var pool = []
	for id in db.content_card_ids():
		var c = card(id)
		# tokens: true lets a subtype's tokens in (Odran's Spirit Calls); only with a subtype, never for a plain Conjure
		if (c.get("token", false) and not (tokens and subtype != "")) or c.get("champion", false) or c.get("level", 1) > 1 or c.get("enemy_only", false) or c.get("loot", false) or c.has("star_set"):   # (star_set: a spare star set's own card)
			continue
		if card_type != "" and c["type"] != card_type:
			continue
		if subtype != "" and not c.get("subtypes", []).has(subtype):
			continue
		if max_cost >= 0 and c["cost"] > max_cost:
			continue
		pool.append(id)
	pool.sort()
	var options = []
	while not pool.is_empty() and options.size() < CONJURE_OPTIONS:
		options.append(pool.pop_at(rng.next_int(pool.size())))
	if options.size() == 1:
		create_in_hand(p, options[0])
	elif options.size() > 1:
		_ask(p, "create", options)

# Legacy: each Legacy unit's card remembers the Power and Health it has above its printed stats
# (the best seen this adventure, capped). Kept in persist, so it carries to the next battle of the run.
func _store_legacy():
	for p in range(players.size()):
		# Outfit: the best ladder item on each card is kept for the adventure (AdventureRun applies it after a win).
		var best = ItemRarity.best_items(self, p)
		if not best.is_empty():
			var kept = players[p]["persist"].get("outfit", {})
			for key in best:
				var old_item = str(kept.get(key, ""))
				if old_item == "" or ItemRarity.rank(db.items[best[key]].get("rarity")) > ItemRarity.rank(db.items.get(old_item, {}).get("rarity")):
					kept[key] = best[key]
			players[p]["persist"]["outfit"] = kept
		for u in players[p]["board"]:
			if not has_kw(u, "legacy"):
				continue
			var c = card(u["card"])
			var gained_p = clamp(u["power"] - base_stat(p, u["card"], "power"), 0, LEGACY_CAP)
			var gained_h = clamp(u["health"] - base_stat(p, u["card"], "health"), 0, LEGACY_CAP)
			if not players[p]["persist"].has("legacy"):
				players[p]["persist"]["legacy"] = {}
			var store = players[p]["persist"]["legacy"]
			var key = db.base_of(u["card"])
			var old = store.get(key, {"p": 0, "h": 0})
			store[key] = {"p": max(int(old.get("p", 0)), gained_p), "h": max(int(old.get("h", 0)), gained_h)}

# Summons a fresh copy of a card (Afterimage): optionally Ephemeral and without one keyword (so it can't copy itself again).
func summon_copy(p, card_id, ephemeral, without) -> Variant:
	if card_id == "" or not db.materialize(card_id):
		return null
	var u = summon(p, db.strip_mods(card_id))
	if u == null:
		return null
	if without != "":
		_remove_kw(u, without)
	if ephemeral and not has_kw(u, "ephemeral"):
		u["keywords"].append("ephemeral")
	return u

# Pop (Hollow Carnival): op balloon summons a Balloon (a card with "balloon": true) that remembers the card it copies
# (unit field pop_of). When a Balloon dies it pops: counter "pops", the copied card's When summoned / When played
# abilities go off again for the Balloon's owner (no "self": the Balloon is gone), then trigger balloon_pops.
func make_balloon(p, of_card, balloon_card) -> Variant:
	if balloon_card == "" or not db.materialize(balloon_card):
		return null
	var b = summon(p, balloon_card)
	if b != null and of_card != "" and not card(db.base_of(of_card)).get("balloon", false):
		b["pop_of"] = db.base_of(db.strip_mods(of_card))
	return b

func _pop(u):
	var p = u["owner"]
	_count(p, "pops", 1)
	_log("P%d: a Balloon pops" % p)
	fx.append({"t": "keyword", "uid": u["uid"], "kw": "balloon"})   # UI only
	var of = str(u.get("pop_of", ""))
	if of != "" and db.materialize(of):
		for trigger in ["on_summon", "on_play"]:
			_queue_abilities(of, trigger, {"event_card": of}, p, -1, "pop%d:%s" % [u["uid"], of])
	_broadcast(p, "balloon_pops", {"event_card": of if of != "" else u["card"]})

# Mantle: a unit takes the keywords (and stacks) that a dead unit had.
# helpful: only keywords a Notebook could give (no harmful ones, no Ephemeral or marks of what a unit is).
func inherit(u, keywords, stacks, helpful = false):
	if u == null:
		return
	for kw in keywords:
		if helpful and (NOT_GIVEN.has(kw) or db.keywords.get(kw, {}).get("harmful", false) or db.keywords.get(kw, {}).get("antidote", false)):
			continue
		if is_stacking(kw):
			add_stacks(u, kw, int(stacks.get(kw, 1)))
		elif not u["keywords"].has(kw):
			u["keywords"].append(kw)

# Graft: the donor is obliterated (no Last Breath) and the receiver gains its Power, Health and keywords for good.
# Equipment goes back to hand; equipment and Ephemeral are not passed on (stacks move as stacks, not as stats). Counts "grafts", then ally_grafted.
func graft(donor, receiver):
	if donor == null or receiver == null or donor == receiver or donor["owner"] != receiver["owner"]:
		return
	var p = donor["owner"]
	var pw = max(0, donor["power"] + donor["power_temp"])
	var hp = max(0, donor["health"] + donor["health_temp"] - donor["damage"])
	var kws = []
	for kw in donor["keywords"] + donor["keywords_temp"]:
		if kw != "ephemeral" and not kws.has(kw):
			kws.append(kw)
	var stacks = donor.get("stacks", {}).duplicate()
	for kw in stacks:
		if not kws.has(kw):
			kws.append(kw)
	players[p]["board"].erase(donor)
	remove_from_combat(donor["uid"])
	if donor["equip"] != "":
		_return_equipment(p, donor["equip"], donor["equip_round"])
	receiver["power"] += pw
	receiver["health"] += hp
	inherit(receiver, kws, stacks)
	_log("%s is grafted into %s" % [card(donor["card"])["name"], card(receiver["card"])["name"]])
	_count(p, "grafts", 1)
	_broadcast(p, "ally_grafted", {"event_unit": receiver["uid"]})

# Seize: takes control of an enemy unit (it keeps its stats, damage and equipment).
func steal_unit(p, u, until = "", mark = ""):
	if u == null or u["owner"] == p or not has_room(p):
		return
	if mark != "" and not u["keywords_temp"].has(mark):
		u["keywords_temp"].append(mark)
	# Borrowed (Strings): the unit goes home at Round End (return_borrowed). Counter units_borrowed.
	if until == "round_end":
		if not u.has("borrowed_from"):
			u["borrowed_from"] = u["owner"]
		_count(p, "units_borrowed", 1)
	players[u["owner"]]["board"].erase(u)
	remove_from_combat(u["uid"])
	u["owner"] = p
	u["rival"] = -1
	players[p]["board"].append(u)
	mark_rival(u)
	_count(p, "units_stolen", 1)
	_count(p, "cards_stolen", 1)
	fx.append({"t": "turn", "uid": u["uid"], "how": "seize"})   # UI only (battle_fx.gd)
	_log("P%d: seized %s" % [p, card(u["card"])["name"]])
	_broadcast(p, "you_steal", {"event_unit": u["uid"], "event_card": u["card"]})

# Round End: borrowed units go back to the side they were taken from (a unit with no room there is lost).
func return_borrowed():
	for p in range(2):
		for u in players[p]["board"].duplicate():
			if not u.has("borrowed_from"):
				continue
			var home = int(u["borrowed_from"])
			u.erase("borrowed_from")
			if home == p:
				continue
			players[p]["board"].erase(u)
			remove_from_combat(u["uid"])
			u["rival"] = -1
			if players[home]["board"].size() + players[home]["landmarks"].size() >= MAX_BOARD:
				_log("%s has nowhere to go home to" % card(u["card"])["name"])
				players[home]["dead"].append(u["card"])
				continue
			u["owner"] = home
			players[home]["board"].append(u)
			fx.append({"t": "turn", "uid": u["uid"], "how": "home"})   # UI only (battle_fx.gd)
			_log("%s goes home" % card(u["card"])["name"])

# Invert: Power and Health trade places. Damage is healed first and this round's buffs fold into the new
# numbers (counter inverts for the player who did it; trigger you_invert). A 0-Power unit becomes 0 Health and dies.
func swap_stats(u, p):
	fx.append({"t": "turn", "uid": u["uid"], "how": "invert"})   # UI only (battle_fx.gd)
	var pw = power_of(u)
	var hp = health_of(u)
	u["damage"] = 0
	u["power_temp"] = 0
	u["health_temp"] = 0
	u["power"] += hp - plain_power(u)
	u["health"] += pw - health_of(u)
	_count(p, "inverts", 1)
	_log("%s is inverted (%d|%d)" % [card(u["card"])["name"], power_of(u), health_of(u)])
	_broadcast(p, "you_invert", {"event_unit": u["uid"]})

# Moves a unit to the other side of the board (Fickle). Fires ally_joins for its new side.
func switch_side(u):
	var to = 1 - u["owner"]
	if not has_room(to):
		return
	players[u["owner"]]["board"].erase(u)
	remove_from_combat(u["uid"])
	u["owner"] = to
	u["rival"] = -1
	players[to]["board"].append(u)
	mark_rival(u)
	_count(to, "units_joined", 1)
	fx.append({"t": "turn", "uid": u["uid"], "how": "cross"})   # UI only (battle_fx.gd)
	_log("P%d: %s crosses over" % [to, card(u["card"])["name"]])
	_broadcast(to, "ally_joins", {"event_unit": u["uid"], "event_card": u["card"]})

# Gestate: at Round Start each card in hand with a keyword that has "hand_growth" {power, health, counter}
# grows (a hand change, CardDB.with_mods). The counter (default "gestated") counts each growth.
func _grow_hand(p):
	var hand = players[p]["hand"]
	for i in range(hand.size()):
		for kw in card(hand[i]).get("keywords", []):
			var grow = db.keywords.get(kw, {}).get("hand_growth", {})
			if grow.is_empty():
				continue
			change_hand_card(p, i, int(grow.get("cost", 0)), int(grow.get("power", 0)), int(grow.get("health", 0)))
			_count(p, str(grow.get("counter", "gestated")), 1)

# Fickle: at Round Start each Fickle unit crosses to the other side if that side has fewer units, and stops being
# Fickle (a unit defects once). A side with a unit whose card has "fickle_anchor" keeps its own Fickle units.
func _fickle_drift():
	for p in range(2):
		if players[p]["board"].any(func(x): return card(x["card"]).get("fickle_anchor", false)):
			continue
		for u in players[p]["board"].duplicate():
			if u["owner"] == p and has_kw(u, "fickle") and players[1 - p]["board"].size() < players[p]["board"].size() and has_room(1 - p):
				fx.append({"t": "keyword", "uid": u["uid"], "kw": "fickle"})
				_remove_kw(u, "fickle")
				switch_side(u)

# Reflect: summons a glass copy of u on the enemy's board (u's current Power, 1 Health, no abilities, Vulnerable).
# When it dies, u gains u's Power and Health as they were when it was cast (see _shatter).
# Player counter small_reflections: the copy has 1 Power too but still pays out in full.
func reflect(u) -> Variant:
	if u == null or u.has("reflection_of"):
		return null
	var foe = 1 - u["owner"]
	var r = summon(foe, REFLECTION_CARD)
	if r == null:
		return null
	var pw = power_of(u)
	var hp = max(1, health_of(u))
	var small = int(players[u["owner"]]["counters"].get("small_reflections", 0)) > 0
	r["power"] = 1 if small else pw
	r["health"] = 1
	r["reflection_of"] = u["uid"]
	r["reflector"] = u["owner"]
	r["pays"] = [pw, hp]
	_log("%s casts its Reflection" % card(u["card"])["name"])
	return r

# A Reflection died: its original (if still on its side) grows by the Reflection's stats and its owner draws 1.
func _shatter(r):
	var p = int(r.get("reflector", 1 - r["owner"]))
	var orig = find_unit(r["reflection_of"])
	var info = {"event_unit": -1, "event_card": ""}
	if orig != null and orig["owner"] == p:
		orig["power"] += int(r["pays"][0])
		orig["health"] += int(r["pays"][1])
		info = {"event_unit": orig["uid"], "event_card": orig["card"]}
	_count(p, "reflections_shattered", 1)
	_log("A Reflection shatters")
	draw_card(p)
	_broadcast(p, "reflection_shatters", info)

# ---------- Masquerade (Sabine) ----------
# A Masquerade unit summons Masks: copies with its card, stats and keywords that have no abilities. A Mask never deals
# damage: it shatters (and its owner counts a Ruse) when it strikes, is dealt damage or is targeted by an enemy effect.
# Nothing in the battle data marks a Mask for the enemy except u["mask_of"], which the AI never reads.
func masquerade(u, count = 2):
	if u == null or u.has("mask_of"):
		return
	var p = u["owner"]
	for i in range(count):
		if not has_room(p):
			return
		var m = u.duplicate(true)
		m["uid"] = next_uid
		next_uid += 1
		m["mask_of"] = u["uid"]
		m["damage"] = 0
		m["equip"] = ""
		m.erase("captured")
		m["spent"] = false
		# a Mask takes a random slot, so the real unit does not always sit first
		players[p]["board"].insert(rng.next_int(players[p]["board"].size() + 1), m)
	_count(p, "masks_made", count)
	_log("P%d: %s and its Masks" % [p, card(u["card"])["name"]])

func shatter_mask(m):
	if m.get("shattered", false):
		return
	m["shattered"] = true
	m["doomed"] = true
	_count(m["owner"], "ruses", 1)
	_log("A Mask shatters")
	_broadcast(m["owner"], "mask_shatters", {"event_unit": m["mask_of"]})

func _mask_leaves(m):
	var p = m["owner"]
	players[p]["board"].erase(m)
	if attacking_player != -1:
		for a in attacks:
			if a["blocker"] == m["uid"]:
				a["blocker"] = -1
	if not m.get("shattered", false):
		_count(p, "ruses", 1)
		_broadcast(p, "mask_shatters", {"event_unit": m["mask_of"]})

# ---------- Knot (Tessaly) ----------
# Ties hand cards into one Knot card (CardDB.with_knot). pick: "cheapest" (the two cheapest), "unit_and_spell"
# (the cheapest unit and the cheapest spell). Only plain content cards are tied, at most one that needs a target.
func knot_hand(p, pick = "cheapest"):
	var hand = players[p]["hand"]
	var ok = []
	for i in range(hand.size()):
		var id = str(hand[i])
		if db.cards.has(id) and db.knot_part_ok(id):
			ok.append(i)
	ok.sort_custom(func(a, b): return card(hand[a])["cost"] < card(hand[b])["cost"] or (card(hand[a])["cost"] == card(hand[b])["cost"] and a < b))
	var chosen = []
	if pick == "unit_and_spell":
		for want in ["unit", "spell"]:
			for i in ok:
				if card(hand[i])["type"] == want and not chosen.has(i):
					chosen.append(i)
					break
	for i in ok:
		if chosen.size() >= 2:
			break
		if not chosen.has(i) and not (chosen.size() == 1 and needs_target(card(hand[chosen[0]])) and needs_target(card(hand[i]))):
			chosen.append(i)
	if chosen.size() < 2:
		return
	chosen.sort()
	var parts = [hand[chosen[0]], hand[chosen[1]]]
	var knot = db.with_knot(parts)
	if knot == "":
		return
	hand.remove_at(chosen[1])
	hand.remove_at(chosen[0])
	hand.append(knot)
	_count(p, "knots_tied", 1)
	_log("P%d: ties a Knot" % p)

# ---------- Cadence (Kesh) ----------
# Each card you play is compared with the card you played in the same place last round (first with first...). Same card
# type: it is On the Beat (players[p]["on_beat"] is true while it resolves; condition on_beat). Counter beat_wild > 0 makes
# the next card On the Beat whatever its type. Three On the Beat in one round: a Drumroll (trigger drumroll).
# Would this card be On the Beat if played now? (The AI checks this.)
func would_be_on_beat(p, c):
	var pl = players[p]
	var i = pl.get("song", []).size()
	var last = pl.get("song_last", [])
	return int(pl["counters"].get("beat_wild", 0)) > 0 or (i < last.size() and last[i] == c["type"])

func _cadence(p, c):
	var pl = players[p]
	var song = pl.get("song", [])
	var last = pl.get("song_last", [])
	var i = song.size()
	var wild = int(pl["counters"].get("beat_wild", 0)) > 0
	var beat = wild or (i < last.size() and last[i] == c["type"])
	if wild:
		pl["counters"]["beat_wild"] = int(pl["counters"]["beat_wild"]) - 1
	song.append(c["type"])
	pl["song"] = song
	pl["on_beat"] = beat
	if not beat:
		return
	_count(p, "beats", 1)
	_count(p, "beats_round", 1)
	_log("P%d: On the Beat" % p)
	_broadcast(p, "on_beat", {"event_card": c["id"]})
	if int(pl["counters"].get("beats_round", 0)) == 3:
		_count(p, "drumrolls", 1)
		_log("P%d: Drumroll!" % p)
		_broadcast(p, "drumroll", {})

# ---------- Seasons (Almer) ----------
func start_season():
	if season < 0:
		season = 0
		_log("The Wheel starts: Spring")
		for p in range(2):
			_broadcast(p, "season_turns", {})

func turn_season(steps = 1):
	if season < 0:
		return
	season = (season + steps) % 4
	_log("The Wheel turns: " + SEASONS[season])
	for p in range(2):
		_count(p, "seasons_turned", 1)
		_broadcast(p, "season_turns", {})

# ---------- Din (Wenna) ----------
# How much Din a played card adds: its cost plus Clamour (card field "clamour"); Hushed cards add none.
func din_of(card_id):
	if not db.cards.has(card_id):
		return 0
	var c = card(db.strip_mods(card_id))
	if c.get("keywords", []).has("hushed"):
		return 0
	return max(0, int(c.get("cost", 0)) + int(c.get("clamour", 0)))

# Would playing this card wake the Wyrm on its player? (The AI checks this.)
func din_wakes(card_id):
	return din >= 0 and din + din_of(card_id) >= DIN_WAKE and din_of(card_id) > 0

# A played card adds Din; at DIN_WAKE the Wyrm wakes on the player who played it.
func _add_din(p, n):
	if n <= 0:
		return
	din += n
	if din >= DIN_WAKE:
		_wyrm_wakes(p)

# Effects stir the Wyrm (the Din starts, at least `at_least`) and move the Din by `amount`. Effects alone never wake
# it: the Din stops at DIN_WAKE - 1, so only a played card can tip it.
func stir_din(amount, at_least = 0):
	din = clamp(max(max(din, 0) + amount, at_least), 0, DIN_WAKE - 1)
	_log("The Din is %d" % din)

func _wyrm_wakes(victim):
	var other = 1 - victim
	_log("The Wyrm wakes on P%d!" % victim)
	fx.append({"t": "wyrm", "p": victim})
	damage_nexus(victim, WYRM_BITE + int(players[other]["counters"].get("wyrm_bite", 0)))
	var units = players[victim]["board"].filter(func(x): return not has_kw(x, "titanic"))
	units.sort_custom(func(a, b): return power_of(a) > power_of(b))
	for u in units.slice(0, 2):
		u["stunned"] = true
		remove_from_combat(u["uid"])
	din = max(int(players[0]["counters"].get("din_restart", 0)), int(players[1]["counters"].get("din_restart", 0)))
	_count(other, "wyrm_feasts", 1)
	_broadcast(other, "wyrm_wakes_on_enemy", {})
	_check_winner()

# ---------- Gambit (Corisande) ----------
# A Gambit asks its player to call, in secret, what the enemy does before Round End (one of GAMBIT_CALLS).
func ask_gambit(p, pay, ctx):
	choices.append({"player": p, "kind": "gambit", "options": GAMBIT_CALLS.duplicate(), "then": [], "resume": -1, "open": true,
		"pay": pay, "source": ctx.get("source", -1)})

func _gambit_snapshot(p):
	var k = players[p]["counters"]
	return [int(k.get("attacks", 0)), int(k.get("spells_cast", 0)), int(k.get("units_played", 0)), int(k.get("cards_played", 0))]

# Did the enemy of p do what the call says since the snapshot?
func gambit_came_true(p, call, snap):
	var now = _gambit_snapshot(1 - p)
	match call:
		"base:call_attack": return now[0] > snap[0]
		"base:call_spell": return now[1] > snap[1]
		"base:call_unit": return now[2] > snap[2]
		"base:call_quiet": return now[0] == snap[0] and now[3] == snap[3]
	return false

# Round End: each Gambit that came true pays (its effects run), adds 1 Insight and fires gambit_pays.
func _settle_gambits():
	for p in range(2):
		var list = players[p].get("gambits", [])
		players[p]["gambits"] = []
		for gb in list:
			var name = card(gb["call"])["name"] if db.cards.has(gb["call"]) else gb["call"]
			if gambit_came_true(p, gb["call"], gb["snap"]):
				_log("P%d: Gambit pays (%s)" % [p, name])
				_count(p, "insight", 1)
				fx.append({"t": "gambit", "p": p, "call": gb["call"], "paid": true})
				var src = gb["source"] if find_unit(gb["source"]) != null else -1
				Effects.run_list(self, gb["pay"], {"player": p, "source": src})
				_broadcast(p, "gambit_pays", {"event_unit": src})
			else:
				_log("P%d: Gambit misses (%s)" % [p, name])
	_resolve_events()

# Capture: the holder takes another unit off the board and keeps it inside itself (u["captured"]).
# The captured unit comes back to its owner's board when the holder dies, is recalled or obliterated.
func capture(holder, u):
	if holder == null or u == null or holder == u:
		return
	players[u["owner"]]["board"].erase(u)
	remove_from_combat(u["uid"])
	# anything the captured unit held comes back with it later, not now
	if not holder.has("captured"):
		holder["captured"] = []
	holder["captured"].append(u)
	_count(holder["owner"], "units_captured", 1)
	fx.append({"t": "capture", "uid": u["uid"], "by": holder["uid"]})
	_log("%s captures %s" % [card(holder["card"])["name"], card(u["card"])["name"]])
	_broadcast(holder["owner"], "you_capture", {"event_unit": holder["uid"], "event_card": u["card"]})

# Frees what a unit leaving the board had captured: each goes back to its owner's board (lost when that board is full).
func release_captured(holder):
	for u in holder.get("captured", []):
		if has_room(u["owner"]):
			u["frozen"] = false
			u["stunned"] = false
			players[u["owner"]]["board"].append(u)
			fx.append({"t": "release", "uid": u["uid"]})
			_log("%s is freed" % card(u["card"])["name"])
		else:
			_log("%s is lost (no room)" % card(u["card"])["name"])
	holder["captured"] = []

# Filch: takes a card from the enemy's hand (at random) or the top of their deck into your hand.
func steal_card(p, from):
	var foe = players[1 - p]
	var id = ""
	if from == "hand":
		if foe["hand"].is_empty():
			return
		id = foe["hand"].pop_at(rng.next_int(foe["hand"].size()))
	elif from == "loot":
		# Boss loot (cards with "loot": true) in the enemy deck; nothing when there is none.
		for i in range(foe["deck"].size()):
			if card(foe["deck"][i]).get("loot", false):
				id = foe["deck"].pop_at(i)
				break
		if id == "":
			return
	else:
		if foe["deck"].is_empty():
			return
		id = foe["deck"].pop_front()
	if players[p]["hand"].size() >= MAX_HAND:
		_log("P%d: hand full; a stolen card is obliterated" % p)
		return
	players[p]["hand"].append(id)
	fx.append({"t": "cards", "how": "steal", "p": p, "card": db.strip_mods(id)})   # UI only: the card flies to the thief
	_count(p, "cards_stolen", 1)
	# Stolen boss loot is yours to keep after the battle (AdventureRun.finish_combat reads persist "loot_stolen").
	if card(id).get("loot", false):
		var kept = players[p]["persist"].get("loot_stolen", [])
		kept.append(db.base_of(id))
		players[p]["persist"]["loot_stolen"] = kept
	_log("P%d: stole a card from the enemy %s" % [p, from])
	_broadcast(p, "you_steal", {"event_card": id, "event_unit": -1})

# Recruit: summons the first unit in your deck that fits (cost at most max_cost, a subtype), if there is room.
func recruit(p, max_cost, subtype) -> Variant:
	if not has_room(p):
		return null
	var deck = players[p]["deck"]
	for i in range(deck.size()):
		var c = card(deck[i])
		if c["type"] != "unit" or (max_cost >= 0 and c["cost"] > max_cost):
			continue
		if subtype != "" and not c.get("subtypes", []).has(subtype):
			continue
		var id = deck.pop_at(i)
		_count(p, "recruited", 1)
		_log("P%d: recruited %s from the deck" % [p, c["name"]])
		return summon(p, id)
	return null

# Volley: summons Ephemeral blades that are attacking. During your attack they join it; outside combat
# (in your main phase) they make a free attack of their own that does not use the attack token.
func volley(p, card_id, count, bonus = 0):
	if card_id == "" or not db.materialize(card_id) or card(card_id)["type"] != "unit":
		card_id = VOLLEY_CARD
	var made = []
	for i in range(max(0, count)):
		var u = summon(p, card_id)
		if u == null:
			break
		if not has_kw(u, "ephemeral"):
			u["keywords"].append("ephemeral")
		u["power"] += bonus
		u["volley"] = true   # UI only: its strikes fly as blades (battle_fx.gd)
		made.append(u["uid"])
	if made.is_empty():
		return
	_count(p, "volley_units", made.size())
	if attacking_player == p:
		for uid in made:
			attacks.append({"attacker": uid, "blocker": -1, "was_blocked": false, "forced": false})
		if not field.is_empty():
			attacks = Battlefield.line_up(attacks)
	elif attacking_player == -1 and phase == "main" and round_num > 0 and not _round_starting:
		attacks = []
		for uid in made:
			attacks.append({"attacker": uid, "blocker": -1, "was_blocked": false, "forced": false})
		if not field.is_empty():
			attacks = Battlefield.line_up(attacks)
		attacking_player = p
		phase = "block"
		passes = 0
		priority = 1 - p
		_log("P%d: a volley attacks" % p)
		for uid in made:
			_queue_unit(find_unit(uid), "on_attack", {})
			_broadcast(p, "ally_attacks", {"event_unit": uid})
			_broadcast(1 - p, "enemy_attacks", {"event_unit": uid})

# Choose one (op choose_one): the player picks one of several lists of effects. `labels` ("Name: rules text") are what
# the choice shows; `power` names the star, relic or power that asks, whose picture the options wear.
func ask_mode(p, lists, labels, ctx):
	var names = []
	for i in range(lists.size()):
		names.append(str(labels[i]) if i < labels.size() else "Option %d" % (i + 1))
	choices.append({"player": p, "kind": "mode", "options": names, "then": [], "resume": -1, "open": true,
		"lists": lists, "ctx": ctx.duplicate(), "power": str(ctx.get("power", ""))})

func _ask(p, kind, options):
	choices.append({"player": p, "kind": kind, "options": options, "then": [], "resume": -1, "open": true})

# Effects.run_list asks these while running a list of effects.
func choice_open():
	return not choices.is_empty() and choices.back()["open"]

func defer(effects, ctx):
	if not effects.is_empty() and choice_open():
		choices.back()["then"].append({"effects": effects, "ctx": ctx})

func close_choices():
	for ch in choices:
		ch["open"] = false

func _choose(p, index):
	if choices.is_empty() or choices[0]["player"] != p:
		return false
	var ch = choices[0]
	if index < 0 or index >= ch["options"].size():
		return false
	choices.pop_front()
	var picked = ch["options"][index]
	match ch["kind"]:
		"create":
			_log("P%d: chose %s" % [p, card(picked)["name"]])
			create_in_hand(p, picked)
		"top":
			var deck = players[p]["deck"]
			var at = -1
			if index < deck.size() and deck[index] == picked:
				at = index
			else:
				at = deck.slice(0, ch["options"].size()).find(picked)
			if at > 0:
				deck.remove_at(at)
				deck.push_front(picked)
			_log("P%d: put a card on top of the deck" % p)
		"gambit":
			# The call stays secret: the log only says a Gambit was made.
			var list = players[p].get("gambits", [])
			list.append({"call": picked, "pay": ch.get("pay", []), "source": ch.get("source", -1), "snap": _gambit_snapshot(1 - p)})
			players[p]["gambits"] = list
			_log("P%d: makes a Gambit" % p)
		"mode":
			_log("P%d: chose %s" % [p, str(picked).get_slice(":", 0)])
			ch["then"].push_front({"effects": ch["lists"][index], "ctx": ch["ctx"]})
		"rewrite":
			SmallLands.put_rewritten(self, p, ch["from"][index], picked, p)
		"path":
			# The champion may have left the board (or changed form) while the choice waited.
			var u = find_unit(ch.get("uid", -1))
			if u != null:
				u.erase("path_pending")
				var still = false
				for path in ready_paths(u):
					if str(path["id"]) == ch["paths"][index] and path["into"] == picked:
						still = true
				if still:
					_log("P%d: chose the %s path" % [p, ch["paths"][index]])
					_level_up(u, picked, ch["paths"][index])
	# The rest of the effects that waited for this choice run now; if they ask again, what is left waits for that choice.
	var frames = ch["then"]
	for i in range(frames.size()):
		Effects.run_list(self, frames[i]["effects"], frames[i]["ctx"], 1)
		if choice_open():
			for k in range(i + 1, frames.size()):
				choices.back()["then"].append(frames[k])
			break
	close_choices()
	_resolve_events()
	if not choices.is_empty():
		if choices[0]["resume"] == -1:
			choices[0]["resume"] = ch["resume"]
		priority = choices[0]["player"]
	elif ch["resume"] != -1:
		priority = ch["resume"]
	return true

func damage_unit(u, amount, noncombat):
	if amount <= 0 or u["doomed"]:
		return 0
	if u.has("mask_of"):
		shatter_mask(u)
		return 0
	if has_kw(u, "barrier"):
		_remove_kw(u, "barrier")
		# Aegis and friends: a Barrier that breaks is an event of its own (counter barriers_broken).
		_count(u["owner"], "barriers_broken", 1)
		_queue_unit(u, "on_barrier_break", {"event_unit": u["uid"]})
		_broadcast(u["owner"], "ally_barrier_breaks", {"event_unit": u["uid"]})
		return 0
	if has_kw(u, "tough"):
		amount -= 1 + kw_bonus(u, "tough.amount")
	if has_kw(u, "vulnerable"):
		amount += kw_bonus(u, "vulnerable.damage") + (1 if rules >= KW_RULES else 0)
	if amount <= 0:
		return 0
	var cap = kw_bonus(u, "reign.hit_cap")   # Iron Law: no hit does more than this to your units
	if cap > 0:
		amount = min(amount, cap)
	var dealt = min(amount, max(0, health_of(u)))
	u["damage"] += amount
	# Keyword rule frostbite.shatter: a Frostbitten unit that is dealt damage shatters (dies).
	if u["frozen"] and kw_bonus(u, "frostbite.shatter") > 0:
		u["doomed"] = true
	# amount: the damage the unit really took (up to its Health), for event_amount (Shackle, astra_torment).
	_queue_unit(u, "on_damaged", {"event_unit": u["uid"], "noncombat": noncombat, "amount": dealt})
	if health_of(u) > 0:
		var p = u["owner"]
		_count(p, "allies_survived_damage", 1)
		var info = {"event_unit": u["uid"], "noncombat": noncombat}
		_queue_unit(u, "on_survive_damage", info)
		_broadcast(p, "ally_survives_damage", info)
	return dealt

# A hit that does no damage but counts as surviving damage (op damage with spare_allies on your own units).
func spared_hit(u):
	if u == null or u["doomed"] or health_of(u) <= 0:
		return
	var p = u["owner"]
	_count(p, "allies_survived_damage", 1)
	var info = {"event_unit": u["uid"], "noncombat": true}
	_queue_unit(u, "on_survive_damage", info)
	_broadcast(p, "ally_survives_damage", info)

# noncombat: false for strikes in combat (and Impact), true for every other hit (spells, abilities, Wyrm bites).
# by: the side whose hit it is (-1: nobody's, such as the Wyrm's bite). While that side hunts a wild monster
# (src/engine/monster.gd) the monster takes the hit first and only what is left over reaches the Nexus.
func damage_nexus(p, amount, noncombat = true, by = -1):
	if by == 1 - p and amount > 0 and Monster.hunting(self, by):
		var took = Monster.take(self, by, amount)
		return took + (damage_nexus(p, amount - took, noncombat) if amount > took else 0)
	var from = ""   # whose hit it is, for the run's story (battle_tale.gd)
	if tale != null:
		from = tale.from
		tale.from = ""
	if players[p].has("plans"):   # a boss whose plan was stopped is Vulnerable (enemy_plans.gd)
		amount = EnemyPlans.raised(self, p, amount)
	# Keyword rule nexus.tough (standing-rule powers): every hit on this Nexus is that much smaller.
	var guard = int(players[p].get("kw_rules", NO_RULES)["allies"].get("nexus.tough", 0))
	if guard > 0 and amount > 0:
		amount = max(0, amount - guard)
	var cap = int(players[p].get("kw_rules", NO_RULES)["allies"].get("reign.nexus_cap", 0))
	if cap > 0:
		amount = min(amount, cap)
	# Giant bosses (src/engine/giant.gd): the aimed part takes the hit first, the core what is left over.
	var split = {"part": 0, "core": amount, "tear": 0, "broke": false}
	if players[p].has("giant"):
		split = Giant.take(self, p, amount)
		amount = split["core"] + split["tear"]
	# Battles with a mission (mission.gd): strikes at your Nexus hit the caravan; a hit on theirs breaks the gate.
	if not mission.is_empty() and amount > 0:
		if not noncombat and Mission.shields(self, p):
			return Mission.take(self, amount)
		Mission.nexus_hit(self, p, amount)
	var dealt = min(max(0, amount), players[p]["nexus"])
	if players[p].has("stand") and LastStand.unbreakable(self, p):
		dealt = 0
	# Girlfriend mode's Heart Shield (config side "heart_shield", src/progression/girlfriend_mode.gd): the first
	# blow that would take this Nexus to 0 leaves it at 1 instead, once per shield.
	if dealt > 0 and dealt >= players[p]["nexus"] and int(players[p].get("heart_shield", 0)) > 0:
		players[p]["heart_shield"] -= 1
		players[p]["heart_shield_used"] = int(players[p].get("heart_shield_used", 0)) + 1
		dealt = players[p]["nexus"] - 1
		_log("P%d: Heart Shield! The Nexus holds at 1" % p)
		fx.append({"t": "heart_shield", "p": p})
	# Power dials (nexus_win_round, 2026-12-10, Thomas: Balanced battles were still won by Round 3 with Nexus bursts,
	# Ottoline's chained charges and Vosk's stacked Overclocks): on the lower Champions steps the other side's Nexus
	# holds at 1 until that round, the Nexus twin of alt_win_round.
	var hold_until = int(dial_rule(1 - p, "nexus_win_round", 0))
	if dealt > 0 and dealt >= players[p]["nexus"] and round_num < hold_until and stand_side != 1 - p:
		dealt = players[p]["nexus"] - 1
		if not players[p].get("nexus_held", false):
			players[p]["nexus_held"] = true
			_log("P%d: the Nexus holds at 1 until Round %d (power setting)" % [p, hold_until])
	players[p]["nexus"] -= dealt
	if dealt > 0:
		_log("P%d: Nexus took %d damage" % [p, dealt])
		players[p]["nexus_lost"] = int(players[p].get("nexus_lost", 0)) + dealt   # a flawless win has none (UI only)
	if split["part"] > 0:
		if split["broke"]:
			Giant.after_break(self, p)
		dealt = split["part"] + max(0, dealt - split["tear"])   # what the hit itself did, wherever it landed
	if dealt > 0:
		# the biggest single hit on this Nexus (run recaps, src/progression/run_recap.gd)
		players[p]["biggest_hit"] = max(int(players[p].get("biggest_hit", 0)), dealt)
		if tale != null:
			tale.hit(self, p, dealt, from)
		EnemyPlans.nexus_hit(self, p, dealt)
		TurnTide.nexus_hit(self, p, dealt)
		# Spite: each hit is an event for the side that took it (counters nexus_hits, nexus_hits_round).
		_count(p, "nexus_hits", 1)
		_count(p, "nexus_hits_round", 1)
		_broadcast(p, "nexus_damaged", {"amount": dealt, "noncombat": noncombat})
		# Backlash (Tamsin, 2026-12-18): the other side hears it too (event_amount, damage_is_noncombat).
		_broadcast(1 - p, "enemy_nexus_damaged", {"amount": dealt, "noncombat": noncombat})
		# Boss phases: fires once per battle, the first time the Nexus is at half health or less.
		var pl = players[p]
		if not pl.get("half_fired", false) and pl["nexus"] > 0 and pl["nexus"] * 2 <= pl["max_nexus"]:
			pl["half_fired"] = true
			_log("P%d: Nexus at half health" % p)
			_broadcast(p, "nexus_half", {})
		if pl.has("guard"):
			BossGuard.on_hit(self, p, dealt)
		if pl["nexus"] <= 0 and pl.has("throne"):
			SmallLands.throne_fell(self, p)
	return dealt

func heal_nexus(p, amount):
	var room = players[p]["max_nexus"] - players[p]["nexus"]
	players[p]["nexus"] = min(players[p]["max_nexus"], players[p]["nexus"] + max(0, amount))
	# Radiance: healing past full is counted (nexus_overhealed) and fires nexus_overheals with the extra.
	var extra = max(0, amount) - max(0, room)
	if extra > 0 and players[p]["nexus"] > 0:
		_count(p, "nexus_overhealed", extra)
		_broadcast(p, "nexus_overheals", {"amount": extra})

func _remove_kw(u, kw):
	u["keywords"].erase(kw)
	u["keywords_temp"].erase(kw)
	u["keywords_equip"].erase(kw)
	if u.has("stacks"):
		u["stacks"].erase(kw)

# The Regalia (Aurenne): side p claims the crown. The holder draws 1 more at Round Start; a unit that strikes the
# holder's Nexus takes it for its side. Counters regalia_claims; triggers regalia_claimed (new holder), regalia_lost.
func claim_regalia(p):
	if regalia == p:
		return
	var had = regalia
	regalia = p
	_count(p, "regalia_claims", 1)
	fx.append({"t": "regalia", "p": p})   # UI only
	_log("P%d claims the Regalia" % p)
	_broadcast(p, "regalia_claimed", {})
	if had >= 0:
		_broadcast(had, "regalia_lost", {})

# Ripen (Mabyn): every stacking keyword on your units gets 1 more stack, every countdown of yours advances 1 and each
# of your champions on the board moves 1 closer to its level-up (its level counter goes up by 1). Counter ripens.
func ripen(p, amount = 1):
	var counters = []
	for u in players[p]["board"].duplicate():
		for kw in stack_counts(u):
			if int(u.get("stacks", {}).get(kw, 0)) > 0:
				add_stacks(u, kw, amount)
		if is_champion(u):
			var rule = card(u["card"]).get("level_up", {})
			var key = str(rule.get("counter", ""))
			if key != "" and key != "self_kills" and not counters.has(key):
				counters.append(key)
			for path in card(u["card"]).get("level_paths", []):
				var pk = str(path.get("counter", ""))
				if pk != "" and pk != "self_kills" and not counters.has(pk):
					counters.append(pk)
	for key in counters:
		_count(p, key, amount)
	for l in players[p]["landmarks"].duplicate():
		advance_countdown(l, amount)
	_count(p, "ripens", 1)

# Coalesce (Hettle): when three or more copies of a follower stand on your board, the unit u takes in two of the
# others (oldest first): it gets their Power and Health, they are obliterated, it loses Coalesce and gains Coalesced.
# A card with "coalesce_into" becomes that card instead (the stats still add up). Counter coalesced, trigger
# ally_coalesces (event_unit: the merged unit).
func coalesce(u, copies = 2, short = "coalesce") -> bool:
	if u == null or is_champion(u) or find_unit(u["uid"]) == null:
		return false
	var base = db.base_of(db.strip_mods(u["card"]))
	var kin = []
	for o in players[u["owner"]]["board"]:
		if o["uid"] != u["uid"] and not is_champion(o) and db.base_of(db.strip_mods(o["card"])) == base and health_of(o) > 0:
			kin.append(o)
	if kin.size() < copies:
		return false
	var p = u["owner"]
	for o in kin.slice(0, copies):
		u["power"] += max(0, power_of(o))
		u["health"] += max(1, health_of(o))
		obliterate(o)
	var into = str(card(u["card"]).get("coalesce_into", ""))
	if into != "" and db.materialize(into):
		transform(u, into)
	u["keywords"].erase(_pack_kw(u, short))
	_count(p, "coalesced", 1)
	fx.append({"t": "keyword", "uid": u["uid"], "kw": short})
	_log("%s coalesces" % card(u["card"])["name"])
	_broadcast(p, "ally_coalesces", {"event_unit": u["uid"]})
	return true

# Partners (Orsolya and Imre): the ally whose base card is in `keep` takes in the ally whose base card is `absorb`
# (its Power and Health; it is obliterated). Counter fused, trigger partners_join (event_unit: the host).
func fuse(p, keep, absorb) -> bool:
	var host = null
	var part = null
	for o in players[p]["board"]:
		var base = db.base_of(db.strip_mods(o["card"]))
		if host == null and keep.has(base):
			host = o
		elif part == null and base == absorb:
			part = o
	if host == null or part == null:
		return false
	host["power"] += max(0, power_of(part))
	host["health"] += max(1, health_of(part))
	obliterate(part)
	_count(p, "fused", 1)
	fx.append({"t": "keyword", "uid": host["uid"], "kw": "fuse"})
	_log("%s and %s become one" % [card(host["card"])["name"], card(absorb)["name"]])
	_broadcast(p, "partners_join", {"event_unit": host["uid"]})
	return true

# Harmonize (Aurick): your followers, cheapest first, until their costs add up to `total`; they are obliterated and
# `card` is summoned in their place. Nothing happens if all of them together fall short. Counter harmonized.
func harmonize(p, total, card_id) -> bool:
	var pool = players[p]["board"].filter(func(o): return not is_champion(o))
	pool.sort_custom(func(a, b): return int(card(a["card"]).get("cost", 0)) < int(card(b["card"]).get("cost", 0)))
	var picked = []
	var sum = 0
	for o in pool:
		if sum >= total:
			break
		picked.append(o)
		sum += int(card(o["card"]).get("cost", 0))
	if sum < total or picked.is_empty() or not db.cards.has(card_id):
		return false
	for o in picked:
		obliterate(o)
	summon(p, card_id)
	_count(p, "harmonized", 1)
	return true

# Amalgam (Ondine): the newest `count` followers in your graveyard leave it and come back as one `card` carrying
# their Power, Health and printed keywords on top of its own. Counter amalgams.
func amalgam(p, count, card_id) -> bool:
	var dead = players[p]["dead"]
	var parts = []
	for i in range(dead.size() - 1, -1, -1):
		var id = str(dead[i])
		var cd = card(db.strip_mods(id))
		if cd.get("type", "") == "unit" and not cd.get("champion", false):
			parts.append(i)
		if parts.size() >= count:
			break
	# rules 6: one fallen follower is enough (it takes up to `count`); Ondine used to wait rounds for the second
	if parts.size() < (1 if rules_at_least(SPILL_RULES) else count) or parts.is_empty() or not db.cards.has(card_id) or not has_room(p):
		return false
	var p_sum = 0
	var h_sum = 0
	var kws = []
	for i in parts:
		var cd = card(db.strip_mods(str(dead[i])))
		p_sum += int(cd.get("power", 0))
		h_sum += int(cd.get("health", 0))
		for kw in cd.get("keywords", []):
			if not kws.has(kw) and not is_stacking(kw):
				kws.append(kw)
	for i in parts:   # highest index first, so the others keep their place
		dead.remove_at(i)
	var u = summon(p, card_id)
	if u == null:
		return false
	u["power"] += p_sum
	u["health"] += h_sum
	for kw in kws:
		if not u["keywords"].has(kw):
			u["keywords"].append(kw)
	_count(p, "amalgams", 1)
	return true

# Bide (Wilmot): a card waits a number of Round Starts in players[p].biding, then its effects happen for free
# (a unit is summoned, a landmark placed). Counter bided when it goes off.
func bide(p, card_id, rounds):
	if not db.cards.has(card_id):
		return
	if not players[p].has("biding"):
		players[p]["biding"] = []
	players[p]["biding"].append({"card": card_id, "rounds": rounds})

func _tick_bide(p):
	var list = players[p].get("biding", [])
	if list.is_empty():
		return
	var ready = []
	for b in list:
		b["rounds"] -= 1
		if b["rounds"] <= 0:
			ready.append(b)
	for b in ready:
		list.erase(b)
		_count(p, "bided", 1)
		_log("P%d: %s goes off" % [p, card(b["card"])["name"]])
		_free_play(p, str(b["card"]))

# Plays a card for free with no target: units are summoned, landmarks placed, spells' effects run (Bide, Spillover).
func _free_play(p, id):
	var cd = card(id)
	match cd.get("type", ""):
		"unit":
			summon(p, id)
		"landmark":
			place_landmark(p, id)
		"spell":
			fx.append({"t": "cast", "p": p, "card": id, "target": -1})
			Effects.run_list(self, cd.get("effects", []), {"player": p, "source": -1, "spell": true, "sheet_card": str(id)})
			_count(p, "spells_cast", 1)
		_:
			create_in_hand(p, id)

# Unweave (Cyrene, 2026-12-08): the newest spell of the other side on the stack (costing max_cost or less) leaves it
# without resolving. Counter unwoven.
func unweave(p, max_cost = 99) -> bool:
	for i in range(stack.size() - 1, -1, -1):
		var item = stack[i]
		if int(item["player"]) == p:
			continue
		var cd = card(str(item["card"]))
		if int(cd.get("cost", 0)) > max_cost:
			return false
		stack.remove_at(i)
		to_grave(1 - p, item["card"], "countered")
		_count(p, "unwoven", 1)
		fx.append({"t": "cards", "how": "fade", "p": 1 - p, "card": db.strip_mods(str(item["card"]))})
		_log("%s is unwoven" % cd["name"])
		return true
	return false

# Spillover (Ivo): a random non-champion card in your deck that costs less than `below` is played for free (before
# rules 6 it left the deck; now a copy is played and it stays) (spells that need a target go to your hand instead). Counter spillovers.
func spillover(p, below) -> bool:
	var deck = players[p]["deck"]
	var options = []
	for i in range(deck.size()):
		var cd = card(db.strip_mods(str(deck[i])))
		if not cd.get("champion", false) and int(cd.get("cost", 0)) < below:
			# rules 6: the deck card stays, so a card that Spills over itself would spill again and again
			if rules_at_least(SPILL_RULES) and _spills(db.strip_mods(str(deck[i]))):
				continue
			options.append(i)
	if options.is_empty():
		return false
	var i = options[rng.next_int(options.size())]
	var id = str(deck[i])
	if not rules_at_least(SPILL_RULES):
		deck.remove_at(i)   # rules 6: a copy is played and the deck card stays (Ivo used to run out of cards)
	_count(p, "spillovers", 1)
	var cd = card(db.strip_mods(id))
	if cd.get("type", "") == "spell" and needs_target(cd):
		create_in_hand(p, id)
	else:
		_free_play(p, id)
	return true

# The full id of a keyword on u whose id ends in ":<short>" or is <short> (pack keywords carry their pack prefix).
func _pack_kw(u, short) -> String:
	for kw in u["keywords"]:
		if kw == short or str(kw).ends_with(":" + short):
			return kw
	return short

# Reprise (Pascal): a spell you cast this battle comes back to hand as a Fleeting copy that costs `less` less (plus
# the counter reprise_discount, a star rule). pick: last, costliest or random. Each cast can be Reprised once (the
# copy's own cast adds a new entry). Counter reprises.
func reprise(p, pick = "last", less = 0) -> bool:
	less += int(players[p]["counters"].get("reprise_discount", 0))
	var spent = players[p].get("spent_spells", [])
	if spent.is_empty() or players[p]["hand"].size() >= MAX_HAND:
		return false
	if rules_at_least(SPILL_RULES):
		spent = spent.filter(func(sid): return not _reprises(sid))
		if spent.is_empty():
			return false
	var i = spent.size() - 1
	match pick:
		"costliest":
			for k in range(spent.size()):
				if int(card(spent[k]).get("cost", 0)) >= int(card(spent[i]).get("cost", 0)):
					i = k
		"random":
			i = rng.next_int(spent.size())
	var id = spent[i]
	if rules_at_least(SPILL_RULES):
		var all_spent = players[p]["spent_spells"]
		all_spent.remove_at(all_spent.rfind(id))
	else:
		spent.remove_at(i)
	var copy_id = id if less <= 0 else db.with_mods(id, -less)
	create_in_hand(p, copy_id if copy_id != "" else id, true)
	_count(p, "reprises", 1)
	return true

var _spill_cards = {}   # card id -> whether it Spills over itself (a cache of content facts, not battle state)

func _spills(id) -> bool:
	if not _spill_cards.has(id):
		_spill_cards[id] = JSON.stringify(card(id)).contains("\"spillover\"")
	return _spill_cards[id]

# A spell whose own effects Reprise (rules 6: Reprise passes over these, so copies never loop).
func _reprises(id) -> bool:
	for e in card(id).get("effects", []):
		if str(e.get("op", "")) == "reprise":
			return true
	return false

# Op duel: the fighter on side p killed its target (counter duels_won, trigger ally_wins_duel with the winner).
# Op distort onto self/unit (Annis): a unit that just became a copy acts as if summoned (its own and its items'
# When summoned effects run).
func queue_summon_effects(u):
	_queue_unit(u, "on_summon", {})

# Op discord (Annis): an enemy died in Discord (counter discord_kills, trigger discord_kill with its card).
func discord_kill(p, card_id, killer_uid):
	_count(p, "discord_kills", 1)
	_broadcast(p, "discord_kill", {"event_card": card_id, "event_unit": killer_uid})

func won_duel(p, uid):
	_count(p, "duels_won", 1)
	_broadcast(p, "ally_wins_duel", {"event_unit": uid})

func _count(p, key, n):
	players[p]["counters"][key] = players[p]["counters"].get(key, 0) + n
	if tale != null and BattleTale.COUNTS.has(key):
		tale.count(self, p, key, n)
	if aim != null:
		aim.count(self, p, key, n)
	if n > 0 and _hears_counts(p):
		var to = int(players[p]["counters"][key])
		_broadcast(p, "count_raised", {"event_counter": key, "amount": n, "event_from": to - n, "event_to": to})

# Trigger count_raised (the spare star sets' "Every 5 kills, ..."): any counter of this side went up, whoever raised it:
# the engine itself (forges, kills, throws), a rule of the champion's own, or op add_counter. The older trigger
# counter_added only knows op add_counter. Sent only when a held power or relic listens, because counters rise all
# the time. _count_ears [p] = [how many powers, does one listen]: worked out on first use, also in a clone.
var _count_ears = [[-1, false], [-1, false]]

func _hears_counts(p):
	var held = players[p]["powers"]
	if _count_ears[p][0] != held.size():
		var hears = false
		for id in held:
			var source = db.ability_source(id)
			if source != null:
				for a in source.get("abilities", []):
					hears = hears or a["trigger"] == "count_raised"
		_count_ears[p] = [held.size(), hears]
	return _count_ears[p][1]

# Trigger counter_added (op add_counter going up; Null's Void Shards): event_counter, amount, event_from, event_to.
# Value {"counter_steps": name, "every": N} reads how many multiples of N it passed.
# ctx: the event the count came from. Its unit and card go along, so "Every 4th time an ally attacks, grant it +2|+2"
# still knows which ally that was.
func counter_added(p, key, before, n, ctx = {}):
	var info = {}
	for k in ctx:
		if str(k).begins_with("event_"):
			info[k] = ctx[k]
	info.merge({"event_counter": key, "amount": n, "event_from": before, "event_to": before + n}, true)
	_broadcast(p, "counter_added", info)

func _check_deaths():
	for p in range(2):
		for u in players[p]["board"].duplicate():
			if u["doomed"] or u["spent"] or health_of(u) <= 0:
				if u.has("mask_of"):
					_mask_leaves(u)
					continue
				# Deathless: the first time it would die, it stays with 1 Health and loses Deathless.
				if has_kw(u, "deathless"):
					_remove_kw(u, "deathless")
					u["doomed"] = false
					u["spent"] = false
					u["damage"] = max(0, u["damage"] - (1 - health_of(u)))
					_log("%s refuses to die" % card(u["card"])["name"])
					_count(p, "refused_death", 1)
					_broadcast(p, "ally_refuses_death", {"event_unit": u["uid"], "event_card": u["card"]})
					continue
				# Echo on_death (Hollowmaw's 6-star): Last Breath goes off 1 + echo times.
				for _i in range(1 + min(MAX_ECHO, int(players[p].get("echo", NO_ECHO).get("on_death", 0)))):
					_queue_unit(u, "on_death", {"source_stacks": stack_counts(u), "event_card": u["card"], "event_equip": u["equip"]}, p)
				players[p]["board"].erase(u)
				if _recurs(u):
					# Recur (astra_rev, Orvanne): the follower goes back on top of its owner's deck instead of the
					# graveyard, marked so that drawing it summons it (draw_card).
					players[p]["deck"].insert(0, u["card"])
					fx.append({"t": "cards", "how": "recur", "p": p, "card": db.strip_mods(u["card"])})   # UI only
					if not players[p].has("recurring"):
						players[p]["recurring"] = []
					players[p]["recurring"].append(u["card"])
					_log("%s echoes back to the top of the deck" % card(u["card"])["name"])
				else:
					players[p]["dead"].append(u["card"])
				if card(u["card"]).get("balloon", false):
					_pop(u)
				if has_kw(u, "hallowed"):
					fx.append({"t": "keyword", "uid": u["uid"], "kw": "hallowed"})
					for ally in players[p]["board"]:
						if rules >= KW_RULES:
							ally["power"] += 1   # rules 4: for good
						else:
							ally["power_temp"] += 1
				var dead_info = {"event_unit": -1, "event_card": u["card"], "event_keywords": keywords_of(u), "event_stacks": stack_counts(u),
					"event_equip": u["equip"]}
				if not mission.is_empty():
					Mission.unit_died(self, p)
				EnemyPlans.unit_died(self, p, u["uid"])
				TurnTide.unit_died(self, p)
				_count(p, "allies_died", 1)
				_count(1 - p, "enemies_died", 1)
				_broadcast(p, "ally_dies", dead_info)
				_broadcast(1 - p, "enemy_dies", dead_info.duplicate())
				if attacking_player != -1:
					for a in attacks:
						if a["blocker"] == u["uid"]:
							a["blocker"] = -1
				_log("%s dies" % card(u["card"])["name"])
				if u["equip"] != "":
					_return_equipment(p, u["equip"], u["equip_round"])
				release_captured(u)
				if u.has("reflection_of"):
					_shatter(u)
				# Rivalry: a unit whose Rival dies grows and marks a new Rival.
				for e in players[1 - p]["board"]:
					if e.get("rival", -1) == u["uid"] and has_kw(e, "rivalry"):
						e["power"] += 1
						e["health"] += 1
						_count(e["owner"], "rivals_defeated", 1)
						_queue_unit(e, "on_rival_defeated", {"event_card": u["card"]})
						mark_rival(e)

# ---------- triggers ----------
# A unit triggers both its own abilities and those of its equipment.
func _queue_unit(u, trigger, info, p = -1):
	if u == null:
		return
	if p == -1:
		p = u["owner"]
	if not u.get("silenced", false) and not u.has("mask_of"):
		_queue_abilities(u["card"], trigger, info, p, u["uid"], "u%d:%s" % [u["uid"], u["card"]])  # per form, so a levelled form starts with fresh limits
		# Pack keywords can carry abilities (Torment, Blessed...): every unit with the keyword has them.
		for kw in keywords_of(u):
			var k = db.keywords.get(kw)
			if k != null and k.has("abilities"):
				_queue_list(keyword_abilities(k), trigger, info, p, u["uid"], "k%d:%s" % [u["uid"], kw], kw)
	if u["equip"] != "":
		_queue_abilities(u["equip"], trigger, info, p, u["uid"], "q%d:%s" % [u["uid"], u["equip"]])

# A keyword's abilities under this battle's rules: "abilities_before" {"rules": n, "abilities": [...]} keeps the
# abilities it had before rules n, so a battle started under older rules replays the same (keyword buffs, KW_RULES).
func keyword_abilities(k) -> Array:
	var old = k.get("abilities_before", {})
	if typeof(old) == TYPE_DICTIONARY and old.has("rules") and rules < int(old["rules"]):
		return old.get("abilities", [])
	return k.get("abilities", [])

func _queue_landmark(l, trigger, info):
	if l == null:
		return
	_queue_abilities(l["card"], trigger, info, l["owner"], l["uid"], "l%d" % l["uid"])

func _queue_abilities(card_id, trigger, info, p, source, key_prefix):
	_queue_list(card(card_id).get("abilities", []), trigger, info, p, source, key_prefix, card_id)

func _queue_list(abilities, trigger, info, p, source, key_prefix, adv_id):
	for i in range(abilities.size()):
		if abilities[i]["trigger"] == trigger:
			var ctx = {"player": p, "source": source, "event_unit": source}
			ctx.merge(info, true)
			if abilities[i].has("item"):   # an ability a card item gave (power dials: Combat.effect_source)
				ctx["item"] = abilities[i]["item"]
			if abilities[i].has("fused"):   # an ability of the card fused into this one (fusion.gd): its own sheet numbers
				ctx["sheet_card"] = abilities[i]["fused"]
				if abilities[i].get("spell", false):
					ctx["spell"] = true
			events.append({"ability": abilities[i], "ctx": ctx, "key": "%s:%d" % [key_prefix, i], "adv_key": "%s:%d" % [adv_id, i]})

# Side-wide events reach that side's units, landmarks, powers and relics.
func _broadcast(p, trigger, info):
	if players[p].has("ult"):
		Heroics.charge(self, p, trigger)
	if players[p].has("team"):
		TeamUlt.charge(self, p, trigger)
	# Echo (op echo, star powers): a side's event of this trigger goes off 1 + echo times (at most 1 + MAX_ECHO).
	var times = 1 + min(MAX_ECHO, int(players[p].get("echo", NO_ECHO).get(trigger, 0)))
	for i in range(times):
		for u in players[p]["board"]:
			_queue_unit(u, trigger, info)
		for l in players[p]["landmarks"]:
			_queue_landmark(l, trigger, info)
		_fire_powers(p, trigger, info)
	if trigger in SNARE_TRIGGERS and not players[p].get("snares", []).is_empty():
		_spring_snare(p, trigger, info)
const NO_ECHO = {}
const MAX_ECHO = 2

# ---------- Snares (Brea, 2026-12-08) ----------
# A spell with card field "snare" (a trigger of the enemy's: enemy_attacks or enemy_plays; optional "snare_type" unit
# or spell for enemy_plays) is set face down in players[p].snares instead of being cast (you keep priority). The first
# set snare that matches the enemy's next such event springs: it leaves the list and its effects run with that
# event's unit/card (event_unit, event_card). At most MAX_SNARES set. The AI never reads the other side's snares
# (AIPlayer._simulate clears them in its look-ahead copies). Counters snares_set, snares_sprung; trigger snare_sprung.
const MAX_SNARES = 3
const SNARE_TRIGGERS = ["enemy_attacks", "enemy_plays"]

func set_snare(p, id):
	if not players[p].has("snares"):
		players[p]["snares"] = []
	players[p]["snares"].append(db.strip_mods(id))
	_count(p, "snares_set", 1)
	_log("P%d sets a Snare" % p)

func _spring_snare(p, trigger, info):
	var list = players[p].get("snares", [])
	for i in range(list.size()):
		var cd = card(str(list[i]))
		if str(cd.get("snare", "")) != trigger:
			continue
		var want = str(cd.get("snare_type", ""))
		if want != "" and str(card(str(info.get("event_card", ""))).get("type", "")) != want:
			continue
		list.remove_at(i)
		_count(p, "snares_sprung", 1)
		fx.append({"t": "cast", "p": p, "card": cd["id"], "target": info.get("event_unit", -1)})
		_log("P%d: Snare sprung: %s" % [p, cd["name"]])
		var ctx = {"player": p, "source": -1, "spell": true}
		ctx.merge(info, true)
		events.append({"ability": {"trigger": trigger, "effects": cd.get("effects", [])}, "ctx": ctx,
			"key": "snare:%s:%d" % [cd["id"], int(players[p]["counters"].get("snares_sprung", 0))], "adv_key": "snare:" + str(cd["id"])})
		_broadcast(p, "snare_sprung", {"event_card": cd["id"], "event_unit": info.get("event_unit", -1)})
		return

# Op echo: from now on this side's `trigger` events go off `amount` more times (for the rest of the battle).
func add_echo(p, trigger, amount):
	if not players[p].has("echo"):
		players[p]["echo"] = {}
	players[p]["echo"][trigger] = int(players[p]["echo"].get(trigger, 0)) + int(amount)

func _fire_powers(p, trigger, info):
	var copies = {}
	# Power dials (wake_round_star / wake_round_power): on the lower steps star powers / adventure powers and relics
	# sleep until that round; their Game Start abilities go off at its Round Start instead.
	var wakes = {"star": int(dial_rule(p, "wake_round_star", 0)), "power": int(dial_rule(p, "wake_round_power", 0))}
	wakes["relic"] = wakes["power"]
	var sleepy = wakes["star"] > 1 or wakes["power"] > 1
	# ...except the powers the dial names in awake_powers (18 Dec 2026: Champion's Call, the level-15 "Round 1: draw
	# your champion", came on Round 3 there). Battles saved before keep their frozen dial block, so replay as before.
	var awake = dial_rule(p, "awake_powers", []) if sleepy else []
	for power_id in players[p]["powers"]:
		var source = db.ability_source(power_id)
		if source == null:
			fail("Unknown power or relic: " + str(power_id))
			continue
		# Boss phases (2026-12-10): a power with "phase": 2 sleeps until this side's Nexus first falls to half
		# (half_fired, set just before the nexus_half event), then wakes for the rest of the battle.
		if int(source.get("phase", 1)) > 1 and not players[p].get("half_fired", false):
			continue
		var late_start = false
		if sleepy:
			var wake = 0 if typeof(awake) == TYPE_ARRAY and awake.has(str(power_id)) else int(wakes.get(db.power_kind(power_id), 0))
			if wake > 1:
				if trigger == "game_start" or round_num < wake:
					continue
				late_start = trigger == "round_start" and round_num == wake
		# A stacked power (two copies of the same id) fires once per copy, each with its own use limits.
		var n = int(copies.get(power_id, 0))
		copies[power_id] = n + 1
		var tag = power_id if n == 0 else "%s#%d" % [power_id, n + 1]
		var abilities = source.get("abilities", [])
		for i in range(abilities.size()):
			if abilities[i]["trigger"] == trigger or (late_start and abilities[i]["trigger"] == "game_start"):
				var ctx = {"player": p, "source": -1, "power": power_id}
				ctx.merge(info, true)
				events.append({"ability": abilities[i], "ctx": ctx, "key": "%s:%d" % [tag, i], "adv_key": "%s:%d" % [tag, i]})

func _resolve_events():
	if _resolving:
		return
	_resolving = true
	var steps = 0
	while not events.is_empty() and error == "" and phase != "over":
		steps += 1
		if steps > max_effect_steps:
			# The battle goes on: an error here would leave the player with a table that answers nothing.
			_log("A chain of more than %d effects fades away" % max_effect_steps)
			chains_cut += 1
			events.clear()
			break
		var ev = events.pop_front()
		var ability = ev["ability"]
		if not Effects.conditions_met(self, ability.get("conditions", []), ev["ctx"]):
			continue
		var owner = players[ev["ctx"]["player"]]
		var uses = owner["uses"]
		var limit = ability.get("restriction", {})
		var used = uses.get(ev["key"], {"round": 0, "game": 0})
		if limit.has("per_round") and used["round"] >= limit["per_round"]:
			continue
		if limit.has("per_game") and used["game"] >= limit["per_game"]:
			continue
		# Adventure-wide limits are keyed by the ability's source (card, power or relic), not by unit.
		var adv_key = ev.get("adv_key", ev["key"])
		var adv_used = int(owner["persist"]["uses"].get(adv_key, 0))
		if limit.has("per_adventure") and adv_used >= limit["per_adventure"]:
			continue
		if limit.has("per_adventure"):
			owner["persist"]["uses"][adv_key] = adv_used + 1
		used["round"] += 1
		used["game"] += 1
		uses[ev["key"]] = used
		if str(ev["key"]).begins_with("k%d:" % int(ev["ctx"].get("source", -1))):
			# a keyword's own ability goes off: the battle screen pops the keyword on the unit (fx is UI-only)
			fx.append({"t": "keyword", "uid": ev["ctx"]["source"], "kw": adv_key.substr(0, adv_key.rfind(":"))})
		elif str(ev["key"]).substr(0, 1) in ["u", "q", "l"] and ability.get("effects", []).size() > 0:
			# a card's own ability (When summoned, When I attack...): the battle screen flares the effect's look on it
			fx.append({"t": "ability", "uid": ev["ctx"]["source"], "op": str(ability["effects"][0].get("op", "")),
				"trigger": str(ability.get("trigger", ""))})
		if ability.has("aim"):
			var picks = aim_targets(ability, ev["ctx"])
			ev["ctx"]["target"] = picks[0]
			if picks.size() > 1:
				ev["ctx"]["targets"] = picks
		Effects.run_list(self, ability["effects"], ev["ctx"])
		if rules_at_least(3):
			_check_winner()   # Rules 3: a Nexus at 0 ends the game now, before the next trigger in the chain
	events.clear()
	_resolving = false

# What a spell fused into a unit, equipment or landmark aims at (ability field "aim", fusion.gd): one unit id per pick,
# all different, -1 where there is none. Never rolls, so the AI asks it too.
func aim_targets(ability, ctx) -> Array:
	var out = []
	for spec in ability.get("aim", []):
		var ids = Effects.targets(self, spec, ctx)
		if not ids.is_empty() and out.has(ids[0]) and str(spec).contains("enemy"):   # a second pick on that side: the next strongest
			ids = Effects._extreme(self, board_ids(1 - ctx["player"]).filter(func(uid): return not out.has(uid)), true)
		out.append(ids[0] if not ids.is_empty() and not out.has(ids[0]) else -1)
	return out

func fail(message):
	error = message
	_log("ENGINE ERROR: " + message)

# Level-ups and win checks, run after every action.
func _settle():
	_check_deaths()
	_resolve_events()
	EnemyPlans.look(self)
	TurnTide.look(self)
	if aim != null:
		aim.look(self)
	_check_evolve()
	for p in range(2):
		for u in players[p]["board"]:
			# A levelled form can have its own level-up, so a champion can climb several forms at once
			# (capped, so a badly made chain that loops back cannot spin forever).
			for step in range(MAX_FORMS):
				if u.get("path_pending", false) or u.has("mask_of"):
					break
				if card(u["card"]).has("level_paths"):
					# One finished path levels up along it; several at once (or paths that share a counter) ask the owner.
					var ready = ready_paths(u)
					if ready.is_empty():
						break
					if ready.size() == 1:
						_level_up(u, ready[0]["into"], str(ready[0]["id"]))
						continue
					u["path_pending"] = true
					var options = []
					var ids = []
					for path in ready:
						options.append(path["into"])
						ids.append(str(path["id"]))
					_ask(p, "path", options)
					choices.back()["uid"] = u["uid"]
					choices.back()["paths"] = ids
					_log("P%d: %s can level up along %d paths" % [p, card(u["card"])["name"], ids.size()])
					break
				var progress = level_progress(p, u["card"], u["kills"])
				if progress == null or progress["value"] < progress["needed"]:
					break
				_level_up(u, progress["into"])
	_resolve_events()
	_check_deaths()
	_check_winner()
	for p in range(2):
		if never_dry(p):
			_top_up(p)
	if rules >= ONE_RULES:
		_one_in_play()
	elif rules_at_least(2):
		_one_of_each()
	# A pending choice takes priority; the player who had it gets it back after choosing.
	if not choices.is_empty() and phase != "over":
		close_choices()
		if choices[0]["resume"] == -1:
			choices[0]["resume"] = priority
		priority = choices[0]["player"]
	elif phase == "over":
		choices.clear()
	elif phase == "main" and stack.is_empty() and attacks.is_empty() and LastStand.due(self) != LastStand.NO_STAND:
		_end_round()   # the fatal blow has landed and all that was going on is over: the final round starts now
		_settle()

# One champion of each kind (rules 2): while a champion is on your board, copies of it in your hand (any of its forms)
# turn into its champion spell (CardDB.champion_spell_for; Champion's Echo if it has none yet). The spell, once cast,
# puts the champion card back into your deck (_champion_spell). Both sides. A turned card stays a spell.
func _one_of_each():
	for p in range(2):
		var on_board = {}
		for u in players[p]["board"]:
			if is_champion(u) and not u.has("mask_of") and not u.has("reflector"):
				on_board[db.champion_root(u["card"])] = true
		if on_board.is_empty():
			continue
		var hand = players[p]["hand"]
		for i in range(hand.size()):
			var c = card(hand[i])
			if c.get("type", "") != "unit" or not c.get("champion", false):
				continue
			var root = db.champion_root(hand[i])
			if not on_board.has(root):
				continue
			var spell = db.champion_spell_for(root)
			if spell == "" or not db.materialize(spell):
				spell = CHAMPION_ECHO
				if not db.cards.has(spell):
					continue
			_log("P%d: a second %s turns into %s" % [p, c["name"], card(spell)["name"]])
			fx.append({"t": "cards", "how": "champion_spell", "p": p, "card": spell, "from": db.strip_mods(hand[i])})   # UI only
			_count(p, "champion_copies_turned", 1)
			hand[i] = spell

# Rules 5: one champion of each kind in play. An extra copy that got onto the board anyway (freed from capture, stolen
# back, ...) is recalled, keeping the levelled one; every copy in hand and deck turns into the kind's champion spell
# (Champion's Echo if none), remembered in players[p]["stand_ins"] {kind: {spell, ids}}; once the kind is no longer in
# play that many of those spells (hand first, then deck) turn back into the champion, in the form it last had in play
# (players[p]["champ_form"]), items kept.
func _one_in_play():
	for p in range(2):
		var pl = players[p]
		var keep = {}
		var extra = []
		for u in pl["board"]:
			if not is_champion(u) or u.has("mask_of") or u.has("reflector") or int(u.get("owner", p)) != p:
				continue
			var k = db.champion_kind(u["card"])
			if k == "":
				continue
			if not keep.has(k):
				keep[k] = u
			elif _levelled(u) and not _levelled(keep[k]):
				extra.append(keep[k])
				keep[k] = u
			else:
				extra.append(u)
		for u in extra:
			_log("P%d: only one %s can be in play" % [p, card(u["card"])["name"]])
			recall(u)
		var forms = pl.get("champ_form", {})
		for k in keep:
			forms[k] = db.base_of(keep[k]["card"])
		pl["champ_form"] = forms
		var stand = pl.get("stand_ins", {})
		if keep.is_empty() and stand.is_empty():
			continue   # nothing in play to stand in for, nothing to bring back
		for zone in ["hand", "deck"]:
			var cards_in = pl[zone]
			for i in range(cards_in.size()):
				var c = card(cards_in[i])
				if c.get("type", "") != "unit" or not c.get("champion", false):
					continue
				var k = db.champion_kind(cards_in[i])
				if not keep.has(k):
					continue
				var spell = db.kind_spell(k)
				if spell == "" or not db.materialize(spell):
					spell = CHAMPION_ECHO
					if not db.cards.has(spell):
						continue
				var entry = stand.get(k, {"spell": spell, "ids": []})
				entry["ids"].append(cards_in[i])
				stand[k] = entry
				if zone == "hand":
					_log("P%d: a second %s turns into %s" % [p, c["name"], card(spell)["name"]])
					fx.append({"t": "cards", "how": "champion_spell", "p": p, "card": spell, "from": db.strip_mods(cards_in[i])})   # UI only
				_count(p, "champion_copies_turned", 1)
				cards_in[i] = entry["spell"]
		for k in stand.keys():
			if keep.has(k):
				continue
			var entry = stand[k]
			var ids = entry["ids"]
			var at = 0
			for zone in ["hand", "deck"]:
				var cards_in = pl[zone]
				for i in range(cards_in.size()):
					if at >= ids.size():
						break
					if db.base_of(cards_in[i]) != str(entry["spell"]):
						continue
					var back = _restored_copy(ids[at], str(forms.get(k, "")))
					at += 1
					if zone == "hand":
						fx.append({"t": "cards", "how": "champion_back", "p": p, "card": back, "from": db.strip_mods(cards_in[i])})   # UI only
					cards_in[i] = back
			if at > 0:
				_log("P%d: %d %s card%s turn back into the champion" % [p, at, card(entry["spell"])["name"], "" if at == 1 else "s"])
			stand.erase(k)
		pl["stand_ins"] = stand

# A champion unit past its first form (levelled, or a later stance of a levelled form).
func _levelled(u) -> bool:
	return db.base_of(u["card"]) != db.champion_root(u["card"])

# A spare copy coming back: the form its kind last had in play, wearing the copy's own items.
func _restored_copy(orig, form) -> String:
	if form == "" or not db.cards.has(form) or db.champion_kind(form) != db.champion_kind(orig):
		return str(orig)
	var out = form
	for item_id in db.items_on(orig):
		var w = db.with_item(out, item_id)
		if w != "":
			out = w
	return out

# Whether a champion of this card's kind is in play on p's own board (rules 5).
func _kind_in_play(p, id) -> bool:
	var c = card(id)
	if not c.get("champion", false) or c.get("type", "") != "unit":
		return false
	var k = db.champion_kind(id)
	if k == "":
		return false
	for u in players[p]["board"]:
		if is_champion(u) and not u.has("mask_of") and not u.has("reflector") and db.champion_kind(u["card"]) == k:
			return true
	return false

# Whether a champion card may be played now: under rules 2 not while one of its kind is on your board.
func _champion_already_out(p, id) -> bool:
	if rules >= ONE_RULES:
		return _kind_in_play(p, id)
	if not rules_at_least(2) or not card(id).get("champion", false) or card(id).get("type", "") != "unit":
		return false
	var root = db.champion_root(id)
	for u in players[p]["board"]:
		if is_champion(u) and not u.has("mask_of") and not u.has("reflector") and db.champion_root(u["card"]) == root:
			return true
	return false

# Evolve: +2|+2 once, when your other allies together have 6 or more different keywords.
func _check_evolve():
	for p in range(2):
		for u in players[p]["board"]:
			if u.get("evolved", false) or not has_kw(u, "evolve"):
				continue
			var seen = {}
			for ally in players[p]["board"]:
				if ally != u or rules >= KW_RULES:
					for kw in keywords_of(ally):
						seen[kw] = true
			if seen.size() >= (EVOLVE_KEYWORDS_NEW if rules >= KW_RULES else EVOLVE_KEYWORDS):
				u["evolved"] = true
				u["power"] += 2
				u["health"] += 2
				_log("%s evolves" % card(u["card"])["name"])

func _level_up(u, into, path = ""):
	var from_card = u["card"]
	var next_card = card(into)
	_restat(u, u["card"], into)
	var old_list = u["keywords"].duplicate()
	_card_keywords(u, next_card, true)
	for kw in old_list:
		if not u["keywords"].has(kw):
			u["keywords"].append(kw)
	u["card"] = into
	mark_rival(u)
	u.erase("path_pending")
	if path != "":
		u["paths"] = u.get("paths", []) + [path]
		if not players[u["owner"]]["paths"].has(path):
			players[u["owner"]]["paths"].append(path)
	_log("Level up: " + next_card["name"] + (" (path: %s)" % path if path != "" else ""))
	# Power Fantasy: the side's extra level-up payoff
	var bonus = pf(u["owner"])["level_up"]
	u["power"] += bonus["power"]
	u["health"] += bonus["health"]
	for kw in bonus["keywords"]:
		if not u["keywords"].has(kw):
			u["keywords"].append(kw)
	if bonus["heal"]:
		u["damage"] = 0
	var path_name = ""
	for one in card(from_card).get("level_paths", []):
		if str(one["id"]) == path:
			path_name = str(one.get("name", path))
	fx.append({"t": "level_up", "uid": u["uid"], "p": u["owner"], "card": into, "from": from_card, "path": path, "path_name": path_name})
	if tale != null:
		tale.levelled(self, u["owner"], into)
		deed(u, "levels", 1)
	_count(u["owner"], "champion_levelups", 1)
	_broadcast(u["owner"], "champion_levels_up", {"event_unit": u["uid"], "path": path})

# ---------- Power Fantasy ----------
func pf(p):
	return players[p].get("pf", PowerFantasy.plain()) if p >= 0 and p < players.size() else PowerFantasy.plain()

# A power dial rule lever of this side (power_dials.gd "rules"), or `default` when the dials set none.
func dial_rule(p, key, default = null):
	var r = pf(p).get("rules")
	return r.get(key, default) if typeof(r) == TYPE_DICTIONARY else default

# Power dials (star_cards_round): how many cards star powers may still draw or create this round (-1 = no limit);
# use(): count one. Star powers hold the champion's engine, so on the lower steps they add at most this many a round.
func star_cards_left(p) -> int:
	var cap = dial_rule(p, "star_cards_round")
	if cap == null:
		return -1
	return max(0, int(cap) - int(players[p]["counters"].get("dial_star_cards_round", 0)))

func use_star_card(p):
	players[p]["counters"]["dial_star_cards_round"] = int(players[p]["counters"].get("dial_star_cards_round", 0)) + 1

# Power dials (relic_ascended false): Ascended relics (rank 10) play at the rank below, so they fire once.
func _dial_relics(p):
	if dial_rule(p, "relic_ascended", true):
		return
	var rr = db.relic_rank_rules if not db.relic_rank_rules.is_empty() else RelicRanks.DEFAULT_RULES
	var at = int(rr.get("ascend_rank", RelicRanks.DEFAULT_RULES["ascend_rank"]))
	var list = players[p]["powers"]
	for i in range(list.size()):
		var id = str(list[i])
		if id.contains(RelicRanks.SEP) and RelicRanks.is_ascended(rr, RelicRanks.rank_of(id)):
			var lower = RelicRanks.ranked_id(id, at - 1)
			if db.ability_source(lower) != null:
				list[i] = lower

# Power dials (gems_round_star / gems_round_power): a mana gem a star power or adventure power gives before that round
# waits and arrives at that Round Start. Returns true when it was held back.
func hold_gems(p, amount, source) -> bool:
	if amount <= 0 or source == "card" or source == "item":
		return false
	var at = int(dial_rule(p, "gems_round_star" if source == "star" else "gems_round_power", 0))
	if at <= 1 or round_num >= at:
		return false
	var pending = players[p].get("pending_gems", [])
	pending.append([at, amount])
	players[p]["pending_gems"] = pending
	_log("%s: %d mana gem%s held until Round %d (power settings)" % [players[p].get("name", "Player"), amount, "" if amount == 1 else "s", at])
	return true

func _give_pending_gems(pl):
	var pending = pl.get("pending_gems", [])
	if pending.is_empty():
		return
	var keep = []
	for e in pending:
		if int(e[0]) <= round_num:
			pl["gems"] = min(MAX_GEMS, pl["gems"] + int(e[1]))
		else:
			keep.append(e)
	if keep.is_empty():
		pl.erase("pending_gems")
	else:
		pl["pending_gems"] = keep

# The stat multiplier a side applies to a card: champion_stats for champions, unit_stats for the rest.
func stat_mult(p, card_id):
	var s = pf(p)
	return s["champion_stats"] if card(card_id).get("champion", false) else s["unit_stats"]

# Changes a unit's base stats from one card's (scaled) stats to another's; buffs and damage stay.
func _restat(u, from_id, into):
	var p = u["owner"]
	var old = card(from_id)
	var next_card = card(into)
	if next_card.has("power") or old.has("power"):
		u["power"] += (base_stat(p, into, "power") if next_card.has("power") else 0) - (base_stat(p, from_id, "power") if old.has("power") else 0)
	if next_card.has("health") or old.has("health"):
		u["health"] += (base_stat(p, into, "health") if next_card.has("health") else 0) - (base_stat(p, from_id, "health") if old.has("health") else 0)

# A card's scaled Power or Health at this side's power level (summons, level-ups, hand display). `extra`: changes
# made in hand. Power dials may scale what card items add on their own ("stats_by"); otherwise the item stats are
# part of the card's and scale with it.
func base_stat(p, card_id, key, extra = 0) -> int:
	var c = card(card_id)
	var mult = stat_mult(p, card_id)
	if key == "power" and pf(p).has("power_bias"):   # enemy pressure (run_pressure.gd): Power grows more than Health
		mult *= float(pf(p)["power_bias"])
	var n = int(c.get(key, 0)) + int(extra) + sheet_stat(p, card_id, key)
	var sb = pf(p).get("stats_by")
	var parts = c.get("item_stats", {})
	if typeof(sb) != TYPE_DICTIONARY or sb.is_empty() or parts.is_empty():
		return PowerFantasy.scale(n, mult)
	var i = 0 if key == "power" else 1
	var out = 0
	for item_id in parts:
		var part = int(parts[item_id][i])
		n -= part
		out += PowerFantasy.scale(part, mult * float(sb.get(db.item_kind(item_id), 1.0)))
	return PowerFantasy.scale(n, mult) + out

# Power dials card sheet (Cards dial "card_sheet", "sheet_weight"; tools/card_sheet.py): a side's per-card numbers.
# Returns the sheet entry of a card ({} when the side has no sheet or the card is not on it).
func sheet_entry(p, card_id) -> Dictionary:
	var s = pf(p)
	var sid = str(s.get("card_sheet", ""))
	if sid == "":
		return {}
	var sheet = db.power_dials.get(sid, {}).get("sheet", {})
	var e = sheet.get(db.core_of(str(card_id)), {})
	return e if typeof(e) == TYPE_DICTIONARY else {}

# How much the sheet moves a card's printed Power or Health (sheet_weight of the way from printed to the sheet).
func sheet_stat(p, card_id, key) -> int:
	var inner = str(db.cards.get(card_id, {}).get("fused", ""))
	if inner != "" and db.cards.get(inner, {}).has(key):   # a fused card: each half moves by its own sheet entry
		return sheet_stat(p, inner, key) + sheet_stat(p, db.core_of(str(card_id)), key)
	var e = sheet_entry(p, card_id)
	if not e.has(key):
		return 0
	var printed = int(db.cards.get(db.core_of(str(card_id)), {}).get(key, 0))
	return int(round(float(pf(p).get("sheet_weight", 1.0)) * (int(e[key]) - printed)))

# The sheet's multiplier on a card's own effect numbers (spells, and units' abilities), 1.0 when none.
func sheet_effects(p, ctx) -> float:
	if str(pf(p).get("card_sheet", "")) == "":
		return 1.0
	var cid = str(ctx.get("sheet_card", ""))
	if cid == "":
		var u = find_unit(ctx.get("source", -1)) if typeof(ctx.get("source", -1)) == TYPE_INT and int(ctx.get("source", -1)) >= 0 else null
		cid = str(u["card"]) if u != null else ""
	if cid == "":
		return 1.0
	var e = sheet_entry(p, cid)
	if not e.has("effects"):
		return 1.0
	return 1.0 + float(pf(p).get("sheet_weight", 1.0)) * (float(e["effects"]) - 1.0)

# The multiplier effect_amount uses for this context (for card text, src/ui/dial_text.gd).
func effect_amount_mult(p, ctx = {}) -> float:
	var s = pf(p)
	var by = s.get("by")
	if typeof(by) == TYPE_DICTIONARY:
		var src = effect_source(ctx)
		return float(by.get(src, s["effects"])) * (sheet_effects(p, ctx) if src == "card" else 1.0)
	return float(s["effects"]) * (float(s["power_effects"]) if ctx.get("power", "") != "" else 1.0)

# A number in one of a side's effects (damage, healing, buffs); powers and relics also get power_effects.
# With power dials the side has "by" {card, star, power, relic, item}: each source has its own multiplier.
func effect_amount(p, n, ctx = {}):
	var s = pf(p)
	var by = s.get("by")
	if typeof(by) == TYPE_DICTIONARY:
		var src = effect_source(ctx)
		var m = float(by.get(src, s["effects"]))
		if src == "card":
			m *= sheet_effects(p, ctx)
		return PowerFantasy.scale(n, m)
	var mult = s["effects"] * (s["power_effects"] if ctx.get("power", "") != "" else 1.0)
	return PowerFantasy.scale(n, mult)

# Where an effect comes from, for the power dials: "star", "power", "relic", "item" or "card".
func effect_source(ctx) -> String:
	var pw = str(ctx.get("power", ""))
	if pw != "":
		return db.power_kind(pw)
	var it = str(ctx.get("item", ""))
	if it != "":
		return db.item_kind(it)
	return "card"

# The Power and Health a unit card in this side's hand would be summoned with (for the hand display and the AI),
# Everywhere buffs included.
func shown_stats(p, card_id):
	var c = card(card_id)
	var plain = db.strip_mods(card_id)
	var mods = db.mods_of(card_id) if plain != card_id else {"p": 0, "h": 0}
	var ew = everywhere_bonus(p, card_id)
	if typeof(pf(p).get("stats_by")) != TYPE_DICTIONARY and str(pf(p).get("card_sheet", "")) == "":
		var mult = stat_mult(p, plain)
		return [max(0, PowerFantasy.scale(int(c.get("power", 0)), mult) + ew["power"]),
			max(1, PowerFantasy.scale(int(c.get("health", 0)), mult) + ew["health"])]
	return [max(0, base_stat(p, plain, "power", mods["p"]) + ew["power"]),
		max(1, base_stat(p, plain, "health", mods["h"]) + ew["health"])]

# ---------- Everywhere ----------
# An Everywhere buff (buff / grant_keyword / add_stacks with "everywhere": true) reaches the matching units on your
# board now and every matching unit card of yours wherever it is: in hand, in the deck, created or summoned later.
# Cards in hand and deck are not rewritten: each entry is kept in players[p]["everywhere"] (this battle) or
# persist["everywhere"] (scope "adventure": the rest of the adventure) and added when the unit is summoned.
# Entry: {power, health, keyword, stacks, only: {with_subtype, without_subtype, with_keyword, without_keyword,
# champion (true: champions only, false: followers only), card (a base card id: that card's copies)}}.
const EVERYWHERE_OPS = ["buff", "grant_keyword", "add_stacks"]
const EVERYWHERE_MAX = 64   # entries kept per side and scope; equal filters are merged, so this is rarely reached

func everywhere_list(p) -> Array:
	return players[p].get("everywhere", []) + players[p]["persist"].get("everywhere", [])

# Records an Everywhere entry. Entries with the same filter and keyword add up, so repeated buffs stay one entry.
func add_everywhere(p, entry, scope = "game"):
	# UI only: the cards in hand and the deck light up with the buff (battle_fx.gd)
	fx.append({"t": "everywhere", "p": p, "power": int(entry.get("power", 0)), "health": int(entry.get("health", 0)),
		"keyword": str(entry.get("keyword", "")), "only": entry.get("only", {})})
	var store
	if scope == "adventure":
		if typeof(players[p]["persist"].get("everywhere")) != TYPE_ARRAY:
			players[p]["persist"]["everywhere"] = []
		store = players[p]["persist"]["everywhere"]
	else:
		if not players[p].has("everywhere"):
			players[p]["everywhere"] = []
		store = players[p]["everywhere"]
	for e in store:
		if e.get("only", {}) == entry.get("only", {}) and str(e.get("keyword", "")) == str(entry.get("keyword", "")):
			e["power"] = int(e.get("power", 0)) + int(entry.get("power", 0))
			e["health"] = int(e.get("health", 0)) + int(entry.get("health", 0))
			e["stacks"] = int(e.get("stacks", 0)) + int(entry.get("stacks", 0))
			_count(p, "everywhere_buffs", 1)
			return
	if store.size() < EVERYWHERE_MAX:
		store.append(entry)
		_count(p, "everywhere_buffs", 1)

# Whether an Everywhere entry reaches a unit card. extra_kw: keywords the card already gains from earlier entries.
func everywhere_fits(entry, card_id, extra_kw = []) -> bool:
	if not db.cards.has(card_id) and not db.materialize(card_id):
		return false
	var c = card(card_id)
	if c.get("type", "") != "unit":
		return false
	var only = entry.get("only", {})
	if only.has("card") and db.base_of(db.strip_mods(card_id)) != str(only["card"]):
		return false
	if only.has("champion") and bool(c.get("champion", false)) != bool(only["champion"]):
		return false
	var subs = c.get("subtypes", [])
	if only.has("with_subtype") and not subs.has(only["with_subtype"]):
		return false
	if only.has("without_subtype") and subs.has(only["without_subtype"]):
		return false
	var kws = c.get("keywords", []) + extra_kw + c.get("stacks", {}).keys()
	if only.has("with_keyword") and not kws.has(only["with_keyword"]):
		return false
	if only.has("without_keyword") and kws.has(only["without_keyword"]):
		return false
	return true

# What this side's Everywhere buffs give a unit card: {power, health, keywords: [], stacks: {kw: n}, count}.
func everywhere_bonus(p, card_id) -> Dictionary:
	var out = {"power": 0, "health": 0, "keywords": [], "stacks": {}, "count": 0}
	if p < 0 or p >= players.size():
		return out
	for e in everywhere_list(p):
		if not everywhere_fits(e, card_id, out["keywords"]):
			continue
		out["count"] += 1
		out["power"] += int(e.get("power", 0))
		out["health"] += int(e.get("health", 0))
		var kw = str(e.get("keyword", ""))
		if kw != "":
			if is_stacking(kw):
				out["stacks"][kw] = int(out["stacks"].get(kw, 0)) + max(1, int(e.get("stacks", 1)))
			elif not out["keywords"].has(kw):
				out["keywords"].append(kw)
	return out

# A unit entering the board takes its side's Everywhere buffs (Combat.summon).
func _apply_everywhere(p, u):
	var ew = everywhere_bonus(p, u["card"])
	if ew["count"] == 0:
		return
	u["power"] = max(0, u["power"] + ew["power"])
	u["health"] = max(1, u["health"] + ew["health"])
	for kw in ew["keywords"]:
		if not u["keywords"].has(kw):
			u["keywords"].append(kw)
	for kw in ew["stacks"]:
		u["stacks"][kw] = int(u["stacks"].get(kw, 0)) + int(ew["stacks"][kw])
	u["everywhere"] = ew["count"]

# A side's Nexus without the Power Fantasy multiplier (what an adventure keeps after the battle).
func base_nexus(p):
	var n = SmallLands.nexus_after(players[p])
	var mult = pf(p)["nexus"]
	if is_equal_approx(mult, 1.0) or n <= 0:
		return n
	return max(1, int(ceil(n / mult)))

# ---------- sandbox tools ----------
# Testing tools for sandbox battles. They go through apply() like any action, so they are logged and replay exactly.
func _sandbox(p, action):
	if not sandbox:
		return false
	var id = action.get("card", "")
	match action.get("op", ""):
		"add_hand":
			if not db.materialize(id) or players[p]["hand"].size() >= MAX_HAND:
				return false
			players[p]["hand"].append(id)
		"summon":
			if not db.materialize(id):
				return false
			if card(id)["type"] == "landmark":
				if place_landmark(p, id) == null:
					return false
			elif card(id)["type"] != "unit" or summon(p, id) == null:
				return false
		"set_nexus":
			players[p]["nexus"] = clamp(int(action.get("value", 20)), 1, 999)
			players[p]["max_nexus"] = max(players[p]["max_nexus"], players[p]["nexus"])
		"set_mana":
			players[p]["gems"] = clamp(int(action.get("value", 0)), 0, MAX_GEMS)
			players[p]["mana"] = players[p]["gems"]
			players[p]["spell_mana"] = clamp(int(action.get("spell", players[p]["spell_mana"])), 0, MAX_SPELL_MANA)
		"level_up":
			var leveled = false
			for u in players[p]["board"]:
				var rule = card(u["card"]).get("level_up", {})
				if is_champion(u) and rule.has("into") and db.cards.has(rule["into"]):
					_level_up(u, rule["into"])
					leveled = true
				elif is_champion(u) and card(u["card"]).has("level_paths"):
					# Sandbox: the named path ("path" in the action), else the first open one.
					for path in card(u["card"]).get("level_paths", []):
						if path_open(p, path, u) and db.cards.has(path["into"]) and (action.get("path", "") == "" or action["path"] == path["id"]):
							_level_up(u, path["into"], str(path["id"]))
							leveled = true
							break
			if not leveled:
				return false
		"end_round":
			if phase == "mulligan" or not stack.is_empty() or not attacks.is_empty():
				return false
			_end_round()
		"clear_board":
			for u in players[p]["board"]:
				u["doomed"] = true
			_check_deaths()
		_:
			return false
	_log("P%d: [sandbox] %s %s" % [p, action.get("op", ""), card(id)["name"] if db.cards.has(id) else str(action.get("value", ""))])
	return true

# Alternative victory conditions end the game through here.
func declare_winner(p, reason):
	if phase == "over" or (players[1 - p].has("stand") and stand_side != 1 - p and LastStand.saves(self, 1 - p)):
		return
	_store_legacy()
	winner = p
	phase = "over"
	events.clear()
	_log("P%d: won the game (%s)" % [p, reason])

func _check_winner():
	if phase == "over":
		return
	if mission.get("state", "") == "won":
		declare_winner(Mission.HERO, "mission done")
		return
	var lost = []
	for p in range(2):
		lost.append((players[p]["nexus"] <= 0 or players[p]["decked"]) and not LastStand.saves(self, p))
	if lost[0] and lost[1]:
		winner = 2
	elif lost[0]:
		winner = 1
	elif lost[1]:
		winner = 0
	else:
		return
	_store_legacy()
	phase = "over"
	_log("Game over: draw" if winner == 2 else "P%d: won the game" % winner)

# ---------- rounds ----------
# A carried treasure (config side "treasure", AdventureRun state "treasure"; src/progression/treasure_levels.gd) is
# drawn at the Round Start of round TREASURE_CALL_ROUND if it is still in the deck, once a game.
const TREASURE_CALL_ROUND = 3
func _call_treasure():
	if round_num < TREASURE_CALL_ROUND:
		return
	for p in range(2):
		var tr = str(players[p].get("treasure", ""))
		if tr == "" or players[p].get("treasure_called", false):
			continue
		players[p]["treasure_called"] = true
		var base = db.base_of(tr)
		if players[p]["hand"].any(func(id): return db.base_of(id) == base):
			continue
		if players[p]["deck"].any(func(id): return db.base_of(id) == base):
			_log("P%d calls their treasure" % p)
			draw_card(p, false, base)

# A recruited elite (src/adventure/recruits.gd) answers your call: at the Round Start of RECRUIT_CALL_ROUND one is
# drawn, once a game, when none has been drawn yet.
const RECRUIT_CALL_ROUND = 3
func _call_recruit():
	if round_num != RECRUIT_CALL_ROUND:
		return
	for p in range(2):
		var pl = players[p]
		var waiting = pl["deck"].filter(func(id): return Recruits.is_recruit_card(id))
		if waiting.is_empty() or pl["hand"].any(func(id): return Recruits.is_recruit_card(id)) \
				or pl["board"].any(func(u): return Recruits.is_recruit_card(u["card"])) \
				or pl.get("grave", []).any(func(g): return Recruits.is_recruit_card(g.get("card", ""))):
			continue
		_log("P%d's recruit answers the call" % p)
		draw_card(p, false, waiting[0])

# Side config "called": [card ids], drawn from the deck one a round from CALL_ROUND on, in this order: the heroes a boss
# you play as has corrupted, then the boss itself (src/adventure/lair_run.gd).
const CALL_ROUND = 2
func _call_waiting():
	if round_num < CALL_ROUND:
		return
	for p in range(2):
		var pl = players[p]
		while not pl.get("called", []).is_empty():
			var id = pl["called"].pop_front()
			if pl["deck"].has(id):
				draw_card(p, false, id)
				break

func _start_round():
	round_num += 1
	var attacker = (round_num - 1 + first_attacker) % 2
	var stand = LastStand.due(self)   # the final round of a last stand: that side attacks, whoever's round it was
	if stand != LastStand.NO_STAND:
		attacker = stand
	passes = 0
	phase = "main"
	priority = attacker
	_log("--- Round %d ---" % round_num)
	if not field.is_empty():
		Battlefield.round_start(self)
	for p in [attacker, 1 - attacker]:
		# Power dials (alt_win_round): an alternative win that came too early (Effects "win_game") lands now.
		if players[p].has("pending_win") and round_num >= int(dial_rule(p, "alt_win_round", 0)):
			declare_winner(p, players[p]["pending_win"])
			return
	for p in range(2):
		var pl = players[p]
		if pl.has("guard"):
			BossGuard.round_start(self, p)
		pl["gems"] = min(MAX_GEMS, pl["gems"] + 1)
		_give_pending_gems(pl)
		pl["mana"] = pl["gems"]
		pl["attack_token"] = p == attacker
		pl["scout_used"] = false
		pl["equip_locked"] = {}
		for key in pl["uses"]:
			pl["uses"][key]["round"] = 0
		for key in ["dial_star_cards_round", "cards_played_round", "enemy_cards_played_round", "attacks_round", "beats_round", "nexus_hits_round", "spells_cast_round", "nexus_strikes_round", "chimes_rung_round", "countdowns_round"]:
			pl["counters"].erase(key)
		pl.erase("saga")
		pl.erase("line")   # Tumble: a new line of cards each round
		pl["song_last"] = pl.get("song", [])
		pl["song"] = []
		pl["on_beat"] = false
		for u in pl["board"]:
			if has_kw(u, "regeneration"):
				u["damage"] = 0
				u["power"] += kw_bonus(u, "regeneration.grow")
				if rules >= KW_RULES:
					u["health"] += 1   # rules 4: it regrows +0|+1 for good
		draw_card(p)
		if regalia == p:
			# The Regalia: whoever holds the crown draws 1 more at Round Start (counter regalia_rounds).
			draw_card(p)
			_count(p, "regalia_rounds", 1)
		_grow_hand(p)
	if stand != LastStand.NO_STAND:
		LastStand.begin(self, stand)
	# Bide (Wilmot): waiting cards count down and go off.
	for p in range(2):
		_tick_bide(p)
	# Corrupted units take 1 damage at Round Start (after healing, so Regeneration does not undo it).
	for p in range(2):
		for u in players[p]["board"].duplicate():
			if has_kw(u, "corrupted"):
				fx.append({"t": "keyword", "uid": u["uid"], "kw": "corrupted"})
				damage_unit(u, 1 + kw_bonus(u, "corrupted.damage"), true)
			# Wither N: loses N Power and N Health for good (Cleanse removes Wither).
			var w = stacks_of(u, "wither")
			if w > 0:
				w += kw_bonus(u, "wither.amount")
				u["power"] = max(0, u["power"] - w)
				u["health"] -= w
				fx.append({"t": "keyword", "uid": u["uid"], "kw": "wither"})
				_log("%s withers (%d)" % [card(u["card"])["name"], w])
			if has_kw(u, "rivalry") and rival_of(u) == null:
				mark_rival(u)
	_fickle_drift()
	if season >= 0:
		turn_season(1)
	if not monster.is_empty():
		Monster.round_start(self)
	EnemyPlans.land(self)
	_check_deaths()
	_call_treasure()
	for p in [attacker, 1 - attacker]:
		SmallLands.climb(self, p)
	_call_recruit()
	_call_waiting()
	if not mission.is_empty():
		Mission.round_start(self)
	_round_starting = true
	for p in [attacker, 1 - attacker]:
		_broadcast(p, "round_start", {})   # units, landmarks, powers (and op echo "round_start")
	_resolve_events()
	_round_starting = false
	# Countdowns tick after Round Start abilities.
	for p in [attacker, 1 - attacker]:
		for l in players[p]["landmarks"].duplicate():
			advance_countdown(l, 1)
			_resolve_events()
	EnemyPlans.announce(self)
	TurnTide.round_start(self)

func _end_round():
	EnemyPlans.round_end(self)
	TurnTide.round_end(self)
	_store_legacy()
	_settle_gambits()
	for p in range(2):
		for u in players[p]["board"]:
			_queue_unit(u, "round_end", {})
		for l in players[p]["landmarks"]:
			_queue_landmark(l, "round_end", {})
		_fire_powers(p, "round_end", {})
	_resolve_events()
	_unveil_all()
	for p in range(2):
		SmallLands.calm(self, p)
	_resolve_events()
	return_borrowed()
	_fade_fleeting()
	for p in range(2):
		var pl = players[p]
		pl["spell_mana"] = min(MAX_SPELL_MANA, pl["spell_mana"] + pl["mana"])
		for u in pl["board"]:
			if has_kw(u, "ephemeral"):
				u["doomed"] = true
	_check_deaths()
	_resolve_events()
	for pl in players:
		for u in pl["board"]:
			# Damage beyond the base health must not kill a unit when a temporary buff expires.
			if u["health_temp"] > 0:
				u["damage"] = max(0, u["damage"] - u["health_temp"])
			u["power_temp"] = 0
			u["health_temp"] = 0
			u["keywords_temp"] = []
			u["keywords"].erase("barrier")
			u["keywords_equip"].erase("barrier")
			u["frozen"] = false
			u["stunned"] = false
	_check_winner()
	if phase != "over" and not mission.is_empty():
		Mission.round_end(self)
		_check_deaths()
		_resolve_events()
		_check_winner()
	if phase != "over" and round_limit > 0 and round_num >= round_limit:
		declare_winner(1, "the puzzle's last round ended")
	if phase != "over" and flee_round > 0 and round_num >= flee_round:
		fled = true
		declare_winner(0, "the golden foe fled")
	if phase != "over" and stand_side != -1:
		declare_winner(1 - stand_side, "the last stand has fallen")
	if phase != "over":
		_start_round()

# Veiled (Maelis, 2026-12-08): at Round End each face-down stand-in whose real card's unveil cost ("veil" "cost") you can
# pay from your unspent mana unveils, oldest first: the mana is spent and it turns into the real card (Combat.transform
# keeps its damage and buffs), then its "on_unveil" abilities run. Counter unveils, trigger ally_unveils.
# The real card is in u["veiled_card"]; the AI and the enemy's screen never read it.
func unveil(u) -> bool:
	if u == null or not u.has("veiled_card"):
		return false
	var p = u["owner"]
	var real = str(u["veiled_card"])
	var cost = int(card(real).get("veil", {}).get("cost", 0))
	if players[p]["mana"] < cost:
		return false
	players[p]["mana"] -= cost
	u.erase("veiled_card")
	transform(u, real)
	_count(p, "unveils", 1)
	fx.append({"t": "keyword", "uid": u["uid"], "kw": "veiled"})
	_log("%s is unveiled" % card(real)["name"])
	_queue_unit(u, "on_unveil", {})
	_broadcast(p, "ally_unveils", {"event_unit": u["uid"]})
	return true

func _unveil_all():
	for p in range(2):
		for u in players[p]["board"].duplicate():
			if u.has("veiled_card"):
				unveil(u)
	_resolve_events()

# Fleeting cards still in hand at Round End leave it (not a discard: no discard triggers). Counter "fleeting_faded".
func _fade_fleeting():
	for p in range(2):
		var hand = players[p]["hand"]
		for i in range(hand.size() - 1, -1, -1):
			if db.is_fleeting(hand[i]) or card(hand[i]).get("keywords", []).has("fleeting"):
				var gone = hand[i]
				hand.remove_at(i)
				to_grave(p, gone, "faded")
				_count(p, "fleeting_faded", 1)
				fx.append({"t": "cards", "how": "fade", "p": p, "card": db.strip_mods(gone)})   # UI only
				_log("%s fades from hand" % card(gone)["name"])

# ---------- The Forgotten One (2026-12-09) ----------
# Spots (Juleth, Jarek): a mark on one position (0 .. MAX_BOARD-1, the board's left-to-right order) of a side's board,
# made by player `by`, holding a keyword. Marking a position a unit stands on springs at once on that unit; an empty
# position keeps the mark in players[side]["spots"] until a unit arrives there (Combat.summon). Springing grants the
# keyword (a stack for stacking ones), runs the unit's "on_spot" abilities (the keyword's own abilities do the work:
# Wet Floor stuns, Underlay gives +0|+2...), counts spots_sprung for `by` and fires spot_springs for `by`. A sprung
# mark is gone unless it was made with keep or `by` has counter spots_keep. Counts: spots (marks on the enemy side).
func mark_spot(by, side, pos, kw, keep = false):
	if pos < 0 or pos >= MAX_BOARD or kw == "" or phase == "over":
		return
	var spot = {"pos": pos, "kw": kw, "by": by, "keep": keep}
	var board = players[side]["board"]
	if pos < board.size():
		spring_spot(board[pos], spot)
		return
	if not players[side].has("spots"):
		players[side]["spots"] = []
	var list = players[side]["spots"]
	for i in range(list.size()):
		if int(list[i]["pos"]) == pos:
			list[i] = spot
			return
	list.append(spot)
	fx.append({"t": "spot", "p": side, "pos": pos, "kw": kw})   # UI only
	_log("P%d marks a %s spot on P%d's board" % [by, db.keywords.get(kw, {}).get("name", kw), side])

# The positions of a side's board a new mark can go: "next_empty" (where the next unit will stand), "all_empty",
# "random_empty" (empty and not yet marked).
func spot_positions(side, at) -> Array:
	var taken = []
	for s in players[side].get("spots", []):
		taken.append(int(s["pos"]))
	var free = []
	for i in range(players[side]["board"].size(), MAX_BOARD):
		if not taken.has(i):
			free.append(i)
	match at:
		"next_empty":
			return [] if free.is_empty() else [free[0]]
		"all_empty":
			return free
		"random_empty":
			return [] if free.is_empty() else [free[rng.next_int(free.size())]]
	return []

func spring_spot(u, spot):
	if u == null:
		return
	var kw = str(spot["kw"])
	if is_stacking(kw):
		add_stacks(u, kw, 1)
	elif not u["keywords"].has(kw):
		u["keywords"].append(kw)
	var by = int(spot["by"])
	fx.append({"t": "keyword", "uid": u["uid"], "kw": kw})   # UI only
	_count(by, "spots_sprung", 1)
	_log("%s steps on a %s spot" % [card(u["card"])["name"], db.keywords.get(kw, {}).get("name", kw)])
	_queue_unit(u, "on_spot", {"event_unit": u["uid"]})
	_broadcast(by, "spot_springs", {"event_unit": u["uid"]})

func _spot_arrival(p, u):
	var list = players[p].get("spots", [])
	if list.is_empty():
		return
	var pos = players[p]["board"].find(u)
	for s in list.duplicate():
		if int(s["pos"]) != pos:
			continue
		spring_spot(u, s)
		if not s.get("keep", false) and int(players[int(s["by"])]["counters"].get("spots_keep", 0)) <= 0:
			list.erase(s)

# Notebook (the Professor): once a side has counter notebook_open, every keyword on an enemy unit that comes into play
# (and every keyword op study reads) goes into players[p]["notebook"], once each; counter studied = its size.
# Op grant_studied hands them out; the Antidote keyword (keyword field "antidote": true) takes them away.
func _note_keywords(q, u):
	if int(players[q]["counters"].get("notebook_open", 0)) <= 0:
		return
	study(q, u)

func study(q, u):
	if u == null:
		return
	if not players[q].has("notebook"):
		players[q]["notebook"] = []
	for kw in keywords_of(u):
		if kw == "everywhere" or players[q]["notebook"].has(kw):
			continue
		players[q]["notebook"].append(kw)
		_count(q, "studied", 1)
		_log("P%d writes %s in the Notebook" % [q, db.keywords.get(kw, {}).get("name", kw)])

# Keywords a Notebook may give an ally: not harmful, not a mark of what a unit is.
const NOT_GIVEN = ["vulnerable", "ephemeral", "immobile", "everywhere", "fleeting", "corrupted", "wither", "doomed"]

func studied_gifts(p, u) -> Array:
	var out = []
	for kw in players[p].get("notebook", []):
		if NOT_GIVEN.has(kw) or db.keywords.get(kw, {}).get("harmful", false) or db.keywords.get(kw, {}).get("antidote", false):
			continue
		if u != null and keywords_of(u).has(kw):
			continue
		out.append(kw)
	return out

func has_antidote(u) -> bool:
	for kw in keywords_of(u):
		if db.keywords.get(kw, {}).get("antidote", false):
			return true
	return false

# Antidote: when a unit with it fights (attacks or blocks), its foe loses every keyword in the Notebook of the
# Antidote unit's side, for good. Counter antidotes.
func _antidote_pair(a, b):
	if a == null or b == null:
		return
	for pair in [[a, b], [b, a]]:
		if not has_antidote(pair[0]):
			continue
		var foe = pair[1]
		var book = players[pair[0]["owner"]].get("notebook", [])
		var lost = false
		for kw in book:
			for list_name in ["keywords", "keywords_temp", "keywords_equip"]:
				if foe[list_name].has(kw):
					foe[list_name].erase(kw)
					lost = true
			if foe["stacks"].has(kw):
				foe["stacks"].erase(kw)
				lost = true
		if lost:
			_count(pair[0]["owner"], "antidotes", 1)
			fx.append({"t": "keyword", "uid": pair[0]["uid"], "kw": "antidote"})   # UI only
			_log("%s neutralises %s" % [card(pair[0]["card"])["name"], card(foe["card"])["name"]])

func _log(line):
	log_lines.append(line)
