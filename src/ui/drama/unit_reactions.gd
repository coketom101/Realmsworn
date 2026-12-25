extends RefCounted
# Units that react to the fight round them:
#   brace   a unit about to be struck sets itself just before the blow
#   knock   a unit that lives through a heavy blow is thrown back by it (blow_weight.gd)
#   flinch  the units beside a big hit or a death recoil from it, and so does a unit whose Barrier ate the blow
#   roar    the unit that killed an enemy rears up; cheer: its allies hop
#   slump   a unit at a third of its Health or less sags and breathes hard until it is healed (rise)
# steps() is pure (tests/suites/game_drama.gd). The rest moves only the unit's slot (battle_board._unit_slot), never
# the card in it: lunges, hits, slides and hovers all move the card, so the two never fight over it. No redraws.
const Drama = preload("res://src/ui/drama/drama.gd")
const BIG = 5            # a hit this big makes the units beside it flinch
const KNOCK = {2: 16.0, 3: 30.0}   # px, by the weight of the blow (heavy, giant)
const LOW = 0.34         # this part of its full Health or less: it slumps
const LOW_MIN = 3        # units with less full Health than this never do (a 1-Health token is not hurt)
const MAX_FLINCH = 4
const MAX_CHEER = 5
const TIME = {"brace": 0.36, "knock": 0.5, "flinch": 0.42, "roar": 0.62, "cheer": 0.6, "slump": 0.5, "rise": 0.4}

static func low(health, full_health) -> bool:
	return int(full_health) >= LOW_MIN and int(health) > 0 and float(health) <= max(1.0, float(full_health) * LOW)

# ---------- the plan (pure) ----------

# Adds the reactions to a finished plan (its times are settled by then). before/after: BattleFx.snapshot.
static func steps(before, after, events, out, full) -> Array:
	if not full or not Drama.on():
		return out
	var units = after.get("units", {})
	var was = before.get("units", {})
	var react = []
	var hurt_at = {}      # uid -> when it is first hit or dies
	for s in out:
		if s["anim"] in ["hit", "death"] and not s.has("how"):
			hurt_at[s["uid"]] = min(float(hurt_at.get(s["uid"], INF)), float(s["at"]))
	# braced for the blow, and shaken by one that a Barrier ate
	var braced = {}
	var eaten = {}
	for e in events:
		if e.get("t") == "strike" and e.has("dst") and int(e.get("amount", 1)) <= 0:
			eaten[[e["src"], e["dst"]]] = true
	for s in out:
		if s["anim"] != "lunge" or not s.has("target") or s.get("blade", false):
			continue
		var uid = s["target"]
		var thrown = float(KNOCK.get(int(s.get("blow", 1)), 0.0))
		if units.has(uid) and thrown > 0.0 and not eaten.has([s["uid"], uid]):
			react.append({"anim": "react", "how": "knock", "uid": uid, "at": float(s["at"]) + 0.13, "dir": 1 if int(uid) % 2 else -1, "far": thrown})
		if units.has(uid) and not braced.has(uid) and int(s.get("blow", 1)) > 0:   # nobody braces for a tap
			braced[uid] = true
			react.append({"anim": "react", "how": "brace", "uid": uid, "at": float(s["at"]), "dir": 1})
			if eaten.has([s["uid"], uid]):
				react.append({"anim": "react", "how": "flinch", "uid": uid, "at": float(s["at"]) + 0.14, "dir": -1 if int(uid) % 2 else 1})
	# the units beside a big hit or a death
	var flinched = {}
	for s in out:
		if flinched.size() >= Drama.pieces(MAX_FLINCH):
			break
		if s["anim"] == "summon" or not ((s["anim"] == "hit" and int(s.get("amount", 0)) >= BIG and int(s.get("blow", 2)) >= 2) or (s["anim"] == "death" and not s.has("how"))):
			continue
		var me = was.get(s["uid"], units.get(s["uid"], {}))
		if me.is_empty():
			continue
		for uid in units:
			var u = units[uid]
			if not was.has(uid) or flinched.has(uid) or flinched.size() >= Drama.pieces(MAX_FLINCH) or int(u["side"]) != int(me["side"]):
				continue
			var gap = int(was[uid].get("slot", 0)) - int(me.get("slot", 0))
			if abs(gap) != 1 or abs(float(hurt_at.get(uid, INF)) - float(s["at"])) < 0.3:
				continue
			flinched[uid] = true
			react.append({"anim": "react", "how": "flinch", "uid": uid, "at": float(s["at"]) + 0.02, "dir": sign(gap)})
	# a kill: the killer rears up, its allies cheer (once a side, as the first of its enemies falls)
	for side in range(2):
		var first = null
		for s in out:
			if s["anim"] == "death" and not s.has("how") and int(s["side"]) != side and (first == null or float(s["at"]) < float(first["at"])):
				first = s
		if first == null:
			continue
		var killer = -1
		for s in out:
			if s["anim"] == "lunge" and s.get("target", -2) == first["uid"] and units.has(s["uid"]):
				killer = s["uid"]
			elif s["anim"] == "zap" and s.get("uid", -2) == first["uid"] and killer == -1 and units.has(s.get("src", -1)):
				killer = s["src"]
		var at = float(first["at"]) + 0.3
		if killer != -1:
			react.append({"anim": "react", "how": "roar", "uid": killer, "at": at, "dir": 1})
		var n = 0
		for uid in units:
			var u = units[uid]
			if int(u["side"]) != side or uid == killer or not was.has(uid) or n >= Drama.pieces(MAX_CHEER) or low(u["health"], u.get("max", 0)):
				continue
			react.append({"anim": "react", "how": "cheer", "uid": uid, "at": at + 0.06 + 0.07 * n, "dir": 1 if n % 2 == 0 else -1})
			n += 1
	# sagging as it is hurt low, standing up again as it is healed
	for uid in units:
		if not was.has(uid):
			continue
		var now_low = low(units[uid]["health"], units[uid].get("max", 0))
		var was_low = low(was[uid]["health"], was[uid].get("max", 0))
		if now_low == was_low:
			continue
		var at = 0.0
		for s in out:
			if s["anim"] in ["hit", "heal"] and s.get("uid", -1) == uid:
				at = max(at, float(s["at"]))
		react.append({"anim": "react", "how": "slump" if now_low else "rise", "uid": uid, "at": at + 0.1, "dir": 1 if int(uid) % 2 else -1})
	for r in react:
		r["side"] = int(units[r["uid"]]["side"])
	return out + react

