extends RefCounted
# Card weight: a card lands on the table as heavily as it costs. A 1-mana unit drops in lightly; an 8-mana unit is
# lifted high, hangs a moment while the table darkens, then slams down: the screen shakes, time stalls for a beat,
# dust and stone chips fly, a shockwave runs along the row, the units beside it jolt, and the thud is deeper.
# Champions always land at least as "heavy", with a gold flare.
#
# tier()/profile() are pure (tested in tests/suites/card_weight.gd); land() runs the drop on a card widget.
# Everything is drawn in code (no pictures). Effects level "full" only (BattleFx calls land() only then);
# BattleFx.shake/flashes switch the screen shake and the flashes off as before.

const Motion = preload("res://src/ui/astral_motion.gd")
const Painted = preload("res://src/ui/vfx/painted_fx.gd")

const NAMES = ["light", "medium", "heavy", "colossal"]

# Tiers by mana cost: 0-2 light, 3-4 medium, 5-6 heavy, 7+ colossal. Champions are at least heavy.
static func tier(cost, champion = false) -> int:
	var c = int(cost)
	var t = 0 if c <= 2 else (1 if c <= 4 else (2 if c <= 6 else 3))
	if champion:
		t = max(t, 2)
	return t

# How a card of this tier lands. lift: px it starts above its place (towards you); grow: the scale it starts at;
# hang: seconds it hovers before the drop; drop: seconds of the fall; quake: screen shake px; dust: size of the dust
# ring; chips: stone chips flung out; wave: a shockwave runs along the row; jolt: degrees the neighbours rock;
# stop: hit-stop seconds at the impact; dim: how dark the table goes while it hangs; squash: the landing squash.
const PROFILES = [
	{"lift": 46.0, "grow": 1.32, "hang": 0.0, "drop": 0.26, "quake": 2.0, "dust": 1.0, "chips": 0, "wave": false, "jolt": 0.0, "stop": 0.0, "dim": 0.0, "squash": 0.05},
	{"lift": 64.0, "grow": 1.42, "hang": 0.06, "drop": 0.3, "quake": 4.0, "dust": 1.25, "chips": 6, "wave": false, "jolt": 1.5, "stop": 0.0, "dim": 0.0, "squash": 0.07},
	{"lift": 86.0, "grow": 1.58, "hang": 0.14, "drop": 0.3, "quake": 7.0, "dust": 1.55, "chips": 12, "wave": true, "jolt": 3.0, "stop": 0.05, "dim": 0.12, "squash": 0.1},
	{"lift": 112.0, "grow": 1.78, "hang": 0.24, "drop": 0.3, "quake": 14.0, "dust": 1.95, "chips": 20, "wave": true, "jolt": 5.0, "stop": 0.09, "dim": 0.24, "squash": 0.13},
]

static func profile(t) -> Dictionary:
	return PROFILES[clamp(int(t), 0, PROFILES.size() - 1)]

const RISE = 0.16   # seconds a played card takes to rise from your hand (or fade in) to where it hangs

# slam: a card shown big in the middle of the table first (card_entrance.gd) comes straight down from there.
const SLAM = 0.3

# Seconds from the start of the landing to the impact.
static func impact_time(t, slam = false) -> float:
	if slam:
		return SLAM
	var p = profile(t)
	return RISE + float(p["hang"]) + float(p["drop"])

# Seconds the whole landing takes (impact plus the settle and the dust).
static func land_time(t, slam = false) -> float:
	return impact_time(t, slam) + 0.4

# The thud at the impact: deeper and longer the heavier the card.
static func sound_of(t) -> String:
	return "land_%d" % clamp(int(t), 0, 3)

