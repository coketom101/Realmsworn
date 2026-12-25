extends RefCounted
# Game modes and the adventure champion choice: the modes list, high scores, adventure order, the champion cards,
# curses and the duo partner option. Split out of src/ui/menu_screens.gd (refactor, 2026-12-11); MenuScreens loads it
# on first use and forwards its public calls here. `host` is the MenuScreens, `ui` the running main.gd; MenuScreens'
# constants and inner classes are read as Host.<NAME>.
const Host = preload("res://src/ui/menu_screens.gd")

var ui
var host:
	get: return ui.menus

func _init(screens):
	ui = screens.ui

const MODE_ART_H = 170.0
const MODE_TILE_W = 430.0   # the narrowest a grid tile gets before the grid drops a column

# How many mode tiles a row holds on a page `w` wide (two or three).
static func mode_columns(w) -> int:
	return clamp(int(floor((w + 14.0) / (MODE_TILE_W + 14.0))), 2, 3)

func show_modes():
	host.ui.screen = "modes"
	var page = host._header("Game modes", true, host.show_champion_first)
	_run_notice(page)
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	# PC and sideways phones (UI pass 7): the modes are picture tiles in a grid, two or three a row, instead of a list
	# of wide rows that left half the page empty; upright phones keep one tile a row
	var up = host.upright_pages()   # 600 wide: the picture over the words
	var list
	if up:
		list = VBoxContainer.new()
		list.add_theme_constant_override("separation", 12)
	else:
		list = GridContainer.new()
		list.columns = mode_columns(host.ui._content_w())
		list.add_theme_constant_override("h_separation", 14)
		list.add_theme_constant_override("v_separation", 14)
	list.name = "ModeList"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	var now = host.ui.local_now()
	for id in host.ui.modes.order():
		var m = host.db().modes[id]
		var why = host.ui.modes.why_locked(id, now)
		var panel = PanelContainer.new()
		panel.name = "Mode_" + id.replace(":", "_")
		panel.add_theme_stylebox_override("panel", Host.UITheme.glass())
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_child(panel)
		var row = VBoxContainer.new()
		row.add_theme_constant_override("separation", 8 if up else 10)
		panel.add_child(row)
		var art = host.ui.CardWidget.new()
		art.name = "ModeArt"
		art.custom_minimum_size = Vector2(0, 150) if up else Vector2(0, MODE_ART_H if not Host.UITheme.phone_pages else 112.0)
		art.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		art.setup({"art_only": true, "id": id, "kind": Host.MODE_ART.get(m.get("kind", ""), "unit"), "art_file": host.mode_picture(m)})
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.dim = why != ""
		row.add_child(art)
		var col = VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 5)
		row.add_child(col)
		var title = Host.UITheme.heading(host.ui._add_label(col, m["name"].to_upper(), 24), 24 if not up else 20, Host.UITheme.GOLD, 4 if not up else 2, 700)
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title.custom_minimum_size.x = 1.0
		var meta = HFlowContainer.new()
		meta.add_theme_constant_override("separation", 14)
		col.add_child(meta)
		meta.add_child(Host.StarRow.make(int(m.get("difficulty", 2)), 5))
		var key = host.ui.modes.period_key(id, now)
		var tag = "New map every run"
		match m.get("seed", ""):
			"day":
				tag = "Today's map: " + key
			"week":
				tag = "This week's %s, new in %s" % ["Nightmare" if m.get("kind", "") == "nightmare_week" else "map", host._duration(host.ui.modes.seconds_left(id, now))]
			"month":
				tag = "This month's %s, new in %s" % ["ladder" if m.get("kind", "") == "ladder" else "trial", host._duration(host.ui.modes.seconds_left(id, now))]
		host.ui._add_label(meta, tag, 13, Host.UITheme.DIM)
		host.ui._add_label(col, m.get("description", ""), 14)
		# World adventures: the chapters in order, the checkpoints and the reward for finishing.
		if m.get("kind", "") == "world":
			var names = []
			for i in range(m.get("chapters", []).size()):
				var aid = m["chapters"][i]
				names.append("%d. %s" % [i + 1, host.db().adventures.get(aid, {}).get("name", aid)])
			host.ui._add_label(col, "Chapters:  " + "   ".join(PackedStringArray(names)), 13, Host.UITheme.GOLD_DIM)
			host.ui._add_label(col, "Checkpoints: %d   -   Nexus heals %d between chapters" % [int(m.get("checkpoints", 1)), int(m.get("chapter_heal", 10))], 13, Host.UITheme.DIM)
		# Champion Ladder: this month's rung, losses and next milestone, and the best month so far.
		if m.get("kind", "") == "ladder":
			var ls = Host.Ladder.state(host.ui.modes.record(id), key)
			host.ui._add_label(col, Host.Ladder.summary(m, ls), 13, Host.UITheme.GOLD_DIM).name = "LadderLine"
			var lb = host.ui.modes.record(id).get("ladder_best", {})
			if not lb.is_empty():
				host.ui._add_label(col, "Best month: rung %d with %d loss%s (%s)" % [int(lb.get("rung", 0)), int(lb.get("losses", 0)), "" if int(lb.get("losses", 0)) == 1 else "es", str(lb.get("key", ""))], 12, Host.UITheme.DIM)
		if m.get("kind", "") == "heist" and int(host.ui.modes.record(id).get("best_haul", 0)) > 0:
			host.ui._add_label(col, "Best haul: %d" % int(host.ui.modes.record(id)["best_haul"]), 13, Host.UITheme.GOLD_DIM).name = "HeistLine"
		# What this period's seed picked: the Nightmare, the enemy twist and the rule twists.
		if why == "" and m.get("seed", "") != "":
			var built = host.ui.modes.build(id, now, 1)
			var adv = built["adventure"]
			if m.get("kind", "") == "nightmare_week" and adv.has("source"):
				host.ui._add_label(col, "This week: " + adv["name"], 13, Host.UITheme.GOLD_DIM)
			for pw in built["opts"].get("enemy_powers", []):
				host.ui._add_label(col, "Enemies: " + str(host.db().ability_source(pw)["text"]), 13, Host.UITheme.DIM)
			for t in built["twists"]:
				host.ui._add_label(col, "%s: %s" % [t["name"], host.ui.modes.twist_text(t)], 13, Host.UITheme.DIM)
		var rec = host.ui.modes.record(id)
		var best = rec.get("best", {})
		if not best.is_empty():
			var line = "Best: "
			if m.get("kind", "") == "endless":
				line += "floor %d" % int(best.get("floor", 1))
			elif m.get("kind", "") == "world" and not best.get("won", false):
				line += "reached chapter %d" % int(best.get("floor", 1))
			else:
				line += ("won" if best.get("won", false) else "%d battles won" % int(best.get("battles", 0)))
			if host.db().champions.has(best.get("champion", "")):
				line += " with " + host.db().champions[best["champion"]]["name"]
			line += "   -   played %d time(s)" % int(rec.get("played", 0))
			host.ui._add_label(col, line, 12, Host.UITheme.GOLD_DIM)
		var scores = host.ui.modes.high_scores(id)
		if not scores.is_empty():
			var sline = "High score: %d" % int(scores[0]["score"])
			if m.get("seed", "") != "":
				var today = host.ui.modes.high_scores(id, key)
				sline += "   -   %s: %s" % ["Today" if m.get("seed", "") == "day" else "This period", str(int(today[0]["score"])) if not today.is_empty() else "not played yet"]
			host.ui._add_label(col, sline, 12, Host.UITheme.GOLD_DIM).name = "HighScoreLine"
		var push = Control.new()   # the buttons sit at the foot of every tile in a grid row
		push.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col.add_child(push)
		var foot = HFlowContainer.new()
		foot.add_theme_constant_override("h_separation", 14)
		foot.add_theme_constant_override("v_separation", 6)
		col.add_child(foot)
		if not scores.is_empty():
			host.ui._add_button(foot, "High scores", show_high_scores.bind(id)).name = "HighScores"
		if why == "":
			Host.UITheme.pick(host.ui._add_button(foot, "Choose champion", show_adventure_champions.bind("", id)))
			if int(m.get("attempts", 0)) > 0:
				var left = int(m["attempts"]) - (int(rec.get("attempts", 0)) if rec.get("key", "") == key else 0)
				host.ui._add_label(foot, "%d attempt%s left" % [left, "" if left == 1 else "s"], 12, Host.UITheme.DIM)
		else:
			Host.UITheme.heading(host.ui._add_label(col, "LOCKED  -  " + why, 13), 13, Host.UITheme.FAINT, 2, 700)
	host.ui.render_count += 1
	host.ui.feature_look("heists")   # the first time they are on the list (src/ui/feature_cards.gd)