# ---------- moving a slot ----------
# Several reactions may run on one slot at once: each keeps its own part {at, rot, size} and the slot shows their sum.

static func _pose(slot, key, offset: Vector2, rot := 0.0, grow := Vector2.ONE):
	if not is_instance_valid(slot):
		return
	var st = slot.get_meta("pose") if slot.has_meta("pose") else {"base": slot.position, "put": slot.position, "parts": {}}
	if slot.position != st["put"]:
		st["base"] = slot.position   # its row was laid out again
	if offset == Vector2.ZERO and rot == 0.0 and grow == Vector2.ONE:
		st["parts"].erase(key)
	else:
		st["parts"][key] = [offset, rot, grow]
	var at = st["base"]
	var turn = 0.0
	var size = Vector2.ONE
	for k in st["parts"]:
		var p = st["parts"][k]
		at += p[0]
		turn += p[1]
		size *= p[2]
	slot.pivot_offset = slot.size / 2
	slot.position = at
	slot.rotation_degrees = turn
	if slot.has_meta("breathes"):
		slot.set_meta("pose_scale", size)   # CardWeight.breathe writes the slot's scale every frame
	else:
		slot.scale = size
	st["put"] = slot.position
	slot.set_meta("pose", st)

# Moves a slot sideways from outside (a row making room for a dragged card, card_pull.gd) without its reactions taking
# that for a new layout.
static func shift(slot, dx: float):
	slot.position.x += dx
	if slot.has_meta("pose"):
		var st = slot.get_meta("pose")
		st["base"].x += dx
		st["put"].x += dx
		slot.set_meta("pose", st)

# How a unit at rest stands: upright, or sagging while it is low on Health. k: 0 upright .. 1 sagging.
static func _sag(slot, uid, k: float):
	var d = 1.0 if int(uid) % 2 else -1.0
	_pose(slot, "rest", Vector2(0, 4.0 * k), 2.4 * d * k, Vector2(1.0 + 0.015 * k, 1.0 - 0.035 * k))

