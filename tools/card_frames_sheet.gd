extends SceneTree
# Dev tool: contact sheet of the card frames (src/ui/card_frame.gd), one row per region: a common, rare, epic and
# legendary unit, a champion, a spell, an equipment or landmark, a Gilded copy, a board tile and a lane card.
#   xvfb-run -a godot --path . --audio-driver Dummy -s tools/card_frames_sheet.gd -- <out.png> [w=150] [only=Frostmere,Gearhaven]
#       [cols=common,legendary,champion,spell] [rows=8] [page=1] [scale=2]
# The rarity is set by the column (a region need not own a legendary unit), so every frame of a region is seen.
const CW = preload("res://src/ui/card_widget.gd")
const COLS = ["common", "rare", "epic", "legendary", "champion", "spell", "gear", "gilded", "tile", "lane"]
var ui
var frame = 0
var out = "user://card_frames.png"
var w = 150.0
var only = []
var cols = COLS
var rows = 6
var page = 1
var zoom = 1.0
var mark = "none"

func _initialize():
	for a in OS.get_cmdline_user_args():
		var v = a.get_slice("=", 1)
		match a.get_slice("=", 0):
			"w": w = float(v)
			"only": only = Array(v.split(","))
			"cols": cols = Array(v.split(","))
			"rows": rows = int(v)
			"page": page = int(v)
			"scale": zoom = float(v)
			"mark": mark = v
			_: out = a
	CW.art_budget_usec = 0
	CW.async_art = false
	load("res://src/ui/card_frame.gd").threaded = false
	ui = load("res://src/ui/main.gd").new()
	ui.save_root = "user://shot_frames"
	root.add_child(ui)

func _regions() -> Array:
	var names = load("res://src/ui/region_icon.gd").index().keys()
	names.append("")   # cards of no region
	var pick = names.filter(func(n): return only.is_empty() or only.any(func(o): return o.to_lower() == n or (o == "none" and n == "")))
	return pick.slice((page - 1) * rows, page * rows)

func _find(region, want) -> String:
	for id in ui.db.cards:
		var c = ui.db.cards[id]
		if ui.db.art_file(id) == "" or "@" in id:
			continue
		var champ = c.get("champion", false) or c["type"] == "champion"
		var fits = {"spell": c["type"] == "spell", "gear": c["type"] in ["equipment", "landmark"], "champion": champ}.get(want, c["type"] == "unit" and not champ)
		if fits and ui.card_region(id).to_lower() == region:
			return id
	return ""

func _build():
	ui.visible = false
	var bg = ColorRect.new()
	bg.color = Color("#141a2c")
	root.add_child(bg)
	var h = w * 1.4
	var y = 16.0
	var right = 0.0
	for region in _regions():
		var x = 16.0
		for col in cols:
			var sz = Vector2(w, h)
			var id = _find(region, col)
			if id == "":
				x += w + 20
				continue
			var info = ui._card_info(id).duplicate(true)
			if col in ["common", "rare", "epic", "legendary"]:
				info["rarity"] = col
			elif col == "gilded":
				info["gilded"] = true
			elif col in ["tile", "lane"]:
				info["rarity"] = "epic" if col == "tile" else "legendary"
				sz = Vector2(165, 121) * w / 150.0 if col == "tile" else Vector2(219, 135) * w / 150.0
				info = ui._tile_info(info, 0, null, col == "lane")
			var c = CW.new()
			c.size = sz
			c.custom_minimum_size = sz
			c.position = Vector2(x, y)
			root.add_child(c)
			c.setup(info, mark, col in ["tile", "lane"])
			x += sz.x + 20
		right = max(right, x)
		y += h + 22
	bg.size = Vector2(right, y)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.size = Vector2i(bg.size * zoom)
	root.content_scale_size = Vector2i(bg.size)

func _process(_d):
	frame += 1
	if frame == 3:
		_build()
	if frame == 12:
		CW.finish_art()
	if frame == 20:
		root.get_texture().get_image().save_png(out)
		print("saved ", out)
		quit()
	return false
