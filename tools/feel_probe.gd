extends SceneTree
# Dev tool: how a real battle feels in time (2026-12-12, thread "Raise game feel to a 10").
#   godot --headless --path . --audio-driver Dummy -s tools/feel_probe.gd -- [speed=1x|2x|3x] [seeds=3] [think=0.6]
#       [enc=base:enc_hours] [rounds=6] [verbose] [frames=<dir>] [phone]
# frames=<dir> (under xvfb, not --headless; add --fixed-fps 30) saves every frame as a small JPEG and the moments of
# each redraw in <dir>/redraws.txt, so jumps can be found frame to frame (tools/frame_jumps.py). phone: 2400x1080 touch.
# adv: an adventure battle (the Ashen Road's first stop) instead of enc, and the frames go on for `after` seconds
# (default 8) once it is over, through the result and the pages after it; foe=<n> starts the enemy Nexus at n.
# Runs the real game (main.tscn, in the scene tree, real time, default settings) and plays your side with the normal
# AI through main._do, as a player who looks for `think` seconds once the battle hands the move back. The enemy moves
# at its own pace. Prints, per battle speed:
#   wait      seconds from your move until the battle is yours again (enemy moves, animations, pauses)
#   enemy gap seconds between two enemy moves in a row
#   cut       your moves made while your last move's animations were still playing (the redraw cuts them)
#   early     redraws whose first hit/death/Nexus sound plays before its blow lands on the screen (and by how much)
#   silent    moves (yours or the enemy's) that made no sound; still = moves that drew no animation at all
#   hitch     the longest frame after a move (CPU, headless) and frames over 50 ms
#   overrun   redraws whose effects layer still had something on it after the plan's duration (the game stops
#             waiting then, so a move made in that gap cuts it at full strength); verbose names what was left
#   battle    seconds per battle and per round
const AIPlayer = preload("res://src/ai/ai_player.gd")
const BattleFx = preload("res://src/ui/battle_fx.gd")
var ui
var speed = "1x"
var seeds = 3
var think = 0.6
var enc = "base:enc_hours"
var max_rounds = 6
var verbose = false
var last_render_at = 0.0
var bot = null
var seed_i = 0
var started = 0.0
var my_since = -1.0      # when the battle last became yours (input open), -1 while it is not
var my_moved_at = -1.0   # when you last moved
var since_move = []      # (verbose) what each redraw since your last move animated
var last_hist = 0
var last_render = 0
var last_render_frame = 0
var last_enemy_at = -1.0
var last_frame = 0
var after_move = 0.0     # time of the last move, for the frame hitch window
var stats = {"wait": [], "gap": [], "cut": 0, "cut_s": [], "moves": 0, "enemy": 0, "early": 0, "early_s": [],
	"silent": 0, "still": 0, "hitch": [], "slow_frames": 0, "battle": [], "rounds": [], "renders": 0,
	"do_ms": [], "ai_ms": [], "held": 0, "held_s": [], "enders": {}, "lengths": [], "tails": [], "overrun": [], "overrun_kinds": {}}
var pending_moves = []   # moves since the last redraw: [who, type]
var sound_checks = []    # moves waiting to be heard: [time, who, type]
var last_sound_at = -1.0
var done = false
var frames_dir = ""
var frame_no = 0
var adv = false
var watched = []         # [{t0, dur, anims, layer, leftover}] effects layers of recent redraws
var foe_nexus = 0
var after_s = 8.0
var over_at = -1.0

