extends "res://tests/suite.gd"
# Spots and Rugs on the battle board (The Forgotten One; src/ui/spot_marks.gd): a mark waiting on an empty position
# stands in the back row as a SpotTile where the next unit lands, unmarked positions between marks are faint gaps,
# units standing on a mark get a SpotGlow behind their card, and hovering a mark explains it and threads it to the
# champion that laid it (hovering that champion threads all its marks).
const X = "forgotten:"
const SpotMarks = preload("res://src/ui/spot_marks.gd")
const SpotEffects = preload("res://src/ui/spot_effects.gd")

func board_ui(name):
	var ui = runner.make_studio_ui(name)
	ui.start_game("base:enc_hours", 7)
	ui._on_confirm_mulligan()
	var gm = ui.game
	for p in range(2):
		gm.players[p]["board"].clear()
		gm.players[p]["landmarks"].clear()
		gm.players[p]["spots"] = []
	gm.phase = "main"
	gm.stack.clear()
	gm.priority = 0
	return ui

func test_kinds_and_tints():
	var ui = board_ui("spots_kind")
	var db = ui.db
	check(SpotMarks.kind(db, X + "wet_floor") == "spot" and SpotMarks.kind(db, X + "underlay") == "rug", "Spot and Rug keywords are told apart")
	check(SpotMarks.kind(db, "tough") == "", "other keywords are no mark")
	check(SpotMarks.tint(db, X + "wet_floor") == SpotMarks.HURT and SpotMarks.tint(db, X + "hearth_rug") == SpotMarks.HELP, "harmful marks are violet, kind ones amber")
	check(SpotMarks.is_maker(db, X + "juleth") and SpotMarks.is_maker(db, X + "jarek_2"), "Juleth and Jarek (and their forms) lay marks")
	check(SpotMarks.is_maker(db, X + "juleth_3", "enemy") and not SpotMarks.is_maker(db, X + "juleth", "own"), "Juleth marks the enemy's positions")
	check(SpotMarks.is_maker(db, X + "jarek_3", "own") and not SpotMarks.is_maker(db, X + "jarek", "enemy"), "Jarek lays Rugs on his own side")
	check(not SpotMarks.is_maker(db, "base:recruit"), "a plain unit lays none")
	completed = true

func test_waiting_marks_show_in_the_back_row():
	var ui = board_ui("spots_row")
	var gm = ui.game
	var juleth = runner.put(gm, ui.ME, X + "juleth")
	var jarek = runner.put(gm, ui.ME, X + "jarek")
	runner.put(gm, ui.FOE, "base:recruit")
	gm.players[ui.FOE]["spots"] = []
	gm.players[ui.ME]["spots"] = []
	gm.mark_spot(ui.ME, ui.FOE, 1, X + "wet_floor")
	gm.mark_spot(ui.ME, ui.FOE, 3, X + "polish", true)
	gm.mark_spot(ui.ME, ui.ME, 2, X + "underlay")   # a Rug on my next position
	var plan = SpotMarks.waiting(gm, ui.FOE)
	check(plan.size() == 3 and plan[0]["kw"] == X + "wet_floor" and plan[1]["kw"] == "" and plan[2]["kw"] == X + "polish", "positions 1-3: mark, gap, mark (%s)" % str(plan))
	ui._refresh()
	var row = ui.board_rows[ui.FOE]
	var t1 = row.find_child("SpotTile_1", false, false)
	var t2 = row.find_child("SpotTile_2", false, false)
	var t3 = row.find_child("SpotTile_3", false, false)
	check(t1 != null and t2 != null and t3 != null, "a tile for each waiting position")
	check(t1 != null and t1.get_index() == 1 and t1.caption.begins_with("NEXT"), "the next position comes right after the unit and says NEXT")
	check(t2 != null and t2.kw == "" and t2.mouse_filter == Control.MOUSE_FILTER_IGNORE, "an unmarked gap is a faint outline that takes no hover")
	check(t3 != null and t3.col == SpotMarks.HURT and t3.label == "POLISH", "the mark's name in its tint")
	check(ui.spot_tiles.size() == 3, "three marks are tracked")
	var rug = ui.board_rows[ui.ME].find_child("SpotTile_2", false, false)
	check(rug != null and rug.col == SpotMarks.HELP and rug.caption == "NEXT RUG", "my Rug waits amber on my next position")
	# hovering a mark explains it and threads it to Juleth
	t1.mouse_entered.emit()
	check(t1.linked and ui.inspect_panel.visible, "hover shows the panel and the thread")
	check("steps on it" in ui.inspect_text and "position 2" in ui.inspect_text, "the panel says who it catches: " + ui.inspect_text)
	var makers = t1.link_targets.call()
	check(makers.size() == 1 and makers[0] == ui.unit_widgets[juleth["uid"]], "an enemy Spot threads to Juleth, not Jarek")
	var rug_makers = rug.link_targets.call() if rug != null else []
	check(rug_makers.size() == 1 and rug_makers[0] == ui.unit_widgets[jarek["uid"]], "my Rug threads to Jarek")
	t1.mouse_exited.emit()
	check(not t1.linked, "leaving drops the thread")
	# hovering Juleth threads every mark she laid
	ui.unit_widgets[juleth["uid"]].mouse_entered.emit()
	check(t1.linked and t3.linked, "hovering Juleth lights all her marks")
	ui.unit_widgets[juleth["uid"]].mouse_exited.emit()
	check(not t1.linked and not t3.linked, "and lets them go")
	check(rug != null and not rug.linked, "Juleth does not light Jarek's Rug")
	ui.unit_widgets[jarek["uid"]].mouse_entered.emit()
	check(rug != null and rug.linked and not t1.linked, "hovering Jarek lights his Rug only")
	ui.unit_widgets[jarek["uid"]].mouse_exited.emit()
	completed = true

