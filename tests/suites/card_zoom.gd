extends "res://tests/suite.gd"
# Full card view (src/ui/card_zoom.gd), champion forms side by side (src/content/card_forms.gd) and living cards
# (src/ui/card_shine.gd, settings "card_motion").
const CardForms = preload("res://src/content/card_forms.gd")
const CardZoom = preload("res://src/ui/card_zoom.gd")
const CardShine = preload("res://src/ui/card_shine.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const TouchInput = preload("res://src/ui/touch_input.gd")
const SettingsModel = preload("res://src/ui/settings_model.gd")
const ChampionGuide = preload("res://src/content/champion_guide.gd")

func test_forms_of_a_branching_champion():
	var chain = CardForms.chain(db, "base:kael")
	var ids = chain.map(func(f): return f["id"])
	check(chain[0]["id"] == "base:kael" and chain[0]["level"] == 1 and chain[0]["how"] == "", "the card you play comes first: %s" % str(ids))
	check(ids.has("base:kael_2") and ids.has("base:kael_warlord"), "both level paths are shown: %s" % str(ids))
	var apex = chain.filter(func(f): return f["id"] == "base:kael_2")[0]
	check(apex["level"] == 2 and apex["path"] == "Apex Hunter" and apex["how"].contains("2"), "a path form names its path and condition: %s" % str(apex))
	check(chain.any(func(f): return f["level"] == 3), "the final forms are shown")
	check(CardForms.label(apex) == "LEVEL 2 · Apex Hunter", "label: %s" % CardForms.label(apex))
	# Any form (and a card with items) finds the same chain.
	var from_final = CardForms.chain(db, chain[-1]["id"]).map(func(f): return f["id"])
	check(from_final == ids, "a later form shows the same chain")
	check(CardForms.root_of(db, "base:kael_2") == "base:kael", "root of a form")
	check(CardForms.chain(db, "base:bolt").size() == 1, "a card that never levels is one form")
	completed = true

func test_every_champion_shows_all_its_forms():
	var bad = []
	for champ in db.champions:
		var card = str(db.champions[champ].get("card", ""))
		if not db.cards.has(card):
			continue
		var expected = ChampionGuide.forms(db, champ).map(func(f): return f[0])
		var got = CardForms.chain(db, card).map(func(f): return f["id"])
		for f in expected:
			if not got.has(f):
				bad.append("%s misses %s" % [champ, f])
		for f in got:
			if CardForms.root_of(db, f) != got[0] and bad.size() < 20:
				bad.append("%s: %s has another root" % [champ, f])
	check(bad.is_empty(), "every champion's forms: %s" % str(bad.slice(0, 10)))
	completed = true

func test_zoom_shows_a_champion_with_every_level():
	var ui = make_ui(3)
	var view = ui.open_card_zoom(ui._card_info("base:kael"))
	check(view != null and ui.card_zoom == view, "the view opens")
	var strip = view.find_child("ZoomForms", true, false)
	var n = CardForms.chain(db, "base:kael").size()
	check(strip != null and strip.get_child_count() == n, "every form side by side (%d)" % n)
	check(view.hero_card != null and view.hero_card.hero and view.hero_card.info["id"] == "base:kael", "the played form is the hero")
	check(view.find_child("Keyword_challenger", true, false) != null, "keywords are explained with boxes")
	var before = view.find_child("FormName", true, false).text
	view.select(1)
	var after = view.find_child("FormName", true, false)
	check(after != null and after.text != before and view.hero_card.info["id"] == view.forms[1]["id"], "picking a form shows its details")
	check(view.form_cards.size() == n and view.form_cards[1].hero, "the picked form becomes the hero")
	view.back()
	check(ui.card_zoom == null, "Close shuts it")
	ui.free()
	completed = true

func test_zoom_shows_one_card_and_related_cards():
	var ui = make_ui(4)
	# A card whose rules create or summon another card lists it; pressing it opens that card, Back returns.
	var with_rel = ""
	for id in db.cards:
		if id.begins_with("base:") and CardForms.chain(db, id).size() == 1 and not CardZoom.related(db, id).is_empty():
			with_rel = id
			break
	check(with_rel != "", "some card creates another")
	var view = ui.open_card_zoom(ui._card_info(with_rel))
	check(view.find_child("ZoomForms", true, false) == null and view.hero_card != null, "one card: no form strip")
	check(view.find_child("TypeLine", true, false).text.contains("mana"), "type line")
	var rel = view.find_child("ZoomRelated", true, false)
	check(rel != null and rel.get_child_count() > 0, "related cards are listed")
	rel.get_child(0).pressed.emit()
	check(view.stack.size() == 2 and view.find_child("ZoomClose", true, false).text.contains("BACK"), "a related card opens in the view")
	view.back()
	check(view.stack.size() == 1 and ui.card_zoom == view, "Back returns to the first card")
	ui.close_card_zoom()
	check(ui.card_zoom == null, "closed")
	check(ui.open_card_zoom({"back": true}) == null and ui.open_card_zoom({"id": "nope"}) == null, "card backs and unknown ids don't open")
	ui.free()
	completed = true

func test_live_board_stats_show_in_the_view():
	var ui = make_ui(5)
	var info = ui._card_info("base:veyra")
	info["power"] = 9
	info["keyword_ids"] = ["overwhelm"]
	info["status"] = ["STUNNED"]
	info["tile"] = true
	info["full_art"] = true
	var view = ui.open_card_zoom(info)
	check(view.hero_card.info["power"] == 9 and not view.hero_card.info.has("tile"), "the hero keeps the screen's stats, not the tile layout")
	check(view.find_child("Keyword_overwhelm", true, false) != null, "a keyword gained on the board is explained")
	view.select(1)
	check(view.hero_card.info["power"] == db.cards[view.forms[1]["id"]]["power"], "other forms show their printed stats")
	ui.close_card_zoom()
	ui.free()
	completed = true

func test_card_under_the_pointer_opens():
	var holder = Control.new()
	holder.size = Vector2(800, 600)
	runner.root.add_child(holder)
	var w = CardWidget.new()
	w.position = Vector2(100, 100)
	w.size = Vector2(150, 210)
	w.mouse_filter = Control.MOUSE_FILTER_IGNORE   # cards used as pictures inside buttons count too
	holder.add_child(w)
	w.setup({"id": "base:kael", "name": "Kael", "kind": "champion", "type": "unit"})
	check(CardZoom.card_at(holder, Vector2(150, 200), db) == w, "the card under the pointer is found")
	check(CardZoom.card_at(holder, Vector2(500, 500), db) == null, "nothing away from it")
	var clip = Control.new()
	clip.clip_contents = true
	clip.position = Vector2(400, 0)
	clip.size = Vector2(100, 100)
	holder.add_child(clip)
	var hidden = CardWidget.new()
	hidden.position = Vector2(0, 150)   # scrolled out of its clipping list
	hidden.size = Vector2(150, 210)
	clip.add_child(hidden)
	hidden.setup({"id": "base:bolt", "name": "Bolt", "kind": "spell", "type": "spell"})
	check(CardZoom.card_at(holder, Vector2(450, 200), db) == null, "a card clipped out of view does not count")
	var back = CardWidget.new()
	back.position = Vector2(600, 100)
	back.size = Vector2(150, 210)
	holder.add_child(back)
	back.setup({"back": true})
	check(CardZoom.card_at(holder, Vector2(650, 200), db) == null, "card backs stay hidden")
	# Touch: a long-press then letting go without moving opens what main.zoom_at finds.
	var touch = TouchInput.new()
	var asked = []
	touch.card_view_at = func(pos): asked.append(pos); return true
	check(touch.release_long_press(Vector2(150, 200)) and asked == [Vector2(150, 200)], "letting go of a long-press opens the card view")
	touch.free()
	holder.free()
	completed = true

func test_right_click_opens_the_card_view():
	var ui = make_ui(6)
	var w = null
	var found = []
	_find_cards(ui, found)
	for c in found:
		if c.visible and c.get_parent().visible and c.get_global_rect().size.x > 0 and CardZoom.zoomable(db, c.info):   # not the old home page's card fan (no size, freed next frame)
			w = c
			break
	check(w != null, "a card is on the battle screen")
	if w != null:
		var ev = InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_RIGHT
		ev.pressed = true
		ev.position = w.get_global_rect().get_center()
		var top = CardZoom.card_at(ui, ev.position, db)
		ui._input(ev)
		check(ui.card_zoom != null and top != null and CardForms.plain_id(db, ui.card_zoom.stack[0]["id"]) == CardForms.plain_id(db, top.info["id"]),
			"right-click opens the card under the pointer")
		ui.close_card_zoom()
	ui.free()
	completed = true

func _find_cards(n, out):
	if n is CardWidget:
		out.append(n)
	for c in n.get_children():
		_find_cards(c, out)

func test_living_card_styles():
	CardShine.level = "special"
	var champ = CardShine.style_for({"id": "base:kael", "kind": "champion", "type": "unit"})
	check(champ.get("motes", 0) > 0 and champ.get("glow", 0) > 0 and champ.get("shimmer", 0) > 0, "champions glow, shimmer and spark")
	check(CardShine.style_for({"kind": "spell", "rarity": "legendary"}).get("holo", 0) > 0, "legendary foil is rainbow")
	check(CardShine.style_for({"kind": "unit", "rarity": "rare"}).get("shimmer", 0) > 0, "rare cards shimmer")
	check(CardShine.style_for({"kind": "unit", "rarity": "common"}).is_empty(), "common cards stay still by default")
	check(not CardShine.style_for({"kind": "unit", "rarity": "common"}, false, "all").is_empty(), "every card shimmers on 'Every card'")
	check(not CardShine.style_for({"kind": "unit", "rarity": "common"}, true).is_empty(), "the full card view's hero always shines")
	check(CardShine.style_for({"kind": "champion"}, true, "off").is_empty(), "Off is off")
	check(CardShine.style_for({"kind": "champion", "tile": true}).is_empty() and CardShine.style_for({"back": true}).is_empty(), "board tiles and backs have their own looks")
	# On screen a champion card gets its light layer; it follows the card's size.
	var w = CardWidget.new()
	w.size = Vector2(150, 210)
	w.setup({"id": "base:kael", "name": "Kael", "kind": "champion", "type": "unit", "text": "Hi"})
	runner.root.add_child(w)
	w.update_shine()   # done by _ready once the card is on screen
	check(w.shine != null and w.shine.size == w.size and w.shine.material is ShaderMaterial, "a champion card on screen has a shine layer")
	check(w.shine.material.shader.code.contains("shader_type canvas_item"), "drawn by a shader")
	CardShine.level = "off"
	w.update_shine()
	check(w.shine == null, "Off removes it")
	CardShine.level = "special"
	w.queue_free()
	var ui = make_ui(7)
	check(SettingsModel.value({}, "card_motion") == "special", "champions and rare cards by default")
	ui.profile["settings"]["card_motion"] = "all"
	ui.apply_settings()
	check(CardShine.level == "all", "the setting reaches the cards")
	ui.profile["settings"]["card_motion"] = "special"
	ui.apply_settings()
	ui.free()
	completed = true

func test_card_lists_open_the_card_view():
	var holder = Control.new()
	holder.size = Vector2(400, 300)
	runner.root.add_child(holder)
	var row = Button.new()
	row.text = "Veyra x2"
	row.position = Vector2(10, 10)
	row.size = Vector2(200, 30)
	row.set_meta("zoom_card", "base:veyra")
	holder.add_child(row)
	var found = CardZoom.card_at(holder, Vector2(50, 20), db)
	check(found == row, "a deck row naming a card counts as that card")
	var ui = make_ui(8)
	var info = CardZoom.info_of(ui, found)
	check(info["id"] == "base:veyra" and info["name"] == db.cards["base:veyra"]["name"], "it opens the printed card")
	var bad = Button.new()
	bad.set_meta("zoom_card", "base:no_such_card")
	bad.size = Vector2(50, 50)
	bad.position = Vector2(300, 200)
	holder.add_child(bad)
	check(CardZoom.card_at(holder, Vector2(320, 220), db) == null, "unknown ids are ignored")
	ui.free()
	holder.free()
	completed = true
