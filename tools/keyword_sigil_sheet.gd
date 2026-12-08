extends SceneTree
# Dev tool: every keyword's own animation (src/ui/keyword_sigils.gd, looks from assets/keyword_anims.json) and every
# card-effect look, drawn at one moment of their run, a page at a time, to check them by eye.
#   xvfb-run -a godot --path . --audio-driver Dummy --resolution 1560x1080 -s tools/keyword_sigil_sheet.gd -- <out prefix> [t=0.45] [effects]
# Writes <out prefix>_<page>.png (24 per page; run with --resolution 1560x1080). "effects" draws the 22 card-effect looks instead of the keywords.
const Sigils = preload("res://src/ui/keyword_sigils.gd")
const COLS = 6
const ROWS = 4
const CELL = Vector2(260, 240)
const CARD = Vector2(96, 100)   # about a back-row card on the board

var prefix = "/tmp/sigils"
var t_at = 0.45
var entries = []
var page = 0
var frames = 0
var holder = null

func _initialize():
	var effects = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("t="):
			t_at = float(a.substr(2))
		elif a == "effects":
			effects = true
		else:
			prefix = a
	var d = Sigils.data()
	if effects:
		for k in d.get("effects", {}):
			entries.append([k, d["effects"][k]])
	else:
		var ids = d.get("keywords", {}).keys()
		ids.sort()
		for k in ids:
			entries.append([k, d["keywords"][k]])
	root.size = Vector2i(int(CELL.x * COLS), int(CELL.y * ROWS))
	_build()

func _build():
	if holder != null:
		holder.queue_free()
	holder = Control.new()
	holder.size = Vector2(root.size)
	root.add_child(holder)
	var bg = ColorRect.new()
	bg.color = Color("#080b1c")
	bg.size = holder.size
	holder.add_child(bg)
	var start = page * COLS * ROWS
	for i in range(COLS * ROWS):
		if start + i >= entries.size():
			break
		var e = entries[start + i]
		var cell = Vector2((i % COLS) * CELL.x, (i / COLS) * CELL.y)
		var mid = cell + Vector2(CELL.x / 2, CELL.y / 2 - 8)
		var card = ColorRect.new()
		card.color = Color(0.16, 0.18, 0.28)
		card.size = CARD
		card.position = mid - CARD / 2
		holder.add_child(card)
		var s = Sigils.make(e[1], CARD, false)
		s.position = mid - s.size / 2
		s.t = t_at
		holder.add_child(s)
		var label = Label.new()
		var r = e[1]
		label.text = "%s\n%s %s%s" % [str(e[0]).get_slice(":", 1) if ":" in str(e[0]) else str(e[0]), r.get("motion", ""), r.get("shape", ""), " (bad)" if r.get("bad", false) else ""]
		label.position = cell + Vector2(4, CELL.y - 34)
		label.size = Vector2(CELL.x - 8, 30)
		label.clip_text = true
		label.add_theme_font_size_override("font_size", 11)
		label.add_theme_color_override("font_color", Color(0.85, 0.85, 0.95))
		holder.add_child(label)
	frames = 0

func _process(_d):
	frames += 1
	if frames < 4:
		return false
	var img = root.get_texture().get_image()
	var path = "%s_%d.png" % [prefix, page]
	img.save_png(path)
	print("wrote ", path)
	page += 1
	if page * COLS * ROWS >= entries.size():
		quit()
		return true
	_build()
	return false
