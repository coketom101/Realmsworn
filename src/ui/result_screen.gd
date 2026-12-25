extends Control
# The end of a battle over the whole screen (rebuilt 2026-12-25, Thomas: "even better in current design in every way
# possible"; before it a crest and grey veils lay over the table): your champion's painting fills the window in the
# light of its region, VICTORY or DEFEAT stands beside it (under it on an upright phone) with a line on how it went,
# the battle's feats, what it came to in numbers, and the way on. A run of two champions shows both.
# SEE THE BOARD puts the table back for a look. battle_fx sends the last move's callouts here as feats (add_feat).
const UITheme = preload("res://src/ui/ui_theme.gd")
const Stage = preload("res://src/ui/champion_stage.gd")
const GoldWord = preload("res://src/ui/gold_word.gd")

const WIN_WORDS = [Color("#fff6d8"), Color("#d99a35")]
const LOSS_WORDS = [Color("#f4d9d2"), Color("#a2453f")]
const LOSS_LIGHT = Color("#8f2f3a")
const LOSS_TONE = Color(0.50, 0.52, 0.68)

var title = "VICTORY"
var line = ""
var over = ""       # the small words over the title: who fell, or who holds
var win = true
var draw_result = false
var feats = []      # [{"text", "sub"}], in the order they happened
var stats = []      # [[number, words], ...] (TableMoments.stats_of)
var buttons = null  # the row of buttons ("ResultButtons")
var on_feat = Callable()   # main.note_feat: feats added after setup outlive the screen's redraws
var stage = null
var words = null    # the column of words
var _word = null
var _feat_row = null
var _tiles = []     # [label, number] of the stat tiles, counted up as the screen arrives
var _board = null
var _under = []     # the battle's page: once the stage covers it, it is not drawn any more (speed)

# result: TableMoments.result_of, and what the battle screen adds to it: "over", "stats", "art" [your champion's
# painting, your second champion's], "under" [what the stage covers], "colour" (its region's light), "moves" (effects are on).
func setup(result, area, actions = []):
	name = "ResultScreen"
	title = result["title"]
	line = result["line"]
	win = result["win"]
	draw_result = result.get("draw", false)
	over = result.get("over", "")
	stats = result.get("stats", [])
	_under = result.get("under", [])
	feats = []
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 40   # over the battle's animation layer (units flying in the last move stay under it)
	position = area.position
	size = area.size
	pivot_offset = size / 2
	_build_stage(result)
	_build_words(actions)
	for f in result.get("feats", []):
		add_feat(f.get("text", ""), f.get("sub", ""))
	_build_board_button()
	return self

func _lost() -> bool:
	return not win and not draw_result

func _tall() -> bool:
	return size.y > size.x

# The words' column: [left, width] in a window of this size (upright: nearly all of it).
static func column(s: Vector2) -> Array:
	if s.y > s.x:
		return [20.0, s.x - 40.0]
	return [max(48.0, s.x * 0.065), clampf(s.x * 0.42, 460.0, 680.0)]

func _build_stage(result):
	stage = Stage.new()
	stage.name = "ResultStage"
	stage.mouse_filter = Control.MOUSE_FILTER_STOP   # the table under it is over: nothing there takes a press
	stage.colour = LOSS_LIGHT if _lost() else result.get("colour", UITheme.GOLD)
	stage.moves = result.get("moves", false)
	stage.upright = _tall()
	stage.whole = true
	stage.tone = LOSS_TONE if _lost() else Color.WHITE
	if not stage.upright:
		var col = column(size)
		stage.stand = [(col[0] + col[1]) * 0.94, 0.0]
	add_child(stage)
	stage.size = size
	var art = result.get("art", [])
	if art.size() > 1:
		stage.show_mate(art[1])
	if not art.is_empty():
		stage.show_picture(art[0])

func _build_words(actions):
	var col = column(size)
	words = VBoxContainer.new()
	words.name = "ResultWords"
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_theme_constant_override("separation", 10)
	add_child(words)
	words.anchor_bottom = 1.0
	words.offset_left = col[0]
	words.offset_right = col[0] + col[1]
	words.offset_top = size.y * 0.47 if _tall() else 16.0
	words.offset_bottom = -size.y * 0.05 if _tall() else -16.0
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var side = HORIZONTAL_ALIGNMENT_CENTER if _tall() else HORIZONTAL_ALIGNMENT_LEFT
	if over != "":
		var o = _label(over.to_upper(), 16, Color("#e7a39a") if _lost() else UITheme.GOLD_BRIGHT, side)
		o.name = "ResultOver"
		var f = UITheme.ui_font(600, 3)
		if f != null:
			o.add_theme_font_override("font", f)
	_word = GoldWord.new()
	_word.name = "ResultTitle"
	var tones = LOSS_WORDS if _lost() else WIN_WORDS
	_word.setup(title, col[1], clampf(size.x * 0.066, 60.0, 104.0), tones[0], tones[1], _tall())
	words.add_child(_word)
	if line != "":
		_label(line, 18, UITheme.TEXT, side).name = "ResultLine"
	_feat_row = HFlowContainer.new()
	_feat_row.name = "ResultFeats"
	_feat_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_feat_row.visible = false
	_feat_row.add_theme_constant_override("h_separation", 10)
	_feat_row.add_theme_constant_override("v_separation", 8)
	if _tall():
		_feat_row.alignment = FlowContainer.ALIGNMENT_CENTER
	words.add_child(_feat_row)
	_build_stats(col[1])
	_build_buttons(actions)

