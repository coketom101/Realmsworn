extends RefCounted
# The Weekly Cache screen (main menu > CACHE): this week's embers and tiers, the caches sealed at the end of past
# weeks waiting to be opened, and relic picks from opened caches. The rules live in src/progression/vault.gd.
const UITheme = preload("res://src/ui/ui_theme.gd")
const StatIcon = preload("res://src/ui/stat_icon.gd")
const Medal = preload("res://src/ui/stop_medal.gd")
const RowParts = preload("res://src/ui/row_parts.gd")
const Chest = preload("res://src/ui/drama/reward_chest.gd")
const XpResults = preload("res://src/ui/xp_results.gd")
const RewardReveal = preload("res://src/ui/reward_reveal.gd")
const TILE_GAP = 12
const TILE_MIN_W = 300.0   # a tier tile; fewer columns below it (two at least, so six tiers make three rows)
const EMBER = Color("#ff9a4a")
const EMBER_WORDS = {"battles_won": "Battle won", "elites_won": "Elite beaten", "bosses_won": "Boss beaten",
	"adventures_won": "Adventure won", "nightmares_won": "Nightmare won", "modes_won": "Mode won"}

var ui
var menus
var _just_opened = false
var last_opened = {}   # what the last Open paid (shown once, read by tests)

func _init(main_ui, menu_screens):
	ui = main_ui
	menus = menu_screens

func show():
	var v = ui.vault()
	var now = ui.local_now()
	v.refresh(now)
	ui.save_profile()
	var rules = v.rules()
	ui.screen = "cache"
	var page = menus.hub_page("Collection", "collection", "cache")
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	var box = VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 10)
	scroll.add_child(box)
	ui._add_label(box, "Your cache fills with embers as you play adventures and modes this week. When the week turns over it is sealed with every tier you reached, and waits here for you to open it.", 15, UITheme.DIM)
	# picks waiting from opened caches come first
	for i in range(min(1, v.pending().size())):
		_relic_pick(box, v, v.pending()[0])
	if not last_opened.is_empty():
		var got = ui._add_label(box, "OPENED", 13)
		UITheme.heading(got, 13, UITheme.GOLD_BRIGHT, 3, 800)
		XpResults._tile_row(ui, box, XpResults.currency_tiles(last_opened.get("currencies", {})), UITheme.upright, UITheme.upright)
	# sealed caches waiting to be opened come before this week's
	if not v.sealed().is_empty():
		box.add_child(UITheme.SectionTitle.new("Sealed caches", str(v.sealed().size())))
		for i in range(v.sealed().size()):
			_sealed_tile(box, v, i)
		box.add_child(UITheme.SectionTitle.new("This week"))
	# this week: the embers, the track of tiers and the time left (UI pass 52: was a bar and text lines)
	var tiers = rules["tiers"]
	_week_panel(box, v, tiers, now)
	var grid = GridContainer.new()
	grid.name = "CacheTiers"
	grid.columns = tier_columns(menus.page_w())
	grid.add_theme_constant_override("h_separation", TILE_GAP)
	grid.add_theme_constant_override("v_separation", TILE_GAP)
	box.add_child(grid)
	for i in range(tiers.size()):
		_tier_tile(grid, i, tiers[i], v)
	# how embers are earned, as chips
	var how = HFlowContainer.new()
	how.name = "CacheEmbersHow"
	how.add_theme_constant_override("h_separation", 8)
	how.add_theme_constant_override("v_separation", 6)
	box.add_child(how)
	var cap = ui._add_label(how, "EMBERS FOR", 11)
	UITheme.heading(cap, 11, UITheme.CAPTION, 2, 700)
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for k in rules["points"]:
		_chip(how, "%s  +%d" % [EMBER_WORDS.get(k, str(k).replace("_", " ").capitalize()), int(rules["points"][k])])
	ui.render_count += 1

# Tier tiles a row for a page this wide.
static func tier_columns(page_w: float) -> int:
	return clampi(int(floor((page_w - 20.0 + TILE_GAP) / (TILE_MIN_W + TILE_GAP))), 2, 3)

