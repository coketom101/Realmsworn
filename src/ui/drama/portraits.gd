extends RefCounted
# Both heroes live through the battle (Thomas, 2026-12-22): a hero winces as its Nexus is hit, the other one gloats
# over a hard blow or a fallen champion, one that is healed breathes out, and both look worse for wear the less Nexus
# they have left. The last blow leaves the loser sunk and grey and the winner blazing.
# Since 2026-12-25 they also cheer (a champion levels up, an Ultimate), dread the other side's (and its giants), and show
# it in their painted faces (faces.gd); one near its end breathes fast, one about to win glows.
#   steps(...)  what each hero does in a plan (pure, tests/suites/game_drama2.gd)
#   play(...)   moves the painting inside its frame (hero_panel.gd lean, swell, turn, flush, wear), so nothing round it
#               moves; the panel is redrawn only while it does
const Drama = preload("res://src/ui/drama/drama.gd")
const Faces = preload("res://src/ui/drama/faces.gd")
const HUGE = 3             # a unit of this weight (card_weight.gd: cost 7 and up) coming to the table frightens the other hero
const HARD = 4             # a Nexus blow this big makes the other hero gloat
const TIME = {"wince": 0.6, "gloat": 1.25, "relief": 0.9, "cheer": 1.2, "dread": 1.2, "fall": 1.6, "triumph": 2.2}

const MATE_LATER = 0.09

# How worn a hero looks with this much of its Nexus left.
static func wear_of(nexus, full) -> float:
	return clampf(1.0 - float(nexus) / max(1.0, float(full)), 0.0, 1.0) if Drama.on() else 0.0

static func steps(plan) -> Array:
	if not Drama.on():
		return []
	var out = []
	var busy = [-1.0, -1.0]   # a hero does one thing at a time
	for s in plan:
		if s["anim"] == "finisher":
			var at = float(s["at"]) + (Drama.BLOW_LANDS if s.get("own", false) else 0.0)
			return [{"how": "fall", "side": int(s["loser"]), "at": at}, {"how": "triumph", "side": 1 - int(s["loser"]), "at": at + 0.15}]
	var hits = plan.filter(func(s): return s["anim"] in ["nexus_hit", "nexus_heal", "level_up", "ultimate", "phase"] or _looms(s) or (s["anim"] == "death" and s.get("champ", false) and not s.has("how")))
	hits.sort_custom(func(a, b): return float(a["at"]) < float(b["at"]))
	for s in hits:
		var side = int(s.get("side", 0))
		var at = float(s["at"])
		if s["anim"] in ["level_up", "ultimate", "phase"] or _looms(s):   # one is glad of it, the other is not
			for who in [side, 1 - side]:
				var how = "cheer" if who == side else "dread"
				if at >= busy[who] and not (who == side and _looms(s)):
					out.append({"how": how, "side": who, "at": at + (0.0 if who == side else 0.25)})
					busy[who] = at + TIME[how]
			continue
		if at < busy[side]:
			continue
		if s["anim"] == "nexus_heal":
			out.append({"how": "relief", "side": side, "at": at})
			busy[side] = at + TIME["relief"]
			continue
		var n = int(s.get("amount", 0)) if s["anim"] == "nexus_hit" else 6
		out.append({"how": "wince", "side": side, "at": at, "k": clampf(0.45 + n / 14.0, 0.0, 1.2)})
		busy[side] = at + TIME["wince"] * 0.6
		if n >= HARD and at >= busy[1 - side]:
			out.append({"how": "gloat", "side": 1 - side, "at": at + 0.2, "k": clampf(0.5 + n / 20.0, 0.0, 1.0)})
			busy[1 - side] = at + 0.2 + TIME["gloat"]
	return out

# A giant of a unit coming to the table.
static func _looms(s) -> bool:
	return s["anim"] == "summon" and int(s.get("weight", 0)) >= HUGE

# heroes: [HeroPanel, HeroPanel]; was: how worn each looked before this move (its panel already knows how it ends up).
static func play(plan, heroes: Array, was: Array):
	var list = steps(plan)
	var ends = range(2).map(func(i): return heroes[i].wear if i < heroes.size() and is_instance_valid(heroes[i]) else 0.0)
	var panels = []   # [side, panel]: two champions in one panel both take it, the second one a moment later
	for side in range(min(2, heroes.size())):
		if is_instance_valid(heroes[side]):
			panels.append([side, heroes[side], 0.0])
			if heroes[side].mate != null:
				panels.append([side, heroes[side].mate, MATE_LATER])
	for entry in panels:
		var side = entry[0]
		var h = entry[1]
		if not is_instance_valid(h) or not h.is_inside_tree() or h.art_file == "":
			continue
		var mine = list.filter(func(s): return s["side"] == side)
		var to = h.wear
		var blows = plan.filter(func(s): return s["anim"] in ["nexus_hit", "nexus_heal"] and int(s.get("side", -1)) == side)
		if side < was.size() and not is_equal_approx(was[side], to) and not blows.is_empty():
			h.wear = was[side]
			var t = Drama.tween(h)
			t.tween_interval(max(0.001, float(blows[0]["at"])))
			t.tween_method(func(v):
				h.wear = v
				h.queue_redraw(), was[side], to, max(0.25, float(blows[-1]["at"]) - float(blows[0]["at"])))
		if was.size() == 2:   # it looks as it did until the last blow has fallen
			var before = Faces.calm(was[side], was[1 - side])
			var after = Faces.calm(ends[side], ends[1 - side])
			var last = plan.filter(func(s): return s["anim"] in ["nexus_hit", "nexus_heal"])
			if before != after and h.calm == after and not last.is_empty():
				if h.mood == after or h.mood == "":
					h.settle(before)
				var t = Drama.tween(h)
				t.tween_interval(max(0.001, last.map(func(s): return float(s["at"])).max()))
				t.tween_callback(h.calm_down.bind(after))
		for m in mine:
			var s = m.duplicate()
			s["at"] = float(m["at"]) + entry[2]
			_face(h, side, s)
			_act(h, s, -1.0 if side == 0 else 1.0)

