extends RefCounted
# The end of a run (one page; Thomas, 2.6 playtest: "remove the old one" of two victory pages): the run told as a story
# (2026-12-22, src/progression/run_story.gd, drawn by src/ui/story_page.gd) and beside it what it paid: the verdict, the
# experience with its bar, the rewards, and the ways on. The older summary page (AdventureScreens.show_end) is left for
# runs that pay no XP and fought no battle, the guided tutorial and saves already past this page (run.state "xp_seen").
const UITheme = preload("res://src/ui/ui_theme.gd")
const RewardFeel = preload("res://src/ui/reward_feel.gd")
const RunRecap = preload("res://src/progression/run_recap.gd")
const ShareWin = preload("res://src/ui/share_win.gd")
const RunCodePanel = preload("res://src/ui/run_code_panel.gd")
const RunStory = preload("res://src/progression/run_story.gd")
const StoryPage = preload("res://src/ui/story_page.gd")
const StatIcon = preload("res://src/ui/stat_icon.gd")
const RelicForge = preload("res://src/progression/relic_forge.gd")
const ForgeArt = preload("res://src/ui/forge_art.gd")
const ArtTile = preload("res://src/ui/art_tile.gd")
const Faces = preload("res://src/ui/drama/faces.gd")
const PairRun = preload("res://src/adventure/pair_run.gd")
const PairSynergy = preload("res://src/content/pair_synergy.gd")
const Stage = preload("res://src/ui/champion_stage.gd")
const GoldWord = preload("res://src/ui/gold_word.gd")
const ResultScreen = preload("res://src/ui/result_screen.gd")
const RegionIcon = preload("res://src/ui/region_icon.gd")

# True when a finished run ends on this page: it paid champion XP or fought a battle worth telling.
static func wanted(run) -> bool:
	if run == null or not (str(run.state.get("status", "")) in ["won", "lost"]):
		return false
	if run.state.get("xp_seen", false) or run.state.has("guided"):
		return false
	var result = run.state.get("result", {})
	return typeof(result) == TYPE_DICTIONARY and str(run.state.get("champion_id", "")) != "" and \
		(int(result.get("xp", 0)) > 0 or not RunRecap.battles(run.state).is_empty())

# What paid the XP, as [[label, xp]]: the battles won, finishing the adventure and the run's bonuses (curses,
# prestige, faster economies). The parts always add up to the total.
static func parts(run, adventure: Dictionary) -> Array:
	var total = int(run.state.get("result", {}).get("shared_xp", run.state.get("result", {}).get("xp", 0)))   # (two champions share it)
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