func _week_panel(box, v, tiers, now):
	var panel = PanelContainer.new()
	panel.name = "CacheWeek"
	var plate = UITheme.panel_box(12)
	plate.corner = Color(EMBER, 0.85)
	panel.add_theme_stylebox_override("panel", plate)
	box.add_child(panel)
	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	panel.add_child(col)
	var top = HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	col.add_child(top)
	top.add_child(StatIcon.make("spark", 30, EMBER))
	var n = ui._add_label(top, str(v.points()), 30)
	UITheme.heading(n, 30, UITheme.GOLD_BRIGHT, 1, 800)
	n.name = "CacheEmbers"
	var word = ui._add_label(top, "EMBERS THIS WEEK", 12)
	UITheme.heading(word, 12, UITheme.CAPTION, 2, 700)
	word.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	word.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var left = ui._add_label(top, "SEALS IN " + menus._duration(v.seconds_left(now)).to_upper(), 12)
	UITheme.heading(left, 12, UITheme.DIM, 2, 700)
	left.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var track = TierTrack.new()
	track.name = "CacheTrack"
	track.points = v.points()
	for t in tiers:
		track.marks.append(int(t["points"]))
	track.custom_minimum_size = Vector2(0, 38 if UITheme.phone_pages else 44)
	col.add_child(track)
	var next = v.to_next()
	var line = ui._add_label(col, ("%d embers to tier %d." % [next, v.tier() + 1]) if next > 0 else "Every tier reached this week!", 14, UITheme.GOLD)
	line.name = "CacheNext"

func _tier_tile(grid, i, t, v):
	var reached = v.points() >= int(t["points"])
	var next = not reached and v.tier() == i
	var p = PanelContainer.new()
	p.name = "CacheTier%d" % i
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb = UITheme.glass(reached, 10)
	if next:
		sb.border_color = Color(EMBER, 0.85)
		sb.set_border_width_all(2)
	elif not reached:
		sb.bg_color = Color(0.04, 0.05, 0.12, 0.8)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	p.add_theme_stylebox_override("panel", sb)
	grid.add_child(p)
	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	p.add_child(col)
	var head = HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	col.add_child(head)
	head.add_child(RowParts.mark(i + 1, reached, 34.0, UITheme.GOLD if reached else (EMBER if next else Color("#5a688f"))))
	var name_l = ui._add_label(head, "TIER %d" % (i + 1), 17)
	UITheme.heading(name_l, 17, UITheme.GOLD_BRIGHT if reached else (UITheme.TEXT if next else UITheme.DIM), 3, 800)
	var narrow = UITheme.upright and UITheme.phone_pages   # two tiles a row on 600: the embers go on a line of their own
	var need = ui._add_label(head if not narrow else col, "%d embers" % int(t["points"]), 12)
	need.add_theme_color_override("font_color", UITheme.FAINT)
	need.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var gap = Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(gap)
	var state = ui._add_label(head, "REACHED" if reached else ("NEXT" if next else ""), 11)
	UITheme.heading(state, 11, UITheme.READY if reached else EMBER, 2, 800)
	state.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for tile in XpResults.currency_tiles(t.get("rewards", {})):
		_reward_line(col, tile[0], UITheme.counted(tile[1], str(tile[2]).to_lower()), reached or next)
	if typeof(t.get("relic_choice")) == TYPE_DICTIONARY:
		var rc = t["relic_choice"]
		_reward_line(col, "relic", "Choose 1 of %d %s+ relics" % [int(rc.get("count", 3)), str(rc.get("min_rarity", "common"))], reached or next)

func _reward_line(col, kind, text, lit):
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	col.add_child(row)
	var icon = StatIcon.make(kind, 18 if UITheme.phone_pages else 20)
	icon.modulate.a = 1.0 if lit else 0.55
	row.add_child(icon)
	var l = ui._add_label(row, text, 14 if UITheme.phone_pages else 15, UITheme.TEXT if lit else UITheme.DIM)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _sealed_tile(box, v, i):
	var e = v.sealed()[i]
	var p = PanelContainer.new()
	p.name = "CacheSealed%d" % i
	p.add_theme_stylebox_override("panel", UITheme.glass(true, 10))
	box.add_child(p)
	var row = HBoxContainer.new() if not UITheme.upright else VBoxContainer.new()
	row.add_theme_constant_override("separation", 14 if not UITheme.upright else 8)
	p.add_child(row)
	var words = VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 4)
	row.add_child(words)
	var title = ui._add_label(words, "%s  -  TIER %d" % [v.week_label(e["week"]).to_upper(), int(e["tier"])], 15)
	UITheme.heading(title, 15, UITheme.GOLD_BRIGHT, 2, 800)
	var c = v.contents(int(e["tier"]))
	var flow = HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 14)
	flow.add_theme_constant_override("v_separation", 4)
	words.add_child(flow)
	ui._add_label(flow, UITheme.counted(int(e["points"]), "embers"), 14, UITheme.FAINT)
	for tile in XpResults.currency_tiles(c["currencies"]):
		_icon_count(flow, tile[0], UITheme.counted(tile[1], str(tile[2]).to_lower()))
	if not c["relic_choices"].is_empty():
		_icon_count(flow, "relic", UITheme.counted(c["relic_choices"].size(), "relic picks"))
	var b = ui._add_button(row, "Open", _on_open.bind(i))
	b.name = "Open%d" % i
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UITheme.primary(b)