func test_units_on_marks_glow():
	var ui = board_ui("spots_glow")
	var gm = ui.game
	var foe = runner.put(gm, ui.FOE, "base:recruit")
	var mine = runner.put(gm, ui.ME, "base:recruit")
	var plain = runner.put(gm, ui.ME, "base:recruit")
	gm.mark_spot(ui.ME, ui.FOE, 0, X + "bleach")
	gm.mark_spot(ui.ME, ui.ME, 0, X + "hearth_rug")
	ui._refresh()
	var g1 = ui.unit_widgets[foe["uid"]].get_parent().find_child("SpotGlow", false, false)
	var g2 = ui.unit_widgets[mine["uid"]].get_parent().find_child("SpotGlow", false, false)
	check(g1 != null and g1.col == SpotMarks.HURT and g1.get_index() == 0, "the enemy on a Spot stands on a violet glow behind its card")
	check(g2 != null and g2.col == SpotMarks.HELP, "my ally on a Rug stands on an amber glow")
	check(ui.unit_widgets[plain["uid"]].get_parent().find_child("SpotGlow", false, false) == null, "no glow without a mark")
	check(ui.board_rows[ui.FOE].find_child("SpotTile_*", false, false) == null, "nothing waits on an empty position")
	completed = true

func test_no_marks_no_change():
	var ui = board_ui("spots_none")
	var gm = ui.game
	runner.put(gm, ui.ME, "base:recruit")
	ui._refresh()
	check(SpotMarks.waiting(gm, ui.FOE).is_empty() and ui.spot_tiles.is_empty(), "no marks: no tiles")
	check(ui.board_rows[ui.FOE].get_child_count() == 0, "an empty row stays plain table")
	completed = true

func test_every_mark_has_its_own_look():
	var ui = board_ui("spots_looks")
	var db = ui.db
	var seen = {}
	var marks = 0
	for kw in db.keywords:
		if SpotMarks.kind(db, kw) == "":
			continue
		marks += 1
		var style = SpotEffects.style_of(kw)
		check(style != "", "%s has a look of its own in spot_effects.gd STYLES" % kw)
		check(not seen.has(style), "%s does not share its look (%s)" % [kw, style])
		seen[style] = true
	check(marks >= 9, "the Forgotten One's Spots and Rugs are all found (%d)" % marks)
	# a tile plays its mark's look and draws without errors at any phase
	var gm = ui.game
	gm.mark_spot(ui.ME, ui.FOE, 0, X + "wet_floor")
	gm.mark_spot(ui.ME, ui.ME, 0, X + "hearth_rug")
	ui._refresh()
	var water = ui.board_rows[ui.FOE].find_child("SpotTile_0", false, false)
	var hearth = ui.board_rows[ui.ME].find_child("SpotTile_0", false, false)
	check(water != null and water.style == "water" and SpotEffects.moves("water"), "Wet Floor is a rippling puddle")
	check(hearth != null and hearth.style == "hearth" and hearth.col == SpotMarks.HELP, "Hearth Rug keeps the amber rim under its embers")
	check(SpotEffects.style_of("forgotten:doormat") == "mat" and not SpotEffects.moves("mat"), "a still look just breathes")
	completed = true
