extends "res://tests/suite.gd"
# Cards and keywords a power, relic, item, Mark, star or card names (src/ui/card_refs.gd), the panel that shows
# them beside whatever is hovered or held (src/ui/ref_peek.gd), the battle hover panel's related cards and the full
# card view's cards from items (Thomas, 2026-12-07).
const CardRefs = preload("res://src/ui/card_refs.gd")
const RefPeek = preload("res://src/ui/ref_peek.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const CardZoom = preload("res://src/ui/card_zoom.gd")

func test_powers_and_relics_name_the_cards_they_make():
	check(CardRefs.cards(db, "base:power_ember") == ["base:spark"], "Ember Pouch creates a Cinder Spark: %s" % str(CardRefs.cards(db, "base:power_ember")))
	check(CardRefs.cards(db, "base:power_vanguard") == ["base:recruit"], "Vanguard summons an Ashen Recruit")
	check(CardRefs.cards(db, "base:relic_whetstone") == ["base:iron_edge"], "a relic: Whetstone")
	check(CardRefs.cards(db, db.powers["base:power_ember"]) == ["base:spark"], "the entry itself works as well as its id")
	check(CardRefs.cards(db, "nope:nothing").is_empty() and CardRefs.cards(db, "").is_empty(), "unknown ids name nothing")
	# a constellation node names its power: the power's cards show
	var node = {"id": "s1", "name": "1 Star", "kind": "star", "effect": {"powers": ["base:power_ember"]}}
	check(CardRefs.cards(db, node) == ["base:spark"], "a star node follows its power")
	completed = true

func test_conditions_are_not_cards_it_makes():
	# A power that only checks for a card (in its conditions) does not list it.
	var checked = {"id": "test:p", "name": "P", "text": "", "abilities": [{"trigger": "round_start",
		"conditions": [{"type": "champion_on_board", "card": "base:spark"}], "effects": [{"op": "draw", "count": 1}]}]}
	check(CardRefs.cards(db, checked).is_empty(), "a checked card is not shown")
	var made = {"id": "test:q", "name": "Q", "text": "", "requires": ["base:recruit"], "abilities": [{"trigger": "round_start", "effects": [{"op": "create", "card": "base:spark"}]}]}
	check(CardRefs.cards(db, made) == ["base:spark"], "requires is skipped, the created card is not")
	completed = true

func test_every_create_summon_and_transform_is_listed():
	# Every power, relic and item whose effects create, summon or transform into a named card lists that card.
	var missing = []
	var checked = 0
	for kind in ["powers", "relics", "items"]:
		var table = db.get(kind)
		for id in table:
			if str(id).contains("^"):
				continue
			var named = []
			_named(table[id], named)
			if named.is_empty():
				continue
			checked += 1
			var got = CardRefs.cards(db, table[id])
			for c in named:
				if not got.has(c) and got.size() < CardRefs.MAX_CARDS:
					missing.append("%s misses %s" % [id, c])
	check(checked > 100, "plenty of entries make cards (%d)" % checked)
	check(missing.is_empty(), "every made card is listed: %s" % str(missing.slice(0, 10)))
	completed = true

# Cards named by create/summon/transform ops in `v` (outside conditions).
func _named(v, out):
	if typeof(v) == TYPE_DICTIONARY:
		if str(v.get("op", "")) in ["create", "summon", "transform"] and db.cards.has(str(v.get("card", ""))) and not out.has(str(v["card"])):
			out.append(str(v["card"]))
		for k in v:
			if not str(k) in ["condition", "conditions", "requires"]:
				_named(v[k], out)
	elif typeof(v) == TYPE_ARRAY:
		for e in v:
			_named(e, out)

func test_marks_follow_their_power():
	var found = ""
	for mid in db.marks:
		var pw = str(db.marks[mid].get("power", ""))
		if db.powers.has(pw) and not CardRefs.cards(db, pw).is_empty():
			found = mid
			break
	check(found != "", "some Mark's power makes a card")
	if found != "":
		check(CardRefs.cards(db, found) == CardRefs.cards(db, db.marks[found]["power"]), "a Mark shows its power's cards")
	completed = true

func test_keywords_from_effects_items_and_text():
	var item = ""
	for id in db.items:
		if db.items[id].get("keywords", []).has("quick_attack"):
			item = id
			break
	check(item != "", "an item that gives Quick Attack")
	var kws = CardRefs.keywords(db, item).map(func(e): return str(e.get("id", "")))
	check(kws.has("quick_attack"), "an item's printed keyword is explained: %s" % str(kws))
	var granter = {"id": "test:g", "name": "G", "text": "Round Start: Grant your strongest ally Barrier.",
		"abilities": [{"trigger": "round_start", "effects": [{"op": "grant_keyword", "target": "ally_strongest", "keyword": "barrier"}]}]}
	var got = CardRefs.keywords(db, granter)
	check(got.size() == 1 and got[0]["id"] == "barrier" and str(got[0]["text"]) != "", "a granted keyword once, with its text: %s" % str(got))
	var named = {"id": "test:n", "name": "N", "text": "When an ally with Challenger attacks, Stun the weakest enemy.", "abilities": []}
	var names = CardRefs.keywords(db, named).map(func(e): return str(e.get("name", "")))
	check(names.has(db.keywords["challenger"]["name"]) and names.has("Stun"), "keywords and rules words in the text: %s" % str(names))
	check(not names.has("Round Start") and CardRefs.keywords(db, granter).all(func(e): return e.get("name", "") != "Round Start"), "timing words are left out")
	check(CardRefs.keywords(db, {"id": "x", "text": "Barrier Barrier Challenger Stun Recall Frostbite Silence", "abilities": []}).size() <= CardRefs.MAX_KEYWORDS, "at most MAX_KEYWORDS")
	completed = true

func test_place_beside_the_control():
	var view = Vector2(1280, 800)
	var size = Vector2(300, 250)
	var right = RefPeek.place(Rect2(100, 300, 100, 140), size, view)
	check(right.x == 100 + 100 + RefPeek.GAP and right.y >= 8 and right.y + size.y <= view.y, "to the right when it fits: %s" % str(right))
	var left = RefPeek.place(Rect2(1100, 300, 100, 140), size, view)
	check(left.x + size.x <= 1100 and left.x >= 8, "else to the left: %s" % str(left))
	var low = RefPeek.place(Rect2(1100, 780, 100, 20), size, view)
	check(low.y + size.y <= view.y - 8 + 0.1, "never below the window: %s" % str(low))
	var wide = RefPeek.place(Rect2(100, 20, 1080, 60), size, view)
	check(wide.y >= 20 + 60, "a wide control: below it: %s" % str(wide))
	completed = true

func test_peek_shows_for_a_power_and_a_held_control():
	var ui = make_ui(31)
	var peek = ui.ref_peek
	check(peek != null and ui.touch_input.ref_peek.is_valid(), "the game makes the panel and hands it to touch input")
	var holder = Control.new()
	holder.set_meta("ref_source", "base:power_ember")
	var child = Label.new()
	holder.add_child(child)
	ui.screen_root.add_child(holder)
	var src = peek.source_of(child)
	check(src.size() == 2 and src[0] == holder and src[1] == "base:power_ember", "a control's meta is found from its children")
	var panel = peek.show_for(holder, "base:power_ember")
	check(panel != null and panel.find_child("RefCard_base_spark", true, false) != null, "the created card stands in the panel")
	check(panel.mouse_filter == Control.MOUSE_FILTER_IGNORE, "with a mouse the panel lets the pointer through")
	check(peek.show_for(holder, "base:power_ember") == panel, "the same control keeps its panel")
	# a long-press pins it, and its cards can be tapped open
	peek.hide_peek()
	check(peek.long_press(child) and peek.pinned and peek.panel.mouse_filter == Control.MOUSE_FILTER_STOP, "a long-press pins the panel")
	var card = peek.panel.find_child("RefCard_base_spark", true, false)
	card.pressed.emit()
	check(ui.card_zoom != null and not peek.shown(), "tapping a card in it opens the full card view")
	ui.close_card_zoom()
	# nothing to show: no panel
	var plain = Control.new()
	plain.set_meta("ref_source", {"id": "x", "text": "Heal your Nexus 3.", "abilities": [{"trigger": "round_start", "effects": [{"op": "heal", "target": "nexus", "amount": 3}]}]})
	ui.screen_root.add_child(plain)
	check(peek.show_for(plain, plain.get_meta("ref_source")) == null and not peek.shown(), "nothing named: no panel")
	# keywords come in boxes with their icons
	var kw_panel = peek.show_for(holder, {"id": "y", "text": "Grant an ally Barrier.", "abilities": [{"trigger": "round_start", "effects": [{"op": "grant_keyword", "target": "ally_strongest", "keyword": "barrier"}]}]})
	check(kw_panel != null and kw_panel.find_child("RefKeyword_barrier", true, false) != null, "a keyword box")
	peek.hide_peek()
	ui.free()
	completed = true

func test_cards_on_screens_show_what_they_make():
	var ui = make_ui(32)
	var peek = ui.ref_peek
	var maker = ""
	for id in db.cards:
		if id.begins_with("base:") and not db.cards[id].get("champion", false) and not CardZoom.related(db, id).is_empty():
			maker = id
			break
	check(maker != "", "a card that makes another")
	var w = CardWidget.new()
	w.setup(ui._card_info(maker))
	ui.screen_root.add_child(w)
	check(peek.source_of(w).is_empty(), "in a battle the hover panel shows a card's related cards itself")
	check(not ui.related_cards(ui._card_info(maker)).is_empty(), "the battle hover panel's related cards")
	check(peek.source_of(w, true).is_empty(), "a finger opens the full card view instead")
	ui.screen = "reward"
	var src = peek.source_of(w)
	check(src.size() == 2 and src[0] == w, "on other screens a card shows the cards it makes")
	var panel = peek.show_for(src[0], src[1])
	check(panel != null and panel.find_child("RefKeywords", true, false) == null, "cards show related cards only (their face shows keywords)")
	# a power drawn as a card (rewards, shop wares) shows its cards and keywords
	var pw = CardWidget.new()
	pw.setup({"id": "base:power_ember", "name": "Ember Pouch", "type": "power", "text": "Game Start: Create a Cinder Spark in hand."})
	ui.screen_root.add_child(pw)
	check(peek.source_of(pw) == [pw, "base:power_ember"], "a power card is looked up as a power")
	peek.hide_peek()
	ui.free()
	completed = true

func test_items_on_a_card_add_their_cards():
	var ui = make_ui(33)
	# find an item that makes a card, and a plain unit it can go on
	var item = ""
	for id in db.items:
		if not CardRefs.cards(db, id).is_empty() and "unit" in db.items[id].get("applies_to", []):
			item = id
			break
	check(item != "", "an item that makes a card")
	var unit = "base:recruit"
	var with = ui.db.with_item(unit, item)
	check(with != "", "the item fits a plain unit")
	ui.db.materialize(with)
	if item != "" and with != "":
		var made = CardRefs.cards(db, item)
		var rel = ui.related_cards(ui._card_info(with))
		check(rel.has(made[0]), "the hover panel lists the item's card: %s" % str(rel))
		check(CardRefs.cards(ui.db, with).has(made[0]), "CardRefs follows a card's items")
		var view = ui.open_card_zoom(ui._card_info(with))
		var row = view.find_child("ZoomRelated", true, false)
		check(row != null and row.get_children().any(func(c): return c.info.get("id", "") == made[0]), "the full card view lists it too")
		ui.close_card_zoom()
	ui.free()
	completed = true