func _label(text, points, colour, side) -> Label:
	var l = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", UITheme.fs(points))
	l.add_theme_color_override("font_color", colour)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.horizontal_alignment = side
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = column(size)[1]
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_child(l)
	return l

# What the battle came to: a row of plates, a big number over its words each.
func _build_stats(room):
	if stats.is_empty():
		return
	var row = HBoxContainer.new()
	row.name = "ResultStats"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	words.add_child(row)
	var tone = Color("#d98d86") if _lost() else UITheme.GOLD
	for s in stats:
		var p = PanelContainer.new()
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.custom_minimum_size.x = floor((min(room, 560.0) - 10.0 * (stats.size() - 1)) / stats.size())
		var box = UITheme.plate(Color(0.075, 0.095, 0.21, 0.82), Color(0.03, 0.04, 0.10, 0.88), Color(tone, 0.16), Color(tone, 0.6), 9)
		p.add_theme_stylebox_override("panel", box.margins(6, 8))
		row.add_child(p)
		var v = VBoxContainer.new()
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_theme_constant_override("separation", -2)
		p.add_child(v)
		var n = Label.new()
		n.text = str(s[0])
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UITheme.heading(n, 30, Color("#fff3d6"), 0, 700)
		v.add_child(n)
		var w = Label.new()
		w.text = s[1]
		w.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UITheme.heading(w, 12, UITheme.DIM, 1, 600)
		v.add_child(w)
		_tiles.append([n, int(s[0])])

# A feat for the chips row (DOUBLE KILL, FLAWLESS...); the same word twice is kept once.
func add_feat(text, sub = ""):
	if str(text) == "":
		return
	for f in feats:
		if f["text"] == str(text):
			return
	feats.append({"text": str(text), "sub": str(sub)})
	if on_feat.is_valid():
		on_feat.call(str(text), str(sub))
	var tone = Color("#8ff0de") if text == "FLAWLESS" else UITheme.GOLD_BRIGHT
	var p = PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box = UITheme.plate(Color(tone.darkened(0.72), 0.9), Color(tone.darkened(0.86), 0.92), Color(tone, 0.55), tone, 8)
	box.shadow_color = Color(tone, 0.22)
	box.shadow_size = 8
	p.add_theme_stylebox_override("panel", box.margins(16, 6))
	var v = VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", -2)
	p.add_child(v)
	var t = Label.new()
	t.text = str(text)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.heading(t, 19, tone, 2, 700)
	v.add_child(t)
	if str(sub) != "":
		var l = Label.new()
		l.text = str(sub)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", UITheme.fs(13))
		l.add_theme_color_override("font_color", UITheme.TEXT)
		v.add_child(l)
	_feat_row.add_child(p)
	_feat_row.visible = true

func _build_buttons(actions):
	if actions.is_empty():
		return
	var gap = Control.new()
	gap.custom_minimum_size.y = 4
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_child(gap)
	buttons = HFlowContainer.new()
	buttons.name = "ResultButtons"
	buttons.add_theme_constant_override("h_separation", 14)
	buttons.add_theme_constant_override("v_separation", 10)
	if _tall():
		buttons.alignment = FlowContainer.ALIGNMENT_CENTER
	buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_child(buttons)
	for a in actions:
		var b = Button.new()
		var main = a.size() > 2 and a[2]
		b.name = "Result_" + str(a[0]).to_lower().replace(" ", "_")
		if main:
			UITheme.primary(b)
		var f = UITheme.ui_font(600, 2)
		if f != null:
			b.add_theme_font_override("font", f)
		b.add_theme_font_size_override("font_size", UITheme.fs(20 if main else 16))
		b.text = str(a[0])
		b.custom_minimum_size = Vector2(250 if main else 158, 60 if main else 52)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if _tall():
			b.custom_minimum_size.x = 280 if main else 170
		if a[1] is Callable and a[1].is_valid():
			b.pressed.connect(a[1])
		else:
			b.disabled = true
		buttons.add_child(b)

# The table as the last move left it, and back.
func _build_board_button():
	_board = Button.new()
	_board.name = "SeeBoard"
	_board.text = "See the board"
	_board.set_meta("chip", true)
	_board.custom_minimum_size = Vector2(150, 44)
	add_child(_board)
	_board.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_board.offset_left = -174
	_board.offset_right = -24
	_board.offset_top = 20
	_board.offset_bottom = 64
	_board.pressed.connect(show_board)

func show_board():
	var hide_all = stage.visible
	stage.visible = not hide_all
	words.visible = not hide_all
	_show_under(hide_all)
	_board.text = "Back to the result" if hide_all else "See the board"

# How far the screen has arrived, 0 to 1: the words come in from the left and the numbers count up.
func arrive(k: float):
	var ease_k = 1.0 - pow(1.0 - clampf(k / 0.6, 0.0, 1.0), 3.0)
	words.modulate.a = ease_k
	if not _tall():
		words.position.x = column(size)[0] - 46.0 * (1.0 - ease_k)
	_word.shine(k)
	for t in _tiles:
		t[0].text = str(int(round(t[1] * clampf((k - 0.15) / 0.7, 0.0, 1.0))))
	if k >= 1.0 and stage.visible:
		_show_under(false)

func _exit_tree():
	_show_under(true)   # (the backdrop lives on under the next screen)

func _show_under(on: bool):
	for c in _under:
		if c != null and is_instance_valid(c):
			c.visible = on

const ARRIVE = 1.1   # seconds
func arrive_in(tween: Tween):
	arrive(0.0)
	tween.tween_method(arrive, 0.0, 1.0, ARRIVE)
