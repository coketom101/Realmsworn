extends RefCounted
# Battles > Tournament. Set up a round robin (bots only) or a 4/8-deck bracket that you can enter with your own
# deck; bots play their matches a few milliseconds per frame, your matches open as normal battles and their
# results come back here. The tournament is kept in the profile (profile["tournament"]), so it survives a restart.
# The rules live in src/sim/tournament.gd.
const UITheme = preload("res://src/ui/ui_theme.gd")
const Tournament = preload("res://src/sim/tournament.gd")
const SimScreen = preload("res://src/ui/sim_screen.gd")
const CardView = preload("res://src/ui/card_view.gd")
const DeckBanner = preload("res://src/ui/deck_banner.gd")
const LocalScreen = preload("res://src/ui/local_screen.gd")
const ENTRANT_MIN_W = 230.0
const ENTRANT_ART = 92.0
const ENTRANT_ART_PHONE = 72.0

const LEVELS = [["easy", "Easy"], ["normal", "Normal"], ["hard", "Hard"]]
const FRAME_MS = 12

var ui
var t = null                  # the Tournament (active or finished), or null
var format = "bracket"
var size = 4                  # bracket size, or round robin deck count
var best_of = 1
var games = 2                 # round robin games per pairing
var level = "normal"
var seed_value = 1
var yours = ""                # your deck in a bracket ("" = bots only)
var picks = []                # entrant decks for the setup (bots)
var running = false
var confirm_new = false
var _timer = null

func _init(main_ui):
	ui = main_ui
	var saved = ui.profile.get("tournament", {})
	if typeof(saved) == TYPE_DICTIONARY and not saved.is_empty():
		t = Tournament.new(ui.db, saved)
		if not _decks_known():
			t = null

func _decks_known():
	for e in t.state.get("entrants", []):
		if not ui.db.decks.has(e["deck"]):
			return false
	return true

# Decks bots can use (champion decks), plus your own decks for "your deck".
func deck_ids():
	var sim = SimScreen.new(ui)
	return sim.deck_ids()

func _name(id):
	return str(ui.db.decks.get(id, {}).get("name", id))

func save():
	ui.profile["tournament"] = {} if t == null else t.state
	ui.save_profile()

func _fill_picks():
	var ids = deck_ids()
	var want = size - (1 if format == "bracket" and yours != "" else 0)
	var out = []
	for id in picks:
		if ids.has(id) and out.size() < want and id != yours:
			out.append(id)
	for id in ids:
		if out.size() >= want:
			break
		if not out.has(id) and id != yours:
			out.append(id)
	picks = out

func entrants():
	_fill_picks()
	var out = []
	if format == "bracket" and yours != "":
		out.append({"deck": yours, "name": "You (%s)" % _name(yours), "you": true})
	for id in picks:
		out.append({"deck": id, "level": level})
	return out

func start():
	var why = Tournament.why_not(format, entrants())
	if why != "":
		ui.message = why
		refresh()
		return
	t = Tournament.new(ui.db)
	t.start(format, entrants(), {"seed": seed_value, "games": games, "best_of": best_of, "level": level})
	confirm_new = false
	save()
	run()

func new_tournament():
	if not confirm_new:
		confirm_new = true
		refresh()
		return
	confirm_new = false
	stop()
	t = null
	save()
	refresh()

# Bot matches play in the background until your match is next or the tournament ends.
func run():
	if t == null:
		return
	running = true
	if not ui.is_inside_tree():
		t.run_bots()
		running = false
		save()
		refresh()
		return
	if _timer == null or not is_instance_valid(_timer):
		_timer = Timer.new()
		_timer.wait_time = 0.02
		_timer.timeout.connect(_tick)
		ui.add_child(_timer)
	_timer.start()
	refresh()

func stop():
	running = false
	if _timer != null and is_instance_valid(_timer):
		_timer.stop()

func _tick():
	if t == null or ui.screen != "battles" or ui.menus.battles_tab != "tournament":
		stop()
		return
	var before = t.games_played()
	var done = t.step(FRAME_MS)
	if done:
		stop()
		save()
		refresh()
	elif t.games_played() != before:
		save()
		refresh()

