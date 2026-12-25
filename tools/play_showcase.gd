extends SceneTree
# Dev tool: a short film of cards being played, for looking at card play (src/ui/card_entrance.gd) and at a
# champion's buffs (src/ui/champion_mark.gd) at their true speed. Film it with Godot's movie writer:
#   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --audio-driver Dummy --resolution 1280x720 --fixed-fps 30 \
#     --write-movie /tmp/play.avi -s tools/play_showcase.gd -- [acts=light,mid,big,champion,buff_all,burn,enemy] [lead=<champion id>] [phone] [speed=1x]
# The movie writer records only the project's 1280x800 window: for a phone's shape leave it out and pass frames=<dir>, which
# saves every frame as a JPEG (ffmpeg -framerate 30 -i <dir>/f%04d.jpg out.mp4), with --resolution 2400x1080 or 1080x2400.
# Each act plays one card from your hand (or the enemy's) on a small board and waits until its effects are over.
# timing: no film, only how long the frames took while the effects played (run without --write-movie and --fixed-fps; same
#   machine, two builds, turn about).
# buffs=<champion id>,<champion id>...: the same buff to all your units, worn by one champion after another.
const TouchInput = preload("res://src/ui/touch_input.gd")
const ACTS = {
	"light": ["base:moth", 0], "mid": ["base:gorebull", 0], "big": ["base:loot_magma_colossus", 0], "champion": ["base:veyra", 0],
	"buff_all": ["base:trial_by_scars", 0], "buff_one": ["base:tempering_call", 0], "burn": ["base:pass_collapse", 0],
	"colossus": ["base:loot_iron_colossus", 0], "frost": ["base:chill", 0], "enemy": ["base:loot_magma_colossus", 1]}
const GAP = 24   # frames between one act's end and the next
var ui
var frame = 0
var plan = ["light", "mid", "big", "champion", "buff_all", "burn", "enemy"]
var buffs = []
var next_at = 40
var lead = "base:champ_veyra"
var battle_speed = "1x"
var ready_card = ""   # the card the next frames play
var ready_side = 0
var timing = false
var frames_dir = ""
var took = []            # milliseconds of every frame drawn while effects were playing
var stamp = 0

func _initialize():
	load("res://src/ui/card_widget.gd").art_budget_usec = 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("acts="):
			plan = Array(a.substr(5).split(","))
		elif a.begins_with("lead="):
			lead = a.substr(5)
		elif a.begins_with("buffs="):
			buffs = Array(a.substr(6).split(","))
			plan = []
		elif a.begins_with("speed="):
			battle_speed = a.substr(6)
		elif a.begins_with("frames="):
			frames_dir = a.substr(7)
			DirAccess.make_dir_recursive_absolute(frames_dir)
		elif a == "timing":
			timing = true
			Engine.max_fps = 0
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		elif a == "phone":
			TouchInput.force = true
			TouchInput.force_phone = true
			root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
			root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
			root.content_scale_size = TouchInput.layout_size(root.size)
	ui = load("res://src/ui/main.tscn").instantiate()
	ui.save_root = "user://showcase_profiles"
	root.add_child(ui)

func _process(_delta):
	frame += 1
	if timing:
		return _timed()
	if frames_dir != "" and frame > 40:
		root.get_texture().get_image().save_jpg("%s/f%04d.jpg" % [frames_dir, frame - 41], 0.88)
	if frame == 3:
		_start()
	if ready_card != "" and frame == next_at:
		if ready_card == "buff":
			ready_card = ""
			_buff()
		else:
			_play()
		next_at = frame + int(ui.fx_left() * 30.0) + GAP
		return false
	if frame < next_at or frame < 10:
		return false
	if plan.is_empty() and buffs.is_empty():
		return frame > next_at + 40
	_next()
	next_at = frame + 6
	return false

func _start():
	ui.profile["settings"]["effects"] = "full"
	ui.profile["settings"]["battle_speed"] = battle_speed
	ui.profile["settings"]["enemy_pace"] = "instant"
	ui.profile["settings"]["auto_pass"] = false
	ui.screenshot_setup("combat")
	ui.apply_settings()
	_board()
	ui.fx_before = {}
	ui._refresh()

# Sets the next act up; it is played a few frames on, from the card's place in the hand.
func _next():
	if not buffs.is_empty():
		_lead(buffs.pop_front())
		ui.fx_before = {}
		ui._refresh()
		ready_card = "buff"
	else:
		_act(plan.pop_front())

# The same acts on the real clock: every frame drawn until the effects are over is timed.
func _timed() -> bool:
	var now = Time.get_ticks_usec()
	if frame == 3:
		_start()
	elif frame > 40 and ready_card == "" and ui.fx_left() > 0.0:
		took.append((now - stamp) / 1000.0)
	elif frame > 40 and ready_card != "":
		if ready_card == "buff":
			ready_card = ""
			_buff()
		else:
			_play()
	elif frame > 40 and not (plan.is_empty() and buffs.is_empty()):
		_next()
	elif frame > 40:
		took.sort()
		print("frames %d, median %.1f ms, 95%% %.1f ms, longest %.1f ms" % [took.size(), took[took.size() / 2], took[int(took.size() * 0.95)], took.back()])
		return true
	stamp = Time.get_ticks_usec()
	return false

# A small board: three of yours, three of theirs, plenty of mana.
func _board():
	var g = ui.game
	for p in range(2):
		g.players[p]["board"].clear()
		g.players[p]["landmarks"].clear()
		for id in (["base:recruit", "base:gorebull", "base:moth", "base:troll"] if p == 0 and not buffs.is_empty() else ["base:recruit", "base:gorebull", "base:moth"] if p == 0 else ["base:troll", "base:recruit", "base:troll"]):
			g.summon(p, id)
		for u in g.players[p]["board"]:
			u["health_bonus"] = int(u.get("health_bonus", 0)) + 5
		g.players[p]["nexus"] = 30
	g._resolve_events()
	g.round_num = max(1, g.round_num)
	_lead(lead)

# Whose emblem your side's buffs wear (battle_screen.hero_face), a champion's id or its card's.
func _lead(id):
	var card = str(ui.db.champions[id]["card"]) if ui.db.champions.has(id) else id
	ui._screen_part()._leads = {"battle": ui.battle_serial, 0: card, 1: card}

func _act(id):
	var card = ACTS[id][0] if ACTS.has(id) else id
	var side = ACTS[id][1] if ACTS.has(id) else 0
	if card.begins_with("foe:"):
		card = card.substr(4)
		side = 1
	var g = ui.game
	while g.players[side]["board"].size() > 4:
		g.players[side]["board"].pop_back()
	ui.fx_before = {}
	g.players[side]["hand"] = [card, "base:recruit", "base:spark"]
	for p in range(2):
		g.players[p]["mana"] = 10
	g.players[side]["spell_mana"] = 3
	g.priority = side
	g.players[1 - side]["hand"] = []
	ui._refresh()
	ready_card = card
	ready_side = side

func _play():
	var g = ui.game
	var side = ready_side
	ready_card = ""
	for a in g.legal_actions(side):
		if a["type"] == "play" and int(a.get("index", -1)) == 0:
			ui._do(a)
			break
	if not g.stack.is_empty():
		for k in range(2):
			if not g.stack.is_empty():
				ui._do({"type": "pass", "player": g.priority})

func _buff():
	var g = ui.game
	load("res://src/engine/effects.gd").run_list(g, [{"op": "buff", "target": "all_allies", "power": 1, "health": 1}], {"player": 0, "source": -1}, 1)
	g._resolve_events()
	ui._refresh()
