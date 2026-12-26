extends RefCounted
# The bigger battle moments layered on top of battle_fx.gd ("juice"):
#   plan side (pure data, tested): extra(before, after, events, full, out, timing) adds steps to a BattleFx plan:
#     buff/debuff (stat changes), keyword (keywords gained), status (stunned, frostbitten, silenced),
#     bolt (a spell flying from its card to its target), callout (DOUBLE KILL...), combo (cards played this round),
#     finisher (the blow that ends the battle: slow motion, the loser's Nexus shatters) and flawless (won with no
#     Nexus damage taken). danger() says how hard the low-Nexus heartbeat beats.
#   play side (only inside the scene tree): small Controls that draw themselves (no textures, no shaders, no
#     particles nodes), each one tween and freed when done, so phones stay smooth.
# BattleFx.play sets speed/shake/flashes here before it runs a plan (they follow the settings).

const KILL_WORDS = {2: "DOUBLE KILL", 3: "TRIPLE KILL"}   # 4 or more: RAMPAGE
const DANGER_AT = 5         # your Nexus at or below this (or a quarter of its maximum, if more) beats red
const SWIFT_ROUND = 3       # a win by this round is a SWIFT VICTORY feat
const COMBO_MIN = 2         # cards played in a round before the combo counter shows
const SLOW_SCALE = 0.3      # how slow time runs during the finishing blow
const SLOW_SECONDS = 0.7    # for this long (real seconds)
const BOLT_TIME = 0.2       # a spell bolt's flight
const BOLT_COLOURS = {"hurt": Color(1.0, 0.5, 0.2), "heal": Color(0.45, 1.0, 0.55), "buff": Color(1.0, 0.85, 0.35),
	"curse": Color(0.78, 0.45, 1.0), "frost": Color(0.55, 0.85, 1.0), "stun": Color(1.0, 0.95, 0.45), "magic": Color(0.6, 0.75, 1.0)}
const STATUS_TEXT = {"frostbite": ["FROSTBITTEN", Color(0.6, 0.88, 1.0)], "stun": ["STUNNED", Color(1.0, 0.92, 0.4)],
	"silence": ["SILENCED", Color(0.78, 0.8, 0.88)]}
# Focus marks (battle_fx.focus_steps): the frame round a unit an effect is about to land on, by what it does.
const FOCUS_COLOURS = {"hurt": Color(1.0, 0.42, 0.3), "heal": Color(0.45, 1.0, 0.55), "buff": Color(1.0, 0.84, 0.35),
	"curse": Color(0.8, 0.5, 1.0), "frost": Color(0.55, 0.85, 1.0), "stun": Color(1.0, 0.95, 0.45), "magic": Color(0.6, 0.78, 1.0),
	"source": Color(1.0, 0.92, 0.6)}
const UITheme = preload("res://src/ui/ui_theme.gd")
const Weight = preload("res://src/ui/card_weight.gd")
const Blows = preload("res://src/ui/blow_weight.gd")
const RegionIcon = preload("res://src/ui/region_icon.gd")
const Painted = preload("res://src/ui/vfx/painted_fx.gd")
const Drama = preload("res://src/ui/drama/drama.gd")

static var speed = 1.0
static var shake = true
static var flashes = true

# ---------- plan side ----------

static func kill_word(n) -> String:
	if n < 2:
		return ""
	return KILL_WORDS.get(n, "RAMPAGE")

# 0 while your Nexus is safe; 0.35 to 1 as it nears zero (how strong the red heartbeat at the screen edges is).
static func danger(nexus, max_nexus) -> float:
	var limit = max(DANGER_AT, int(ceil(float(max_nexus) * 0.25)))
	if nexus <= 0 or nexus > limit:
		return 0.0
	return clamp(1.0 - float(nexus - 1) / float(limit), 0.35, 1.0)

# "+2|+1", "-1|+0": a stat change as a chip.
static func stat_text(dp, dh) -> String:
	return "%s%d|%s%d" % ["+" if dp >= 0 else "-", abs(dp), "+" if dh >= 0 else "-", abs(dh)]

