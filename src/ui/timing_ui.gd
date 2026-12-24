extends Control
# Perfect timing on the battle table (rules: src/engine/timing.gd). When a fight starts, a ring closes over each pair in
# the lanes, left to right; a tap anywhere (mouse, finger, Space or Enter) as it meets its circle makes your unit hit
# harder, or takes part of an enemy's blow away while you defend. No tap, or a bad one, is the blow as it always was.
#
# One of these lives on main for one fight (main.timed_fight). The fight is one move of the battle, so nothing is
# applied before the last blow: after each one, a copy of the battle plays the fight with the results so far and the
# strikes of that pair are shown from it (later taps can't change earlier pairs). At the end the pass goes in with all
# the results, and the redraw leaves out the blows already seen (shown_events) and carries on with deaths and effects.
const BattleFx = preload("res://src/ui/battle_fx.gd")
const Juice = preload("res://src/ui/battle_juice.gd")
const Haptics = preload("res://src/ui/haptics.gd")
const InstantReplay = preload("res://src/ui/drama/instant_replay.gd")
const KeyBindings = preload("res://src/ui/key_bindings.gd")
const Timing = preload("res://src/engine/timing.gd")
const TouchInput = preload("res://src/ui/touch_input.gd")
const Monster = preload("res://src/engine/monster.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")

const HIT_COL = Color("#ffcf5a")     # your blow
const GUARD_COL = Color("#6fc3ff")   # an enemy's blow you brace for
const LEAD = 0.7            # from the start of the fight to the first blow, seconds
const GAP = {1: 0.52, 2: 0.4, 3: 0.33}   # between blows at 1x, 2x and 3x
const QUICK_GAP = 0.2       # after a blow without a ring (a Volley's blades)
const TAIL = 0.4            # after the last blow, before the deaths
const RING_TIME = 0.6       # how long a ring takes to close
const PERFECT_IN = [-0.07, 0.08]   # seconds around the blow; a little kinder after it (screens and fingers lag)
const GOOD_IN = [-0.15, 0.17]
const EASY = 1.7            # the "easier" setting: both windows this much wider before the blow
const EASY_LATE = 1.3       # and after it (the unit waits at its target for a late tap)
const EARLY_FROM = -0.32    # a tap from here to the good window is too early and spends the blow (no drumming)
const HINT_HITS = 4         # the line of help shows until this many taps were in time
const LEARN = 1.5           # until then everything is this much slower
const LAG_TOUCH = 0.045     # a phone shows the ring and hears the finger this much late, until it knows better:
const LAG_MAX = 0.1         # the middle one of your last LAG_KEEP taps says how late this device really is
const LAG_KEEP = 24
const LAG_FROM = 6          # taps it takes to say so
const TOO_LATE = 0.45       # a tap this soon after a blow you missed was meant for it
const QUIET_FIGHTS = 5      # after this many fights in a row without one tap, the off switch is pointed out once
const STEPS = ["lunge", "clash", "hit", "nexus_hit", "kw", "part_hit", "monster_hit", "react"]   # of a pair's plan: the rest waits for the end

var ui = null
var action = {}
var then = Callable()
var game = null
var step = 0            # the battle's move this fight is (anything else happening drops it)
var beats = []          # {i, uid, to, guard, ring, at, tap (-1 none yet), done}
var hits = []           # the results, one per pair of Combat.attacks
var shown = {}          # what the board shows now (BattleFx.snapshot)
var pairs = {}          # pair -> true once its strikes were shown
var easy = false
var slow = 1.0          # LEARN in your first fights
var lag = 0.0           # how late this device shows and hears things (lag_of)
var offs = []           # how far each tap was from its blow, before the lag is taken off
var t = 0.0
var ticks = 0
var end_at = -1.0
var tapped = 0
var layer = null        # the animations' layer and the rings' one, both on the battle page
var rings = null
var over = false

