extends "res://tests/suite.gd"
# A unit's keyword row and its badge on the phone boards (2026-12-25, Thomas): src/ui/effect_badge.gd. Real taps are checked by
# tools/touch_check.gd -- <out dir> phone.
const EffectBadge = preload("res://src/ui/effect_badge.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")
const TouchInput = preload("res://src/ui/touch_input.gd")

func info(more = {}) -> Dictionary:
	var out = {"tile": true, "name": "Brute", "power": 3, "health": 3, "base_power": 3, "base_health": 3, "keyword_ids": [], "keywords": []}
	out.merge(more, true)
	return out

func badge(more) -> Dictionary:
	return EffectBadge.of(info(more), db)

func test_what_the_badge_says():
	check(badge({}).is_empty(), "nothing on a unit: no badge")
	check(badge({"power": 6}).is_empty(), "only grown: its green number says so")
	var b = badge({"keyword_ids": ["regeneration", "tough", "barrier"], "keywords": ["Regeneration", "Tough", "Barrier"], "power": 5})
	check(b["icons"].map(func(e): return e["id"]) == ["barrier", "tough", "regeneration"], "the keywords are the row, what decides the next fight first: %s" % [b])
	check(b["marks"].is_empty() and not b["bad"], "keywords and growth need no badge")
	check(b["entries"].size() == 4 and b["entries"][-1]["kind"] == "buff", "the list has all of it, the growth last")
	b = badge({"keyword_ids": ["barrier", "vulnerable"], "keywords": ["Barrier", "Vulnerable"]})
	check(b["icons"][0]["id"] == "vulnerable" and b["icons"][0]["bad"] and not b["icons"][1]["bad"], "something harmful comes first, in red")
	b = badge({"keyword_ids": ["barrier"], "keywords": ["Barrier"], "fx_status": ["stun"]})
	check(b["entries"][0]["id"] == "stun" and b["marks"][0]["id"] == "stun" and b["bad"], "a status is the badge, and leads the list")
	b = badge({"power": 1})
	check(b["bad"] and b["more"] == 0, "weakened: a red badge")
	for id in db.keywords:
		var said = EffectBadge.words({"kind": "keyword", "id": id, "name": str(db.keywords[id]["name"]), "count": 1}, db)
		if said[0] == "" or said[1] == "":
			check(false, "%s has no words" % id)
	completed = true

func test_the_badge_sits_in_the_free_corner():
	for edge in ["top", "bottom"]:
		var w = CardWidget.new()
		w.size = Vector2(130, 100)
		w.tile = true
		w.info = info({"stats_edge": edge, "badge": badge({"keyword_ids": ["barrier", "tough"], "keywords": ["Barrier", "Tough"], "fx_status": ["stun"]})})
		var r = w.badge_rect()
		check(r.size.x >= 25.0 and (r.position.y > 50.0) == (edge == "top"), "on the edge away from the stats (%s): %s" % [edge, r])
		check(w.on_badge(r.get_center()) and not w.on_badge(Vector2(20, 50)), "a tap on it counts, one on the picture does not")
		var row = w.keyword_row_rect()
		check(row.size.x > 28.0 and not row.intersects(r) and (row.position.y > 50.0) == (edge == "top"), "the keywords are a row beside it: %s" % [row])
		check(w.on_badge(row.get_center()), "a tap on the row counts too")
		w.info["badge"] = {}
		check(w.keyword_row_rect().size.x == 0.0 and not w.on_badge(r.get_center()), "without a badge the corner is the card's")
		w.free()
	completed = true

func test_the_list_opens_on_phones_only():
	var ui = runner.make_adventure_ui()
	ui.profile["settings"]["ui_layout"] = "phone"
	ui.apply_settings()
	ui.start_game("base:enc_hours", 7)
	ui.ai_enabled = false
	ui._on_confirm_mulligan()
	if ui.game.phase == "mulligan":
		ui.game.apply({"type": "mulligan", "player": ui.FOE, "indices": []})
	var u = ui.game.summon(ui.ME, "base:brute")
	var plain = ui.game.summon(ui.ME, "base:recruit")
	u["keywords"] += ["barrier", "tough"]
	ui.game.priority = ui.ME
	ui._refresh()
	var moves = ui.game.history.size()
	var part = ui._board_part()
	check(part.open_effects(plain["uid"]) == null, "a unit with nothing on it has nothing to open")
	var p = part.open_effects(u["uid"])
	check(p != null and p.find_children("Effect*", "HBoxContainer", true, false).size() == ui.unit_widgets[u["uid"]].info["badge"]["entries"].size(), "one line for each thing on the unit")
	check(p != null and p.has_meta("back") and ui.game.history.size() == moves and ui.attack_group.is_empty(), "the back gesture closes it, and reading is no move")
	if p != null:
		p.pressed.emit()
		check(p.is_queued_for_deletion(), "the next tap closes it")
	ui.profile["settings"]["ui_layout"] = "pc"
	ui.apply_settings()
	ui._refresh()
	check(not ui.unit_widgets[u["uid"]].info.has("badge"), "the PC table keeps its icons")
	ui.profile["settings"].erase("ui_layout")
	TouchInput.base_height = 800
	UITheme.upright = false
	ui.free()
	completed = true

# An enemy made weaker by the settings is not "weakened": only what happens in the battle counts.
func test_the_settings_are_no_effect():
	var ui = runner.make_adventure_ui()
	ui.profile["settings"]["ui_layout"] = "phone"
	ui.apply_settings()
	ui.start_game("base:enc_hours", 7)
	ui.ai_enabled = false
	ui._on_confirm_mulligan()
	var foe = ui.game.summon(ui.FOE, "base:brute")
	ui._refresh()
	var list = ui.unit_widgets[foe["uid"]].info["badge"].get("entries", [])
	check(not list.any(func(e): return e["kind"] == "buff"), "as it came: no change to tell (%s)" % [list])
	foe["power_temp"] -= 1
	ui._refresh()
	check(ui.unit_widgets[foe["uid"]].info["badge"].get("bad", false), "weakened in the battle: a red badge")
	ui.profile["settings"].erase("ui_layout")
	ui.apply_settings()
	TouchInput.base_height = 800
	ui.free()
	completed = true
