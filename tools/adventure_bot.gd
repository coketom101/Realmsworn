extends SceneTree
# Plays whole adventures and modes through the real pages with everything on that the real game has (live_features.gd):
# it presses the buttons a player would, so a page without a way on, a run that stops, or progress lost by closing the
# game shows up. tools/monkey.gd presses anything anywhere; this one stays on the road and gets to its end.
#   godot --headless --path . --fixed-fps 60 --audio-driver Dummy -s tools/adventure_bot.gd -- [seed=1] [runs=3]
#       [plan=<id>,<id>] [champ=<id>] [level=50] [new] [quick] [pair] [phone|upright] [fx] [skip=<feature>,..] [secs=600] [-v]
# plan: adventure or mode ids, one per run ("modes" = every mode, "roads" = every adventure, "lairs" = every boss you
#   can play as, "lair:<boss>" one of them; default: a random one
#   each). level: every champion's level, with all stars from 30 (default 50). new: a new player instead (nothing
#   unlocked, features open win by win). Your side is played by the normal AI with odd moves mixed in, and the run
#   goes on until it is won or lost. fx: full effects (default: off for two of three runs).
# quick: adventures at their quick length (src/adventure/short_road.gd).
# pair: every adventure with a second champion (src/adventure/pair_run.gd), drawn at random.
# old=<folder>: instead, the saves of an older version in that folder: its run in progress is resumed, compared and
#   played on (make them with the older version in a git worktree).
# keep=<folder>: while it plays it keeps copies of the saves there, one folder each (keep_as=<name> in front of their
#   names, so several bots can share it): with the older version's worktree, all the saves an update has to carry on.
# olds=<folder>: every save in such a folder is resumed, compared and played on for moves=<40> steps [part=1/4].
# While it plays it checks, and prints a "BOT ..." block for:
#   ERROR    every engine or script error, with the last steps
#   STUCK    a page of the run where no button takes the run on
#   REPLAY   a battle that does not come out the same when it is rebuilt from its saved moves (undo, resume)
#   RESUME   the game closed and opened again at a random moment: the run or the battle is not where it was
#   LAYOUT   a page taller or wider than the window
# Ends with "adventure_bot: N problems (M distinct), R runs: ..."; the exit code is the number of distinct problems.
const Bounties = preload("res://src/progression/bounties.gd")
const Lairs = preload("res://src/adventure/lairs.gd")
const AIPlayer = preload("res://src/ai/ai_player.gd")
const TouchInput = preload("res://src/ui/touch_input.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const Combat = preload("res://src/engine/combat.gd")
const Live = preload("res://tools/live_features.gd")
const Monkey = preload("res://tools/monkey.gd")

# Never pressed: they leave the run or the game, or open something outside it.
const AWAY = ["abandon", "exit", "quit", "leave battle", "leave for now", "save & leave", "restart", "main menu", "browse", "copy", "folder", "settings", "sandbox", "give up", "concede"]

var ui
var view = Vector2i(1280, 800)
var rng = RandomNumberGenerator.new()
var catcher = Monkey.Catcher.new()
var bot = AIPlayer.new("midrange", "normal")
var args = {}
var plans = []
var runs = 3
var run_no = 0
var secs = 600.0
var began = 0
var frame = 0
var step = 0
var history = []
var distinct = {}
var total = 0
var verbose = false
var results = []
var save_root = ""
var mark = ""          # what the run looked like when it last moved on
var since = 0          # presses since then
var pressed = {}       # presses of each button since then
var battle_key = ""
var fixed = {}         # battles already looked at after their end
var quiet = 0
var restarts = 0
var replays = 0
var pages = {}
var waiting = ""       # the run state saved before a restart, compared once the game is up again
var label = ""

func _initialize():
	for a in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.get_slice("=", 1) if a.contains("=") else "1"
	rng.seed = int(args.get("seed", 1))
	runs = int(args.get("runs", 3))
	secs = float(args.get("secs", 600))
	verbose = args.has("-v")
	OS.add_logger(catcher)
	if args.has("phone") or args.has("upright"):
		view = Vector2i(1080, 2400) if args.has("upright") else Vector2i(2400, 1080)
		TouchInput.force = true
		TouchInput.force_phone = true
		root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		root.content_scale_size = TouchInput.layout_size(view)
	else:
		root.content_scale_size = view
	DisplayServer.window_set_size(view)
	root.size = view
	CardWidget.art_budget_usec = 0
	save_root = "user://adventure_bot/s%d" % int(args.get("seed", 1))
	Monkey._wipe(save_root)
	Monkey._wipe(save_root + "_packs")
	if args.has("olds"):
		olds = Array(DirAccess.get_directories_at(args["olds"]))
		olds.sort()
		var share = str(args.get("part", "1/1")).split("/")
		olds = range(olds.size()).filter(func(i): return i % int(share[1]) == int(share[0]) - 1).map(func(i): return str(args["olds"]).path_join(olds[i]))
		runs = olds.size()
		_next_old()
	if args.has("old"):
		_copy_old()
	began = Time.get_ticks_msec()
	_open_game()

var olds = []        # the saves still to be looked at
var old_step = 0     # the step the one now open began at

func _copy_old():
	DirAccess.make_dir_recursive_absolute(save_root)
	for f in DirAccess.get_files_at(args["old"]):
		DirAccess.copy_absolute(str(args["old"]).path_join(f), save_root.path_join(f))

func _next_old():
	args["old"] = olds.pop_front()
	Monkey._wipe(save_root)
	_copy_old()
	old_step = step

func _open_game():
	ui = load("res://src/ui/main.gd").new()
	ui.save_root = save_root
	ui.packs_root = save_root + "_packs"
	Live.turn_on(ui, args.has("new"), Array(args.get("skip", "").split(",", false)) + ["warmup"])   # (the background warm-up belongs to one start of the game, and this one starts it again and again)
	ui.size = root.get_visible_rect().size
	root.add_child(ui)

func _process(_delta):
	frame += 1
	if root.size != view:   # (without a screen the window forgets its size, and a phone page would be laid out for a square one)
		root.size = view
		if ui.is_inside_tree() and ui.screen_root != null:
			ui.fit_canvas()
	_collect()
	if frame < 4:
		return false
	if frame == 4:
		_prepare()
		return false
	if frame % 2 != 0:
		return false
	if waiting != "":
		_after_restart()
		return false
	if (Time.get_ticks_msec() - began) / 1000.0 > secs:
		_say("(time is up during run %d, %s)" % [run_no, label])
		_finish()
		return true
	if args.has("olds") and (ui.run == null or step - old_step >= int(args.get("moves", 40))):   # on to the next save
		if olds.is_empty():
			_finish()
			return true
		closing_until = 600
		ui.queue_free()
		root.remove_child(ui)   # before the next save is put in its place: a game that closes may still write its own
		_next_old()
		_open_game()
		frame = 0
		return false
	if ui.run == null:
		if run_no >= runs:
			_finish()
			return true
		_start_next()
		return false
	_check_page()
	_act()
	return false

# ---------- setting up ----------
func _prepare():
	if args.has("old"):
		_resume_old()
		return
	var plan = str(args.get("plan", ""))
	if plan == "modes":
		plans = ui.db.modes.keys().filter(func(id): return not ui.db.modes[id].get("kind", "") in ["hunt", "dark_heart"])
	elif plan == "roads":
		plans = ui.db.adventures.keys().filter(func(id): return not ui.db.adventures[id].get("hidden", false) and not ui.db.adventures[id].has("guided"))
	elif plan == "lairs":
		plans = Lairs.all().map(func(b): return "lair:" + str(b["id"]))
	elif plan != "":
		plans = Array(plan.split(","))
	if plan in ["modes", "roads", "lairs"]:
		var part = str(args.get("part", "1/1")).split("/")
		plans = range(plans.size()).filter(func(i): return i % int(part[1]) == int(part[0]) - 1).map(func(i): return plans[i])
	if not plans.is_empty() and not args.has("runs"):
		runs = plans.size()
	if args.has("new"):
		return
	var level = int(args.get("level", 50))
	ui.profile["settings"]["all_stars"] = level >= 30
	ui.profile["adventures"]["won"] = 60
	for c in ui.db.champions:
		ui.progression.record(c)["xp"] = ui.progression.total_xp_for_level(c, level)
	for id in ui.db.adventures:   # every road open: each one won once
		ui.profile["adventures"]["completed"][id] = 1
	ui.saves.save(ui.PROFILE, ui.profile)

# old=<folder>: a profile of an older version with a run in progress, resumed and played to its end. A face.json in it
# says what the run looked like when it was left (status, node, and in a battle its moves, dice, boards and hands).
func _resume_old():
	run_no += 1
	if not args.has("olds"):
		runs = 1
	mark = ""
	since = 0
	battle_key = ""
	shadow = null
	label = "old save " + str(args["old"]).get_file()
	ui.profile["settings"]["enemy_pace"] = "instant"
	ui.apply_settings()
	ui.show_menu()
	ui.resume_adventure()
	if ui.run == null:
		_problem("RESUME", "the old save's run could not be resumed: " + str(ui.message))
		return
	var face = ui.saves._ints(JSON.parse_string(FileAccess.get_file_as_string(str(args["old"]).path_join("face.json"))))
	var now = _state_now()
	var d = _difference(face, ui.saves._ints(JSON.parse_string(JSON.stringify(now))), "") if face is Dictionary else ""
	if d != "":
		_problem("RESUME", "the old save's run is not where it was left: " + d)
	_say("resumed %s: %s at %s, %d moves" % [label, now["status"], now["node"], now["history"]])

# What a run looks like right now.
func _state_now() -> Dictionary:
	var now = {"status": ui.run.state["status"], "node": ui.run.state["node"], "history": ui.game.history.size() if ui.screen == "combat" else -1}
	if ui.screen == "combat":
		var side = func(p): return ui.game.players[p]["board"].map(func(u): return [u["card"], ui.game.power_of(u), ui.game.health_of(u)])
		now.merge({"nexus": [ui.game.players[0]["nexus"], ui.game.players[1]["nexus"]], "rng": ui.game.rng.state, "round": ui.game.round_num,
			"board": [side.call(0), side.call(1)], "hands": [ui.game.players[0]["hand"], ui.game.players[1]["hand"]]})
	return now

# keep=<folder>: a copy of the saves as they are now, at most two a battle.
var kept = {}
var kept_no = 0
func _keep_save():
	if ui.run == null or ui.run.is_over():
		return
	if ui.screen == "combat":
		if typeof(ui.run.state.get("combat")) != TYPE_DICTIONARY or ui.game.history.size() < 3 or kept.get(battle_key, 0) >= 2:
			return
		kept[battle_key] = kept.get(battle_key, 0) + 1
	kept_no += 1
	var to = str(args["keep"]).path_join("%s_%03d_%s" % [args.get("keep_as", "s" + str(args.get("seed", 1))), kept_no, "battle" if ui.screen == "combat" else str(ui.run.state["status"])])
	DirAccess.make_dir_recursive_absolute(to)
	ui.save_run()
	for f in DirAccess.get_files_at(save_root):
		DirAccess.copy_absolute(save_root.path_join(f), to.path_join(f))
	FileAccess.open(to.path_join("face.json"), FileAccess.WRITE).store_string(JSON.stringify(_state_now()))

func _start_next():
	run_no += 1
	if ui.modes == null:
		return
	var roads = ui.db.adventures.keys().filter(func(id): return not ui.db.adventures[id].get("hidden", false) and not ui.db.adventures[id].has("guided") and ui.progression.why_adventure_locked(id) == "")
	var id = plans[(run_no - 1) % plans.size()] if not plans.is_empty() else roads[rng.randi_range(0, roads.size() - 1)]
	var s = ui.profile["settings"]
	s["enemy_pace"] = "instant"
	var full = args.has("fx") or run_no % 3 == 0
	s["effects"] = "full" if full else "off"
	s["power_preset"] = "base:preset_balanced" if rng.randf() < 0.5 else "base:preset_power_fantasy"
	ui.apply_settings()
	mark = ""
	since = 0
	if id.begins_with("lair:"):
		_start_lair(id.trim_prefix("lair:"))
		return
	var mode = ui.db.modes.has(id)
	var pool = ui.mode_champions(id) if mode else ui.db.adventure_champions(ui.db.adventures[id])
	pool = pool.filter(func(c): return ui.progression.is_unlocked(c))
	if pool.is_empty():
		pool = ui.db.champions.keys().filter(func(c): return ui.progression.is_unlocked(c))
	var champ = str(args.get("champ", ""))
	if champ == "":
		champ = pool[rng.randi_range(0, pool.size() - 1)]
	var second = ""
	if mode and ui.db.modes[id].get("kind", "") == "double":
		second = pool.filter(func(c): return c != champ)[0]
	elif not mode and args.has("pair"):
		var mates = ui.db.champions.keys().filter(func(c): return c != champ and ui.progression.is_unlocked(c))
		second = mates[rng.randi_range(0, mates.size() - 1)] if not mates.is_empty() else ""
	if mode and ui.db.modes[id].get("kind", "") == "hunt":   # it sets out from a poster: a monster, some clues and a tool
		var beast = Bounties.board(ui.profile)[rng.randi_range(0, Bounties.board(ui.profile).size() - 1)]
		var need = int(Bounties.numbers()["hunt_at"])
		Bounties.case_of(ui.profile, beast)["clues"] = rng.randi_range(need, max(need, Bounties.clue_total()))
		var left = Bounties.tools_left(ui.profile, beast)
		Bounties.prepare(ui.profile, beast, left[rng.randi_range(0, left.size() - 1)])
	label = "%s with %s" % [id, champ] + (" and " + second if second != "" else "")
	_say("run %d: %s%s" % [run_no, label, " (full effects)" if full else ""])
	var seed_value = rng.randi_range(1, 1000000)
	if mode:
		ui.start_mode(id, champ, seed_value, second)
	else:
		ui.start_adventure(id, champ, seed_value, second, [], 0, args.has("quick"))
	if ui.run == null:
		_problem("STUCK", "the run did not start: " + str(ui.message))
		return
	_note("start %s seed %d" % [label, seed_value])

# Playing as a boss: beaten first, with any of its star sets and any number of stars.
func _start_lair(boss):
	var c = ui.db.champions.keys()[0]
	ui.progression.record(c)["adventures"][Lairs.boss(boss)["unlock"][0]] = {"won": 1, "lost": 0}
	ui.profile["lairs"] = {boss: {"stars": [rng.randi_range(1, 6), rng.randi_range(1, 6), rng.randi_range(1, 6)], "dread": rng.randi_range(0, 9), "rank": rng.randi_range(1, 5)}}
	var set = rng.randi_range(1, Lairs.SETS)
	var seed_value = rng.randi_range(1, 1000000)
	label = "lair:%s set %d" % [boss, set]
	ui.lair_ui().show_boss(boss)
	ui.start_lair(boss, set, rng.randi_range(1, 2), seed_value)
	_note("start %s seed %d" % [label, seed_value])

# ---------- one step ----------
func _act():
	step += 1
	pages[ui.screen + ("/" + str(ui.run.state.get("status", "")) if ui.run != null else "")] = true
	if ui.intro_node != null and is_instance_valid(ui.intro_node) and ui.intro_node.is_inside_tree() and rng.randf() < 0.7:
		ui._end_intro() if ui.has_method("_end_intro") else null
	if ui.screen == "combat" and ui.game != null:
		if _battle():
			return
	if _moved_on() and rng.randf() < 0.06:
		_restart()
		return
	if args.has("keep") and ui.screen != "combat" and rng.randf() < 0.04:
		_keep_save()
	if ui.adventure_ui != null and ui.adventure_ui.token_walking and rng.randf() < 0.9:
		return   # on the way to the next stop
	_press_something()

# True when the battle took this step.
func _battle() -> bool:
	var g = ui.game
	var key = "%s|%s|%d" % [ui.run.state.get("node", ""), ui.run.state.get("combat", {}).get("seed", ""), run_no] if ui.run != null else ""
	if key != battle_key:
		battle_key = key
		quiet = 0
	if g.phase == "over":
		if not fixed.has("over" + key):
			fixed["over" + key] = true
			_check_replay()
		return false
	if ui._ai_must_act() or ui.ai_busy or not ui.held_move.is_empty() or ui.instant_replay != null:
		quiet += 1
		if quiet == 3000:
			_problem("STUCK", "the battle has waited 3000 frames for the enemy or a moment to end: " + ui.battle_name)
			quiet = 0
		return true
	quiet = 0
	_check_replay()
	if args.has("keep") and rng.randf() < 0.035:
		_keep_save()
	var roll = rng.randf()
	if roll > 0.992:
		_restart()
		return true
	if roll > 0.94:
		return false   # any button of the page
	var action = null
	if roll < 0.2:   # anything legal, so rarely used moves are played too
		var legal = g.legal_actions(ui.ME)
		if not legal.is_empty():
			action = legal[rng.randi_range(0, legal.size() - 1)]
	if action == null:
		action = bot.choose(g, ui.ME)
	var before = g.history.size()
	_note("play %s" % [action])
	ui._do(action)
	_advanced(g, before)
	return true

func _advanced(g, before):
	if ui.game == g and g.history.size() == before and ui.held_move.is_empty():
		since += 1
		if since == 80:
			_problem("STUCK", "80 moves in a row changed nothing in the battle: " + str(ui.message))
	else:
		since = 0

# The run is somewhere new since the last press.
func _moved_on() -> bool:
	if ui.run == null:
		return false
	var s = ui.run.state
	var now = "%s|%s|%d|%d|%s|%s" % [s["status"], s.get("node", ""), int(s.get("gold", 0)), s.get("deck", []).size(), (str(s.get("offer", {})) + str(s.get("lair", {}))).md5_text(), s.get("powers", []).size()]
	if now == mark:
		return false
	mark = now
	since = 0
	pressed = {}
	return true

func _press_something():
	since += 1
	if since == 250:
		_problem("STUCK", "250 presses on '%s' (%s at %s) did not take the run on. Buttons: %s" % [ui.screen, ui.run.state["status"], ui.run.state.get("node", ""), ", ".join(PackedStringArray(_buttons().map(func(b): return _name(b)).slice(0, 30)))])
	if since > 260:
		ui.end_run() if ui.run.is_over() else ui.abandon_run()
		results.append("%s: stuck" % label)
		return
	if ui.run.is_over() and since > 12:
		_note("end the run (%s)" % ui.run.state["status"])
		_ended()
		return
	if since % 40 == 39 and ui.screen != "combat":   # lost in some panel or menu: back to the run's own page
		ui.show_run()
		return
	var all = _buttons()
	if all.is_empty():
		return
	if ui.run.state["status"] == "map" and rng.randf() < 0.75:   # on the map, mostly go somewhere
		var go = all.filter(func(x): return x.name in ["StopGo", "StopTravel", "Embark", "BossFace0", "BossFace1"])
		var open = ui.run.available_nodes().map(func(id): return "Stop_" + str(id))
		if go.is_empty():
			go = all.filter(func(x): return open.has(str(x.name)))
		if not go.is_empty():
			var x = go[rng.randi_range(0, go.size() - 1)]
			_note("press " + _name(x))
			x.pressed.emit()
			return
	var least = all.map(func(b): return pressed.get(_name(b), 0)).min()
	var fresh = all.filter(func(b): return pressed.get(_name(b), 0) == least)
	var b = fresh[rng.randi_range(0, fresh.size() - 1)]
	# the page's main way on, more often than the rest
	var main_ones = fresh.filter(func(x): return x.has_meta("primary"))
	if not main_ones.is_empty() and rng.randf() < 0.4:
		b = main_ones[0]
	pressed[_name(b)] = pressed.get(_name(b), 0) + 1
	if b is OptionButton:
		return
	if b.toggle_mode:
		_note("toggle " + _name(b))
		b.button_pressed = not b.button_pressed
		return
	_note("press " + _name(b))
	var named = _name(b)
	var how = "%s after %d battles" % [ui.run.state["status"], int(ui.run.state.get("stats", {}).get("wins", 0))]
	b.pressed.emit()
	if ui.run == null and ui.screen != "combat":
		results.append("%s: %s, left by %s" % [label, how, named])

func _ended():
	var s = ui.run.state
	results.append("%s: %s after %d battles" % [label, s["status"], int(s.get("stats", {}).get("wins", 0))])
	if not s.get("applied", false):
		_problem("STUCK", "the finished run paid nothing (its result page never opened)")
	ui.end_run()

# What a player could press: behind an open panel (ConfirmPanel's shade) nothing.
func _buttons() -> Array:
	var out = []
	var open = ui.find_children("*", "ColorRect", true, false).filter(func(c): return c.has_meta("modal") and c.is_visible_in_tree() and not c.is_queued_for_deletion())
	if not open.is_empty():
		_walk(open[-1], out)
	if out.is_empty():
		_walk(ui, out)
	return out

func _walk(n, out):
	if (n is CanvasItem and not n.visible) or n is Window or not n.can_process() or n == ui.shell:
		return
	if n is BaseButton and not n.disabled and n.is_visible_in_tree():
		var t = ((n.text if "text" in n else "") + " " + n.tooltip_text + " " + n.name).to_lower()
		if not AWAY.any(func(s): return t.contains(s)):
			out.append(n)
	for c in n.get_children():
		_walk(c, out)

func _name(b) -> String:
	var t = str(b.text) if "text" in b else ""
	if t == "":
		t = b.tooltip_text.left(40)
	if t == "" or str(b.name).begins_with("@") == false:
		t = "%s %s" % [str(b.name) if not str(b.name).begins_with("@") else "%s %d in %s" % [b.get_class(), b.get_index(), b.get_parent().name if not str(b.get_parent().name).begins_with("@") else b.get_parent().get_class()], t]
	return "'%s'" % t.left(60).replace("\n", " ")

# ---------- checks ----------
# A second battle is kept beside the one on the screen, made from its saved set-up and fed its moves as a save would
# hold them. The two must stay the same: undo, resuming and the instant replay all count on it. A difference is
# reported with the move that made it, and the battle is written to <save root>/replay_<n>.json.
var shadow = null
var shadow_of = null
var shadow_at = 0
func _check_replay():
	if ui.run == null or ui.game == null or typeof(ui.run.state.get("combat")) != TYPE_DICTIONARY or ui.watching or ui.instant_replay != null:
		return
	var h = ui.game.history
	if shadow_of != ui.game or shadow_at > h.size():
		shadow_of = ui.game
		shadow_at = 0
		replays += 1
		shadow = Combat.new(ui.db, int(ui.run.state["combat"]["seed"]))
		shadow.setup(ui.BattleFreeze.prepare(ui.run, ui.db)["config"])
	if shadow == null or shadow_at == h.size() and shadow_at > 0:
		return
	while shadow_at < h.size():
		var a = ui.saves._ints(JSON.parse_string(JSON.stringify(h[shadow_at])))
		shadow_at += 1
		if not shadow.apply(a):
			_replay_problem("move %d of %d can't be played again: %s" % [shadow_at, h.size(), a])
			return
	var d = _difference(_face(ui.game), _face(shadow), "")
	if d != "":
		_replay_problem("the rebuilt battle differs after move %d (%s): %s" % [shadow_at, h[-1] if not h.is_empty() else "the start", d])
	elif ui.run.state["combat"]["history"].size() != h.size():
		_problem("RESUME", "the run holds %d moves of a battle with %d" % [ui.run.state["combat"]["history"].size(), h.size()])

var dumps = 0
func _replay_problem(what):
	shadow = null
	dumps += 1
	_problem("REPLAY", "%s: %s" % [ui.battle_name, what])
	var f = FileAccess.open(save_root + "/replay_%d.json" % dumps, FileAccess.WRITE)
	f.store_string(JSON.stringify({"seed": ui.run.state["combat"]["seed"], "config": ui.BattleFreeze.prepare(ui.run, ui.db)["config"], "history": ui.game.history}))

func _face(g) -> Dictionary:
	var out = {"rng": g.rng.state}
	for key in Combat.CLONE_FIELDS:
		if key != "events":
			out[key] = g.get(key)
	return ui.saves._ints(JSON.parse_string(JSON.stringify(out)))

# Where two states differ ("" when they don't): the first few places.
func _difference(a, b, path) -> String:
	var found = []
	_differ(a, b, path, found)
	return "; ".join(PackedStringArray(found))

func _differ(a, b, path, found):
	if found.size() >= 6:
		return
	if typeof(a) == TYPE_DICTIONARY and typeof(b) == TYPE_DICTIONARY:
		for k in a:
			if b.has(k):
				_differ(a[k], b[k], path + "." + str(k), found)
			else:
				found.append("%s.%s only in the first (%s)" % [path, k, str(a[k]).left(160)])
		for k in b:
			if not a.has(k):
				found.append("%s.%s only in the second (%s)" % [path, k, str(b[k]).left(160)])
	elif typeof(a) == TYPE_ARRAY and typeof(b) == TYPE_ARRAY:
		if a.size() != b.size():
			found.append("%s %d / %d entries: %s / %s" % [path, a.size(), b.size(), str(a).left(200), str(b).left(200)])
			return
		for i in range(a.size()):
			_differ(a[i], b[i], "%s[%d]" % [path, i], found)
	elif typeof(a) != typeof(b) or a != b:
		found.append("%s %s / %s" % [path, str(a).left(160), str(b).left(160)])

# Closes the game where it stands (nothing is saved for the occasion) and opens it again on the same saves.
func _restart():
	if ui.run == null or ui.run.is_over():
		return
	restarts += 1
	_note("close the game and open it again")
	waiting = JSON.stringify(_kept(ui.run.state))
	closing_until = frame + 600
	ui.queue_free()
	root.remove_child(ui)
	_open_game()
	reopened = 0

var reopened = 0
var closing_until = 0
func _after_restart():
	reopened += 1
	if reopened < 3:
		return
	var before = ui.saves._ints(JSON.parse_string(waiting))
	waiting = ""
	mark = ""
	ui.resume_adventure()
	if ui.run == null:
		_problem("RESUME", "the run was gone after closing the game: " + str(ui.message))
		return
	var d = _difference(before, ui.saves._ints(JSON.parse_string(JSON.stringify(_kept(ui.run.state)))), "")
	if d != "":
		_problem("RESUME", "closing the game at %s changed the run: %s" % [before.get("status", "?") + " " + str(before.get("node", "")), d])

# A run's state without what may differ: the play time, what is only written when a page opens, and the lines already
# heard (saved with the next move; at worst one is heard again).
func _kept(state) -> Dictionary:
	var out = state.duplicate(true)
	for k in ["play_ms", "played_ms", "time_ms", "save_version", "banter"]:
		out.erase(k)
	return out

func _check_page():
	var page = ui.screen_root
	if page == null or not is_instance_valid(page) or not page.is_inside_tree():
		return
	var r = Rect2(page.position, page.size)   # (its own size: the battle camera may be zooming it)
	var window = Rect2(Vector2.ZERO, ui.size)
	if r.size.y > window.size.y + 1 or r.size.x > window.size.x + 1:
		_problem("LAYOUT", "the page '%s' (%s) is %s in a window of %s, because of %s" % [ui.screen, ui.run.state["status"] if ui.run != null else "", r.size, window.size, _biggest(page, 0 if r.size.x > window.size.x + 1 else 1)])

# The controls that ask for the room, from the page down.
func _biggest(node, axis, depth = 0) -> String:
	var kids = node.get_children().filter(func(c): return c is Control and c.visible and c.get_combined_minimum_size()[axis] > 40)
	var row = node is HBoxContainer or node is HFlowContainer if axis == 0 else node is VBoxContainer
	if not row:   # stacked across this direction: only the biggest one matters
		kids.sort_custom(func(x, y): return x.get_combined_minimum_size()[axis] > y.get_combined_minimum_size()[axis])
		kids = kids.slice(0, 1)
	var words = str(node.name) if not str(node.name).begins_with("@") else ("'%s'" % str(node.text).left(24) if node is Label or node is Button else node.get_class())
	var out = "%s %d" % [words, node.get_combined_minimum_size()[axis]]
	if kids.is_empty() or depth > 11:
		return out
	return "%s [%s]" % [out, " | ".join(PackedStringArray(kids.map(func(c): return _biggest(c, axis, depth + 1))))]

func _collect():
	for e in catcher.errors:
		# the page that was closed by _restart may still have a timer or an animation running: in the real game the
		# whole program is gone by then
		if frame < closing_until and (e["text"].contains("freed") or e["text"].contains("is_inside_tree")):
			continue
		# without a screen Godot's stand-in renderer is not made for pictures loading on threads while letters are drawn;
		# the real renderers are
		if DisplayServer.get_name() == "headless" and (e["text"].contains("servers/rendering/dummy/") or e["text"].contains("rid_owner.h")):
			continue
		_problem("ERROR", e["text"], e["trace"])
	catcher.errors = []

func _problem(kind, what, trace = ""):
	total += 1
	if what.contains("Lambda capture") and ui.get("last_fx_plan") != null:   # the engine names no script for these: what was moving?
		var on = is_instance_valid(ui.fx_layer) and ui.fx_layer.is_inside_tree()
		_say("  moving (%s, effects layer %s, plan ends in %d ms): %s" % [ui.screen, "there" if on else "gone", ui.fx_end_ms - Time.get_ticks_msec(), ", ".join(PackedStringArray(ui.last_fx_plan.map(func(s): return "%s@%.2f" % [s.get("anim", ""), float(s.get("at", 0))])))])
	var key = kind + " " + (what if kind == "ERROR" else what.get_slice(" is (", 0).get_slice(": ", 0).left(60))
	distinct[key] = distinct.get(key, 0) + 1
	if distinct[key] > (1 if kind in ["ERROR", "LAYOUT"] else 3):
		return
	_say("BOT %s at step %d (%s): %s" % [kind, step, label, what])
	if trace != "":
		_say("  backtrace: " + trace.replace("\n", "\n  "))
	for h in history.slice(max(0, history.size() - 7)):
		_say("    " + h)

func _note(text):
	var line = "%d [%s%s] %s" % [step, ui.screen, "/" + str(ui.run.state.get("status", "")) + " " + str(ui.run.state.get("node", "")) if ui.run != null else "", text]
	history.append(line)
	if history.size() > 40:
		history.pop_front()
	if verbose:
		print(line)

func _say(text):
	print(text)

func _finish():
	_collect()
	print("pages: ", ", ".join(PackedStringArray(pages.keys())))
	print("adventure_bot: %d problems (%d distinct), %d restarts, %d battles rebuilt, %d steps, %d s. Runs: %s" % [total, distinct.size(), restarts, replays, step, (Time.get_ticks_msec() - began) / 1000, "; ".join(PackedStringArray(results))])
	quit(distinct.size())