# Builds the page on ui.screen_root: the run's last page (its story, 2026-12-22). Beside the story stands what the run
# paid: the verdict with the name the run earned, the experience and the rewards; below, the ways on (Main menu, Play
# again, Start a new adventure). Upright phones stack them in one page that scrolls, rewards between road and deck.
static func show(ui):
	var run = ui.run
	var db = ui.db
	var champ = str(run.state.get("champion_id", ""))
	var champs = PairRun.champions(run.state) if PairRun.on(run.state) else [champ]
	var won = str(run.state.get("status", "")) == "won"
	var result = run.state.get("result", {})
	ui._clear_screen()
	var phone = UITheme.phone_pages
	var upright = phone and UITheme.upright
	var page = Control.new()
	page.name = "XpResults"
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.screen_root.add_child(page)
	var foot_h = 78 if not phone else (66 if not upright else 132)
	var side = VBoxContainer.new()   # the verdict, the experience and the rewards
	side.name = "XpColumn"
	side.add_theme_constant_override("separation", 8 if not phone else 5)
	var tale = VBoxContainer.new()   # the story
	tale.name = "StoryColumn"
	tale.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tale.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tale.add_theme_constant_override("separation", 8)
	var scroll = ScrollContainer.new()
	scroll.name = "StoryScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var inside = MarginContainer.new()   # keeps the story clear of the scroll bar
	inside.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inside.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inside.add_theme_constant_override("margin_right", 0 if not phone else 8)
	scroll.add_child(inside)
	if not upright:
		_picture(ui, page, champs, won)
	else:   # the painting at the top of the page: it goes up with the words
		var top = Control.new()
		top.name = "XpPortrait"
		top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		page.add_child(top)
		top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		top.offset_left = -ui.edge_margins[0]
		top.offset_right = ui.edge_margins[2]
		for i in range(champs.size() - 1, -1, -1):   # (two share the width and melt into each other, the first in front)
			var face = Stage.Figure.new()
			face.upright = true
			face.paired = champs.size() > 1
			face.art_file = _art(db, champs[i])
			face.self_modulate = Color.WHITE if won else ResultScreen.LOSS_TONE
			top.add_child(face)
			face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			if champs.size() > 1:
				face.anchor_left = 0.0 if i == 0 else 0.42
				face.anchor_right = 0.58 if i == 0 else 1.0
		var hang = func(v):
			top.offset_top = -ui.edge_margins[1] - v
			top.offset_bottom = face_room(ui.size.y, true) + 170 - v
		hang.call(0.0)
		scroll.get_v_scroll_bar().value_changed.connect(hang)
	var body = scroll
	if upright:
		var all = VBoxContainer.new()
		all.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		all.add_theme_constant_override("separation", 12)
		inside.add_child(all)
		all.add_child(side)
		all.add_child(tale)
		side.add_theme_constant_override("separation", 10)
	else:
		body = HBoxContainer.new()
		body.add_theme_constant_override("separation", 22 if not phone else 16)
		side.custom_minimum_size.x = SIDE_W
		body.add_child(side)
		body.add_child(scroll)
		inside.add_child(tale)
	body.name = "XpColumns"
	body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	body.offset_left = 10 if not phone else 4
	body.offset_right = -10 if not phone else -4
	body.offset_top = 8 if not phone else 2
	body.offset_bottom = -foot_h - 10
	page.add_child(body)
	var animate = page.is_inside_tree() and ui.effects_level() != "off"
	_verdict(ui, side, champs, won)
	var paid = side
	var tiles = currency_tiles(result.get("currencies", {}))
	# a low page, two champions, or a third row of what was paid: it all goes up and down under the verdict
	if not upright and (phone or champs.size() > 1 or tiles.size() > 6):
		var up_down = ScrollContainer.new()
		up_down.name = "XpRewards"
		up_down.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		up_down.size_flags_vertical = Control.SIZE_EXPAND_FILL
		side.add_child(up_down)
		paid = VBoxContainer.new()
		paid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		paid.add_theme_constant_override("separation", 5)
		up_down.add_child(paid)
	if champs.size() > 1:
		_pair(ui, paid, result, animate)
	else:
		_experience(ui, paid, champ, result, animate)
	var lines = reward_lines(ui, run, won)
	if not tiles.is_empty():   # what the run paid as tiles, not a line of words
		_tile_row(ui, paid, tiles, true, not upright or tiles.size() > 5)   # more than five in one upright row would break their names
		lines = lines.filter(func(l): return l[0] != "REWARDS")
	if not lines.is_empty() and paid != side:
		_reward_rows(ui, paid, lines)
	elif not lines.is_empty() and not upright:
		var rewards = ScrollContainer.new()
		rewards.name = "XpRewards"
		rewards.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		rewards.size_flags_vertical = Control.SIZE_EXPAND_FILL
		rewards.custom_minimum_size.y = 60
		side.add_child(rewards)
		_reward_rows(ui, rewards, lines)
	StoryPage.build(ui, tale, {"story": RunStory.moments(run.state, db), "battles": RunStory.battles(run.state), "deck": RunStory.final_deck(run.state, db)}, animate)
	if not lines.is_empty() and upright:   # under the scenes and the road, before the deck's many cards
		var box = VBoxContainer.new()
		box.name = "XpRewards"
		_reward_rows(ui, box, lines)
		tale.add_child(box)
		var deck = tale.find_child("StoryDeck", false, false)
		if deck != null:
			tale.move_child(box, deck.get_index() - 1)
	_ways_on(ui, page, foot_h)
	ui.render_count += 1
	return page