func _icon_count(parent, kind, text):
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	parent.add_child(row)
	row.add_child(StatIcon.make(kind, 16))
	ui._add_label(row, text, 14, UITheme.TEXT)

func _chip(parent, text):
	var p = PanelContainer.new()
	var sb = UITheme.box(Color(0.04, 0.05, 0.12, 0.75), Color(EMBER, 0.35), 1, 8)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	p.add_theme_stylebox_override("panel", sb)
	parent.add_child(p)
	ui._add_label(p, text, 12, UITheme.TEXT).autowrap_mode = TextServer.AUTOWRAP_OFF

func _relic_pick(box, v, options):
	box.add_child(UITheme.SectionTitle.new("Choose a relic", "%d waiting" % v.pending().size()))
	var row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 22)
	box.add_child(row)
	var faces = []
	for i in range(options.size()):
		var id = options[i]
		var info = ui.adventure_ui.power_info(id) if ui.adventure_ui != null else {"id": id, "name": id, "kind": "spell", "type": "power", "text": ""}
		var face = ui._card_widget(row, info, "playable", Vector2(170, 238), false, _on_pick.bind(i), ui.db.relics[id]["text"])
		face.name = "RelicPick%d" % i
		faces.append(face)
		if ui.progression.owned(id) > 0:
			face.tooltip_text = "You own this relic: it would turn into " + _bundle(ui.progression.duplicate_value(id)) + "."
	if _just_opened and ui.is_inside_tree():   # straight out of the chest: they turn over like an adventure's rewards
		var steps = RewardReveal.plan(options.map(func(id): return str(ui.db.relics[id].get("rarity", "common"))), ui.effects_level())
		RewardReveal.hold(faces, steps)
		RewardReveal.play(faces, steps, ui)

func _on_open(i):
	if ui.chest_on():
		Chest.show_over(ui, "Tier %d cache" % int(ui.vault().sealed()[i]["tier"]), _open.bind(i))
	else:
		ui.sfx("chest")
		_open(i)

func _open(i):
	last_opened = ui.vault().open_sealed(i)
	ui.save_profile()
	_just_opened = true
	show()
	_just_opened = false

func _on_pick(i):
	ui.sfx("gem")
	var got = ui.vault().choose_relic(i)
	ui.message = "" if got == null or got.is_empty() else "Already owned: converted into " + _bundle(got) + "."
	ui.save_profile()
	show()

static func _bundle(b):
	var parts = []
	for k in b:
		parts.append("%d %s%s" % [int(b[k]), str(k).replace("_", " "), "s" if k == "free_level" and int(b[k]) > 1 else ""])
	return ", ".join(PackedStringArray(parts)) if not parts.is_empty() else "nothing"

# The week's ember track: a bar with a numbered stop for each tier (lit once reached).
class TierTrack extends Control:
	var points = 0
	var marks = []
	func _draw():
		if marks.is_empty():
			return
		var Theme_ = preload("res://src/ui/ui_theme.gd")
		var r = min(18.0, size.y / 2.0 - 2.0)
		var top = float(marks[-1])
		var x0 = r + 1.0
		var x1 = size.x - r - 1.0
		var y = size.y / 2.0
		draw_rect(Rect2(x0, y - 4, x1 - x0, 8), Color(0, 0, 0, 0.55))
		draw_rect(Rect2(x0, y + 3, x1 - x0, 1), Color(1, 1, 1, 0.12))
		var fill = clamp(float(points) / max(1.0, top), 0.0, 1.0)
		draw_rect(Rect2(x0, y - 4, (x1 - x0) * fill, 8), Color("#ff9a4a"))
		draw_rect(Rect2(x0, y - 4, (x1 - x0) * fill, 3), Color(1, 0.85, 0.6, 0.6))
		var f = Theme_.ui_font(600, 0)
		if f == null:
			f = ThemeDB.fallback_font
		for i in range(marks.size()):
			var x = x0 + (x1 - x0) * float(marks[i]) / max(1.0, top)
			var lit = points >= int(marks[i])
			Medal.draw(self, Vector2(x, y), r, 3.0, Theme_.GOLD if lit else Color("#5a688f"), Color("#5a3a12") if lit else Color("#101840"))
			var fsz = int(r * 1.1)
			draw_string(f, Vector2(x - r, y + fsz * 0.36), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, fsz,
				Theme_.GOLD_BRIGHT if lit else Theme_.DIM)