func play_yours():
	var i = t.next_match()
	if i < 0 or not t.state["matches"][i]["you"]:
		return
	ui.start_config(t.your_battle(i), t.seed_for_next_game())
	save()

# Called by main when a tournament battle ends: winner is the seat that won (0 you, 1 the bot, else a draw).
func battle_over(cfg, winner_seat):
	if t == null:
		return
	var i = int(cfg.get("tournament_match", -1))
	if i < 0 or i >= t.state["matches"].size():
		return
	var m = t.state["matches"][i]
	var es = t.state["entrants"]
	var mine = m["a"] if es[m["a"]]["you"] else m["b"]
	var foe = m["b"] if mine == m["a"] else m["a"]
	t.record_game(i, mine if winner_seat == 0 else (foe if winner_seat == 1 else -1), {"rounds": ui.game.round_num if ui.game != null else 0})
	# Winning the whole bracket counts for quests and achievements, once.
	var champ = int(t.state.get("champion", -1))
	if champ >= 0 and es[champ].get("you", false) and not t.state.get("goal_counted", false) and ui.goals != null:
		t.state["goal_counted"] = true
		ui.goals.record_event({"tournaments_won": 1}, ui.local_now())
		ui.saves.save(ui.PROFILE, ui.profile)
	save()

func refresh():
	if ui.screen == "battles" and ui.menus.battles_tab == "tournament":
		ui.menus.show_battles()

# ---------- screen ----------
func show(page):
	if t == null:
		_setup(page)
	else:
		_view(page)

func _setup(page):
	_fill_picks()
	var upright = ui.menus.upright_pages()
	var panel = PanelContainer.new()
	# The set-up scrolls above a fixed Start row (eight or ten entrant tiles do not fit 600 px, nor 1280x800).
	var ps = ScrollContainer.new()
	ps.name = "TournamentScroll"
	ps.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ps.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(ps)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ps.add_child(panel)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var row = _setup_row(v)
	ui._add_label(row, "Format", 13, UITheme.DIM)
	for f in [["bracket", "Bracket"], ["round_robin", "Round robin"]]:
		_chip(row, f[1], format == f[0], func(): format = f[0]; size = 4 if f[0] == "bracket" else 5; refresh())
	_gap(row, 20)
	if format == "bracket":
		ui._add_label(row, "Decks", 13, UITheme.DIM)
		for n in [4, 8]:
			_chip(row, str(n), size == n, func(): size = n; refresh())
		_gap(row, 20)
		ui._add_label(row, "Matches", 13, UITheme.DIM)
		for b in [[1, "Best of 1"], [3, "Best of 3"]]:
			_chip(row, b[1], best_of == b[0], func(): best_of = b[0]; refresh())
	else:
		ui._add_label(row, "Decks", 13, UITheme.DIM)
		var sp = SpinBox.new()
		sp.min_value = 3
		sp.max_value = 10
		sp.value = size
		sp.value_changed.connect(func(x): size = int(x); refresh())
		row.add_child(sp)
		_gap(row, 20)
		ui._add_label(row, "Games per pairing", 13, UITheme.DIM)
		var gp = SpinBox.new()
		gp.min_value = 1
		gp.max_value = 10
		gp.value = games
		gp.value_changed.connect(func(x): games = int(x))
		row.add_child(gp)
	var row2 = _setup_row(v)
	ui._add_label(row2, "Bot level", 13, UITheme.DIM)
	for l in LEVELS:
		_chip(row2, l[1], level == l[0], func(): level = l[0]; refresh())
	_gap(row2, 20)
	ui._add_label(row2, "Seed", 13, UITheme.DIM)
	var sb = SpinBox.new()
	sb.max_value = 2147483647
	sb.value = seed_value
	sb.value_changed.connect(func(x): seed_value = int(x))
	row2.add_child(sb)
	var ids = deck_ids()
	if format == "bracket":
		var row3 = _setup_row(v)
		ui._add_label(row3, "Your deck", 13, UITheme.DIM)
		var yp = _deck_picker(["(watch: bots only)"] , ids, yours)
		yp.item_selected.connect(func(i): yours = "" if i == 0 else ids[i - 1]; refresh())
		row3.add_child(yp)
		var hint = ui._add_label(row3 if not upright else v, "You play your own matches; bots play the rest.", 12, UITheme.FAINT)
		if upright:
			hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var head = ui._add_label(v, "ENTRANTS", 13)
	UITheme.caption(head)
	# entrants as deck tiles with their champion's picture (UI pass 53: was a column of plain drop-downs)
	var grid = GridContainer.new()
	grid.name = "TournamentEntrants"
	var n_tiles = picks.size() + (1 if format == "bracket" and yours != "" else 0)
	grid.columns = entrant_columns(ui.menus.page_w(), n_tiles)
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	v.add_child(grid)
	if format == "bracket" and yours != "":
		_entrant_tile(grid, -1, yours, ids)
	for k in range(picks.size()):
		_entrant_tile(grid, k, picks[k], ids)
	var bottom = HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 12)
	page.add_child(bottom)
	var why = Tournament.why_not(format, entrants())
	var note = ui._add_label(bottom, why if why != "" else _summary(), 13, UITheme.BAD if why != "" else UITheme.DIM)
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if upright:
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.custom_minimum_size.x = 200
	var go = UITheme.primary(ui._add_button(bottom, "Start tournament", start))
	go.custom_minimum_size.x = 200
	go.disabled = why != ""

