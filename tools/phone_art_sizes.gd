extends "res://tools/screenshot.gd"
# Dev tool: how wide each picture is drawn on the glass, against how wide its file is (3.0.1: phones showed a 184 px
# card picture 1,322 px wide). Same arguments as tools/screenshot.gd (it takes the picture too), plus "art=<folder>" to
# read the pictures from another art folder, for example the phone's (<stage>/art of tools/android/stage_project.py):
#   xvfb-run -a -s "-screen 0 2400x2400x24" godot --path . --audio-driver Dummy --rendering-method gl_compatibility
#     -s tools/phone_art_sizes.gd -- showroom out.png 2400x1080 phone art=/tmp/stage/art
# Prints "<drawn px> <file px> <times enlarged> <file>" for every picture bigger than its file, largest first.
const ArtFolder = preload("res://src/content/art_folder.gd")

func _initialize():
	for a in OS.get_cmdline_user_args():
		if a.begins_with("art="):
			ArtFolder.roots_override = [a.substr(4)]
	load("res://src/ui/card_widget.gd").thumb_cache = false   # never a saved copy of another folder's picture
	super()

func _process(delta):
	if frames + 1 == shot_at:
		var found = {}
		_walk(root, float(root.size.x) / root.get_visible_rect().size.x, found)
		var rows = found.values()
		rows.sort_custom(func(a, b): return a[2] > b[2])
		for r in rows:
			print("ART %5d %5d %5.2f %s" % r)
	return super(delta)

func _walk(n, scale, found):
	if n is Control and n.is_visible_in_tree():
		var file = str(n.info.get("art_file", "")) if "info" in n and n.info is Dictionary else str(n.art_file) if "art_file" in n else ""
		if file != "" and n.get_global_rect().intersects(root.get_visible_rect()):
			var px = n.size.x * n.get_global_transform().get_scale().x * scale
			var img = ArtFolder.load_image(file)
			if img != null and px > img.get_width() and px > float(found.get(file, [0])[0]):
				found[file] = [px, img.get_width(), px / img.get_width(), file]
	for c in n.get_children():
		_walk(c, scale, found)
