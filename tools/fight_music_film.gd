extends SceneTree
# Dev tool: a film with sound of the battle music following a fight (src/ui/drama/battle_music.gd), in the real battle:
# blows bring the enemy down step by step, then you, then both, then you win. Captions say what the music is doing.
#   xvfb-run -a godot --path . --fixed-fps 30 --write-movie /tmp/fight.avi -s tools/fight_music_film.gd
const Effects = preload("res://src/engine/effects.gd")
# [seconds, caption, damage to the enemy Nexus, damage to yours, the Nexus healths set before it (enemy, you)]
const ACTS = [[1.0, "Even fight", 0, 0, []], [6.0, "The enemy is falling: a drum joins", 11, 0, []], [13.0, "Closer: a steady march", 8, 0, []],
	[21.0, "You can win: every drum", 6, 0, []], [31.0, "Nearly beaten: a heartbeat", 0, 22, [30, 26]], [40.0, "One health left: it races", 0, 3, []],
	[47.0, "Both nearly down: heart and drums", 26, 0, []], [56.0, "", 9, 0, []], [62.0, "end", 0, 0, []]]
var ui
var t = 0.0
var act = 0
var words

func _initialize():
	ui = load("res://src/ui/main.tscn").instantiate()
	ui.save_root = "user://shot_profiles"
	root.add_child(ui)
	words = Label.new()
	words.add_theme_font_size_override("font_size", 30)
	words.add_theme_constant_override("outline_size", 10)
	words.add_theme_color_override("font_outline_color", Color.BLACK)
	words.position = Vector2(330, 86)
	words.z_index = 100
	root.add_child(words)

func _begin():
	for kv in [["music_volume", 100], ["sfx_volume", 45], ["effects", "full"], ["battle_drama", "full"], ["muted", false], ["auto_pass", false], ["ui_layout", "pc"], ["fight_music", true]]:
		ui.profile["settings"][kv[0]] = kv[1]
	ui.apply_settings()
	ui.start_config({"name": "The Ashen Judge", "player": {"deck": "base:starter_veyra", "nexus": 30}, "enemy": {"deck": "base:starter_orla", "nexus": 30}}, 21)
	for p in range(2):
		ui.game.apply({"type": "mulligan", "player": p, "indices": []})
	ui.ai_enabled = false
	for id in ["base:veyra", "base:recruit"]:
		ui.game.summon(0, id)
	for id in ["base:troll", "base:recruit", "base:recruit"]:
		ui.game.summon(1, id)
	ui.game.events.clear()
	ui._refresh()

func _process(delta):
	if ui.profile == null:
		return false
	if ui.game == null:
		_begin()
	t += delta
	if act >= ACTS.size() or t < ACTS[act][0]:
		return false
	var a = ACTS[act]
	act += 1
	if a[1] == "end":
		quit()
		return false
	words.text = a[1]
	var g = ui.game
	if not a[4].is_empty():
		g.players[1]["nexus"] = a[4][0]
		g.players[0]["nexus"] = a[4][1]
		ui.fx_before = {}
		ui._refresh()
	for hit in [[a[2], "enemy_nexus"], [a[3], "own_nexus"]]:
		if hit[0] > 0:
			Effects.run_list(g, [{"op": "damage", "target": hit[1], "amount": hit[0]}], {"player": 0, "source": g.players[0]["board"][0]["uid"]}, 1)
	g._resolve_events()
	ui._refresh()
	return false

func _finalize():
	print("fight music: ", ui.fight_music.now, " struck ", ui.music.layers.struck)
