extends RefCounted
# Battle animations. The combat screen is rebuilt after every move, so animations come from what changed
# between two renders: plan() compares a snapshot of the board before with the battle now (plus the engine's
# fx list of plays, casts and strikes) and returns a list of steps; play() runs them on the new widgets.
# plan() is plain data and tested headless. The "effects" setting picks how much runs:
#   full: everything (lunges, fly-ins, shakes, the cast card); reduced: flashes and fades only; off: nothing.

const UITheme = preload("res://src/ui/ui_theme.gd")
const Entrance = preload("res://src/ui/card_entrance.gd")
const UltimateUI = preload("res://src/ui/ultimate_ui.gd")
const TeamUI = preload("res://src/ui/team_ui.gd")
const GuardUI = preload("res://src/ui/guard_ui.gd")
const LastStandUI = preload("res://src/ui/last_stand_ui.gd")
const MissionUI = preload("res://src/ui/mission_ui.gd")
const PlanUI = preload("res://src/ui/plan_ui.gd")
const TideUI = preload("res://src/ui/tide_ui.gd")
const SmallLandsUI = preload("res://src/ui/small_lands_ui.gd")
const GiantUI = preload("res://src/ui/giant_ui.gd")
const MonsterUI = preload("res://src/ui/monster_ui.gd")
const MONSTER_LEAD = 0.5     # from a wild monster's rush to its first bolt (monster_ui.gd)
const BattlefieldView = preload("res://src/ui/battlefield_view.gd")
const Reactions = preload("res://src/ui/drama/unit_reactions.gd")   # units flinch, brace, cheer and slump
const BossFall = preload("res://src/ui/drama/boss_fall.gd")
const Finishers = preload("res://src/ui/drama/finishers.gd")        # each champion's own final blow
const Drama = preload("res://src/ui/drama/drama.gd")
const Scars = preload("res://src/ui/drama/board_scars.gd")          # cracks and scorches that stay on the table
const Signature = preload("res://src/ui/drama/signature.gd")        # each legendary card's own way in
const Camera = preload("res://src/ui/drama/camera.gd")              # the screen leans in on the great moments
const LivingHand = preload("res://src/ui/drama/living_hand.gd")     # playable cards rise, partners glow
const Portraits = preload("res://src/ui/drama/portraits.gd")         # the heroes wince, gloat and wear down
const MoodLight = preload("res://src/ui/drama/mood_light.gd")       # the board's light follows the fight
const Weather = preload("res://src/ui/drama/weather.gd")            # snow, embers, rain over the table
const FightMusic = preload("res://src/ui/drama/battle_music.gd")
const Deaths = preload("res://src/ui/drama/death_looks.gd")         # ash, ice, shadow...: deaths by what killed them
const STRIKE_GAP = 0.28     # seconds between one strike and the next in a combat
const LUNGE_IN = 0.13       # attacker moving to its target
const LUNGE_OUT = 0.22      # and back
const CAST_GAP = 0.45
const BIG_HIT = 5           # damage numbers this size or more are drawn bigger, with a bigger burst
const HUGE_HIT = 10         # and these are huge and golden (Power Fantasy fights reach them often)
const HIT_STOP_MIN = 4      # a hit this big on a unit freezes the action for a moment (full effects only)
const NEXUS_STOP_MIN = 3    # the same for Nexus damage
const HIT_STOP = 0.07       # seconds the action freezes
const HIT_STOP_SCALE = 0.06 # how slow time runs during the freeze
const OVERKILL_BY = 3      # a strike leaving its target this far below 0 Health is an overkill (the unit is thrown)
const THROWN_TIME = 0.6    # an overkilled unit spinning off the table
const ROUND_BANNER = 1.7    # seconds the round banner stays up (astralab's 1.7 s)
const BANNER_FADE = 0.3     # the last part of it, fading out
const DRAW_FLIGHT = 0.52   # a drawn card flying from the deck to the hand (astralab's 0.52 s)
const ZAP_FLIGHT = 0.2      # a bolt of ability damage flying from its source to its target (2x and 3x)
const READ_ZAP_FLIGHT = 0.3 # the same at 1x, slow enough to follow with the eye
const ZAP_STAGGER = 0.05    # each further bolt in one move leaves this much after the one before (2x and 3x)
const READ_ZAP_STAGGER = 0.08  # at 1x
const ZAP_STAGGER_MAX = 0.32   # and all of them have left within this (a board-wide burn stays quick)
const PILE_SHOWN = 3        # card faces shown when cards are discarded, burned or shuffled in (the count says the rest)
# What a unit that changes sides or stats says over itself: engine fx "turn" how -> [words, colour]
const TURN_WORDS = {"seize": ["SEIZED", [1.0, 0.5, 0.85]], "cross": ["CROSSES OVER", [0.75, 0.9, 1.0]],
	"home": ["GOES HOME", [0.75, 0.9, 1.0]], "invert": ["INVERTED", [0.8, 0.6, 1.0]],
	"distort": ["DISTORTED", [0.55, 0.95, 0.75]]}
const ZAP_MAX = 12          # at most this many such bolts in one move (a board-wide burn shows a dozen, not fifty)
const Haptics = preload("res://src/ui/haptics.gd")
const Combo = preload("res://src/ui/combo_finish.gd")   # a long chain of damage: every hit bigger, one big last one
const HudWidgets = preload("res://src/ui/hud_widgets.gd")
const Juice = preload("res://src/ui/battle_juice.gd")
const Motion = preload("res://src/ui/astral_motion.gd")
const Moments = preload("res://src/ui/keyword_moments.gd")
const Sigils = preload("res://src/ui/keyword_sigils.gd")
const BuffFx = preload("res://src/ui/buff_fx.gd")
const FlowFx = preload("res://src/ui/flow_fx.gd")
const Weight = preload("res://src/ui/card_weight.gd")
const LandSounds = preload("res://src/ui/land_sounds.gd")   # every region lands with a sound of its own
const Small = preload("res://src/ui/small_moments.gd")   # the little effects share one short window
const Blows = preload("res://src/ui/blow_weight.gd")   # how hard a unit strikes: tap, solid, heavy, giant
const BattleSounds = preload("res://src/ui/battle_sounds.gd")
const FxTheme = preload("res://src/ui/ui_theme.gd")
const Painted = preload("res://src/ui/vfx/painted_fx.gd")   # painted layers and shaders over these animations

# Settings (main.apply_settings, settings_model.gd): animation speed (2.0 = twice as fast), screen shakes and
# bright flashes (off for photosensitive players: no white-hot flashes or bursts, numbers and fades stay).
static var speed = 1.0
# Readable pacing (battle speed 1x; main.apply_settings sets it): blows come a little further apart, a spell's card
# is held up longer and its effects land once it has been read, and an enemy's card is shown a moment longer.
# 2x and 3x keep the quick timings (Thomas, 2.2 playtest: "card effects and plays happen too fast on 1x").
static var readable = true
const READ_STRIKE_GAP = 0.36   # between blows at 1x (STRIKE_GAP otherwise)
const READ_CAST_GAP = 0.85     # between spells resolving at 1x (CAST_GAP otherwise)
const READ_AFTER_CAST = 0.6    # a spell's effects land this long after its card shows at 1x (0.3 otherwise)
const READ_CAST_HOLD = 0.95    # how long a cast spell's card is held up at 1x (0.5 otherwise)
const READ_REVEAL = 0.3        # extra hold on an enemy's played card at 1x
const FOCUS_LEAD = 0.3         # a unit about to be affected is marked this long before the effect lands
const FOCUS_HOLD = 0.75        # and the mark stays this long after it

static func strike_gap() -> float:
	return READ_STRIKE_GAP if readable else STRIKE_GAP

# How long an ability's bolt flies (zap steps carry it as "flight").
static func zap_flight() -> float:
	return READ_ZAP_FLIGHT if readable else ZAP_FLIGHT

static func cast_hold() -> float:
	return READ_CAST_HOLD if readable else 0.5
static var shake = true
static var flashes = true

# Damage and healing number colours: red and green, or the colour-blind palette's pair (UITheme.colour_mode).
static func _hurt_colour() -> Color:
	return FxTheme.bad() if FxTheme.colour_safe else Color(1.0, 0.4, 0.4)

static func _heal_colour() -> Color:
	return FxTheme.good() if FxTheme.colour_safe else Color(0.5, 1.0, 0.5)

# Every battle animation tween runs through here so the animation speed setting applies to all of them.
static func _tween(node) -> Tween:
	var t = node.create_tween()
	t.set_speed_scale(clamp(speed, 0.25, 8.0))
	return t

# What the board looks like now, for the next plan().
static func snapshot(game):
	var units = {}
	for p in range(2):
		var i = 0
		for u in game.players[p]["board"]:
			var hp = game.health_of(u)
			var status = []
			if u.get("frozen", false):
				status.append("frostbite")
			if u.get("stunned", false):
				status.append("stun")
			if u.get("silenced", false):
				status.append("silence")
			var data = game.card(u["card"])
			units[u["uid"]] = {"side": p, "card": u["card"], "health": hp, "power": game.power_of(u), "slot": i,
				"max": hp + int(u.get("damage", 0)), "kw": game.keywords_of(u), "status": status,
				"cost": int(data.get("cost", 0)), "champ": bool(data.get("champion", false))}
			if units[u["uid"]]["champ"] and game.db != null:
				units[u["uid"]]["root"] = game.db.champion_root(u["card"])   # its own level-up painting (PaintedFx)
			if str(u.get("equip", "")) != "":
				units[u["uid"]]["equip"] = str(u["equip"])   # equipment snapping on, Forge blows (flow_fx.gd)
				units[u["uid"]]["forge"] = int(u.get("forge", 0))
			i += 1
	var lands = {}
	for p in range(2):
		for l in game.players[p]["landmarks"]:
			lands[l["uid"]] = {"side": p, "card": l["card"], "countdown": int(l.get("countdown", -1))}
	return {"units": units, "lands": lands, "battle_phase": str(game.phase), "nexus": [game.players[0]["nexus"], game.players[1]["nexus"]],
		"round": game.round_num, "over": game.phase == "over", "winner": game.winner,
		"lost": [int(game.players[0].get("nexus_lost", 0)), int(game.players[1].get("nexus_lost", 0))],
		"phase": [_phase_turned(game, 0), _phase_turned(game, 1)], "phase_name": [_phase_name(game, 0), _phase_name(game, 1)],
		"played": int(game.players[0]["counters"].get("cards_played_round", 0)), "token": [game.players[0]["attack_token"], game.players[1]["attack_token"]],
		"hand": game.players[0]["hand"].duplicate(), "hand_n": [game.players[0]["hand"].size(), game.players[1]["hand"].size()],
		"mana": [[game.players[0]["mana"], game.players[0]["gems"], game.players[0]["spell_mana"]],
			[game.players[1]["mana"], game.players[1]["gems"], game.players[1]["spell_mana"]]]}

# Has this side's Nexus reached half with a power waiting for that (a boss phase)? Looked up only once it is at half.
static func _phase_turned(game, p) -> bool:
	if not game.players[p].get("half_fired", false):
		return false
	for id in game.players[p].get("powers", []):
		var src = game.db.ability_source(id) if game.db != null else null
		if src != null:
			if int(src.get("phase", 1)) > 1:
				return true
			for ab in src.get("abilities", []):
				if ab.get("trigger", "") == "nexus_half":
					return true
	return false

# The name of the boss's second-phase power ("phase": 2) once its phase has come, for the SECOND PHASE banner; "".
static func _phase_name(game, p) -> String:
	if not game.players[p].get("half_fired", false) or game.db == null:
		return ""
	for id in game.players[p].get("powers", []):
		var src = game.db.ability_source(id)
		if src != null and int(src.get("phase", 1)) > 1:
			return str(src.get("name", ""))
	return ""

# Which of your hand cards are new since the last render (drawn or created): indexes into the new hand.
# Cards only ever join at the end, so the new ones are the ones left over after matching the old hand in order.
static func new_hand_cards(before_hand, after_hand):
	var left = {}
	for id in before_hand:
		left[id] = left.get(id, 0) + 1
	var out = []
	for i in range(after_hand.size()):
		var id = after_hand[i]
		if left.get(id, 0) > 0:
			left[id] -= 1
		else:
			out.append(i)
	return out

# How hard the screen shakes for this much Nexus damage, in pixels. It keeps growing with the damage (it used to be
# at its strongest from 8 damage on, which an adventure deals all the time).
static func quake_for(amount):
	return clamp(2.5 + 1.6 * sqrt(max(0.0, float(amount))), 4.0, 16.0)

