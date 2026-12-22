extends RefCounted
# The experience screen at the end of a run (PoC layout, 2026-12-08, Thomas: "results = XP + bar + CONTINUE"): before
# the run's summary page, a quiet page of its own: the champion's round portrait on the left with the experience
# the run earned in big numbers and what paid it, the champion's name and level with the gold bar filling through
# every level reached on the right, and CONTINUE. Layout and flow follow the screenshots Thomas sent; the words,
# frame and drawing are our own. Since the 2.6 playtest it is the run's only end page (Thomas: two victory pages,
# "remove the old one"): what the run paid is listed under the bar and the run ends from its buttons. The old
# summary page (AdventureScreens.show_end) is left for runs that pay no XP (the guided tutorial) and for saves that
# had already moved past this page (run.state "xp_seen"); the run's numbers and best plays stay in Battles > Runs.
const UITheme = preload("res://src/ui/ui_theme.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const RewardFeel = preload("res://src/ui/reward_feel.gd")
const RunRecap = preload("res://src/progression/run_recap.gd")
const RunCodePanel = preload("res://src/ui/run_code_panel.gd")
const StatIcon = preload("res://src/ui/stat_icon.gd")

# True when a finished run ends on this page: it paid champion XP (and the old summary was not reached already).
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

# Builds the page on ui.screen_root: the run's last page, with the ways on (Main menu, Play again, Start a new
# adventure), like the summary page it replaced.
static func show(ui):
	var run = ui.run
	var db = ui.db
	var champ = str(run.state.get("champion_id", ""))
	var won = str(run.state.get("status", "")) == "won"
	var result = run.state.get("result", {})
	var gained = int(result.get("xp", 0))
	ui._clear_screen()
	var phone = UITheme.phone_pages
	var upright = phone and UITheme.upright   # 600 wide: the two columns stacked, the buttons in two rows
	var page = Control.new()
	page.name = "XpResults"
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.screen_root.add_child(page)
	var shade = Shade.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.add_child(shade)
	var cols = HBoxContainer.new() if not upright else VBoxContainer.new()
	cols.name = "XpColumns"
	cols.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cols.offset_left = 40 if not phone else 16
	cols.offset_right = -40 if not phone else -16
	cols.offset_top = 30 if not phone else 12
	cols.offset_bottom = -110 if not phone else (-84 if not upright else -146)
	cols.add_theme_constant_override("separation", 40 if not phone else (18 if not upright else 10))
	if upright:
		cols.alignment = BoxContainer.ALIGNMENT_CENTER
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
	var pd = 170.0 if not phone else (110.0 if not upright else 96.0)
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
	var mastery = mastery_bar(prog, champ, gained)   # past the last level the bar fills Mastery ranks (UI pass 47)
	var count_text = ("%d / %d" % [int(into[0]), int(into[1])]) if int(into[1]) > 0 else "MAX LEVEL"
	if not mastery.is_empty():
		count_text = "MASTERY %d  -  %d / %d" % [int(mastery["rank"]), int(mastery["into"]), int(mastery["per"])]
	var count = ui._add_label(right, count_text, 22)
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
	if mastery.is_empty():
		bar.setup(RewardFeel.xp_segments(now_xp - gained, now_xp, totals), gained, animate)
	else:
		bar.badge_offset = -1
		bar.up_word = "RANK UP!"
		bar.tint = MASTERY_TONE
		bar.setup(RewardFeel.xp_segments(mastery["before"], mastery["now"], mastery["totals"]), gained, animate)
	bar.custom_minimum_size = Vector2(0, 46)
	right.add_child(bar)
	var reached = []
	var levels = result.get("levels", [])
	if not levels.is_empty():
		var up = ui._add_label(right, "LEVEL %d REACHED" % int(levels[-1]) if levels.size() == 1 else "LEVELS %d TO %d REACHED" % [int(levels[0]), int(levels[-1])], 16)
		up.name = "XpLevelsReached"
		UITheme.heading(up, 16, UITheme.GOLD_BRIGHT, 2, 700)
		up.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		reached.append(up)
	var ranks = result.get("mastery", [])
	if not ranks.is_empty():
		var mr = ui._add_label(right, "MASTERY %d REACHED" % int(ranks[-1]) if ranks.size() == 1 else "MASTERY %d TO %d REACHED" % [int(ranks[0]), int(ranks[-1])], 16)
		mr.name = "XpMasteryReached"
		UITheme.heading(mr, 16, MASTERY_TONE, 2, 700)
		mr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		reached.append(mr)
	if animate and not bar._done:
		_follow_fill(ui, bar, name_line, reached, str(db.champions.get(champ, {}).get("name", "")).to_upper(), mastery.is_empty())
	var partner = result.get("partner", {})
	if typeof(partner) == TYPE_DICTIONARY and db.champions.has(str(partner.get("champion", ""))):
		var pl = ui._add_label(right, "%s also earned %d XP" % [db.champions[partner["champion"]]["name"], int(partner.get("xp", 0))], 14, UITheme.DIM)
		pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# what the run paid, in a list of its own that scrolls when long (2.6 playtest, Thomas: two victory pages at
	# the end, the new one and the old one; this page is now the only one, so the rewards moved here)
	var lines = reward_lines(ui, run, won)
	var tiles = currency_tiles(run.state.get("result", {}).get("currencies", {}))
	if not tiles.is_empty():   # (UI passes 42, 44, 45): what the run paid as big tiles, not a line of words
		if phone and not upright:   # sideways phones: under the XP in the left column, where there is room
			ui._spacer(left, 8)
			_tile_row(ui, left, tiles, true, true)
		else:
			ui._spacer(right, 10 if not upright else 4)
			_tile_row(ui, right, tiles, upright)
		lines = lines.filter(func(l): return l[0] != "REWARDS")
	if not lines.is_empty():
		ui._spacer(right, 10 if not phone else 2)
		var scroll = ScrollContainer.new()
		scroll.name = "XpRewards"
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.custom_minimum_size = Vector2(0, 170 if not phone else 110)
		scroll.custom_minimum_size.y = list_height(lines, ui.size, 2 if upright else (1 if phone else 0), (TILE_ROW if not upright else TILE_ROW_UPRIGHT) if not tiles.is_empty() and not (phone and not upright) else 0.0)
		right.add_child(scroll)
		# list_height is a guess from letter counts; once laid out, give back whatever still runs below the
		# columns, so the last rows never slide under the buttons (UX round 1: a sideways phone showed a cut line
		# of the unlock list between the buttons).
		cols.sort_children.connect(func(): _trim_list.call_deferred(cols, scroll))
		var list = VBoxContainer.new()
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_theme_constant_override("separation", 6 if not phone else 3)
		scroll.add_child(list)
		for l in lines:
			var row = HBoxContainer.new()
			row.add_theme_constant_override("separation", 12)
			var holder = row
			if moment(str(l[0])):   # an unlock is a moment: the row sits on a gold plate (UI pass 56)
				holder = PanelContainer.new()
				holder.name = "XpMoment"
				var mb = StyleBoxFlat.new()
				mb.bg_color = Color(0.16, 0.12, 0.04, 0.7)
				mb.border_color = Color(UITheme.GOLD, 0.7)
				mb.set_border_width_all(1)
				mb.set_corner_radius_all(6)
				mb.set_content_margin_all(5)
				holder.add_theme_stylebox_override("panel", mb)
				holder.add_child(row)
			list.add_child(holder)
			var tagbox = HBoxContainer.new()
			tagbox.add_theme_constant_override("separation", 6)
			tagbox.custom_minimum_size.x = 176 if not upright else 168
			tagbox.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			row.add_child(tagbox)
			var kind = tag_icon(str(l[0]))
			if kind != "":
				tagbox.add_child(StatIcon.make(kind, 15, l[2]))
			var tag = ui._add_label(tagbox, l[0], 12)
			UITheme.heading(tag, 12 if not upright else 11, l[2], 2 if not upright else 1, 800)
			var text = ui._add_label(row, l[1], 14, UITheme.GOLD_BRIGHT if moment(str(l[0])) else UITheme.TEXT)
			text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# the ways on, bottom centre: the same three the old summary page had
	var foot = HBoxContainer.new()
	foot.name = "XpButtons"
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override("separation", 14 if not phone else 10)
	foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	foot.offset_top = -100 if not phone else -78
	foot.offset_bottom = -24 if not phone else -12
	page.add_child(foot)
	var h = 56
	var row_box = foot
	if upright:
		# the ways on in two rows: Start a new adventure across the bottom, Main menu and Play again above it
		var stack = VBoxContainer.new()
		stack.add_theme_constant_override("separation", 8)
		stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		foot.offset_left = 16
		foot.offset_right = -16
		foot.offset_top = -138
		foot.add_child(stack)
		row_box = HBoxContainer.new()
		row_box.add_theme_constant_override("separation", 10)
		stack.add_child(row_box)
	var home = ui._add_button(row_box, "Main menu", ui.end_run)
	home.name = "EndRunMenu"
	home.custom_minimum_size = Vector2(190 if not phone else 160, h)
	if not ui.play_again_plan().is_empty():
		var same = ui._add_button(row_box, "Play again", ui.end_run_play_again)
		same.name = "EndRunPlayAgain"
		same.custom_minimum_size = Vector2(200 if not phone else 170, h)
		same.tooltip_text = "The same adventure with the same champion"
	var code = str(run.state.get("share_code", ""))
	if code != "":   # the run's shareable code (src/adventure/run_code.gd)
		var share = ui._add_button(row_box, "Copy run code" if not upright else "Copy code", func(): pass)
		share.name = "EndRunCopyCode"
		share.custom_minimum_size = Vector2(200 if not phone else 170, h)
		share.tooltip_text = "Copy %s: a friend who pastes it plays this same run." % code
		share.pressed.connect(func(): RunCodePanel.copy(ui, code, share))
	var go = UITheme.primary(ui._add_button(foot if not upright else row_box.get_parent(), "Start a new adventure", ui.end_run_to_adventures))
	go.name = "EndRunAdventures"
	go.set_meta("back", true)   # the back gesture moves on too
	go.custom_minimum_size = Vector2(300 if not phone else 260, h)
	if upright:
		for b in row_box.get_children() + [go]:
			b.custom_minimum_size.x = 0
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.render_count += 1
	return page

# Fits the reward list to the room the columns have (never below LIST_TRIM_MIN).
const LIST_TRIM_MIN = 60.0
static func _trim_list(cols: Control, scroll: Control):
	if not is_instance_valid(cols) or not is_instance_valid(scroll) or cols.size.y <= 0.0 or cols.get_parent() == null:
		return
	# the room the anchors give, not cols.size: a Control never shrinks below its minimum size, so a column that
	# asks for too much is as tall as it asks and cols.size alone never shows the overflow (UX round 4: a sideways
	# phone showed the NEXT line beside Start a new adventure)
	var room = cols.get_parent().size.y * (cols.anchor_bottom - cols.anchor_top) - cols.offset_top + cols.offset_bottom
	var content = scroll.get_child(0).get_combined_minimum_size().y if scroll.get_child_count() > 0 else 0.0
	var h = trimmed(scroll.custom_minimum_size.y, cols.get_combined_minimum_size().y, min(cols.size.y, room), content)
	if abs(h - scroll.custom_minimum_size.y) > 0.5:
		scroll.custom_minimum_size.y = h

# The list's new height when the columns want `want`, the anchors give `room` and the rows ask `content` (pure,
# tested): shorter by what runs into the buttons, and taller again, up to its rows, when room is left (a trim
# made while the rows were still unwrapped and tall left a gap under a one-row list).
static func trimmed(list_h: float, want: float, room: float, content: float) -> float:
	var over = want - room
	if abs(over) <= 0.5:
		return list_h
	var h = list_h - (ceil(over) if over > 0.0 else floor(over))
	return clamp(h, LIST_TRIM_MIN, max(LIST_TRIM_MIN, max(content, list_h)))

# Game feel round 7 (from the engagement thread): the level line counts up with the bar instead of showing the
# new level before the fill has reached it, each level crossed pops it, and the REACHED lines land once the bar
# is full (they waited on the page from the start).
const REACHED_POP = 0.32
static func _follow_fill(ui, bar, name_line, reached, champ_name, levels_move):
	if levels_move:
		name_line.text = "%s  -  LEVEL %d" % [champ_name, bar.level]
		bar.on_level = func(lvl):
			if not is_instance_valid(name_line):
				return
			name_line.text = "%s  -  LEVEL %d" % [champ_name, lvl]
			_pop(name_line, 1.18)
	for r in reached:
		r.modulate.a = 0.0
	bar.on_done = func():
		for r in reached:
			if not is_instance_valid(r):
				continue
			_pop(r, 1.6)
			r.create_tween().tween_property(r, "modulate:a", 1.0, REACHED_POP * 0.5)
		if not reached.is_empty() and ui != null and is_instance_valid(ui):
			ui.sfx("rise")

static func _pop(label, from):
	label.pivot_offset = label.size / 2.0
	label.scale = Vector2.ONE * from
	label.create_tween().tween_property(label, "scale", Vector2.ONE, REACHED_POP).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# The PC rewards list is as tall as its lines (UI pass 23: a fixed 170 px box cut the last line under a scroll bar
# while a third of the page below it stayed empty), up to the room the column has left under the bar.
# Numbers per layout: [PC, sideways phone, upright phone]. Upright stacks both columns above the list.
const LIST_ROW = [26.0, 27.0, 27.0]       # one line of 14 px text and its gap
const LIST_ABOVE = [360.0, 262.0, 560.0]  # what sits above the list (verdict, names, count, bar; upright: the XP column too)
const LIST_FRAME = [140.0, 96.0, 158.0]   # the page's top and bottom offsets (the buttons)
const LIST_MIN = [170.0, 110.0, 110.0]
const LIST_CHAR = 7.2                     # a rough width of one 14 px letter, to count wrapped lines
const MASTERY_TONE = Color("#c38bff")

# The Mastery bar past the last level: {rank, into, per, before, now, totals} for RewardFeel.xp_segments (level L of
# those totals is rank L - 1), or {} below the last level. Only the XP this run put past the cap moves it.
static func mastery_bar(prog, champ, gained) -> Dictionary:
	var mp = prog.mastery_progress(champ)
	if int(mp[1]) <= 0:
		return {}
	var per = int(mp[1])
	var rank = int(prog.mastery(champ))
	var now_m = rank * per + int(mp[0])
	var xp = int(prog.record(champ)["xp"])
	var cap = int(prog.total_xp_for_level(champ, prog.max_level(champ)))
	var past = clamp(xp - max(cap, xp - int(gained)), 0, int(gained))
	var totals = []
	for k in range(rank + 2):
		totals.append(k * per)
	return {"rank": rank, "into": int(mp[0]), "per": per, "before": max(0, now_m - past), "now": now_m, "totals": totals}

static func list_height(lines: Array, page: Vector2, k := 0, above := 0.0) -> float:
	if page.y <= 0.0 or page.x <= 0.0:
		return LIST_MIN[k]
	var text_w = [(page.x - 120.0) / 1.8 - 162.0, (page.x - 50.0) / 1.8 - 154.0, page.x - 240.0][k]
	var want = 0.0
	for l in lines:
		want += LIST_ROW[k] * max(1.0, ceil(str(l[1]).length() * LIST_CHAR / max(160.0, text_w)))
	var room = page.y - LIST_FRAME[k] - LIST_ABOVE[k] - above
	return clamp(want + (LIST_ROW[k] if k == 2 else 4.0), LIST_MIN[k], max(LIST_MIN[k], room))

# The currencies a run paid as tiles: [[icon kind, amount, name]] in a fixed order, the rest after.
const TILE_ROW = 92.0   # the tile row and its gap, taken from the list's room
const TILE_ROW_UPRIGHT = 84.0
const FLOW_TILE_W = 118.0   # a sideways phone's tiles, three a row in the left column
const TILE_KINDS = {"fragments": ["shard", "Fragments"], "wild_fragments": ["shard", "Wild fragments"],
	"star_crystals": ["star", "Star crystals"], "nova_crystals": ["spark", "Nova crystals"], "gemstones": ["gem", "Gemstones"],
	"stardust": ["star", "Stardust"], "pet_treats": ["heart", "Pet treats"], "free_level": ["level", "Free levels"]}

static func currency_tiles(bundle: Dictionary) -> Array:
	var out = []
	var keys = TILE_KINDS.keys().filter(func(k): return bundle.has(k))
	for k in bundle:
		if not TILE_KINDS.has(k) and typeof(bundle[k]) in [TYPE_INT, TYPE_FLOAT]:
			keys.append(k)
	for k in keys:
		if int(bundle[k]) <= 0:
			continue
		var kind = TILE_KINDS.get(k, ["coin", str(k).replace("_", " ").capitalize()])
		out.append([kind[0], int(bundle[k]), kind[1]])
	return out

static func _tile_row(ui, parent, tiles, small := false, flow := false):
	var row = HBoxContainer.new() if not flow else HFlowContainer.new()
	row.name = "XpRewardTiles"
	if flow:   # rows of three, centred
		row.alignment = FlowContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("h_separation", 6)
		row.add_theme_constant_override("v_separation", 6)
	row.add_theme_constant_override("separation", 10 if not small else 6)
	var big = 24 if not small else 18
	parent.add_child(row)
	for t in tiles:
		var p = PanelContainer.new()
		p.name = "XpRewardTile"
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL if not flow else Control.SIZE_FILL
		if flow:
			p.custom_minimum_size.x = FLOW_TILE_W
		var sb = StyleBoxFlat.new()
		sb.bg_color = Color(0.03, 0.03, 0.06, 0.72)
		sb.border_color = Color(StatIcon.COLOURS.get(t[0], UITheme.GOLD), 0.6)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(10)
		sb.set_content_margin_all(8 if not small else 4)
		p.add_theme_stylebox_override("panel", sb)
		p.tooltip_text = "%s %s" % [UITheme.amount(t[1]), t[2].to_lower()]
		row.add_child(p)
		var col = VBoxContainer.new()
		col.add_theme_constant_override("separation", 2)
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		p.add_child(col)
		var top = HBoxContainer.new()
		top.alignment = BoxContainer.ALIGNMENT_CENTER
		top.add_theme_constant_override("separation", 6)
		col.add_child(top)
		top.add_child(StatIcon.make(t[0], big))
		var n = ui._add_label(top, "+" + UITheme.amount(t[1]), big)
		UITheme.heading(n, big, UITheme.GOLD_BRIGHT, 1, 800)
		var cap = ui._add_label(col, t[2].to_upper(), 10 if not small else 9)
		UITheme.heading(cap, 10 if not small else 9, UITheme.DIM, 2 if not small else 1, 700)
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cap.autowrap_mode = TextServer.AUTOWRAP_OFF if not small else TextServer.AUTOWRAP_WORD_SMART

# A small icon for each kind of row on the results list ("" = none), matched on the tag's first word(s).
const TAG_ICONS = [["WEEKLY CACHE", "spark"], ["LEVEL", "level"], ["MASTERY", "star"], ["RELIC", "relic"],
	["REWARD SLOT", "relic"], ["REWARDS", "coin"], ["CONVERTED", "shard"], ["RECORDS", "sword"], ["SCORE", "sword"],
	["LEGEND", "star"], ["UNLOCKED", "lock"], ["NEXT", "level"], ["JOURNEY", "card"], ["WORLD", "gem"],
	["POWER", "power"], ["TREASURE", "item"], ["FIRST", "coin"], ["ASCENT", "level"], ["CURSES", "skill"],
	["DUO", "unit"], ["SECRET", "star"], ["MODE", "card"], ["ALMOST", "card"], ["GILDED", "star"]]
static func tag_icon(tag: String) -> String:
	for t in TAG_ICONS:
		if tag.begins_with(t[0]):
			return t[1]
	return ""

# Rows that are moments (a new unlock) get a gold plate.
static func moment(tag: String) -> bool:
	return tag.begins_with("UNLOCKED")

# [[tag, text, colour]] for what the run paid: level rewards, currencies, relics found, treasure, first wins,
# Journey legs and the rest (AdventureScreens.result_lines, the old summary page's list).
static func reward_lines(ui, run, won) -> Array:
	var out = []
	var db = ui.db
	var champ = str(run.state.get("champion_id", ""))
	var result = run.state.get("result", {})
	for lvl in result.get("levels", []):
		var texts = []
		for e in ui.progression.rewards_at(champ, int(lvl)):
			texts.append(str(e.get("text", "")))
		out.append(["LEVEL %d" % int(lvl), ", ".join(PackedStringArray(texts)) if not texts.is_empty() else "Level up!", UITheme.GOLD_BRIGHT])
	for rank in result.get("mastery", []):   # past the last level (Progression MASTERY)
		out.append(["MASTERY %d" % int(rank), ui.progression.mastery_text(int(rank)), MASTERY_TONE])
	for rid in run.state.get("relics_found", []):
		if db.relics.has(rid):
			out.append(["RELIC", "%s - %s" % [db.relics[rid]["name"], db.relics[rid]["text"]], Color("#d8a8ff")])
	var powers = RunRecap.power_names(run.state)
	if not powers.is_empty():   # the power dial setting(s) the run's battles were played on
		out.append(["POWER", " / ".join(PackedStringArray(powers)), UITheme.TEXT])
	if ui.get("adventure_ui") != null:
		out += ui.adventure_ui.result_lines(result, run.state, won).filter(func(l): return l[0] != "DUO")   # the page names the partner already
	return out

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