const SIDE_W = 372.0

# How high the champion's face stands over the words, by the page's height (an upright phone: the painting's own room).
# (Two champions have a card each under the verdict, which needs some of it.)
static func face_room(h: float, upright := false, two := false) -> float:
	return 250.0 if upright else clampf((h - 460.0) * (0.6 if not two else 0.35), 84.0 if not two else 56.0, 210.0)

# The champion's painting behind the page, their face over the words' column (a run of two shows both).
static func _picture(ui, page, champs, won):
	var db = ui.db
	var champ = champs[0]
	var stage = Stage.new()
	stage.name = "XpStage"
	stage.colour = RegionIcon.colour(str(db.champions.get(champ, {}).get("region", ""))) if won else ResultScreen.LOSS_LIGHT
	stage.tone = Color.WHITE if won else ResultScreen.LOSS_TONE
	stage.moves = page.is_inside_tree() and ui.effects_level() != "off" and not UITheme.reduced_motion
	stage.whole = true
	stage.under = ui.backdrop
	stage.no_veil()
	page.add_child(stage)
	var m = ui.edge_margins
	stage.stand = [0.0, max(0.0, ui.size.x - m[0] - (SIDE_W + 40.0))]
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.offset_left = -m[0]   # to the window's own edges
	stage.offset_top = -m[1]
	stage.offset_right = m[2]
	stage.offset_bottom = m[3]
	if champs.size() > 1:
		stage.show_mate(_art(db, champs[1]))
	stage.show_picture(_art(db, champ))
	var shade = Shade.new()
	shade.words_w = m[0] + SIDE_W + 40.0
	shade.words_y = m[1] + face_room(ui.size.y, false, champs.size() > 1)
	stage.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

static func _art(db, champ) -> String:
	return db.art_file(db.champions[champ]["card"]) if db.champions.has(champ) else ""

# VICTORY or DEFEAT in metal under the champion's face, the name the run earned and the adventure.
static func _verdict(ui, side, champs, won):
	var run = ui.run
	var db = ui.db
	var phone = UITheme.phone_pages
	var upright = phone and UITheme.upright
	var room = Control.new()   # the faces' room
	room.name = "XpFace"
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	room.custom_minimum_size.y = face_room(ui.size.y, upright, champs.size() > 1)
	side.add_child(room)
	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	side.add_child(col)
	var verdict = GoldWord.new()
	verdict.name = "XpVerdict"
	var tones = ResultScreen.WIN_WORDS if won else ResultScreen.LOSS_WORDS
	verdict.setup("VICTORY" if won else "DEFEAT", SIDE_W if not upright else 540.0, 64 if not phone else (76 if upright else 56), tones[0], tones[1], upright)
	col.add_child(verdict)
	var earned = ui._add_label(col, "%s %s" % [RunStory.who(run.state, db), RunStory.epithet(run.state, db)], 18)
	earned.name = "StoryEpithet"
	UITheme.heading(earned, 18 if not phone else 16, Color.WHITE, 1, 600)
	earned.tooltip_text = "The name this run earned you"
	var adv = ui._add_label(col, str(run.adventure().get("name", "")).to_upper(), 12)
	UITheme.heading(adv, 12, UITheme.GOLD_BRIGHT, 2, 600)
	for l in [earned, adv]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if upright:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

# A champion's face in a frame of its own: glad of the win, or still smarting.
static func _portrait(db, champ, won, side, name) -> Control:
	var card = str(db.champions[champ]["card"]) if db.champions.has(champ) else ""
	var painted = str(Faces.files(card).get("happy" if won else "hurt", ""))
	var portrait = ArtTile.new()
	portrait.name = name
	portrait.face = painted == ""
	portrait.setup("", [], painted if painted != "" else (db.art_file(card) if card != "" else ""))
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait.custom_minimum_size = Vector2(side, side)
	portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return portrait

