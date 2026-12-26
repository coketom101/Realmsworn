extends "res://tests/suite.gd"
# Design overhaul part 5 (2026-12-26): the last pages. Medals, card rows that fill, settings rows with their switch at the
# right, Codex rows and lines, rows of champions in History and Runs, the studio's page with nothing open.
const Medal = preload("res://src/ui/stop_medal.gd")
const CardGrid = preload("res://src/ui/card_grid.gd")
const OptionIcons = preload("res://src/ui/option_icons.gd")
const RowParts = preload("res://src/ui/row_parts.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")

func _find(node, name):
	return node.find_child(name, true, false)

func test_card_rows_fill_the_width():
	for room in [400.0, 640.0, 1100.0]:
		var w = CardGrid.card_w(room, 120.0, 200.0)
		var n = floor((room + CardGrid.GAP) / (w + CardGrid.GAP))
		check(w >= 120.0 and w <= 200.0, "a card keeps between its least and most width")
		check(room - (n * w + (n - 1) * CardGrid.GAP) < n + 1, "a row of %d ends at the edge of %d" % [n, room])
	check(CardGrid.card_w(90.0, 120.0, 200.0) == 120.0, "a narrow room still gets a card of the least size")
	completed = true

func test_a_choice_leads_with_what_it_is_about():
	check(OptionIcons.lead_kind(["coin", "sword", "relic"]) == "sword", "a fight comes first")
	check(OptionIcons.lead_kind(["coin", "relic"]) == "relic", "then what you gain, not what you pay")
	check(OptionIcons.lead_kind(["coin"]) == "coin" and OptionIcons.lead_kind([]) == "", "gold alone, or nothing")
	completed = true

func test_medal_shapes():
	check(Medal.round_pts(Vector2.ZERO, 2.0, 12).size() == 12, "a round shape has as many points as asked")
	check(Medal.star_pts(5, 0.5).size() == 10, "a star has a point and a dent each")
	completed = true

func test_settings_rows_have_words_left_and_the_switch_right():
	var ui = make_ui(5)
	ui.menus.show_settings()
	var rows = []
	var walk = [ui.screen_root]
	while not walk.is_empty():
		var c = walk.pop_back()
		if c.has_meta("setting_row"):
			rows.append(c)
		walk.append_array(c.get_children())
	check(rows.size() >= 5, "the Gameplay tab has its rows")
	for r in rows:
		var words = r.get_child(0)
		check(words is VBoxContainer and words.get_child(0) is Label, "the name is the first thing of its row")
		check(words.get_children().any(func(c): return c.has_meta("hint")), "the explanation stands under the name: " + words.get_child(0).text)
		check(r.get_child_count() > 1 and not r.get_child(-1).has_meta("hint"), "what you press ends the row")
	ui.free()
	completed = true

func test_codex_rows_and_lines():
	var ui = make_ui(5)
	ui.menus.show_codex()
	var cs = ui.menus.codex_screen
	cs.set_kind("keywords")
	var words = _find(cs._list, "CodexRowWords")
	check(words != null and words.title != "" and words.sign_file != "", "a keyword's row shows its name and its sign")
	check(_find(cs._detail, "CodexPicture") is Medal.Face, "the chosen keyword's sign is on a medal")
	cs.set_kind("cards")
	var where = _find(cs._detail, "CodexWhere")
	check(where != null and where.get_child_count() > 0 and where.get_child(0).get_child(1) is RichTextLabel, "where to find it is a line each")
	ui.free()
	completed = true

func test_history_rows_show_both_champions():
	var f = RowParts.faces(["a", "b"], true, Vector2(200, 64))
	check(f.files.size() == 2 and f.versus and f.custom_minimum_size == Vector2(200, 64), "two champions in one plate")
	f.free()
	var m = RowParts.mark(3, true, 40.0)
	check(m.done and m.number == 3, "a mark knows its number and that it is done")
	m.free()
	completed = true

func test_studio_with_nothing_open_offers_a_new_one():
	var ui = make_ui(5)
	ui.show_studio()
	ui.studio.select_kind("relics")
	check(_find(ui.screen_root, "NothingOpen") != null and _find(ui.screen_root, "PreviewScroll") == null, "an empty tab says what to do and shows no empty preview")
	var b = ui.screen_root.find_children("NewEntry", "", true, false)[-1]   # (the page before this one is still there for a moment)
	check(b != null and b.text == "New relic", "the button names what it makes: %s" % [b.text if b != null else ""])
	b.pressed.emit()
	check(ui.studio.selected != "" and _find(ui.screen_root, "EditorScroll") != null, "pressing it opens a new relic")
	ui.free()
	completed = true

func test_switch_size():
	var s = UITheme.switch_icon(true).get_size()
	check(s.x > s.y and s.y <= 30, "a switch is wider than tall and drawn at its own size, not its picture's")
	completed = true