# The steps to show for the change from `before` (a snapshot) to `after` (a snapshot), given the engine fx
# entries added in between. Each step: {anim, at (seconds from now), ...}.
static func plan(before, after, events, level):
	if level == "off" or before.is_empty():
		return []
	var full = level == "full"
	var overkill = {}      # uid -> true when a strike left it OVERKILL_BY or more below 0 Health
	var out = []
	var impact = {}        # uid or "nexus0"/"nexus1" -> when it is first struck
	# a new round: a banner across the table saying whose attack it is
	if int(after.get("round", 0)) > int(before.get("round", 0)) and int(after.get("round", 0)) > 0:
		var tok = after.get("token", [false, false])
		var holder = 0 if tok[0] else (1 if tok[1] else -1)
		out.append({"anim": "round", "at": 0.0, "round": int(after["round"]), "side": holder, "slide": full})
	var t = 0.0
	# spells resolving: the card shows in the middle of the table, one after another
	var cast_t = 0.0
	for e in events:
		if e.get("t") == "cast":
			out.append({"anim": "cast", "at": cast_t, "card": e["card"], "side": e["p"], "full": full})
			cast_t += (READ_CAST_GAP if readable else CAST_GAP) if full else 0.25
	# effects of a spell land once its card has been seen
	var after_cast = (READ_AFTER_CAST if readable and full else 0.3) if cast_t > 0.0 else 0.0
	var gap = strike_gap()
	# strikes in combat: the attacker lunges at its target, the target flashes when hit. Strikes that come with a
	# spell (a Volley's blades, a spell that makes a unit strike) wait until its card has been read, as its other
	# effects do: before, the blades flew under the card still shown in the middle of the table
	var s0 = after_cast
	var n = 0
	# when each blow leaves and how heavy it is: taps come quickly, a giant takes its time (blow_weight.gd)
	var beats = Blows.beats(events, before["units"], after["units"], gap, s0) if full else {"at": [], "blow": {}, "end": 0.0}
	var strike_at = func(k): return beats["at"][k] if k < beats["at"].size() else s0 + k * gap
	var heaviest = -1      # tier of the heaviest blow of this move
	var prev = {}
	var landed = {}        # uid or "nexus0"/"nexus1" -> [{at, to}] for each strike, in order (strike by strike)
	# damage from abilities and spells (op damage/drain, the Wyrm's bite): a bolt flies from its source to what it
	# hurts and the hit lands when it arrives (full effects; a spell's own bolt already flies to its chosen target)
	var zaps = []
	var rush = 0.0         # when a wild monster's next bolt leaves
	var zap_land = {}      # uid or "nexus0"/"nexus1" -> when the first bolt reaches it
	var zflight = zap_flight()
	var zstagger = READ_ZAP_STAGGER if readable else ZAP_STAGGER
	# a long chain of damage plays hit by hit, each stronger, the last one strongest (combo_finish.gd; {} = no chain)
	var combo = Combo.Run.new(Combo.read(events), readable) if full and Drama.on() else null
	if combo != null and combo.chain.is_empty():
		combo = null
	var cast_targets = {}
	for e in events:
		if e.get("t") == "cast" and typeof(e.get("target", -1)) == TYPE_INT:
			cast_targets[e["target"]] = true
	for ei in range(events.size()):
		var e = events[ei]
		if e.get("t") == "zap" or e.get("t") == "wyrm":
			if not full or (zaps.size() >= ZAP_MAX and combo == null):
				continue
			var src = int(e.get("src", -1))
			var key = ("nexus%d" % int(e["nexus"])) if e.has("nexus") else e.get("dst", -1)
			if e.get("t") == "wyrm":
				key = "nexus%d" % int(e.get("p", 0))
			var unseen = (typeof(key) == TYPE_INT and src == key) or (src == -1 and cast_targets.has(key))   # no bolt of its own
			if unseen and combo == null:
				continue
			# launched as the strike before it lands (or once the spell has been seen)
			# bolts in one move leave one after another, so two effects of one ability read as two
			var launch = (strike_at.call(n - 1) + LUNGE_IN if n > 0 else after_cast) + min(zaps.size() * zstagger, ZAP_STAGGER_MAX)
			if combo != null:
				launch = combo.launch(ei, strike_at.call(n - 1) + LUNGE_IN if n > 0 else after_cast, launch)
				combo.land(ei, e, key, launch + zflight, landed)
				if unseen or combo.crowded(ei, zaps.size()):
					continue
			var z = {"anim": "zap", "at": launch, "flight": zflight, "src": src, "side": int(e.get("p", 0)), "kind": "curse" if e.get("t") == "wyrm" else str(e.get("kind", "hurt"))}
			if typeof(key) == TYPE_STRING:
				z["nexus"] = int(key.substr(5))
				if e.get("t") == "wyrm":
					z["side"] = -1   # the Wyrm rises from the middle of the table
			else:
				z["uid"] = key
			zaps.append(z)
			if not zap_land.has(key):
				zap_land[key] = launch + zflight
			continue
		if e.get("t") == "monster_act":   # a wild monster attacks both sides: it rears up, then a bolt flies to each it bites
			rush = (strike_at.call(n - 1) + LUNGE_IN + 0.3 if n > 0 else after_cast) + zaps.size() * zstagger
			if full and int(after.get("round", 0)) > int(before.get("round", 0)):
				rush = max(rush, MonsterUI.ROUND_WAIT)   # once the round has been called
			out.append({"anim": "monster_act", "at": rush, "move": str(e["move"]), "angry": int(e["angry"]), "bites": e["bites"], "full": full})
			rush += MONSTER_LEAD if full else 0.0
			continue
		if e.get("t") == "monster_bite":
			var bitten = ("nexus%d" % int(e["nexus"])) if e.has("nexus") else e["uid"]
			if full:
				var b = {"anim": "zap", "at": rush, "flight": zflight, "src": -1, "side": -1, "kind": "hurt", "monster": true}
				b["nexus" if e.has("nexus") else "uid"] = e.get("nexus", e.get("uid"))
				zaps.append(b)
			if not zap_land.has(bitten):
				zap_land[bitten] = rush + (zflight if full else 0.0)
			rush += 0.07 if full else 0.0
			continue
		if e.get("t") != "strike":
			continue
		# a blocker strikes back at the same moment as the attacker strikes it
		var counter = Blows.answers(prev, e)
		if counter:
			n -= 1
		var at = strike_at.call(n)
		var blow = int(beats["blow"].get(ei, -1))   # -1 without full effects
		heaviest = max(heaviest, blow)
		if counter:
			out.append({"anim": "clash", "at": at + (LUNGE_IN if full else 0.0), "a": e["dst"], "b": e["src"], "blow": max(blow, int(beats["blow"].get(ei - 1, -1)))})
		prev = {} if counter else e
		var key = ("nexus%d" % e["nexus"]) if e.has("nexus") else e["dst"]
		if not impact.has(key):
			impact[key] = at + (LUNGE_IN if full else 0.0)
		if e.has("dst") and int(e.get("hp", 0)) <= -OVERKILL_BY:
			overkill[key] = true
		if e.has("hp") or e.has("nx"):
			if not landed.has(key):
				landed[key] = []
			landed[key].append({"at": at + (LUNGE_IN if full else 0.0), "to": int(e.get("hp", e.get("nx", 0))), "blow": blow})
			if combo != null:
				combo.blade(ei, e, key, landed[key][-1])
		if full:
			# blade: a Volley's Spectral Blade flies all the way into its target as a sword of light
			var src_u = before["units"].get(e["src"], after["units"].get(e["src"], {}))
			var step = {"anim": "lunge", "at": at, "uid": e["src"], "trail": true, "card": str(e.get("card", "")), "blade": e.get("blade", false),
				"side": int(src_u.get("side", 0)), "power": int(src_u.get("power", 0)), "blow": blow, "draw": Blows.wind(blow, gap)}
			if e.has("nexus"):
				step["nexus"] = e["nexus"]
				if e.get("caravan", false):
					step["caravan"] = true   # a mission's caravan takes it (mission_ui.gd)
			else:
				step["target"] = e["dst"]
			out.append(step)
		n += 1
	var struck = (beats["end"] + LUNGE_IN if n > 0 else s0 + LUNGE_IN) if full else s0 + n * gap
	var fought = struck      # when the blows are over; a chain of bolts may go on after them
	if combo != null:
		struck = max(struck, combo.over() + 0.05)
	out.append_array(zaps)
	# units leaving the board without dying, or changing sides or shape (engine fx "gone", "capture", "turn")
	var gone = {}
	var marks = {}
	for e in events:
		match e.get("t"):
			"gone":
				gone[e["uid"]] = {"how": str(e["how"])}
			"capture":
				gone[e["uid"]] = {"how": "capture", "by": e.get("by", -1)}
			"turn":
				marks[e["uid"]] = str(e.get("how", ""))
	for uid in marks:
		if after["units"].has(uid) and TURN_WORDS.has(marks[uid]):
			var tw = TURN_WORDS[marks[uid]]
			out.append({"anim": "tag", "at": zap_land.get(uid, struck if n > 0 else after_cast) + 0.05, "uid": uid, "text": tw[0], "colour": tw[1],
				"moves": marks[uid] != "invert"})
	# a unit that became another card (Petrify, a stance swap...) without levelling up says so
	var levelling = {}
	for e in events:
		if e.get("t") == "level_up":
			levelling[e["uid"]] = true
	for uid in after["units"]:
		if before["units"].has(uid) and not levelling.has(uid) and not marks.has(uid) \
				and _base_card(before["units"][uid]["card"]) != _base_card(after["units"][uid]["card"]):
			out.append({"anim": "tag", "at": zap_land.get(uid, after_cast) + 0.05, "uid": uid, "text": "TRANSFORMED", "colour": [0.7, 0.85, 1.0]})
	# cards discarded, burned off the top of a deck or shuffled into the enemy's: a few card faces at that deck
	# (two piles overlap: the words stand at different places)
	var piles = {}
	for e0 in events:
		var e = e0
		if e.get("t") == "champion_call" and str(e.get("how", "")) == "shuffle":
			e = {"t": "cards", "how": "call", "p": int(e.get("p", 0)), "card": str(e.get("card", ""))}   # the champion shuffled in
		if e.get("t") == "cards":
			var pk = "%s:%d" % [e["how"], int(e["p"])]
			if not piles.has(pk):
				piles[pk] = {"anim": "pile", "at": max(after_cast, struck if n > 0 else 0.0) + 0.05 + piles.size() * 0.15, "how": str(e["how"]), "side": int(e["p"]), "cards": [], "n": 0}
			piles[pk]["n"] += 1
			if e.has("amount"):
				piles[pk]["amount"] = int(e["amount"])
			# the enemy's hand stays hidden: its faded, taxed cards and turned champion copies show only the word
			var hidden = int(e["p"]) == 1 and str(e["how"]) in ["fade", "champion_spell", "tax"]
			if piles[pk]["cards"].size() < PILE_SHOWN and not hidden:
				piles[pk]["cards"].append(str(e.get("card", "")))
	# a deck that fills up again as the round's card is drawn waits for the round banner, which stands in the same place
	if int(after.get("round", 0)) > int(before.get("round", 0)):
		for pk in piles:
			if piles[pk]["how"] == "top_up":
				piles[pk]["at"] = max(piles[pk]["at"], ROUND_BANNER)
	out.append_array(piles.values())
	# units: damage, healing, deaths and arrivals
	for uid in after["units"]:
		var now = after["units"][uid]
		if before["units"].has(uid):
			var was = before["units"][uid]["health"]
			# Health that moves with a stat change (Invert, a transform, a debuff) is not damage or healing: the chips say it
			var wound = _wound(now) - _wound(before["units"][uid]) if now.has("max") and before["units"][uid].has("max") else was - now["health"]
			if landed.has(uid):
				_strike_steps(out, "hit", "heal", "uid", uid, was, now["health"], landed[uid], struck, full, heaviest)
			elif now["health"] < was and wound > 0:
				var dmg = was - now["health"]
				out.append({"anim": "hit", "at": impact.get(uid, zap_land.get(uid, after_cast)), "uid": uid, "amount": dmg, "shake": full,
					"size": hit_size(dmg), "from": was, "to": now["health"], "stop": full and dmg >= HIT_STOP_MIN})
			elif now["health"] > was and wound < 0:
				out.append({"anim": "heal", "at": after_cast, "uid": uid, "amount": now["health"] - was, "from": was, "to": now["health"]})
		else:
			# card weight: the dearer the card, the heavier it lands (card_weight.gd)
			out.append({"anim": "summon", "at": 0.0, "uid": uid, "side": now["side"], "fly": full, "card": now["card"],
				"weight": Weight.tier(now.get("cost", 0), now.get("champ", false)), "champ": bool(now.get("champ", false))})
	for uid in before["units"]:
		if not after["units"].has(uid):
			var was = before["units"][uid]
			var death = {"anim": "death", "at": (combo.last.get(uid, impact.get(uid, zap_land.get(uid, struck if n > 0 else after_cast))) if combo != null else impact.get(uid, zap_land.get(uid, struck if n > 0 else after_cast))) + 0.08, "uid": uid,
				"side": was["side"], "card": was["card"], "fall": full, "weight": Weight.tier(was.get("cost", 0), was.get("champ", false))}
			if gone.has(uid):
				# recalled to hand, captured by a unit, obliterated: it leaves its own way, not as a death
				death.merge(gone[uid], true)
			elif full and overkill.has(uid):
				death["thrown"] = true   # astralab's overkill: hit far past its Health, it is flung off the table
			out.append(death)
	# survivors stay where they were until the dead have faded, then slide to their new places
	var settle = 0.0
	for st in out:
		if st["anim"] == "death":
			var slump = Weight.collapse_hit(st.get("weight", 0)) - 0.08 if _collapses(st) else 0.0
			settle = max(settle, float(st["at"]) + 0.35 + slump)
		elif st["anim"] == "tag" and st.get("moves", false):
			settle = max(settle, float(st["at"]) + 0.3)   # a seized unit is hit where it stood, then crosses over
	out.append({"anim": "settle", "at": settle})
	for p in range(2):
		var d = after["nexus"][p] - before["nexus"][p]
		if landed.has("nexus%d" % p):
			_strike_steps(out, "nexus_hit", "nexus_heal", "side", p, before["nexus"][p], after["nexus"][p], landed["nexus%d" % p], struck, full, heaviest)
		elif d < 0:
			# Nexus damage without a strike of its own (Overwhelm spill, Impact) lands with the blows, not before them
			out.append({"anim": "nexus_hit", "at": impact.get("nexus%d" % p, zap_land.get("nexus%d" % p, struck if n > 0 else after_cast)), "side": p, "amount": -d, "shake": full,
				"size": hit_size(-d), "from": before["nexus"][p], "to": after["nexus"][p],
				"quake": quake_for(-d) if full else 0.0, "stop": full and -d >= NEXUS_STOP_MIN})
		elif d > 0:
			out.append({"anim": "nexus_heal", "at": after_cast, "side": p, "amount": d, "from": before["nexus"][p], "to": after["nexus"][p]})
	# cards arriving in your hand fly in from your deck, one after another; the enemy's hand count ticks up
	if before.has("hand") and after.has("hand"):
		var k = 0
		var fresh = new_hand_cards(before["hand"], after["hand"])
		for i in fresh:
			out.append({"anim": "draw", "at": 0.1 + k * Small.spread(fresh.size(), 0.12), "index": i, "side": 0, "fly": full})
			k += 1
	# mana: spent gems fade out, refilled and new gems light up
	# (a new round refills them one gem after another, once its banner is up)
	var new_round = int(after.get("round", 0)) > int(before.get("round", 0)) and int(after.get("round", 0)) > 0
	if before.has("mana") and after.has("mana"):
		for p in range(2):
			if before["mana"][p] != after["mana"][p]:
				out.append({"anim": "mana", "at": max(after_cast, 0.35) if new_round else after_cast, "side": p,
					"from": before["mana"][p], "to": after["mana"][p], "refill": new_round and full})
	# the attack token pops on the side that holds it this round
	if new_round:
		var toks = after.get("token", [false, false])
		for p in range(2):
			if toks[p]:
				out.append({"anim": "token", "at": 0.3, "side": p})
	# champion level-ups: once the blows that caused them have landed, the card flips over to its new form
	# (from: the face it showed before; a chain of forms in one move flips once, from the first to the last)
	var flipped = {}
	for e in events:
		if e.get("t") == "level_up" and after["units"].has(e["uid"]):
			var uid = e["uid"]
			if flipped.has(uid):
				flipped[uid]["card"] = e.get("card", "")
				flipped[uid]["path_name"] = e.get("path_name", flipped[uid]["path_name"]) if str(e.get("path_name", "")) != "" else flipped[uid]["path_name"]
				continue
			var was = before["units"].get(uid, after["units"][uid])
			var step = {"anim": "level_up", "at": max(struck if n > 0 or combo != null else 0.0, after_cast) + 0.1, "uid": uid, "big": full,
				"from": e.get("from", was.get("card", "")), "card": e.get("card", after["units"][uid]["card"]),
				"path_name": str(e.get("path_name", "")), "root": str(after["units"][uid].get("root", was.get("root", ""))),
				"from_power": int(was.get("power", after["units"][uid].get("power", 0))), "from_health": int(was.get("health", 0)),
				"to_health": int(after["units"][uid]["health"]), "side": int(after["units"][uid]["side"])}
			flipped[uid] = step
			out.append(step)
	# the new form's extra Health shows when the card turns over, not as a heal before it
	if not flipped.is_empty():
		out = out.filter(func(st): return not (st["anim"] == "heal" and flipped.has(st.get("uid", -1))))
	# the bigger moments: stat and keyword pops, spell bolts, kill callouts, combos, the finishing blow (battle_juice.gd)
	Juice.extra(before, after, events, full, out, {"after_cast": after_cast, "struck": fought, "strikes": n})
	if combo != null:
		combo.finish(out, before, after)
	Deaths.mark(before, events, out, full)
	Finishers.mark(before, after, events, out, full)
	# keywords doing their job: Barrier bursting, Overwhelm punching through, Lifesteal draining... (keyword_moments.gd)
	Moments.extra(before, after, events, full, out, {"gap": gap, "at": beats["at"], "lunge": LUNGE_IN, "after_cast": after_cast, "struck": fought, "start": s0})
	# which units a buff reached, one after another, and cards in hand or deck that changed (buff_fx.gd)
	BuffFx.extra(before, after, events, full, out, {"after_cast": after_cast, "struck": fought if n > 0 else 0.0})
	# the quieter moments: countdown ticks, gear locking on, Forge, transforms, the enemy's draws, the attack token
	# crossing the table, swapped opening cards going back, new mana gems (flow_fx.gd)
	FlowFx.extra(before, after, events, full, out, {"after_cast": after_cast, "struck": fought if n > 0 else 0.0})
	# Health that comes with a stat buff is not healing: the buff chip says it
	var grown = {}
	for st in out:
		if st["anim"] == "buff" and int(st["health"]) > 0:
			grown[st["uid"]] = int(st["health"])
	if not grown.is_empty():
		out = out.filter(func(st): return not (st["anim"] == "heal" and grown.has(st.get("uid", -1)) and int(st["amount"]) <= grown[st["uid"]]))
	# which card an effect lands on: a marker around it just before (full effects; combat blows show themselves)
	if full:
		out.append_array(focus_steps(out, impact))
	# Realmsworn 2.0 (astralab): a card the enemy plays is first shown big in the middle of the table, turning face
	# up, before it goes to its place; everything the play causes follows once it has been seen
	if full:
		var reveals = []
		var lead = 0.0
		for e in events:
			if e.get("t") == "play" and int(e.get("p", 0)) == 1 and REVEAL_TYPES.has(str(e.get("type", ""))):
				# a big enemy card is held up longer, so it is seen coming (card_weight.gd tiers)
				var weight = 0
				for st in out:
					if st["anim"] == "summon" and st.get("card", "") == e["card"] and int(st.get("side", 0)) == 1:
						weight = int(st.get("weight", 0))
						break
				reveals.append({"anim": "reveal", "at": lead, "card": e["card"], "side": 1, "weight": weight})
				lead += reveal_lead(weight)
		if not reveals.is_empty():
			for st in out:
				st["at"] = float(st["at"]) + lead
			out = reveals + out
	out = Entrance.steps(events, out, full)
	out = Signature.steps(events, out, full, reveal_lead)
	out = UltimateUI.steps(events, out, full)
	out = GiantUI.steps(events, out, full)   # before the guard: what a part breaking off does to it comes after
	out = MonsterUI.steps(events, out, full)
	out = GuardUI.steps(events, out, full)
	out = LastStandUI.steps(events, out, full)
	out = SmallLandsUI.steps(events, out)
	out = BattlefieldView.steps(events, out, full)   # living battlefields: lanes that change, burn or crack
	out = MissionUI.steps(events, out, full)
	out = PlanUI.steps(events, out, full)
	out = TideUI.steps(events, out, full)
	out = Reactions.steps(before, after, events, out, full)
	# a boss crossing into its next phase (its Nexus first at half, with a power waiting for it): painted cracks,
	# a dark corona and a wall of smoke over its Nexus, once the blow that did it has landed
	for p in range(2):
		if after.get("phase", [false, false])[p] and not before.get("phase", [false, false])[p]:
			var when = 0.0
			for st in out:
				if st["anim"] == "nexus_hit" and int(st.get("side", -1)) == p:
					when = max(when, float(st["at"]) + 0.2)
			out.append({"anim": "phase", "at": when, "side": p, "name": str(after.get("phase_name", ["", ""])[p])})
	return out

const REVEAL_LEAD = 0.7      # an enemy play shown in the middle before it lands (turn 0.18 s, then it is read)
const REVEAL_HANG = [0.0, 0.0, 0.18, 0.4]   # extra hold for heavy and colossal enemy cards (Weight tiers)

# How long a reveal step holds its card up (less when its signature has already shown it, drama/signature.gd).
static func reveal_time(s) -> float:
	return float(s.get("lead", reveal_lead(s.get("weight", 0))))

static func reveal_lead(weight) -> float:
	return REVEAL_LEAD + (READ_REVEAL if readable else 0.0) + REVEAL_HANG[clampi(int(weight), 0, REVEAL_HANG.size() - 1)]
const REVEAL_FLY = 0.25      # and its flight from there to its place on the table
const REVEAL_TYPES = ["unit", "landmark", "equipment"]   # spells already show in the middle as they resolve

# Damage a unit carries: its maximum Health less its Health now.
static func _wound(u) -> int:
	return int(u.get("max", 0)) - int(u.get("health", 0))

# A card id without its hand mods ("~...") and items ("@..."): two forms of one card compare equal.
static func _base_card(id) -> String:
	return str(id).get_slice("~", 0).get_slice("@", 0)

# Strike by strike: one hit per strike that lands, each taking the number from where the last one left it,
# then whatever else changed it (Overwhelm spill, Last Breath, healing) lands once the fighting is over.
static func _strike_steps(out, hurt, heal, key, id, was, final, hits, struck, full, heaviest = -1):
	var cur = was
	for h in hits:
		if h["to"] < cur:
			_change_step(out, hurt, key, id, cur, h["to"], h["at"], full, int(h.get("blow", -1)))
			Combo.swell(out[-1], h)
			cur = h["to"]
	if final < cur:
		_change_step(out, hurt, key, id, cur, final, struck, full, heaviest)
	elif final > cur:
		var st = {"anim": heal, "at": struck, key: id, "amount": final - cur, "from": cur, "to": final}
		out.append(st)

# blow: how heavy the strike behind it was (blow_weight.gd; -1: not a strike, or no full effects). A tap for 12 stays a
# tap, a giant's blow stops the clock whatever its number.
static func _change_step(out, anim, key, id, from, to, at, full, blow = -1):
	var amount = from - to
	var st = {"anim": anim, "at": at, key: id, "amount": amount, "shake": full, "size": hit_size(amount), "from": from, "to": to}
	if anim == "nexus_hit":
		st["quake"] = quake_for(amount) if full else 0.0
		st["stop"] = full and amount >= NEXUS_STOP_MIN
	else:
		st["stop"] = full and amount >= HIT_STOP_MIN
	if blow >= 0:
		st["blow"] = blow
		st["size"] = Blows.size_of(st["size"], blow)
		st["stop"] = blow >= Blows.HEAVY or (blow == Blows.SOLID and st["stop"])
		if st.has("quake"):
			st["quake"] = Blows.nexus_quake(st["quake"], blow)
	out.append(st)