# ---------- in your hand ----------
# A card feels as heavy in your hand as it lands on the table. A cheap card stays under your finger and flicks about;
# a dear one is heaved up (it dips before it lifts), trails behind the pointer like something with mass, swings
# wider and settles slower, is held lower over the table (a closer, darker shadow) and drops back into the hand
# with a soft thud instead of a bounce. Its hover rise in the hand is a touch slower too.
# follow: how fast it catches up with the pointer (per second; the gap shrinks by e^-follow*t); lean: degrees of
# swing per px it is pulled sideways; max: the most it leans; settle: how fast the swing dies once the pointer
# stops; turn: how fast the card turns towards its lean; pick: scale when picked up; dip: scale it sags to first;
# pick_time: seconds of the pick-up; shadow: how high it is held (CardWeight.Shadow.height); back: seconds to
# drop back into the hand; hover: seconds of the hand's hover rise.
const HOLD = [
	{"follow": 60.0, "lean": 0.35, "max": 16.0, "settle": 9.0, "turn": 16.0, "pick": 1.06, "dip": 1.0, "pick_time": 0.1, "shadow": 1.0, "back": 0.18, "hover": 0.22},
	{"follow": 32.0, "lean": 0.33, "max": 16.0, "settle": 7.0, "turn": 12.0, "pick": 1.07, "dip": 0.99, "pick_time": 0.12, "shadow": 0.85, "back": 0.2, "hover": 0.24},
	{"follow": 19.0, "lean": 0.3, "max": 18.0, "settle": 5.0, "turn": 8.5, "pick": 1.09, "dip": 0.97, "pick_time": 0.16, "shadow": 0.65, "back": 0.24, "hover": 0.27},
	{"follow": 12.5, "lean": 0.27, "max": 20.0, "settle": 3.6, "turn": 6.0, "pick": 1.12, "dip": 0.95, "pick_time": 0.2, "shadow": 0.45, "back": 0.28, "hover": 0.3},
]

static func hold(t) -> Dictionary:
	return HOLD[clamp(int(t), 0, HOLD.size() - 1)]

# The weight of a card widget's info (hand cards): its shown cost, champions at least heavy.
static func tier_of_info(info) -> int:
	if typeof(info) != TYPE_DICTIONARY or info.get("back", false):
		return 0
	return tier(int(info.get("cost", 0)), str(info.get("kind", "")) == "champion")

# One frame of a held card following the pointer: where it gets to from `at` towards `goal` in `delta` seconds.
static func follow(at: Vector2, goal: Vector2, delta: float, t) -> Vector2:
	var k = 1.0 - exp(-float(hold(t)["follow"]) * max(0.0, delta))
	return at.lerp(goal, k)

# The sound of picking it up: a paper flick for a cheap card, a low scrape for a colossal one.
static func heft_sound(t) -> String:
	return "heft_%d" % clamp(int(t), 0, 3)

# ---------- deaths ----------
# A dear unit dies as heavily as it landed: it flares, shudders as it cracks, then slumps onto the table towards
# its owner and breaks up in dust and stone chips; a colossal one shakes the table and sends a shockwave along the
# row. Light and medium units die as before (BattleFx._fall). Full effects only.
const SHUDDER = [0.0, 0.0, 0.14, 0.22]   # seconds it shakes before it falls, by tier
const COLLAPSE = 0.5                      # the slump itself
const SLUMP_HIT = 0.55                    # the part of the slump at which it hits the table (dust, chips, thud)

static func heavy_death(t) -> bool:
	return int(t) >= 2

# Seconds from the death's flare to the moment the slumping unit hits the table.
static func collapse_hit(t) -> float:
	return 0.08 + SHUDDER[clamp(int(t), 0, 3)] + COLLAPSE * SLUMP_HIT

# Seconds the whole heavy death takes.
static func collapse_time(t) -> float:
	return 0.08 + SHUDDER[clamp(int(t), 0, 3)] + COLLAPSE

# The crash as it hits the table: a tier lighter than its landing thud.
static func collapse_sound(t) -> String:
	return "land_%d" % clamp(int(t) - 1, 0, 3)