# A run in progress blocks a new one: say so above the modes with a way back into it, before a champion is picked.
func _run_notice(page):
	var saved = host.ui.saves.load_run(host.ui.PROFILE)
	if saved == null:
		return
	var panel = PanelContainer.new()
	panel.name = "RunInProgressNotice"
	panel.add_theme_stylebox_override("panel", Host.UITheme.glass(false, 8))
	page.add_child(panel)
	var row = HBoxContainer.new() if not host.upright_pages() else VBoxContainer.new()
	row.add_theme_constant_override("separation", 14 if not host.upright_pages() else 6)
	panel.add_child(row)
	var what = host.ui.saved_run_name(saved)
	var l = host.ui._add_label(row, "You are on an adventure%s. Finish or abandon it before you start a mode." % ((": " + what) if what != "" else ""), 14, Host.UITheme.GOLD)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var b = host.ui._add_button(row, "Continue it", host.ui.resume_adventure)
	b.name = "ContinueRun"
	Host.UITheme.primary(b)

# A mode's high-score table (src/adventure/modes.gd), best first, stored on this device.
func show_high_scores(mode_id):
	host.ui.screen = "high_scores"
	var m = host.db().modes[mode_id]
	var page = host._header(m["name"] + "  -  High scores", true, show_modes)
	var now = host.ui.local_now()
	var key = host.ui.modes.period_key(mode_id, now)
	Host.UITheme.caption(host.ui._add_label(page, "YOUR BEST %d RUNS ON THIS DEVICE" % host.ui.modes.TABLE_SIZE, 13))
	host.ui._add_label(page, "Score: 100 per battle won, more for elites, bosses and secret bosses, 50 per flawless win, 1000 for finishing plus 10 per Nexus left, 800 per extra floor; then +10% per point of curse heat.", 12, Host.UITheme.DIM)
	var panel = PanelContainer.new()
	panel.name = "ScoreTable"
	panel.add_theme_stylebox_override("panel", Host.UITheme.glass())
	page.add_child(panel)
	var grid = GridContainer.new()
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 6)
	panel.add_child(grid)
	for h in ["#", "SCORE", "CHAMPION", "RESULT", "HEAT", "DATE", "SECRETS"]:
		Host.UITheme.heading(host.ui._add_label(grid, h, 12), 12, Host.UITheme.GOLD_DIM, 2, 700)
	var table = host.ui.modes.high_scores(mode_id)
	for i in range(table.size()):
		var e = table[i]
		var mine = key != "" and str(e.get("key", "")) == key
		var colour = Host.UITheme.GOLD_BRIGHT if mine else Host.UITheme.TEXT
		host.ui._add_label(grid, str(i + 1), 14, colour)
		host.ui._add_label(grid, str(int(e.get("score", 0))), 14, colour)
		var who = host.db().champions.get(e.get("champion", ""), {}).get("name", "?")
		if host.db().champions.has(e.get("second", "")):
			who += " + " + host.db().champions[e["second"]]["name"]
		host.ui._add_label(grid, who, 13, colour)
		var res = "won" if e.get("won", false) else "%d battles" % int(e.get("battles", 0))
		if int(e.get("floor", 1)) > 1:
			res += ", floor %d" % int(e["floor"])
		host.ui._add_label(grid, res, 13, colour)
		host.ui._add_label(grid, str(int(e.get("heat", 0))), 13, colour)
		host.ui._add_label(grid, str(e.get("key", "")) if str(e.get("key", "")) != "" else "-", 13, colour)
		host.ui._add_label(grid, str(int(e.get("secrets", 0))), 13, colour)
	if table.is_empty():
		host.ui._add_label(page, "No runs yet.", 14, Host.UITheme.DIM)
	elif key != "":
		host.ui._add_label(page, "Gold rows are from this period's map.", 12, Host.UITheme.DIM)
	host.ui.render_count += 1

