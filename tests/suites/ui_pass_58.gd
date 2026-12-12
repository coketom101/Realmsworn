extends "res://tests/suite.gd"
# UI pass 58 (2026-12-12): Codex list rows show the entry's picture fading in at the right (cards, champions, bosses,
# relics, powers); keywords and regions keep their icons only.

func test_codex_rows_have_pictures():
	var ui = make_ui(58)
	ui.menus.show_codex()
	var cs = ui.menus.codex_screen
	cs.set_text("pit hunter")
	var art = ui.screen_root.find_child("CodexRowArt", true, false)
	check(art != null and str(art.art_file) != "", "a card row carries its picture")
	check(cs.row_art_file("base:kael") == str(ui.db.art_file("base:kael")), "cards use their own art")
	cs.set_kind("keywords")
	var arts = cs._list.get_children().filter(func(r): return r.get_node_or_null("CodexRowArt") != null)
	check(cs.kind == "keywords" and arts.is_empty(), "keyword rows keep their icon only")
	ui.free()
	completed = true