# Two champions on one adventure (src/adventure/pair_run.gd): a card each, with half the experience and its own level
# bar, and what each of them did on the road. The better of the two in anything has its number in gold.
const DEEDS = [["dmg", "damage", "damage", "Damage its strikes and abilities dealt"], ["kills", "kill", "kills", "Enemy units it defeated"],
	["levels", "level-up", "level-ups", "Times it levelled up in a battle"], ["ults", "Ultimate", "Ultimates", "Ultimates it unleashed or joined"]]

static func _pair(ui, side, result, animate):
	var run = ui.run
	var db = ui.db
	var phone = UITheme.phone_pages
	var champs = PairRun.champions(run.state)
	var deeds = PairRun.deeds(db, run.state)
	var got = [result, result.get("partner", {})]
	var share = ui._add_label(side, "%s XP, half each" % UITheme.amount(int(result.get("shared_xp", 0))), 14)
	share.name = "XpShared"
	if UITheme.upright and UITheme.phone_pages:
		share.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.heading(share, 14, UITheme.GOLD_BRIGHT, 1, 700)
	share.tooltip_text = "\n".join(PackedStringArray(parts(run, run.adventure()).map(func(p): return "%s +%d XP" % [p[0], int(p[1])])))
	share.mouse_filter = Control.MOUSE_FILTER_PASS
	for i in range(2):
		var champ = champs[i]
		var other = champs[1 - i]
		var card = PanelContainer.new()
		card.name = "XpHero%d" % i
		var pad = 9 if not phone else 6
		var box = UITheme.glass().margins(pad, pad)
		card.add_theme_stylebox_override("panel", box)
		side.add_child(card)
		var row = HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)
		row.add_child(_portrait(db, champ, str(run.state.get("status", "")) == "won", 78.0 if not phone else 66.0, "XpPortrait%d" % i))
		var col = VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", 3)
		row.add_child(col)
		var head = HBoxContainer.new()
		col.add_child(head)
		var nm = ui._add_label(head, PairSynergy.short_name(db, champ), 17)
		nm.name = "XpHeroName%d" % i
		UITheme.heading(nm, 17, Color.WHITE, 0, 700)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nm.clip_text = true
		var lvl = ui._add_label(head, "", 13)
		lvl.name = "XpLevel%d" % i
		UITheme.heading(lvl, 13, Color("#d9c7a6"), 1, 700)
		_level_bar(ui, col, champ, got[i], animate, lvl, 24 if not phone else 22, 0.9 * i)
		var row2 = HBoxContainer.new()
		row2.name = "XpDeeds%d" % i
		row2.add_theme_constant_override("separation", 10)
		col.add_child(row2)
		for d in DEEDS:
			var n = int(deeds[champ][d[0]])
			if n == 0 and int(deeds[other][d[0]]) == 0:
				continue   # nobody did this
			var best = n > int(deeds[other][d[0]])
			var one = HBoxContainer.new()
			one.add_theme_constant_override("separation", 4)
			one.tooltip_text = d[3]
			one.set_meta("tap_tip", true)
			one.mouse_filter = Control.MOUSE_FILTER_PASS
			row2.add_child(one)
			var num = ui._add_label(one, UITheme.amount(n), 15)
			num.name = "XpDeed_%s" % d[0]
			UITheme.heading(num, 15, UITheme.GOLD_BRIGHT if best else UITheme.TEXT, 0, 700)
			var said = ui._add_label(one, d[1] if n == 1 else d[2], 12, UITheme.GOLD if best else UITheme.DIM)
			said.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var thin = UITheme.ui_font(400, 0)
			if thin != null:
				said.add_theme_font_override("font", thin)

