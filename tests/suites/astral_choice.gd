extends "res://tests/suite.gd"
# Realmsworn 2.0 batch 4: battle choices as astralab's "pick one" (no boxed panel, big cards on the table's middle,
# hover boxes beside the card without a second copy) and the overkill moment (sound and the unit thrown).
const BattleSounds = preload("res://src/ui/battle_sounds.gd")
const BattleFx = preload("res://src/ui/battle_fx.gd")

func _ui_with_choice():
	var ui = make_ui(21)
	ui._on_confirm_mulligan()
	var g = ui.game
	g.players[ui.ME]["hand"] = ["base:wild_conjuring", "base:haggle", "base:colossus"]
	g.players[ui.ME]["gems"] = 10
	g.players[ui.ME]["mana"] = 10
	g.priority = ui.ME
	ui._do({"type": "play", "player": ui.ME, "index": 0})
	return ui

func _find(node, name) -> Variant:
	if node.name == name:
		return node
	for c in node.get_children():
		var f = _find(c, name)
		if f != null:
			return f
	return null

func _has_panel(node) -> bool:
	for c in node.get_children():
		if c is PanelContainer or _has_panel(c):
			return true
	return false

func test_choice_layout_centres_and_shrinks():
	var ui = make_ui(3)
	var lay = ui.choice_layout(3, 1300.0)
	check(lay["card"] == ui.CHOICE_CARD, "three cards keep the big size")
	check(is_equal_approx(lay["left"] * 2.0 + lay["width"], 1300.0), "the row is centred")
	check(is_equal_approx(lay["top"] + lay["card"].y / 2.0, ui.CHOICE_MID_Y), "the cards sit on the centre line")
	var many = ui.choice_layout(6, 900.0)
	check(many["card"].x < ui.CHOICE_CARD.x and many["width"] <= 860.0 + 0.5, "many cards shrink to fit: %s" % str(many))
	ui.free()
	completed = true

func test_choice_is_big_cards_without_a_box():
	var ui = _ui_with_choice()
	check(ui._my_choice(), "a choice is waiting")
	var n = ui.game.choices[0]["options"].size()
	check(ui.choice_widgets.size() == n, "one big card per option")
	var head = _find(ui.screen_root, "ChoiceHead")
	check(head != null and not _has_panel(head), "the title stands on its own, no boxed panel")
	var title = _find(ui.screen_root, "ChoiceTitle")
	check(title != null and title.text == "CONJURE", "the title names the choice")
	for i in range(n):
		var holder = _find(ui.screen_root, "ChoiceCard%d" % i)
		check(holder != null and holder.size == ui.choice_layout(n, ui._content_w())["card"], "card %d is big" % i)
	if not ui.choice_widgets.is_empty():
		var w = ui.choice_widgets[0]
		ui._show_inspect(ui.CardView.details(ui.game, ui.ME, w.info["id"]), w, w.info)
		check(_find(ui.inspect_panel, "InspectCard") == null, "hovering a choice card shows no second copy")
		var r = ui.choice_card_rect(w)
		check(r.size.x > w.size.x and ui.inspect_panel.position.x >= r.end.x or ui.inspect_panel.position.x + 280 <= r.position.x, "the boxes stand beside the card")
		ui._hide_inspect()
	var size = ui.game.players[ui.ME]["hand"].size()
	ui._on_choose(0)
	check(not ui._my_choice() and ui.game.players[ui.ME]["hand"].size() == size + 1, "picking still creates the card")
	check(ui.choice_widgets.is_empty(), "the choice cards are gone after the pick")
	ui.free()
	completed = true

func test_overkill_sound_and_throw():
	check(BattleSounds.OVERKILL_BY == BattleFx.OVERKILL_BY, "sound and animation agree on an overkill")
	var before = {"units": {1: {"side": 0, "health": 2, "power": 6, "max": 2, "kw": []}, 2: {"side": 1, "health": 1, "power": 1, "max": 1, "kw": []}},
		"nexus": [20, 20], "token": [true, false], "round": 1}
	var after = {"units": {1: before["units"][1]}, "nexus": [20, 20], "token": [true, false], "round": 1}
	var big = [{"t": "strike", "src": 1, "dst": 2, "amount": 1, "hp": -5, "card": "base:troll"}]
	var small = [{"t": "strike", "src": 1, "dst": 2, "amount": 1, "hp": -1, "card": "base:troll"}]
	check(BattleSounds.moments(before, after, 0, 0, big).has("overkill"), "a strike far past Health is an overkill")
	check(not BattleSounds.moments(before, after, 0, 0, small).has("overkill"), "a plain kill is not")
	for u in before["units"].values():
		u["card"] = "base:troll"
		u["slot"] = 0
		u["status"] = []
	var thrown = BattleFx.plan(before, after, big, "full").filter(func(s): return s["anim"] == "death")
	check(thrown.size() == 1 and thrown[0].get("thrown", false), "the overkilled unit is thrown")
	var plain = BattleFx.plan(before, after, small, "full").filter(func(s): return s["anim"] == "death")
	check(plain.size() == 1 and not plain[0].get("thrown", false), "a plain kill falls as before")
	var reduced = BattleFx.plan(before, after, big, "reduced").filter(func(s): return s["anim"] == "death")
	check(reduced.size() == 1 and not reduced[0].get("thrown", false), "reduced effects keep the quiet fade")
	completed = true

func test_story_choices_are_choice_boxes():
	var UITheme = load("res://src/ui/ui_theme.gd")
	check(UITheme.split_option("Bleed on the altar (lose 3 Nexus health, choose a power)") == ["Bleed on the altar", "Lose 3 Nexus health, choose a power"], "an option splits into its choice and what it does")
	check(UITheme.split_option("Leave") == ["Leave", ""], "a plain option stays whole")
	check(UITheme.split_option("Odd (one) thing") == ["Odd (one) thing", ""], "brackets in the middle stay")
	var b = Button.new()
	b.text = "Leave an offering (pay 20 gold, heal 6)"
	UITheme.option_box(b, "Leave an offering", "Pay 20 gold, heal 6")
	check(b.text.begins_with("Leave an offering"), "the button keeps its whole text for tools")
	check(b.find_child("OptionTitle", true, false).text == "Leave an offering" and b.find_child("OptionDetail", true, false).text == "Pay 20 gold, heal 6", "it draws the two lines")
	check(b.get_theme_color("font_color").a == 0.0, "the button's own text is not drawn over them")
	check(b.custom_minimum_size.y >= 56, "tall enough for two lines")
	b.free()
	completed = true
