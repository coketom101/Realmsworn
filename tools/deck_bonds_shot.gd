extends SceneTree
# Dev tool: xvfb-run -a godot --path . -s tools/deck_bonds_shot.gd -- <map|reward> <out.png> [WxH]
# Deck Bonds (src/content/deck_bonds.gd) on screen: "map" opens the run drawer with a deck built around Elusive and
# Beasts; "reward" fills the deck so the first offered card turns a bond tier on (its BOND UP ribbon).
const DeckBonds = preload("res://src/content/deck_bonds.gd")
var ui
var frames = 0
var scenario = "map"
var out = "user://deck_bonds.png"

func _initialize():
	var args = OS.get_cmdline_user_args()
	scenario = args[0] if args.size() > 0 else "map"
	if args.size() > 1:
		out = args[1]
	var view = Vector2i(1280, 800)
	if args.size() > 2 and "x" in args[2]:
		view = Vector2i(int(args[2].get_slice("x", 0)), int(args[2].get_slice("x", 1)))
		DisplayServer.window_set_size(view)
		root.content_scale_size = view
	load("res://src/ui/card_widget.gd").art_budget_usec = 0
	ui = load("res://src/ui/main.gd").new()
	ui.save_root = "user://shot_profiles"
	ui.size = Vector2(view)
	root.add_child(ui)

func _units(db, test: Callable, n: int) -> Array:
	var out_ids = []
	var ids = db.content_card_ids()
	ids.sort()
	for id in ids:
		var c = db.cards[id]
		if c.get("type", "") == "unit" and not c.get("token", false) and test.call(c):
			out_ids.append(id)
			if out_ids.size() >= n:
				break
	return out_ids

func _process(_delta):
	frames += 1
	if frames == 2:
		ui.bonds_live = true
		ui.screenshot_setup("reward" if scenario == "reward" else "map")
		var db = ui.db
		var run = ui.run
		if scenario == "reward":
			var offer = run.state.get("offer", {})
			var first = str(offer.get("options", [""])[0]) if offer.get("kind", "") == "card" else ""
			var c = db.cards.get(first, {})
			var kw = ""
			for k in c.get("keywords", []):
				for bid in db.deck_bonds:
					if str(db.deck_bonds[bid].get("keyword", "")) == str(k):
						kw = str(k)
			var fill = _units(db, func(x): return x.get("keywords", []).has(kw), 1) if kw != "" else \
				_units(db, func(x): return not c.get("subtypes", []).is_empty() and x.get("subtypes", []) == [c["subtypes"][0]], 1)
			for i in range(30):   # fill until two copies of the offered card turn a tier on
				if DeckBonds.feeds(db, run.state["deck"], first, 2).any(func(f): return f["tier_text"] != ""):
					break
				run.state["deck"].append(fill[0] if not fill.is_empty() else first)
		else:
			var el = _units(db, func(x): return x.get("keywords", []).has("elusive"), 3)
			var be = _units(db, func(x): return x.get("subtypes", []) == ["beast"], 2)
			for i in range(8):
				run.state["deck"].append(el[i % el.size()])
			for i in range(5):
				run.state["deck"].append(be[i % be.size()])
		ui.show_run()
	if frames == 5 and scenario == "map" and ui.adventure_ui.has_method("toggle_drawer"):
		ui.adventure_ui.toggle_drawer()
	if frames == 14:
		root.get_texture().get_image().save_png(out)
		quit()
	return false