# Adds the extra steps to `out` (a BattleFx plan being built). timing: {after_cast, struck, strikes}.
static func extra(before, after, events, full, out, timing):
	var after_cast = float(timing.get("after_cast", 0.0))
	var struck = float(timing.get("struck", 0.0)) if int(timing.get("strikes", 0)) > 0 else 0.0
	var land = max(after_cast, struck)
	var levelled = {}
	var deaths = {}
	for st in out:
		if st["anim"] == "level_up":
			levelled[st["uid"]] = true
		elif st["anim"] == "death" and not st.has("how"):   # recalled or captured units did not die
			deaths[st["uid"]] = float(st["at"])
	# stat changes, keywords and statuses on units that were already there
	for uid in after["units"]:
		if not before["units"].has(uid) or levelled.has(uid):
			continue
		var was = before["units"][uid]
		var now = after["units"][uid]
		if not was.has("max") or not now.has("max"):
			continue
		var new_status = []
		for st in now.get("status", []):
			if not was.get("status", []).has(st):
				new_status.append(st)
		var dp = int(now["power"]) - int(was["power"])
		var dh = int(now["max"]) - int(was["max"])
		if new_status.has("frostbite") or was.get("status", []).has("frostbite") != now.get("status", []).has("frostbite"):
			dp = 0   # Frostbite sets Power to 0 (or gives it back): its own pop says so
		if dp != 0 or dh != 0:
			var up = dp + dh >= 0 and min(dp, dh) >= 0
			out.append({"anim": "buff" if up or (dp + dh > 0) else "debuff", "at": land, "uid": uid, "power": dp, "health": dh,
				"text": stat_text(dp, dh), "rise": full})
		var gained = []
		for kw in now.get("kw", []):
			if not was.get("kw", []).has(kw):
				gained.append(kw)
		if not gained.is_empty():
			out.append({"anim": "keyword", "at": land + 0.05, "uid": uid, "ids": gained.slice(0, 2), "punch": full})
		for st in new_status:
			if STATUS_TEXT.has(st):
				out.append({"anim": "status", "at": land, "uid": uid, "what": st})
	# spells fly from their card to their target (full effects)
	if full:
		var casts = out.filter(func(s): return s["anim"] == "cast")
		var k = 0
		for e in events:
			if e.get("t") != "cast":
				continue
			var cast_at = float(casts[k]["at"]) if k < casts.size() else 0.0
			k += 1
			var t = e.get("target", -1)
			if typeof(t) != TYPE_INT or t < 0:
				continue
			var unit = after["units"].get(t, before["units"].get(t, {}))
			if unit.is_empty():
				continue
			out.append({"anim": "bolt", "at": cast_at + max(0.12, after_cast - BOLT_TIME), "uid": t, "side": int(e.get("p", 0)),
				"kind": bolt_kind(out, t), "card": str(e.get("card", ""))})
	# several enemies falling in one move: a callout
	var fallen = 0
	var last = 0.0
	for uid in before["units"]:
		if before["units"][uid]["side"] == 1 and deaths.has(uid):
			fallen += 1
			last = max(last, deaths[uid])
	if fallen >= 2:
		out.append({"anim": "callout", "at": last + 0.15, "text": kill_word(fallen), "n": fallen, "punch": full})
	# your cards played this round: a combo counter from the second one on
	if int(after.get("round", 0)) == int(before.get("round", 0)) and int(after.get("played", 0)) > int(before.get("played", 0)) \
			and int(after.get("played", 0)) >= COMBO_MIN:
		out.append({"anim": "combo", "at": 0.05, "n": int(after["played"]), "punch": full})
	# the blow that ends the battle
	if after.get("over", false) and not before.get("over", false) and int(after.get("winner", -1)) in [0, 1]:
		var winner = int(after["winner"])
		var loser = 1 - winner
		# as the last blow on the loser's Nexus lands (or once everything else has, for other kinds of win)
		var at = -1.0
		for st in out:
			if st["anim"] == "nexus_hit" and st["side"] == loser:
				at = max(at, float(st["at"]))
		if at < 0.0:
			at = land
		var flawless = winner == 0 and int(after.get("lost", [0, 0])[0]) == 0 and int(after["nexus"][0]) > 1   # (a last stand holds at 1)
		out.append({"anim": "finisher", "at": at, "loser": loser, "win": winner == 0, "slow": full, "flawless": flawless})
		if flawless:
			out.append({"anim": "flawless", "at": at + 0.9, "punch": full})
		# a stomp won early gets its own feat (game feel round 7, from the engagement thread: many late plain fights
		# end by round 3 and the quick win had no payoff of its own)
		if winner == 0 and int(after.get("round", 99)) <= SWIFT_ROUND:
			out.append({"anim": "swift", "at": at + (1.3 if flawless else 0.9), "round": int(after["round"]), "punch": full})

# What a spell did to its target, for the bolt's colour.
static func bolt_kind(steps, uid) -> String:
	var kind = "magic"
	for st in steps:
		if st.get("uid", -2) != uid:
			continue
		match st["anim"]:
			"hit", "death":
				return "hurt"
			"heal":
				kind = "heal" if kind == "magic" else kind
			"buff":
				kind = "buff" if kind in ["magic", "heal"] else kind
			"debuff":
				kind = "curse"
			"status":
				kind = "frost" if st["what"] == "frostbite" else ("stun" if st["what"] == "stun" else "curse")
	return kind

static func duration_of(anim) -> float:
	return {"finisher": 1.7 + (Drama.BLOW_LANDS if Drama.on() else 0.0), "flawless": 1.4, "swift": 1.4, "callout": 1.1, "combo": 0.9, "keyword": 1.0, "bolt": 0.5, "zap": 0.5, "tag": 1.1, "pile": 1.4,
		"lift": 0.95, "great_mark": 0.6, "hand_buff": 1.1, "everywhere": 1.3, "ultimate": 1.3, "ult_ready": 0.6, "team_ready": 1.0, "chain": 1.0, "part_hit": 0.5, "part_break": 1.2, "giant_topple": 1.0, "monster_come": 1.2, "monster_act": 0.9, "monster_hit": 0.5, "monster_slain": 1.7, "guard": 0.4, "guard_break": 1.4, "guard_back": 0.5, "land_note": 1.2, "ground": 0.8, "ground_burn": 0.55, "ground_crack": 0.6,
		"mission_step": 0.4, "mission_hit": 0.5, "mission_won": 1.5, "mission_lost": 1.6, "mission_wave": 1.1, "mission_beast": 1.2,
		"boss_fall": 4.4, "stand_holds": 0.8, "last_stand": 2.0}.get(anim, 0.5)

# ---------- play side ----------

static func _tw(node) -> Tween:
	var t = node.create_tween()
	t.set_speed_scale(clamp(speed, 0.25, 8.0))
	return t

static func _local(layer, global_pos) -> Vector2:
	return global_pos - layer.get_global_rect().position