static func collapse(fx, layer, ghost, rect, side, t, at):
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ghost)
	ghost.global_position = rect.position
	ghost.size = rect.size
	# it falls over its edge nearest its owner (yours towards you, the enemy's away from you)
	ghost.pivot_offset = Vector2(rect.size.x / 2, rect.size.y if side == 0 else 0.0)
	var t2 = clamp(int(t), 0, 3)
	var shake = SHUDDER[t2]
	var amp = 1.6 + 1.2 * (t2 - 2)
	var x0 = ghost.position.x
	var lean = 7.0 if side == 0 else -7.0
	var tw = fx._tween(ghost)
	tw.tween_interval(at)
	tw.tween_property(ghost, "modulate", Color(2.0, 0.6, 0.5, 1.0), 0.08)
	tw.tween_method(func(k):
		if is_instance_valid(ghost):
			ghost.rotation_degrees = amp * sin(k * TAU * 5.0) * (1.0 - 0.3 * k)
			ghost.position.x = x0 + 2.5 * sin(k * TAU * 7.0), 0.0, 1.0, shake)
	tw.tween_callback(func():
		if is_instance_valid(ghost):
			ghost.position.x = x0)
	tw.set_parallel(true)
	tw.tween_property(ghost, "scale", Vector2(1.12, 0.12), COLLAPSE).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(ghost, "rotation_degrees", lean, COLLAPSE).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(ghost, "modulate", Color(0.35, 0.3, 0.32, 0.0), COLLAPSE).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(ghost.queue_free)
	# the crash: a second tween on the layer, so it still goes off once the ghost is gone
	var crash = fx._tween(layer)
	crash.tween_interval(at + collapse_hit(t2))
	crash.tween_callback(func():
		if not is_instance_valid(layer):
			return
		var p = profile(t2 - 1)
		var tint = Color(0.75, 0.82, 1.0) if side == 0 else Color(1.0, 0.72, 0.6)
		var foot = Vector2(rect.get_center().x, rect.end.y if side == 0 else rect.position.y)
		fx._burst(layer, foot, Color(0.82, 0.76, 0.68), 0.0, float(p["dust"]), fx.LAND_BURST)
		fx._quake(layer.get_parent(), float(p["quake"]), 0.0)
		if fx.flashes:
			_chips(fx, layer, foot, int(p["chips"]) + 4, tint, t2, side)
			if t2 >= 3:
				_wave(fx, layer, foot, rect.size.x * 2.2, tint))

# ---------- play side ----------