# Entrant tiles a row: as many 230 px tiles as fit (eight decks: four a row at most), two on an upright phone.
static func entrant_columns(page_w: float, count: int) -> int:
	var n = clampi(int(floor((page_w + 12.0) / (ENTRANT_MIN_W + 12.0))), 1, 5)
	if count == 8:
		n = min(n, 4)   # (eight decks: four and four)
	return max(1, min(n, count))

func _entrant_tile(grid, k, deck_id, ids):
	var mine = k < 0
	var panel = PanelContainer.new()
	panel.name = "Entrant%s" % ("You" if mine else str(k))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb = UITheme.glass(mine, 8)
	sb.content_margin_left = 0
	sb.content_margin_right = 0
	sb.content_margin_top = 0
	sb.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", sb)
	grid.add_child(panel)
	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)
	var art = Control.new()
	art.custom_minimum_size = Vector2(0, ENTRANT_ART_PHONE if UITheme.phone_pages else ENTRANT_ART)
	art.clip_contents = true
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(art)
	var champ = deck_champion(deck_id)
	var paths = [ui.db.art_file(champ)] if champ != "" and ui.db.art_file(champ) != "" else []
	var strip = DeckBanner.new().setup(paths)
	strip.set_anchors_preset(Control.PRESET_FULL_RECT)
	art.add_child(strip)
	var tag = ui._add_label(art, "YOU" if mine else "#%d" % (k + 1), 12)
	UITheme.heading(tag, 12, UITheme.GOLD_BRIGHT if mine else UITheme.TEXT, 2, 800)
	tag.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	tag.add_theme_constant_override("outline_size", 4)
	tag.position = Vector2(10, 6)
	var name = ui._add_label(art, LocalScreen.display_name(ui.db.decks.get(deck_id, {}), deck_id), 14)
	UITheme.heading(name, 14, Color("#f4ecd8"), 1, 700)
	name.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	name.add_theme_constant_override("outline_size", 4)
	name.autowrap_mode = TextServer.AUTOWRAP_OFF
	name.clip_text = true
	name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name.anchor_right = 1
	name.anchor_top = 1
	name.anchor_bottom = 1
	name.offset_left = 10
	name.offset_right = -8
	name.offset_top = -28
	name.offset_bottom = -6
	name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pad = MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 8)
	pad.add_theme_constant_override("margin_right", 8)
	col.add_child(pad)
	if mine:   # (your deck is chosen in the row above)
		var l = ui._add_label(pad, "You play this deck's matches.", 12, UITheme.GOLD)
		l.custom_minimum_size.y = 32
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		return
	var p = _deck_picker([], ids, deck_id)
	p.custom_minimum_size.x = 0
	p.item_selected.connect(func(i): picks[k] = ids[i]; refresh())
	pad.add_child(p)

