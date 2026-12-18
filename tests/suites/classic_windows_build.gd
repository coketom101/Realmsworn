extends "res://tests/suite.gd"
# W. Moved out of tests/run_tests.gd (refactor, 2026-12-18): the runner's helpers are `runner.<name>`.indows build
const SmokeTest = preload("res://src/build/smoke_test.gd")

# The .exe takes its file and product version from project.godot; the game shows main.VERSION. Keep them equal.
func test_windows_build_version_matches_project():
	var main_script = load("res://src/ui/main.gd")
	check(str(ProjectSettings.get_setting("application/config/version")) == main_script.VERSION,
		"project.godot config/version (%s) == main.VERSION (%s)" % [ProjectSettings.get_setting("application/config/version"), main_script.VERSION])
	check(ResourceLoader.exists(str(ProjectSettings.get_setting("application/config/icon"))), "the app icon exists")
	var cfg = ConfigFile.new()
	check(cfg.load("res://export_presets.cfg") == OK and cfg.get_value("preset.0", "platform", "") == "Windows Desktop", "a Windows Desktop export preset")
	check("*.json" in str(cfg.get_value("preset.0", "include_filter", "")), "raw JSON content goes into the PCK")
	check(FileAccess.file_exists(str(cfg.get_value("preset.0.options", "application/icon", ""))), "the .ico for the .exe exists")
	completed = true

# The --smoke-test run that checks an exported build passes in the project too (and leaves nothing behind).
func test_windows_build_smoke_test_passes():
	check(not SmokeTest.wanted(), "only runs when asked for")
	var ui = load("res://src/ui/main.gd").new()
	ui.save_root = "user://test_smoke_profiles"
	ui.packs_root = "user://test_smoke_packs"
	ui._ready()
	var smoke = SmokeTest.new()
	var failed = smoke.run(ui)
	check(failed == 0, "smoke test: " + str(smoke.lines.filter(func(l): return "FAIL" in l)))
	check(smoke.lines.size() >= 13, "every smoke check ran")
	check(not DirAccess.dir_exists_absolute(SmokeTest.TEMP), "its test files are removed")
	ui.free()
	completed = true