# Easiest first; Nightmare versions after the normal ones.
func adventure_order():
	var ids = host.db().adventures.keys()
	ids.sort_custom(func(a, b):
		var x = host.db().adventures[a]
		var y = host.db().adventures[b]
		var kx = [1 if x.get("nightmare", false) else 0, int(x.get("difficulty", 1)), a]
		var ky = [1 if y.get("nightmare", false) else 0, int(y.get("difficulty", 1)), b]
		return kx < ky)
	return ids

# Champion choice for an adventure, or for a game mode when `mode_id` is set (every champion can play a mode).
# Double-champion modes ask twice: `first` holds the champion already picked.
func show_adventure_champions(adv_id, mode_id = "", first = ""):
	host.ui.screen = "adventure_champions"
	var offers = mode_id != "" and int(host.db().modes[mode_id].get("champion_offers", 0)) > 0
	var ladder = mode_id != "" and host.db().modes[mode_id].get("kind", "") == "ladder"   # only champions with climbs left
	var adv = host.db().adventures[adv_id] if mode_id == "" else {"name": host.db().modes[mode_id]["name"], "champions": host._sorted(host.ui.mode_champions(mode_id) if offers or ladder else host.db().champions.keys())}
	var double = mode_id != "" and host.db().modes[mode_id].get("kind", "") == "double"
	# A normal adventure with "Travel as a duo" on asks for a partner after the first champion.
	if mode_id == "" and (host.duo_on or first != ""):
		double = true
	host.ui.message = ""
	var back = host.show_adventures if mode_id == "" else show_modes
	if mode_id != "" and host.db().modes[mode_id].get("kind", "") == "hunt":   # a monster of the bounty board
		adv["name"] = "The hunt for %s" % host.ui.Bounties.monster(host.ui.Bounties.tracking(host.ui.profile))["name"]
		back = host.show_bounties
	var page = host._header(adv["name"], true, back)
	var prompt = "CHOOSE YOUR CHAMPION"
	if double:
		prompt = "CHOOSE YOUR FIRST CHAMPION" if first == "" else "CHOOSE A SECOND CHAMPION TO JOIN %s" % host.db().champions[first]["name"].to_upper()
	elif offers:
		prompt = "THE ROAD OFFERS %d CHAMPIONS: CHOOSE ONE" % adv["champions"].size()
	elif ladder:
		prompt = "CHOOSE A CHAMPION TO CLIMB: EACH CLIMBS %d TIMES A MONTH" % Host.Ladder.cfg(host.db().modes[mode_id])["uses"]
	_run_options(page, adv_id, mode_id, first)
	Host.UITheme.upright_wrap(Host.UITheme.caption(host.ui._add_label(page, prompt, 13)))
	var all = host.db().adventure_champions(adv).filter(func(c): return c != first)
	var flow = HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", 16)
	flow.add_theme_constant_override("v_separation", 12)
	var count = null
	if all.size() > 6:   # a short offer (draft modes) needs no search
		count = host._champion_filter_bar(page, all, _fill_adventure_champions.bind(flow, all, adv_id, mode_id, first, double))
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	scroll.add_child(flow)
	host.pick_count = count
	_fill_adventure_champions(flow, all, adv_id, mode_id, first, double)
	host.ui.render_count += 1

