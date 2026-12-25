extends RefCounted
# Combo finish (Thomas, 2026-12-25): when one move sets off a long chain of damage, the hits come one after another,
# each a little sooner, bigger and higher in tone than the last; then the table holds its breath and the last one lands
# with everything, and the damage of the whole chain is called out.
#
#   read()     is this move a long chain, whose, and which hit is which (pure, from Combat.fx)
#   Kit.times()    when each beat of it leaves (pure)
#   Run        plans the hits and turns the counter and the total into one step of the plan ("combo_run"), and the strength of every hit (pure)
#   play()     the counter that climbs beside the table's middle and slams into it as the last hit lands
# BattleFx.plan asks read() first and spreads the bolts by Kit.times(); a move that is no chain plays exactly as before.
# The words on screen are "7 HITS" and "31 DAMAGE": "COMBO x3" is the count of cards you played, "CHAIN" is Momentum.
#
# A beat is one effect going off, whatever it reaches: a spell that burns six units is one beat, not six. An ordinary
# blow in a fight is no beat either (blow_weight.gd gives those their weight), but a Volley's blades are.
const Drama = preload("res://src/ui/drama/drama.gd")
const Blows = preload("res://src/ui/blow_weight.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")
const Painted = preload("res://src/ui/vfx/painted_fx.gd")

const LEAST_BEATS = 5     # this many effects one after another are a long chain
const LEAST_TOTAL = 8     # and it has to have done something
const MOST_BEATS = 12     # a longer one plays several effects to a beat, so the wait stays short
const BOLTS = 24          # bolts shown at most over a whole chain (the last beat's always)
const GAP_FIRST = 0.2     # seconds between the first two beats, and between the last two before the breath
const GAP_LAST = 0.09
const WINDOW = 1.3        # all of them but the last have left within this
const BREATH = 0.26       # the pause before the last one
const QUICK = 0.75        # all of it shorter where the battle's own timings are (2x and 3x, BattleFx.readable)
const HOLD = 0.75         # the total stands this long
const FADE = 0.3          # and fades out in this (Juice.callout)
const COLOURS = [[Color(1.0, 0.95, 0.8), Color(1.0, 0.72, 0.25), Color(1.0, 0.42, 0.16)],     # yours: pale, gold, white-hot orange
	[Color(1.0, 0.85, 0.85), Color(1.0, 0.45, 0.45), Color(0.95, 0.15, 0.3)]]     # the enemy's

# ---------- reading a move (pure) ----------
# {} for anything but a long chain, else {"side": whose, "beats": how many, "beat": {index in events: its beat},
# "total": damage done, "hits": single hits, "sum": [damage done by the end of each beat], "count": [hits by then],
# "from": index of the first event after the last ordinary blow (bolts from there on are spread by Kit.times())}.
static func read(events) -> Dictionary:
	var best = {}
	for side in range(2):
		var c = _chain(events, side)
		if not c.is_empty() and int(c["total"]) > int(best.get("total", 0)):
			best = c
	return best