func _initialize():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("speed="):
			speed = a.get_slice("=", 1)
		elif a.begins_with("seeds="):
			seeds = int(a.get_slice("=", 1))
		elif a.begins_with("think="):
			think = float(a.get_slice("=", 1))
		elif a.begins_with("enc="):
			enc = a.get_slice("=", 1)
		elif a.begins_with("rounds="):
			max_rounds = int(a.get_slice("=", 1))
		elif a == "adv":
			adv = true
		elif a.begins_with("foe="):
			foe_nexus = int(a.get_slice("=", 1))
		elif a.begins_with("after="):
			after_s = float(a.get_slice("=", 1))
		elif a == "verbose":
			verbose = true
		elif a.begins_with("frames="):
			frames_dir = a.get_slice("=", 1)
			DirAccess.make_dir_recursive_absolute(frames_dir)
		elif a == "phone":
			var TouchInput = load("res://src/ui/touch_input.gd")
			TouchInput.force = true
			TouchInput.force_phone = true
			DisplayServer.window_set_size(Vector2i(2400, 1080))
			root.size = Vector2i(2400, 1080)
			root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
			root.content_scale_size = TouchInput.layout_size(Vector2i(2400, 1080))
	ui = load("res://src/ui/main.tscn").instantiate()
	ui.save_root = "user://feel_probe_profiles"
	ui.warmup_live = true   # the screens compile in the background as in the real game (src/ui/script_warmup.gd)
	root.add_child(ui)

func _now() -> float:
	return Time.get_ticks_usec() / 1000000.0

func _start():
	ui.profile["settings"]["battle_speed"] = speed
	ui.profile["settings"]["enemy_pace"] = "normal"
	ui.profile["settings"]["effects"] = "full"
	ui.profile["settings"]["auto_pass"] = true
	ui.apply_settings()
	if adv:
		ui.crossfade_live = true   # the pages after the battle change as in the real game
		ui.saves.delete_run(ui.PROFILE)
		ui.start_adventure("base:adv_ashen_road", "base:starter_veyra", 100 + seed_i)
		ui.run.enter("boon0")
		ui.run.choose_reward(0)
		ui.run.enter("a1")
		ui.show_run()
	else:
		ui.start_game(enc, 100 + seed_i)
	if foe_nexus > 0 and ui.game != null:
		ui.game.players[ui.FOE]["nexus"] = foe_nexus
	bot = AIPlayer.new("midrange", "normal", {})
	started = _now()
	my_since = -1.0
	my_moved_at = -1.0
	last_hist = ui.game.history.size()
	last_render = ui.render_count
	last_enemy_at = -1.0
	ui.sound.played.clear()

func _mine() -> bool:
	var g = ui.game
	if g == null or g.phase == "over" or ui.ai_busy or ui._ai_must_act() or not ui.held_move.is_empty():
		return false
	if ui.intro_node != null and is_instance_valid(ui.intro_node) and ui.intro_node.is_inside_tree():
		return false   # the VS intro covers the table (a player's tap can't reach the opening hand under it)
	if g.phase == "mulligan":
		return true
	return g.priority == ui.ME or ui._my_choice()

func _save_frame():
	if frames_dir == "" or ((ui.game == null or ui.screen != "combat") and over_at < 0.0):
		return
	var img = root.get_texture().get_image()
	img.resize(800, int(800.0 * img.get_height() / img.get_width()), Image.INTERPOLATE_BILINEAR)
	img.save_jpg(frames_dir.path_join("f%05d.jpg" % frame_no), 0.7)
	if ui.render_count != _saved_render:
		_saved_render = ui.render_count
		var f = FileAccess.open(frames_dir.path_join("redraws.txt"), FileAccess.READ_WRITE if FileAccess.file_exists(frames_dir.path_join("redraws.txt")) else FileAccess.WRITE)
		f.seek_end()
		f.store_line("%d %s" % [frame_no, str(ui.last_fx_plan.map(func(x): return x["anim"]).slice(0, 10)) if ui.screen == "combat" else "screen " + str(ui.screen)])
		f.close()
	frame_no += 1
var _saved_render = -1

# A node's script file, or for an inner class its first own variable (inner classes have no file).
static func _script_name(c) -> String:
	var sc = c.get_script()
	if sc == null:
		return ""
	if sc.resource_path != "":
		return sc.resource_path.get_file()
	for p in sc.get_script_property_list():
		if int(p.get("usage", 0)) & (PROPERTY_USAGE_CATEGORY | PROPERTY_USAGE_GROUP | PROPERTY_USAGE_SUBGROUP):
			continue
		if not str(p["name"]).ends_with(".gd"):
			return "." + str(p["name"])
	return "inner"

