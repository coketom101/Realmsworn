extends SceneTree
# Dev tool: the victory picture (src/ui/victory_picture.gd) of a made-up won run, both shapes, as <out>_tall.png and
# <out>_wide.png: xvfb-run -a godot --path . --audio-driver Dummy -s tools/victory_picture.gd -- <out> [champion id]
# [hit=<card id>:<damage>] [long] [nightmare]
# [pair=<champion id>] (a second champion beside it). The run is the one of the run_story screenshot scenario.
const VictoryPicture = preload("res://src/ui/victory_picture.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
var ui
var frames = 0
var jobs = []

func _initialize():
	CardWidget.art_budget_usec = 0
	ui = load("res://src/ui/main.gd").new()
	ui.save_root = "user://shot_profiles"
	root.add_child(ui)

func _process(_delta):
	frames += 1
	var args = OS.get_cmdline_user_args()
	if frames == 2:
		ui.screenshot_setup("run_story_long" if args.has("long") else "run_story")
		var e = ui.run_history.runs[0].duplicate(true)
		for a in args:
			if ui.db.champions.has(a):
				var c = ui.db.champions[a]
				var forms = ui.db.level_forms(ui.db.cards[c["card"]])
				e["champion_name"] = c["name"]
				e["form"] = str(forms[-1]) if not forms.is_empty() else str(c["card"])
				e["deck"] = _deck_of(a)
				e["best_hit"]["from"] = "card:" + e["form"]
			elif a.begins_with("pair="):
				e["partner"] = a.trim_prefix("pair=")
				e["partner_form"] = str(ui.db.champions[e["partner"]]["card"])
			elif a.begins_with("hit="):
				e["best_hit"]["from"] = "card:" + a.trim_prefix("hit=").rsplit(":", true, 1)[0]
				e["best_hit"]["dmg"] = int(a.get_slice(":", a.get_slice_count(":") - 1))
		if args.has("nightmare"):
			e.merge({"nightmare": true, "difficulty": 8, "ascent": 12, "prestige": 3}, true)
		for shape in VictoryPicture.SIZES:
			var view = SubViewport.new()
			view.size = Vector2i(VictoryPicture.SIZES[shape])
			view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			root.add_child(view)
			view.add_child(VictoryPicture.new().setup(e, ui.db, shape))
			jobs.append([shape, view])
	if not jobs.is_empty() and jobs.all(func(j): return j[1].get_child(0).finished()):
		for j in jobs:
			j[1].get_texture().get_image().save_png("%s_%s.png" % [args[0], j[0]])
		print("saved after %d frames" % frames)
		quit()
	return false

func _deck_of(champ) -> Array:
	var list = ui.progression.starting_deck(champ) if ui.progression.has_method("starting_deck") else []
	if typeof(list) != TYPE_ARRAY:
		list = ui.db.deck_list(str(list))
	return ui.RunStory.final_deck({"deck": list, "deck_id": ""}, ui.db)