func _fill_adventure_champions(flow, all, adv_id, mode_id, first, double):
	if not is_instance_valid(flow):
		return
	host.pick_flow = flow
	for k in flow.get_children():
		flow.remove_child(k)
		k.queue_free()
	var ids = host.shown_champions(all) if host.pick_count != null else all
	if host.pick_count != null:
		host._count_line(host.pick_count, ids.size(), all.size())
	var slot_h = 184 + 22 + (34 if double and first != "" else 0)
	for champ in ids:
		Host.LazyList.slot(flow, Vector2(132, slot_h), _adventure_champion_card.bind(champ, adv_id, mode_id, first, double))
	if ids.is_empty():
		host.ui._add_label(flow, "No champion matches. Clear the search or filters.", 13, Host.UITheme.DIM)

# One champion on the adventure champion choice (built when it scrolls into view, see LazyList).
func _adventure_champion_card(slot, champ, adv_id, mode_id, first, double):
	var why = host.prog().why_locked(champ)
	var c = host.db().champions[champ]
	var holder = VBoxContainer.new()
	holder.add_theme_constant_override("separation", 2)
	slot.add_child(holder)
	# picking a champion sets out at once (2.6 playtest; the setup page only opens when it can't); a duo asks for the partner first
	var go = open_setup.bind(adv_id, mode_id, champ, "")
	if double and first == "":
		go = show_adventure_champions.bind(adv_id, mode_id, champ)
	elif double:
		go = open_setup.bind(adv_id, mode_id, first, champ)
	# a portrait with level and stars (PoC feel part 5); the full card opens with the card view
	var w = Host.ChampionPortrait.new().setup(c["name"], host.db().art_file(c["card"]), host.prog().level(champ), host.prog().stars(champ), why != "").with_region(str(c.get("region", "")))
	host.prestige_portrait(w, champ)
	w.name = "Portrait_" + champ.replace(":", "_")
	w.set_meta("zoom_card", c["card"])
	w.pressed.connect(go)
	holder.add_child(w)
	w.tooltip_text = (("Start as %s" % c["name"]) if why == "" else why) + "\n" + champion_summary(champ)
	var lv_text = ("LEVEL %d" % host.prog().level(champ)) if why == "" else "LOCKED"
	if why == "" and mode_id != "" and host.db().modes[mode_id].get("kind", "") == "ladder":
		var m = host.db().modes[mode_id]
		lv_text += "  -  %d LEFT" % Host.Ladder.uses_left(m, Host.Ladder.state(host.ui.modes.record(mode_id), host.ui.modes.period_key(mode_id, host.ui.local_now())), champ)
	var lv = host.ui._add_label(holder, lv_text, 11)
	Host.UITheme.heading(lv, 11, Host.UITheme.GOLD_DIM if why == "" else Host.UITheme.FAINT, 2, 700)
	lv.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Choosing a partner: the duo bonus this pair would get (named pairs stand out).
	if double and first != "":
		var duo = Host.RunExtras.duo_for(host.db(), first, champ)
		if duo != null:
			var named = duo.has("champions")
			var dl = host.ui._add_label(holder, ("PAIR: " if named else "") + str(duo["name"]).to_upper(), 10)
			Host.UITheme.heading(dl, 10, Host.UITheme.GOLD_BRIGHT if named else Host.UITheme.DIM, 1, 700)
			dl.name = "DuoBonus"
			dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			dl.custom_minimum_size.x = 132
			dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			w.tooltip_text += "\nDuo bonus - %s: %s" % [duo["name"], _duo_text(duo)]
		w.tooltip_text += Host.TeamUI.pair_tip(host.ui, first, champ)

