extends SceneTree
# Dev tool: how well each card's rules text fits its card frame (card wording pass, 2026-12-10).
#   xvfb-run -a godot --path . --audio-driver Dummy -s tools/card_text_fit.gd -- <out.csv> [w=250] [h=350] [only=champions]
# For every card: its text length, the letter size the card settles on (the default is 9.5 x scale; it shrinks
# to 7.5 x scale before the text panel climbs over the art) and how high the panel's top sits (a share of the card's
# height; 0.40-0.45 is the normal limit, lower means the text covers the art).
const UITheme = preload("res://src/ui/ui_theme.gd")
var ui
var frame = 0
var out = "user://card_text_fit.csv"
var card_w = 250.0
var card_h = 350.0
var only = ""

func _initialize():
	var args = OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("w="):
			card_w = float(a.get_slice("=", 1))
		elif a.begins_with("h="):
			card_h = float(a.get_slice("=", 1))
		elif a.begins_with("only="):
			only = a.get_slice("=", 1)
		elif not a.contains("="):
			out = a
	load("res://src/ui/card_widget.gd").art_budget_usec = 0
	var view = Vector2i(800, 600)
	DisplayServer.window_set_size(view)
	root.content_scale_size = view
	ui = load("res://src/ui/main.gd").new()
	ui.save_root = "user://shot_profiles"
	ui.size = Vector2(view)
	root.add_child(ui)

func _process(_delta):
	frame += 1
	if frame != 3:
		return false
	var CW = load("res://src/ui/card_widget.gd")
	var lines = ["id,type,champion,len,font,default_font,panel_top"]
	var ids = ui.db.cards.keys()
	ids.sort()
	for id in ids:
		var c = ui.db.cards[id]
		if str(c.get("text", "")) == "" or str(id).contains("@") or str(id).contains("^") or str(id).contains("~"):
			continue
		var champ = bool(c.get("champion", false)) or str(c.get("supertype", "")) == "champion"
		if only == "champions" and not champ:
			continue
		var w = CW.new()
		w.custom_minimum_size = Vector2(card_w, card_h)
		root.add_child(w)
		w.setup(ui._card_info(id))
		w.size = Vector2(card_w, card_h)
		w._layout()
		var fs = int(w.text_label.get_theme_font_size("normal_font_size"))
		var top = float(w.astral.get("block_top", 0.0)) / card_h
		lines.append("%s,%s,%s,%d,%d,%d,%.3f" % [id, str(c.get("type", "")), "1" if champ else "0",
			str(c.get("text", "")).length(), fs, int(round(9.5 * w.k() * UITheme.text_scale)), top])
		w.free()
	var f = FileAccess.open(out, FileAccess.WRITE)
	f.store_string("\n".join(PackedStringArray(lines)) + "\n")
	f.close()
	print("card_text_fit: %d cards -> %s" % [lines.size() - 1, out])
	quit()
	return false