# "normal", "big" or "huge": how a damage number of this size is drawn.
static func hit_size(amount):
	return "huge" if amount >= HUGE_HIT else ("big" if amount >= BIG_HIT else "normal")

const NUMBER_FONT = {"normal": 28, "big": 40, "huge": 56}

# Focus marks (Thomas, 2.2 playtest: hard to see which card an effect hit): every unit hit, healed, buffed, cursed,
# given a keyword or status by something other than a combat blow gets one "focus" step, a pulsing frame in the
# effect's colour that appears FOCUS_LEAD before the first such effect lands and stays FOCUS_HOLD after it. A unit
# whose ability sends a bolt is marked as its source ("source", gold) as the bolt leaves. One mark per unit.
const FOCUS_KINDS = {"hit": "hurt", "heal": "heal", "buff": "buff", "debuff": "curse", "keyword": "buff", "status": "curse",
	"tag": "magic", "zap": "", "bolt": ""}
static func focus_steps(steps, struck_by_blows = {}) -> Array:
	var first = {}   # uid -> [at, kind]
	var sources = {}
	for st in steps:
		var a = str(st.get("anim", ""))
		if not FOCUS_KINDS.has(a) or typeof(st.get("uid", null)) != TYPE_INT:
			if a == "zap" and typeof(st.get("src", null)) == TYPE_INT and int(st["src"]) >= 0 and not sources.has(int(st["src"])):
				sources[int(st["src"])] = float(st["at"])
			continue
		var uid = int(st["uid"])
		if a == "hit" and struck_by_blows.has(uid):
			continue   # a combat blow: the attacker's lunge already shows where it lands
		var lands = float(st["at"]) + (float(st.get("flight", zap_flight())) if a == "zap" else (Juice.BOLT_TIME if a == "bolt" else 0.0))
		var kind = FOCUS_KINDS[a]
		if kind == "":
			kind = str(st.get("kind", "magic"))
		if a == "zap" and typeof(st.get("src", null)) == TYPE_INT and int(st["src"]) >= 0 and not sources.has(int(st["src"])):
			sources[int(st["src"])] = float(st["at"])
		if not first.has(uid) or lands < first[uid][0]:
			first[uid] = [lands, kind if not first.has(uid) else first[uid][1]]
		elif kind in ["hurt", "curse"]:
			first[uid][1] = kind   # harm wins the colour
	var out = []
	for uid in first:
		out.append({"anim": "focus", "at": max(0.0, first[uid][0] - FOCUS_LEAD), "uid": uid, "kind": first[uid][1],
			"hold": FOCUS_LEAD + FOCUS_HOLD})
	for uid in sources:
		if not first.has(uid):
			out.append({"anim": "focus", "at": max(0.0, sources[uid] - 0.15), "uid": uid, "kind": "source", "hold": 0.15 + FOCUS_HOLD * 0.6})
	return out

# How long a plan takes to finish, in seconds.
# The small after-touches of a move (mana gems filling, keyword pops, units sliding home): the enemy's next move
# doesn't wait for them at full speed (main._ai_step fast-forwards what is left; game feel, 2026-12-12).
const TAIL_ANIMS = ["settle", "mana", "kw", "gem", "token", "refill", "react"]

# The round banner reads in ROUND_READ; its last part (fading away) is an after-touch too (game feel round 5: two
# round banners back to back, each waited out in full, made the longest waits for your turn, up to 5.7 s at 1x).
const ROUND_READ = 1.1

static func core_duration(steps):
	var end = 0.0
	for st in steps:
		var anim = str(st["anim"])
		if TAIL_ANIMS.has(anim) or (anim == "pile" and st["how"] == "top_up"):   # your deck fills up while the round goes on
			continue
		if Small.read(st) >= 0.0:
			end = max(end, float(st["at"]) + Small.read(st))
			continue
		if anim == "combo_run":
			end = max(end, float(st["at"]) + Combo.length(st) - Combo.FADE)
			continue
		if anim == "nexus_hit":
			end = max(end, float(st["at"]) + Juice.duration_of(anim))   # read as it lands: the rest of its number is an after-touch
			continue
		end = max(end, float(st["at"]) + min(ROUND_READ, ROUND_BANNER) if anim == "round" else duration([st]))
	return end

static func duration(steps):
	var end = 0.0
	for s in steps:
		end = max(end, float(s["at"]) + ((0.22 + cast_hold() + RELEASE if s.get("full", false) else cast_hold() + 0.5) if s["anim"] == "cast" else (float(s.get("hold", 0.9)) + 0.2 if s["anim"] == "focus" else (1.2 if s["anim"] == "level_up" else (ROUND_BANNER if s["anim"] == "round" else (reveal_time(s) + REVEAL_FLY if s["anim"] == "reveal" else (Weight.land_time(s.get("weight", 0), s.get("slam", false)) if s["anim"] == "summon" and s.get("fly", false) else Juice.duration_of(s["anim"]))))))))
		if s["anim"] in ["buff", "debuff"]:
			end = max(end, float(s["at"]) + Juice.STAT_SHOWN)   # the plate's new numbers (Juice.stat_burst)
		elif s["anim"] in ["nexus_hit", "nexus_heal"]:
			end = max(end, float(s["at"]) + NEXUS_READ)
		if s["anim"] == "death" and _collapses(s):
			end = max(end, float(s["at"]) + Weight.collapse_time(s.get("weight", 0)) + 0.3)   # the dust settling
		if s["anim"] == "showcase":
			end = max(end, float(s["at"]) + Entrance.show_time(s["weight"]))
		if s["anim"] == "signature":
			end = max(end, float(s["at"]) + Signature.duration())
		if s["anim"] == "combo_run":
			end = max(end, float(s["at"]) + Combo.length(s))
		if FlowFx.DURATION.has(s["anim"]):
			end = max(end, float(s["at"]) + FlowFx.duration_of(s["anim"]))
	return end

# A death step that plays as a heavy collapse (card_weight.gd) rather than the usual fall.
static func _collapses(s) -> bool:
	return s.get("fall", false) and not s.get("thrown", false) and not s.has("how") and Weight.heavy_death(s.get("weight", 0))

# ---------- running a plan on widgets (only inside the scene tree) ----------
# Health and Nexus numbers keep their old values until each hit lands, so nothing is spoiled in advance.
# Called on the new widgets straight away, before the first frame is drawn; play() lands the new values.
static func hold(steps, widgets, orbs, more = {}):
	GiantUI.hold(steps, more.get("giants", [{}, {}]))
	MonsterUI.hold(steps, more.get("monster"))
	var held = {}
	var nl = more.get("new_lands", {})
	for uid in nl:
		if is_instance_valid(nl[uid]["w"]):
			nl[uid]["w"].modulate.a = 0.0   # a new landmark is shown when it lands (_land_new_landmarks)
	for s in steps:
		if s["anim"] == "draw":
			var hand = more.get("hand", [])
			if s["index"] < hand.size() and is_instance_valid(hand[s["index"]]):
				hand[s["index"]].modulate.a = 0.0   # shown when it flies in
			continue
		if s["anim"] == "mana":
			var mw = more.get("mana", [null, null])[s["side"]]
			if is_instance_valid(mw):
				mw.hold_mana(s["from"])
			continue
		var hk = ("n%d" % s["side"]) if s["anim"].begins_with("nexus") else str(s.get("uid", ""))
		if s["anim"] in ["hit", "heal", "nexus_hit", "nexus_heal"]:
			if held.has(hk):
				continue
			held[hk] = true
		if s["anim"] == "summon" and is_instance_valid(widgets.get(s["uid"])):
			widgets[s["uid"]].modulate.a = 0.0   # shown by play() when it arrives
		elif s["anim"] in ["hit", "heal"] and s.has("from"):
			var hw = widgets.get(s["uid"])
			if is_instance_valid(hw) and "info" in hw and hw.info.has("health"):
				hw.info["health"] = s["from"]
				hw.queue_redraw()
		elif s["anim"] in ["nexus_hit", "nexus_heal"] and s.has("from") and s["side"] < orbs.size() and is_instance_valid(orbs[s["side"]]):
			orbs[s["side"]].value = s["from"]
			orbs[s["side"]].queue_redraw()

# The redraw's own sounds (main._sounds_from_changes), each with the blow it belongs to (BattleSounds.timed).
static func _redraw_sounds(steps, layer, sfx, names):
	if not sfx.is_valid():
		return
	for st in BattleSounds.timed(names, steps):
		if float(st[0]) <= 0.0:
			sfx.call(st[1])
			continue
		var t = Juice._tw(layer)
		t.tween_interval(float(st[0]))
		t.tween_callback(sfx.bind(st[1]))

# A landmark new on the board lands as heavily as it costs, like a summoned unit (game feel 2026-12-18: it was simply
# there, and an enemy's sat on top of its row's units through the whole reveal). Yours rises out of the hand card you
# played; an enemy's waits for its reveal to fly to it.
static func _land_new_landmarks(steps, layer, more, origin):
	var nl = more.get("new_lands", {})
	for uid in nl:
		var e = nl[uid]
		var w = e["w"]
		if not is_instance_valid(w):
			continue
		var start = Rect2()
		if int(e["side"]) == 0 and origin.get("card", "") == e["card"] and origin.has("rect"):
			start = origin["rect"]
		var at = landmark_at(steps, e)
		Weight.land(load("res://src/ui/battle_fx.gd"), layer, w, int(e["side"]), int(e["weight"]), at, start)
		Entrance.land(layer, w, _card_region(e["card"], more), int(e["weight"]), at, Weight.impact_time(int(e["weight"])), int(e["side"]))

# Everything that lands or strikes with a sound of its region in this move (land_sounds.gd): copies of the plan's
# landings, spells and bolts, and the new landmarks as landings of their own (with the thud a unit's has in the plan).
static func landings(steps, new_lands) -> Array:
	var out = steps.filter(func(s): return s["anim"] in ["summon", "cast", "bolt", "zap"]).map(func(s): return s.duplicate())
	for uid in new_lands:
		var e = new_lands[uid]
		out.append({"anim": "summon", "fly": true, "at": landmark_at(steps, e), "uid": uid, "card": e["card"], "side": int(e["side"]), "weight": int(e["weight"]), "thud": true})
	return out

# When a new landmark starts to land: an enemy's once its reveal has flown to it, yours at once.
static func landmark_at(steps, e) -> float:
	if int(e["side"]) == 1:
		for s in steps:
			if s["anim"] == "reveal" and s.get("card", "") == e["card"]:
				return float(s["at"]) + reveal_time(s) + REVEAL_FLY * 0.5
	return Signature.ends(steps, e["card"])

# Seconds until the last new landmark has landed (the game waits for it like for the plan's own steps).
static func landmarks_end(steps, new_lands) -> float:
	var end = 0.0
	for uid in new_lands:
		end = max(end, landmark_at(steps, new_lands[uid]) + Weight.land_time(int(new_lands[uid]["weight"])))
	return end

# A card drawn somewhere else before this redraw starts there and glides to its new place when the board settles;
# one that moves between the bench and the battle lane also grows or shrinks on the way. Units and landmarks alike
# (each sits in its own slot, so the row doesn't lay it out again while it moves).
static func _slide_home(w, old_rect: Rect2, settle_at: float):
	if not is_instance_valid(w):
		return
	var now = w.get_global_rect()
	var shift = old_rect.position - now.position
	var grow = old_rect.size.x / now.size.x if now.size.x > 0 else 1.0
	if shift.length() > 2.0 or abs(grow - 1.0) > 0.05:
		var home = w.position
		w.position = home + shift
		w.set_meta("gliding_to", home)   # a hit on its way there shakes it round its own place (_home_of)
		var t = _tween(w).set_parallel(true)
		t.finished.connect(func(): w.remove_meta("gliding_to"))
		t.tween_property(w, "position", home, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).set_delay(settle_at)
		if abs(grow - 1.0) > 0.05:
			# no hover while it grows or shrinks: the hover tween would fight over the scale
			var filter = w.mouse_filter
			w.mouse_filter = Control.MOUSE_FILTER_IGNORE
			w.pivot_offset = Vector2.ZERO
			w.scale = Vector2(grow, grow)
			t.tween_property(w, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).set_delay(settle_at)
			t.chain().tween_callback(func():
				w.pivot_offset = w.size / 2
				w.mouse_filter = filter)

# Landmarks that moved in their row (a unit left it, one was added) glide there with the units (game feel
# 2026-12-18: they popped to their new place, and vanished for a frame or two while the row was rebuilt).
static func slide_landmarks(widgets: Dictionary, old_rects: Dictionary, steps: Array):
	var settle_at = 0.0
	for s in steps:
		if s["anim"] == "settle":
			settle_at = float(s["at"])
	for uid in widgets:
		if old_rects.has(uid):
			_slide_home(widgets[uid], old_rects[uid], settle_at)


