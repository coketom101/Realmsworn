extends CanvasLayer
# Instant replay (Thomas, 2026-12-22): after a win the best moment of the fight plays again at half speed between two
# black bars, then the way on goes on by itself. Any tap, click or key skips it.
#   note(ui, plan)    battle_screen calls it for every move: keeps the battle's best one (score, pure)
#   offered(ui)       a moment there is to show, for the WATCH AGAIN button on the victory screen
#   wanted(ui)        whether it plays by itself: only a great moment, and not after two battles in a row (bosses may)
#   start(ui, then)   plays it; `then` is called behind the closing bars
# How: the battle is a seed and a list of moves, so a copy of it is rebuilt up to the moment (a few moves per frame,
# behind the bars) and main shows that copy for a while. The real battle is kept aside untouched and put back before
# anything else happens; what the screen remembers of it (KEPT) with it. Saves, records, goals and the History panel
# never see the copy.
# Settings > Gameplay "Instant replay": auto, button or off. Only the real game plays one (main.replay_on), and only
# with full battle effects.
const Drama = preload("res://src/ui/drama/drama.gd")
const Combat = preload("res://src/engine/combat.gd")
const Scars = preload("res://src/ui/drama/board_scars.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")

const LEAST = 4.0          # worth a button
const GREAT = 10.0         # worth playing by itself
const SLOW = 0.5           # of the battle's own speed
const SHUT = 0.2           # the bars close, and open again
const BEFORE = 0.55        # the table as it was, before the move
const AFTER = 0.4
const LONGEST = 9.0        # seconds of the move itself
const SLICE_MS = 7         # rebuilding the battle, per frame
# main's memory of what it last drew, put back afterwards
const KEPT = ["fx_game", "fx_seen", "fx_before", "last_fx_plan", "board_game", "board_seen", "board_log", "board_before", "message", "last_health", "last_nexus",
	"seen_units", "log_seen", "over_sounded", "stack_seen", "fx_end_ms", "fx_core_end_ms", "plates_lit", "tokens_seen", "watching", "deck_view_open", "board_history_open", "show_log"]

static var best = {}       # {"serial", "score", "from", "to", "round", "title"}: moves from..to of the battle's history
static var ringed = {}     # what the timing rings took off the enemy Nexus in the fight just shown: {"was", "now"} (timing_ui.gd)
static var _seen_moves = 0
static var _serial = -1
static var _ran_last = false

# ---------- the best moment ----------
# How good a move was for `me`: {"score", "title"} (pure). before: BattleFx.snapshot before it.
static func score(plan, before, me: int) -> Dictionary:
	var fallen = 0
	var worth = 0.0
	var nexus = 0
	var levels = 0
	var ult = ""
	for s in plan:
		match s["anim"]:
			"death":
				if int(s["side"]) != me and not s.has("how"):
					fallen += 1
					worth += 2.0 + 0.8 * int(s.get("weight", 0)) + (2.0 if before.get("units", {}).get(s["uid"], {}).get("champ", false) else 0.0)
			"nexus_hit":
				if int(s["side"]) != me:
					nexus += int(s["amount"])
			"level_up":
				if int(before.get("units", {}).get(s["uid"], {"side": me})["side"]) == me:
					levels += 1
			"ultimate":
				if int(s["side"]) == me:
					ult = str(s.get("name", ""))
			"guard_break":
				if int(s["side"]) != me:
					worth += 4.0
	var hurt = 8.0 * clampf(float(nexus) / maxf(1.0, float(before.get("nexus", [1, 1])[1 - me])), 0.0, 1.0)   # of what it had left
	var total = worth * (1.0 + 0.15 * maxi(0, fallen - 1)) + hurt + 5.0 * levels + (6.0 if ult != "" else 0.0)
	var title = "WHAT A MOVE"
	if ult != "":
		title = ult.to_upper()
	elif fallen >= 2:
		title = ["DOUBLE KILL", "TRIPLE KILL", "FOUR AT ONCE"][mini(fallen, 4) - 2] if fallen <= 4 else "%d FALLEN" % fallen
	elif levels > 0:
		title = "LEVEL UP"
	elif nexus > 0 and hurt >= worth:
		title = "%d TO THE NEXUS" % nexus
	return {"score": total, "title": title}

