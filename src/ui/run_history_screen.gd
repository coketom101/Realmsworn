extends RefCounted
# Run history (Battles > Runs): your finished and abandoned adventure runs, newest first, with filters for champion
# and result, totals for what is shown, and each run's recap (battles, best plays, powers, relics) one tap away.
# The rules live in src/progression/run_history.gd and src/progression/run_recap.gd.
const UITheme = preload("res://src/ui/ui_theme.gd")
const RelicForge = preload("res://src/progression/relic_forge.gd")
const RunRecords = preload("res://src/progression/run_records.gd")
const RunHistory = preload("res://src/progression/run_history.gd")
const StoryPage = preload("res://src/ui/story_page.gd")
const ShareWin = preload("res://src/ui/share_win.gd")
const VictoryPicture = preload("res://src/ui/victory_picture.gd")
const RunCodePanel = preload("res://src/ui/run_code_panel.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")

const RESULTS = [["", "All runs"], ["won", "Won"], ["lost", "Lost"], ["abandoned", "Abandoned"]]

var ui
var champion = ""
var result = ""
var open_time = -1      # the run whose recap is open (by its time stamp)
var confirm_clear = false
var shown = []          # the runs the last render listed (tests read it)

func _init(main_ui):
	ui = main_ui

func show(page):
	var h = ui.run_history
	var bar = PanelContainer.new()
	page.add_child(bar)
	var row = HFlowContainer.new()   # wraps onto a second line when the room beside a hub's section list is narrow
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 6)
	bar.add_child(row)
	var cp = OptionButton.new()
	cp.add_theme_font_override("font", ThemeDB.fallback_font)
	cp.custom_minimum_size = Vector2(220 if not (UITheme.upright and UITheme.phone_pages) else 150, 34)
	cp.fit_to_longest_item = false
	cp.add_item("All champions")
	var seen = h.champions_seen()
	for i in range(seen.size()):
		cp.add_item(seen[i][1])
		if seen[i][0] == champion:
			cp.select(i + 1)
	cp.item_selected.connect(func(i): champion = "" if i == 0 else seen[i - 1][0]; refresh())
	row.add_child(cp)
	for r in RESULTS:
		var b = ui._add_button(row, r[1], set_result.bind(r[0]))
		b.add_theme_font_override("font", ThemeDB.fallback_font)
		b.add_theme_font_size_override("font_size", 12)
		UITheme.chip(b, result == r[0])
		b.custom_minimum_size = Vector2(0, 28)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var spacer = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	if UITheme.upright and UITheme.phone_pages:
		# 600 wide (UI pass 34): the totals and Clear take a line of their own under the filters, where the flow
		# left "Abandoned" and "Clear" alone on two more lines
		row.remove_child(spacer)
		spacer.free()
		var box = VBoxContainer.new()
		box.add_theme_constant_override("separation", 6)
		bar.remove_child(row)
		bar.add_child(box)
		box.add_child(row)
		row = HBoxContainer.new()
		row.name = "RunTotals"
		row.add_theme_constant_override("separation", 8)
		box.add_child(row)
	shown = h.filtered(champion, result)
	var st = RunHistory.stats(shown)
	var summary = "%d run%s" % [st["runs"], "" if st["runs"] == 1 else "s"]
	if st["won"] + st["lost"] > 0:
		summary += "  -  %d won, %d lost" % [st["won"], st["lost"]]
	if st["best_hit"] > 0:
		summary += "  -  best hit %d" % st["best_hit"]
	var sum_l = ui._add_label(row, summary, 13, UITheme.DIM)
	sum_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if row.name == "RunTotals":
		sum_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not h.runs.is_empty():
		var cb = ui._add_button(row, "Sure? Clear all" if confirm_clear else "Clear", clear)
		UITheme.chip(cb, false)   # (a small chip like the filters: a full button sat alone on its own line, UI pass 54)
		cb.custom_minimum_size = Vector2(0, 28)
		cb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		cb.add_theme_font_override("font", ThemeDB.fallback_font)
		cb.add_theme_font_size_override("font_size", 12)
		if confirm_clear:
			cb.add_theme_color_override("font_color", UITheme.BAD)
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	var list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	if h.runs.is_empty():
		ui._add_label(list, "No adventure runs yet. Every finished or abandoned run shows here with its best plays, the powers you picked and each battle.", 15, UITheme.DIM)
	elif shown.is_empty():
		ui._add_label(list, "No runs match these filters.", 15, UITheme.DIM)
	for r in shown:
		_row(list, r)