# A light streak behind an attacker as it lunges (the line it charges along).
static func streak(layer, from, to, at, color):
	var s = Streak.new()
	s.a = _local(layer, from)
	s.b = _local(layer, from.lerp(to, 0.8))
	s.color = color
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.modulate.a = 0.0
	layer.add_child(s)
	var t = _tw(s)
	t.tween_interval(at)
	t.tween_property(s, "modulate:a", 1.0, 0.04)
	t.tween_property(s, "grow", 1.0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(s, "modulate:a", 0.0, 0.25)
	t.tween_callback(s.queue_free)

class Streak extends Control:
	var a = Vector2.ZERO
	var b = Vector2.ZERO
	var color = Color.WHITE
	var grow = 0.0:
		set(v):
			grow = v
			queue_redraw()

	func _draw():
		var end = a.lerp(b, max(0.05, grow))
		var dir = end - a
		if dir.length() < 2.0:
			return
		var n = dir.normalized().orthogonal()
		# a tapering wedge of light, bright at the head, with a white core
		for i in range(3):
			var w = [10.0, 5.0, 2.0][i]
			var c = [Color(color, 0.18), Color(color, 0.45), Color(1, 1, 1, 0.85)][i]
			draw_colored_polygon(PackedVector2Array([a, end + n * w, end - n * w]), c)
		draw_circle(end, 5.0, Color(1, 1, 1, 0.8))

# A spell flying from its card in the middle of the table to its target, bursting where it lands.
# spark: a damaging bolt bursts into sparks where it hits (ability damage; the hit's own flash follows it).
static func bolt(layer, from, to, at, color, flight = BOLT_TIME, spark = false):
	var b = Bolt.new()
	b.a = _local(layer, from)
	b.b = _local(layer, to)
	b.color = color
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.modulate.a = 0.0
	layer.add_child(b)
	var t = _tw(b)
	t.tween_interval(at)
	t.tween_property(b, "modulate:a", 1.0, 0.03)
	t.tween_property(b, "t", 1.0, flight).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_property(b, "modulate:a", 0.0, 0.08)
	t.tween_callback(b.queue_free)
	ring(layer, to, color, at + flight, 1.1)
	if spark:
		clash(layer, to, at + flight, int(to.x * 31.0 + to.y))

# A Volley's Spectral Blade: a sword of light that flies point first from its card into its target in `flight`
# seconds, leaves a fading wake, and cuts a bright slash where it lands. One self-drawing Control and one ring.
static func blade(layer, from, to, at, flight, color):
	var b = Blade.new()
	b.a = _local(layer, from)
	b.b = _local(layer, to)
	b.color = color
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.modulate.a = 0.0
	layer.add_child(b)
	var t = _tw(b)
	t.tween_interval(at)
	t.tween_property(b, "modulate:a", 1.0, 0.02)
	t.tween_property(b, "t", 1.0, flight).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(b, "cut", 1.0, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(b, "modulate:a", 0.0, 0.22)
	t.tween_callback(b.queue_free)
	ring(layer, to, color, at + flight, 0.9)

class Blade extends Control:
	var a = Vector2.ZERO
	var b = Vector2.ZERO
	var color = Color.WHITE
	var t = 0.0:
		set(v):
			t = v
			queue_redraw()
	var cut = 0.0:      # the slash where it lands, opening once the blade arrives
		set(v):
			cut = v
			queue_redraw()

	func _draw():
		var dir = b - a
		if dir.length() < 2.0:
			return
		var d = dir.normalized()
		var n = d.orthogonal()
		var head = a.lerp(b, t)
		# the wake: a tapering wedge of light from where it was launched to the blade's hilt
		var tail = a.lerp(head, 0.35)
		draw_colored_polygon(PackedVector2Array([tail, head - d * 30.0 + n * 10.0, head - d * 30.0 - n * 10.0]), Color(color, 0.3))
		draw_colored_polygon(PackedVector2Array([a.lerp(head, 0.7), head - d * 30.0 + n * 3.5, head - d * 30.0 - n * 3.5]), Color(1, 1, 1, 0.5))
		if cut < 1.0:
			# the sword: a glowing blade (point first), a crossguard and a short grip
			var tip = head + d * 40.0
			var base = head - d * 26.0
			draw_colored_polygon(PackedVector2Array([tip, base + n * 15.0, base - n * 15.0]), Color(color, 0.35))
			draw_colored_polygon(PackedVector2Array([tip, base + n * 7.0, base - n * 7.0]), Color(color.lightened(0.35), 0.95))
			draw_line(base + d * 2.0, tip - d * 4.0, Color(1, 1, 1, 0.95), 2.2)
			draw_line(base + n * 14.0, base - n * 14.0, Color(color.lightened(0.5), 0.95), 4.0)
			draw_line(base, base - d * 13.0, Color(color.darkened(0.2), 0.95), 4.0)
		if cut > 0.0:
			# two crossing cuts of light at the target, growing from the middle
			for k in [-1.0, 1.0]:
				var arm = (d + n * 0.85 * k).normalized() * 48.0 * cut
				draw_line(b - arm, b + arm, Color(color, 0.5), 9.0)
				draw_line(b - arm, b + arm, Color(1, 1, 1, 0.95), 3.0)

class Bolt extends Control:
	var a = Vector2.ZERO
	var b = Vector2.ZERO
	var color = Color.WHITE
	var t = 0.0:
		set(v):
			t = v
			queue_redraw()

	func _at(k):
		# a gentle arc: the control point sits off the straight line
		var mid = (a + b) / 2.0 + (b - a).orthogonal().normalized() * min(90.0, (b - a).length() * 0.25)
		return a.lerp(mid, k).lerp(mid.lerp(b, k), k)

	func _draw():
		# a comet: a tapering streak along the arc behind a bright head, so a quick flight still reads as a line
		var head = _at(t)
		var tail = 0.3
		var steps = 14
		var prev = _at(max(0.0, t - tail))
		for i in range(1, steps + 1):
			var p = _at(max(0.0, t - tail + tail * float(i) / steps))
			var f = float(i) / steps
			if p.distance_to(prev) > 0.5:
				draw_line(prev, p, Color(color, 0.16 * f), 6.0 + 18.0 * f, true)
				draw_line(prev, p, Color(color.lightened(0.35), 0.3 + 0.6 * f), 2.0 + 6.0 * f, true)
			prev = p
		draw_circle(head, 20.0, Color(color, 0.2))
		draw_circle(head, 12.0, Color(color, 0.5))
		draw_circle(head, 7.5, Color(color.lightened(0.5), 0.95))
		draw_circle(head, 3.5, Color(1, 1, 1, 1.0))

# A unit about to be affected: a glowing frame that follows the card (through lunges, shakes and the slide to its new
# place), pulses while it is up, with a small arrow above it pointing down at it (not for a source, which only glows).
static func focus(layer, w, color, at, hold, source = false):
	var f = FocusMark.new()
	f.target = w
	f.color = color
	f.arrow = not source
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.modulate.a = 0.0
	f.z_index = 6
	layer.add_child(f)
	f.follow()
	var t = _tw(f)
	t.tween_interval(at)
	t.tween_property(f, "modulate:a", 1.0, 0.1)
	t.tween_interval(max(0.1, hold - 0.32))
	t.tween_property(f, "modulate:a", 0.0, 0.22)
	t.tween_callback(f.queue_free)

class FocusMark extends Control:
	var target = null
	var color = Color.WHITE
	var arrow = true
	var _t = 0.0
	const PAD = 7.0

	func follow():
		if is_instance_valid(target) and target.is_inside_tree() and is_inside_tree():
			var r = target.get_global_rect()
			var parent_pos = get_parent().get_global_rect().position if get_parent() is Control else Vector2.ZERO
			position = r.position - parent_pos - Vector2(PAD, PAD + (22.0 if arrow else 0.0))
			size = r.size + Vector2(PAD * 2, PAD * 2 + (22.0 if arrow else 0.0))
			pivot_offset = size / 2

	func _process(delta):
		if not is_instance_valid(target):
			queue_free()
			return
		_t += delta
		follow()
		queue_redraw()

	func _draw():
		var top = 22.0 if arrow else 0.0
		var r = Rect2(Vector2(0, top), size - Vector2(0, top))
		var pulse = 0.5 + 0.5 * sin(_t * 9.0)
		# soft glow (three widening frames), then a crisp frame
		for i in range(3):
			var g = r.grow(2.0 + i * 3.0 + pulse * 2.0)
			draw_rect(g, Color(color, 0.16 - i * 0.04), false, 3.0)
		draw_rect(r, Color(color, 0.75 + 0.25 * pulse), false, 3.0)
		if arrow:
			var cx = size.x / 2
			var bob = pulse * 4.0
			draw_colored_polygon(PackedVector2Array([Vector2(cx - 11, bob), Vector2(cx + 11, bob), Vector2(cx, 15 + bob)]), Color(color, 0.95))
			draw_polyline(PackedVector2Array([Vector2(cx - 11, bob), Vector2(cx + 11, bob), Vector2(cx, 15 + bob), Vector2(cx - 11, bob)]), Color(0, 0, 0, 0.6), 1.5, true)

# A thin expanding ring (where a bolt lands, where a status takes hold).
static func ring(layer, at_pos, color, at, mul = 1.0):
	var r = Ring.new()
	r.color = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size = Vector2(110, 110) * mul
	r.position = _local(layer, at_pos) - r.size / 2
	r.modulate.a = 0.0
	layer.add_child(r)
	var t = _tw(r)
	t.tween_interval(at)
	t.tween_property(r, "modulate:a", 1.0, 0.03)
	t.set_parallel(true)
	t.tween_property(r, "grow", 1.0, 0.32).set_delay(0.03).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(r, "modulate:a", 0.0, 0.32).set_delay(0.03)
	t.chain().tween_callback(r.queue_free)

class Ring extends Control:
	var color = Color.WHITE
	var grow = 0.0:
		set(v):
			grow = v
			queue_redraw()

	func _draw():
		var c = size / 2
		draw_arc(c, size.x * (0.12 + 0.36 * grow), 0, TAU, 36, Color(color, 0.85), 2.0 + 4.0 * (1.0 - grow), true)
		draw_circle(c, size.x * 0.3 * (1.0 - grow), Color(color, 0.22))

# Sparks where an attacker and its blocker meet.
static func clash(layer, at_pos, at, seed_value):
	if not flashes:
		return
	var s = Sparks.new()
	s.seed_value = seed_value
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.size = Vector2(180, 180)
	s.position = _local(layer, at_pos) - s.size / 2
	s.modulate.a = 0.0
	layer.add_child(s)
	var t = _tw(s)
	t.tween_interval(at)
	t.tween_property(s, "modulate:a", 1.0, 0.02)
	t.tween_property(s, "t", 1.0, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_callback(s.queue_free)

class Sparks extends Control:
	var seed_value = 0
	var t = 0.0:
		set(v):
			t = v
			queue_redraw()

	func _draw():
		var c = size / 2
		var rng = RandomNumberGenerator.new()
		rng.seed = int(seed_value) * 7919 + 13
		# a four-pointed star flash that shrinks away
		var star = 34.0 * (1.0 - t)
		if star > 1.0:
			for d in [Vector2(1, 0), Vector2(0, 1)]:
				draw_colored_polygon(PackedVector2Array([c - d * star * 1.6, c + d.orthogonal() * star * 0.18, c + d * star * 1.6, c - d.orthogonal() * star * 0.18]),
					Color(1.0, 0.97, 0.85, 0.9 * (1.0 - t)))
			draw_circle(c, star * 0.4, Color(1, 0.9, 0.6, 0.6 * (1.0 - t)))
		for i in range(14):
			var ang = rng.randf() * TAU
			var spd = rng.randf_range(40.0, 85.0)
			var d = Vector2(cos(ang), sin(ang))
			var p0 = c + d * spd * t
			var p1 = c + d * spd * max(0.0, t - 0.18)
			draw_line(p1, p0 + Vector2(0, 10.0 * t * t), Color(1.0, 0.75 + 0.2 * rng.randf(), 0.35, 1.0 - t), 2.0, true)

# A dying unit breaks into shards and embers (full effects).
static func shatter(layer, rect, color, at, seed_value, mul = 1.0):
	var s = Shards.new()
	s.seed_value = seed_value
	s.color = color
	s.mul = mul
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.size = rect.size * 2.2
	s.position = _local(layer, rect.get_center()) - s.size / 2
	s.modulate.a = 0.0
	layer.add_child(s)
	var t = _tw(s)
	t.tween_interval(at)
	t.tween_property(s, "modulate:a", 1.0, 0.02)
	t.tween_property(s, "t", 1.0, 0.75 * clamp(mul, 1.0, 1.6)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_callback(s.queue_free)

class Shards extends Control:
	var seed_value = 0
	var color = Color.WHITE
	var mul = 1.0
	var t = 0.0:
		set(v):
			t = v
			queue_redraw()

	func _draw():
		var c = size / 2
		var rng = RandomNumberGenerator.new()
		rng.seed = int(seed_value) * 104729 + 7
		var fade = 1.0 - t
		var half = size / 4.4
		# shards of the card: thin dark slivers with a lit edge, flung out and falling
		for i in range(int(10 * mul)):
			var start = c + Vector2(rng.randf_range(-half.x, half.x), rng.randf_range(-half.y, half.y))
			var vel = (start - c).normalized() * rng.randf_range(60.0, 140.0) * mul + Vector2(0, -rng.randf_range(10.0, 50.0))
			var p = start + vel * t + Vector2(0, 160.0 * t * t)
			var rot = rng.randf_range(-6.0, 6.0) * t + rng.randf() * TAU
			var r = rng.randf_range(6.0, 14.0) * mul
			var pts = PackedVector2Array()
			for k in range(3):
				var a = rot + k * TAU / 3.0 + rng.randf_range(-0.4, 0.4)
				pts.append(p + Vector2(cos(a), sin(a)) * r * (1.0 if k != 1 else 0.45))
			draw_colored_polygon(pts, Color(0.1, 0.11, 0.16, 0.9 * fade))
			pts.append(pts[0])
			draw_polyline(pts, Color(color, 0.9 * fade), 1.5, true)
		# embers rising
		for i in range(int(14 * mul)):
			var p = c + Vector2(rng.randf_range(-half.x, half.x), rng.randf_range(-half.y, half.y) * 0.6)
			p += Vector2(rng.randf_range(-20.0, 20.0) * t, -rng.randf_range(30.0, 90.0) * t)
			draw_circle(p, rng.randf_range(1.5, 3.2) * (1.0 - t * 0.5), Color(color.lightened(0.35), fade * rng.randf_range(0.5, 1.0)))

# A stat change: chevrons rising (buff) or sinking (debuff) through the unit.
static func rise(w, color, at, up):
	var r = Rise.new()
	r.color = color
	r.up = up
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size = w.size
	r.modulate.a = 0.0
	w.add_child(r)
	var t = _tw(r)
	t.tween_interval(at)
	t.tween_property(r, "modulate:a", 1.0, 0.05)
	t.tween_property(r, "t", 1.0, 0.6)
	t.tween_callback(r.queue_free)

class Rise extends Control:
	var color = Color.WHITE
	var up = true
	var t = 0.0:
		set(v):
			t = v
			queue_redraw()

	func _draw():
		var fade = sin(t * PI)
		draw_rect(Rect2(Vector2.ZERO, size), Color(color, 0.16 * fade))
		for i in range(3):
			var k = fmod(t * 1.4 + i / 3.0, 1.0)
			var y = size.y * (1.0 - k) if up else size.y * k
			var x = size.x / 2
			var d = -10.0 if up else 10.0
			draw_polyline(PackedVector2Array([Vector2(x - 16, y - d * 0.0), Vector2(x, y + d), Vector2(x + 16, y)]), Color(color, 0.9 * fade), 3.0, true)

# A keyword (or status) just gained: its icon and name pop above the unit.
static func tag(layer, w, text, icon, color, at, punch, slot = 0):
	_tag(layer, w, text, icon, color, at, punch, slot)

static func _tag(layer, w, text, icon, color, at, punch, slot = 0, fs = 14, hold = 0.55) -> Control:
	var p = Tag.new()
	p.fs = fs
	p.text = text
	p.icon = icon
	p.color = color
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size = Vector2(max(110.0 if fs <= 14 else 0.0, 26.0 + 9.5 * fs / 14.0 * text.length() + (24.0 if icon != null else 0.0)), 30.0 * fs / 14.0)
	var top = w if w is Rect2 else w.get_global_rect()   # a widget, or where a unit that has gone stood
	p.position = _local(layer, Vector2(top.get_center().x, top.position.y + 6 + slot * 32)) - Vector2(p.size.x / 2, 0)
	p.pivot_offset = p.size / 2
	p.modulate.a = 0.0
	layer.add_child(p)
	var t = _tw(p)
	t.tween_interval(at + slot * 0.12)
	t.set_parallel(true)
	t.chain().tween_property(p, "modulate:a", 1.0, 0.1)
	if punch:
		p.scale = Vector2(1.6, 1.6)
		t.tween_property(p, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.chain().tween_interval(hold)
	t.chain().tween_property(p, "modulate:a", 0.0, 0.35)
	t.tween_property(p, "position:y", p.position.y - (24 if punch else 0), 0.35)
	t.chain().tween_callback(p.queue_free)
	return p

# A unit's Power or Health changed (Thomas, 2026-12-08: the new stats were lost under the effects' light; then "make
# the stat buff tied to the theme"): a plate in the game's own look over the middle of the unit (its badges stay
# clear), drawn above every painted layer and sigil (STAT_Z): the region crest of the card that gave it, then the
# Power diamond and Health hexagon of the board badges with what each gained, framed in that region's colour. The
# badges that changed swell and glow with a ring in that colour as their new number shows.
const STAT_Z = 9
const STAT_HOLD = 0.6
# How long a stat plate reads at full strength after its step starts (BattleFx stat_burst at +0.18, 0.6 to land and
# shine, then STAT_HOLD). The plan counts it (game feel round 19: plans counted 0.5 s, so the plate was still up at
# full strength when the next move redrew, and that redraw cut it in 8 of 70 redraws, 0.6 s past the plan).
const STAT_LEAD = 0.18
const STAT_SHOWN = STAT_LEAD + 0.6 + STAT_HOLD
const STAT_DOWN = Color(0.85, 0.55, 1.0)
# emblem: the painting of the champion the buff comes from, on the plate in place of the region's crest.
static func stat_burst(layer, w, dp, dh, at, up, region = "", emblem = "", mark_col = Color.WHITE):
	var accent = RegionIcon.colour(region) if region != "" else UITheme.GOLD
	if not up:
		accent = STAT_DOWN
	elif emblem != "":
		accent = mark_col
	var box = w.get_global_rect()
	var plate = stat_plate(dp, dh, region if region != "" or emblem == "" else "Neutral", accent)
	if emblem != "":
		plate.emblem = true
		var pic = TextureRect.new()
		pic.texture = Painted.texture(emblem)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.material = _light()   # painted on black: only its light shows
		var side = StatPlate.H * 1.35
		pic.size = Vector2(side, side)
		pic.position = Vector2(10.0 + StatPlate.H * 0.31, StatPlate.H / 2.0) - pic.size / 2.0
		plate.add_child(pic)
	plate.position = _local(layer, box.get_center()) - plate.size / 2
	plate.pivot_offset = plate.size / 2
	plate.modulate.a = 0.0
	plate.z_index = STAT_Z
	layer.add_child(plate)
	var t = _tw(plate)
	t.tween_interval(at)
	t.set_parallel(true)
	t.chain().tween_property(plate, "modulate:a", 1.0, 0.1)
	plate.scale = Vector2(1.6, 1.6)
	t.tween_property(plate, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(plate, "shine", 1.0, 0.5).set_delay(0.1)
	t.chain().tween_interval(STAT_HOLD)
	t.chain().tween_property(plate, "modulate:a", 0.0, 0.35)
	t.tween_property(plate, "position:y", plate.position.y - 22, 0.35)
	t.chain().tween_callback(plate.queue_free)
	if not w.has_method("stat_spots"):
		return
	var spots = w.stat_spots()
	var xf = w.get_global_transform()
	var r = float(spots.get("r", 12.0)) * xf.get_scale().x
	var pop = Vector2(1.0 if dp != 0 else 0.0, 1.0 if dh != 0 else 0.0)
	for part in [["power", dp], ["health", dh]]:
		if int(part[1]) == 0:
			continue
		ring(layer, xf * spots[part[0]], accent.lightened(0.2), at + 0.1, max(0.35, r * 3.2 / 110.0))
		layer.get_child(layer.get_child_count() - 1).z_index = STAT_Z
	if "buff_pop" in w and up:
		w.buff_tint = accent.lightened(0.15) if region != "" else Color(0.5, 1.0, 0.55)
		var tw = _tw(w)
		tw.tween_interval(at + 0.1)
		tw.tween_property(w, "buff_pop", pop, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(STAT_HOLD)
		tw.tween_property(w, "buff_pop", Vector2.ZERO, 0.4)

static var _light_mat = null
static func _light() -> CanvasItemMaterial:
	if _light_mat == null:
		_light_mat = CanvasItemMaterial.new()
		_light_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _light_mat

# The plate itself, sized to what it shows (tested without a layer).
static func stat_plate(dp, dh, region, accent) -> Control:
	var p = StatPlate.new()
	p.region = region
	p.accent = accent
	for part in [["power", int(dp)], ["health", int(dh)]]:
		if part[1] != 0:
			p.parts.append(part)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size = Vector2(p.width(), StatPlate.H)
	return p

class StatPlate extends Control:
	const UITheme = preload("res://src/ui/ui_theme.gd")
	const RegionIcon = preload("res://src/ui/region_icon.gd")
	const H = 34.0
	const FS = 20
	const UP = Color(0.55, 1.0, 0.6)
	const DOWN = Color(0.85, 0.55, 1.0)
	var parts = []         # [["power", 2], ["health", 1]]: only the stats that changed
	var region = ""
	var emblem = false     # a champion's emblem stands where the crest would
	var accent = Color.WHITE
	var shine = 0.0:       # 0..1 a light passing over the plate once it has landed
		set(v):
			shine = v
			queue_redraw()

	func _font():
		var f = UITheme.display(800, 1)
		return f if f != null else ThemeDB.fallback_font

	func label(n) -> String:
		return ("+%d" if n > 0 else "%d") % n

	func width() -> float:
		var x = 10.0 + (H * 0.62 + 6.0 if region != "" else 0.0)
		for part in parts:
			x += H * 0.66 + 4.0 + _font().get_string_size(label(part[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, FS).x + 10.0
		return max(x + 2.0, H * 1.6)

	func _draw():
		var r = Rect2(Vector2.ZERO, size)
		var sb = StyleBoxFlat.new()
		sb.bg_color = Color(0.03, 0.03, 0.08, 0.95)
		sb.border_color = Color(accent, 0.95)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(7)
		sb.corner_detail = 1
		sb.shadow_color = Color(accent, 0.4)
		sb.shadow_size = 10
		draw_style_box(sb, r)
		var inner = StyleBoxFlat.new()
		inner.bg_color = Color(0, 0, 0, 0)
		inner.border_color = Color(UITheme.GOLD, 0.45)
		inner.set_border_width_all(1)
		inner.set_corner_radius_all(5)
		inner.corner_detail = 1
		draw_style_box(inner, r.grow(-4))
		if shine > 0.0 and shine < 1.0:
			var sx = lerp(-20.0, size.x + 20.0, shine)
			draw_colored_polygon(PackedVector2Array([Vector2(sx - 6, 3), Vector2(sx + 8, 3), Vector2(sx - 2, size.y - 3), Vector2(sx - 16, size.y - 3)]), Color(1, 1, 1, 0.18))
		var x = 10.0
		var cy = size.y / 2
		if region != "":
			if not emblem:
				RegionIcon.draw_crest(self, Vector2(x + H * 0.31, cy), H * 0.31, region)
			x += H * 0.62 + 6.0
		var font = _font()
		for part in parts:
			var R = H * 0.33
			var c = Vector2(x + R, cy)
			if part[0] == "power":
				var pts = PackedVector2Array([c + Vector2(0, -R), c + Vector2(R, 0), c + Vector2(0, R), c + Vector2(-R, 0)])
				draw_colored_polygon(pts, Color("#7a3e08"))
				var inn = PackedVector2Array()
				for q in pts:
					inn.append(c + (q - c) * 0.78)
				draw_colored_polygon(inn, Color("#f0a030"))
				pts.append(pts[0])
				draw_polyline(pts, Color(1, 0.9, 0.7, 0.7), 1.2, true)
			else:
				var pts = PackedVector2Array()
				for i in range(6):
					pts.append(c + Vector2(cos(TAU * i / 6.0), sin(TAU * i / 6.0)) * R * 1.05)
				draw_colored_polygon(pts, Color("#4a0a12"))
				var inn = PackedVector2Array()
				for q in pts:
					inn.append(c + (q - c) * 0.8)
				draw_colored_polygon(inn, Color("#d8343f"))
				pts.append(pts[0])
				draw_polyline(pts, Color(1, 0.9, 0.7, 0.7), 1.2, true)
			x += R * 2.0 + 4.0
			var text = label(part[1])
			var col = UP if part[1] > 0 else DOWN
			draw_string(font, Vector2(x + 1, cy + FS * 0.36 + 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, FS, Color(0, 0, 0, 0.7))
			draw_string(font, Vector2(x, cy + FS * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, FS, col)
			x += font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FS).x + 10.0

class Tag extends Control:
	const UITheme = preload("res://src/ui/ui_theme.gd")
	var text = ""
	var icon = null
	var color = Color.WHITE
	var fs = 14

	func _draw():
		var r = Rect2(Vector2.ZERO, size)
		var sb = StyleBoxFlat.new()
		sb.bg_color = Color(0.03, 0.04, 0.1, 0.92)
		sb.border_color = Color(color, 0.95)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(int(size.y / 2))
		sb.shadow_color = Color(color, 0.35)
		sb.shadow_size = 8
		draw_style_box(sb, r)
		var x = 12.0
		if icon != null:
			draw_texture_rect(icon, Rect2(8, 3, 24, 24), false)
			x = 36.0
		var font = UITheme.display(800, 2)
		if font == null:
			font = get_theme_default_font()
		var tw = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		x = max(x, (size.x - tw) / 2 + (12.0 if icon != null else 0.0))
		draw_string(font, Vector2(x, size.y / 2 + fs * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(color.lightened(0.25), 1.0))

# Big words across the table: DOUBLE KILL, COMBO x3, FLAWLESS.
static func callout(layer, text, at_pos, at, color, font_size, punch, sub = "", hold = 0.6, sub_size = 16):
	var c = Callout.new()
	c.sub_size = sub_size
	c.text = text
	c.sub = sub
	c.color = color
	c.font_size = font_size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size = Vector2(max(260.0, font_size * 0.75 * text.length() + 60.0), font_size * 1.6 + (sub_size + 6 if sub != "" else 0))
	c.position = _local(layer, at_pos) - c.size / 2
	c.pivot_offset = c.size / 2
	c.modulate.a = 0.0
	layer.add_child(c)
	var t = _tw(c)
	t.tween_interval(at)
	t.set_parallel(true)
	t.chain().tween_property(c, "modulate:a", 1.0, 0.08)
	t.tween_property(c, "sweep", 1.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if punch:
		c.scale = Vector2(1.9, 1.9)
		c.rotation_degrees = -5.0
		t.tween_property(c, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(c, "rotation_degrees", -2.0, 0.25)
	t.chain().tween_interval(hold)
	t.chain().tween_property(c, "modulate:a", 0.0, 0.3)
	if punch:
		t.tween_property(c, "scale", Vector2(1.12, 1.12), 0.3)
	t.chain().tween_callback(c.queue_free)
	return c

class Callout extends Control:
	const UITheme = preload("res://src/ui/ui_theme.gd")
	var text = ""
	var sub = ""
	var sub_size = 16
	var color = Color.WHITE
	var font_size = 44
	var sweep = 0.0:
		set(v):
			sweep = v
			queue_redraw()

	func _draw():
		var font = UITheme.display(900, 4)
		if font == null:
			font = get_theme_default_font()
		var mid = size.x / 2
		var tw = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var y = font_size * 1.05
		# a glow bar behind the words that sweeps out from the middle
		var half = (tw / 2 + 30) * sweep
		draw_rect(Rect2(mid - half, y - font_size * 0.62, half * 2, font_size * 0.8 + (sub_size * 1.2 + 10.0 if sub_size > 16 else 0.0)), Color(0.02, 0.02, 0.06, 0.8 if sub_size > 16 else 0.55))
		draw_line(Vector2(mid - half, y + font_size * 0.22), Vector2(mid + half, y + font_size * 0.22), Color(color, 0.95), 3.0, true)
		draw_string_outline(font, Vector2(mid - tw / 2, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 10, Color(0, 0, 0, 0.85))
		draw_string(font, Vector2(mid - tw / 2, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color.lightened(0.15))
		if sub != "":
			var sf = sub_size
			var sw = font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, sf).x
			draw_string_outline(font, Vector2(mid - sw / 2, y + 14 + sf), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, sf, 6, Color(0, 0, 0, 0.85))
			draw_string(font, Vector2(mid - sw / 2, y + 14 + sf), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, sf, Color(1.0, 0.95, 0.8))

# A white or red flash over the whole table.
static func screen_flash(layer, color, at, strength = 0.55):
	if not flashes:
		return
	var f = ColorRect.new()
	f.color = color
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.position = -layer.get_global_rect().position
	f.size = layer.get_viewport_rect().size
	f.modulate.a = 0.0
	layer.add_child(f)
	var t = _tw(f)
	t.set_ignore_time_scale(true)   # a flash, not a slow fade, even while the finishing blow slows time
	t.tween_interval(at)
	t.tween_property(f, "modulate:a", strength, 0.04)
	t.tween_property(f, "modulate:a", 0.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_callback(f.queue_free)

# The result banner (VICTORY/DEFEAT) waits until the finishing blow has played out.
static func hold_banner(banner, delay, punch):
	if not is_instance_valid(banner):
		return
	if banner.has_meta("tween"):
		var old = banner.get_meta("tween")
		if old != null and old.is_valid():
			old.kill()
	banner.modulate.a = 0.0
	banner.scale = Vector2(1.12, 1.12) if punch else Vector2.ONE   # the result fills the screen: a small punch
	var t = _tw(banner)
	t.tween_interval(delay)
	t.set_parallel(true)
	t.chain().tween_property(banner, "modulate:a", 1.0, 0.2)
	t.tween_property(banner, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if banner.has_method("arrive_in"):
		banner.arrive_in(t)

# The red heartbeat at the screen edges while your Nexus is low. strength from danger(); beat: pulse (full effects).
class Danger extends Control:
	var strength = 0.5
	var tint = Color(0.75, 0.02, 0.05)   # a last stand burns gold instead (last_stand_ui.gd)
	var beat = true
	var _beat = null
	var bleed = [0, 0, 0, 0]   # the screen's margins (left, top, right, bottom): the page is a container that keeps this inside them

	func start():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		modulate.a = 0.75
		if beat:
			var t = create_tween().set_loops()
			_beat = t
			# lub-dub, then a rest; quicker as the Nexus nears zero
			var gap = lerp(0.9, 0.35, strength)
			t.tween_property(self, "modulate:a", 1.0, 0.08)
			t.tween_property(self, "modulate:a", 0.55, 0.14)
			t.tween_property(self, "modulate:a", 0.95, 0.08)
			t.tween_property(self, "modulate:a", 0.45, 0.3)
			t.tween_interval(gap)

	# One beat, `wait` seconds from now: with the music's heart, which is heard then (drama/fight_layers.gd).
	func pulse(wait: float):
		if not beat or not is_inside_tree():
			return
		if _beat != null and _beat.is_valid():
			_beat.kill()
		_beat = create_tween().set_ignore_time_scale(true)
		_beat.tween_interval(max(0.001, wait))
		for s in [[1.0, 0.06], [0.55, 0.15], [0.95, 0.06], [0.45, 0.35]]:
			_beat.tween_property(self, "modulate:a", s[0], s[1])

	func _draw():
		draw_set_transform(-Vector2(bleed[0], bleed[1]))
		var w = size.x + bleed[0] + bleed[2]
		var h = size.y + bleed[1] + bleed[3]
		var d = lerp(50.0, 120.0, strength)
		var a = lerp(0.16, 0.38, strength)
		var red = Color(tint, a)
		var clear = Color(tint, 0.0)
		# four edge bands that fade towards the middle (vertex colours: one draw call each, cheap on phones)
		draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w - d, d), Vector2(d, d)]), PackedColorArray([red, red, clear, clear]))
		draw_polygon(PackedVector2Array([Vector2(0, h), Vector2(d, h - d), Vector2(w - d, h - d), Vector2(w, h)]), PackedColorArray([red, clear, clear, red]))
		draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(d, d), Vector2(d, h - d), Vector2(0, h)]), PackedColorArray([red, clear, clear, red]))
		draw_polygon(PackedVector2Array([Vector2(w, 0), Vector2(w, h), Vector2(w - d, h - d), Vector2(w - d, d)]), PackedColorArray([red, red, clear, clear]))

# Sounds for blows after the first: the first hit, death and Nexus boom play straight away (main._sounds_from_changes),
# later ones play when they land. Returns [[at, name], ...] (at most 8, the same sound never twice within 0.08 s).
const MISSION_SOUNDS = {"mission_step": "kw_pop", "mission_hit": "hit", "mission_won": "reward", "mission_lost": "tear", "mission_wave": "rise", "mission_beast": "land_3",
	"tide_set": "rise", "tide_step": "kw_pop", "tide_done": "reward"}
static func sound_times(steps) -> Array:
	var Combo = load("res://src/ui/combo_finish.gd")
	var out = []
	var names = {"hit": "hit", "nexus_hit": "nexus", "death": "death", "clash": "block", "finisher": "nexus", "flawless": "reward", "swift": "kw_pop",
		"round": "round", "draw": "flip"}
	for st in steps:
		var name = names.get(st["anim"], "")
		var at = float(st.get("at", 0.0))
		if st["anim"] == "summon" and st.get("fly", false):
			# a played unit's thud when it hits the table: deeper the dearer the card (card_weight.gd)
			out.append([at + Weight.impact_time(st.get("weight", 0), st.get("slam", false)), Weight.sound_of(st.get("weight", 0))])
			continue
		if st["anim"] == "lunge":   # a heavy blow's thud, a giant's boom (blow_weight.gd)
			if Blows.sound(st.get("blow", -1)) != "":
				out.append([at + 0.13, Blows.sound(st["blow"])])
			continue
		if st["anim"] == "ultimate" and st.has("with"):   # both champions' stings, and the two halves slam together (team_ui.gd)
			out.append([at, "champ:" + str(st["card"])])
			out.append([at + 0.14, "champ:" + str(st["with"])])
			out.append([at + 0.32, "vs_impact"])
			out.append([at + 0.36, "land_3"])
			continue
		if st["anim"] == "team_ready":
			out.append([at, "level_up"])
			continue
		if st["anim"] == "stand_holds":   # a last stand (last_stand_ui.gd): the blow rings off the Nexus...
			out.append([at, "kw_clang"])
			continue
		if st["anim"] == "last_stand":   # ... and the final round slams in
			out.append([at + 0.12, "land_3"])
			out.append([at + 0.17, "vs_impact"])
			out.append([at + 0.55, "kw_roar"])
			continue
		if st["anim"] == "part_hit":   # a giant's parts (giant_ui.gd)
			out.append([at, "nexus"])
			continue
		if st["anim"] == "part_break":
			out.append([at, "land_3"])
			out.append([at + 0.05, "tear"])
			continue
		if st["anim"] == "giant_topple":
			out.append([at + 0.42, "land_3"])
			out.append([at + 0.5, "vs_impact"])
			continue
		if st["anim"] == "monster_hit":   # wild monsters (monster_ui.gd)
			out.append([at, "nexus"])
			continue
		if st["anim"] in ["monster_come", "monster_act"]:
			out.append([at, "vs_impact" if st["anim"] == "monster_come" else "land_2"])
			out.append([at + 0.1, "land_3"])
			continue
		if st["anim"] == "monster_slain":
			out.append([at, "land_3"])
			out.append([at + 0.05, "tear"])
			out.append([at + 0.6, "reward" if st["side"] == 0 else "kw_pop"])
			continue
		if st["anim"] == "guard_break":   # a boss's guard going to pieces (guard_ui.gd)
			out.append([at, "land_3"])
			out.append([at + 0.06, "tear"])
			out.append([at + 0.1, "vs_impact"])
			continue
		if st["anim"] in ["ground", "ground_burn", "ground_crack"]:   # living battlefields (battlefield_view.gd)
			var ground = load("res://src/ui/battlefield_view.gd").sound_of(st)
			if not out.any(func(o): return o[1] == ground and abs(o[0] - at) < 0.3):
				out.append([at, ground])
		if MISSION_SOUNDS.has(st["anim"]):   # a battle's mission moving (mission_ui.gd)
			var how = "block" if st["anim"] == "mission_step" and st.get("kind", "") == "gate" else MISSION_SOUNDS[st["anim"]]
			out.append([at, how])
			continue
		if st["anim"] == "finisher" and st.get("own", false):   # the champion's blow winds up, then the Nexus goes
			out.append([at, "vs_whoosh"])
			at += Drama.BLOW_LANDS
			out.append([at, "vs_impact"])
			out.append([at + 0.05, "explode"])
		if st["anim"] == "phase":
			# a boss turning: the slam under its painted cracks, the gong as SECOND PHASE lands (game feel round 7)
			out.append([at + 0.1, "land_3"])
			out.append([at + 0.35, "vs_impact"])
			continue
		if st["anim"] == "death" and st.get("fall", false) and not st.get("thrown", false) and not st.has("how") and Weight.heavy_death(st.get("weight", 0)):
			# a dear unit's crash as it slumps onto the table (its death cry plays as usual)
			out.append([at + Weight.collapse_hit(st.get("weight", 0)), Weight.collapse_sound(st.get("weight", 0))])
		if name == "hit" and int(st.get("blow", -1)) == Blows.TAP:
			name = Blows.TAP_SOUND
		if name == "" or (at < 0.2 and not st["anim"] in ["finisher", "flawless", "swift", "round", "draw"]):
			continue
		var dup = false
		for o in out:
			if o[1] == name and abs(o[0] - at) < 0.08:
				dup = true
		if not dup:
			out.append([at, name, 1.0, Combo.QUIET * (1.0 - float(st["combo"]))] if st.has("combo") else [at, name])
	out.sort_custom(func(x, y): return x[0] < y[0])
	out = out.slice(0, 12)
	for st in steps:
		if st["anim"] == "combo_run":   # a long chain climbs in tone, hit by hit (combo_finish.gd)
			out.append_array(Combo.sounds(st))
	return out

static func schedule_sounds(steps, host, sfx):
	if not sfx.is_valid() or not is_instance_valid(host):
		return
	for st in sound_times(steps):
		var t = _tw(host)
		t.tween_interval(st[0])
		t.tween_callback(sfx.bindv(st.slice(1)))   # [at, name] or [at, name, pitch, decibels]