func _watch_layers():
	var now = _now()
	for w in watched.duplicate():
		if not is_instance_valid(w["layer"]):
			watched.erase(w)   # a later redraw freed it: after the plan's end with something still on it = cut off
			if not w["leftover"].is_empty():
				stats["overrun"].append(w.get("late", 0.0))
				for k in w["leftover"]:
					stats["overrun_kinds"][k] = stats["overrun_kinds"].get(k, 0) + 1
				if verbose:
					print("overrun cut %.2f s past %.2f s plan %s: left %s" % [w.get("late", 0.0), w["dur"], str(w["anims"].slice(0, 10)), str(w["leftover"].slice(0, 8))])
			continue
		var left = w["layer"].get_child_count()
		var late = now - w["t0"] - w["dur"]
		w["late"] = late
		if late > 0.05 and left > 0:
			# only what still shows strongly: fading tails and spent particles are not worth a wait
			var strong = w["layer"].get_children().filter(func(c): return c is CanvasItem and c.visible and c.modulate.a > 0.6 and not (c is CPUParticles2D and not c.emitting))
			w["leftover"] = strong.map(func(c): return (c.name if not c.name.begins_with("@") else c.get_class()) + ":" + _script_name(c))
		if left == 0 or late > 3.0:
			watched.erase(w)
			if late > 0.1:
				stats["overrun"].append(late)
				for k in w["leftover"]:
					stats["overrun_kinds"][k] = stats["overrun_kinds"].get(k, 0) + 1
				if verbose:
					print("overrun %.2f s past %.2f s plan %s: left %s" % [late, w["dur"], str(w["anims"].slice(0, 10)), str(w["leftover"].slice(0, 8))])

func _process(_delta):
	_save_frame()
	_watch_layers()
	var now = _now()
	var frame_ms = (Time.get_ticks_usec() - last_frame) / 1000.0
	last_frame = Time.get_ticks_usec()
	if done:
		return true
	if over_at >= 0.0:
		if _now() - over_at > after_s:
			_report()
			done = true
			quit()
		return false
	if ui.game == null or ui.screen != "combat":
		if seed_i < seeds and ui.game == null:
			_start()
		return false
	if after_move > 0.0 and now - after_move < 0.6 and frame_ms < 5000:
		stats["hitch"].append(frame_ms)
		if frame_ms > 50:
			stats["slow_frames"] += 1
			if verbose and frame_ms > 100 and ui.game != null:
				print("  very slow: history %d (last %s), sounds %s, screen %s" % [ui.game.history.size(), str(ui.game.history.slice(-2)), str(ui.sound.played), ui.screen])
			if verbose:
				print("slow frame %.0f ms: %d frames after the last redraw, battle %d, round %d, plan %s, nodes %d, time scale %.2f, phase %s" % [frame_ms, Engine.get_process_frames() - last_render_frame, seed_i, ui.game.round_num if ui.game != null else -1, str(ui.last_fx_plan.map(func(x): return x["anim"]).slice(0, 12)), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Engine.time_scale, ui.game.phase if ui.game != null else "-"])
	var g = ui.game
	var heard_now = ui.sound.played.duplicate()
	if not heard_now.is_empty():
		last_sound_at = now
	for c in sound_checks.duplicate():
		if last_sound_at >= c[0]:
			sound_checks.erase(c)
		elif now - c[0] > 1.5:
			sound_checks.erase(c)
			stats["silent"] += 1
			if verbose:
				print("silent move: %s %s" % [c[1], c[2]])
	# moves made since the last frame (enemy moves and auto passes come through main._advance)
	while last_hist < g.history.size():
		var act = g.history[last_hist]
		last_hist += 1
		var who = int(act.get("player", -1))
		if who == ui.FOE:
			stats["enemy"] += 1
			if last_enemy_at > 0.0 and my_since < 0.0:
				stats["gap"].append(now - last_enemy_at)
				if verbose:
					print("enemy gap %.2f s before %s (plan %.2f s, last redraw %.2f s ago, round %d, before it %s)" % [now - last_enemy_at, str(act.get("type", "")), BattleFx.duration(ui.last_fx_plan), now - last_render_at, g.round_num, str(g.history.slice(max(0, last_hist - 4), last_hist - 1).map(func(h): return "%s:%s" % [h.get("player", "-"), h.get("type", "")]))])
			last_enemy_at = now
			pending_moves.append(["enemy", str(act.get("type", ""))])
			if frame_ms < 5000:
				stats["ai_ms"].append(frame_ms)
			after_move = now
	if ui.render_count != last_render:
		last_render = ui.render_count
		last_render_frame = Engine.get_process_frames()
		last_render_at = now
		stats["renders"] += 1
		_check_render()
	ui.sound.played.clear()
	if g.phase == "over":
		stats["battle"].append(now - started)
		stats["rounds"].append(g.round_num)
		if adv:
			over_at = now   # the result and what comes after it play on by themselves
			return false
		seed_i += 1
		ui.game = null
		ui.screen = "menu"
		if seed_i >= seeds:
			_report()
			done = true
			quit()
		return false
	if g.round_num > max_rounds:
		stats["battle"].append(now - started)
		stats["rounds"].append(g.round_num)
		seed_i += 1
		ui.game = null
		ui.screen = "menu"
		if seed_i >= seeds:
			_report()
			done = true
			quit()
		return false
	if _mine():
		if my_since < 0.0:
			my_since = now
			last_enemy_at = -1.0
			if my_moved_at > 0.0:
				stats["wait"].append(now - my_moved_at)
				if verbose and now - my_moved_at > 3.0:
					print("long wait %.2f s, round %d: %s" % [now - my_moved_at, g.round_num, " | ".join(since_move)])
		if now - my_since >= think:
			_move(now)
	else:
		my_since = -1.0
	return false

