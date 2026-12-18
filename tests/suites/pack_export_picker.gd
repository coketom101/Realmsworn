extends "res://tests/suite.gd"
# Pack Export asks where to write through the system file window (phones can't reach a typed user:// path).

func test_pack_export_asks_for_a_file():
	var root = "user://test_pack_export_picker"
	runner.rm_tree(root)
	runner.rm_tree(root + "_out")
	runner.make_pack(root, "alpha", [runner.pack_card("alpha:wolf", "Alpha Wolf")])
	var ui = load("res://src/ui/main.gd").new()
	ui.save_root = "user://test_pack_export_profiles"
	ui.packs_root = root
	ui._ready()
	ui.show_packs()
	var p = ui.packs_ui
	var d = p.export_dialog("alpha", true)
	check(d.file_mode == FileDialog.FILE_MODE_SAVE_FILE and d.access == FileDialog.ACCESS_FILESYSTEM, "export opens a save-file window")
	check(d.current_file == "alpha.json" and d.filters.size() == 1 and d.filters[0].begins_with("*.json"), "the window suggests the pack's own name")
	d.free()
	check(p.export_file_name("alpha", false) == "alpha-no-art.json", "without art gets its own name")
	check(p.export_file_name("a:b/c", true) == "a_b_c.json", "file names drop path letters")
	var out = root + "_out/deep/alpha.json"
	check(p.export_to("alpha", out, true) and FileAccess.file_exists(out), "export writes the chosen file (folders made)")
	check(p.note.begins_with("Exported") and p.note.contains(out), "the note names where it went")
	var data = JSON.parse_string(FileAccess.get_file_as_string(out))
	check(typeof(data) == TYPE_DICTIONARY and data.get("id") == "alpha" and data.get("format") == "poc-pack", "the exported file is the pack")
	check(not p.export_to("alpha", "user://", true) and p.note.begins_with("Could not write"), "a path that can't be written says so")
	runner.rm_tree(root)
	runner.rm_tree(root + "_out")
	completed = true
