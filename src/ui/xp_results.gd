extends RefCounted
# The experience screen at the end of a run (PoC layout, 2026-12-08, Thomas: "results = XP + bar + CONTINUE"): before
# the run's summary page, a quiet page of its own: the champion's round portrait on the left with the experience
# the run earned in big numbers and what paid it, the champion's name and level with the gold bar filling through
# every level reached on the right, and CONTINUE. Layout and flow follow the screenshots Thomas sent; the words,
# frame and drawing are our own. Shown once per finished run (run.state "xp_seen"); the summary page follows.
const UITheme = preload("res://src/ui/ui_theme.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const RewardFeel = preload("res://src/ui/reward_feel.gd")

# True when a finished run should show this page first: it paid champion XP and the page has not been seen.
static func wanted(run) -> bool:
	if run == null or not (str(run.state.get("status", "")) in ["won", "lost"]):
		return false
	if run.state.get("xp_seen", false) or run.state.has("guided"):
		return false
	var result = run.state.get("result", {})
	return typeof(result) == TYPE_DICTIONARY and int(result.get("xp", 0)) > 0 and str(run.state.get("champion_id", "")) != ""

# What paid the XP, as [[label, xp]]: the battles won, finishing the adventure and the run's bonuses (curses,
# prestige, faster economies). The parts always add up to the total.
static func parts(run, adventure: Dictionary) -> Array:
	var total = int(run.state.get("result", {}).get("xp", 0))
	var base = int(run.state.get("xp", 0))
	var per_win = int(adventure.get("xp", {}).get("per_win", 0))
	var wins = int(run.state.get("stats", {}).get("wins", 0))
	var battles = clamp(per_win * wins, 0, base)
	var out = []
	if battles > 0:
		out.append(["BATTLES WON (%d)" % wins, battles])
	if base - battles > 0:
		out.append(["ADVENTURE COMPLETE" if run.state.get("status", "") == "won" else "THE ROAD TRAVELLED", base - battles])
	if total - base > 0:
		out.append(["RUN BONUSES", total - base])
	if out.is_empty():
		out.append(["EXPERIENCE", total])
	return out

# Builds the page on ui.screen_root. on_continue runs when CONTINUE is pressed.
static func show(ui, on_continue: Callable):
	var run = ui.run
	var db = ui.db
	var champ = str(run.state.get("champion_id", ""))
	var won = str(run.state.get("status", "")) == "won"
	var result = run.state.get("result", {})
	var gained = int(result.get("xp", 0))
	ui._clear_screen()
	var phone = UITheme.phone_pages
	var page = Control.new()
	page.name = "XpResults"
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.screen_root.add_child(page)
	var shade = Shade.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.add_child(shade)
	var cols = HBoxContainer.new()
	cols.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cols.offset_left = 40 if not phone else 16
	cols.offset_right = -40 if not phone else -16
	cols.offset_top = 30 if not phone else 12
	cols.offset_bottom = -110 if not phone else -84
	cols.add_theme_constant_override("separation", 40 if not phone else 18)
	page.add_child(cols)
	# left: the portrait, EXPERIENCE EARNED and its parts
	var left = VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 0.8
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_theme_constant_override("separation", 10 if not phone else 4)
	cols.add_child(left)
	var art = db.art_file(db.champions[champ]["card"]) if db.champions.has(champ) else ""
	var portrait = Portrait.new()
	portrait.name = "XpPortrait"
	portrait.art_file = art
	var pd = 170.0 if not phone else 110.0
	portrait.custom_minimum_size = Vector2(pd, pd)
	portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	left.add_child(portrait)
	var cap = ui._add_label(left, "EXPERIENCE EARNED", 16)
	UITheme.heading(cap, 16 if not phone else 14, Color("#d9c7a6"), 3, 600)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var total_row = HBoxContainer.new()
	total_row.alignment = BoxContainer.ALIGNMENT_CENTER
	total_row.add_theme_constant_override("separation", 16)
	left.add_child(total_row)
	total_row.add_child(Rule.new().setup(false))
	var total = ui._add_label(total_row, str(gained), 60)
	total.name = "XpTotal"
	UITheme.heading(total, 60 if not phone else 44, UITheme.GOLD_BRIGHT, 1, 800)
	total.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	total_row.add_child(Rule.new().setup(true))
	ui._spacer(left, 14 if not phone else 4)
	for p in parts(run, run.adventure()):
		var line = HBoxContainer.new()
		line.alignment = BoxContainer.ALIGNMENT_CENTER
		line.add_theme_constant_override("separation", 10)
		left.add_child(line)
		var l = ui._add_label(line, p[0], 14)
		UITheme.heading(l, 14 if not phone else 12, Color("#d9c7a6"), 2, 600)
		var v = ui._add_label(line, "+%d XP" % int(p[1]), 18)
		UITheme.heading(v, 18 if not phone else 15, UITheme.GOLD_BRIGHT, 1, 800)
	# right: the verdict, the champion and level, the bar
	var right = VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_theme_constant_override("separation", 12 if not phone else 6)
	cols.add_child(right)
	var verdict = ui._add_label(right, "VICTORY" if won else "DEFEAT", 54)
	verdict.name = "XpVerdict"
	UITheme.heading(verdict, 54 if not phone else 36, Color("#e9dcc3") if won else Color("#e07a7a"), 6, 800)
	verdict.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var adv = ui._add_label(right, str(run.adventure().get("name", "")).to_upper(), 14)
	UITheme.heading(adv, 14, UITheme.DIM, 3, 600)
	adv.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui._spacer(right, 30 if not phone else 8)
	var prog = ui.progression
	var name_line = ui._add_label(right, "%s  -  LEVEL %d" % [str(db.champions.get(champ, {}).get("name", "")).to_upper(), prog.level(champ)], 20)
	name_line.name = "XpLevel"
	UITheme.heading(name_line, 20 if not phone else 16, Color.WHITE, 2, 800)
	name_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var into = prog.xp_progress(champ)
	var count = ui._add_label(right, ("%d / %d" % [int(into[0]), int(into[1])]) if int(into[1]) > 0 else "MAX LEVEL", 22)
	count.name = "XpCount"
	UITheme.heading(count, 22 if not phone else 17, UITheme.GOLD_BRIGHT, 1, 700)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var now_xp = int(prog.record(champ)["xp"])
	var totals = []
	for lvl in range(1, int(prog.max_level(champ)) + 1):
		totals.append(int(prog.total_xp_for_level(champ, lvl)))
	var animate = page.is_inside_tree() and ui.effects_level() != "off"
	var bar = RewardFeel.XpFill.new()
	bar.sound = ui.sfx
	if db.champions.has(champ) and str(db.champions[champ].get("card", "")) != "":
		bar.level_sound = "champ_up:" + str(db.champions[champ]["card"])
	bar.setup(RewardFeel.xp_segments(now_xp - gained, now_xp, totals), gained, animate)
	bar.custom_minimum_size = Vector2(0, 46)
	right.add_child(bar)
	var levels = result.get("levels", [])
	if not levels.is_empty():
		var up = ui._add_label(right, "LEVEL %d REACHED" % int(levels[-1]) if levels.size() == 1 else "LEVELS %d TO %d REACHED" % [int(levels[0]), int(levels[-1])], 16)
		up.name = "XpLevelsReached"
		UITheme.heading(up, 16, UITheme.GOLD_BRIGHT, 2, 700)
		up.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var partner = result.get("partner", {})
	if typeof(partner) == TYPE_DICTIONARY and db.champions.has(str(partner.get("champion", ""))):
		var pl = ui._add_label(right, "%s also earned %d XP" % [db.champions[partner["champion"]]["name"], int(partner.get("xp", 0))], 14, UITheme.DIM)
		pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# CONTINUE, bottom centre
	var foot = CenterContainer.new()
	foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	foot.offset_top = -100 if not phone else -78
	foot.offset_bottom = -24 if not phone else -12
	page.add_child(foot)
	var go = UITheme.primary(ui._add_button(foot, "Continue", on_continue))
	go.name = "XpContinue"
	go.set_meta("back", true)   # the back gesture moves on too
	go.custom_minimum_size = Vector2(240, 56) if not phone else Vector2(220, 56)
	ui.render_count += 1
	return page

# A warm dark veil over the painting with two soft shafts of light, so the page reads as its own moment.
class Shade extends Control:
	func _ready():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw():
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.06, 0.045, 0.03, 0.86))
		for k in [[0.16, 0.10], [0.62, 0.08]]:
			var x = size.x * k[0]
			var w = size.x * 0.12
			draw_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + w, 0), Vector2(x + w * 1.8, size.y), Vector2(x + w * 0.8, size.y)]),
				PackedColorArray([Color(1.0, 0.85, 0.55, k[1]), Color(1.0, 0.85, 0.55, k[1]), Color(1.0, 0.85, 0.55, 0.0), Color(1.0, 0.85, 0.55, 0.0)]))