# "just now", "5 min ago", "3 h ago", or the date.
static func when(t):
	if t <= 0:
		return ""
	var ago = int(Time.get_unix_time_from_system()) - t
	if ago < 60:
		return "just now"
	if ago < 3600:
		return "%d min ago" % (ago / 60)
	if ago < 86400:
		return "%d h ago" % (ago / 3600)
	var d = Time.get_date_dict_from_unix_time(t)
	return "%04d-%02d-%02d" % [d["year"], d["month"], d["day"]]

static func status_text(r):
	match str(r.get("status", "")):
		"won":
			return "VICTORY"
		"lost":
			return "DEFEAT"
	return "ABANDONED"

func _row(list, r):
	var s = str(r.get("status", ""))
	var edge = UITheme.GOOD if s == "won" else (UITheme.BAD if s == "lost" else UITheme.LINE_BRIGHT)
	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.box(Color(0.03, 0.05, 0.14, 0.95), Color(edge, 0.55), 1, 8))
	list.add_child(panel)
	# the adventure's picture fades in behind the right of the row (UI pass 31: forty rows of the same dark box)
	var art_file = ArtFolder.find("adventures", str(r.get("adventure", "")))
	if art_file != "":
		var back = RowArt.new()
		back.name = "RunRowArt"
		back.art_file = art_file
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		back.show_behind_parent = false
		panel.add_child(back)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)   # (a PanelContainer lays every child over its whole inside: the picture first, the words over it)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	row.add_child(_champ_art(str(r.get("champion_card", ""))))
	if _partner(r) != "":   # two champions went together
		row.add_child(_champ_art(str(ui.db.champions[_partner(r)]["card"])))
	var col = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 2)
	row.add_child(col)
	var title = ui._add_label(col, "%s  -  %s" % [str(r.get("adventure_name", "Adventure")), _who(r, str(r.get("champion_name", "")))], 15)
	UITheme.heading(title, 15, UITheme.TEXT, 1, 700)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # two lines when the row beside the section list is narrow
	var tot = r.get("totals", {})
	var facts = ["%d battle%s won" % [int(r.get("stats", {}).get("wins", 0)), "" if int(r.get("stats", {}).get("wins", 0)) == 1 else "s"],
		"%d Nexus damage dealt" % int(tot.get("dealt", 0)), "%d power%s" % [r.get("powers", []).size(), "" if r.get("powers", []).size() == 1 else "s"]]
	if int(r.get("heat", 0)) > 0:
		facts.append("heat %d" % int(r["heat"]))
	if typeof(r.get("power")) == TYPE_ARRAY and not r["power"].is_empty():
		facts.append("%s power" % " / ".join(PackedStringArray(r["power"])))   # the power dial setting(s) its battles used
	if int(r.get("seconds", 0)) > 0:   # play time (src/progression/run_records.gd)
		facts.append("time %s" % RunRecords.clock(int(r["seconds"])))
	facts.append(when(int(r.get("time", 0))))
	var f = ui._add_label(col, "  -  ".join(PackedStringArray(facts.filter(func(x): return x != ""))), 12, UITheme.DIM)
	f.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # two lines when the row beside the section list is narrow
	var badge = ui._add_label(row, status_text(r), 16)
	UITheme.heading(badge, 16, UITheme.GOOD if s == "won" else (UITheme.BAD if s == "lost" else UITheme.GOLD), 3, 700)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.custom_minimum_size.x = 120
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var is_open = int(r.get("time", 0)) == open_time
	var b = ui._add_button(row, "Hide" if is_open else "Recap", toggle.bind(int(r.get("time", 0))))
	UITheme.pick(b)
	b.custom_minimum_size = Vector2(100, 38)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if is_open:
		_recap(v, r)