static func note(ui, plan):
	var moves = ui.game.history.size()
	var rings = ringed
	ringed = {}
	if _serial != ui.battle_serial:
		_serial = ui.battle_serial
		best = {}
		_seen_moves = moves
	var from = mini(_seen_moves, moves)
	_seen_moves = moves
	if not best.is_empty() and int(best["to"]) > moves:
		best = {}      # that move was taken back
	if plan.is_empty() or moves <= from or ui.game.phase in ["over", "mulligan"]:
		return         # (the last blow has only just been seen)
	var before = ui.fx_before
	if not rings.is_empty() and rings["was"] > rings["now"] and before.has("nexus"):   # its blows are not in this plan
		before = before.duplicate()
		before["nexus"] = before["nexus"].duplicate()
		before["nexus"][1 - ui.ME] = rings["was"]
		plan = plan + [{"anim": "nexus_hit", "side": 1 - ui.ME, "at": 0.0, "amount": rings["was"] - rings["now"]}]
	var s = score(plan, before, ui.ME)
	if s["score"] >= LEAST and s["score"] >= float(best.get("score", 0.0)):
		best = {"serial": _serial, "score": s["score"], "title": s["title"], "from": from, "to": moves, "round": int(ui.fx_before.get("round", 1))}

static func offered(ui) -> bool:
	return ui.replay_on() and ui.game != null and ui.game.phase == "over" and ui.game.winner == ui.ME and not ui.watching and ui.ai_enabled \
		and ui.tutorial == null and not ui.battle_config.has("puzzle") and best.get("serial", -1) == ui.battle_serial and int(best["to"]) <= ui.game.history.size() \
		and ui.effects_level() == "full" and ui.screen == "combat" and ui.card_zoom == null and not ui.battle_menu_open

# Asked once, when a battle is won.
static func wanted(ui) -> bool:
	var last = _ran_last
	_ran_last = false
	if not offered(ui) or not Drama.on() or ui.replay_mode() != "auto" or float(best["score"]) < GREAT:
		return false
	if last and ui.battle_boss == "":
		return false
	_ran_last = true
	return true

# ---------- playing it ----------
var ui = null
var then = Callable()
var moment = {}
var kept = {}
var real = null
var copy = null
var speed = 1.0
var done = false
var bars = null

static func start(host, next: Callable) -> bool:
	if not offered(host) or host.instant_replay != null:
		return false
	var r = new()
	r.name = "InstantReplay"
	r.ui = host
	r.then = next
	r.moment = best.duplicate()
	r.layer = 60
	host.instant_replay = r
	host.add_child(r)
	r._run()
	return true

func _run():
	bars = Bars.new()
	bars.title = str(moment["title"])
	bars.line = "BEST MOMENT  ·  ROUND %d" % int(moment["round"])
	bars.hint = "Tap to skip" if UITheme.touch else "Click or press a key to skip"
	bars.set_anchors_preset(Control.PRESET_FULL_RECT)
	bars.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bars)
	ui.sfx("vs_whoosh")
	await _bars_to(1.0)
	if done:
		return
	if ui.screen != "combat" or not await _build():   # (the battle was left while the bars closed)
		_finish()
		return
	_swap_in()
	await _bars_to(0.0)
	await _wait(BEFORE)
	if done:
		return
	for a in real.history.slice(int(moment["from"]), int(moment["to"])):
		if not copy.apply(a):
			_finish()
			return
	ui._refresh()
	await _wait(minf(LONGEST, ui.BattleFx.duration(ui.last_fx_plan) / clampf(ui.BattleFx.speed, 0.25, 8.0)) + AFTER)
	if done:
		return
	await _bars_to(1.0)
	_finish()

func _wait(time: float):
	while not done and time > 0.0:   # on the animations' own clock (hit-stops hold it too)
		await get_tree().process_frame
		time -= get_process_delta_time()

func _bars_to(k: float):
	if done:
		return
	var t = bars.create_tween()
	t.tween_property(bars, "shut", k, SHUT).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN if k > 0.5 else Tween.EASE_OUT)
	while not done and t.is_valid() and t.is_running():
		await get_tree().process_frame