func _move(now):
	var g = ui.game
	var left = ui.fx_left()
	var cap = ui.HOLD_MAX / ui.battle_speed() * ui.MOVE_HURRY   # game seconds the fast-forward covers
	if left > 0.1 + cap:
		stats["cut"] += 1
		stats["cut_s"].append(left - cap)
	stats["moves"] += 1
	my_moved_at = now
	since_move.clear()
	my_since = -1.0
	after_move = now
	if g.phase == "mulligan":
		ui._on_confirm_mulligan()
		return
	var act = bot.choose(g, ui.ME)
	pending_moves.append(["you", str(act.get("type", ""))])
	var t0 = Time.get_ticks_usec()
	ui._do(act)
	stats["do_ms"].append((Time.get_ticks_usec() - t0) / 1000.0)
	if not ui.held_move.is_empty():
		stats["held"] += 1
		stats["held_s"].append(left)

# One redraw: does its first blow sound before it lands, and did the moves behind it make a sound and a motion?
func _check_render():
	var plan = ui.last_fx_plan
	if not plan.is_empty() and is_instance_valid(ui.screen_root):
		var layer = null
		for c in ui.screen_root.get_children():
			if c is Control and c.z_index == 15 and c.get_class() == "Control" and c.mouse_filter == Control.MOUSE_FILTER_IGNORE:
				layer = c   # the newest effects layer (battle_screen._plan_fx adds it last)
		if layer != null:
			watched.append({"t0": _now(), "dur": BattleFx.duration(plan) / clamp(BattleFx.speed, 0.25, 8.0), "anims": plan.map(func(x): return x["anim"]), "layer": layer, "leftover": []})
	var heard = ui.sound.played.duplicate()
	if not plan.is_empty():
		var total = BattleFx.duration(plan)
		var ender = ""
		for st in plan:
			if BattleFx.duration([st]) >= total - 0.01:
				ender = str(st["anim"])
		stats["enders"][ender] = stats["enders"].get(ender, 0) + 1
		if verbose and my_moved_at > 0.0:
			since_move.append("%.1f: %.2fs %s" % [_now() - my_moved_at, total, ",".join(plan.map(func(st): return str(st["anim"])).slice(0, 6))])
		stats["lengths"].append(total)
		# the tail: how much of the plan is only small after-touches (mana gems, keyword pops, units sliding home)
		var core = BattleFx.core_duration(plan)
		stats["tails"].append(max(0.0, total - core))
	var first = {}
	for st in plan:
		var key = {"hit": "hit", "nexus_hit": "nexus", "death": "death"}.get(st["anim"], "")
		if key != "" and (not first.has(key) or float(st["at"]) < first[key]):
			first[key] = float(st["at"])
	for key in first:
		if heard.has(key) and first[key] > 0.12:
			stats["early"] += 1
			stats["early_s"].append(first[key])
			if verbose:
				print("early %s sound: blow lands at %.2f s" % [key, first[key]])
	for m in pending_moves:
		if m[1] == "pass" and m[0] == "you":
			continue
		if heard.is_empty():
			sound_checks.append([_now(), m[0], m[1]])
		if plan.is_empty():
			stats["still"] += 1
			if verbose:
				print("still move: %s %s" % m)
	pending_moves.clear()