# The open recap: best plays and every battle on one side, the powers and relics as pictures on the other (UI pass 31:
# four plain lists of names), stacked on a narrow page. Runs from 2026-12-22 on open with their story (story_page.gd),
# which takes the place of the best plays.
func _recap(v, r):
	var told = typeof(r.get("story")) == TYPE_ARRAY and not r["story"].is_empty()
	if told:
		var name = UITheme.heading(ui._add_label(v, "%s %s" % [_who(r, StoryPage.RunStory.first_name(str(r.get("champion_name", "")))), str(r.get("epithet", ""))], 18), 18, UITheme.GOLD, 1, 700)
		name.name = "RunEpithet"
		StoryPage.build(ui, v, r)
	var wide = not UITheme.phone_pages and ui.menus.page_w() >= RECAP_TWO_COLUMNS
	var cols = HBoxContainer.new() if wide else VBoxContainer.new()
	cols.name = "RunRecap"
	cols.add_theme_constant_override("separation", 24 if wide else 10)
	v.add_child(cols)
	var left = VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.2
	left.add_theme_constant_override("separation", 6)
	cols.add_child(left)
	var right = left
	if wide:
		right = VBoxContainer.new()
		right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		right.add_theme_constant_override("separation", 6)
		cols.add_child(right)
	var plays = r.get("highlights", [])
	if not plays.is_empty() and not told:
		UITheme.caption(ui._add_label(left, "BEST PLAYS", 12))
		for h in plays:
			var line = RichTextLabel.new()
			line.bbcode_enabled = true
			line.fit_content = true
			line.scroll_active = false
			line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			line.mouse_filter = Control.MOUSE_FILTER_IGNORE
			line.add_theme_font_size_override("normal_font_size", UITheme.fs(13))
			line.add_theme_font_size_override("bold_font_size", UITheme.fs(13))
			line.text = "[color=#%s][b]%s[/b][/color]  %s" % [UITheme.GOLD.to_html(false), str(h.get("title", "")).capitalize(), str(h.get("text", ""))]
			left.add_child(line)
	var battles = r.get("battles", [])
	if not battles.is_empty():
		UITheme.caption(ui._add_label(left, "BATTLES", 12))
		for b in battles:
			_battle_line(left, b)
	var pieces = [["POWERS", r.get("powers", []).map(func(p): return [str(p.get("id", "")), str(p.get("name", p.get("id", ""))), "powers"])],
		["RELICS", r.get("relics", []).map(func(id): return [str(id), RelicForge.shown_name(ui.db, str(id)), "relics"])]]
	for sec in pieces:
		if sec[1].is_empty():
			continue
		UITheme.caption(ui._add_label(right, sec[0], 12))
		var flow = HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 8)
		flow.add_theme_constant_override("v_separation", 8)
		right.add_child(flow)
		for e in sec[1]:
			_piece(flow, e[0], e[1], e[2])
	if VictoryPicture.can_show(r):   # a picture of the win to keep or send (share_win.gd)
		var show = ui._add_button(v, "Share this win", func(): ShareWin.open(ui, r))
		show.name = "RunShareWin"
		show.custom_minimum_size = Vector2(200, 56 if UITheme.phone_pages else 42)
		show.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		show.tooltip_text = "Save or send a picture of your champion, your best hit and your deck."
	if str(r.get("code", "")) != "":   # play it again, or send it to a friend (src/adventure/run_code.gd)
		RunCodePanel.code_row(ui, v, r["code"])

const RECAP_TWO_COLUMNS = 760.0   # the page width from which the recap sits in two columns
const PIECE_ICON = 40

# One battle of a recap: a WON/LOST tag, its name and its numbers.
func _battle_line(parent, b):
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	var won = b.get("won", false)
	var tag = ui._add_label(row, "WON" if won else "LOST", 11)
	UITheme.heading(tag, 11, UITheme.GOOD if won else UITheme.BAD, 2, 700)
	tag.custom_minimum_size.x = 44
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var nm = ui._add_label(row, str(b.get("name", "")), 13, UITheme.TEXT)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var nums = ui._add_label(row, "%d rounds  -  %d dealt  -  %d taken" % [int(b.get("rounds", 0)), int(b.get("dealt", 0)), int(b.get("taken", 0))], 12, UITheme.DIM)
	nums.size_flags_vertical = Control.SIZE_SHRINK_CENTER

