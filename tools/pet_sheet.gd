extends SceneTree
# Dev tool: contact sheets of the pets (src/ui/pet_art.gd + pet_maker.gd), drawn the way the game draws them.
# xvfb-run -a godot --path . --audio-driver Dummy -s tools/pet_sheet.gd -- <out.png> [cell px] [t=<seconds>] [grid]
#   [tier=<tier>] [kinds=a,b,c]
#   default: one row per pet, one column per mood;  grid: every pet idle, ten to a row, with its name and tier colour
const PetArt = preload("res://src/ui/pet_art.gd")
const Pets = preload("res://src/progression/pets.gd")
const MOODS = [["", 0.0], ["happy", 1.0], ["pet", 1.0], ["trick", 0.0], ["sad", 1.0], ["sleep", 1.0]]
var frames = 0
var out = "user://pets.png"
var cell = 128
var at = 1.0
var grid = false
var kinds = []
var sub: SubViewport

class Sheet extends Control:
	var cell = 128
	var at = 1.0
	var grid = false
	var kinds = []
	func _draw():
		draw_rect(Rect2(Vector2.ZERO, size), Color("#070a1c"))
		var font = ThemeDB.fallback_font
		for i in range(kinds.size()):
			var kind = kinds[i]
			if grid:
				var r = Rect2(Vector2((i % 10) * cell, (i / 10) * (cell + 18)), Vector2(cell, cell))
				var tier = Pets.tier_of(kind)
				draw_rect(r.grow(-2), Color("#0d1230"))
				draw_rect(r.grow(-2), Color(Pets.TIER_COLOURS.get(tier, Color.WHITE), 0.6), false, 2.0)
				PetArt.draw(self, kind, r, {"t": at + i * 0.37, "mood": "", "k": 0.0, "seed": i})
				var name = str(Pets.entry(kind).get("name", kind))
				draw_string(font, Vector2(r.position.x + 4, r.end.y + 14), name, HORIZONTAL_ALIGNMENT_LEFT, cell - 8, 13, Pets.TIER_COLOURS.get(tier, Color.WHITE))
				continue
			for j in range(MOODS.size()):
				var r = Rect2(Vector2(j * cell, i * cell), Vector2(cell, cell))
				draw_rect(r.grow(-2), Color("#0d1230"))
				var mood = MOODS[j][0]
				PetArt.draw(self, kind, r, {"t": at + i * 0.37, "mood": mood, "k": MOODS[j][1], "mt": 0.45 if mood != "trick" else 0.55, "seed": i})

func _initialize():
	var tier = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("t="):
			at = float(a.substr(2))
		elif a.begins_with("tier="):
			tier = a.substr(5)
		elif a.begins_with("kinds="):
			kinds = Array(a.substr(6).split(","))
		elif a == "grid":
			grid = true
		elif a.is_valid_int():
			cell = int(a)
		else:
			out = a
	if kinds.is_empty():
		for e in Pets.catalog():
			if tier == "" or str(e.get("tier", "")) == tier:
				kinds.append(str(e["kind"]))
	var view = Vector2i(cell * 10, ((kinds.size() + 9) / 10) * (cell + 18)) if grid else Vector2i(cell * MOODS.size(), cell * kinds.size())
	sub = SubViewport.new()   # its own size: the window under Xvfb stays small
	sub.size = view
	sub.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sub)
	var s = Sheet.new()
	s.cell = cell
	s.at = at
	s.grid = grid
	s.kinds = kinds
	s.size = Vector2(view)
	sub.add_child(s)

func _process(_delta):
	frames += 1
	if frames == 4:
		sub.get_texture().get_image().save_png(out)
		quit()
	return false