static func _med(a: Array) -> float:
	if a.is_empty():
		return 0.0
	var s = a.duplicate()
	s.sort()
	return s[s.size() / 2]

static func _p90(a: Array) -> float:
	if a.is_empty():
		return 0.0
	var s = a.duplicate()
	s.sort()
	return s[min(s.size() - 1, int(s.size() * 0.9))]

static func _max(a: Array) -> float:
	var m = 0.0
	for x in a:
		m = max(m, x)
	return m

func _report():
	var s = stats
	print("FEEL PROBE speed=%s seeds=%d think=%.2f enc=%s" % [speed, seeds, think, enc])
	print("  moves you %d enemy %d redraws %d" % [s["moves"], s["enemy"], s["renders"]])
	print("  wait      median %.2f s  90th %.2f s  max %.2f s" % [_med(s["wait"]), _p90(s["wait"]), _max(s["wait"])])
	print("  enemy gap median %.2f s  90th %.2f s  max %.2f s" % [_med(s["gap"]), _p90(s["gap"]), _max(s["gap"])])
	print("  cut       %d of %d moves (median %.2f s of animation left)" % [s["cut"], s["moves"], _med(s["cut_s"])])
	print("  overrun   %d redraws (median %.2f s, max %.2f s) left on the layer: %s" % [s["overrun"].size(), _med(s["overrun"]), _max(s["overrun"]), str(s["overrun_kinds"])])
	print("  held      %d moves waited for the board (median %.2f s)" % [s["held"], _med(s["held_s"])])
	print("  early     %d redraws (median blow at %.2f s)" % [s["early"], _med(s["early_s"])])
	print("  silent    %d moves   still %d moves" % [s["silent"], s["still"]])
	print("  cost      your move (_do) median %.1f ms max %.1f   enemy move frame median %.1f ms max %.1f" % [_med(s["do_ms"]), _max(s["do_ms"]), _med(s["ai_ms"]), _max(s["ai_ms"])])
	print("  plans     median %.2f s  90th %.2f s  longest %.2f s  last to end: %s" % [_med(s["lengths"]), _p90(s["lengths"]), _max(s["lengths"]), str(s["enders"])])
	print("  tail      median %.2f s  90th %.2f s  (mana, keyword pops, units sliding home after the main action)" % [_med(s["tails"]), _p90(s["tails"])])
	print("  hitch     longest frame %.1f ms  frames over 50 ms %d" % [_max(s["hitch"]), s["slow_frames"]])
	var per_round = []
	for i in range(s["battle"].size()):
		per_round.append(s["battle"][i] / max(1, s["rounds"][i]))
	print("  battle    median %.1f s  per round %.1f s  rounds %s" % [_med(s["battle"]), _med(per_round), str(s["rounds"])])