# The experience earned with what paid it, and the level bar filling through every level reached.
static func _experience(ui, side, champ, result, animate):
	var db = ui.db
	var phone = UITheme.phone_pages
	var gained = int(result.get("xp", 0))
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	side.add_child(row)
	var total = ui._add_label(row, str(gained), 30)
	total.name = "XpTotal"
	UITheme.heading(total, 30 if not phone else 26, UITheme.GOLD_BRIGHT, 1, 800)
	var cap = ui._add_label(row, "XP EARNED", 12)
	UITheme.heading(cap, 12, Color("#d9c7a6"), 2, 600)
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var name_line = ui._add_label(row, "", 15)
	name_line.name = "XpLevel"
	UITheme.heading(name_line, 15, Color.WHITE, 2, 800)
	name_line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sources = parts(ui.run, ui.run.adventure())
	row.tooltip_text = "\n".join(PackedStringArray(sources.map(func(p): return "%s +%d XP" % [p[0], int(p[1])])))
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	_level_bar(ui, side, champ, result, animate, name_line, 38 if not phone else 34)
	var partner = result.get("partner", {})
	if typeof(partner) == TYPE_DICTIONARY and db.champions.has(str(partner.get("champion", ""))):
		ui._add_label(side, "%s also earned %d XP" % [db.champions[partner["champion"]]["name"], int(partner.get("xp", 0))], 13, UITheme.DIM)

# The level bar of `champ`, filling through every level that `got` {xp, levels, mastery} reached, with its count under it.
# `name_line` counts the level along; the bar starts `wait` seconds later than usual.
static func _level_bar(ui, box, champ, got, animate, name_line, height, wait := 0.0):
	var db = ui.db
	var prog = ui.progression
	var gained = int(got.get("xp", 0))
	name_line.text = "LEVEL %d" % prog.level(champ)
	var into = prog.xp_progress(champ)
	var mastery = mastery_bar(prog, champ, gained)   # past the last level the bar fills Mastery ranks (UI pass 47)
	var count_text = ("%d / %d" % [int(into[0]), int(into[1])]) if int(into[1]) > 0 else "MAX LEVEL"
	if not mastery.is_empty():
		count_text = "MASTERY %d  -  %d / %d" % [int(mastery["rank"]), int(mastery["into"]), int(mastery["per"])]
	var now_xp = int(prog.record(champ)["xp"])
	var totals = []
	for lvl in range(1, int(prog.max_level(champ)) + 1):
		totals.append(int(prog.total_xp_for_level(champ, lvl)))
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
	bar.custom_minimum_size = Vector2(0, height)
	bar._start_delay += wait
	box.add_child(bar)
	var under = HBoxContainer.new()
	under.add_theme_constant_override("separation", 10)
	box.add_child(under)
	var count = ui._add_label(under, count_text, 13)
	count.name = "XpCount"
	UITheme.heading(count, 13, UITheme.GOLD_BRIGHT, 1, 700)
	count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var reached = []
	var levels = got.get("levels", [])
	if not levels.is_empty():
		var up = ui._add_label(under, "LEVEL %d REACHED" % int(levels[-1]) if levels.size() == 1 else "LEVELS %d TO %d REACHED" % [int(levels[0]), int(levels[-1])], 13)
		up.name = "XpLevelsReached"
		UITheme.heading(up, 13, UITheme.GOLD_BRIGHT, 1, 700)
		reached.append(up)
	var ranks = got.get("mastery", [])
	if not ranks.is_empty():
		var mr = ui._add_label(under, "MASTERY %d REACHED" % int(ranks[-1]) if ranks.size() == 1 else "MASTERY %d TO %d REACHED" % [int(ranks[0]), int(ranks[-1])], 13)
		mr.name = "XpMasteryReached"
		UITheme.heading(mr, 13, MASTERY_TONE, 1, 700)
		reached.append(mr)
	if animate and not bar._done:
		_follow_fill(ui, bar, name_line, reached, mastery.is_empty())