# host: a node in the tree to own the tweens; layer: a full-screen Control for ghosts and bursts;
# widgets: uid -> CardWidget now on the board; old_rects: uid -> global Rect2 from the previous render;
# orbs: [your Nexus orb, enemy Nexus orb]; make_card: Callable(card_id, size) -> a CardWidget for ghosts.
# origin: {"card", "rect"} for a card you have just played from your hand: it flies from there to the board.
# more: {"hand": hand widgets, "deck": [your deck pile rect, enemy deck pile rect], "mana": [mana widgets]}.
static func play(steps, layer, widgets, old_rects, orbs, make_card, center = Vector2.ZERO, origin = {}, more = {}):
	Juice.speed = speed
	Juice.shake = shake
	Juice.flashes = flashes
	for s in steps:
		var spot = GiantUI.aim_point(s, more.get("giants", []))
		if spot != null:
			s["spot"] = spot   # a blow at a giant's part flies there, not at the Nexus gem
	MonsterUI.aim(steps, more.get("monster"))
	if center == Vector2.ZERO:
		center = layer.get_viewport_rect().size / 2
	Juice.schedule_sounds(steps, layer, more.get("sfx", Callable()))
	LandSounds.schedule(more.get("landings", []), layer, more.get("sfx", Callable()), speed)
	_redraw_sounds(steps, layer, more.get("sfx", Callable()), more.get("redraw_sounds", []))
	Moments.speed = speed
	Moments.flashes = flashes
	Sigils.speed = speed
	Sigils.flashes = flashes
	BuffFx.speed = speed
	BuffFx.flashes = flashes
	FlowFx.speed = speed
	FlowFx.flashes = flashes
	Painted.speed = speed
	Painted.flashes = flashes
	Entrance.speed = speed
	Entrance.flashes = flashes
	Entrance.shake = shake
	Moments.schedule_sounds(steps, layer, more.get("sfx", Callable()))
	# first put every survivor back where it was drawn before, so nothing jumps while the dead fade out
	var settle_at = 0.0
	for s in steps:
		if s["anim"] == "settle":
			settle_at = float(s["at"])
	for uid in widgets:
		if old_rects.has(uid):
			_slide_home(widgets[uid], old_rects[uid], settle_at)
	# a champion about to level up shows its old face until the flip
	for s in steps:
		if s["anim"] == "level_up" and is_instance_valid(widgets.get(s["uid"])):
			_old_face(widgets[s["uid"]], s, make_card)
	var from_hand_card = origin
	var signed = {}   # card -> where its signature left it (drama/signature.gd)
	# the dead first: their ghosts stand where they were until they fall, so a unit that dies in this move (an
	# Ephemeral attacker, a Volley blade, an attacker killed by its blocker) can still be seen charging in
	var ghosts = {}
	for s in steps:
		if s["anim"] == "death" and old_rects.has(s["uid"]) and make_card.is_valid():
			var r = old_rects[s["uid"]]
			var ghost = make_card.call(s["card"], r.size)
			var how = str(s.get("how", ""))
			if how != "":
				# recalled, captured or obliterated: it says so and leaves its own way
				var words = {"recall": "RECALLED", "capture": "CAPTURED", "obliterate": "OBLITERATED"}
				var col = {"recall": Color(0.6, 0.85, 1.0), "capture": Color(1.0, 0.55, 0.85), "obliterate": Color(0.85, 0.5, 1.0)}.get(how, Color.WHITE)
				Juice.tag(layer, r, words.get(how, how.to_upper()), null, col, float(s["at"]), true)
				if ghost != null:
					var to = r.get_center() + Vector2(0, 170 if s["side"] == 0 else -170)   # back to its owner's hand
					if how == "capture":
						var hw = widgets.get(s.get("by", -1))
						to = _center_of(hw) if is_instance_valid(hw) else old_rects.get(s.get("by", -1), r).get_center()
						Juice.ring(layer, to, col, float(s["at"]) + 0.3, 1.0)
					_vanish(layer, ghost, r, how, to, float(s["at"]))
					ghosts[s["uid"]] = ghost
				if how == "obliterate" and flashes:
					Juice.shatter(layer, r, col, float(s["at"]) + 0.06, int(s["uid"]), 1.5)
				continue
			var look = Deaths.look(s, _zap_region({"src": s.get("src", -1), "side": s.get("from_side", 0), "at": s["at"]}, steps, widgets, more)) if s.has("by") else ""
			if ghost != null and Deaths.play(layer, ghost, r, look, int(s.get("side", 0)), float(s["at"]), int(s["uid"])):
				ghosts[s["uid"]] = ghost   # it burned, froze, rotted... away, whatever its weight
				if more.get("sfx", Callable()).is_valid():
					var cry = _tween(layer)
					cry.tween_interval(float(s["at"]) + Deaths.crack_at(look))
					cry.tween_callback(more["sfx"].bind(Deaths.SOUND[look]))
				continue
			if ghost != null and s.get("thrown", false):
				_thrown(layer, ghost, r, float(s["at"]), int(s["uid"]))
				ghosts[s["uid"]] = ghost
			elif ghost != null and _collapses(s):
				# a dear unit shudders, slumps onto the table and breaks up in dust (card_weight.gd)
				Weight.collapse(load("res://src/ui/battle_fx.gd"), layer, ghost, r, int(s.get("side", 0)), int(s["weight"]), float(s["at"]))
				ghosts[s["uid"]] = ghost
				Painted.dissolve(ghost, float(s["at"]) + Weight.collapse_hit(s.get("weight", 0)), 0.6, Color(1.0, 0.5, 0.2) if s["side"] == 1 else Color(0.5, 0.75, 1.0))
			elif ghost != null:
				_fall(layer, ghost, r, s.get("fall", false), float(s["at"]), int(s.get("side", 0)))
				ghosts[s["uid"]] = ghost
				Painted.dissolve(ghost, float(s["at"]) + 0.08, DEATH_TIME * 0.9, Color(1.0, 0.5, 0.2) if s["side"] == 1 else Color(0.5, 0.75, 1.0))
			if s.get("fall", false):
				var crack = Weight.collapse_hit(s.get("weight", 0)) - 0.02 if _collapses(s) else 0.06
				Juice.shatter(layer, r, Color(1.0, 0.6, 0.3) if s["side"] == 1 else Color(0.55, 0.75, 1.0), float(s["at"]) + crack, int(s["uid"]))
				# your units' souls rise; enemies collapse into shadow
				Painted.play(layer, "death" if s["side"] == 0 else "death_shadow", r.get_center(), float(s["at"]) + crack, {"seed": int(s["uid"]), "scale": clamp(r.size.x / 220.0, 0.5, 1.2),
					"tint": [1.0, 0.6, 0.35] if s["side"] == 1 else [0.6, 0.8, 1.0]})
	Haptics.schedule(steps, layer, speed, Drama.BLOW_LANDS if Drama.on() else 0.0)
	_scar(steps, widgets, old_rects, orbs, more)
	Portraits.play(steps, more.get("heroes", [null, null]), more.get("worn", []))
	Camera.play(steps, func(m):
		if m["how"] in ["legend", "combo"]:
			return center
		var c = orbs[m["nexus"]] if m.has("nexus") else (more.get("heroes", [null, null])[m["side"]] if m.has("side") else widgets.get(m["uid"]))
		return _center_of(c) if is_instance_valid(c) else old_rects.get(m.get("uid", -1), Rect2(Vector2.INF, Vector2.ZERO)).get_center())
	var origin_used = false
	for sw in Entrance.sweeps(steps):
		var box = Rect2()
		for uid in sw["uids"]:
			var r = widgets[uid].get_global_rect() if is_instance_valid(widgets.get(uid)) else old_rects.get(uid, Rect2())
			if r.size.x > 0:
				box = r if box.size.x <= 0 else box.merge(r)
		Entrance.sweep(layer, _zap_region(sw, steps, widgets, more), box, float(sw["at"]))
	# a Nexus being hit or healed is lifted over the painted bursts for as long as they last, so its count and change
	# tag stay readable (Juice.STAT_Z, as buffed stats are); every blow after the first is drawn smaller
	var nexus_span = {}
	for s in steps:
		if s["anim"] in ["nexus_hit", "nexus_heal"]:
			var sp = nexus_span.get(s["side"], [INF, -INF])
			nexus_span[s["side"]] = [min(sp[0], float(s["at"])), max(sp[1], float(s["at"]))]
	for side in nexus_span:
		if side < orbs.size() and is_instance_valid(orbs[side]):
			_lift_nexus(layer, orbs[side], nexus_span[side][0], nexus_span[side][1] + NEXUS_LIFT_AFTER)
	var nexus_blows = {}
	# landings last: they lift the new card off its place at once, and what the card does (its bolts, its keyword and
	# effect looks) must start from its place on the table, not from your hand
	for s in steps.filter(func(x): return x["anim"] != "summon") + steps.filter(func(x): return x["anim"] == "summon"):
		var a = s["anim"]
		var at = float(s["at"])
		match a:
			"kw":
				Moments.play_step(layer, s, widgets, old_rects, orbs, more)
			"lift", "great_mark", "hand_buff", "everywhere":
				BuffFx.play_step(layer, s, widgets, orbs, more)
			"tick", "tick_done", "equip", "forge", "transform", "draw_foe", "token_pass", "mulligan", "gem":
				FlowFx.play_step(layer, s, widgets, orbs, more, make_card)
			"react":
				Reactions.play(widgets.get(s["uid"]), s)
			"focus":
				var w = widgets.get(s["uid"])
				if not is_instance_valid(w):
					w = ghosts.get(s["uid"])
				if is_instance_valid(w):
					Juice.focus(layer, w, Juice.FOCUS_COLOURS.get(s.get("kind", "magic"), Color(1.0, 0.85, 0.4)), at, float(s.get("hold", 0.9)), s.get("kind", "") == "source")
			"lunge":
				var w = widgets.get(s["uid"])
				var ghost = not is_instance_valid(w)
				if ghost:
					w = ghosts.get(s["uid"])
				var to = _target_point(s, widgets, old_rects, orbs)
				if s.get("caravan", false) and is_instance_valid(more.get("mission")):
					to = more["mission"].aim()
				if to == Vector2.ZERO:
					continue
				var col = Color(1.0, 0.85, 0.45) if s.get("side", 0) == 0 else Color(1.0, 0.45, 0.4)
				if s.get("blade", false):
					# a Volley blade: a sword of light leaves its card and flies all the way into the target
					var from = _center_of(w) if is_instance_valid(w) else old_rects.get(s["uid"], Rect2()).get_center()
					if from == Vector2.ZERO:
						from = center + Vector2(0, 220 if s.get("side", 0) == 0 else -220)
					Juice.blade(layer, from, to, at, LUNGE_IN, Color(0.6, 0.9, 1.0) if s.get("side", 0) == 0 else Color(1.0, 0.55, 0.75))
					if ghost and is_instance_valid(w):
						_launch_fade(w, at)
					elif is_instance_valid(w):
						Blows.charge(load("res://src/ui/battle_fx.gd"), w, to, at, Blows.TAP, 0.0)
				elif is_instance_valid(w):
					var blow = int(s.get("blow", Blows.SOLID))
					Blows.charge(load("res://src/ui/battle_fx.gd"), w, to, at, blow, float(s.get("draw", 0.0)), ghost)
					if s.get("trail", false):
						Juice.streak(layer, _center_of(w), to, at, col)
						if blow > Blows.TAP:
							Painted.trail(layer, _center_of(w), to, at, col)
					Blows.land(load("res://src/ui/battle_fx.gd"), layer, w, to, at + LUNGE_IN, blow, int(s.get("side", 0)),
						widgets.get(s.get("target", -1)), widgets.values())
					var jolt = Blows.profile(blow)
					if not s.has("nexus") and float(jolt["quake"]) > 0.0:   # (a Nexus hit shakes by itself)
						_quake(layer.get_parent(), float(jolt["quake"]), at + LUNGE_IN, int(jolt["swings"]), false)
			"tag":
				var w = widgets.get(s["uid"])
				if is_instance_valid(w):
					var c = Color(s["colour"][0], s["colour"][1], s["colour"][2])
					Juice.tag(layer, w, s["text"], null, c, at, true)
					Juice.ring(layer, _center_of(w), c, at, 1.2)
			"pile":
				_pile(layer, s, more.get("deck", []), center, make_card, at)
			"zap":
				var to = _target_point(s, widgets, old_rects, orbs)
				var src = s.get("src", -1)
				var sw = s.get("from", widgets.get(src))
				if not is_instance_valid(sw):
					sw = ghosts.get(src)
				var from = _center_of(sw) if is_instance_valid(sw) else old_rects.get(src, Rect2()).get_center()
				if from == Vector2.ZERO:
					# no unit behind it (a spell, a Round Start burn): it comes from that side of the table
					var off = {0: 40, 1: -40}.get(int(s.get("side", 0)), 0)
					from = center + Vector2(0, off)
				if to != Vector2.ZERO and from.distance_to(to) > 8.0:
					var fl = float(s.get("flight", ZAP_FLIGHT))
					if s.get("kind", "hurt") == "hurt":
						# it throws its own element (card_entrance.gd)
						var zr = _zap_region(s, steps, widgets, more) if not s.has("monster") else str(more.get("monster_region", ""))
						Juice.bolt(layer, from, to, at, Entrance.theme(zr)["col"].lightened(0.2), fl, true)
						Entrance.missile(layer, zr, from, to, at, fl)
						Entrance.strike(layer, zr, to, at + fl)
						continue
					Juice.bolt(layer, from, to, at, Juice.BOLT_COLOURS.get(s.get("kind", "hurt"), Color.WHITE), fl, false)
					var arrive = "bolt_" + str(s.get("kind", "hurt"))
					if Painted.has_effect(arrive):
						Painted.play(layer, arrive, to, at + float(s.get("flight", ZAP_FLIGHT)), {"seed": int(s.get("src", 0)) + int(to.x)})
			"hit":
				var w = widgets.get(s["uid"])
				if is_instance_valid(w):
					var size = s.get("size", "normal")
					_flash(w, Color(1.9, 0.6, 0.55), at)
					_number(w, "-%d" % s["amount"], Color(1.0, 0.82, 0.3) if size == "huge" else _hurt_colour(), at, Combo.font(s, NUMBER_FONT.get(size, 28)), layer, s.has("combo"))
					_land_stat(w, s.get("to", -1), at)
					if s.get("shake", false):
						_shake(w, at, [0.6, 1.1, 1.7, 2.4][s["blow"]] if s.has("blow") else 1.0 + min(s["amount"], 8) * 0.15)
					_burst(layer, _center_of(w), Color(1.0, 0.45, 0.3), at, {"normal": 1.0, "big": 1.5, "huge": 2.1}.get(size, 1.0))
					Painted.play(layer, {"big": "impact_big", "huge": "impact_huge"}.get(size, "impact"), _center_of(w), at, {"seed": int(s["uid"]) * 7 + int(s["amount"])})
					if s.get("stop", false):
						_hit_stop(layer, at, HIT_STOP_SCALE, float(Blows.profile(s["blow"])["stop"]) if s.has("blow") else HIT_STOP)
			"heal":
				var w = widgets.get(s["uid"])
				if is_instance_valid(w):
					_flash(w, Color(0.7, 1.6, 0.8), at)
					_number(w, "+%d" % s["amount"], _heal_colour(), at, 28, layer)
					Painted.play(layer, "heal", _center_of(w), at, {"seed": int(s["uid"])})
					_land_stat(w, s.get("to", -1), at)
			"summon":
				var w = widgets.get(s["uid"])
				if is_instance_valid(w):
					var from_hand = not origin_used and s.get("fly", false) and s["side"] == 0 and (origin.get("card", "") == s.get("card", "~") or origin.get("uid", -1) == s["uid"]) and origin.has("rect")
					if from_hand:
						origin_used = true
					if s.get("fly", false):
						# it lands as heavily as it costs: a light drop for cheap cards, a slam for the dear ones
						Weight.land(load("res://src/ui/battle_fx.gd"), layer, w, s["side"], int(s.get("weight", 0)), at,
							origin["rect"] if from_hand else Rect2(), _row_of(w, widgets), s.get("champ", false), s.get("slam", false))
						Entrance.land(layer, w, _card_region(s.get("card", ""), more), int(s.get("weight", 0)), at, Weight.impact_time(int(s.get("weight", 0)), s.get("slam", false)),
							int(s["side"]), widgets.values(), s.get("champ", false))
					else:
						_arrive(w, s["side"], false, at, layer)
			"nexus_hit", "nexus_heal":
				var orb = orbs[s["side"]] if s["side"] < orbs.size() else null
				if is_instance_valid(orb):
					var hurt = a == "nexus_hit"
					_flash(orb, Color(1.9, 0.6, 0.55) if hurt else Color(0.7, 1.6, 0.8), at)
					# Nexus damage is what wins: its number is never small, and it rises over the planet itself rather
					# than into the name plate beside it (the board puts the plate right above the enemy's Nexus)
					var nsize = s.get("size", "normal") if hurt else "normal"
					if hurt and nsize == "normal":
						nsize = "big"
					_nexus_number(layer, orb, ("-%d" if hurt else "+%d") % s["amount"], Color(1.0, 0.82, 0.3) if nsize == "huge" else (_hurt_colour() if hurt else _heal_colour()), at, Combo.font(s, NUMBER_FONT.get(nsize, 28)), s.has("combo"))
					_land_nexus(orb, s.get("to", -1), at)
					# the bursts sit on the planet itself (not the middle of the widget, which is over the count) and
					# are sized to it; blow after blow (a Volley's blades) each later one is smaller
					var pc = _planet_of(orb)
					var k = nexus_scale(orb) * (1.0 if not nexus_blows.has(s["side"]) else NEXUS_FOLLOW_UP)
					if s.has("combo"):   # in a chain each one is bigger than the last instead
						k = nexus_scale(orb) * lerpf(NEXUS_FOLLOW_UP, 1.15, float(s["combo"]))
					nexus_blows[s["side"]] = true
					if not hurt:
						Painted.play(layer, "nexus_heal", pc, at, {"seed": int(s["amount"]), "scale": 0.8 * k})
						Juice.ring(layer, pc, _heal_colour(), at, 1.4 * k)
					if hurt:
						_burst(layer, pc, Color(1.0, 0.35, 0.25), at, {"normal": 1.4, "big": 1.9, "huge": 2.6}.get(nsize, 1.4) * k)
						Painted.play(layer, "nexus_hit", pc, at, {"seed": int(s["amount"]), "scale": NEXUS_PAINT.get(nsize, 0.75) * k})
						if float(s.get("quake", 0.0)) > 0.0:
							_quake(layer.get_parent(), float(s["quake"]), at, int(Blows.profile(s["blow"])["swings"]) if s.has("blow") else 6, not s.has("blow"))
						if s.get("stop", false):
							_hit_stop(layer, at, HIT_STOP_SCALE, float(Blows.profile(s["blow"])["stop"]) if s.has("blow") else HIT_STOP)
			"level_up":
				var w = widgets.get(s["uid"])
				if is_instance_valid(w):
					if w.has_meta("new_face"):
						_level_flip(layer, w, s, at)
					else:
						_level_flourish(layer, w, at, s.get("big", true))
					if s.get("big", true):
						_quake(layer.get_parent(), 6.0, at + (FLIP_HALF if w.has_meta("new_face") else 0.0))
					var lat = at + (FLIP_HALF if w.has_meta("new_face") else 0.0)
					Painted.play(layer, "level_up", _center_of(w), lat, {"scale": 1.0 if s.get("big", true) else 0.7})
					Painted.champion_burst(layer, str(s.get("root", "")), _center_of(w), lat + 0.08, 1.0 if s.get("big", true) else 0.7)
			"ultimate":
				if s.has("with"):   # two champions come together
					_team_ultimate(layer, s, at, widgets, more)
				else:
					UltimateUI.cut_in(layer, str(more.get("ult_faces", ["", ""])[s["side"]]), s, at, _tween)
					if s["full"]:
						_quake(layer.get_parent(), 9.0, at + UltimateUI.LEAD)
			"land_note":
				SmallLandsUI.play(layer, s, more.get("heroes", [null, null])[s["side"]], center)
			"stand_holds", "last_stand":
				LastStandUI.play(layer, s, orbs[s["side"]] if orbs.size() > s["side"] else null, center)
				if s["full"]:
					_quake(layer.get_parent(), 8.0 if s["anim"] == "last_stand" else 5.0, at)
			"part_hit", "part_break", "giant_topple":
				GiantUI.play(layer, s, more.get("giants", [{}, {}])[s["side"]])
				if s["full"] and s["anim"] != "part_hit":
					_quake(layer.get_parent(), 11.0 if a == "part_break" else 16.0, at if a == "part_break" else at + 0.45)
			"monster_come", "monster_act", "monster_hit", "monster_slain":
				MonsterUI.play(layer, s, more.get("monster"), more.get("heroes", [null, null]), center)
				if s["full"] and s["anim"] != "monster_hit":
					_quake(layer.get_parent(), 7.0 if a == "monster_act" else 12.0, at + 0.1)
			"guard", "guard_break", "guard_back":
				GuardUI.play(layer, s, more.get("guards", [null, null])[s["side"]], more.get("heroes", [null, null])[s["side"]], center)
				if s["anim"] == "guard_break" and s["full"]:
					_quake(layer.get_parent(), 12.0, at)
			"ground", "ground_burn", "ground_crack":
				var on = widgets.get(s.get("uid", -1))
				var spot = _center_of(on) if is_instance_valid(on) else (old_rects[s["uid"]].get_center() if old_rects.has(s.get("uid", -1)) else null)
				BattlefieldView.play(layer, s, more.get("ground"), spot, _tween)
			"mission_step", "mission_hit", "mission_won", "mission_lost", "mission_wave", "mission_beast":
				var mw = more.get("mission_words", {}).duplicate()
				mw["units"] = widgets
				MissionUI.play(layer, s, more.get("mission"), center, mw)
			"plan_coming", "plan_step", "plan_stopped", "plan_full", "plan_half", "plan_gone":
				PlanUI.play(layer, s, more.get("plan"), center)
				if a == "plan_full" and s["full"]:
					_quake(layer.get_parent(), 12.0, at + 0.1)
			"tide_set", "tide_step", "tide_done":
				TideUI.play(layer, s, more.get("plan"), more.get("heroes", [null, null])[0], center)
			"team_ready":
				var tone = UltimateUI.FULL if s["side"] == 0 else UltimateUI.FOE
				for uid in s["pair"]:
					var w = widgets.get(uid)
					if is_instance_valid(w):
						Juice.ring(layer, _center_of(w), tone, at, 1.6)
				var hub = more.get("ult", [null, null])[s["side"]]
				if is_instance_valid(hub):
					Juice.ring(layer, _center_of(hub), tone, at + 0.1, 2.0)
				var home = orbs[s["side"]] if s["side"] < orbs.size() else null
				var spot = Vector2(center.x, _center_of(home).y) if is_instance_valid(home) and not UITheme.upright else center + Vector2(0, 150.0 if s["side"] == 0 else -150.0)
				Juice.callout(layer, "TEAM UP!" if s["side"] == 0 else "THEY TEAM UP!", spot, at, tone, 36, s["full"], str(s["name"]), 0.8)
			"ult_ready":
				var um = more.get("ult", [null, null])[s["side"]]
				if s.has("partner"):
					um = more.get("mates", {}).get("%d:%s" % [s["side"], s["partner"]])
				if is_instance_valid(um):
					Painted.play(layer, "mana_refill", _center_of(um), at, {"scale": 0.7})
					Juice.ring(layer, _center_of(um), UltimateUI.FULL if s["side"] == 0 else UltimateUI.FOE, at, 1.6)
			"chain":
				var home = orbs[s["side"]] if s["side"] < orbs.size() else null
				var spot = Vector2(center.x, _center_of(home).y) if is_instance_valid(home) and not UITheme.upright else center + Vector2(0, 150.0 if s["side"] == 0 else -150.0)
				Juice.callout(layer, "CHAIN %d" % s["n"], spot, at, UltimateUI.FULL if s["side"] == 0 else UltimateUI.FOE, 34, s["full"], str(s["text"]), 0.7)
			"phase":
				var porb = orbs[s["side"]] if s["side"] < orbs.size() else null
				if is_instance_valid(porb):
					Painted.play(layer, "boss_phase", _center_of(porb), at, {"seed": 77})
					_quake(layer.get_parent(), 10.0, at + 0.1)
				# a boss with a second-phase power says so across the table: SECOND PHASE and the power's name
				if str(s.get("name", "")) != "":
					_phase_banner(layer, str(s["name"]), at + 0.35, center)
			"round":
				if s.get("slide", false):
					Painted.play(layer, "round_sweep", center if center != Vector2.ZERO else layer.get_viewport_rect().size / 2, at, {"seed": int(s["round"]),
						"tint": [1.0, 0.85, 0.5] if int(s["side"]) == 0 else ([0.6, 1.0, 0.8] if int(s["side"]) == 1 else [0.7, 0.75, 0.9])})
				_round_banner(layer, s["round"], s["side"], at, s.get("slide", false), center)
			"draw":
				var hand = more.get("hand", [])
				var decks = more.get("deck", [])
				if s["index"] < hand.size() and is_instance_valid(hand[s["index"]]):
					var from = decks[0] if decks.size() > 0 else Rect2()
					_draw_in(hand[s["index"]], from, at, s.get("fly", false))
					if s.get("fly", false) and from.size.x > 0:
						_draw_flare(layer, hand[s["index"]], at + DRAW_FLIGHT)
						var piles = more.get("deck_nodes", [])
						if piles.size() > 0:
							_deal_kick(piles[0], at)
			"mana":
				var mw = more.get("mana", [null, null])[s["side"]]
				if is_instance_valid(mw):
					mw.play_mana(s["from"], s["to"], at, s.get("refill", false))
					if s.get("refill", false) and s["side"] == 0 and mw is Control:
						Painted.play(layer, "mana_refill", _center_of(mw), at, {"scale": 0.8})
			"token":
				var tw = more.get("token", [null, null])[s["side"]]
				if is_instance_valid(tw):
					tw.pop_token(at)
			"clash":
				var wa = widgets.get(s["a"])
				var wb = widgets.get(s["b"])
				var pa = _center_of(wa) if is_instance_valid(wa) else old_rects.get(s["a"], Rect2()).get_center()
				var pb = _center_of(wb) if is_instance_valid(wb) else old_rects.get(s["b"], Rect2()).get_center()
				if pa != Vector2.ZERO and pb != Vector2.ZERO:
					Juice.clash(layer, (pa + pb) / 2.0, at, int(s["a"]) * 31 + int(s["b"]))
					Painted.play(layer, "clash", (pa + pb) / 2.0, at, {"seed": int(s["a"]) * 31 + int(s["b"]), "rotation": rad_to_deg((pb - pa).angle())})
			"buff", "debuff":
				var w = widgets.get(s["uid"])
				if is_instance_valid(w):
					var col = Color(1.0, 0.84, 0.3) if a == "buff" else Color(0.8, 0.5, 1.0)
					# the new numbers come after the light and sit above it (Juice.stat_burst), not under it
					var region = _stat_region(s, w, widgets, more)
					var root = BuffFx.Mark.root_for(s, widgets, more) if a == "buff" else ""
					Juice.stat_burst(layer, w, int(s.get("power", 0)), int(s.get("health", 0)), at + Juice.STAT_LEAD, a == "buff", region,
						Painted.champion_element(root), BuffFx.Mark.colour(root))
					if s.get("rise", false):
						Juice.rise(w, col, at, a == "buff")
						if a == "buff" and not s.get("lit", false):
							# the buff's light takes the colours of the region that gave it, like its plate
							var look = {"seed": int(s["uid"]), "scale": 0.75}
							if region != "":
								look["tint"] = Juice.RegionIcon.colour(region).lightened(0.35)
							if root == "" or not BuffFx.Mark.play(layer, w.get_global_rect(), root, at):
								Painted.play(layer, "buff", _center_of(w), at, look)
					else:
						_flash(w, Color(1.5, 1.35, 0.8) if a == "buff" else Color(1.2, 0.9, 1.5), at)
			"keyword":
				var w = widgets.get(s["uid"])
				var lookup = more.get("keyword", Callable())
				if is_instance_valid(w):
					var slot = 0
					for kw in s["ids"]:
						var found = lookup.call(kw) if lookup.is_valid() else {}
						var label = str(found.get("name", str(kw).get_slice(":", 1) if ":" in str(kw) else str(kw))).to_upper()
						Juice.tag(layer, w, label, found.get("icon"), Color(1.0, 0.84, 0.4), at, s.get("punch", false), slot)
						# and the keyword's own animation (keyword_sigils.gd), one after the other
						Sigils.play(layer, w.get_global_rect(), Sigils.recipe(kw), at + slot * 0.14, 0.95, false, w)
						slot += 1
			"status":
				var w = widgets.get(s["uid"])
				if is_instance_valid(w) and Juice.STATUS_TEXT.has(s["what"]):
					var st = Juice.STATUS_TEXT[s["what"]]
					Juice.tag(layer, w, st[0], null, st[1], at, true)
					Juice.ring(layer, _center_of(w), st[1], at, 1.3)
					if s["what"] == "frostbite":
						Painted.play(layer, "frost", _center_of(w), at, {"seed": int(s["uid"])})
			"bolt":
				var w = widgets.get(s["uid"])
				var to = _center_of(w) if is_instance_valid(w) else old_rects.get(s["uid"], Rect2()).get_center()
				if to != Vector2.ZERO:
					var from = center + Vector2(0, 40 if s.get("side", 0) == 0 else -40)
					Juice.bolt(layer, from, to, at, Juice.BOLT_COLOURS.get(s.get("kind", "magic"), Color.WHITE))
					if s.has("card"):   # and it is made of the spell's own element
						Entrance.missile(layer, _card_region(s["card"], more), from, to, at, Juice.BOLT_TIME, 84.0)
						Entrance.strike(layer, _card_region(s["card"], more), to, at + Juice.BOLT_TIME)
			"callout":
				# the move that ends the battle: the word goes onto the result screen's feats row instead of floating
				# over its title (Thomas, 0.40: TRIPLE KILL and FLAWLESS overlapped VICTORY)
				var result_screen = more.get("banner")
				if is_instance_valid(result_screen) and result_screen.has_method("add_feat"):
					result_screen.add_feat(s["text"])
				else:
					Juice.callout(layer, s["text"], center + Vector2(0, -110), at, Color(1.0, 0.8, 0.3), 54 if s.get("n", 2) >= 3 else 46, s.get("punch", false))
			"combo_run":
				Combo.play(load("res://src/ui/battle_fx.gd"), layer, s, center, old_rects, more.get("banner"))
			"combo":
				# the battle is over: no combo counter over the result
				if not is_instance_valid(more.get("banner")):
					var hand = more.get("hand", [])
					var spot = center + Vector2(-260, 170)
					for hw in hand:
						if is_instance_valid(hw):
							spot = hw.get_global_rect().position + Vector2(-90, -24)
							break
					Juice.callout(layer, "COMBO x%d" % s["n"], spot, at, Color(0.55, 0.95, 1.0), 28 + min(s["n"], 6) * 3, s.get("punch", false), "", 0.4)
			"finisher":
				var orb = orbs[s["loser"]] if s["loser"] < orbs.size() else null
				if s.get("own", false) and is_instance_valid(orb):
					at += Finishers.start(layer, s, orb, widgets, more)   # the champion's own blow; the Nexus breaks as it lands
				if s.get("slow", false):
					_hit_stop(layer, at, Juice.SLOW_SCALE, Juice.SLOW_SECONDS)
					_quake(layer.get_parent(), 18.0, at)
				Juice.screen_flash(layer, Color(1.0, 0.95, 0.85) if s.get("win", false) else Color(0.8, 0.05, 0.05), at, 0.35)
				if is_instance_valid(orb):
					var orect = orb.get_global_rect()
					Juice.ring(layer, orect.get_center(), Color(1.0, 0.85, 0.4), at, 2.2)
					Juice.ring(layer, orect.get_center(), Color(1.0, 0.5, 0.3), at + 0.12, 3.4)
					if s.get("slow", false):
						Juice.shatter(layer, orect, Color(1.0, 0.75, 0.35) if s.get("win", false) else Color(0.6, 0.8, 1.0), at, 4242, 2.0)
				if s.get("boss", false):   # a final boss falls first ("boss_fall"), and then this
					more["ending"] = _ending.bind(layer, s, orb, center, at > float(s["at"]), more)
					Juice.hold_banner(more.get("banner"), at + BossFall.WAIT + BossFall.LENGTH + 1.0, true)
				else:
					_ending(at, layer, s, orb, center, at > float(s["at"]), more)
			"boss_fall":
				var hero = more.get("heroes", [null, null])[s["side"]]
				var spot = hero.get_global_rect() if is_instance_valid(hero) else Rect2(center - Vector2(60, 200), Vector2(120, 160))
				BossFall.play(load("res://src/ui/battle_fx.gd"), layer, s, at, spot, str(more.get("ult_faces", ["", ""])[s["side"]]), str(more.get("boss_region", "")), widgets, more.get("sfx", Callable()),
					func():
						if more.has("ending"):
							more["ending"].call(0.0))
			"flawless":
				var result_screen = more.get("banner")
				if is_instance_valid(result_screen) and result_screen.has_method("add_feat"):
					result_screen.add_feat("FLAWLESS", str(more.get("flawless_reward", "Your Nexus took no damage")))   # (its sound still plays)
				else:
					Juice.callout(layer, "FLAWLESS", center + Vector2(0, 110), at, Color(0.75, 1.0, 0.95), 40, s.get("punch", false),
						str(more.get("flawless_reward", "Your Nexus took no damage")), 1.6)
			"swift":
				var sub = "Won in round %d" % int(s.get("round", 0))
				var rs = more.get("banner")
				if is_instance_valid(rs) and rs.has_method("add_feat"):
					rs.add_feat("SWIFT VICTORY", sub)
				else:
					Juice.callout(layer, "SWIFT VICTORY", center + Vector2(0, 170), at, Color(1.0, 0.85, 0.45), 36, s.get("punch", false), sub, 1.4)
			"showcase":
				if make_card.is_valid():
					var c = make_card.call(s["card"], Entrance.SHOW_SIZE)
					if c != null:
						var start = origin["rect"] if origin.get("card", "") == s["card"] and origin.has("rect") else Rect2()
						var root = more["root_of"].call(s["card"]) if more.has("root_of") else ""
						# the unit then drops from the middle of the table instead of from your hand
						origin = {"card": s["card"], "uid": s["uid"], "rect": Entrance.showcase(layer, c, _card_region(s["card"], more), s, center, start, Painted.champion_element(root))}
			"signature":
				if make_card.is_valid():
					var c = make_card.call(s["card"], Entrance.SHOW_SIZE)
					if c != null:
						var name = str(c.info.get("name", "")) if "info" in c and typeof(c.info) == TYPE_DICTIONARY else ""
						signed[s["card"]] = Signature.play(layer, c, _card_region(s["card"], more), s, center, name, more.get("sfx", Callable()))
						_quake(layer.get_parent(), 9.0, at + Signature.LAND)
						if int(s["side"]) == 0:   # what the card does next starts from the middle of the table
							origin = {"card": s["card"], "uid": s["uid"], "rect": signed[s["card"]]}
							from_hand_card = origin
			"reveal":
				if make_card.is_valid():
					var c = make_card.call(s["card"], Vector2(168, 236))
					if c != null:
						var goal = null
						for st in steps:
							if st["anim"] == "summon" and st.get("card", "") == s["card"] and int(st.get("side", 0)) == 1 and is_instance_valid(widgets.get(st["uid"])):
								goal = widgets[st["uid"]]
								break
						if goal == null:
							var nl = more.get("new_lands", {})
							for uid in nl:
								if nl[uid]["card"] == s["card"] and int(nl[uid]["side"]) == 1 and is_instance_valid(nl[uid]["w"]):
									goal = nl[uid]["w"]   # a landmark: the reveal flies to its place
									break
						if goal == null and is_instance_valid(more.get("stack")):
							goal = more["stack"].card_for(s["card"])   # a spell: the reveal lands on its stack card
						if not s.has("lead"):
							Entrance.cast(layer, _card_region(s["card"], more), center - Vector2(0, 40), at, int(s.get("weight", 0)), 0.3)
						_show_reveal(layer, c, at, center, goal, 0 if s.has("lead") else int(s.get("weight", 0)), more.get("sfx", Callable()), float(s.get("lead", -1.0)))
			"cast":
				if make_card.is_valid():
					var c = make_card.call(s["card"], Vector2(168, 236))
					if c != null:
						var start = Rect2()
						if not origin_used and s["side"] == 0 and origin.get("card", "") == s["card"] and origin.has("rect"):
							origin_used = true
							start = origin["rect"]
						elif signed.has(s["card"]):
							start = signed[s["card"]]
						_show_cast(layer, c, s["side"], at, center, start, s.get("full", false))
						if s.get("full", false):
							var first = LandSounds.first_shot(steps, s)
							if not first.is_empty():
								_throw_card(c, center, _target_point(first, widgets, old_rects, orbs), at + 0.22, float(first["at"]))
						if s.get("full", false):
							Painted.play(layer, "spell_resolve", center, at + 0.22 + cast_hold(), {"seed": int(s["side"]) * 13 + int(at * 10),
								"tint": [1.0, 0.6, 0.45] if int(s["side"]) == 1 else [0.75, 0.85, 1.0]})
						# card weight: a dear spell is shown bigger, the table darkens under it and the big ones shake it
						var wt = Weight.tier(int(c.info.get("cost", 0)) if "info" in c and typeof(c.info) == TYPE_DICTIONARY else 0)
						Entrance.cast(layer, _card_region(s["card"], more), center, at + 0.06, wt, cast_hold())
						if wt >= 2:
							Weight.heavy_cast(load("res://src/ui/battle_fx.gd"), layer, c, wt, at, more.get("sfx", Callable()))
	_land_new_landmarks(steps, layer, more, from_hand_card)

