extends "res://tests/suite.gd"
# The run viewer (2026-12-06, Thomas): everything in the run with pictures, from VIEW ALL in the run panel.
const RunViewer = preload("res://src/ui/run_viewer.gd")

func _newest(n, name) -> Variant:
	var all = n.find_children(name, "", true, false)
	return null if all.is_empty() else all[-1]

func _run_ui():
	var ui = make_ui(91)
	ui.saves.delete_run(ui.PROFILE)
	ui.start_adventure("base:adv_ashen_road", "base:starter_orla", 316)
	ui.show_run()
	return ui

func test_sections_hold_the_whole_run():
	var ui = _run_ui()
	var s = ui.run.state
	var pw = ui.db.powers.keys()
	pw.sort()
	s["powers"] += [pw[0], pw[0]]
	var rl = ui.db.relics.keys()
	rl.sort()
	s["relics"] += [rl[0]]
	var item_on = ""
	for iid in ui.db.items:
		var with = ui.db.with_item(s["deck"][0], iid)
		if with != "":
			s["deck"][0] = with
			item_on = with
			break
	var d = RunViewer.sections(ui.db, s)
	check(d["champions"].size() >= 1 and d["champions"][0] == s["champion"], "your champion comes first")
	check(ui.db.champions.has(d["champion_id"]), "and names its champion")
	var total = 0
	for row in d["deck"]:
		total += int(row["copies"])
		check(ui.db.cards.has(row["id"]), "deck rows are real cards")
	check(total == s["deck"].size(), "every card in the deck is counted")
	var costs = d["deck"].map(func(r): return int(ui.db.cards[r["id"]]["cost"]))
	var sorted_costs = costs.duplicate()
	sorted_costs.sort()
	check(costs == sorted_costs, "deck sorted by cost")
	var p0 = d["powers"].filter(func(p): return p["id"] == pw[0])
	check(p0.size() == 1 and int(p0[0]["copies"]) == s["powers"].count(pw[0]), "a stacked power is one entry with its copies")
	check(d["powers"].any(func(p): return p["id"] == rl[0] and p["kind"] == "relic"), "relics are listed")
	for p in d["powers"]:
		check(str(p["name"]) != "" and p.has("art"), "%s has a name and picture slot" % p["id"])
	if item_on != "":
		check(d["items"].any(func(i): return i["card"] == item_on), "items name the card they ride on")
	check(RunViewer.tab_title("deck", d) == "DECK (%d)" % s["deck"].size(), "deck tab shows the count")
	ui.saves.delete_run(ui.PROFILE)
	ui.free()
	completed = true

func test_view_all_opens_every_tab():
	var ui = _run_ui()
	check(_newest(ui.screen_root, "RunViewerOpen") != null, "the run panel has VIEW ALL")
	var pw = ui.db.powers.keys()
	pw.sort()
	ui.run.state["powers"].append(pw[0])
	var v = ui.open_run_viewer("deck")
	check(v != null and ui.run_viewer == v, "it opens")
	check(not v.find_children("RunCard", "", true, false).is_empty(), "the deck shows real cards")
	v.show_tab("powers")
	check(not v.find_children("RunTile", "", true, false).is_empty(), "powers show as tiles")
	v.show_tab("champion")
	check(_newest(v, "ChampionForms") != null, "the champion tab shows its level-ups")
	check(_newest(v, "RunCard").get_meta("zoom_card", "") != "", "cards open in the full card view")
	v.show_tab("items")
	check(v.tab == "items", "items tab")
	ui.close_run_viewer()
	check(ui.run_viewer == null, "it closes")
	ui.saves.delete_run(ui.PROFILE)
	ui.free()
	completed = true

func test_leaving_the_screen_closes_it():
	var ui = _run_ui()
	ui.open_run_viewer("powers")
	ui.menus.show_menu()
	check(ui.run_viewer == null, "a new screen closes the viewer")
	ui.saves.delete_run(ui.PROFILE)
	ui.free()
	completed = true
