extends "res://tests/suite.gd"
# Card items shown as pictures on the card (src/ui/item_icons.gd, CardWidget._draw_item_column) instead of written
# names, with their names and texts in boxes in the hover panel and the full card view (main._item_box).
const ItemIcons = preload("res://src/ui/item_icons.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")

func _unit_with(card_db, items: Array) -> String:
	var id = "base:knight_errant"
	for it in items:
		var next = card_db.with_item(id, it)
		if next != "":
			id = next
	return id

func _two_items() -> Array:
	var out = []
	for it in ["base:item_whetstone", "base:item_padded_vest", "base:item_swift_greaves"]:
		if db.items.has(it):
			out.append(it)
	return out.slice(0, 2)

func test_column_plan_shrinks_then_counts_the_rest():
	var all_fit = ItemIcons.column_plan(3, 200.0, 12.0, 8.0, 3.0)
	check(all_fit["shown"] == 3 and all_fit["more"] == 0 and all_fit["r"] == 12.0, "room for all at full size: %s" % str(all_fit))
	var tight = ItemIcons.column_plan(4, 80.0, 12.0, 8.0, 3.0)
	check(tight["shown"] == 4 and tight["more"] == 0 and tight["r"] < 12.0 and tight["r"] >= 8.0, "a tight column draws smaller icons: %s" % str(tight))
	check(tight["shown"] * tight["step"] - 3.0 <= 80.0 + 0.01, "and they fit the room")
	var many = ItemIcons.column_plan(9, 80.0, 12.0, 8.0, 3.0)
	check(many["r"] == 8.0 and many["more"] > 0 and many["shown"] + many["more"] == 9, "too many: the last place says +n: %s" % str(many))
	check((many["shown"] + 1) * many["step"] - 3.0 <= 80.0 + 0.01, "the +n place fits too")
	var none = ItemIcons.column_plan(1, 0.0, 12.0, 8.0, 3.0)
	check(none["shown"] == 1 and none["more"] == 0, "one item always shows, even with no room")
	check(ItemIcons.column_plan(0, 100.0, 12.0, 8.0, 3.0)["shown"] == 0, "no items, no column")
	completed = true

func test_group_counts_copies_of_an_item():
	var its = _two_items()
	check(its.size() == 2, "two base items to test with")
	var grouped = ItemIcons.group([its[0], its[1], its[0]], db.items)
	check(grouped.size() == 2 and grouped[0]["id"] == its[0] and grouped[0]["count"] == 2 and grouped[1]["count"] == 1, "one entry per item, with its count: %s" % str(grouped))
	check(grouped[0]["name"] == db.items[its[0]]["name"] and grouped[0]["rarity"] == str(db.items[its[0]].get("rarity", "common")), "names and rarities come from the items")
	var marks = ItemIcons.group([{"id": "x:a", "name": "A", "rarity": "epic"}])
	check(marks[0]["name"] == "A" and marks[0]["rarity"] == "epic", "item marks keep their own name and rarity")
	completed = true

func test_card_face_shows_pictures_not_item_names():
	var its = _two_items()
	var ui = make_ui(5)
	var id = _unit_with(ui.db, its)
	check(ui.db.cards.has(id) and ui.db.cards[id].get("items", []).size() == 2, "the unit wears two items: " + id)
	var w = CardWidget.new()
	w.size = Vector2(150, 210)
	w.custom_minimum_size = w.size
	w.setup(ui._card_info(id), "none", false)
	var body = w.body_bbcode()
	for it in its:
		check(not body.contains(db.items[it]["name"]), "the card's text does not name %s: %s" % [it, body])
	check(w.item_entries().size() == 2, "the card has two item icons")
	check(not w.pill_entries().any(func(e): return e["kind"] == "item"), "the pill row leaves the items to the column")
	check(w.icon_entries().any(func(e): return e["kind"] == "item"), "icon_entries still lists them (board tiles)")
	var col = w.item_column()
	var plan = ItemIcons.column_plan(2, col["room"], CardWidget.ITEM_R * 150.0, CardWidget.ITEM_R_MIN * 150.0, CardWidget.ITEM_GAP * 150.0)
	check(col["room"] > 0.0 and plan["shown"] == 2 and plan["more"] == 0, "a hand-sized unit shows both icons: %s %s" % [str(col), str(plan)])
	check(col["top"] > CardWidget.ORB_AT.y * 150.0 and col["top"] + col["room"] <= w.astral.get("block_top", 105.0), "the column sits under the orb and above the name")
	w.free()
	# a board tile keeps its items in its icon strip
	var t = CardWidget.new()
	var info = ui._card_info(id)
	info["tile"] = true
	t.size = Vector2(112, 116)
	t.setup(info, "none", true)
	if t.tile:
		check(t.pill_entries().any(func(e): return e["kind"] == "item"), "board tiles keep their item icons in the strip")
	t.free()
	ui.free()
	completed = true

func test_equipment_column_avoids_its_power_plate():
	var its = _two_items()
	var ui = make_ui(6)
	var w = CardWidget.new()
	w.size = Vector2(176, 246)
	var info = ui._card_info("base:iron_edge")
	info["items"] = ui._item_marks(its)
	w.setup(info, "none", false)
	var col = w.item_column()
	var plate = w.stat_plate(true)
	var bottom = col["top"] + col["room"]
	check(bottom <= plate.position.y + 0.01 or col["top"] >= plate.end.y - 0.01, "the column does not run under the Power plate: %s vs %s" % [str(col), str(plate)])
	w.free()
	ui.free()
	completed = true