# A damage or healing number rising from a widget, when the hit lands.
# The region whose colours a stat change wears: the unit that gave it, else the card that did (more.region_of),
# else the unit's own.
static func _stat_region(s, w, widgets, more) -> String:
	var lookup = more.get("region_of", Callable())
	var ids = [str(s.get("from_card", ""))]
	var sw = widgets.get(s.get("from_uid", -1))
	if is_instance_valid(sw) and "info" in sw:
		ids.push_front(str(sw.info.get("id", "")))
	if "info" in w:
		ids.append(str(w.info.get("id", "")))
	for id in ids:
		if id != "" and lookup.is_valid():
			var r = str(lookup.call(id))
			if r != "":
				return r
	return ""

# The region of a card (its champion's, for a champion's own cards without one), for its element.
static func _card_region(id, more) -> String:
	var lookup = more.get("region_of", Callable())
	return str(lookup.call(id)) if lookup.is_valid() and str(id) != "" else ""

# The marks this move leaves on the table (drama/board_scars.gd): where the unit stood, or for a Nexus the table's edge
# before it.
static func _scar(steps, widgets, old_rects, orbs, more):
	if not is_instance_valid(more.get("table")):
		return
	Scars.leave(more["table"], steps, func(s): return _zap_region(s, steps, widgets, more), func(m):
		if m.has("nexus"):
			var orb = orbs[m["nexus"]] if m["nexus"] < orbs.size() else null
			return orb.get_global_rect().get_center() if is_instance_valid(orb) else Vector2.INF
		if old_rects.has(m["uid"]):
			return old_rects[m["uid"]].get_center()
		return _center_of(widgets[m["uid"]]) if is_instance_valid(widgets.get(m["uid"])) else Vector2.INF)

# Whose element a bolt throws: the unit that sent it, else the spell being cast or the card just played.
static func _zap_region(s, steps, widgets, more) -> String:
	var sw = widgets.get(s.get("src", -1))
	if is_instance_valid(sw) and "info" in sw:
		return _card_region(sw.info.get("id", ""), more)
	var id = ""
	for st in steps:
		if st["anim"] in ["cast", "reveal", "summon"] and int(st.get("side", 0)) == int(s.get("side", 0)) and float(st["at"]) <= float(s["at"]) + 0.01:
			id = str(st.get("card", ""))
	return _card_region(id, more)

# How many numbers of `who` are still rising. instead: the next one takes their place (a long chain's hits, combo_finish.gd,
# come so fast that numbers side by side would be a heap).
static func still_rising(host, tag: String, who: int, instead: bool) -> int:
	var rising = 0
	for c in host.get_children():
		if c.has_meta(tag) and int(c.get_meta(tag)) == who:
			if instead:
				c.remove_meta(tag)
				c.hide()
				c.queue_free()
			else:
				rising += 1
	return rising

# layer: when given, the number rises on the effects layer above every painted burst (Juice.STAT_Z) instead of
# inside the widget, where a hit's own painted impact covered it.
static func _number(w, text, color, at, font_size = 28, layer = null, instead := false):
	var t = _tween(w)
	t.tween_interval(at)
	t.tween_callback(func():
		if not is_instance_valid(w):
			return
		var on_layer = layer != null and is_instance_valid(layer)
		var k = w.get_global_transform().get_scale().x if on_layer else 1.0
		var f = HudWidgets.floating(text, color, int(round(font_size * clamp(k, 0.4, 2.0))))
		var host = layer if on_layer else w
		var spot = Vector2(w.size.x / 2 - font_size * 0.5, -font_size * 0.3)
		# blow after blow (a Volley's blades): each new number steps aside from the ones still rising
		var who = w.get_instance_id()
		var rising = still_rising(host, "float_of", who, instead)
		f.set_meta("float_of", who)
		if on_layer:
			f.z_index = Juice.STAT_Z + 1
			var room = layer.size if layer.size.x > 0 else layer.get_viewport_rect().size
			f.position = nexus_number_spot(Juice._local(layer, w.get_global_transform() * spot) + f.size / 2, f.size, rising, room)
		else:
			f.position = spot + Vector2([0.0, 0.45, -0.3][rising % 3] * f.size.x, 0.25 * f.size.y * min(rising, 2))
		host.add_child(f))