# A gold rule beside the big number, ending in a point (flip: pointing the other way).
class Rule extends Control:
	var flip = false
	func setup(right_side: bool) -> Control:
		flip = right_side
		custom_minimum_size = Vector2(90, 20)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		return self
	func _draw():
		var y = size.y / 2
		var gold = Color("#c99a4e")
		var a = Vector2(0, y)
		var b = Vector2(size.x, y)
		draw_line(a, b, gold, 2.0, true)
		var tip = a if not flip else b
		var d = 1.0 if not flip else -1.0
		draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(10 * d, -4), tip + Vector2(18 * d, 0), tip + Vector2(10 * d, 4)]), gold)

# The champion's picture in a round gold-rimmed frame.
class Portrait extends Control:
	const CardWidget = preload("res://src/ui/card_widget.gd")
	var art_file = ""
	func _ready():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw():
		var c = size / 2
		var r = min(size.x, size.y) / 2 - 4
		draw_circle(c, r + 4, Color("#2a1d0d"))
		draw_circle(c, r, Color("#14100c"))
		var tex = CardWidget.texture_for(self, art_file, int(r * 2))
		if tex != null:
			var ts = tex.get_size()
			var side = min(ts.x, ts.y * 0.8)
			var src = Rect2(Vector2((ts.x - side) / 2, ts.y * 0.08), Vector2(side, side))
			var pts = PackedVector2Array()
			var uvs = PackedVector2Array()
			for i in range(48):
				var a = TAU * i / 48.0
				var p = c + Vector2(cos(a), sin(a)) * r
				pts.append(p)
				var k = (p - (c - Vector2(r, r))) / (2 * r)
				uvs.append((src.position + k * src.size) / ts)
			draw_colored_polygon(pts, Color.WHITE, uvs, tex)
		draw_arc(c, r, 0, TAU, 64, Color("#c99a4e"), 3.0, true)
		draw_arc(c, r + 3, 0, TAU, 64, Color(1.0, 0.9, 0.7, 0.35), 1.0, true)
