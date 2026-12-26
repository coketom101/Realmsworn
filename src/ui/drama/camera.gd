extends RefCounted
# The battle's camera (Thomas, 2026-12-22, second set of game feel effects). The page has no camera, so the page itself
# grows about a point and the painting behind it grows less, which reads as depth. It only ever moves in from the whole
# picture and back out to it: no edge of the page can show.
#   the last blow   leans in on the Nexus as the blow falls, jolts closer as it breaks, then draws back slowly over the
#                   victory (after a defeat it lets go sooner)
#   an Ultimate     leans towards the hero that lets it go
#   a champion or a heavy unit dies: a nudge towards it
#   a long chain of damage (combo_finish.gd): slowly closer as it builds, a jolt as its last hit lands
# moments() is pure (tests/suites/game_drama2.gd). A battle redraw swaps the page for a new one: main tells it
# (on_page), and the new page takes over where the old one was, so nothing jumps.
const Drama = preload("res://src/ui/drama/drama.gd")
const HEAVY = 2            # CardWeight tier of a unit whose death is worth a look
const BEHIND = 0.35        # how much of the move the painting behind the page makes
const NUDGE = 1.024
const ULT = 1.045
const LEAN = 1.05          # as the last blow falls
const JOLT = 1.085         # as it lands
const DRAW_BACK = 2.8      # seconds the victory takes to draw back

static var on = true        # main.apply_settings: off with "Screen shake" (both move the whole screen)
static var _zoom = 1.0
static var _focus = Vector2.ZERO
static var _page = null
static var _behind = null
static var _tween = null

# What a plan's moments ask for: [{"at", "how", ...}], at most one of the big ones, else at most one nudge.
static func moments(steps) -> Array:
	if not Drama.on():
		return []
	var nudge = {}
	var combo = {}
	for s in steps:
		match s["anim"]:
			"finisher":
				if s.get("quiet", false):   # a mission done (finishers.gd): the words fill the table, so it stays put
					return []
				return [{"how": "finish", "at": float(s["at"]), "nexus": int(s["loser"]), "win": bool(s.get("win", false)), "own": bool(s.get("own", false))}]
			"ultimate":
				if s.get("full", false):
					return [{"how": "ultimate", "at": float(s["at"]), "side": int(s["side"])}]
			"signature":   # a legendary: slowly closer while it arrives and stands
				return [{"how": "legend", "at": float(s["at"]), "side": int(s["side"])}]
			"combo_run":
				combo = {"how": "combo", "at": float(s["at"]), "build": maxf(0.1, float(s["beats"][-1]["at"]))}
			"death":
				if nudge.is_empty() and Drama.full() and not s.has("how") and (int(s.get("weight", 0)) >= HEAVY or s.get("champ", false)):
					nudge = {"how": "nudge", "at": float(s["at"]), "uid": s["uid"]}
	if not combo.is_empty():
		return [combo]
	return [] if nudge.is_empty() else [nudge]

# where: Callable(moment) -> the global point it looks at (Vector2.INF: none).
static func play(steps, where: Callable):
	if not on or not is_instance_valid(_page) or not is_instance_valid(_behind):
		return
	for m in moments(steps):
		var p = where.call(m)
		if p == Vector2.INF:
			continue
		var at = float(m["at"])
		match m["how"]:
			"finish":
				var hit = Drama.BLOW_LANDS if m["own"] else 0.12
				var t = _start(p, at)
				_to(t, LEAN, hit, Tween.TRANS_SINE, Tween.EASE_IN)
				_to(t, JOLT, 0.09, Tween.TRANS_QUART, Tween.EASE_OUT)
				t.tween_interval(0.12)
				if m["win"]:
					_to(t, 1.0, DRAW_BACK, Tween.TRANS_SINE, Tween.EASE_IN_OUT)
				else:
					_to(t, 1.0, 1.2, Tween.TRANS_SINE, Tween.EASE_IN_OUT)
			"ultimate":
				var t = _start(p, at)
				_to(t, ULT, 0.4, Tween.TRANS_QUAD, Tween.EASE_OUT)
				t.tween_interval(0.35)
				_to(t, 1.0, 0.55, Tween.TRANS_SINE, Tween.EASE_IN_OUT)
			"combo":
				var t = _start(p, at)
				_to(t, NUDGE, m["build"], Tween.TRANS_SINE, Tween.EASE_IN)
				_to(t, LEAN, 0.08, Tween.TRANS_QUART, Tween.EASE_OUT)
				_to(t, 1.0, 0.7, Tween.TRANS_SINE, Tween.EASE_IN_OUT)
			"legend":
				var t = _start(p, at)
				_to(t, NUDGE, 0.52, Tween.TRANS_QUAD, Tween.EASE_OUT)
				_to(t, ULT, 0.56, Tween.TRANS_SINE, Tween.EASE_IN_OUT)
				_to(t, 1.0, 0.3, Tween.TRANS_QUAD, Tween.EASE_IN_OUT)
			"nudge":
				var t = _start(p, at)
				_to(t, NUDGE, 0.1, Tween.TRANS_QUART, Tween.EASE_OUT)
				_to(t, 1.0, 0.5, Tween.TRANS_SINE, Tween.EASE_IN_OUT)

static func _start(p: Vector2, at: float) -> Tween:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	var t = Drama.tween(_behind)   # it outlives the page
	_tween = t
	t.tween_interval(max(0.001, at))
	t.tween_callback(func(): _focus = p)
	return t

static func _to(t: Tween, zoom: float, time: float, trans, ease_type):
	var from = [_zoom]
	t.tween_callback(func(): from[0] = _zoom)
	t.tween_method(func(k): _show(lerpf(from[0], zoom, k)), 0.0, 1.0, time).set_trans(trans).set_ease(ease_type)

static func _show(zoom: float):
	_zoom = zoom
	for c in [[_page, 1.0], [_behind, BEHIND]]:
		if is_instance_valid(c[0]):
			c[0].pivot_offset = _focus - Vector2(c[0].offset_left, c[0].offset_top)
			c[0].scale = Vector2.ONE * (1.0 + (zoom - 1.0) * c[1])

# The battle's page now. behind: the painting under it (main.backdrop), which stays.
static func on_page(page, behind):
	_page = page
	_behind = behind
	if _zoom != 1.0:
		_show(_zoom)

# The battle is left: whatever comes next stands still, also while the last blow's picture was still drawing back.
static func rest():
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if _zoom != 1.0:
		_show(1.0)