# ---------- pure parts (tests/suites/perfect_timing.gd) ----------
# What a tap `off` seconds from the blow is worth: PERFECT, GOOD, NONE (too early: spent), or -1 (not meant for it).
static func judge(off: float, is_easy: bool) -> int:
	var early = EASY if is_easy else 1.0
	var late = EASY_LATE if is_easy else 1.0
	if off >= PERFECT_IN[0] * early and off <= PERFECT_IN[1] * late:
		return Timing.PERFECT
	if off >= GOOD_IN[0] * early and off <= GOOD_IN[1] * late:
		return Timing.GOOD
	if off < 0.0 and off >= EARLY_FROM and not is_easy:
		return Timing.NONE
	return -1

static func late_by(is_easy: bool) -> float:
	return GOOD_IN[1] * (EASY_LATE if is_easy else 1.0)

# How late a device is, from how far your last taps were from their blows. A hand that taps on what it sees is late by
# exactly that; one that taps early is not "early hardware", so it never goes below 0.
static func lag_of(taps, touch: bool) -> float:
	var known = taps.filter(func(x): return typeof(x) in [TYPE_FLOAT, TYPE_INT]) if typeof(taps) == TYPE_ARRAY else []
	if known.size() < LAG_FROM:
		return LAG_TOUCH if touch else 0.0
	known.sort()
	return clampf(float(known[known.size() / 2]), 0.0, LAG_MAX)

# When each blow lands. extra: pair -> seconds its own later strikes take (Double Attack).
static func schedule(blows: Array, battle_speed: float, extra: Dictionary = {}, slower = 1.0) -> Array:
	var gap = GAP.get(clampi(int(round(battle_speed)), 1, 3), GAP[1]) * slower
	var out = []
	var at = LEAD * slower
	for b in blows:
		var beat = b.duplicate()
		beat["at"] = at
		beat["tap"] = -1
		beat["done"] = false
		out.append(beat)
		at += (gap if b["ring"] else QUICK_GAP) + float(extra.get(b["i"], 0.0))
	return out

# The strikes of each pair in a fight's fx: {pair: {"strikes": [...], "nexus": [a, b]}}; a pair that never came to blows
# (the battle ended, a unit fell to an earlier pair) is not there.
static func by_pair(events: Array) -> Dictionary:
	var out = {}
	var now = -1
	for e in events:
		match e.get("t"):
			"blow":
				now = int(e["i"])
				out[now] = {"strikes": [], "fx": [], "nexus": []}
			"blow_end":
				out[now]["nexus"] = e["nexus"]
				now = -1
			"strike", "part_hit", "monster_hit":   # part_hit: the blow landed on a giant's part (giant_ui.gd puts it there)
				if now >= 0:
					out[now]["fx"].append(e)
					if e["t"] == "strike":
						out[now]["strikes"].append(e)
	return out

# How many blows follow one another in a pair (a blocker's answer lands with the attacker's strike).
static func blow_count(strikes: Array) -> int:
	var n = 0
	var prev = {}
	for e in strikes:
		var counter = prev.has("dst") and e.has("dst") and prev["dst"] == e["src"] and prev["src"] == e["dst"]
		prev = {} if counter else e
		n += 0 if counter else 1
	return n

# The board after a pair's strikes, for the plan of its animations. The fallen stay until the end, at 0.
static func after_strikes(before: Dictionary, pair: Dictionary) -> Dictionary:
	var after = before.duplicate(true)
	for e in pair["strikes"]:
		if e.has("dst") and after["units"].has(e["dst"]):
			after["units"][e["dst"]]["health"] = max(0, int(e["hp"]))
		elif e.has("nexus"):
			after["nexus"][e["nexus"]] = int(e["nx"])
	if not pair["nexus"].is_empty():
		after["nexus"] = pair["nexus"].duplicate()
	return after

# The fight's fx with the strikes already seen marked "shown" (BattleFx.plan leaves them out). They are marked in
# place, so nothing that looks at them later shows them again.
static func mark_shown(events: Array, seen: Dictionary):
	var now = -1
	for e in events:
		match e.get("t"):
			"blow":
				now = int(e["i"])
			"blow_end":
				now = -1
			"strike", "timing", "part_hit", "monster_hit":
				if seen.has(now):
					e["shown"] = true