# Drops widget w onto its place. side 0 = yours (it comes from below), 1 = the enemy's (from above).
# start: the global rect it comes from (your hand card), or Rect2() to drop from straight above its place.
# neighbours: the other unit widgets on that side (they jolt as it lands). Returns nothing; tweens own everything.
static func land(fx, layer, w, side, t, at, start = Rect2(), neighbours = [], champion = false, slam = false):
	if not is_instance_valid(w) or not w.is_inside_tree():
		return   # tweens need the scene tree (tests and tools outside it just show the card where it is)
	var p = profile(t)
	var home = w.position
	var dir = 1.0 if side == 0 else -1.0
	var g = float(p["grow"])
	var hang = float(p["hang"])
	var drop = float(p["drop"])
	# where it hangs: just off its slot towards its owner, big (lifted towards you); the scale and the shadow say
	# how high it is
	var peak = home + Vector2(0, float(p["lift"]) * 0.35 * dir)
	var from_hand = start.size.x > 0
	# from your hand it rises out of the hand card's place; otherwise it fades in at the hang point
	var a0 = home + (start.get_center() - w.global_position) if from_hand else peak   # (a centre when from_hand)
	var s0 = clamp(start.size.x / max(1.0, w.size.x), 0.6, 1.6) if from_hand else g
	slam = slam and from_hand
	var rise = 0.0 if slam else RISE
	if slam:
		hang = 0.0
		drop = SLAM
		peak = a0 - w.size / 2
		g = clamp(start.size.x / max(1.0, w.size.x), 1.0, 2.2)
	var shadow = Shadow.new()
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shadow.show_behind_parent = true
	shadow.height = 1.0
	shadow.modulate.a = 0.0
	w.add_child(shadow)
	w.modulate.a = 0.0
	w.z_index = 6
	var wob = 0.0 if int(t) == 0 else (1.5 if int(t) < 3 else 2.5)
	var power = 2.0 if int(t) <= 0 else (3.0 if int(t) == 1 else 4.5)   # the heavier, the more sudden the fall
	# one driver for the whole flight, so the card's size and pivot are read every frame (a new card may be laid out
	# after this is called): RISE to the hang point, HANG (a slow turn and bob), then DROP onto the slot
	var pre = rise + hang
	var apply = func(k):
		if not is_instance_valid(w):
			return
		var sec = k * (pre + drop)
		w.pivot_offset = w.size / 2
		shadow.size = w.size
		var pos = home
		var sc = 1.0
		var rot = 0.0
		var hgt = 1.0
		if sec < rise:
			var e = Motion.curve_at(sec / RISE, Motion.HOVER)
			pos = peak
			if from_hand:
				# a0 is where the hand card's centre was: arc from there to the hang point (centres, then back to corners)
				var pk = peak + w.size / 2
				var ctrl = (a0 + pk) / 2.0 + Vector2(0, -50.0 * dir)
				pos = a0.lerp(ctrl, e).lerp(ctrl.lerp(pk, e), e) - w.size / 2
			sc = lerp(s0, g, e)
		elif sec < pre:
			var u = (sec - rise) / max(0.001, hang)
			pos = peak + Vector2(0, -6.0 * dir * sin(PI * u))
			sc = g
			rot = wob * sin(PI * u)
		else:
			var u = clamp((sec - pre) / drop, 0.0, 1.0)
			var e = pow(u, power)
			pos = peak.lerp(home, e)
			sc = lerp(g, 1.0, e)
			hgt = 1.0 - e
		w.position = pos
		w.scale = Vector2.ONE * sc
		w.rotation_degrees = rot
		shadow.height = hgt
	apply.call(0.0)
	var tw = fx._tween(w)
	tw.tween_interval(at)
	tw.tween_property(w, "modulate:a", 1.0, 0.08)
	tw.parallel().tween_property(shadow, "modulate:a", 1.0, 0.12)
	tw.parallel().tween_method(apply, 0.0, 1.0, pre + drop)
	if hang > 0.0 and float(p["dim"]) > 0.0 and fx.flashes:
		# the table holds its breath while a big card hangs
		_dim(fx, layer, at + 0.08, pre + drop - 0.08, float(p["dim"]))
	tw.tween_callback(func():
		if not is_instance_valid(w):
			return
		w.z_index = 0
		if is_instance_valid(layer):
			_impact(fx, layer, w, side, t, neighbours, champion))
	var sq = float(p["squash"])
	tw.tween_property(w, "scale", Vector2(1.0 + sq, 1.0 - sq), 0.05)
	tw.tween_property(w, "scale", Vector2.ONE, 0.16 + 0.04 * int(t)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(shadow, "modulate:a", 0.0, 0.2)
	tw.tween_callback(shadow.queue_free)

# A dear spell (heavy or colossal) shown in the middle of the table: it swells a little bigger than a cheap one,
# the table darkens under it, and a colossal one shakes the table with a deep boom and a ring of light behind it.
static func heavy_cast(fx, layer, card, t, at, sfx = Callable()):
	if not is_instance_valid(card) or not card.is_inside_tree():
		return
	var grow = 1.0 + 0.06 * (int(t) - 1)
	var tw = fx._tween(card)
	tw.tween_interval(at + 0.22)
	tw.tween_property(card, "scale", Vector2.ONE * grow, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if fx.flashes:
		_dim(fx, layer, at, 0.75, 0.14 * (int(t) - 1))
	if int(t) >= 3:
		var t0 = fx._tween(card)
		t0.tween_interval(at + 0.22)
		var cast_on = weakref(layer)   # (a redraw may free the layer first: a weak hold, UI pass 75)
		t0.tween_callback(func():
			var on = cast_on.get_ref()
			if not is_instance_valid(card) or on == null:
				return
			var rc = card.get_global_rect().get_center()
			if fx.flashes:
				fx._rays(on, rc, card.size.x * 2.6, 0.0, 0.6)
				_wave(fx, on, rc, card.size.x * 2.2, Color(0.8, 0.85, 1.0))
			fx._quake(on.get_parent(), 6.0, 0.0)
			if sfx.is_valid():
				sfx.call("vs_impact"))

# Units resting in a back row breathe: their slot swells and settles very slightly, each on its own beat, the
# heavier ones slower and deeper. It runs from the clock, so a redraw after a move does not restart the breath, and
# it only moves the slot's transform (no card redraws), so it costs almost nothing per frame.
const BREATH_PERIOD = 3.4   # seconds for a light unit; + 0.5 s for each weight tier
const BREATH_DEPTH = 0.008  # scale swing for a light unit; + 0.003 for each tier

static func breath_at(time: float, uid: int, t: int) -> float:
	var period = BREATH_PERIOD + 0.5 * t
	var phase = fmod(float(uid) * 0.618, 1.0)
	return 1.0 + (BREATH_DEPTH + 0.003 * t) * (0.5 - 0.5 * cos(TAU * (time / period + phase)))

static func breathe(slot, uid: int, t: int):
	if not is_instance_valid(slot) or not slot.is_inside_tree():
		return
	slot.pivot_offset = slot.size / 2
	slot.set_meta("breathes", true)   # its reactions (drama/unit_reactions.gd) go through pose_scale, this writes the scale
	var tw = slot.create_tween().set_loops()
	tw.tween_method(func(_k):
		if is_instance_valid(slot):
			slot.pivot_offset = slot.size / 2
			var hard = 1.9 if slot.has_meta("tired") else 1.0   # a unit low on Health pants
			var breath = breath_at(Time.get_ticks_msec() / 1000.0 * hard, uid, t)
			slot.scale = slot.get_meta("pose_scale", Vector2.ONE) * (1.0 + (breath - 1.0) * hard), 0.0, 1.0, 1.0)

# Everything that happens the moment it hits the table.
static func _impact(fx, layer, w, side, t, neighbours, champion):
	var p = profile(t)
	var r = w.get_global_rect()
	var foot = r.get_center() + Vector2(0, r.size.y * 0.3 * (1 if side == 0 else -1))
	var tint = Color(0.75, 0.82, 1.0) if side == 0 else Color(1.0, 0.72, 0.6)
	if champion:
		tint = Color(1.0, 0.85, 0.45)
	if Painted.quality == "off":   # else its element bursts out from under it (card_entrance.gd)
		fx._burst(layer, foot, tint, 0.0, float(p["dust"]), fx.LAND_BURST + 0.08 * int(t))
	fx._quake(layer.get_parent(), float(p["quake"]), 0.0)
	if float(p["stop"]) > 0.0 and fx.shake:
		fx._hit_stop(layer, 0.0, 0.08, float(p["stop"]))
	if fx.flashes:
		if int(p["chips"]) > 0:
			_chips(fx, layer, foot, int(p["chips"]), tint, int(t), side)
		if p["wave"] and Painted.quality == "off":   # else its element's ring opens there (card_entrance.gd)
			_wave(fx, layer, Vector2(r.get_center().x, foot.y), r.size.x * (1.6 + 0.5 * int(t)), tint)
		if int(t) >= 3:
			_flash(fx, layer, 0.06)   # a wink: its element's own light does the rest (card_entrance.gd)
		if champion:
			# behind the card, in its own slot: the light must not cover the champion
			fx._rays(layer, r.get_center(), r.size.x * 2.4, 0.0, 0.45, w.get_parent() if w.get_parent() is Control else null)
	var jolt = float(p["jolt"])
	if jolt > 0.0 and fx.shake:
		for n in neighbours:
			if not is_instance_valid(n) or n == w:
				continue
			var away = 1.0 if n.get_global_rect().get_center().x > r.get_center().x else -1.0
			var near = clamp(1.0 - abs(n.get_global_rect().get_center().x - r.get_center().x) / 600.0, 0.3, 1.0)
			n.pivot_offset = Vector2(n.size.x / 2, n.size.y if side == 0 else 0.0)
			var nt = fx._tween(n)
			nt.tween_property(n, "rotation_degrees", jolt * away * near, 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			nt.tween_property(n, "rotation_degrees", -jolt * away * near * 0.4, 0.1)
			nt.tween_property(n, "rotation_degrees", 0.0, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# The table darkens a little while a big card hangs (it lifts as the card lands).
static func _dim(fx, layer, at, length, amount):
	var d = ColorRect.new()
	d.color = Color(0.0, 0.0, 0.03, 1.0)
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d.set_anchors_preset(Control.PRESET_FULL_RECT)
	d.modulate.a = 0.0
	d.z_index = -1
	layer.add_child(d)
	layer.move_child(d, 0)
	var tw = fx._tween(d)
	tw.tween_interval(at)
	tw.tween_property(d, "modulate:a", amount, length * 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_interval(length * 0.4)
	tw.tween_property(d, "modulate:a", 0.0, 0.3)
	tw.tween_callback(d.queue_free)

# A white flash over the whole table for the biggest landings.
static func _flash(fx, layer, amount):
	var d = ColorRect.new()
	d.color = Color(1.0, 0.97, 0.9, 1.0)
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d.set_anchors_preset(Control.PRESET_FULL_RECT)
	d.modulate.a = amount
	layer.add_child(d)
	var tw = fx._tween(d)
	tw.tween_property(d, "modulate:a", 0.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(d.queue_free)

static func _chips(fx, layer, at_pos, n, tint, t, side):
	var c = Chips.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size = Vector2(4, 4)
	c.position = at_pos - layer.get_global_rect().position
	c.tint = tint
	c.count = n
	c.reach = 70.0 + 26.0 * t
	c.up = -1.0 if side == 0 else 1.0
	c.seed_from(hash(at_pos))
	layer.add_child(c)
	var tw = fx._tween(c)
	tw.tween_property(c, "k", 1.0, 0.55 + 0.08 * t)
	tw.tween_callback(c.queue_free)

static func _wave(fx, layer, at_pos, reach, tint):
	var wv = Wave.new()
	wv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wv.size = Vector2(4, 4)
	wv.position = at_pos - layer.get_global_rect().position
	wv.reach = reach
	wv.tint = tint
	layer.add_child(wv)
	var tw = fx._tween(wv)
	tw.tween_property(wv, "k", 1.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(wv.queue_free)

# Stone chips and sparks flung out from the impact, falling back under gravity and fading.
class Chips extends Control:
	var tint = Color.WHITE
	var count = 8
	var reach = 80.0
	var up = -1.0
	var parts = []
	var k = 0.0:
		set(v):
			k = v
			queue_redraw()

	func seed_from(h):
		var rng = RandomNumberGenerator.new()
		rng.seed = h
		parts = []
		for i in range(count):
			var a = lerp(-PI * 0.95, -PI * 0.05, rng.randf())   # a fan pointing away from the table edge
			parts.append({"v": Vector2(cos(a), sin(a) * up * -1.0) * rng.randf_range(0.5, 1.0), "s": rng.randf_range(2.5, 6.0),
				"spin": rng.randf_range(-6.0, 6.0), "stone": rng.randf() < 0.6})

	func _draw():
		var fade = 1.0 - k
		for p in parts:
			var d = p["v"] * reach * k + Vector2(0, -up * 90.0 * k * k)   # thrown out, then falling back
			var s = p["s"] * (1.0 - 0.4 * k)
			var rot = p["spin"] * k
			var col = Color(0.86, 0.8, 0.7, fade) if p["stone"] else Color(tint.lightened(0.45), fade)
			var pts = PackedVector2Array()
			for j in range(3):
				var a = rot + TAU * j / 3.0
				pts.append(d + Vector2(cos(a), sin(a)) * s)
			draw_colored_polygon(pts, col)

# A flat ring of force running out along the table from under the card.
class Wave extends Control:
	var reach = 200.0
	var tint = Color.WHITE
	var k = 0.0:
		set(v):
			k = v
			queue_redraw()

	func _draw():
		var r = reach * (0.2 + 0.8 * k)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.26))
		draw_arc(Vector2.ZERO, r, 0, TAU, 48, Color(tint, 0.55 * (1.0 - k)), 6.0 * (1.0 - k) + 1.5, true)
		draw_arc(Vector2.ZERO, r * 0.82, 0, TAU, 48, Color(1, 1, 1, 0.25 * (1.0 - k)), 2.0, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# A soft shadow under a card that is lifted off the table: the higher (height 0..1), the further it falls below
# the card, the bigger, softer and fainter it is. Drawn behind its card (show_behind_parent).
class Shadow extends Control:
	var height = 0.0:
		set(v):
			height = v
			queue_redraw()
	var _box = null
	var lean = 0.0:    # -1..1: a tilted card throws its shadow a little to one side
		set(v):
			lean = v
			queue_redraw()

	func _draw():
		var off = Vector2(6.0 + 10.0 * lean, 10.0) + Vector2(18.0, 34.0) * height
		var spread = 4.0 + 18.0 * height
		var alpha = 0.5 - 0.28 * height
		var base = Rect2(Vector2.ZERO, size)
		if _box == null:
			_box = StyleBoxFlat.new()   # one box, recoloured per layer (no allocations while it animates)
		for i in range(5):
			var g = spread * (1.0 - i / 5.0)
			var r = base.grow(g)
			r.position += off
			_box.bg_color = Color(0, 0, 0, alpha / 5.0)
			_box.set_corner_radius_all(int(10 + g))
			draw_style_box(_box, r)