# A row of set-up choices: on an upright phone it wraps onto more lines (HFlow) instead of running off the page.
func _setup_row(v):
	var row = HFlowContainer.new() if ui.menus.upright_pages() else HBoxContainer.new()
	if row is HFlowContainer:
		row.add_theme_constant_override("h_separation", 8)
		row.add_theme_constant_override("v_separation", 6)
	else:
		row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	return row

func _summary():
	if format == "round_robin":
		var pairs = size * (size - 1) / 2
		return "%d decks, %d pairings, %d games in all. A won game is worth 1 point." % [size, pairs, pairs * games]
	return "%d decks, single elimination, best of %d. %s" % [size, best_of, "You play your own matches." if yours != "" else "Bots play every match."]

func _view(page):
	var st = t.state
	var bar = PanelContainer.new()
	page.add_child(bar)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var lines = row
	if ui.menus.upright_pages():
		# upright (600 wide, UI pass 17): the title over the buttons; on one line the page was 817 wide
		lines = VBoxContainer.new()
		lines.add_theme_constant_override("separation", 8)
		bar.add_child(lines)
	else:
		bar.add_child(row)
	var title = ui._add_label(lines, ("Round robin" if st["format"] == "round_robin" else "Bracket") + "  -  %d games played" % t.games_played(), 15)
	UITheme.heading(title, 15, UITheme.TEXT, 1, 700)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if lines != row:
		lines.add_child(row)
	if t.is_over():
		var w = t.winner()
		var champ = ui._add_label(lines, "WINNER: " + (st["entrants"][w]["name"] if w >= 0 else "-"), 15)
		UITheme.heading(champ, 15, UITheme.GOLD, 2, 700)
		champ.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if lines != row:   # upright: its own wrapping line over the buttons (a long deck name made the page 725 wide)
			champ.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lines.move_child(champ, row.get_index())
	elif t.waiting_for_you():
		UITheme.primary(ui._add_button(row, "Play your match", play_yours)).custom_minimum_size.x = 190
	elif running:
		ui._add_label(row, "Bots are playing...", 13, UITheme.DIM).size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ui._add_button(row, "Pause", func(): stop(); refresh())
	else:
		UITheme.primary(ui._add_button(row, "Play bot matches", run))
	var nb = ui._add_button(row, "Sure? Discard it" if confirm_new else "New tournament", new_tournament)
	if confirm_new:
		nb.add_theme_color_override("font_color", UITheme.BAD)
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(scroll)
	if st["format"] == "bracket":
		_bracket(scroll)
	else:
		_table(scroll)

func _table(scroll):
	var upright = UITheme.phone_pages and UITheme.upright   # the pairings under the table, all seven columns in sight
	var cols = VBoxContainer.new() if upright else HBoxContainer.new()
	cols.add_theme_constant_override("separation", 24)
	scroll.add_child(cols)
	var grid = GridContainer.new()
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", 10 if upright else 18)
	grid.add_theme_constant_override("v_separation", 6)
	cols.add_child(grid)
	for h in ["#", "DECK", "PLAYED", "WON", "LOST", "DRAWN", "POINTS"]:
		UITheme.caption(ui._add_label(grid, h, 12))
	var rank = 0
	for r in t.standings():
		rank += 1
		var lead = rank == 1 and t.is_over()
		ui._add_label(grid, str(rank), 14, UITheme.GOLD if lead else UITheme.DIM)
		var n = ui._add_label(grid, r["name"], 14, UITheme.GOLD if lead else UITheme.TEXT)
		n.custom_minimum_size.x = 200 if upright else 260
		for k in ["played", "won", "lost", "drawn", "points"]:
			ui._add_label(grid, str(r[k]), 14, UITheme.TEXT if k == "points" else UITheme.DIM)
	var list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 4)
	cols.add_child(list)
	UITheme.caption(ui._add_label(list, "PAIRINGS", 12))
	for m in t.state["matches"]:
		var es = t.state["entrants"]
		var done = m["games"].size() >= t.state["games"]
		var line = ui._add_label(list, "%s  %d - %d  %s%s" % [es[m["a"]]["name"], m["wins"][0], m["wins"][1], es[m["b"]]["name"],
			"" if done else "  (%d/%d)" % [m["games"].size(), t.state["games"]]], 13, UITheme.TEXT if done else UITheme.FAINT)
		line.autowrap_mode = TextServer.AUTOWRAP_OFF