# What the run paid, one entry under another: its tag, then its words.
static func _reward_rows(ui, parent, lines: Array):
	var list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	parent.add_child(list)
	for l in lines:
		var plate = PanelContainer.new()
		plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var gold = moment(str(l[0]))   # an unlock is a moment: gold (UI pass 56)
		var box = UITheme.plate(Color(0.24, 0.18, 0.07, 0.92), Color(0.12, 0.085, 0.035, 0.92), Color(UITheme.GOLD, 0.5), UITheme.GOLD_BRIGHT, 6) if gold \
			else UITheme.plate(Color(0.10, 0.125, 0.25, 0.80), Color(0.055, 0.07, 0.155, 0.80), Color(l[2], 0.12), Color(l[2], 0.45), 6)
		plate.add_theme_stylebox_override("panel", box.margins(9, 5))
		if gold:
			plate.name = "XpMoment"
		list.add_child(plate)
		var row = HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		plate.add_child(row)
		var kind = tag_icon(str(l[0]))
		row.add_child(StatIcon.make(kind if kind != "" else "spark", 22, l[2]))
		var words = VBoxContainer.new()
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.add_theme_constant_override("separation", 0)
		row.add_child(words)
		var tag = ui._add_label(words, l[0], 11)
		UITheme.heading(tag, 11, l[2], 1, 800)
		var text = ui._add_label(words, l[1], 13, UITheme.GOLD_BRIGHT if gold else UITheme.TEXT)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

# The ways on, along the foot.
static func _ways_on(ui, page, foot_h):
	var run = ui.run
	var phone = UITheme.phone_pages
	var upright = phone and UITheme.upright
	var foot = HBoxContainer.new()
	foot.name = "XpButtons"
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override("separation", 14 if not phone else 10)
	foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	foot.offset_top = -foot_h
	foot.offset_bottom = -14 if not phone else -4
	page.add_child(foot)
	var h = 56
	var row_box = foot
	if upright:
		# the ways on in two rows: Start a new adventure across the bottom, Main menu and Play again above it
		var stack = VBoxContainer.new()
		stack.add_theme_constant_override("separation", 8)
		stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
		same.tooltip_text = "The same adventure with the same champion%s" % ("s" if PairRun.on(run.state) else "")
	var code = str(run.state.get("share_code", ""))
	if str(run.state.get("status", "")) == "won":   # a picture of it to keep or send, with the run's code (share_win.gd)
		var show = ui._add_button(row_box, "Share this win" if not upright else "Share win", func(): ShareWin.open_run(ui, run.state))
		show.name = "EndRunShare"
		show.custom_minimum_size = Vector2(200 if not phone else 170, h)
		show.tooltip_text = "Save or send a picture of your champion, your best hit and your deck."
	elif code != "":   # the run's shareable code (src/adventure/run_code.gd)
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

# Game feel round 7 (from the engagement thread): the level line counts up with the bar instead of showing the
# new level before the fill has reached it, each level crossed pops it, and the REACHED lines land once the bar
# is full (they waited on the page from the start).
const REACHED_POP = 0.32
static func _follow_fill(ui, bar, name_line, reached, levels_move):
	if levels_move:
		name_line.text = "LEVEL %d" % bar.level
		bar.on_level = func(lvl):
			if not is_instance_valid(name_line):
				return
			name_line.text = "LEVEL %d" % lvl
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