# The battle again from its seed, up to the move. False: it did not come out the same (then nothing is shown).
func _build() -> bool:
	real = ui.game
	if real == null or (ui.run != null and not ui.run.state.get("combat", {}).has("seed")):
		return false
	var cfg = ui.run.encounter_config() if ui.run != null else ui.battle_config
	copy = Combat.new(ui.db, int(ui.run.state["combat"]["seed"]) if ui.run != null else ui.seed_used)
	copy.setup(cfg)
	var since = Time.get_ticks_msec()
	for a in real.history.slice(0, int(moment["from"])):
		if done or not copy.apply(a):
			return false
		if is_inside_tree() and Time.get_ticks_msec() - since > SLICE_MS:
			await get_tree().process_frame
			since = Time.get_ticks_msec()
	return not done and copy.phase != "over" and ui.screen == "combat" and is_same(ui.game, real)

func _swap_in():
	for k in KEPT:
		var v = ui.get(k)
		kept[k] = v.duplicate() if v is Array or (v is Dictionary) else v
	kept["scars"] = Scars.marks.duplicate(true)
	speed = ui.BattleFx.speed
	ui.BattleFx.speed = speed * SLOW
	ui.watching = true
	ui.deck_view_open = false
	ui.board_history_open = false
	ui.show_log = false
	ui.message = ""
	ui.game = copy
	ui.fx_before = {}
	ui._reset_animation_memory()
	ui._refresh()

func _put_back():
	if kept.is_empty():
		return
	ui.BattleFx.speed = speed
	ui.game = real
	for k in KEPT:
		ui.set(k, kept[k])
	Scars.marks = kept["scars"]
	kept = {}

# Everything is as it was before the replay; then the way on (or the victory screen again).
func _finish():
	if done:
		return
	done = true
	bars.shut = 1.0
	_put_back()
	ui.instant_replay = null
	if is_same(ui.game, real) and ui.screen == "combat":
		if then.is_valid():
			then.call()
		else:
			ui._refresh()
	var t = bars.create_tween()
	t.tween_interval(0.05)
	t.tween_property(bars, "modulate:a", 0.0, 0.25)
	t.tween_callback(queue_free)
	bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process_input(false)

func skip():
	if real == null:
		real = ui.game
	_finish()

func _input(event):
	if done:
		return
	if (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed):
		get_viewport().set_input_as_handled()
		skip()
	elif event is InputEventKey or event is InputEventMouse:
		get_viewport().set_input_as_handled()   # nothing on the table answers while it plays

func _exit_tree():
	if not done and ui != null and is_instance_valid(ui):
		done = true
		_put_back()
		ui.instant_replay = null

# Two black bars (shut 0: a letterbox, 1: closed), a gold hairline on each, the moment's name in the lower one.
class Bars extends Control:
	const BAR = 0.095
	var title = ""
	var line = ""
	var hint = ""
	var shut = 0.0:
		set(v):
			shut = v
			queue_redraw()
	var age = 0.0

	func _ready():
		resized.connect(queue_redraw)

	func _process(delta):   # the dot beside the name blinks, once a second
		var was = int(age * 2.0)
		age += delta
		if int(age * 2.0) != was:
			queue_redraw()

	func _draw():
		var h = maxf(46.0, size.y * BAR)
		var b = lerpf(h, size.y / 2.0 + 1.0, shut)
		var gold = Color(1.0, 0.82, 0.45)
		draw_rect(Rect2(0, 0, size.x, b), Color(0.01, 0.01, 0.02))
		draw_rect(Rect2(0, size.y - b, size.x, b), Color(0.01, 0.01, 0.02))
		for y in [b, size.y - b]:
			draw_line(Vector2(0, y), Vector2(size.x, y), Color(gold, 0.55), 1.5)
		var small = UITheme.ui_font(700, 3)
		var big = UITheme.display(700)
		var fs = 26 if size.x > 700.0 else 20
		var y = size.y - h / 2.0
		var narrow = size.x < 900.0
		if int(age * 2.0) % 2 == 0:
			draw_circle(Vector2(26, h / 2.0), 5.0, Color(0.95, 0.25, 0.2))
		draw_string(small, Vector2(42, h / 2.0 + 5), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, gold)
		var w = big.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(big, Vector2(24.0 if narrow else (size.x - w) / 2.0, y + fs * 0.36), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 0.95, 0.85))
		var hw = small.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		var at = Vector2(size.x - hw - 24, h / 2.0 + 5) if narrow else Vector2(size.x - hw - 24, y + 5)
		draw_string(small, at, hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.75, 0.78, 0.86))