static func _chain(events, side: int) -> Dictionary:
	var wave = {}       # event index -> the effect it belongs to
	var n = -1
	var src = null      # of the effect going on, and what it has reached: a second hit on the same thing is a new effect
	var reached = {}
	var from = 0
	var prev = {}
	for i in range(events.size()):
		var e = events[i]
		if e.get("t") == "strike":
			var answer = Blows.answers(prev, e)
			prev = {} if answer else e
			if e.get("blade", false):
				if int(e.get("amount", 0)) > 0 and int(e.get("p", -1)) == side:
					n += 1
					wave[i] = n
					src = null
			elif not answer:   # an ordinary blow: what went before it was the fight's
				wave = {}
				n = -1
				src = null
			from = i + 1
			continue
		if e.get("t") != "zap" or int(e.get("p", -1)) != side or int(e.get("hurt", 0)) <= 0 or int(e.get("foe", side)) == side:
			continue
		var at = "n" if e.has("nexus") else e.get("dst", -1)
		if src == null or src != e.get("src", -1) or reached.has(at):
			n += 1
			src = e.get("src", -1)
			reached = {}
		reached[at] = true
		wave[i] = n
	n += 1
	if n < LEAST_BEATS:
		return {}
	var beats = mini(n, MOST_BEATS)
	var out = {"side": side, "beats": beats, "beat": {}, "total": 0, "hits": wave.size(), "sum": [], "count": [], "from": from}
	out["sum"].resize(beats)
	out["sum"].fill(0)
	out["count"].resize(beats)
	out["count"].fill(0)
	for i in wave:
		var b = beat_of(wave[i], n)
		var hurt = int(events[i]["amount"] if events[i]["t"] == "strike" else events[i]["hurt"])
		out["beat"][i] = b
		out["total"] += hurt
		out["sum"][b] += hurt
		out["count"][b] += 1
	for b in range(1, beats):
		out["sum"][b] += out["sum"][b - 1]
		out["count"][b] += out["count"][b - 1]
	return out if int(out["total"]) >= LEAST_TOTAL else {}

# The beat effect `i` of `n` plays on: its own, or shared when there are too many. The last one always stands alone.
static func beat_of(i: int, n: int) -> int:
	if n <= MOST_BEATS:
		return i
	return MOST_BEATS - 1 if i >= n - 1 else int(i * (MOST_BEATS - 1) / float(n - 1))

# (Inner classes can't call the outer script's static functions, so what they share stands in a class of its own.)
class Kit:
	# Seconds after the first beat at which each of `n` beats leaves.
	static func times(n: int, readable := true) -> Array:
		var out = [0.0]
		for i in range(1, n - 1):
			out.append(out[-1] + lerpf(GAP_FIRST, GAP_LAST, (i - 1) / maxf(1.0, n - 3.0)))
		var squeeze = minf(1.0, WINDOW / maxf(0.001, out[-1])) * (1.0 if readable else QUICK)
		for i in range(out.size()):
			out[i] *= squeeze
		if n > 1:
			out.append(out[-1] + (GAP_LAST + BREATH) * (1.0 if readable else QUICK))
		return out

	# How strong a beat is: 0 for the first, climbing to 0.7, and 1 for the last alone.
	static func power(b: int, beats: int) -> float:
		return 1.0 if b >= beats - 1 else 0.7 * b / maxf(1.0, beats - 2.0)

	# The colour of a number: `k` is the strength of its beat.
	static func colour(side: int, k: float) -> Color:
		var c = COLOURS[clampi(side, 0, 1)]
		return c[0].lerp(c[1], k * 2.0) if k < 0.5 else c[1].lerp(c[2], k * 2.0 - 1.0)