# The bracket (UI pass 39): on PC the rounds share the page width and every round's matches spread over the same
# height, so a semi-final sits level between the two matches that feed it; each deck shows its champion's picture.
func spread() -> bool:
	return not UITheme.phone_pages

func _bracket(scroll):
	if not spread():   # phones: the rounds one under the other, two matches a row, nothing off to the side
		_bracket_list(scroll, t.rounds_total(), t.state["entrants"].size() / 2)
		return
	var stack = MarginContainer.new()   # the joining lines under the columns, both the same size
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(stack)
	var lines = BracketLines.new()
	lines.name = "BracketLines"
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(lines)
	var cols = HBoxContainer.new()
	cols.name = "Bracket"
	cols.add_theme_constant_override("separation", 28)
	stack.add_child(cols)
	var total = t.rounds_total()
	var slots = t.state["entrants"].size() / 2
	var first = slots
	for rnd in range(1, total + 1):
		var col = VBoxContainer.new()
		col.add_theme_constant_override("separation", 10)
		col.custom_minimum_size.x = 280
		col.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cols.add_child(col)
		var cap = ui._add_label(col, _round_name(rnd, total).to_upper(), 13)
		UITheme.heading(cap, 13, UITheme.GOLD, 2, 700)
		var ms = t.round_matches(rnd)
		var holder = VBoxContainer.new()
		holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
		holder.add_theme_constant_override("separation", 0)
		holder.custom_minimum_size.y = first * 108.0
		col.add_child(holder)
		holder.sort_children.connect(lines.queue_redraw)   # redraw the lines once the boxes have their places
		lines.rounds.append([])
		for k in range(slots):
			var at = VBoxContainer.new()   # one equal share of the column's height each, the box centred in it
			at.size_flags_vertical = Control.SIZE_EXPAND_FILL
			at.alignment = BoxContainer.ALIGNMENT_CENTER
			holder.add_child(at)
			lines.rounds[-1].append(_match_box(at, ms[k] if k < ms.size() else -1))
		slots = max(1, slots / 2)

func _round_name(rnd, total) -> String:
	if rnd == total:
		return "Final"
	if rnd == total - 1 and total >= 2:
		return "Semi-finals"
	return "Round %d" % rnd

func _bracket_list(scroll, total, slots):
	var list = VBoxContainer.new()
	list.name = "BracketList"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	for rnd in range(1, total + 1):
		var cap = ui._add_label(list, _round_name(rnd, total).to_upper(), 12)
		UITheme.heading(cap, 12, UITheme.GOLD, 2, 700)
		var grid = GridContainer.new()
		grid.columns = 2
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 8)
		list.add_child(grid)
		var ms = t.round_matches(rnd)
		for k in range(slots):
			_match_box(grid, ms[k] if k < ms.size() else -1).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slots = max(1, slots / 2)

# The champion picture of an entrant's deck (its first champion card), or nothing.
func deck_champion(deck_id) -> String:
	if not ui.db.decks.has(str(deck_id)):
		return ""
	for cid in ui.db.deck_list(deck_id):
		if ui.db.cards.has(cid) and CardView.kind_of(ui.db.cards[cid]) == "champion":
			return cid
	return ""

# PC only: on phones a card picture is a button with the 56 px touch minimum, too big for a bracket line.
func _entrant_art(line, deck_id, faded):
	if not spread():
		return
	var side = 34.0
	var box = Control.new()
	box.custom_minimum_size = Vector2(side, side)
	box.clip_contents = true
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(box)
	var cid = deck_champion(deck_id)
	if cid == "" or ui.db.art_file(cid) == "":
		var c = ColorRect.new()
		c.color = Color(0.08, 0.08, 0.16)
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		box.add_child(c)
		return
	var art = ui.CardWidget.new()
	var info = ui._card_info(cid)
	info["art_only"] = true
	art.setup(info)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	if faded:
		art.modulate = Color(1, 1, 1, 0.45)
	box.add_child(art)

