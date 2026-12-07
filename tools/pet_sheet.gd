extends SceneTree
# Dev tool: a contact sheet of every pet (src/ui/pet_art.gd) in each mood, drawn the way the game draws them.
# xvfb-run -a godot --path . --audio-driver Dummy -s tools/pet_sheet.gd -- <out.png> [cell px] [t=<seconds>]
const PetArt = preload("res://src/ui/pet_art.gd")
const MOODS = [["", 0.0], ["happy", 1.0], ["pet", 1.0], ["trick", 0.0], ["sad", 1.0], ["sleep", 1.0]]
var frames = 0
var out = "user://pets.png"
var cell = 128
var at = 1.0
var sub: SubViewport

class Sheet extends Control:
	var cell = 128
	var at = 1.0
	func _draw():
		draw_rect(Rect2(Vector2.ZERO, size), Color("#070a1c"))
		for i in range(PetArt.KINDS.size()):
			for j in range(MOODS.size()):
				var r = Rect2(Vector2(j * cell, i * cell), Vector2(cell, cell))
				draw_rect(r.grow(-2), Color("#0d1230"))
				var mood = MOODS[j][0]
				PetArt.draw(self, PetArt.KINDS[i], r, {"t": at + i * 0.37, "mood": mood, "k": MOODS[j][1], "mt": 0.45 if mood != "trick" else 0.55, "seed": i})

func _initialize():
	var args = OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("t="):
			at = float(a.substr(2))
		elif a.is_valid_int():
			cell = int(a)
		else:
			out = a
	var view = Vector2i(cell * MOODS.size(), cell * PetArt.KINDS.size())
	sub = SubViewport.new()   # its own size: the window under Xvfb stays small
	sub.size = view
	sub.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sub)
	var s = Sheet.new()
	s.cell = cell
	s.at = at
	s.size = Vector2(view)
	sub.add_child(s)

func _process(_delta):
	frames += 1
	if frames == 4:
		sub.get_texture().get_image().save_png(out)
		quit()
	return false
