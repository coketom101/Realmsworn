extends SceneTree
# Dev tool: cards wearing items, as pictures down their left edge (item_icons.gd), at hand, reward and small sizes,
# and the hover panel's item boxes.
#   xvfb-run -a godot --path . --audio-driver Dummy -s tools/item_icons_shot.gd -- <out.png> [WxH] [touch] [hover]
# Row 1: hand-sized cards with 0, 1, 2 (one twice), 3, 4 and 7 items (the last one also has an item with no picture);
# row 2: a spell, equipment, landmark and champion, reward-sized; row 3: small grid cards (deck views, shop rows).
# With "hover" the hover panel of the 4-item card is opened too.
# scene=<screenshot scenario> (shop, reward, combat...) shows that screen instead and, with hover or zoom, points at
# (or opens the full card view of) the first card on it that wears items. scene=battle starts a battle with item
# cards in your hand and on the board (hover lifts the middle hand card).
const TouchInput = preload("res://src/ui/touch_input.gd")
const CW = preload("res://src/ui/card_widget.gd")
var ui
var frame = 0
var out = "user://item_icons.png"
var view = Vector2i(1422, 800)
var hover = false
var zoom = false
var scene = ""

func _initialize():
	var args = OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	for a in args:
		if "x" in a and a.get_slice("x", 0).is_valid_int():
			view = Vector2i(int(a.get_slice("x", 0)), int(a.get_slice("x", 1)))
	hover = "hover" in args
	zoom = "zoom" in args
	for a in args:
		if a.begins_with("scene="):
			scene = a.get_slice("=", 1)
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

func _items(n, with_missing = false) -> Array:
	var ids = []
	for id in ui.db.items.keys():
		if ids.size() >= n:
			break
		if load("res://src/content/art_folder.gd").find("items", id) != "":
			ids.append(id)
	if with_missing and ids.size() > 0:
		ids[-1] = "test:no_picture_item"
	return ids

func _with(id, item_ids) -> Dictionary:
	var info = ui._card_info(id)
	var marks = ui._item_marks(item_ids)
	for m in marks:
		if m["id"] == "test:no_picture_item":
			m["name"] = "Unpainted Charm"
			m["rarity"] = "epic"
	info["items"] = marks
	return info

func _card(parent, info, sz):
	var w = load("res://src/ui/card_widget.gd").new()
	w.custom_minimum_size = sz
	w.size = sz
	w.setup(info, "none", false)
	parent.add_child(w)
	return w

func _process(_d):
	frame += 1
	if scene != "":
		return _scene_step()
	if frame == 2:
		ui.show_menu()
		for c in ui.screen_root.get_children():
			c.queue_free()
		var page = VBoxContainer.new()
		page.position = Vector2(20, 16)
		page.add_theme_constant_override("separation", 14)
		ui.screen_root.add_child(page)
		var hand = Vector2(150, 210)
		var row1 = HBoxContainer.new()
		row1.add_theme_constant_override("separation", 14)
		page.add_child(row1)
		var its = _items(7)
		var unit = "base:knight_errant"
		var counts = [0, 1, 2, 3, 4, 7]
		var hover_w = null
		for n in counts:
			var list = its.slice(0, n)
			if n == 2:
				list = [its[0], its[0]]
			if n == 7:
				list = _items(7, true)
			var w = _card(row1, _with(unit if n != 3 else "base:brute", list), hand)
			if n == 4:
				hover_w = w
			if n == 7:
				set_meta("many_w", w)
		var row2 = HBoxContainer.new()
		row2.add_theme_constant_override("separation", 14)
		page.add_child(row2)
		for pair in [["base:bolt", 2], ["base:iron_edge", 1], ["base:pyre", 3], ["base:kael", 3]]:
			if ui.db.cards.has(pair[0]):
				_card(row2, _with(pair[0], its.slice(0, pair[1])), Vector2(176, 246))
		var row3 = HBoxContainer.new()
		row3.add_theme_constant_override("separation", 10)
		page.add_child(row3)
		for n in [1, 2, 3, 5]:
			_card(row3, _with(unit, its.slice(0, n)), Vector2(104, 146))
		if ResourceLoader.exists("res://src/ui/item_icons.gd"):
			row3.add_child(load("res://src/ui/item_icons.gd").row(its.slice(0, 3) + [its[0]], ui.db.items, 18.0))
		if hover and hover_w != null:
			set_meta("hover_w", hover_w)
	if frame == 4 and has_meta("hover_w"):
		var w = get_meta("hover_w")
		ui._show_inspect(ui.CardView.face(ui.db, "base:knight_errant") + "\n\n" + "\n".join(PackedStringArray(ui.CardView.item_lines(ui.db, {"items": _items(4)}))), w, w.info)
	if frame == 6 and zoom and has_meta("many_w"):
		var many = get_meta("many_w").info.duplicate(true)
		if "kael" in OS.get_cmdline_user_args():   # a card with rules text and the same seven items
			var k = ui._card_info("base:kael")
			k["items"] = many["items"]
			many = k
		ui.open_card_zoom(many)
	if frame == 8:
		load("res://src/ui/card_widget.gd").finish_art()
	if frame >= 10 and "roll" in OS.get_cmdline_user_args():
		# frames of the scrolling item column, 0.25 s of its clock apart
		var w = get_meta("many_w")
		w._roll_t = (frame - 10) * 0.25
		w.queue_redraw()
		if frame > 10:
			root.get_texture().get_image().save_png(out.get_basename() + "_%02d.png" % (frame - 11))
		if frame >= 11 + 48:
			quit()
		return false
	if frame == 10:
		root.get_texture().get_image().save_png(out)
		print("saved ", out)
		quit()
	return false