func _match_box(col, i):
	var panel = PanelContainer.new()
	panel.name = "BracketMatch"
	var you = i >= 0 and t.state["matches"][i]["you"]
	var next = i >= 0 and t.next_match() == i
	var sb = UITheme.box(Color(0.03, 0.05, 0.14, 0.95), UITheme.GOLD if next and you else Color(UITheme.LINE_BRIGHT, 0.5), 1, 8)
	sb.set_content_margin_all(8 if spread() else 6)
	panel.add_theme_stylebox_override("panel", sb)
	col.add_child(panel)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6 if spread() else 2)
	panel.add_child(v)
	var size = 15 if spread() else 14
	if i < 0:
		_empty_match(v, size)
		return panel
	_match_lines(v, i, size)
	return panel

func _empty_match(v, size):
	for s in range(2):
		var empty = HBoxContainer.new()
		empty.add_theme_constant_override("separation", 10)
		v.add_child(empty)
		_entrant_art(empty, "", true)
		var tbd = ui._add_label(empty, "to be decided", size, UITheme.FAINT)
		tbd.size_flags_vertical = Control.SIZE_SHRINK_CENTER

func _match_lines(v, i, size):
	var m = t.state["matches"][i]
	var es = t.state["entrants"]
	for s in range(2):
		var e = m["a"] if s == 0 else m["b"]
		var line = HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		v.add_child(line)
		var won = m["winner"] == e
		var lost = m["winner"] >= 0 and not won
		_entrant_art(line, es[e].get("deck", ""), lost)
		var n = ui._add_label(line, es[e]["name"], size, UITheme.GOLD if won else (UITheme.FAINT if lost else UITheme.TEXT))
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if spread():   # a long deck name goes over two lines rather than losing its end
			n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		else:
			n.clip_text = true
		var sc = ui._add_label(line, str(m["wins"][s]), size + 2, UITheme.GOLD if won else UITheme.DIM)
		sc.size_flags_vertical = Control.SIZE_SHRINK_CENTER

# Lines joining each match to the one its winner goes on to (drawn under the bracket's columns).
class BracketLines extends Control:
	var rounds = []   # per round, its match panels in order

	func _draw():
		var colour = Color(0.85, 0.7, 0.35, 0.45)
		for r in range(1, rounds.size()):
			for k in range(rounds[r].size()):
				var to = rounds[r][k]
				if not is_instance_valid(to):
					continue
				var end = to.global_position - global_position + Vector2(0, to.size.y / 2)
				for j in [2 * k, 2 * k + 1]:
					if j >= rounds[r - 1].size() or not is_instance_valid(rounds[r - 1][j]):
						continue
					var from = rounds[r - 1][j]
					var start = from.global_position - global_position + Vector2(from.size.x, from.size.y / 2)
					var mid = (start.x + end.x) / 2.0
					draw_polyline(PackedVector2Array([start, Vector2(mid, start.y), Vector2(mid, end.y), end]), colour, 2.0, true)

func _chip(row, text, active, cb):
	var b = ui._add_button(row, text, cb)
	b.add_theme_font_override("font", ThemeDB.fallback_font)
	b.add_theme_font_size_override("font_size", 12)
	UITheme.chip(b, active)
	b.custom_minimum_size = Vector2(0, 28)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b

func _gap(row, w):
	var g = Control.new()
	g.custom_minimum_size.x = w
	row.add_child(g)

func _deck_picker(extra, ids, current):
	var p = OptionButton.new()
	p.add_theme_font_override("font", ThemeDB.fallback_font)
	p.fit_to_longest_item = false
	p.custom_minimum_size = Vector2(260, 32)
	for x in extra:
		p.add_item(x)
	for k in range(ids.size()):
		p.add_item(_name(ids[k]))
		if ids[k] == current:
			p.select(k + extra.size())
	return p
