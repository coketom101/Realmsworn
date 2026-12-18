extends RefCounted
# Match history (Battles > History): your finished battles, newest first, with filters for deck, result and kind,
# totals for what is shown, and Watch to play a battle back. The rules live in src/progression/match_history.gd.
const UITheme = preload("res://src/ui/ui_theme.gd")
const MatchHistory = preload("res://src/progression/match_history.gd")

const RESULTS = [["", "All results"], ["win", "Wins"], ["loss", "Losses"], ["draw", "Draws"]]

var ui
var deck = ""
var result = ""
var kind = ""
var confirm_clear = false
var shown = []          # the matches the last render listed (tests read it)

func _init(main_ui):
	ui = main_ui

func show(page):
	var h = ui.history
	var bar = PanelContainer.new()
	page.add_child(bar)
	var row = HFlowContainer.new()   # wraps onto a second line when the room beside a hub's section list is narrow
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 6)
	bar.add_child(row)
	var dp = OptionButton.new()
	dp.add_theme_font_override("font", ThemeDB.fallback_font)
	dp.custom_minimum_size = Vector2(220, 34)
	dp.fit_to_longest_item = false
	dp.add_item("All decks")
	var seen = h.decks_seen()
	for i in range(seen.size()):
		dp.add_item(seen[i][1])
		if seen[i][0] == deck:
			dp.select(i + 1)
	dp.item_selected.connect(func(i): deck = "" if i == 0 else seen[i - 1][0]; refresh())
	row.add_child(dp)
	var kp = OptionButton.new()
	kp.add_theme_font_override("font", ThemeDB.fallback_font)
	kp.custom_minimum_size = Vector2(170, 34)
	kp.add_item("All games")
	var kinds = MatchHistory.KIND_NAMES.keys()
	for i in range(kinds.size()):
		kp.add_item(MatchHistory.KIND_NAMES[kinds[i]])
		if kinds[i] == kind:
			kp.select(i + 1)
	kp.item_selected.connect(func(i): kind = "" if i == 0 else kinds[i - 1]; refresh())
	row.add_child(kp)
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
	shown = h.filtered(deck, result, kind)
	var st = MatchHistory.stats(shown)
	var decided = st["win"] + st["loss"]
	var summary = "%d game%s" % [st["games"], "" if st["games"] == 1 else "s"]
	if decided > 0:
		summary += "  -  %d won, %d lost (%d%%)" % [st["win"], st["loss"], round(100.0 * st["win"] / decided)]
	if not show_tiles():   # the tiles under the bar say the same
		ui._add_label(row, summary, 13, UITheme.DIM).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if not h.matches.is_empty():
		var cb = ui._add_button(row, "Sure? Clear all" if confirm_clear else "Clear", clear)
		UITheme.chip(cb, false)   # (a small chip like the filters: a full button sat alone on its own line, UI pass 54)
		cb.custom_minimum_size = Vector2(0, 28)
		cb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		cb.add_theme_font_override("font", ThemeDB.fallback_font)
		cb.add_theme_font_size_override("font_size", 12)
		if confirm_clear:
			cb.add_theme_color_override("font_color", UITheme.BAD)
	if show_tiles():
		_tiles(page, st)
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	var list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	if h.matches.is_empty():
		ui._add_label(list, "No battles yet. Finished battles from adventures, Play local, set battles and the sandbox show here, and you can watch any of them again.", 15, UITheme.DIM)
	elif shown.is_empty():
		ui._add_label(list, "No battles match these filters.", 15, UITheme.DIM)
	for m in shown:
		_row(list, m)

# The shown battles' record as big number tiles over the list (UI pass 38: a few rows under the filters left the
# page looking empty): games, wins, losses, draws, average and longest battle in rounds.
# PC only: phones keep the one summary line so the battles start higher up.
func show_tiles() -> bool:
	return not shown.is_empty() and not UITheme.phone_pages

func _tiles(page, st):
	var tiles = HBoxContainer.new()
	tiles.name = "HistoryTiles"
	tiles.add_theme_constant_override("separation", 10)
	page.add_child(tiles)
	var longest = 0
	for m in shown:
		longest = max(longest, int(m.get("rounds", 0)))
	for t in [[str(st["games"]), "GAMES", UITheme.GOLD], [str(st["win"]), "WINS", UITheme.GOOD], [str(st["loss"]), "LOSSES", UITheme.BAD],
			[str(st["draw"]), "DRAWS", UITheme.TEXT], ["%.1f" % st["rounds"], "AVERAGE ROUNDS", UITheme.GOLD], [str(longest), "LONGEST BATTLE", UITheme.GOLD]]:
		ui.menus._record_tile(tiles, t[0], t[1], t[2])
		tiles.get_child(-1).custom_minimum_size.x = 0
		tiles.get_child(-1).size_flags_horizontal = Control.SIZE_EXPAND_FILL