# The held health number changes to its new value as the hit lands, with a pop.
static func _land_stat(w, value, at):
	if value < 0 or not ("info" in w):
		return
	var t = _tween(w)
	t.tween_interval(at)
	t.tween_callback(func():
		w.info["health"] = value
		w.queue_redraw())
	if "stat_pop" in w:
		t.tween_property(w, "stat_pop", 1.0, 0.05)
		t.tween_property(w, "stat_pop", 0.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

# Painted Nexus bursts: their size for a blow of each size (on a planet drawn at its own size), how much smaller each
# later blow of the same move is, and how long the Nexus stays lifted over the bursts after its last one.
const NEXUS_PAINT = {"normal": 0.6, "big": 0.75, "huge": 1.05}
const NEXUS_FOLLOW_UP = 0.65
const NEXUS_LIFT_AFTER = 1.0

# The middle of a Nexus's planet (HudWidgets draws it in the left square of the widget, the count to its right).
static func _planet_of(orb) -> Vector2:
	if "kind" in orb and orb.kind == "nexus":
		return orb.get_global_transform() * Vector2(44, orb.size.y / 2)
	return _center_of(orb)

# How big the Nexus is drawn on the screen (1 = its own size): the phone board and wide layouts scale it.
static func nexus_scale(orb) -> float:
	return clamp(orb.get_global_transform().get_scale().x, 0.4, 2.0) if is_instance_valid(orb) else 1.0

# The z_index that puts a Nexus over every painted piece and sigil on the effects layer (with buffed stats, STAT_Z).
static func nexus_lift_z(layer, orb) -> int:
	return _abs_z(layer) + Juice.STAT_Z - _abs_z(orb.get_parent())

static func _abs_z(n) -> int:
	var z = 0
	while n != null and n is CanvasItem:
		z += n.z_index
		if not n.z_as_relative:
			break
		n = n.get_parent()
	return z

static func _lift_nexus(layer, orb, from, to):
	var home = orb.z_index
	var lift = max(home, nexus_lift_z(layer, orb))
	if lift == home:
		return
	var t = _tween(orb)
	t.tween_interval(max(0.0, from - 0.05))
	t.tween_callback(func(): orb.z_index = lift)
	t.tween_interval(max(0.0, to - from + 0.05))
	t.tween_callback(func(): orb.z_index = home)

# A Nexus's "-3" rises from the middle of its planet on the effects layer, over every painted burst (it used to rise
# inside the Nexus widget, under the explosion, and the enemy's showed only once the flames had gone), kept inside
# the screen. Blow after blow (a Volley's blades), each new number steps aside from the ones still rising.
static func _nexus_number(layer, orb, text, color, at, font_size, instead := false):
	var t = _tween(orb)
	t.tween_interval(at)
	t.tween_callback(func():
		if not is_instance_valid(layer) or not is_instance_valid(orb):
			return
		var f = HudWidgets.floating(text, color, int(round(font_size * nexus_scale(orb))))
		f.z_index = Juice.STAT_Z + 1
		var who = orb.get_instance_id()
		var rising = still_rising(layer, "nexus_float", who, instead)
		f.set_meta("nexus_float", who)
		f.position = nexus_number_spot(Juice._local(layer, _planet_of(orb)), f.size, rising, layer.size if layer.size.x > 0 else layer.get_viewport_rect().size)
		layer.add_child(f))

# Where a Nexus number starts (layer-local top left): centred on the planet, stepping aside for the ones still
# rising, inside the screen with room to rise (HudWidgets' float rises 1.3x its height). Pure, tested.
static func nexus_number_spot(planet, fsize, rising, room) -> Vector2:
	var pos = planet - fsize / 2 + Vector2([0.0, 0.45, -0.3][rising % 3] * fsize.x, 0.25 * fsize.y * min(rising, 2))
	pos.x = clamp(pos.x, 6.0, max(6.0, room.x - fsize.x - 6.0))
	pos.y = clamp(pos.y, 6.0 + fsize.y * 1.3, max(6.0 + fsize.y * 1.3, room.y - fsize.y - 6.0))
	return pos

# A Nexus number reads at full strength this long (HudWidgets.FLOAT_STEPS: it fades from 0.7 s) and its burst burns
# 0.76 s (vfx.json nexus_hit). Plans counted 0.5 s, and the next move cut them in a third of Nexus hits (round 19).
const NEXUS_READ = 0.8
const NEXUS_FLARE = 0.6     # the planet's swell and flare as a hit lands (astralab 0.6 s)
const NEXUS_BUMP = 0.75     # its nudge up and back
const NEXUS_TAG_HOLD = 1.1  # how long the "-3" tag stays beside the number
static func _land_nexus(orb, value, at):
	if value < 0:
		return
	var t = _tween(orb)
	t.tween_interval(at)
	t.tween_callback(func():
		if "delta" in orb and value != orb.value:
			orb.delta = value - orb.value
		orb.value = value
		orb.queue_redraw())
	# astralab's Nexus hit: the number jumps to 1.35x and settles (0.3 s), the planet swells to 1.25x and flares
	# (0.6 s, peak at 30%), it nudges up 5 px and back (0.75 s), and a change tag pops in beside the number
	t.tween_property(orb, "pop", 0.875, 0.03)
	t.tween_property(orb, "pop", 0.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if not ("flash" in orb):
		return
	var f = _tween(orb)
	f.tween_interval(at)
	f.tween_property(orb, "flash", 1.0, NEXUS_FLARE * 0.3).set_ease(Tween.EASE_OUT)
	f.tween_property(orb, "flash", 0.0, NEXUS_FLARE * 0.7).set_ease(Tween.EASE_OUT)
	var b = _tween(orb)
	b.tween_interval(at + 0.07)
	b.tween_property(orb, "bump", -5.0, NEXUS_BUMP / 2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	b.tween_property(orb, "bump", 0.0, NEXUS_BUMP / 2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var d = _tween(orb)
	d.tween_interval(at)
	d.chain().tween_property(orb, "delta_a", 1.0, 0.18).from(0.0)
	d.parallel().tween_property(orb, "delta_s", 1.0, 0.34).from(0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	d.chain().tween_interval(NEXUS_TAG_HOLD)
	d.chain().tween_property(orb, "delta_a", 0.0, 0.14).set_ease(Tween.EASE_IN)

# ---------- level-up card flip ----------
const FLIP_LIFT = 0.16      # the card rises before it turns
const FLIP_HALF = 0.17      # each half of the turn (old face to edge, edge to new face)
const FLIP_SCALE = 1.16

# The face a levelling champion shows until it flips: the old card's name, art and text with its old numbers.
# The new face is kept in the widget's "new_face" meta for _level_flip. Needs a CardWidget (info + name_label).
static func _old_face(w, s, make_card):
	if not ("info" in w) or not make_card.is_valid() or str(s.get("from", "")) == "" or s.get("from") == s.get("card"):
		return
	var old_card = make_card.call(s["from"], w.size)
	if old_card == null:
		return
	var new_info = w.info
	var old_info = new_info.duplicate()
	for k in ["id", "name", "art", "art_file", "keywords", "keyword_ids", "text", "kind", "subtitle", "items", "level"]:
		if old_card.info.has(k):
			old_info[k] = old_card.info[k]
		else:
			old_info.erase(k)
	if old_info.has("power"):
		old_info["power"] = s.get("from_power", old_info["power"])
	if old_info.has("health"):
		old_info["health"] = s.get("from_health", old_info["health"])
	old_card.free()
	w.set_meta("new_face", new_info)
	_show_face(w, old_info)

static func _show_face(w, face):
	if w.has_method("show_face"):
		w.show_face(face)
		return
	w.info = face
	if "name_label" in w and w.name_label != null:
		w.name_label.text = str(face.get("name", ""))
	if "text_label" in w and w.text_label != null and face.has("text"):
		w.text_label.text = str(face["text"])
	w.queue_redraw()

# The card rises, turns edge-on, comes back showing the new form in a golden burst, and settles.
# big (full effects): the lift, light rays and a second burst; reduced effects: just the turn.
static func _level_flip(layer, w, s, at):
	var big = s.get("big", true)
	var new_face = w.get_meta("new_face")
	w.remove_meta("new_face")
	new_face["health"] = s.get("to_health", new_face.get("health", 0)) if new_face.has("health") else 0
	if not new_face.has("health"):
		new_face.erase("health")
	w.pivot_offset = w.size / 2
	var lift = FLIP_LIFT if big else 0.0
	var top = FLIP_SCALE if big else 1.0
	var t = _tween(w)
	t.tween_interval(at)
	if big:
		t.tween_property(w, "scale", Vector2(top, top), lift).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(w, "scale", Vector2(0.0, top * 1.04), FLIP_HALF).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_callback(func(): _show_face(w, new_face))
	t.tween_property(w, "scale", Vector2(top, top), FLIP_HALF).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if big:
		t.tween_interval(0.12)
		t.tween_property(w, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	var reveal = at + lift + FLIP_HALF
	_flash(w, Color(2.2, 1.8, 0.7), reveal)
	_number(w, "LEVEL UP", Color(1.0, 0.86, 0.35), reveal, 30)
	if str(s.get("path_name", "")) != "":
		_number(w, str(s["path_name"]).to_upper(), Color(1.0, 0.95, 0.75), reveal + 0.22, 18)
	if big:
		_rays(layer, _center_of(w), w.size.y * 1.5, at, lift + 2.0 * FLIP_HALF + 0.35, w.get_parent())
		_burst(layer, _center_of(w), Color(1.0, 0.85, 0.35), reveal, 2.4)
		_burst(layer, _center_of(w), Color(1.0, 0.95, 0.7), reveal + 0.18, 3.2)
	if big and w.is_inside_tree():
		_flip_lift(layer, w, at, lift, reveal + FLIP_HALF + 0.12)

# The levelling card is lifted off the table: a shadow opens under it as it rises (and turns with it, being its
# child), and when it settles back down a ring of force runs out along the row.
static func _flip_lift(layer, w, at, lift, settle):
	var sh = Weight.Shadow.new()
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sh.show_behind_parent = true
	sh.size = w.size
	sh.height = 0.0
	sh.modulate.a = 0.0
	w.add_child(sh)
	var t = _tween(sh)
	t.tween_interval(at)
	t.tween_property(sh, "modulate:a", 1.0, lift * 0.5)
	t.parallel().tween_property(sh, "height", 0.75, lift).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_interval(max(0.0, settle - at - lift))
	t.tween_property(sh, "height", 0.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(func():
		if flashes and is_instance_valid(layer) and is_instance_valid(w):
			var r = w.get_global_rect()
			Weight.wave(load("res://src/ui/battle_fx.gd"), layer, r.get_center(), r.size.x * 2.0, Color(1.0, 0.85, 0.45)))
	t.tween_property(sh, "modulate:a", 0.0, 0.15)
	t.tween_callback(sh.queue_free)

# Slowly turning golden light rays behind a levelling card.
static func _rays(layer, at_pos, reach, at, length, w_parent = null):
	# behind the card: first child of the card's slot when there is one, else on the effects layer
	var holder = layer if w_parent == null else w_parent
	if Painted.quality != "off":   # the painted rays; the drawn ones below are for effects without paintings
		Painted.put(holder, at_pos, {"el": "victory_rays", "tint": [1.0, 0.86, 0.5], "size": reach * 1.35, "s0": 0.55, "s1": 1.08, "spin": 34.0,
			"life": length + 0.55, "in": 0.22, "erode": [0.0, 1.0], "glow": 0.85, "radial": 1, "behind": holder != layer}, at)
		return
	var r = Rays.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size = Vector2(reach, reach) * 1.2
	r.pivot_offset = r.size / 2
	r.modulate.a = 0.0
	holder.add_child(r)
	if holder != layer:
		holder.move_child(r, 0)
	r.global_position = at_pos - r.size / 2
	var t = _tween(r)
	t.tween_interval(at)
	# (set_parallel right after the interval would start these at once, before the delay)
	t.tween_property(r, "modulate:a", 1.0, 0.2)
	t.parallel().tween_property(r, "rotation", 0.9, length + 0.4)
	t.chain().tween_property(r, "modulate:a", 0.0, 0.4).set_delay(max(0.0, length - 0.2))
	t.chain().tween_callback(r.queue_free)

class Rays extends Control:
	func _draw():
		var c = size / 2
		var r = size.x / 2
		draw_circle(c, r * 0.45, Color(1.0, 0.85, 0.4, 0.12))
		for i in range(12):
			var a = TAU * i / 12.0
			var a2 = a + 0.11
			var pts = PackedVector2Array([c, c + Vector2(cos(a), sin(a)) * r, c + Vector2(cos(a2), sin(a2)) * r])
			draw_colored_polygon(pts, Color(1.0, 0.86, 0.4, 0.16 if i % 2 == 0 else 0.09))

# A champion levelling up: golden flash, a swelling pop, two bursts and a "LEVEL UP" banner.
static func _level_flourish(layer, w, at, big):
	_flash(w, Color(2.2, 1.8, 0.7), at)
	_burst(layer, _center_of(w), Color(1.0, 0.85, 0.35), at, 2.4)
	_burst(layer, _center_of(w), Color(1.0, 0.95, 0.7), at + 0.18, 3.2)
	_number(w, "LEVEL UP", Color(1.0, 0.86, 0.35), at, 30)
	if big:
		w.pivot_offset = w.size / 2
		var t = _tween(w)
		t.tween_interval(at)
		t.tween_property(w, "scale", Vector2(1.18, 1.18), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(w, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)

static func _center_of(n):
	return n.get_global_rect().get_center()

# A unit leaving without dying: recalled (it slides back towards its owner's hand), captured (it is pulled into its
# captor) or obliterated (it flares and is gone, without falling).
static func _vanish(layer, ghost, rect, how, to, at):
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ghost)
	ghost.global_position = rect.position
	ghost.size = rect.size
	ghost.pivot_offset = rect.size / 2
	var t = _tween(ghost)
	t.tween_interval(at)
	if how == "obliterate":
		t.tween_property(ghost, "modulate", Color(2.2, 1.4, 2.4, 1.0), 0.08)
		t.set_parallel(true)
		t.tween_property(ghost, "modulate", Color(1.0, 0.6, 1.0, 0.0), 0.3).set_delay(0.08)
		t.tween_property(ghost, "scale", Vector2(1.15, 1.15), 0.3).set_delay(0.08)
	else:
		var end = ghost.position + (to - rect.get_center())
		var shrink = Vector2(0.2, 0.2) if how == "capture" else Vector2(0.55, 0.55)
		t.tween_property(ghost, "modulate", Color(1.3, 1.3, 1.6, 1.0), 0.08)
		t.set_parallel(true)
		t.tween_property(ghost, "position", end, 0.4).set_delay(0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_property(ghost, "scale", shrink, 0.4).set_delay(0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_property(ghost, "modulate:a", 0.0, 0.2).set_delay(0.3)
	t.chain().tween_callback(ghost.queue_free)

# Cards discarded, burned off a deck (mill) or shuffled into the enemy's deck: up to PILE_SHOWN small card faces
# at that side's deck pile (discards rise from that side's hand), and a word with the count.
const INTO_DECK = ["shuffle", "recur", "call", "top_up"]   # these fly from the middle into the deck
static func _pile(layer, s, decks, center, make_card, at):
	var side = int(s["side"])
	var pile = decks[side] if side < decks.size() and decks[side] is Rect2 and decks[side].size != Vector2.ZERO else Rect2()
	var home = pile.get_center() if pile.size != Vector2.ZERO else center + Vector2(300, 220 if side == 0 else -220)
	if s["how"] in ["discard", "fade", "champion_spell", "tax"]:
		home = center + Vector2(0, 260 if side == 0 else -260)
	if s["how"] == "steal":
		# taken from the other side's hand or deck: shown there, then it flies to the thief
		home = center + Vector2(0, -260 if side == 0 else 260)
	var words = {"discard": "DISCARDED", "mill": "BURNED", "bury": "BURIED IN ICE", "shuffle": "SHUFFLED IN", "fade": "FADED", "champion_spell": "CHAMPION SPELL",
		"steal": "STOLEN", "tax": "TAXED +%d" % int(s.get("amount", 1)), "recur": "BACK ON TOP", "call": "SHUFFLED IN", "chime": "CHIME RINGS", "top_up": "DECK REFILLED"}
	var col = {"discard": Color(1.0, 0.6, 0.4), "mill": Color(1.0, 0.5, 0.25), "bury": Color(0.6, 0.85, 1.0), "shuffle": Color(0.8, 0.6, 1.0), "fade": Color(0.7, 0.8, 0.95),
		"champion_spell": Color(1.0, 0.85, 0.45), "steal": Color(0.75, 0.55, 1.0), "tax": Color(1.0, 0.8, 0.3), "recur": Color(0.7, 0.95, 0.8),
		"call": Color(1.0, 0.85, 0.45), "chime": Color(1.0, 0.9, 0.55), "top_up": Color(1.0, 0.85, 0.45)}.get(s["how"], Color.WHITE)
	var text = words.get(s["how"], "") + ("" if int(s["n"]) <= 1 else " x%d" % int(s["n"]))
	if s["how"] == "tax":
		text = words["tax"] if int(s["n"]) <= 1 else "%d CARDS TAXED +%d" % [int(s["n"]), int(s.get("amount", 1))]
	elif s["how"] == "top_up":
		text = "%s: %d CARDS" % [words["top_up"], int(s["n"])]
	# the words where the cards show: over the middle for cards going in, else by the pile but never past the edge
	var word_at = home + Vector2(0, -90 if side == 0 else 90)
	if s["how"] in INTO_DECK:
		word_at = center + Vector2(0, -130 if side == 0 else 130)
	var wide = layer.get_viewport_rect().size.x if layer.is_inside_tree() else 0.0
	if wide > 400:
		word_at.x = clamp(word_at.x, 190.0, wide - 190.0)
	Juice.callout(layer, text, word_at, at, col, 26, true, "", 0.5)
	if s["how"] in ["steal", "tax"]:
		# the effect's own look over the hand it touches (coins raining on a taxed hand, a thief's swirl)
		Sigils.play(layer, Rect2(home - Vector2(120, 60), Vector2(240, 120)), Sigils.effect_recipe("steal_card" if s["how"] == "steal" else "tax"), at, 1.0)
	if not make_card.is_valid():
		return
	var k = 0
	for id in s["cards"]:
		var card = make_card.call(id, Vector2(84, 118))
		if card == null:
			continue
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(card)
		card.pivot_offset = card.size / 2
		var spread = Vector2((k - (s["cards"].size() - 1) / 2.0) * 70.0, 0)
		var shown = home + spread - card.size / 2 + Vector2(0, -40 if side == 0 else 40)
		var start = shown if not (s["how"] in INTO_DECK) else center + spread - card.size / 2
		card.global_position = start
		card.modulate.a = 0.0
		card.rotation_degrees = (k - 1) * 6.0
		var t = _tween(card)
		t.tween_interval(at + k * 0.08)
		t.tween_property(card, "modulate:a", 1.0, 0.12)
		if s["how"] == "steal":
			# lifted from the victim's side and carried off to the thief's hand
			var to = center + spread + Vector2(0, 300 if side == 0 else -300) - card.size / 2
			t.tween_interval(0.35)
			t.set_parallel(true)
			t.chain().tween_property(card, "global_position", to, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			t.tween_property(card, "rotation_degrees", 12.0 if side == 0 else -12.0, 0.4)
			t.tween_property(card, "modulate:a", 0.0, 0.15).set_delay(0.3)
		elif s["how"] == "tax":
			# a coin-gold flush: the card costs more now
			t.tween_interval(0.15)
			t.tween_property(card, "modulate", Color(1.8, 1.5, 0.6, 1.0), 0.1)
			t.tween_property(card, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.25)
			t.tween_property(card, "modulate:a", 0.0, 0.25)
		elif s["how"] in INTO_DECK:
			# flies into the deck and is lost among its cards
			t.tween_interval(0.25)
			t.set_parallel(true)
			t.chain().tween_property(card, "global_position", pile.get_center() - card.size / 2 if pile.size != Vector2.ZERO else home - card.size / 2, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			t.tween_property(card, "scale", Vector2(0.5, 0.5), 0.35)
			t.tween_property(card, "modulate:a", 0.0, 0.15).set_delay(0.2)
		else:
			# shown for a moment, then it burns away (burned off a deck: it catches fire and crumbles to ash;
			# discarded: it is tossed aside and goes up in smoke)
			var gone_at = at + k * 0.08 + 0.45
			var mid = Rect2(shown, card.size).get_center()
			var burning = null
			if s["how"] == "mill":
				Painted.play(layer, "card_burn", mid, gone_at - 0.05, {"seed": 900 + k, "scale": card.size.x / 110.0})
				burning = Painted.dissolve(card, gone_at, 0.5, Color(1.0, 0.5, 0.2))
			elif s["how"] == "discard":
				Painted.play(layer, "card_discard", mid + Vector2(0, 30), gone_at + 0.15, {"seed": 910 + k})
			t.tween_interval(0.45)
			if s["how"] == "discard":
				t.set_parallel(true)
				t.tween_property(card, "rotation_degrees", card.rotation_degrees + (24.0 if k % 2 == 0 else -24.0), 0.35)
				t.tween_property(card, "position:y", card.position.y + 40.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				t.tween_property(card, "modulate", Color(0.6, 0.55, 0.7, 0.0), 0.35)
				t.set_parallel(false)
			elif burning != null:
				# the dissolve eats the card; fading it too would leave a blown-out box (premultiplied picture, tiny alpha)
				t.tween_property(card, "modulate", Color(1.5, 0.9, 0.6, 1.0), 0.08)
				t.tween_property(card, "modulate", Color(1.0, 0.8, 0.65, 1.0), 0.2)
				t.tween_interval(0.32)
			else:
				t.tween_property(card, "modulate", Color(2.0, 0.8, 0.4, 1.0), 0.08)
				t.tween_property(card, "modulate", Color(0.5, 0.2, 0.1, 0.0), 0.3 if s["how"] != "mill" else 0.5)
			if flashes and s["how"] != "discard":
				Juice.shatter(layer, Rect2(shown, card.size), col, at + k * 0.08 + 0.65, 900 + k, 0.6)
		t.chain().tween_callback(card.queue_free)
		k += 1

# A Volley blade's card dims as the blade leaves it (it vanishes for good when it dies).
static func _launch_fade(w, at):
	var t = _tween(w)
	t.tween_interval(at)
	t.tween_property(w, "modulate:a", 0.35, 0.1)

# Where a strike or a bolt lands: a unit (on the board now, or where it stood), or a Nexus orb.
static func _target_point(s, widgets, old_rects, orbs) -> Vector2:
	if is_instance_valid(s.get("spot")):
		return _center_of(s["spot"])
	if s.has("nexus"):
		var i = int(s["nexus"])
		return _center_of(orbs[i]) if i < orbs.size() and is_instance_valid(orbs[i]) else Vector2.ZERO
	var key = s.get("target", s.get("uid", -1)) if s["anim"] == "lunge" else s.get("uid", -1)
	var tw = widgets.get(key)
	if is_instance_valid(tw):
		return _center_of(tw)
	if old_rects.has(key):
		return old_rects[key].get_center()
	return Vector2.ZERO

static func _flash(w, color, at):
	if not flashes:
		return
	var base = w.modulate
	var t = _tween(w)
	t.tween_interval(at)
	t.tween_property(w, "modulate", color, 0.06)
	t.tween_property(w, "modulate", base, 0.3)

# Where a card belongs on the page, also while it still glides there (2026-12-22: a unit hit at a Round Start on its way
# back from the lane took the lane for its home and stayed there until the next redraw).
static func _home_of(w) -> Vector2:
	return w.get_meta("gliding_to", w.position)

static func _shake(w, at, strength = 1.0):
	if not shake:
		return
	var home = _home_of(w)
	var t = _tween(w)
	t.tween_interval(at + 0.02)
	for dx in [7, -6, 4, -2]:
		t.tween_property(w, "position", home + Vector2(dx * strength, 0), 0.04)
	t.tween_property(w, "position", home, 0.05)

const LAND_TIME = 0.4    # a played unit dropping onto the table (astralab's 0.4 s)
const LAND_BURST = 0.52  # and the ring of dust as it lands
static func _arrive(w, side, fly, at, layer = null):
	var home = w.position
	w.modulate.a = 0.0
	w.pivot_offset = w.size / 2
	var t = _tween(w)
	t.tween_interval(at)
	if fly:
		# a card put on the table is dropped onto it: it comes in large, as if lifted towards you, falls faster as
		# it nears the table, and lands with a thump of dust (the enemy's from their side, so you see each play land)
		w.position = home + Vector2(0, 46 if side == 0 else -46)
		w.scale = Vector2(1.32, 1.32)
		w.z_index = 6
		t.tween_property(w, "modulate:a", 1.0, 0.08)
		t.set_parallel(true)
		t.tween_property(w, "position", home, LAND_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_property(w, "scale", Vector2.ONE, LAND_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.chain().tween_callback(func():
			w.z_index = 0
			if layer != null and is_instance_valid(layer) and is_instance_valid(w):
				var c = w.get_global_rect().get_center()
				_burst(layer, c + Vector2(0, w.size.y * 0.3 * (1 if side == 0 else -1)), Color(0.75, 0.82, 1.0) if side == 0 else Color(1.0, 0.72, 0.6), 0.0, 1.0, LAND_BURST)
				_quake(layer.get_parent(), 2.0, 0.0))
		t.chain().tween_property(w, "scale", Vector2(1.05, 0.95), 0.05)
		t.chain().tween_property(w, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		t.tween_property(w, "modulate:a", 1.0, 0.22)

# A unit that dies flares red, then (full effects) shrinks away toward its owner's side, as astralab's 0.55 s
# death that ends at about a fifth of its size.
const DEATH_TIME = 0.55
const DEATH_SCALE = 0.19
static func _fall(layer, ghost, rect, fall, at, side = 0):
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ghost)
	ghost.global_position = rect.position
	ghost.size = rect.size
	ghost.pivot_offset = rect.size / 2
	var t = _tween(ghost)
	t.tween_interval(at)
	t.tween_property(ghost, "modulate", Color(2.0, 0.6, 0.5, 1.0), 0.08)
	t.set_parallel(true)
	if fall:
		var drift = Vector2(0, 70 if side == 0 else -70)
		Motion.prop(t, ghost, "scale", Vector2.ONE, Vector2.ONE * DEATH_SCALE, DEATH_TIME, Motion.SLIDE_OUT, 0.08)
		Motion.prop(t, ghost, "position", ghost.position, ghost.position + drift, DEATH_TIME, Motion.SLIDE_OUT, 0.08)
		t.tween_property(ghost, "rotation_degrees", 14.0 if side == 0 else -14.0, DEATH_TIME).set_delay(0.08)
		t.tween_property(ghost, "modulate", Color(0.4, 0.3, 0.35, 0.0), DEATH_TIME).set_delay(0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	else:
		t.tween_property(ghost, "modulate", Color(0.4, 0.3, 0.35, 0.0), 0.45).set_delay(0.08)
	t.chain().tween_callback(ghost.queue_free)

# An overkilled unit: a red flash, then it spins up and off to one side, shrinking and fading (THROWN_TIME).
static func _thrown(layer, ghost, rect, at, uid):
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ghost)
	ghost.global_position = rect.position
	ghost.size = rect.size
	ghost.pivot_offset = rect.size / 2
	var dir = 1.0 if uid % 2 == 0 else -1.0
	var to = ghost.position + Vector2(dir * (260.0 + float(uid % 5) * 30.0), -230.0)
	var t = _tween(ghost)
	t.tween_interval(at)
	t.tween_property(ghost, "modulate", Color(2.0, 0.6, 0.5, 1.0), 0.06)
	t.set_parallel(true)
	Motion.prop(t, ghost, "position", ghost.position, to, THROWN_TIME, Motion.FLIGHT, 0.06)
	t.tween_property(ghost, "rotation_degrees", dir * 400.0, THROWN_TIME).set_delay(0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(ghost, "scale", Vector2.ONE * 0.45, THROWN_TIME).set_delay(0.06)
	t.tween_property(ghost, "modulate", Color(1.0, 0.8, 0.8, 0.0), THROWN_TIME * 0.45).set_delay(0.06 + THROWN_TIME * 0.55)
	t.chain().tween_callback(ghost.queue_free)

# The card is held over its own painted light (region signature, region spell, big spell: z 5-6) so its words read
# while it is shown; the light glows around it.
const CAST_Z = 7
static func _show_cast(layer, card, side, at, center, start = Rect2(), level_full = true):
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.z_index = CAST_Z
	layer.add_child(card)
	_caption(card, "ENEMY CASTS" if side == 1 else "YOU CAST", side)
	if center == Vector2.ZERO:
		center = layer.get_viewport_rect().size / 2
	var home = center - card.size / 2
	card.position = home + Vector2(0, -60 if side == 1 else 60)
	card.pivot_offset = card.size / 2
	card.scale = Vector2(0.75, 0.75)
	if start.size.x > 0:
		# a spell you have just played rises from where it left your hand
		card.global_position = start.get_center() - card.size / 2
		card.scale = Vector2.ONE * (start.size.x / card.size.x)
	card.modulate.a = 0.0
	var t = _tween(card)
	t.tween_interval(at)
	t.set_parallel(true)
	t.tween_property(card, "position", home, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).set_delay(at)
	t.tween_property(card, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(at)
	t.tween_property(card, "modulate:a", 1.0, 0.16).set_delay(at)
	t.chain().tween_interval(cast_hold())
	if level_full:
		# released (astralab): the spell swells out of its card, brightening as it goes, and is gone
		t.chain().tween_callback(func(): _release(layer, card))
	else:
		t.chain().tween_property(card, "modulate:a", 0.0, 0.25)
		t.chain().tween_callback(card.queue_free)

# A spell with a target throws itself at it: the card, seen, leans back from the target and lunges as its bolt leaves,
# then settles. Only when it stands still long enough before that (at 2x and 3x the bolt leaves as the card arrives).
const THROW_BACK = 16.0
const THROW = 38.0
static func _throw_card(card, center: Vector2, to: Vector2, shown: float, leaves: float):
	if to == Vector2.ZERO or leaves - shown < 0.12:
		return
	var home = center - card.size / 2
	var way = (to - center).normalized()
	var wind = minf(0.18, leaves - shown)
	var t = _tween(card)
	t.tween_interval(leaves - wind)
	t.tween_property(card, "position", home - way * THROW_BACK, wind).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(card, "position", home + way * THROW, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(card, "position", home, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

# Who played the card shown big in the middle: a small plate under it ("ENEMY CASTS", "YOU CAST", "ENEMY PLAYS"),
# in the side's colour; it scales and fades with the card.
static func _caption(card, text, side):
	var plate = PanelContainer.new()
	plate.name = "PlayCaption"
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box = StyleBoxFlat.new()
	box.bg_color = Color(0.02, 0.03, 0.1, 0.9)
	box.border_color = Color(1.0, 0.5, 0.42) if side == 1 else Color(1.0, 0.84, 0.4)
	box.set_border_width_all(1)
	box.set_corner_radius_all(6)
	box.corner_detail = 1
	box.content_margin_left = 10
	box.content_margin_right = 10
	box.content_margin_top = 2
	box.content_margin_bottom = 3
	plate.add_theme_stylebox_override("panel", box)
	var l = Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	FxTheme.heading(l, 13, box.border_color, 3, 700)
	plate.add_child(l)
	card.add_child(plate)
	var w = max(card.size.x, 120.0)
	plate.size = Vector2(w, 24)
	plate.position = Vector2((card.size.x - w) / 2.0, card.size.y + 6)

const RELEASE = 0.65   # a cast spell's card swelling away once it has been seen (astralab: 1 -> 1.35 -> 1.8)

static func _release(layer, card):
	if not is_instance_valid(card):
		return
	var s0 = card.scale.x
	var r = _tween(card)
	r.tween_method(func(k):
		if not is_instance_valid(card):
			return
		var grow = lerp(1.0, 1.35, min(1.0, k / 0.4)) if k < 0.4 else lerp(1.35, 1.8, (k - 0.4) / 0.6)
		card.scale = Vector2.ONE * s0 * grow
		var lit = 1.0 + 0.7 * sin(PI * min(1.0, k * 1.4))
		card.modulate = Color(lit, lit * 0.97, lit * 0.9, 1.0 - k * k), 0.0, 1.0, RELEASE)
	r.tween_callback(card.queue_free)
	if flashes and is_instance_valid(layer):
		_burst(layer, card.get_global_rect().get_center(), Color(0.85, 0.9, 1.0), 0.05, 2.2, 0.5)

# An enemy's played card shown big in the middle: it turns face up (the width opening from its edge), is held a
# moment to be read, then shrinks away into its place on the table (goal: the unit's widget, when there is one).
# weight: heavy and colossal cards are held longer and swell while they are held, the table darkens behind them,
# and a colossal one lands its reveal with a rumble and a short quake.
static func _show_reveal(layer, card, at, center, goal = null, weight = 0, sfx = Callable(), lead = -1.0):
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(card)
	_caption(card, "ENEMY PLAYS", 1)
	if center == Vector2.ZERO:
		center = layer.get_viewport_rect().size / 2
	var home = center - card.size / 2 - Vector2(0, 40)
	card.position = home
	card.pivot_offset = card.size / 2
	card.scale = Vector2(0.0, 0.92) if lead < 0.0 else Vector2.ONE * (Entrance.SHOW_SIZE.x * 1.05 / card.size.x)   # (its signature stood there)
	card.modulate.a = 0.0
	card.z_index = 8
	var t = _tween(card)
	t.tween_interval(at)
	t.tween_property(card, "modulate:a", 1.0, 0.06)
	t.parallel().tween_property(card, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var hold = max(0.0, (reveal_lead(weight) if lead < 0.0 else lead) - 0.18)
	if weight >= 2:
		t.tween_property(card, "scale", Vector2.ONE * (1.0 + 0.05 * (weight - 1)), hold).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		if flashes:
			Weight._dim(load("res://src/ui/battle_fx.gd"), layer, at, reveal_lead(weight), 0.12 * (weight - 1))
		if weight >= 3:
			var q = _tween(card)
			q.tween_interval(at + 0.18)
			var wave_on = weakref(layer)
			q.tween_callback(func():
				var on = wave_on.get_ref()
				if not is_instance_valid(card) or on == null:
					return
				var rc = card.get_global_rect().get_center()
				if flashes:
					Weight.wave(load("res://src/ui/battle_fx.gd"), on, rc, card.size.x * 2.0, Color(1.0, 0.72, 0.6))
				_quake(on.get_parent(), 5.0, 0.0)
				if sfx.is_valid():
					sfx.call("land_2"))
	else:
		t.tween_interval(hold)
	# the goal (a unit's widget) may be freed by a redraw before the card flies: hold it weakly, or the callback
	# meets a freed capture (monkey upright, UI pass 75)
	var goal_ref = weakref(goal) if goal != null and is_instance_valid(goal) else null
	var layer_ref = weakref(layer)
	t.tween_callback(func():
		var to = home + Vector2(0, -120)
		var k = 0.5
		var aim = goal_ref.get_ref() if goal_ref != null else null
		var on = layer_ref.get_ref()
		if aim != null and is_instance_valid(aim) and on != null:
			var r = aim.get_global_rect()
			to = r.get_center() - on.global_position - card.size / 2
			k = clamp(r.size.x / card.size.x, 0.3, 1.0)
		var f = _tween(card)
		f.tween_property(card, "position", to, REVEAL_FLY).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		f.parallel().tween_property(card, "scale", Vector2.ONE * k, REVEAL_FLY).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		f.parallel().tween_property(card, "modulate:a", 0.0, REVEAL_FLY).set_delay(REVEAL_FLY * 0.5)
		f.tween_callback(card.queue_free))

static func _burst(layer, at_pos, color, delay, size_mul = 1.0, dur = 0.35):
	if not flashes:
		return
	if Painted.quality != "off":   # a painted flash of light instead of the drawn ring
		Painted.put(layer, at_pos, {"el": "impact_burst", "tint": [color.r, color.g, color.b], "size": 150.0 * size_mul, "s0": 0.45, "s1": 1.1,
			"life": dur + 0.08, "in": 0.08, "glow": 1.1, "radial": 1}, delay)
		return
	var b = Burst.new()
	b.color = color
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.size = Vector2(120, 120) * size_mul
	b.global_position = at_pos - b.size / 2
	b.modulate.a = 0.0
	layer.add_child(b)
	var t = _tween(b)
	t.tween_interval(delay)
	t.tween_property(b, "modulate:a", 1.0, 0.04)
	t.set_parallel(true)
	t.tween_property(b, "grow", 1.0, dur).set_delay(0.04).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(b, "modulate:a", 0.0, dur).set_delay(0.04)
	t.chain().tween_callback(b.queue_free)

# An expanding ring with a soft glow, for hits.
class Burst extends Control:
	var color = Color.WHITE
	var grow = 0.0:
		set(v):
			grow = v
			queue_redraw()

	func _draw():
		var c = size / 2
		var r = size.x * (0.18 + 0.3 * grow)
		draw_circle(c, r * 0.8, Color(color, 0.25 * (1.0 - grow)))
		draw_arc(c, r, 0, TAU, 40, Color(color, 0.9), 3.0 + 3.0 * (1.0 - grow), true)
		for i in range(8):
			var a = TAU * i / 8.0 + 0.3
			var d = Vector2(cos(a), sin(a))
			draw_line(c + d * r * 0.9, c + d * r * (1.15 + 0.25 * grow), Color(color.lightened(0.3), 0.9), 2.0, true)

# ---------- the meatier moments: play arcs, impacts, level-ups, round banners ----------

# A card arriving in your hand slides out of your deck pile, turns and settles into its place in the fan.
static func _draw_in(w, from_rect, at, fly):
	var home = w.lift_home if "lift_home" in w and w.lift_home != null else w.position
	var rot = w.lift_rot if "lift_rot" in w else w.rotation_degrees
	var t = _tween(w)
	t.tween_interval(at)
	if not fly or from_rect.size.x <= 0:
		t.tween_callback(func(): w.modulate.a = 1.0)
		w.modulate.a = 0.0
		t.tween_property(w, "modulate:a", 1.0, 0.2)
		return
	# property tweens read their start when their step begins, so the start values are given with from()
	var start = w.position + (from_rect.get_center() - w.size / 2 - w.global_position)
	w.pivot_offset = w.size / 2
	# a soft shadow follows it through the air, furthest below it at the top of the arc (CardWeight.Shadow)
	var sh = Weight.Shadow.new()
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sh.show_behind_parent = true
	sh.size = w.size
	sh.modulate.a = 0.0
	w.add_child(sh)
	t.tween_callback(func():
		w.z_index = 8
		w.modulate.a = 1.0
		if is_instance_valid(sh):
			sh.modulate.a = 1.0)
	# astralab's draw: 0.52 s on its flight curve, the card turning over on the way (its back shows until it is
	# edge-on, then its face)
	var face_down = "info" in w and typeof(w.info) == TYPE_DICTIONARY and not w.info.get("back", false)
	t.tween_method(func(k):
		if not is_instance_valid(w):
			return
		var e = Motion.curve_at(k, Motion.FLIGHT)
		w.position = start.lerp(home, e)
		w.rotation_degrees = lerp(-25.0, rot, e)
		var grow = lerp(0.35, 1.0, e)
		var turn = abs(cos(PI * clamp(k * 1.6, 0.0, 1.0)))   # edge-on at about a third of the way
		w.scale = Vector2(grow * max(turn, 0.02), grow)
		if is_instance_valid(sh):
			sh.height = sin(PI * e) * 0.9
		if face_down:
			var back = k < 0.31
			if bool(w.info.get("back", false)) != back:
				if back:
					w.info["back"] = true
				else:
					w.info.erase("back")
				w.queue_redraw(), 0.0, 1.0, DRAW_FLIGHT)
	t.tween_callback(func():
		if is_instance_valid(sh):
			sh.queue_free()
		if is_instance_valid(w):
			w.z_index = 0
			w.scale = Vector2.ONE
			if face_down:
				w.info.erase("back")
				w.queue_redraw())

# Drawing a champion or a legendary card is an event: as it lands in the hand a gold flare goes off behind it and
# light rays turn for a moment (full effects only, since only full draws fly; flashes off drops the burst).
static func draw_flare_kind(info) -> String:
	if typeof(info) != TYPE_DICTIONARY:
		return ""
	if str(info.get("kind", "")) == "champion" or bool(info.get("champion", false)):
		return "champion"
	if str(info.get("rarity", "")) == "legendary":
		return "legendary"
	return ""

# The deck gives a little as its top card is pulled off: the stack tips toward the hand and settles back.
static func _deal_kick(pile, at):
	if not is_instance_valid(pile) or not pile.is_inside_tree() or not ("holder" in pile) or not is_instance_valid(pile.holder):
		return
	var h = pile.holder
	var rest = h.rotation_degrees
	var t = _tween(h)
	t.tween_interval(at)
	t.tween_property(h, "rotation_degrees", rest + (5.0 if rest < 0.0 else -5.0), 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(h, "scale", Vector2(1.07, 1.07), 0.07)
	t.tween_property(h, "rotation_degrees", rest, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(h, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

static func _draw_flare(layer, w, at):
	if layer == null or not is_instance_valid(w) or not ("info" in w):
		return
	var kind = draw_flare_kind(w.info)
	if kind == "" or not w.is_inside_tree():
		return
	var home = w.lift_home if "lift_home" in w and w.lift_home != null else w.position
	var centre = w.get_parent().global_position + home + w.size / 2 if w.get_parent() is Control else _center_of(w)
	var gold = Color(1.0, 0.84, 0.36) if kind == "champion" else Color(1.0, 0.9, 0.55)
	_rays(layer, centre, w.size.y * (1.25 if kind == "champion" else 1.0), at - 0.08, 0.55, w.get_parent())
	_burst(layer, centre, gold, at, 1.8 if kind == "champion" else 1.4)

# The other unit widgets in the same row as w (each unit sits in its own slot, the slots in the row).
static func _row_of(w, widgets) -> Array:
	var out = []
	var slot = w.get_parent()
	if slot == null or slot.get_parent() == null:
		return out
	for uid in widgets:
		var o = widgets[uid]
		if is_instance_valid(o) and o != w and o.get_parent() != null and o.get_parent().get_parent() == slot.get_parent():
			out.append(o)
	return out

# The battle is over: the champion's emblem (or the plain golden or red ending) in the middle, then the result screen.
static func _ending(at, layer, s, orb, center, own_blow, more):
	if is_instance_valid(orb) and not (own_blow and s.get("win", false) and Finishers.triumph(layer, s, center, at, more)):
		Painted.play(layer, "victory" if s.get("win", false) else "defeat", center, at, {"seed": 4242})
	Juice.hold_banner(more.get("banner"), at + (0.75 if s.get("slow", false) else 0.3), s.get("slow", false))

const GUST = 11.0   # a shake this strong drives the weather too

# Shakes the whole battle screen. A new shake replaces a weaker one still running, and the screen always ends where it
# started. swings: how long it rolls (a giant's blow rumbles on); buzz: false when the plan has its own pattern for the
# phone (Haptics.of_plan).
const QUAKE_LEFT = 0.057   # the part of a shake that is left at its last swing
static func _quake(target, strength, at, swings = 6, buzz = true):
	if not (shake or (Haptics.on and buzz)) or not is_instance_valid(target):
		return
	var t0 = _tween(target)
	t0.tween_interval(at)
	t0.tween_callback(func():
		if not is_instance_valid(target):
			return
		if buzz:
			Haptics.thump(strength, hurry)   # the phone feels the blow too (haptics.gd)
		if not shake:
			return
		if strength >= GUST:
			Weather.gust()
		var old = target.get_meta("quake_tween") if target.has_meta("quake_tween") else null
		if old != null and old.is_valid():
			if float(target.get_meta("quake_left", 0.0)) > strength:
				return
			old.kill()
		var t = _tween(target)
		target.set_meta("quake_tween", t)
		var k = float(strength)
		var fade = pow(QUAKE_LEFT, 1.0 / max(1, swings))
		var from = Vector2.ZERO
		for i in range(swings):
			var to = Vector2(1, 0).rotated(i * 2.4 + 0.5) * k
			t.tween_callback(target.set_meta.bind("quake_left", k))
			t.tween_method(func(v): shift_page(target, "quake", v), from, to, 0.035)
			from = to
			k *= fade
		t.tween_method(func(v): shift_page(target, "quake", v), from, Vector2.ZERO, 0.05))

# Moves a page by the sum of its named shifts (the slide-in of a new screen, a shake) and puts it back exactly
# where its layout had it when the last one ends. Only the offsets move, all four by the same amount, so the
# page keeps its size. Never set `position` on a full-screen page: that writes its size at that moment into the
# offsets, and a page that was once taller than the window then stays that tall on every later screen, with its
# bottom buttons below the screen (0.39: the slide-in did it; the shake did the same until 0.40).
static func shift_page(c, key, by):
	if not is_instance_valid(c):
		return
	var s = c.get_meta("page_shifts") if c.has_meta("page_shifts") else {"home": [c.offset_left, c.offset_top, c.offset_right, c.offset_bottom], "by": {}}
	if by == Vector2.ZERO:
		s["by"].erase(key)
	else:
		s["by"][key] = by
	var d = Vector2.ZERO
	for k in s["by"]:
		d += s["by"][k]
	var home = s["home"]
	c.offset_left = home[0] + d.x
	c.offset_top = home[1] + d.y
	c.offset_right = home[2] + d.x
	c.offset_bottom = home[3] + d.y
	if s["by"].is_empty():
		c.remove_meta("page_shifts")
	else:
		c.set_meta("page_shifts", s)

# Hit-stop: time nearly freezes for a moment as a big hit lands. Overlapping stops share one restore.
# Game time is hurry x the hit-stop's slow-down: main._hold_move fast-forwards the board (hurry) while your move
# waits for it, and the two never undo each other (2026-12-12).
static var _stops = 0
static var _stop_scale = 1.0
static var hurry = 1.0

static func _apply_time():
	Engine.time_scale = hurry * (_stop_scale if _stops > 0 else 1.0) * (HITCH_SCALE if _hitch else 1.0)

# A battle redraw rebuilds the whole page, which takes a while on a phone, and the frame after it carries that time
# as one long step: every animation the redraw starts jumped ahead by it on its first frame (2026-12-12, game feel:
# a stutter at the start of every move). That one frame now runs nearly frozen, so the animations start from their
# first frame. lost_ms is the real time held back this way (and by hit-stops) since the plan began: main.fx_left adds
# it, so the enemy and held moves still wait for the animations' real end.
const HITCH_SCALE = 0.02
static var _hitch = false
static var lost_ms = 0.0

static func absorb_hitch(tree):
	if _hitch or tree == null:
		return
	_hitch = true
	_apply_time()
	var from = Time.get_ticks_usec()
	var frame = Engine.get_process_frames()
	# the frame whose step carries the redraw is the next one: its step is worked out (frozen) before process_frame
	while Engine.get_process_frames() <= frame:
		await tree.process_frame
	_hitch = false
	_apply_time()
	lost_ms += (Time.get_ticks_usec() - from) / 1000.0 * (1.0 - HITCH_SCALE)

static func set_hurry(k: float):
	hurry = k
	_apply_time()

static func _hit_stop(node, at, scale = HIT_STOP_SCALE, seconds = HIT_STOP):
	if not node.is_inside_tree():
		return
	var tree = node.get_tree()
	var t = _tween(node)
	t.tween_interval(at)
	t.tween_callback(func():
		_stops += 1
		_stop_scale = scale
		_apply_time()
		tree.create_timer(seconds, true, false, true).timeout.connect(func():
			_stops = max(0, _stops - 1)
			lost_ms += seconds * 1000.0 * (1.0 - scale)
			_apply_time()))

# "ROUND 5" across the middle of the table, with whose attack it is.
# How long the round banner holds between its arrival (ROUND_BANNER x 0.7) and its fade, so it is gone by
# ROUND_BANNER.
static func banner_hold() -> float:
	return max(0.0, ROUND_BANNER - ROUND_BANNER * 0.7 - BANNER_FADE)

static func _round_banner(layer, round_num, side, at, slide, center):
	var b = Banner.new()
	b.title = "ROUND %d" % round_num
	b.subtitle = "YOUR ATTACK" if side == 0 else ("ENEMY ATTACK" if side == 1 else "")
	b.accent = Color("#e2b85a") if side == 0 else (Color("#9ff0c8") if side == 1 else Color("#8f97b8"))
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp = layer.get_viewport_rect().size
	if center == Vector2.ZERO:
		center = vp / 2
	b.size = Vector2(620, 96)
	b.global_position = center - b.size / 2
	b.modulate.a = 0.0
	layer.add_child(b)
	var home = b.position
	if slide:
		b.position = home + Vector2(-60, 0)
	b.pivot_offset = b.size / 2
	var t = _tween(b)
	t.tween_interval(at)
	t.set_parallel(true)
	# astralab's round title: the letters close up (wide spacing to tight) while the banner grows from 0.85
	t.chain().tween_property(b, "modulate:a", 1.0, 0.18)   # chain: after the wait, not beside it
	t.tween_property(b, "position", home, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(b, "sweep", 1.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(b, "spread", 1.0, ROUND_BANNER * 0.7).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	b.scale = Vector2(0.85, 0.85)
	b.spread = 0.0
	t.tween_property(b, "scale", Vector2.ONE, ROUND_BANNER * 0.5).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	# gone by ROUND_BANNER, as duration() counts it: it stayed up to 2.6 s, and a move made after the 1.7 s the plan
	# counted (yours, or the enemy's after ROUND_READ) cut it off at full strength (2026-12-12, game feel)
	t.chain().tween_interval(banner_hold())
	t.chain().tween_property(b, "modulate:a", 0.0, BANNER_FADE)
	t.chain().tween_callback(b.queue_free)

# Boss phases (2026-12-10): the round banner's look in crimson, held a little longer so the new rule can be read.
const PHASE_BANNER = 2.4
# A Team Ultimate (team_ui.gd): the two paintings slam together, then both champions blaze up on the table as what they
# do lands. more["team"] = {"names", "faces" by the partner's card, "roots" by unit}.
static func _team_ultimate(layer, s, at, widgets, more):
	var team = more.get("team", {"names": {}, "faces": {}, "roots": {}})
	var shot = s.duplicate()
	shot["who"] = str(team["names"].get(s["with"], ""))
	TeamUI.cut_in(layer, shot, [str(more.get("ult_faces", ["", ""])[s["side"]]), str(team["faces"].get(s["with"], ""))], at, _tween)
	for uid in s["pair"]:
		var w = widgets.get(uid)
		if is_instance_valid(w):
			Painted.champion_burst(layer, str(team["roots"].get(uid, "")), _center_of(w), at + TeamUI.LEAD - 0.2, 0.9)
			Juice.ring(layer, _center_of(w), UltimateUI.FULL if s["side"] == 0 else UltimateUI.FOE, at + TeamUI.LEAD - 0.1, 1.8)
	if s["full"]:
		_quake(layer.get_parent(), 12.0, at + TeamUI.MEET * TeamUI.SHOW)
		_quake(layer.get_parent(), 12.0, at + TeamUI.LEAD)

static func _phase_banner(layer, power_name, at, center):
	var b = Banner.new()
	b.name = "PhaseBanner"
	b.title = "SECOND PHASE"
	b.subtitle = power_name.to_upper()
	b.accent = Color("#ff5a4a")
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp = layer.get_viewport_rect().size
	if center == Vector2.ZERO:
		center = vp / 2
	b.size = Vector2(min(680.0, vp.x - 24.0), 104)
	b.global_position = center - b.size / 2
	b.modulate.a = 0.0
	layer.add_child(b)
	b.pivot_offset = b.size / 2
	b.scale = Vector2(1.15, 1.15)
	b.spread = 0.0
	var t = _tween(b)
	t.tween_interval(at)
	t.set_parallel(true)
	t.tween_property(b, "modulate:a", 1.0, 0.15)
	t.tween_property(b, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(b, "sweep", 1.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(b, "spread", 1.0, 0.6).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	t.chain().tween_interval(PHASE_BANNER - 0.6)
	t.chain().tween_property(b, "modulate:a", 0.0, 0.35)
	t.chain().tween_callback(b.queue_free)

class Banner extends Control:
	const UITheme = preload("res://src/ui/ui_theme.gd")
	var title = ""
	var subtitle = ""
	var accent = Color.WHITE
	var sweep = 0.0:
		set(v):
			sweep = v
			queue_redraw()
	var spread = 1.0:   # 0: letters 0.5 em apart, 1: 0.12 em (the round title closing up)
		set(v):
			spread = v
			queue_redraw()

	func _draw():
		var w = size.x
		var h = size.y
		var mid = w / 2
		# a dark band that fades out at both ends, with gold rules that sweep outwards
		var steps = 24
		for i in range(steps):
			var x0 = w * i / steps
			var d = abs((x0 + w / steps / 2) - mid) / mid
			draw_rect(Rect2(x0, 8, w / steps + 1, h - 16), Color(0.01, 0.02, 0.08, 0.94 * (1.0 - d * d * d)))
		var half = mid * sweep
		draw_line(Vector2(mid - half, 8), Vector2(mid + half, 8), Color(accent, 0.9), 2.0, true)
		draw_line(Vector2(mid - half, h - 8), Vector2(mid + half, h - 8), Color(accent, 0.9), 2.0, true)
		var font = UITheme.display(800, 6)
		if font == null:
			font = get_theme_default_font()
		var fs = 40
		var gap = lerp(fs * 0.5, fs * 0.12, spread)
		var tw = 0.0
		for ch in title:
			tw += font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + gap
		tw -= gap
		var y = h / 2 + (2 if subtitle == "" else -4) + font.get_ascent(fs) * 0.35
		var x = mid - tw / 2
		for ch in title:
			draw_string_outline(font, Vector2(x, y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0, 0, 0, 0.8))
			draw_string(font, Vector2(x, y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#f3ead2"))
			x += font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + gap
		if subtitle != "":
			var sf = UITheme.display(700, 4)
			if sf == null:
				sf = font
			var sw = sf.get_string_size(subtitle, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			draw_string(sf, Vector2(mid - sw / 2, h - 16), subtitle, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, accent)