# ---------- the fight ----------
func setup(main_ui, act: Dictionary, done: Callable) -> bool:
	ui = main_ui
	game = ui.game
	action = act
	then = done
	step = game.history.size()
	easy = str(ui.SettingsModel.value(ui.profile.get("settings", {}), "perfect_timing")) == "easy"
	slow = LEARN if int(ui.profile.get("timing_hits", 0)) < HINT_HITS else 1.0
	lag = lag_of(_known_taps().get(_device(), []), TouchInput.is_touch())
	var blows = Timing.blows(game)
	if not blows.any(func(b): return b["ring"]):
		return false
	hits.resize(game.attacks.size())
	hits.fill(Timing.NONE)
	var plain = by_pair(_try().fx)
	var extra = {}
	for i in plain:
		extra[i] = max(0, blow_count(plain[i]["strikes"]) - 1) * BattleFx.strike_gap() / _pace()
	beats = schedule(blows.filter(func(b): return plain.has(b["i"])), ui.battle_speed(), extra, slow)
	if not beats.any(func(b): return b["ring"]):
		return false
	shown = BattleFx.snapshot(game)
	return true

func _ready():
	name = "TimingRings"
	mouse_filter = Control.MOUSE_FILTER_STOP   # no card under the pointer opens its details over the rings
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui._hide_inspect()
	var note = ui.screen_root.find_child("AnswerWindow", true, false)
	if note != null:
		note.visible = false   # "start the fight" is answered, and it lies over the right-hand lanes
	_clear_the_table()
	layer = _on_page(15)
	rings = Rings.new()
	rings.host = self
	_on_page(16).add_child(rings)
	rings.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ticks = Time.get_ticks_usec()

# Only the rings ask for something now: what the fight will do (skulls and numbers) goes, and the turn button and its
# words step back. finish() draws the page again.
func _clear_the_table():
	ui.preview = {}
	if is_instance_valid(ui.aim):
		ui.aim.queue_redraw()
	for c in [ui.pass_ring_widget, ui.prompt_label]:
		if is_instance_valid(c):
			create_tween().tween_property(c, "modulate:a", 0.25, 0.15)

# Taps are remembered for a finger and for a mouse or key on their own: a save can move between a phone and a PC.
func _device() -> String:
	return "touch" if TouchInput.is_touch() else "keys"

func _known_taps() -> Dictionary:
	var d = ui.profile.get("timing_taps", {})
	return d if typeof(d) == TYPE_DICTIONARY else {}

func _on_page(z: int) -> Control:
	var c = Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.z_index = z
	c.set_meta("fx_layer", true)   # a redraw fades it out with the old page (battle_screen._drop_stale)
	ui.screen_root.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c

# The fight as it would go with the taps so far.
func _try():
	var sim = game.clone()
	var a = action.duplicate()
	a["timing"] = hits.duplicate()
	sim.apply(a)
	return sim

func _pace() -> float:
	return clamp(BattleFx.speed, 0.25, 8.0)

func _process(delta):
	ticks = Time.get_ticks_usec()
	if over:
		return
	if not is_same(ui.game, game) or game.history.size() != step or ui.screen != "combat":
		over = true   # undone, left or restarted: this fight is not on the table any more
		ui.timing_rings = null
		queue_free()
		return
	if not is_instance_valid(layer) or not is_instance_valid(rings) or layer.get_parent() != ui.screen_root:
		finish()      # the page was drawn again (the menu, a turned phone): the blows left land as they are
		return
	t += min(delta, 0.05)   # a slow frame never eats a blow
	for b in beats:
		if b["done"]:
			continue
		if not b.has("off") and t >= b["at"] - BattleFx.LUNGE_IN:
			_charge(b)
		if t >= b["at"] and (b["tap"] != -1 or not b["ring"] or t >= b["at"] + late_by(easy) + lag):
			_land(b)
		break   # one after another
	if end_at >= 0.0 and t >= end_at:
		finish()

