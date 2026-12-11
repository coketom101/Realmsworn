extends SceneTree
# Packs the phone card art into its own resource pack (tools/android/build_apk.sh runs it on the imported stage).
#   godot --headless --path <stage dir> -s <this file> -- <out.pck> [kind,kind to leave out] [root folder]
# Every imported picture under res://art/<kind>/ goes in as its .import file plus the texture Godot made for it in
# res://.godot/imported/, which is all the game needs to load res://art/<kind>/<name> after
# ProjectSettings.load_resource_pack (src/content/art_pack.gd). Kinds left out (keyword icons by default) stay in the
# APK. Prints ART_PACK_PICTURES=<n>; exits 1 when nothing was packed or a texture is missing.
# The phone music pack (2026-12-07, src/content/music_pack.gd) is made the same way from another root:
#   -- <out.pck> core res://assets/music   (every imported track under assets/music/<folder>/ except core)
# The PC music and sounds pack (2026-12-08, tools/windows/pc_audio.py) names its files in a list instead:
#   -- <out.pck> list=<file>   (one res:// path per line, e.g. res://assets/sfx/ai/kw_deep.ogg)
# The packed .import file holds only its [remap] section (2.1): that is all Godot reads to load a picture in an
# exported game, and the import settings below it were 0.75 kB a picture (6 MB of an 8,301-picture pack).
# Plain pictures (2026-12-11): a picture file with no .import beside it (stage_project.py --split-art writes the
# art pack's pictures as plain WebP files in .gdignore'd folders) goes in as it is; the game reads it with FileAccess
# (ArtFolder.load_image). Godot's own imports came to about 1.16 x the size of the same pictures as WebP files.
const PLAIN_EXTS = ["png", "jpg", "jpeg", "webp"]
const SLIM_DIR = "res://.godot/art_pack_imports"

# The text of an .import file up to its second section: the [remap] block Godot loads the picture by.
static func slim_import(text: String) -> String:
	var out = PackedStringArray()
	var sections = 0
	for line in text.split("\n"):
		if line.begins_with("["):
			sections += 1
			if sections > 1:
				break
		out.append(line)
	return "\n".join(out).strip_edges() + "\n"

func _init():
	var args = OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("usage: -- <out.pck> [kinds to leave out]")
		quit(2)
		return
	var out = str(args[0])
	var keep = (str(args[1]) if args.size() > 1 else "keywords").split(",", false)
	var root = str(args[2]) if args.size() > 2 else "res://art"
	var pck = PCKPacker.new()
	if pck.pck_start(out) != OK:
		printerr("cannot write " + out)
		quit(1)
		return
	var n = 0
	var bad = 0
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SLIM_DIR))
	var entries = []   # .import files to pack
	var plain = []     # picture files packed as they are
	if keep.size() == 1 and keep[0].begins_with("list="):
		for line in FileAccess.get_file_as_string(keep[0].substr(5)).split("\n"):
			if line.strip_edges() != "":
				entries.append(line.strip_edges() + ".import")
	else:
		var kinds = Array(DirAccess.get_directories_at(root))
		kinds.sort()
		for kind in kinds:
			if keep.has(kind):
				continue
			var dir = root.path_join(kind)
			var files = Array(DirAccess.get_files_at(dir))
			files.sort()
			for f in files:
				if f.ends_with(".import"):
					entries.append(dir.path_join(f))
				elif PLAIN_EXTS.has(f.get_extension().to_lower()) and not files.has(f + ".import"):
					plain.append(dir.path_join(f))
	for path in plain:
		pck.add_file(path, ProjectSettings.globalize_path(path))
		n += 1
	for imp in entries:
		var cfg = ConfigFile.new()
		if cfg.load(imp) != OK:
			printerr("not imported: %s" % imp)
			bad += 1
			continue
		var targets = []
		for key in cfg.get_section_keys("remap") if cfg.has_section("remap") else []:
			if str(key).begins_with("path"):
				targets.append(str(cfg.get_value("remap", key)))
		if targets.is_empty() or targets.any(func(t): return not FileAccess.file_exists(t)):
			printerr("not imported: %s" % imp)
			bad += 1
			continue
		# PCKPacker reads its files at flush(), so the slim copies stay on disk until then.
		var slim = SLIM_DIR.path_join("%d.import" % n)
		var fh = FileAccess.open(slim, FileAccess.WRITE)
		if fh == null:
			printerr("cannot write " + slim)
			bad += 1
			continue
		fh.store_string(slim_import(FileAccess.get_file_as_string(imp)))
		fh.close()
		pck.add_file(imp, ProjectSettings.globalize_path(slim))
		for t in targets:
			pck.add_file(t, ProjectSettings.globalize_path(t))
		n += 1
	pck.flush()
	print("ART_PACK_PICTURES=%d" % n)
	if bad > 0:
		printerr("%d pictures were not imported" % bad)
	quit(0 if n > 0 and bad == 0 else 1)
