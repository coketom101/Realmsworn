extends "res://tests/suite.gd"
# Keyword icons on the cards themselves (2026-12-25, Thomas: "display keyword icons on cards when played and in hand"):
# src/ui/keyword_row.gd. Pictures: tools/screenshot.gd keyword_cards, keyword_hand, keyword_opening.
const KeywordRow = preload("res://src/ui/keyword_row.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const HandPeek = preload("res://src/ui/hand_peek.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")
const TouchInput = preload("res://src/ui/touch_input.gd")

func test_how_icons_fit():
	var p = KeywordRow.plan(3, 100.0, 20.0, 14.0, 2.0)
	check(p["d"] == 20.0 and p["shown"] == 3 and p["more"] == 0 and p["w"] == 64.0, "room for all: full size (%s)" % [p])
	p = KeywordRow.plan(5, 82.0, 20.0, 14.0, 2.0)
	check(p["shown"] == 5 and p["d"] < 20.0 and p["w"] <= 82.01, "they shrink before one is left out (%s)" % [p])
	p = KeywordRow.plan(9, 82.0, 20.0, 14.0, 2.0)
	check(p["d"] == 14.0 and p["shown"] == 4 and p["more"] == 5 and p["w"] <= 82.0, "then the last place says how many more (%s)" % [p])
	check(KeywordRow.plan(3, 10.0, 20.0, 14.0, 2.0)["shown"] == 0 and KeywordRow.plan(0, 90.0, 20.0, 14.0, 2.0)["shown"] == 0, "no room or no keywords: nothing")
	p = KeywordRow.plan(3, 16.0, 20.0, 14.0, 2.0)
	check(p["shown"] == 1 and p["w"] <= 16.0, "room for one: the one that matters most (%s)" % [p])
	completed = true

func _card(ids: Array, open_share = -1.0, more = {}) -> CardWidget:
	var w = CardWidget.new()
	w.size = Vector2(160, 224)
	var info = {"id": "x", "name": "Test", "kind": "unit", "type": "unit", "cost": 3, "power": 3, "health": 3, "text": "Attack: Draw 1.",
		"keyword_ids": ids, "keywords": ids.map(func(k): return str(db.keywords[k]["name"]))}
	if open_share > 0.0:
		info["hand_room"] = 160.0 * open_share
	info.merge(more, true)
	w.setup(info)
	return w

func test_a_hand_card_shows_them_where_it_is_open():
	var w = _card(["tough", "overwhelm"])
	check(w.hand_row().is_empty() and w.pill_entries().size() == 2, "a card anywhere else keeps them in its pill row")
	w.free()
	w = _card(["tough", "overwhelm"], 1.0)
	var row = w.hand_row()
	check(row["plan"]["shown"] == 2 and w.pill_entries().is_empty() and not w._has_pills(), "in the hand they are the row, and only there")
	check(row["plan"]["d"] >= 24.0 and row["room"].end.y <= w.astral["block_top"], "big, over the name (%s)" % [row])
	w.free()
	w = _card(["tough"], 1.0)
	check(w.hand_row()["word"] == "TOUGH", "one alone has its name beside it")
	w.free()
	for open in [0.75, 0.6, 0.45, 0.3]:
		w = _card(["tough", "overwhelm", "challenger"], open)
		row = w.hand_row()
		check(row["plan"]["shown"] == 3 and row["room"].end.x <= 160.0 * open + 1.0, "all three in the part the next card leaves open (%s: %s)" % [open, row])
		check(row["column"] == (open < 0.5), "down the edge when the strip is narrow (%s)" % open)
		if row["column"]:
			check(row["room"].position.y > w.orb()[0].y + w.orb()[1] and row["room"].end.y < w.stat_plate(true).position.y, "between its cost and its Power")
			w.raised = true
			check(not w.hand_row()["column"], "lifted, it shows whole: a row again")
		w.free()
	completed = true

func test_items_make_room():
	var items = [{"id": "base:item_a", "name": "A", "rarity": "common"}, {"id": "base:item_b", "name": "B", "rarity": "rare"}]
	for open in [1.0, 0.35]:
		var w = _card(["tough", "challenger"], open, {"items": items})
		var row = w.hand_row()
		var col = w.item_column()
		check(row["plan"]["shown"] == 2 and col["room"] > 20.0, "both show (%s)" % open)
		var gap = Rect2(0, col["top"], 40, col["room"])
		check(not gap.intersects(Rect2(row["room"].position, Vector2(row["room"].size.x, row["room"].size.y))), "and never on each other (%s %s)" % [col, row["room"]])
		w.free()
	completed = true

# Every layout: a hand of units with keywords and a unit on the board say so without a tap.
func test_in_a_battle():
	for layout in ["phone", "pc"]:
		var ui = runner.make_adventure_ui()
		ui.profile["settings"]["ui_layout"] = layout
		ui.apply_settings()
		ui.start_game("base:enc_hours", 7)
		ui.ai_enabled = false
		ui.game.players[ui.ME]["hand"] = ["base:shieldbearer", "base:knight_errant", "base:oath_plate", "base:bolt"]
		ui._refresh()
		check(ui.hand_widgets[1].hand_row()["plan"]["shown"] == 3, "%s: the opening hand shows them" % layout)
		ui._on_confirm_mulligan()
		if ui.game.phase == "mulligan":
			ui.game.apply({"type": "mulligan", "player": ui.FOE, "indices": []})
		var u = ui.game.summon(ui.ME, "base:knight_errant")
		ui.game.priority = ui.ME
		ui.game.players[ui.ME]["hand"] = ["base:shieldbearer", "base:knight_errant", "base:oath_plate", "base:bolt"]
		ui._refresh()
		check(ui.hand_widgets.slice(0, 4).map(func(w): return w.hand_row().get("plan", {}).get("shown", 0)) == [1, 3, 1, 0], "%s: so does the hand" % layout)
		var w = ui.unit_widgets[u["uid"]]
		if layout == "phone":
			check(w.keyword_row()["plan"]["shown"] == 3 and w.badge_rect().size.x == 0.0, "phone: the unit wears its three keywords, and no badge")
			check(ui._board_part().open_effects(u["uid"]) != null, "phone: and a tap tells what they do")
		else:
			check(w.tile_icon_room(w.tile_scale()) == 6, "pc: its strip has room for six")
		ui.profile["settings"].erase("ui_layout")
		ui.apply_settings()
		TouchInput.base_height = 800
		UITheme.upright = false
		ui.free()
	completed = true