# The currencies a run paid as tiles: [[icon kind, amount, name]] in a fixed order, the rest after.
const FLOW_TILE_W = 114.0   # a sideways phone's tiles, three a row in the left column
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
		if RelicForge.MATERIALS.has(k):   # boss materials show their own picture (src/progression/relic_forge.gd)
			out.append(["relic", int(bundle[k]), RelicForge.MATERIALS[k]["name"], ForgeArt.piece(RelicForge.MATERIALS[k]["art"])])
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
		var tone = StatIcon.COLOURS.get(t[0], UITheme.GOLD)
		var sb = UITheme.plate(tone.darkened(0.72), Color(0.035, 0.045, 0.11), Color(tone, 0.35), Color(tone, 0.9), 8 if not small else 6)
		p.add_theme_stylebox_override("panel", sb.margins(8 if not small else 4, 8 if not small else 4))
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
		if t.size() > 3:
			var pic = TextureRect.new()
			pic.texture = load(t[3])
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.custom_minimum_size = Vector2.ONE * UITheme.fs(big + 6)
			top.add_child(pic)
		else:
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
	["DUO", "unit"], ["SECRET", "star"], ["MODE", "card"], ["ALMOST", "card"], ["GILDED", "star"],
	["BOUNTY", "star"], ["BOSS PRIZE", "star"], ["DARK", "moon"], ["THE DARK", "moon"], ["DAWN", "sun"], ["THE HEART", "sun"],
	["ECHO", "unit"], ["GRUDGE", "sword"], ["RIVAL", "sword"], ["QUICK", "reroll"], ["STONE", "stone"], ["SURPRISE", "spark"],
	["TEAM MOVES", "unit"], ["NEW ON", "card"], ["THE HUNT", "sword"], ["CLUES", "card"], ["HAUL", "sack"], ["CAUGHT", "bell"]]
static func tag_icon(tag: String) -> String:
	for t in TAG_ICONS:
		if tag.get_slice(", ", tag.get_slice_count(", ") - 1).begins_with(t[0]):   # ("GRASK, LEVEL 8")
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
	var got = {champ: result}
	if PairRun.on(run.state):   # two champions: what each one's levels gave, with its name on the line
		got[PairRun.champions(run.state)[1]] = result.get("partner", {})
	for who in got:
		var tag = "" if got.size() == 1 else "%s, " % PairSynergy.short_name(db, who).to_upper()
		for lvl in got[who].get("levels", []):
			var texts = []
			for e in ui.progression.rewards_at(who, int(lvl)):
				texts.append(str(e.get("text", "")))
			out.append(["%sLEVEL %d" % [tag, int(lvl)], ", ".join(PackedStringArray(texts)) if not texts.is_empty() else "Level up!", UITheme.GOLD_BRIGHT])
		for rank in got[who].get("mastery", []):   # past the last level (Progression MASTERY)
			out.append(["%sMASTERY %d" % [tag, int(rank)], ui.progression.mastery_text(int(rank)), MASTERY_TONE])
	for rid in run.state.get("relics_found", []):
		if db.relics.has(rid):
			out.append(["RELIC", "%s - %s" % [db.relics[rid]["name"], db.relics[rid]["text"]], Color("#d8a8ff")])
	var powers = RunRecap.power_names(run.state)
	if not powers.is_empty():   # the power dial setting(s) the run's battles were played on
		out.append(["POWER", " / ".join(PackedStringArray(powers)), UITheme.TEXT])
	if ui.get("adventure_ui") != null:
		out += ui.adventure_ui.result_lines(result, run.state, won).filter(func(l): return l[0] != "DUO")   # the page names the partner already
	for l in out:
		if l[0] in ["HAUL", "CAUGHT"]:   # what a heist was about comes first
			out.erase(l)
			out.push_front(l)
			break
	return out

# The dark under the words' column: clear over the champion's face, solid from the verdict down; the story's side is dim.
class Shade extends Control:
	const D = Color(0.012, 0.018, 0.06)
	var words_w = 420.0
	var words_y = 120.0
	func _init():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _band(r: Rect2, tl, tr, br, bl):
		draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
			PackedColorArray([Color(D, tl), Color(D, tr), Color(D, br), Color(D, bl)]))
	func _draw():
		var ys = [0.0, words_y - 40, words_y + 90, size.y]
		var words = [0.0, 0.0, 0.82, 0.94]
		var tale = [0.62, 0.62, 0.66, 0.74]
		for i in range(3):
			var h = ys[i + 1] - ys[i]
			_band(Rect2(0, ys[i], words_w - 90, h), words[i], words[i], words[i + 1], words[i + 1])
			_band(Rect2(words_w - 90, ys[i], 90, h), words[i], tale[i], tale[i + 1], words[i + 1])
			_band(Rect2(words_w, ys[i], size.x - words_w, h), tale[i], tale[i], tale[i + 1], tale[i + 1])
