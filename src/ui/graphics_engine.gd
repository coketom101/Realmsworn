extends RefCounted
# Which renderer the game draws with (Settings > Display "Graphics engine"; phone speed and memory pass, 2026-12-10).
# The renderer is picked by Godot before any game code runs, so this choice is not kept in the profile: it lives in
# user://graphics.cfg, a project settings override file that project.godot names
# (application/config/project_settings_override). The new choice takes effect on the next start.
#   auto:   "Standard": Godot's default for the device (Forward+ on a PC, Mobile on phones; both Vulkan, with
#           Godot's own OpenGL fallback when Vulkan is missing). The file is removed.
#   opengl: the Compatibility renderer (OpenGL / OpenGL ES 3). This 2D game looks the same on it; in the cloud walk
#           it held ~115 MB less memory on a phone screen (tools/memory_walk.gd -- phone) at the same frame cost.
# Tools and tests that pass --rendering-method on the command line win over this file.
const PATH = "user://graphics.cfg"
const CHOICES = [["auto", "Standard (Vulkan)"], ["opengl", "Light (OpenGL)"]]
const KEYS = ["renderer/rendering_method", "renderer/rendering_method.mobile"]

# The saved choice: "opengl" when the file asks for the Compatibility renderer, else "auto".
static func chosen(path = PATH) -> String:
	var cfg = ConfigFile.new()
	if cfg.load(path) != OK:
		return "auto"
	for k in KEYS:
		if str(cfg.get_value("rendering", k, "")) == "gl_compatibility":
			return "opengl"
	return "auto"

# Saves a choice for the next start. Returns true when the file now says what was asked.
static func choose(choice: String, path = PATH) -> bool:
	if choice != "opengl":
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path) if path.begins_with("user://") else path)
		return chosen(path) == "auto"
	var cfg = ConfigFile.new()
	for k in KEYS:
		cfg.set_value("rendering", k, "gl_compatibility")
	return cfg.save(path) == OK and chosen(path) == "opengl"

# What the game draws with right now: "opengl" or "vulkan" (also "none" when headless).
static func running() -> String:
	var m = RenderingServer.get_current_rendering_method()
	if m == "gl_compatibility":
		return "opengl"
	if m in ["forward_plus", "mobile"]:
		return "vulkan"
	return "none"

# The settings row's note: what runs now, and whether a restart is waiting.
static func note(choice: String, now: String) -> String:
	var want = "opengl" if choice == "opengl" else "vulkan"
	var running_text = {"opengl": "Running on OpenGL now.", "vulkan": "Running on Vulkan now.", "none": ""}[now]
	var restart = ""
	if now != "none" and want != now and not _forced():
		restart = " This device has no Vulkan, so the game stays on OpenGL." if _fell_back() else " Restart the game to switch."
	return ("Light (OpenGL) uses less memory and can run smoother on older or cheaper phones; Standard (Vulkan) can be faster on newer ones. Both look the same. "
		+ running_text + restart).strip_edges()

# A tool chose the renderer on the command line (it wins over the file).
static func _forced() -> bool:
	for a in OS.get_cmdline_args():
		if a.begins_with("--rendering-method") or a.begins_with("--rendering-driver"):
			return true
	return false

# Godot itself fell back to OpenGL (no Vulkan on this device): Automatic cannot switch to Vulkan.
static func _fell_back() -> bool:
	var asked = str(ProjectSettings.get_setting("rendering/renderer/rendering_method", ""))
	return asked != "gl_compatibility" and RenderingServer.get_current_rendering_method() == "gl_compatibility"
