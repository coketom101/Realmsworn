extends RefCounted
# Blows by size (Thomas, 2026-12-25: "a small unit taps, while a giant shakes the board and makes your phone buzz
# harder"). card_weight.gd makes a card LAND as heavily as it costs; this makes a unit STRIKE as heavily as it hits.
# Before, any unit with 6 Power or more hit as hard as the game could show, and nearly every unit gets there in an
# adventure, so all blows felt the same.
#
# tier(): 0 tap, 1 solid, 2 heavy, 3 giant. A blow is weighed against the fight it is in (the average Power on the
# table), then against the card (a dear unit never taps) and against plain numbers (2 Power never shakes a table).
# beats(): when each blow of a fight leaves: taps come quickly, a giant is seen coming. Both are pure
# (tests/suites/blow_weight.gd). BattleFx.plan gives the strikes' steps their "blow" tier, BattleFx.play calls land().
const CardWeight = preload("res://src/ui/card_weight.gd")
const Reactions = preload("res://src/ui/drama/unit_reactions.gd")

const TAP = 0
const SOLID = 1
const HEAVY = 2
const GIANT = 3
const TAP_SOUND = "land_0"   # what a tap's hit sounds like, instead of the usual hit
const AFTER = 0.6        # what a fight brings about (buffs, spills, draws) follows its last blow within this part of a beat
const FLOOR = 3.0        # a table of tiny units is weighed as if it held this much Power on average

# wind: seconds it draws back first (at 1x); back: how far, px; swell: how much it grows as it charges; reach: share
# of the way to its target; far: at most this many px; beat: share of the usual gap until the next blow; quake: px of
# screen shake; swings: how long it rolls; stop: seconds time stands still;
# rock: how far the units round the target are thrown up (the target itself: unit_reactions.gd KNOCK); chips: stone chips; sound: what is heard under the hit.
const PROFILES = [
	{"wind": 0.0, "back": 0.0, "swell": 0.0, "reach": 0.5, "far": 120.0, "beat": 0.6, "quake": 0.0, "swings": 0, "stop": 0.0, "rock": 0.0, "chips": 0, "sound": ""},
	{"wind": 0.0, "back": 0.0, "swell": 0.04, "reach": 0.62, "far": 155.0, "beat": 0.95, "quake": 3.0, "swings": 5, "stop": 0.03, "rock": 0.0, "chips": 0, "sound": ""},
	{"wind": 0.1, "back": 16.0, "swell": 0.12, "reach": 0.72, "far": 185.0, "beat": 1.1, "quake": 8.0, "swings": 7, "stop": 0.07, "rock": 0.6, "chips": 8, "sound": "land_2"},
	{"wind": 0.2, "back": 30.0, "swell": 0.24, "reach": 0.8, "far": 215.0, "beat": 1.35, "quake": 16.0, "swings": 12, "stop": 0.13, "rock": 1.5, "chips": 18, "sound": "land_3"},
]
const SIZE_CAP = ["normal", "big", "huge", "huge"]   # how big a burst and number a blow may make, by tier
const SIZES = ["normal", "big", "huge"]

static func profile(t) -> Dictionary:
	return PROFILES[clampi(int(t), 0, GIANT)]

# The average Power of everything on the table, which blows are weighed against. units: BattleFx.snapshot's.
static func typical(units) -> float:
	var sum = 0.0
	var n = 0
	for uid in units:
		if int(units[uid].get("power", 0)) > 0:
			sum += int(units[uid]["power"])
			n += 1
	return maxf(FLOOR, sum / n) if n > 0 else FLOOR

# How heavy a blow of `power` is. weight: the attacker's CardWeight tier; blade: a Volley's blade (many and light).
static func tier(power, usual: float, weight := 0, blade := false) -> int:
	if blade or int(power) <= 0:
		return TAP
	var ratio = float(power) / maxf(FLOOR, usual)
	var t = TAP if ratio < 0.6 else (SOLID if ratio < 1.35 else (HEAVY if ratio < 2.0 else GIANT))
	if weight >= 3:
		t = maxi(t + 1, HEAVY)   # a colossal card: the table knows it moved
	elif weight == 2:
		t = maxi(t, SOLID)
	t = mini(t, TAP if int(power) <= 2 else (SOLID if int(power) <= 4 else (HEAVY if int(power) <= 7 else GIANT)))
	if int(power) >= 20:
		t = maxi(t, SOLID)       # a hit for 20 is no tap, whatever stands beside it
	return clampi(t, TAP, GIANT)

static func tier_of(unit, usual: float, blade := false) -> int:
	return tier(unit.get("power", 0), usual, CardWeight.tier(unit.get("cost", 0), unit.get("champ", false)), blade)