func test_missing_picture_falls_back():
	check(ItemIcons.picture("test:no_such_item") == null, "an item with no picture has none")
	var path = ArtFolder.find("items", "base:item_whetstone")
	if path != "":
		check(ItemIcons.picture("base:item_whetstone") != null, "an item with a picture loads it")
	completed = true

func test_hover_panel_and_zoom_list_items_in_boxes():
	var its = _two_items()
	var ui = make_ui(7)
	var id = _unit_with(ui.db, its)
	ui.game.players[0]["hand"] = [id, "base:recruit"]
	ui._refresh()
	var w = null
	for h in ui.hand_widgets:
		if str(h.info.get("id", "")) == id:
			w = h
	check(w != null, "the item card is in the hand")
	if w != null:
		w.mouse_entered.emit()
		check(ui.inspect_text.contains(db.items[its[0]]["name"]), "the hover text still names the item: " + ui.inspect_text)
		for it in its:
			var box = ui.inspect_panel.find_child("ItemBox_" + it.validate_node_name(), true, false)
			check(box != null, "the hover panel has a box for " + it)
			if box != null:
				check(box.find_child("ItemIcon", true, false) != null, "with the item's picture")
		var plain = []
		for n in ui.inspect_panel.find_children("*", "Label", true, false):
			if str(n.text).begins_with("Item: "):
				plain.append(n.text)
		check(plain.is_empty(), "no 'Item:' lines beside the boxes: %s" % str(plain))
	var view = ui.open_card_zoom(ui._card_info(id))
	var zi = view.find_child("ZoomItems", true, false) if view != null else null
	check(zi != null and zi.get_child_count() == 2, "the full card view lists both items in boxes")
	view.back()
	ui.free()
	completed = true

func test_deck_rows_show_item_pips():
	var its = _two_items()
	var ui = make_ui(8)
	var pips = ItemIcons.row([its[0], its[1], its[0]], db.items, 16.0)
	check(pips.entries.size() == 2 and pips.custom_minimum_size.x > 32.0, "a row of pips, one per item: %s" % str(pips.entries))
	check(pips.tooltip_text.contains(db.items[its[0]]["name"] + " x2"), "its tooltip names them: " + pips.tooltip_text)
	pips.free()
	ui.free()
	completed = true

func test_icons_are_hexagons():
	var pts = ItemIcons.hexagon(Vector2(10, 10), 8.0)
	check(pts.size() == 6, "six corners")
	check(pts[0].is_equal_approx(Vector2(10, 2)), "pointy top: %s" % str(pts[0]))
	check(Array(pts).all(func(p): return is_equal_approx(p.distance_to(Vector2(10, 10)), 8.0)), "every corner on the radius")
	completed = true

func test_a_long_column_scrolls_down_and_back_up():
	check(ItemIcons.overflow(3, 100.0, 10.0, 2.0) == 0.0, "three small icons fit: no scrolling")
	var over = ItemIcons.overflow(8, 100.0, 10.0, 2.0)
	check(is_equal_approx(over, 8 * 22.0 - 2.0 - 100.0), "eight do not: %s px more" % over)
	check(ItemIcons.roll_offset(0.0, over, 22.0) == 0.0, "it rests at the top first")
	check(ItemIcons.roll_offset(ItemIcons.ROLL_HOLD * 0.5, over, 22.0) == 0.0, "still resting")
	var move = max(0.4, over / (22.0 * ItemIcons.ROLL_SPEED))
	var bottom = ItemIcons.roll_offset(ItemIcons.ROLL_HOLD + move + 0.1, over, 22.0)
	check(is_equal_approx(bottom, over), "then rests at the bottom: %s" % bottom)
	var mid = ItemIcons.roll_offset(ItemIcons.ROLL_HOLD + move * 0.5, over, 22.0)
	check(mid > 0.0 and mid < over, "gliding in between: %s" % mid)
	var back = ItemIcons.roll_offset(2.0 * (move + ItemIcons.ROLL_HOLD) - 0.01, over, 22.0)
	check(back < 1.0, "and comes back up: %s" % back)
	check(ItemIcons.roll_offset(5.0, 0.0, 22.0) == 0.0, "a list that fits never moves")
	completed = true

func test_card_with_many_items_rolls_unless_motion_is_off():
	var ui = make_ui(9)
	var info = ui._card_info("base:knight_errant")
	var many = []
	for id in ui.db.items.keys():
		if many.size() < 9:
			many.append(id)
	info["items"] = ui._item_marks(many)
	var w = CardWidget.new()
	w.size = Vector2(150, 210)
	w.setup(info, "none", false)
	check(w.item_column_rolls(), "nine items on a hand card scroll")
	var was = UITheme.reduced_motion
	UITheme.reduced_motion = true
	check(not w.item_column_rolls(), "with Reduce motion the column stays still (+n)")
	UITheme.reduced_motion = was
	w.free()
	w = CardWidget.new()   # a fresh card: setup() is called once per widget
	w.size = Vector2(150, 210)
	w.hero = true
	var few = info.duplicate()
	few["items"] = ui._item_marks(many.slice(0, 2))
	w.setup(few, "none", false)
	check(not w.item_column_rolls(), "two items never scroll")
	w.free()
	ui.free()
	completed = true
