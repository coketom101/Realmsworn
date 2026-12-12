extends SceneTree
# Dev tool: how long the enemy AI thinks per move, on this machine (2026-12-12, game feel: the enemy's move runs on
# the main thread, so a long think is a frozen frame).
#   godot --headless --path . -s tools/ai_think_time.gd -- [battles=4] [enc=base:enc_hours] [level=normal|hard|easy]
func _initialize():
	var battles = 4
	var enc = "base:enc_hours"
	var level = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("battles="):
			battles = int(a.get_slice("=", 1))
		elif a.begins_with("enc="):
			enc = a.get_slice("=", 1)
		elif a.begins_with("level="):
			level = a.get_slice("=", 1)
	var ui = load("res://src/ui/main.gd").new()
	ui.save_root = "user://ai_think_profiles"
	ui._ready()
	var times = []
	var me = load("res://src/ai/ai_player.gd").new("midrange", "normal", {})
	for b in range(battles):
		ui.start_game(enc, 300 + b)
		if level != "":
			ui.ai = load("res://src/ai/ai_player.gd").new("midrange", level, {})
		var g = ui.game
		var guard = 0
		while g.phase != "over" and guard < 600:
			guard += 1
			var p = 1 if (g.phase != "mulligan" and g.priority == 1) else 0
			if g.phase == "mulligan":
				g.apply({"type": "mulligan", "player": 0, "indices": []})
				if g.phase == "mulligan":
					g.apply({"type": "mulligan", "player": 1, "indices": []})
				continue
			var t0 = Time.get_ticks_usec()
			var act = (ui.ai if p == 1 else me).choose(g, p)
			if p == 1:
				times.append((Time.get_ticks_usec() - t0) / 1000.0)
			if not g.apply(act):
				break
	times.sort()
	var n = times.size()
	if n > 0:
		print("AI THINK level=%s moves %d  median %.1f ms  90th %.1f ms  99th %.1f ms  max %.1f ms" % [level if level != "" else "default", n, times[n / 2], times[int(n * 0.9)], times[min(n - 1, int(n * 0.99))], times[n - 1]])
	ui.free()
	quit()
