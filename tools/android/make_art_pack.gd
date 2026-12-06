extends SceneTree
# Packs the phone card art into its own resource pack (tools/android/build_apk.sh runs it on the imported stage).
#   godot --headless --path <stage dir> -s <this file> -- <out.pck> [kind,kind to leave out]
# Every imported picture under res://art/<kind>/ goes in as its .import file plus the texture Godot made for it in
# res://.godot/imported/, which is all the game needs to load res://art/<kind>/<name> after
# ProjectSettings.load_resource_pack (src/content/art_pack.gd). Kinds left out (keyword icons by default) stay in the
# APK. Prints ART_PACK_PICTURES=<n>; exits 1 when nothing was packed or a texture is missing.

func _init():
	var args = OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("usage: -- <out.pck> [kinds to leave out]")
		quit(2)
		return
	var out = str(args[0])
	var keep = (str(args[1]) if args.size() > 1 else "keywords").split(",", false)
	var pck = PCKPacker.new()
	if pck.pck_start(out) != OK:
		printerr("cannot write " + out)
		quit(1)
		return
	var n = 0
	var bad = 0
	var kinds = Array(DirAccess.get_directories_at("res://art"))
	kinds.sort()
	for kind in kinds:
		if keep.has(kind):
			continue
		var dir = "res://art".path_join(kind)
		var files = Array(DirAccess.get_files_at(dir))
		files.sort()
		for f in files:
			if not f.ends_with(".import"):
				continue
			var cfg = ConfigFile.new()
			if cfg.load(dir.path_join(f)) != OK:
				bad += 1
				continue
			var targets = []
			for key in cfg.get_section_keys("remap") if cfg.has_section("remap") else []:
				if str(key).begins_with("path"):
					targets.append(str(cfg.get_value("remap", key)))
			if targets.is_empty() or targets.any(func(t): return not FileAccess.file_exists(t)):
				printerr("not imported: %s/%s" % [dir, f])
				bad += 1
				continue
			pck.add_file(dir.path_join(f), ProjectSettings.globalize_path(dir.path_join(f)))
			for t in targets:
				pck.add_file(t, ProjectSettings.globalize_path(t))
			n += 1
	pck.flush()
	print("ART_PACK_PICTURES=%d" % n)
	if bad > 0:
		printerr("%d pictures were not imported" % bad)
	quit(0 if n > 0 and bad == 0 else 1)
