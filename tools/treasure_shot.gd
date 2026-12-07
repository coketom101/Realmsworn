extends SceneTree
# Dev tool: the treasure screens (src/ui/treasure_ui.gd) with a few owned, levelled treasures.
#   xvfb-run -a godot --path . --audio-driver Dummy -s tools/treasure_shot.gd -- <out_prefix> [WxH] [touch]
# Writes <out_prefix>_slot.png (champion Relics tab with the slot), _picker.png (picker open) and _vault.png.
const TouchInput = preload("res://src/ui/touch_input.gd")
var ui
var frame = 0
var out = "user://treasure"
var view = Vector2i(1422, 800)
var champ = "base:champ_kael"

func _initialize():
	var args = OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	for a in args:
		if "x" in a and a.get_slice("x", 0).is_valid_int():
			view = Vector2i(int(a.get_slice("x", 0)), int(a.get_slice("x", 1)))
	TouchInput.force = "touch" in args
	DisplayServer.window_set_size(view)
	root.size = view
	root.content_scale_size = view
	if TouchInput.force:
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		root.content_scale_size = TouchInput.layout_size(view)
	load("res://src/ui/card_widget.gd").art_budget_usec = 0
	ui = load("res://src/ui/main.gd").new()
	ui.save_root = "user://shot_profiles"
	ui.size = Vector2(view)
	root.add_child(ui)

func _setup():
	var prog = ui.progression
	for c in ["gemstones", "stardust", "star_crystals", "nova_crystals"]:
		prog.add_currency(c, 99999)
	var n = 0
	var ids = ui.db.cards.keys()
	ids.sort()
	for id in ids:
		if ui.db.cards[id].get("loot", false) and not str(id).contains("^") and n < 14:
			prog.win_treasure(id)
			for i in range(n % 10):
				prog.upgrade_treasure(id)
			n += 1
	prog.choose_treasure(champ, "base:loot_crimson_matron")
	for i in range(6):
		prog.upgrade_treasure("base:loot_crimson_matron")
	ui.menus.champion_tab = "relics"
	ui.menus.show_champions(champ)
	ui.menus._scroll_to(ui.menus.detail_scroll, ui.screen_root.find_child("TreasureSlot", true, false))

func _shot(name):
	load("res://src/ui/card_widget.gd").finish_art()
	root.get_texture().get_image().save_png(out + "_" + name + ".png")

func _process(_delta):
	frame += 1
	if frame == 2:
		_setup()
	elif frame == 12:
		_shot("slot")
		var b = ui.screen_root.find_child("ChooseTreasure", true, false)
		if b:
			b.pressed.emit()
	elif frame == 22:
		_shot("picker")
		ui.menus.show_treasures()
	elif frame == 34:
		_shot("vault")
		quit()
	return false