# ---------- the plan (pure) ----------
# BattleFx.plan's helper while it goes through a move's events: when each hit of the chain leaves and lands.
class Run extends RefCounted:
	var chain = {}
	var last = {}         # what was hit -> when its last hit lands (a unit that dies goes then, not at its first)
	var _times = []
	var _now = 0          # the beat going on
	var _tail = -1        # the first beat whose bolts are spread by Kit.times()
	var _in_beat = 0      # bolts of this beat so far
	var _beats = {}       # beat -> {"at", "marks"}

	func _init(c: Dictionary, readable: bool):
		chain = c
		if not c.is_empty():
			_times = Kit.times(c["beats"], readable)

	# When event `ei`'s bolt leaves. after: when the blows before it have landed; usual: when it would leave without a chain.
	func launch(ei: int, after: float, usual: float) -> float:
		var b = chain["beat"].get(ei, -1)
		if ei < int(chain["from"]):
			return usual
		if b >= 0 and (b != _now or _tail < 0):
			_now = b
			_in_beat = 0
			if _tail < 0:
				_tail = b
		var at = after + (float(_times[_now]) - float(_times[_tail]) if _tail >= 0 else 0.0) + minf(0.025 * _in_beat, 0.1)
		_in_beat += 1
		return at

	# A hit that lands at `at`: its Health (or Nexus) count joins the strikes in `landed`, so numbers fall hit by hit.
	func land(ei: int, e: Dictionary, key, at: float, landed: Dictionary):
		if int(e.get("hurt", 0)) <= 0:
			return
		if not landed.has(key):
			landed[key] = []
		if not landed[key].is_empty():
			at = maxf(at, float(landed[key][-1]["at"]) + 0.02)
		var hit = {"at": at, "to": int(e.get("hp", e.get("nx", 0))), "hurt": int(e["hurt"])}
		landed[key].append(hit)
		last[key] = at
		_mark(ei, key, int(e["hurt"]), hit)

	func blade(ei: int, e: Dictionary, key, hit: Dictionary):
		if chain["beat"].has(ei):
			last[key] = float(hit["at"])
			_mark(ei, key, int(e["amount"]), hit)

	func _mark(ei: int, key, hurt: int, hit: Dictionary):
		var b = chain["beat"].get(ei, -1)
		if b < 0:
			return
		hit["combo"] = Kit.power(b, chain["beats"])
		if not _beats.has(b):
			_beats[b] = {"at": float(hit["at"]), "marks": []}
		_beats[b]["at"] = minf(_beats[b]["at"], float(hit["at"]))
		_beats[b]["marks"].append({"key": key, "hurt": hurt})

	# Enough bolts in the air already? The last beat always shows one.
	func crowded(ei: int, shown: int) -> bool:
		return shown >= BOLTS and (chain["beat"].get(ei, -1) != int(chain["beats"]) - 1 or shown >= BOLTS + 3)

	func over() -> float:
		var end = 0.0
		for b in _beats:
			end = maxf(end, float(_beats[b]["at"]))
		return end

	# The chain as one step: {"anim": "combo_run", "at", "side", "total", "hits", "beats": [{"at" (from the step's own),
	# "power", "sum", "count", "marks": [{"uid", "hurt"}] (units that die in this move: nothing else shows their numbers)}],
	# "word" (a kill callout it takes in), "ends" (it ends the battle: the finishing blow takes over)}.
	func finish(out: Array, before, after):
		var order = _beats.keys()
		order.sort()
		var start = float(_beats[order[0]]["at"])
		var step = {"anim": "combo_run", "at": start, "side": int(chain["side"]), "total": int(chain["total"]), "hits": int(chain["hits"]), "beats": [], "word": "",
			"ends": after.get("over", false) and not before.get("over", false)}
		var prev = 0.0
		for b in order:
			var at = maxf(prev, float(_beats[b]["at"]) - start)
			prev = at
			step["beats"].append({"at": at, "power": Kit.power(b, chain["beats"]), "sum": int(chain["sum"][b]), "count": int(chain["count"][b]),
				"marks": _beats[b]["marks"].filter(func(m): return typeof(m["key"]) == TYPE_INT and before["units"].has(m["key"]) and not after["units"].has(m["key"])) \
					.map(func(m): return {"uid": m["key"], "hurt": m["hurt"]})})
		# one voice at a time: the kills are named under the total, and the count of cards played waits for another move
		for i in range(out.size() - 1, -1, -1):
			if out[i]["anim"] == "callout" and step["side"] == 0 and not step["ends"]:
				step["word"] = str(out[i]["text"])
				out.remove_at(i)
			elif out[i]["anim"] == "combo":
				out.remove_at(i)
		out.append(step)

# A hit's step takes on its strength in the chain. (The table's shakes and the frozen moment are the chain's own.)
static func swell(st: Dictionary, hit: Dictionary):
	if not hit.has("combo"):
		return
	var k = float(hit["combo"])
	st["combo"] = k
	st["size"] = "huge" if k >= 1.0 else ("big" if k > 0.35 else "normal")
	st["stop"] = false
	if st.has("quake"):
		st["quake"] = 0.0
	if hit.has("hurt"):
		st["amount"] = int(hit["hurt"])