static func rest(slot, uid, health, full_health):
	if Drama.on() and low(health, full_health):
		slot.set_meta("tired", true)
		_sag(slot, uid, 1.0)

static func play(w, s):
	if not is_instance_valid(w) or not w.is_inside_tree() or not (w.get_parent() is Control):
		return
	var slot = w.get_parent()
	var how = str(s["how"])
	var uid = s["uid"]
	var d = float(s.get("dir", 1))
	var side = int(s.get("side", 0))
	var up = -1.0 if side == 0 else 1.0      # towards the middle of the table
	var t = Drama.tween(slot)
	if how == "slump":
		_sag(slot, uid, 0.0)                 # it stands until the blow lands
	elif how == "rise":
		_sag(slot, uid, 1.0)
	t.tween_interval(float(s["at"]))
	var time = float(TIME[how])
	var move = Callable()
	match how:
		"brace":      # down and wide, holds while the blow lands, then up again
			move = func(k):
				var e = min(1.0, k * 3.2) * (1.0 - smoothstep(0.62, 1.0, k))
				_pose(slot, "brace", Vector2(0, -3.0 * up * e), 0.0, Vector2(1.0 + 0.07 * e, 1.0 - 0.09 * e))
		"knock":      # flung back towards its owner, then it drags itself into line again
			var far = float(s.get("far", 16.0))
			move = func(k):
				var e = min(1.0, k * 7.0) * pow(1.0 - k, 1.4)
				_pose(slot, "knock", Vector2(0.15 * far * d * e, -far * up * e), 0.28 * far * d * e, Vector2(1.0 + 0.04 * e, 1.0 - 0.05 * e))
		"flinch":     # jerks away and leans, then settles back
			move = func(k):
				var e = min(1.0, k * 6.0) * pow(1.0 - k, 1.6)
				_pose(slot, "flinch", Vector2(13.0 * d * e, -4.0 * up * e), 6.5 * d * e, Vector2(1.0 - 0.05 * e, 1.0 - 0.02 * e))
		"roar":       # rears up towards the enemy
			move = func(k):
				var e = sin(PI * min(1.0, k * 1.25)) if k < 0.8 else 0.0
				_pose(slot, "roar", Vector2(0, 15.0 * up * e), 1.6 * sin(k * TAU * 5.0) * e, Vector2.ONE * (1.0 + 0.13 * e))
		"cheer":      # two hops
			move = func(k):
				var hop = abs(sin(k * TAU)) * (1.0 - 0.45 * k)
				_pose(slot, "cheer", Vector2(0, -11.0 * hop), 3.5 * d * sin(k * TAU) * (1.0 - k), Vector2(1.0 - 0.03 * hop, 1.0 + 0.05 * hop))
		"slump":
			move = func(k): _sag(slot, uid, smoothstep(0.0, 1.0, k))
		"rise":
			move = func(k): _sag(slot, uid, 1.0 - smoothstep(0.0, 1.0, k))
	t.tween_method(move, 0.0, 1.0, time)
	if not how in ["slump", "rise"]:
		t.tween_callback(func(): _pose(slot, how, Vector2.ZERO))

# A unit thrown up by something heavy landing beside it (card_entrance.gd's wave carries the card itself): its slot
# rocks away from the blow and lands with a small bounce.
static func rock(w, away: float, amount: float, at: float):
	if not Drama.on() or not is_instance_valid(w) or not w.is_inside_tree() or not (w.get_parent() is Control):
		return
	var slot = w.get_parent()
	var t = Drama.tween(slot)
	t.tween_interval(at)
	t.tween_method(func(k):
		var e = sin(PI * min(1.0, k * 1.6)) if k < 0.625 else -0.22 * sin(PI * (k - 0.625) / 0.375)
		_pose(slot, "rock", Vector2(4.0 * away * amount * e, 0), 5.0 * away * amount * e, Vector2(1.0, 1.0 + (0.0 if k < 0.625 else 0.18 * amount * e))), 0.0, 1.0, 0.44)
	t.tween_callback(func(): _pose(slot, "rock", Vector2.ZERO))