# A power or relic of a recap: its picture and name on a small plate (hover or hold shows its words).
func _piece(flow, id, name, kind):
	var plate = PanelContainer.new()
	plate.add_theme_stylebox_override("panel", UITheme.box(Color(0.05, 0.07, 0.16, 0.9), Color(UITheme.GOLD, 0.22), 1, 6))
	plate.set_meta("ref_source", id)
	plate.tooltip_text = name + ": " + str((ui.db.relics if kind == "relics" else ui.db.powers).get(id, {}).get("text", ""))
	flow.add_child(plate)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	plate.add_child(row)
	var tex = ui.CardWidget.card_texture(ArtFolder.find(kind, id), PIECE_ICON, false)
	if tex != null:
		var icon = TextureRect.new()
		icon.texture = tex
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(PIECE_ICON, PIECE_ICON)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(icon)
	var l = ui._add_label(row, name, 13, UITheme.TEXT)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _champ_art(card_id):
	var box = Control.new()
	box.custom_minimum_size = Vector2(64, 64)
	box.clip_contents = true
	if not ui.db.cards.has(card_id):
		var c = ColorRect.new()
		c.color = Color(0.08, 0.08, 0.14)
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		box.add_child(c)
		return box
	var art = ui.CardWidget.new()
	var info = ui._card_info(card_id)
	info["art_only"] = true
	art.setup(info)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.add_child(art)
	return box

# ---------- actions ----------
func refresh():
	ui.menus.show_battles()

func set_result(r):
	result = r
	refresh()

func toggle(t):
	open_time = -1 if open_time == t else t
	refresh()

func clear():
	if not confirm_clear:
		confirm_clear = true
		refresh()
		return
	confirm_clear = false
	ui.run_history.clear()
	refresh()

# An adventure picture over the right part of a run's row (the top band only, the height of the row's first line
# when its recap is open), fading in from the row's own colour on the left.
class RowArt extends Control:
	const CardWidget = preload("res://src/ui/card_widget.gd")
	const BAND = 64.0    # the height of a closed row's inside
	const SHARE = 0.55   # how much of the row's width it covers
	var art_file = ""
	var _tex = null      # held here, so the shared picture cache can't drop it while the row draws it

	func _draw():
		if _tex == null:
			_tex = CardWidget.card_texture(art_file, 480, false)
		if _tex == null:
			return
		var w = size.x * SHARE
		var r = Rect2(Vector2(size.x - w, 0), Vector2(w, min(size.y, BAND)))
		var ts = _tex.get_size()
		var h = ts.x * r.size.y / max(1.0, r.size.x)
		var src = Rect2(Vector2(0, (ts.y - min(h, ts.y)) * 0.45), Vector2(ts.x, min(h, ts.y)))
		draw_texture_rect_region(_tex, r, src, Color(1, 1, 1, 0.34))
		var bg = Color(0.03, 0.05, 0.14, 1.0)
		var clear = Color(bg, 0.0)
		var fade = Rect2(r.position, Vector2(r.size.x * 0.7, r.size.y))
		draw_polygon(PackedVector2Array([fade.position, Vector2(fade.end.x, fade.position.y), fade.end, Vector2(fade.position.x, fade.end.y)]),
			PackedColorArray([bg, clear, clear, bg]))

# The second champion of a pair's run ("" on every other, and when its pack is gone).
func _partner(r) -> String:
	var cid = str(r.get("partner", ""))
	return cid if ui.db.champions.has(cid) else ""

func _who(r, name: String) -> String:
	if _partner(r) == "":
		return name
	return "%s & %s" % [name.get_slice(",", 0), StoryPage.RunStory.first_name(str(ui.db.champions[_partner(r)]["name"]))]