# Battle pictures grow a little on tall PC windows.
func art_side() -> float:
	return 80.0 if not UITheme.phone_pages and ui.is_inside_tree() and ui.size.y >= 1000 else 64.0

func _row(list, m):
	var r = MatchHistory.result_of(m)
	var good = r == "win"
	var panel = PanelContainer.new()
	var edge = UITheme.GOOD if good else (UITheme.BAD if r == "loss" else UITheme.LINE_BRIGHT)
	panel.add_theme_stylebox_override("panel", UITheme.box(Color(0.03, 0.05, 0.14, 0.95), Color(edge, 0.55), 1, 8))
	list.add_child(panel)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	var sides = m.get("sides", [{}, {}])
	for s in range(2):
		row.add_child(_champ_art(sides[s] if s < sides.size() else {}))
		if s == 0:
			var vs = ui._add_label(row, "VS", 14)
			UITheme.heading(vs, 14, UITheme.GOLD_DIM, 2, 700)
			vs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var col = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 2)
	row.add_child(col)
	var title = ui._add_label(col, "%s  vs  %s" % [str(sides[0].get("name", "Player 1")), str(sides[1].get("name", "Player 2"))], 15)
	UITheme.heading(title, 15, UITheme.TEXT, 1, 700)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # beside the Battles section list long names go over two lines
	var match_name = str(m.get("name", ""))
	if same_words(match_name, title.text):   # (UX round 2: a Play local game's name is the title again)
		match_name = ""
	var facts = [MatchHistory.KIND_NAMES.get(str(m.get("kind", "")), "Battle"), match_name,
		"%d round%s" % [int(m.get("rounds", 0)), "" if int(m.get("rounds", 0)) == 1 else "s"], when(int(m.get("time", 0))), "seed %d" % int(m.get("seed", 0))]
	var f = ui._add_label(col, "  -  ".join(PackedStringArray(facts.filter(func(x): return x != ""))), 12, UITheme.DIM)
	f.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # the facts go over two lines when the row is narrow
	if UITheme.upright and UITheme.phone_pages:   # 600 wide: the result and Watch under the words
		row = HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		col.add_child(row)
	var badge = ui._add_label(row, result_text(m), 16)
	UITheme.heading(badge, 16, UITheme.GOOD if good else (UITheme.BAD if r == "loss" else UITheme.GOLD), 3, 700)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.custom_minimum_size.x = 110
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var w = ui._add_button(row, "Watch", watch.bind(m))
	UITheme.primary(w)
	w.custom_minimum_size = Vector2(100, 38)
	w.size_flags_vertical = Control.SIZE_SHRINK_CENTER

func _champ_art(side):
	var box = Control.new()
	box.custom_minimum_size = Vector2(art_side(), art_side())
	box.clip_contents = true
	var champs = side.get("champions", [])
	if champs.is_empty() or not ui.db.cards.has(champs[0]):
		var c = ColorRect.new()
		c.color = Color(0.08, 0.08, 0.14)
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		box.add_child(c)
		return box
	var art = ui.CardWidget.new()
	var info = ui._card_info(champs[0])
	info["art_only"] = true
	art.setup(info)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.add_child(art)
	return box

# The same words, whatever the spacing and case ("A vs B" and "A  vs  B").
static func same_words(a: String, b: String) -> bool:
	return " ".join(a.to_lower().split(" ", false)) == " ".join(b.to_lower().split(" ", false))

static func result_text(m):
	match MatchHistory.result_of(m):
		"win":
			return "VICTORY"
		"loss":
			return "DEFEAT"
		"p1":
			return "P1 WON"
		"p2":
			return "P2 WON"
	return "DRAW"

# "just now", "5 min ago", "3 h ago", or the date.
func when(t):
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

# ---------- actions ----------
func refresh():
	ui.menus.show_battles()

func set_result(r):
	result = r
	refresh()

func clear():
	if not confirm_clear:
		confirm_clear = true
		refresh()
		return
	confirm_clear = false
	ui.history.clear()
	refresh()

func watch(m):
	ui.watch_match(m)