# The size of a hit's number. (Steps of a few sizes only: every size is a letter sheet of its own.)
static func font(s: Dictionary, usual: int) -> int:
	if not s.has("combo"):
		return usual
	var k = float(s["combo"])
	return 64 if k >= 1.0 else [28, 34, 40, 48][clampi(int(k / 0.7 * 3.99), 0, 3)]

static func length(s: Dictionary) -> float:
	return float(s["beats"][-1]["at"]) + (0.3 if s["ends"] else HOLD + FADE)

# [[seconds, sound, pitch, decibels], ...]: the note climbs a scale, one step a hit, and the last hit slams.
const QUIET = -14.0   # the chain's first hit is this much softer than its last (Juice.sound_times: its thuds too)
const SCALE = [0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24]   # semitones: a major pentatonic, so any length sounds like a tune
static func sounds(s: Dictionary) -> Array:
	var out = []
	var n = s["beats"].size()
	for i in range(n):
		var at = float(s["at"]) + float(s["beats"][i]["at"])
		if i == n - 1 and not s["ends"]:
			out.append([at, "combo_end"])
			out.append([at, "vs_impact"])
		else:
			out.append([at, "combo_hit", pow(2.0, SCALE[mini(i, SCALE.size() - 1)] / 12.0), QUIET * 0.7 * (1.0 - float(s["beats"][i]["power"]))])
	return out