# Every press during the fight is a tap on the ring that is closing.
func _input(event):
	if over:
		return
	var pressed = false
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		if event is InputEventMouseButton and event.button_index != MOUSE_BUTTON_LEFT:
			return
		pressed = event.pressed
	elif event is InputEventKey:
		if event.keycode == KEY_ESCAPE:
			return
		if not (event.is_action("ui_accept") or KeyBindings.action_for(event, ui.profile.get("settings", {})) == "confirm"):
			return
		pressed = event.pressed and not event.echo
	else:
		return
	get_viewport().set_input_as_handled()
	if pressed:
		# the press came somewhere in the frame since the last one: count it in the middle of it
		tap(t + clamp((Time.get_ticks_usec() - ticks) / 1000000.0, 0.0, min(0.05, get_process_delta_time())) * 0.5)

var _last_tap = -1.0
func tap(at: float):
	if at - _last_tap < 0.04:
		return   # one finger: the touch and the mouse press made from it
	_last_tap = at
	for b in beats:
		if b["done"] or b["tap"] != -1 or not b["ring"]:
			continue
		var r = judge(at - lag - b["at"], easy)
		if r == -1:
			break
		offs.append(snappedf(at - b["at"], 0.001))
		tapped += 1
		b["tap"] = r
		b["tap_at"] = t
		hits[b["i"]] = r
		if r != Timing.NONE:
			ui.sfx("timing_perfect" if r == Timing.PERFECT else "timing_good")
			Haptics.thump(7.0 if r == Timing.PERFECT else 3.0)
		return
	_say_late()

# A tap that no ring wants, just after one you missed: say what went wrong, or it looks as if the game never heard it.
func _say_late():
	for i in range(beats.size() - 1, -1, -1):
		var b = beats[i]
		if b["done"] and b["ring"]:
			if b["tap"] == -1 and not b.has("late") and t - b["landed"] <= TOO_LATE:
				b["late"] = t
				offs.append(snappedf(t - b["at"], 0.001))
			return