func _first_with_items(n) -> Variant:
	for c in n.get_children():
		if c.get_script() == CW and c.is_visible_in_tree() and not c.info.get("items", []).is_empty():
			return c
		var hit = _first_with_items(c)
		if hit != null:
			return hit
	return null

func _battle():
	ui.profile["settings"]["auto_pass"] = false
	ui.profile["settings"]["enemy_pace"] = "instant"
	ui.apply_settings()
	ui.start_game("base:enc_hours", 21)
	ui._on_confirm_mulligan()
	var gm = ui.game
	var db = ui.db
	var its = _items(6)
	var hand = []
	var fits = func(card, n):
		var id = card
		for it in its:
			if n <= 0:
				break
			var next = db.with_item(id, it)
			if next != "":
				id = next
				n -= 1
		return id
	for pair in [["base:knight_errant", 1], ["base:recruit", 2], ["base:brute", 3], ["base:bolt", 1], ["base:kael", 2], ["base:duelist", 0]]:
		if db.cards.has(pair[0]):
			hand.append(fits.call(pair[0], pair[1]))
	gm.players[0]["hand"] = hand
	gm.players[0]["mana"] = 10
	gm.players[0]["gems"] = 10
	for pair in [["base:troll", 2], ["base:ranger", 1]]:
		if db.cards.has(pair[0]):
			gm.summon(0, fits.call(pair[0], pair[1]))
	var deck = gm.players[0]["deck"]
	for i in range(min(4, deck.size())):
		deck[i] = fits.call(deck[i], 1 + i % 3)
	gm.phase = "main"
	gm.priority = 0
	ui._refresh()

func _scene_step() -> bool:
	if frame == 2:
		if scene == "battle":
			_battle()
		else:
			ui.screenshot_setup(scene)
	if frame == 4 and "drawer" in OS.get_cmdline_user_args() and ui.run != null:
		# a few deck cards with items, then the DECK & POWERS drawer
		var deck = ui.run.state["deck"]
		var its = _items(4)
		var done = 0
		for i in range(deck.size()):
			var id = ui.db.with_item(deck[i], its[done % its.size()])
			if id != "" and done < 4:
				if done == 3:
					id = ui.db.with_item(id, its[0])
				deck[i] = id if id != "" else deck[i]
				done += 1
		print("deck now: ", deck.slice(0, 6))
		ui.show_run()
		ui.adventure_ui.toggle_drawer()
	if frame == 30 and scene == "battle" and "deckview" in OS.get_cmdline_user_args():
		ui.toggle_deck_view()
	if frame == 30 and scene == "battle" and hover:
		var w = ui.hand_widgets[int(ui.hand_widgets.size() / 2)]
		for h in ui.hand_widgets:
			if h.info.get("items", []).size() >= 2:
				w = h
		root.warp_mouse(w.get_global_rect().get_center() + Vector2(0, 20))
		w.mouse_entered.emit()
	if frame == 6 and scene != "battle":
		var w = _first_with_items(ui)
		print("card with items: ", w.info.get("id", "") if w != null else "none")
		if w != null and hover:
			w.mouse_entered.emit()
		elif w != null and zoom:
			ui.open_card_zoom(w.info)
		load("res://src/ui/card_widget.gd").finish_art()
	if frame == 100:
		load("res://src/ui/card_widget.gd").finish_art()
	if frame == 120:
		root.get_texture().get_image().save_png(out)
		print("saved ", out)
		quit()
	return false