func open_setup(adv_id, mode_id, champ, second):
	host.adventure_setup().set_out(adv_id, mode_id, champ, second, host.chosen_curses)

# A champion's gameplan in a few lines (hover or long-press on the adventure champion choice).
func champion_summary(champ) -> String:
	var lines = []
	var rated = Host.RatingParts.rows(host, champ)
	if not rated.is_empty():
		lines.append("Power %s (%s)   Stars %s (%s)   Difficulty %s" % [rated[0][2], rated[0][4], rated[1][2], rated[1][4], rated[2][2]])
	var style = Host.ChampionFilters.playstyle(host.db(), champ)
	if style != "":
		lines.append("%s: %s" % [Host.ChampionFilters.label_of(style), Host.ChampionFilters.hint_of(style)])
	for step in Host.ChampionGuide.level_steps(host.db(), champ).slice(0, 2):
		lines.append("Level %d: %s" % [step["level"], step["text"]])
	var names = Host.ChampionGuide.keywords(host.db(), champ, host.prog().active_constellation(champ)).slice(0, 5).map(func(k): return k["name"])
	if not names.is_empty():
		lines.append("Keywords: " + ", ".join(PackedStringArray(names)))
	return "\n".join(PackedStringArray(lines))

func _run_options(page, adv_id, mode_id, first):
	if host.db().curses.is_empty() and mode_id != "":
		return
	var won = int(host.ui.profile.get("adventures", {}).get("won", 0))
	host.chosen_curses = Host.RunExtras.valid_curses(host.db(), host.chosen_curses, won)
	var panel = PanelContainer.new()
	panel.name = "RunOptions"
	panel.add_theme_stylebox_override("panel", Host.UITheme.glass(false, 8))
	page.add_child(panel)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	var refresh = func(): show_adventure_champions(adv_id, mode_id, first)
	if not host.db().curses.is_empty():
		var heat = Host.RunExtras.heat(host.db(), host.chosen_curses)
		var pct = Host.RunExtras.reward_percent(heat, host.prog().economy().get("curses", {}))
		var label = "Curses (optional)" if host.chosen_curses.is_empty() else "Curses: %d, heat %d, +%d%% rewards" % [host.chosen_curses.size(), heat, pct]
		var b = host.ui._add_button(row, label + ("  (hide)" if host.curses_open else "  (show)"), func():
			host.curses_open = not host.curses_open
			refresh.call())
		b.name = "CursesToggle"
		b.tooltip_text = "Optional curses make the run harder. Each point of heat adds to the XP and rewards the run pays, and cursed runs earn extra gold per battle won."
		Host.UITheme.chip(b, not host.chosen_curses.is_empty())
		var best = host.prog().best_heat(mode_id if mode_id != "" else adv_id)
		if best > 0:
			host.ui._add_label(row, "Best heat won here: %d" % best, 12, Host.UITheme.GOLD_DIM)
	if mode_id == "" and first == "":
		var duo = CheckButton.new()
		duo.name = "DuoToggle"
		duo.text = "Travel as a duo"
		duo.button_pressed = host.duo_on
		duo.tooltip_text = "Choose a partner champion too: its signature cards join your deck, some pairs get a special bonus, and the partner earns half the XP."
		duo.toggled.connect(func(on):
			host.duo_on = on
			refresh.call())
		row.add_child(duo)
	if host.curses_open and not host.db().curses.is_empty():
		var flow = HFlowContainer.new()
		flow.name = "CurseList"
		flow.add_theme_constant_override("h_separation", 8)
		flow.add_theme_constant_override("v_separation", 6)
		v.add_child(flow)
		for id in Host.RunExtras.curse_ids(host.db()):
			var c = host.db().curses[id]
			var on = host.chosen_curses.has(id)
			var why = "" if on else Host.RunExtras.why_not_curse(host.db(), id, host.chosen_curses, won)
			var cb = Button.new()
			cb.name = "Curse_" + id.replace(":", "_")
			cb.toggle_mode = true
			cb.button_pressed = on
			cb.text = "%s  %s" % [c["name"], "*".repeat(int(c.get("heat", 1)))]
			cb.tooltip_text = "%s\nHeat %d.%s" % [c.get("text", ""), int(c.get("heat", 1)), ("\n" + why) if why != "" else ""]
			cb.disabled = why != ""
			cb.add_theme_font_size_override("font_size", Host.UITheme.fs(13))
			if on:
				cb.add_theme_color_override("font_color", Color("#ff9a9a"))
				cb.add_theme_color_override("font_pressed_color", Color("#ff9a9a"))
			cb.toggled.connect(func(_p): toggle_curse(id, adv_id, mode_id, first))
			flow.add_child(cb)
		if not host.chosen_curses.is_empty():
			host.ui._add_button(flow, "Clear curses", func():
				host.chosen_curses = []
				refresh.call()).name = "ClearCurses"

func toggle_curse(id, adv_id = "", mode_id = "", first = ""):
	if host.chosen_curses.has(id):
		host.chosen_curses.erase(id)
	elif Host.RunExtras.why_not_curse(host.db(), id, host.chosen_curses, int(host.ui.profile.get("adventures", {}).get("won", 0))) == "":
		host.chosen_curses.append(id)
	if host.ui.screen == "adventure_champions":
		show_adventure_champions(adv_id, mode_id, first)

func _duo_text(duo):
	var parts = [str(duo.get("text", ""))]
	for pw in duo.get("powers", []):
		if host.db().ability_source(pw) != null:
			parts.append(str(host.db().ability_source(pw).get("text", "")).trim_prefix("Duo. "))
	var st = duo.get("start", {})
	if int(st.get("nexus", 0)) != 0:
		parts.append("+%d max Nexus." % int(st["nexus"]))
	if int(st.get("gold", 0)) != 0:
		parts.append("+%d gold." % int(st["gold"]))
	if int(st.get("rerolls", 0)) != 0:
		parts.append("+%d reroll." % int(st["rerolls"]))
	return " ".join(PackedStringArray(parts))