# The attacker reaches its target exactly on the beat and stays there until the blow is judged.
func _charge(b):
	b["off"] = true
	var w = ui.unit_widgets.get(b["uid"])
	if not is_instance_valid(w) or ui.effects_level() != "full":
		return   # reduced motion: no charges
	b["home"] = w.position
	if BattleFx.Drama.on() and int(b["to"]) != -1:   # its target sets itself for the blow (drama/unit_reactions.gd)
		BattleFx.Reactions.play(ui.unit_widgets.get(b["to"]), {"how": "brace", "uid": b["to"], "at": 0.0, "dir": 1, "side": 1 - game.attacking_player})
	var to = _goal(b)
	if to == Vector2.ZERO:
		return
	var reach = ((to - BattleFx._center_of(w)) * 0.6).limit_length(150.0)
	w.z_index = 5
	var tw = create_tween()
	tw.tween_property(w, "position", w.position + reach, max(0.02, b["at"] - t)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	b["tween"] = tw

func _goal(b) -> Vector2:
	if b["to"] == -1:
		var giant = game.players[1 - game.attacking_player].get("giant", {})
		if not giant.is_empty() and int(giant["aim"]) >= 0 and is_instance_valid(ui.giant_widgets.get("painting")):
			return BattleFx._center_of(ui.giant_widgets["painting"].spots[int(giant["aim"])])   # the part you aim at
		if is_instance_valid(ui.monster_widget) and Monster.hunting(game, game.attacking_player):
			return BattleFx._center_of(ui.monster_widget)   # the wild monster you hunt
		var orb = ui.nexus_widgets[1 - game.attacking_player]
		return BattleFx._center_of(orb) if is_instance_valid(orb) else Vector2.ZERO
	var w = ui.unit_widgets.get(b["to"])
	return BattleFx._center_of(w) if is_instance_valid(w) else Vector2.ZERO

# The blow lands: this pair's strikes with the tap's result, taken from a copy of the battle.
func _land(b):
	b["done"] = true
	b["landed"] = t
	var all = by_pair(_try().fx)
	var pair = all.get(b["i"], {"strikes": [], "fx": [], "nexus": []})
	pairs[b["i"]] = true
	var after = after_strikes(shown, pair)
	var steps = BattleFx.plan(shown, after, pair["fx"], ui.effects_level()).filter(func(s): return s["anim"] in STEPS)
	var first = true
	var kept = []
	for s in steps:
		if s.get("how", "") == "brace" and s["anim"] == "react":
			continue        # (it did, as the blow came: _charge)
		if s["anim"] == "lunge" and first:
			first = false   # its charge is already over (_charge)
			continue
		s["at"] = max(0.0, float(s["at"]) - (BattleFx.LUNGE_IN if ui.effects_level() == "full" else 0.0))
		if s.get("size", "") == "huge" and beats.any(func(x): return x["ring"] and not x["done"]):
			s["size"] = "big"   # the widest burst would hide the ring closing beside it
		kept.append(s)
	var w = ui.unit_widgets.get(b["uid"])
	var there = null
	if is_instance_valid(w) and b.has("home"):
		if b.has("tween"):
			b["tween"].kill()
		there = w.position
		w.position = b["home"]   # what the hit does to it (a shake) starts from its own place
	var worn = []           # the heroes wince as their Nexus is struck, and look it (drama/portraits.gd)
	for side in range(2):
		var full_nexus = game.players[side].get("max_nexus", 1)
		worn.append(BattleFx.Portraits.wear_of(shown["nexus"][side], full_nexus))
		if is_instance_valid(ui.hero_widgets[side]):
			ui.hero_widgets[side].wear = BattleFx.Portraits.wear_of(after["nexus"][side], full_nexus)
	BattleFx.play(kept, layer, ui.unit_widgets, {}, ui.nexus_widgets, Callable(), Vector2.ZERO, {}, {"sfx": ui.sfx, "keyword": ui._fx_keyword,
		"heroes": ui.hero_widgets.duplicate(), "worn": worn, "table": ui.table_node, "monster": ui.monster_widget,
		"giants": [{}, ui.giant_widgets.duplicate()] if not ui.giant_widgets.is_empty() else [{}, {}]})
	if there != null:
		w.position = there
		var tw = create_tween()
		tw.tween_property(w, "position", b["home"], BattleFx.LUNGE_OUT / _pace()).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func():
			if is_instance_valid(w):
				w.z_index = 0)
	_blow_sound(after)
	b["change"] = _change(b)
	for uid in after["units"]:
		var u = ui.unit_widgets.get(uid)
		if int(after["units"][uid]["health"]) <= 0 and int(shown["units"][uid]["health"]) > 0 and is_instance_valid(u):
			var fade = create_tween()   # it falls when the fight is over
			fade.tween_interval(0.4)   # after its flash
			fade.tween_property(u, "modulate", Color(0.5, 0.42, 0.48), 0.2)
	shown = after
	# a pair that will not come to blows after this one (the battle is won, its unit fell) loses its ring
	beats = beats.filter(func(x): return x["done"] or all.has(x["i"]))
	if beats.all(func(x): return x["done"]):
		var more = max(0, blow_count(pair["strikes"]) - 1) * BattleFx.strike_gap() / _pace()
		end_at = t + more + (0.05 if shown["nexus"].min() <= 0 else TAIL / max(1.0, ui.battle_speed()))
		_all_perfect()

func _blow_sound(after):
	if after["nexus"][0] < shown["nexus"][0] or after["nexus"][1] < shown["nexus"][1]:
		ui.sfx("explode" if after["nexus"].min() <= 0 else "nexus")
	else:
		ui.sfx("hit")

# How much the tap was worth, for the word beside the ring.
func _change(b) -> int:
	if b["tap"] <= Timing.NONE:
		return 0
	return Timing.worth(game.players[Timing.side_of(game)]["timing"], b["tap"], game.strike_power(game.find_unit(b["uid"])), b["guard"])

# Every blow of a bigger fight on the beat: said out loud, nothing more.
func _all_perfect():
	var with_ring = beats.filter(func(b): return b["ring"])
	if with_ring.size() >= 3 and with_ring.all(func(b): return b["tap"] == Timing.PERFECT):
		var mid = get_viewport_rect().size / 2
		Juice.callout(layer, "ALL PERFECT", mid, 0.05, GUARD_COL if with_ring[0]["guard"] else HIT_COL, 40, ui.effects_level() == "full")
		end_at += 0.35