# The strikes of a move as the table shows them: a blocker strikes back at the same moment, so the two are one beat.
# Returns {"at": [when each beat's charge starts], "blow": {index of the strike in `events`: its tier}, "end": when what
# follows the fight may start}. gap: BattleFx.strike_gap(); start: when the first may leave.
static func beats(events, before_units, after_units, gap: float, start: float) -> Dictionary:
	var usual = typical(before_units)
	var tiers = []     # of each beat: the heavier of the two that meet
	var blow = {}
	var prev = {}
	for i in range(events.size()):
		var e = events[i]
		if e.get("t") != "strike":
			continue
		var t = tier_of(before_units.get(e["src"], after_units.get(e["src"], {})), usual, e.get("blade", false))
		blow[i] = t
		if answers(prev, e):
			tiers[-1] = maxi(tiers[-1], t)
			prev = {}
		else:
			tiers.append(t)
			prev = e
	var at = []
	var now = start
	var end = start
	for t in tiers:
		var p = profile(t)
		now += wind(t, gap)
		at.append(now)
		end = now + gap * AFTER * float(p["beat"])
		now += gap * float(p["beat"])
	return {"at": at, "blow": blow, "end": end}

# Does strike `e` answer the strike before it (a blocker hitting its attacker back)?
static func answers(prev, e) -> bool:
	return prev.has("dst") and e.has("dst") and prev["dst"] == e["src"] and prev["src"] == e["dst"]

# Seconds a blow of this tier is drawn back for, at a pace where blows are `gap` apart.
static func wind(t, gap: float) -> float:
	return float(profile(t)["wind"]) * gap / 0.36

# A blow lands with a sound of its own under the hit: nothing for the small ones, a thud, a boom.
static func sound(t) -> String:
	return str(profile(t)["sound"])

# The size of a hit's number and burst: what the damage says, but never bigger than the blow was.
static func size_of(damage_size: String, t) -> String:
	return SIZES[mini(SIZES.find(damage_size), SIZES.find(SIZE_CAP[clampi(int(t), 0, GIANT)]))]

# The shake of a Nexus hit by this blow: by its damage as before (`by_damage`), kept to the size of the blow.
static func nexus_quake(by_damage: float, t) -> float:
	match int(t):
		TAP: return minf(by_damage, 2.5)
		SOLID: return minf(by_damage, 6.0)
		HEAVY: return minf(by_damage, 11.0)
	return maxf(by_damage, float(profile(GIANT)["quake"]))

# ---------- on the table ----------
# The charge: a heavy unit draws back and swells first, then drives in; a small one darts there and back.
# stay: a ghost of a unit that dies in this move stays where it struck.
static func charge(fx, w, to: Vector2, at: float, t: int, draw: float, stay := false):
	var p = profile(t)
	var home = w.position
	var way = to - fx._center_of(w)
	var reach = (way * float(p["reach"])).limit_length(float(p["far"]))
	var full_size = Vector2.ONE * (1.0 + float(p["swell"]))
	w.z_index = 5 + t
	w.pivot_offset = w.size / 2
	var tw = fx._tween(w)
	tw.tween_interval(maxf(0.0, at - draw))
	if draw > 0.0:
		tw.tween_property(w, "position", home - way.normalized() * float(p["back"]), draw).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(w, "scale", full_size, draw).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(w, "position", home + reach, fx.LUNGE_IN).set_trans(Tween.TRANS_EXPO if t >= HEAVY else Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if draw <= 0.0 and float(p["swell"]) > 0.0:
		tw.parallel().tween_property(w, "scale", full_size, fx.LUNGE_IN).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if stay:
		return
	var back = fx.LUNGE_OUT * (0.8 + 0.2 * t)   # and the heavier, the slower it gathers itself again
	tw.tween_property(w, "position", home, back).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if float(p["swell"]) > 0.0:
		tw.parallel().tween_property(w, "scale", Vector2.ONE, back).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): w.z_index = 0)

# What a heavy blow does to the table where it lands, `at` seconds from now: chips and a ring of force, and the units
# round its target thrown up. (The shake, the frozen moment and the target's own recoil come from their own steps.)
static func land(fx, layer, w, to: Vector2, at: float, t: int, side: int, target = null, others = []):
	var p = profile(t)
	if t < HEAVY:
		return
	if fx.shake:
		for o in others:
			if not is_instance_valid(o) or o == w or o == target:
				continue
			var off = o.get_global_rect().get_center() - to
			var near = clampf(1.0 - off.length() / (420.0 + 160.0 * t), 0.0, 1.0)
			if near > 0.05:
				Reactions.rock(o, signf(off.x) if absf(off.x) > 4.0 else 1.0, float(p["rock"]) * near, at + 0.12 * (1.0 - near))
	if not fx.flashes:
		return
	var tint = Color(1.0, 0.85, 0.45) if side == 0 else Color(1.0, 0.5, 0.4)
	fx.Painted.put(layer, to, {"el": "rock_burst", "tint": [tint.r, tint.g, tint.b], "size": 300.0 if t < GIANT else 560.0, "s0": 0.45, "s1": 1.2, "life": 0.55 if t < GIANT else 0.8,
		"in": 0.03, "erode": [0.0, 1.0], "glow": 1.2}, at)
	if t >= GIANT:
		fx.Painted.shock(layer, to, at, 980.0, 0.035, 0.6)   # the air itself is pushed out
	var tw = fx._tween(layer)
	tw.tween_interval(maxf(0.001, at))
	tw.tween_callback(func():
		CardWeight.chips(fx, layer, to, int(p["chips"]), tint, t, side)
		if t >= GIANT:
			CardWeight.wave(fx, layer, to, 420.0, tint))
