extends SceneTree
# Dev tool: records Girlfriend mode's cheerleader Posy (src/ui/cheerleader.gd) going through her animations, one PNG
# per frame at 20 fps (1280x800; she sits at the left, her lines to her right), for a clip: idle, cheer, think (hint), sad, Heart Shield, win dance.
# xvfb-run -a godot --path . --audio-driver Dummy -s tools/posy_frames.gd -- <out dir>
const Cheerleader = preload("res://src/ui/cheerleader.gd")
const FPS = 20.0
# [seconds into the clip, line kind ("hint" = her suggestion)]
const SCRIPT = [[1.2, "kill"], [3.4, "hint"], [6.4, "hurt"], [9.2, "shield"], [11.4, "win"]]
const LENGTH = 14.0
var posy
var frame = 0
var out = "user://posy"
var next = 0

func _initialize():
	var args = OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var bg = ColorRect.new()
	bg.color = Color("#0b0f26")
	bg.size = Vector2(1280, 800)
	root.add_child(bg)
	posy = Cheerleader.new(null)
	posy.position = Vector2(60, 330)
	posy.scale = Vector2.ONE * 2.4
	posy.visible = true
	root.add_child(posy)
	posy.set_process(false)

func _process(_delta):
	frame += 1
	if frame < 4:
		return false
	var now = (frame - 4) / FPS
	posy.t = now
	posy.visible = true
	while next < SCRIPT.size() and now >= SCRIPT[next][0]:
		var kind = SCRIPT[next][1]
		if kind == "hint":
			posy._show("Psst... cast Cinder Bolt!", "hint")
			posy.act("think")
		else:
			posy.say(kind)
		next += 1
	if posy.said != "" and now - posy.said_at > 2.0:
		posy._show("")
	posy.queue_redraw()
	if frame > 5:
		root.get_texture().get_image().save_png("%s/f_%04d.png" % [out, frame - 6])
	if now >= LENGTH:
		quit()
	return false