static func _face(h, side: int, s):
	var t = Drama.tween(h)
	t.tween_interval(max(0.001, float(s["at"])))
	t.tween_callback(Faces.show.bind(h, side, s["how"]))

static func _act(h, s, away: float):
	var k = float(s.get("k", 1.0))
	var t = Drama.tween(h)
	t.tween_interval(max(0.001, float(s["at"])))
	var dir = 1.0 if h.away else -1.0
	var move = Callable()
	match s["how"]:
		"wince":     # thrown back and to the side, eyes shut in red, then up again
			move = func(f):
				var e = min(1.0, f * 9.0) * pow(1.0 - f, 1.7)
				_pose(h, Vector2(0.075 * dir, -0.05 * away) * k * e, 0.19 * k * e, 0.13 * dir * k * e, Color(1.0 + 0.9 * e * k, 1.0 - 0.6 * e * min(1.0, k), 1.0 - 0.65 * e * min(1.0, k)))
		"gloat":     # leans in over the table and nods twice, lit in gold
			move = func(f):
				var e = smoothstep(0.0, 0.22, f) * (1.0 - smoothstep(0.7, 1.0, f))
				var nod = sin(f * TAU * 2.0) * e
				_pose(h, Vector2(-0.02 * dir * e, 0.022 * nod) * k, 0.14 * k * e, -0.045 * dir * k * e + 0.02 * nod, Color.WHITE.lerp(Color(1.5, 1.32, 0.95), e * k))
		"relief":
			move = func(f):
				var e = sin(f * PI)
				_pose(h, Vector2(0, -0.015 * e), 0.05 * e, 0.0, Color.WHITE.lerp(Color(1.05, 1.45, 1.2), e))
		"cheer":     # two hops and a warm light
			move = func(f):
				var e = 1.0 - smoothstep(0.6, 1.0, f)
				var hop = abs(sin(f * TAU)) * e
				_pose(h, Vector2(0, 0.035 * hop * away), 0.1 * smoothstep(0.0, 0.1, f) * e, 0.03 * dir * sin(f * TAU) * e, Color.WHITE.lerp(Color(1.5, 1.35, 1.0), e * min(1.0, f * 8.0)))
		"dread":     # draws back, trembling, and pales
			move = func(f):
				var e = smoothstep(0.0, 0.15, f) * (1.0 - smoothstep(0.7, 1.0, f))
				_pose(h, Vector2(0.03 * dir * e + 0.007 * sin(f * TAU * 11.0) * e, 0.0), 0.09 * e, 0.03 * dir * e, Color.WHITE.lerp(Color(0.74, 0.82, 1.05), e))
		"fall":      # sinks, turns away and goes out
			move = func(f):
				var e = ease(f, 0.35)
				_pose(h, Vector2(0.05 * dir, 0.07) * e, 0.26 * e, 0.2 * dir * e, Color.WHITE.lerp(Color(0.34, 0.33, 0.42), e))
		"triumph":   # rears up, blazes, and stays lit
			move = func(f):
				var up = min(1.0, f * 5.0)
				var e = up * (1.0 - 0.45 * smoothstep(0.25, 1.0, f))
				_pose(h, Vector2(0, -0.02 * e), 0.2 * e, -0.05 * dir * e, Color.WHITE.lerp(Color(1.75, 1.5, 1.05), e))
	t.tween_method(move, 0.0, 1.0, TIME[s["how"]])
	if not s["how"] in ["fall", "triumph"]:
		t.tween_callback(func(): _pose(h, Vector2.ZERO, 0.0, 0.0, Color.WHITE))

static func _pose(h, lean: Vector2, swell: float, turn: float, flush: Color):
	if is_instance_valid(h):
		h.lean = lean
		h.swell = swell
		h.turn = turn
		h.flush = flush
		h.queue_redraw()

# How a hero stands once the battle is over (a redraw of the result).
static func rest(h, over: bool, won: bool):
	if h.mate != null:
		rest(h.mate, over, won)
	if over and Drama.on():
		var dir = 1.0 if h.away else -1.0
		if won:
			_pose(h, Vector2(0, -0.011), 0.11, -0.0275 * dir, Color(1.41, 1.27, 1.03))
		else:
			_pose(h, Vector2(0.05 * dir, 0.07), 0.26, 0.2 * dir, Color(0.34, 0.33, 0.42))
