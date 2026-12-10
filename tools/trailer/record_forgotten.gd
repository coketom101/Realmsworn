extends SceneTree
# Dev tool: records The Forgotten One's champion trailer shots as numbered JPEG frames, the same way
# tools/trailer/record.gd records the main trailer's shots.
#   xvfb-run -a -s "-screen 0 2560x1440x24" godot --path . --audio-driver Dummy --fixed-fps 30 \
#     -s tools/trailer/record_forgotten.gd -- <shot> <frames dir>
# Emberlyn Hushwood and her dogs Shadow and Phoenix:
# Shots: summon (Emberlyn played, the dogs run in), attack (Shadow slips past, Phoenix falls and rises again),
# level (Emberlyn levels up twice beside her dogs), protect (Emberlyn is hit and her dogs answer), round (Devoted
# grows on every dog at Round Start), rise (Phoenix falls to a huge blocker and her Last Breath brings her back). Each is a real battle (Combat), moved on with the same actions the player makes.
const ME = 0
const FOE = 1
const LAST = {"summon": 200, "attack": 260, "level": 270, "protect": 200, "round": 230, "rise": 260,
	"teach_summon": 200, "teach_lesson": 200, "teach_level": 300, "teach_attack": 280}
var ui
var frames = 0
var shot_name = "summon"
var dir = "user://trailer_dogs"
var view = Vector2i(1920, 1080)
var uids = {}

func _initialize():
	var args = OS.get_cmdline_user_args()
	if args.size() > 0:
		shot_name = args[0]
	if args.size() > 1:
		dir = args[1]
	DirAccess.make_dir_recursive_absolute(dir)
	DisplayServer.window_set_size(view)
	root.size = view
	load("res://src/ui/card_widget.gd").art_budget_usec = 0
	ui = load("res://src/ui/main.tscn").instantiate()
	ui.save_root = "user://trailer_profiles"
	root.add_child(ui)

func _setup():
	var s = ui.profile["settings"]
	s["ui_layout"] = "pc"
	s["touch_layout"] = "off"
	s["auto_pass"] = false
	s["effects"] = "full"
	s["painted_fx"] = "full"
	s["speech_bubbles"] = true
	ui.apply_settings()
	ui.start_game("base:enc_hours", 21)
	ui._on_confirm_mulligan()
	var g = ui.game
	for p in range(2):
		g.players[p]["board"] = []
		g.players[p]["hand"] = g.players[p]["hand"].slice(0, 3)
	var mine = ["forgotten:shadow", "forgotten:emberlyn", "forgotten:phoenix"]
	if shot_name in ["summon", "teach_summon"]:
		mine = []
	elif shot_name in ["teach_lesson", "teach_level"]:
		mine = ["forgotten:drystan", "forgotten:evelune"]
	elif shot_name == "teach_attack":
		mine = ["forgotten:drystan_3", "forgotten:evelune_3"]
	for id in mine:
		uids[id] = g.summon(ME, id)["uid"]
	var foes = ["base:recruit", "base:brute", "base:troll"] if not shot_name in ["attack", "rise"] else ["base:brute", "base:recruit"]
	for id in foes:
		uids[id] = g.summon(FOE, id)["uid"]
	if shot_name == "rise":
		# a brute big enough to take Phoenix down, so her Last Breath brings her back
		for u in g.players[FOE]["board"]:
			if u["uid"] == uids["base:brute"]:
				u["power"] = 9
				u["health"] = 12
	g.events.clear()
	g.phase = "main"
	g.priority = ME
	g.attacking_player = -1
	g.players[ME]["attack_token"] = true
	g.players[ME]["mana"] = 10
	g.players[FOE]["nexus"] = 14
	g.sandbox = false
	ui.show_tools = false
	ui.profile["settings"]["enemy_pace"] = "instant"
	ui.fit_canvas()
	ui._refresh()

func _play(card, target = -1):
	var g = ui.game
	g.players[ME]["hand"].insert(0, card)
	g.players[ME]["mana"] = 10
	g.priority = ME
	ui._refresh()
	ui._do({"type": "play", "player": ME, "index": 0, "target": target})

func _step():
	var g = ui.game
	match shot_name:
		"summon":
			if frames == 24:
				_play("forgotten:emberlyn")
		"attack", "rise":
			if frames == 20:
				# Shadow and Phoenix attack; the brute steps in front of Phoenix (Shadow is Elusive: nothing can block it)
				g.apply({"type": "attack", "player": ME, "attackers": [{"attacker": uids["forgotten:shadow"]}, {"attacker": uids["forgotten:phoenix"]}]})
				if g.phase == "block":
					g.apply({"type": "block", "player": FOE, "blocks": {uids["forgotten:phoenix"]: uids["base:brute"]}})
				ui._refresh()
			if frames == 60:
				ui._do({"type": "pass", "player": ME})
		"level":
			if frames == 24:
				g.players[ME]["counters"]["devotion"] = 4
				_play("base:moth")
			if frames == 150:
				g.players[ME]["counters"]["devotion"] = 12
				_play("base:moth")
		"protect":
			if frames == 24:
				_play("base:spark", uids["forgotten:emberlyn"])
		"round":
			if frames == 20:
				ui._do({"type": "pass", "player": ME})
		"teach_summon":
			if frames == 24:
				_play("forgotten:drystan")
		"teach_lesson":
			if frames == 24:
				_play("forgotten:lesson_courage")
			if frames == 110:
				_play("forgotten:lesson_kindness")
		"teach_level":
			if frames == 24:
				g.players[ME]["counters"]["lessons"] = 2
				_play("forgotten:lesson_courage")
			if frames == 160:
				g.players[ME]["counters"]["lessons"] = 5
				_play("forgotten:lesson_stand_tall")
		"teach_attack":
			if frames == 20:
				ui._do({"type": "attack", "player": ME, "attackers": [{"attacker": uids["forgotten:drystan_3"]}, {"attacker": uids["forgotten:evelune_3"]}]})
			if frames == 30 and g.phase == "block":
				g.apply({"type": "block", "player": FOE, "blocks": {uids["forgotten:evelune_3"]: uids["base:recruit"], uids["forgotten:drystan_3"]: uids["base:brute"]}})
				ui._refresh()
			if frames == 90:
				ui._do({"type": "pass", "player": ME})

func _process(_delta):
	frames += 1
	if frames == 2:
		_setup()
	if frames > 2:
		_step()
	if frames >= 6:
		root.get_texture().get_image().save_jpg("%s/f%04d.jpg" % [dir, frames - 6], 0.93)
	if frames >= LAST.get(shot_name, 200):
		quit()
	return false