# The fight goes into the battle with the results there are (Skip and a redraw half way end here too).
func finish():
	if over:
		return
	over = true
	ui.timing_rings = null
	_remember()
	var a = action.duplicate()
	a["timing"] = hits.duplicate()
	if is_same(ui.fx_game, game) and not pairs.is_empty():
		ui.timing_seen = pairs
		# the redraw compares with what the board shows now, so no number or sound comes twice
		for uid in shown["units"]:
			ui.last_health[uid] = shown["units"][uid]["health"]
			if ui.fx_before.get("units", {}).has(uid):
				ui.fx_before["units"][uid]["health"] = shown["units"][uid]["health"]
		ui.last_nexus = shown["nexus"].duplicate()
		if ui.fx_before.has("nexus"):
			InstantReplay.ringed = {"was": int(ui.fx_before["nexus"][1 - ui.ME]), "now": int(shown["nexus"][1 - ui.ME])}
			ui.fx_before["nexus"] = shown["nexus"].duplicate()
	then.call(a)
	queue_free()

# The help line goes once you have the knack; if you never tap, the off switch is pointed out once.
func _remember():
	var good = hits.filter(func(h): return h > Timing.NONE).size()
	if good > 0:
		ui.profile["timing_hits"] = int(ui.profile.get("timing_hits", 0)) + good
	if not offs.is_empty():
		var known = _known_taps().duplicate()
		var mine = known.get(_device(), [])
		known[_device()] = ((mine if typeof(mine) == TYPE_ARRAY else []) + offs).slice(-LAG_KEEP)
		ui.profile["timing_taps"] = known
	var quiet = 0 if tapped > 0 else int(ui.profile.get("timing_quiet", 0)) + 1
	ui.profile["timing_quiet"] = quiet
	if quiet == QUIET_FIGHTS and int(ui.profile.get("timing_hits", 0)) == 0 and ui.toasts != null:
		ui.toasts.say("Don't want to tap in fights? Settings > Gameplay > Perfect timing switches it off.")

# The ring a tap is for now.
func next_ring() -> Variant:
	for b in beats:
		if b["ring"] and b["tap"] == -1 and not b["done"]:
			return b
	return null

# Where a beat's ring sits: on the edge of the attacker that faces the centre line, so the rings stand in one row.
func spot(b) -> Vector2:
	if b.has("spot"):
		return b["spot"]
	var w = ui.unit_widgets.get(b["uid"])
	if not is_instance_valid(w):
		return Vector2.ZERO
	var r = w.get_global_rect()
	b["spot"] = Vector2(r.get_center().x, r.position.y if game.attacking_player == ui.ME else r.end.y)
	return b["spot"]

# The help line stands under your lane, clear of the cards that fight.
func hint_spot() -> Vector2:
	var w = ui.unit_widgets.get(beats[0]["uid"])
	var high = w.size.y if is_instance_valid(w) else 120.0
	return Vector2(get_viewport_rect().size.x / 2, spot(beats[0]).y + high + 44.0)

func hint() -> String:
	if int(ui.profile.get("timing_hits", 0)) >= HINT_HITS:
		return ""
	return "Tap as the ring closes to %s" % ("soften the blow" if beats[0]["guard"] else "hit harder")