# ---------- on the table ----------
# fx: battle_fx.gd. rects: where units stood (a unit that dies in the chain shows its numbers there).
static func play(fx, layer, s: Dictionary, center: Vector2, rects: Dictionary, banner = null):
	var at = float(s["at"])
	var side = int(s["side"])
	var beats = s["beats"]
	var end = at + float(beats[-1]["at"])
	var page = layer.get_parent()
	var narrow = UITheme.upright
	var c = Counter.new()
	c.side = side
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.z_index = fx.Juice.STAT_Z + 2
	c.size = Vector2(240, 110)
	c.pivot_offset = c.size / 2
	c.modulate.a = 0.0
	layer.add_child(c)
	var middle = center - layer.get_global_rect().position
	var beside = middle + Vector2(175.0 if narrow else 250.0, 0.0)   # clear of a spell's card in the middle
	c.position = beside - c.size / 2
	for i in range(beats.size()):
		var b = beats[i]
		var k = float(b["power"])
		var when = at + float(b["at"])
		var big = i == beats.size() - 1
		if i >= 1:   # (the first hit is only a hit; from the second on it is counted)
			var t = fx._tween(c)
			t.tween_interval(maxf(0.001, when))
			t.tween_callback(c.climb.bind(int(b["sum"]), int(b["count"]), k))
			t.tween_method(c.jolt.bind(1.0 + 0.25 + 0.3 * k), 0.0, 1.0, 0.16)
		for m in b["marks"].slice(0, 6 if Drama.full() else 2):
			if rects.has(m["uid"]):
				_mark(fx, layer, rects[m["uid"]], int(m["hurt"]), k, when, int(m["uid"]))
		if s["ends"] and big:
			break
		if not big:
			fx._quake(page, 1.0 + 4.0 * k, when, 4, false)
	var gone = fx._tween(c)
	if s["ends"]:   # the finishing blow has the table; the result screen keeps the number
		gone.tween_interval(maxf(0.001, end))
		gone.tween_property(c, "modulate:a", 0.0, 0.15)
		gone.tween_callback(c.queue_free)
		if side == 0 and is_instance_valid(banner) and banner.has_method("add_feat"):
			banner.add_feat("%d DAMAGE" % s["total"], "%d hits in one go" % s["hits"])
		return
	# the breath: it draws back, shaking, and is thrown into the middle as the last hit lands
	var breath = minf(BREATH, float(beats[-1]["at"]) - (float(beats[-2]["at"]) if beats.size() > 1 else 0.0))
	gone.tween_interval(maxf(0.001, end - breath))
	gone.tween_property(c, "position", c.position + Vector2(24.0 if not narrow else 8.0, 0.0), breath * 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	gone.tween_property(c, "position", middle - c.size / 2, breath * 0.35).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	gone.tween_callback(c.queue_free)
	var hot = Kit.colour(side, 1.0 if side == 1 else 0.6)
	var sub = "%d HITS" % s["hits"] + ("  -  " + str(s["word"]) if str(s["word"]) != "" else "")
	var total = fx.Juice.callout(layer, "%d DAMAGE" % s["total"], center, end, hot, 48 if narrow else 72, true, sub, HOLD - 0.3, 24)
	total.z_index = fx.Juice.STAT_Z + 3
	fx._hit_stop(layer, end, fx.HIT_STOP_SCALE, float(Blows.profile(Blows.GIANT)["stop"]))
	fx._quake(page, 15.0, end, 11, false)
	fx.Juice.ring(layer, center, hot, end, 2.4)
	if fx.flashes:
		fx.Juice.screen_flash(layer, hot.lightened(0.4), end, 0.2)
	Painted.play(layer, "impact_huge", center, end, {"scale": 1.0 if narrow else 1.5, "seed": int(s["total"])})
	if Drama.full():
		Painted.shock(layer, center, end, 700.0 if narrow else 1000.0, 0.03, 0.55)

# A hit on a unit that will not live through the move: its number, as strong as its place in the chain.
static func _mark(fx, layer, r: Rect2, hurt: int, k: float, when: float, who: int):
	var spot = r.get_center() + Vector2(0, -r.size.y * 0.2)
	var t = fx._tween(layer)
	t.tween_interval(maxf(0.001, when))
	t.tween_callback(func():
		fx.still_rising(layer, "float_of", -who - 1, true)
		var f = fx.HudWidgets.floating("-%d" % hurt, Kit.colour(0, 0.5) if k >= 1.0 else fx._hurt_colour(), font({"combo": k}, 28))
		f.set_meta("float_of", -who - 1)
		f.z_index = fx.Juice.STAT_Z + 1
		var room = layer.size if layer.size.x > 0 else layer.get_viewport_rect().size
		f.position = fx.nexus_number_spot(spot - layer.get_global_rect().position, f.size, 0, room)
		layer.add_child(f))
	Painted.play(layer, "impact_huge" if k >= 1.0 else ("impact_big" if k > 0.35 else "impact"), r.get_center(), when, {"seed": who * 7 + hurt, "scale": 0.7 + 0.4 * k})

# The number that climbs: the damage so far, and under it how many hits. One letter size, grown by its scale.
class Counter extends Control:
	var side = 0
	var _sum = 0
	var _count = 0
	var _k = 0.0

	func climb(sum: int, count: int, k: float):
		_sum = sum
		_count = count
		_k = k
		modulate.a = 1.0
		queue_redraw()

	# f: 0 as a hit lands .. 1 settled. It stays a little bigger after every hit.
	func jolt(f: float, big: float):
		var rest = 0.7 + 0.5 * _k
		scale = Vector2.ONE * lerpf(rest * big, rest, 1.0 - pow(1.0 - f, 2.0))
		rotation_degrees = lerpf(-7.0 if _count % 2 else 7.0, -3.0, f)

	func _draw():
		var col = Kit.colour(side, _k)
		var big = UITheme.display(900, 2)
		var small = UITheme.ui_font(700, 2)
		if big == null or small == null:
			return
		for l in [[big, str(_sum), 56, 62.0, col], [small, "%d HITS" % _count, 20, 90.0, Color(1.0, 0.96, 0.86)]]:
			var w = l[0].get_string_size(l[1], HORIZONTAL_ALIGNMENT_LEFT, -1, l[2]).x
			var p = Vector2((size.x - w) / 2, l[3])
			draw_string_outline(l[0], p, l[1], HORIZONTAL_ALIGNMENT_LEFT, -1, l[2], 12 if l[2] > 30 else 7, Color(0.05, 0.02, 0.04, 0.9))
			draw_string(l[0], p, l[1], HORIZONTAL_ALIGNMENT_LEFT, -1, l[2], l[4])