# Draws the rings, and the word for each tap.
class Rings extends Control:
	const RADIUS = 30.0
	const FAR = 78.0        # how much wider a ring starts
	const WORD_TIME = 0.75
	var host = null

	func _init():
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_d):
		queue_redraw()

	func _draw():
		if not is_instance_valid(host) or host.beats.is_empty():
			return
		var xf = get_global_transform().affine_inverse()
		for b in host.beats:
			if b["ring"]:
				_ring(b, xf * host.spot(b))
		var line = host.hint()
		if line != "":
			var at = xf * host.hint_spot()
			draw_style_box(UITheme.box(Color(0.012, 0.018, 0.06, 0.82), Color(1, 1, 1, 0.16), 1, 8), Rect2(at.x - 190, at.y - 26, 380, 36))
			_say(UITheme.ui_font(700), line, at, 22, Color.WHITE, 1.0)

	func _ring(b, c: Vector2):
		var col = GUARD_COL if b["guard"] else HIT_COL
		var ring_time = RING_TIME * host.slow
		var left = b["at"] - host.t
		if b["tap"] == -1 and not b["done"]:
			if left > ring_time + 0.25:
				return
			var come = clamp((ring_time + 0.25 - left) / 0.25, 0.0, 1.0)
			if not is_same(b, host.next_ring()):
				come *= 0.35   # one ring at a time: this one comes after it
			var near = clamp(1.0 - left / ring_time, 0.0, 1.0)
			draw_circle(c, RADIUS + 3.0, Color(0.02, 0.03, 0.08, 0.62 * come), true, -1.0, true)
			draw_arc(c, RADIUS, 0, TAU, 48, Color(1, 1, 1, 0.95 * come), 3.5, true)
			if left > 0.0:
				# a dark edge keeps the ring clear of the fire of the blow before it
				draw_arc(c, RADIUS + FAR * left / ring_time, 0, TAU, 64, Color(0.01, 0.01, 0.04, 0.6 * come * near), 8.0 + 5.0 * near, true)
				draw_arc(c, RADIUS + FAR * left / ring_time, 0, TAU, 64, Color(col, come * (0.35 + 0.65 * near)), 3.0 + 4.0 * near, true)
			else:
				draw_circle(c, RADIUS * 0.8, Color(col, 0.55), true, -1.0, true)   # now, or never
			return
		# judged: a flash that opens, and what it was worth
		var since = host.t - float(b.get("tap_at", b["at"]))
		var k = clamp(since / WORD_TIME, 0.0, 1.0)
		if b.has("late"):
			var gone = clamp((host.t - b["late"]) / WORD_TIME, 0.0, 1.0)
			_missed("TOO LATE", c, 1.0 - gone * gone)
			return
		if k >= 1.0 or b["tap"] == -1:
			return
		var fade = 1.0 - k * k
		if b["tap"] == Timing.NONE:
			_missed("TOO EARLY", c, fade)
			return
		var perfect = b["tap"] == Timing.PERFECT
		var out = 1.0 - pow(1.0 - clamp(since / 0.35, 0.0, 1.0), 3.0)
		draw_arc(c, RADIUS + (70.0 if perfect else 34.0) * out, 0, TAU, 64, Color(col, (1.0 - out) * 0.9), 8.0 * (1.0 - out) + 1.0, true)
		if perfect and BattleFx.flashes:
			draw_circle(c, RADIUS * (1.0 - 0.4 * out), Color(1, 1, 1, 0.85 * (1.0 - out)), true, -1.0, true)
			for i in range(8):
				var dir = Vector2.from_angle(TAU * i / 8.0 + 0.2)
				draw_line(c + dir * (RADIUS + 46.0 * out), c + dir * (RADIUS + 18.0 + 70.0 * out), Color(col.lightened(0.4), 1.0 - out), 3.0, true)
		var word = ("PERFECT GUARD" if b["guard"] else "PERFECT") if perfect else ("GUARD" if b["guard"] else "GOOD")
		if int(b.get("change", host._change(b))) > 0:
			word += "  %s%d" % ["-" if b["guard"] else "+", int(b.get("change", host._change(b)))]
		var grow = 1.0 + 0.5 * (1.0 - clamp(since / 0.12, 0.0, 1.0)) if perfect else 1.0
		_say(UITheme.ui_font(800), word, c - Vector2(0, 42 + 12 * k), int((26 if perfect else 20) * grow), col.lightened(0.25), fade)

	func _missed(word: String, c: Vector2, fade: float):
		draw_arc(c, RADIUS, 0, TAU, 48, Color(0.7, 0.7, 0.78, 0.5 * fade), 3.0, true)
		_say(UITheme.ui_font(700), word, c - Vector2(0, 40), 20, Color(0.8, 0.82, 0.9), fade)

	func _say(font, text, at: Vector2, fs: int, col: Color, a: float):
		if font == null:
			font = get_theme_default_font()
		var w = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var p = Vector2(clamp(at.x - w / 2, 6.0, max(6.0, size.x - w - 6.0)), at.y)
		draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 9, Color(0.01, 0.01, 0.04, 0.9 * a))
		draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(col, a))
