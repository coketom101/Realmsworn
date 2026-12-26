extends RefCounted
# Everything about taking two champions that is on a menu page (Thomas, 2026-12-25): the page where a partner is chosen
# (screen "partner"), the block that says what the pair is (world map, "Get ready" page), and which partner goes along
# next. One champion stays the usual way to play: a partner is only there when you ask for one.
#   rules      src/adventure/pair_run.gd
#   synergy    src/content/pair_synergy.gd (the letter on every portrait here is how well that champion goes with yours,
#              not its power)
const UITheme = preload("res://src/ui/ui_theme.gd")
const PairSynergy = preload("res://src/content/pair_synergy.gd")
const RatingParts = preload("res://src/ui/rating_parts.gd")
const RunExtras = preload("res://src/adventure/run_extras.gd")
const TeamUI = preload("res://src/ui/team_ui.gd")
const LazyList = preload("res://src/ui/lazy_list.gd")
const Favourites = preload("res://src/progression/favourites.gd")
const ArtTile = preload("res://src/ui/art_tile.gd")
const ChampionPortrait = preload("res://src/ui/champion_portrait.gd")

const KEY = "travel_pair"   # profile: {"lead", "second"}, the partner that goes along until you choose otherwise
const RECOMMENDED = 6
const WHAT = "Both bring their whole deck, relics and star powers, and one of them is always in your opening hand. They split the adventure's XP, no support champions join on the road, and the enemies are tougher."

var menus
var ui
var lead = ""
var second = ""
var adventure = ""
var done = Callable()   # func(partner id, "" = travel alone)
var back = Callable()
var must = false        # a mode for two: "alone" is no choice
var by_match = true     # the list's order: best synergy first, else by name
var _ratings = {}       # partner -> rating with `lead`
var _panel = null
var _flow = null
var _count = null
var _scroll = null

func _init(menu_screens):
	menus = menu_screens
	ui = menus.ui

# ---------- which partner goes along ----------
# The partner this champion travels with next ("" = alone): the one you chose, while both can still go.
static func partner_of(ui, champ: String, adventure_id := "") -> String:
	var kept = ui.profile.get(KEY, {}) if ui.profile != null else {}
	if kept.get("lead", "") != champ or not ui.pairs_on():
		return ""
	var who = str(kept.get("second", ""))
	return who if ui.why_not_partner(champ, who, adventure_id) == "" else ""

static func remember(ui, champ: String, partner: String):
	if partner == "":
		ui.profile.erase(KEY)
	else:
		ui.profile[KEY] = {"lead": champ, "second": partner}
	ui.save_profile()

# The champions that could go with `champ`: yours, and allowed on that adventure.
static func choices(ui, champ: String, adventure_id := "") -> Array:
	return ui.db.champions.keys().filter(func(id): return id != champ and ui.why_not_partner(champ, id, adventure_id) == "")

static func rating(ui, a: String, b: String) -> Dictionary:
	return PairSynergy.rate(ui.db, a, b, ui.progression.active_constellation(a), ui.progression.active_constellation(b))

# ---------- the page ----------
func open(champ: String, now: String, adventure_id: String, on_done: Callable, on_back: Callable, needs_one := false):
	lead = champ
	adventure = adventure_id
	done = on_done
	back = on_back
	must = needs_one
	_ratings = {}
	var ids = choices(ui, lead, adventure)
	for id in ids:
		_ratings[id] = rating(ui, lead, id)
	second = now if ids.has(now) else (_ranked(ids)[0] if not ids.is_empty() else "")
	show()

func _ranked(ids: Array) -> Array:
	var out = ids.duplicate()
	out.sort_custom(func(a, b): return _ratings[a]["score"] > _ratings[b]["score"] or (_ratings[a]["score"] == _ratings[b]["score"] and a < b))
	return out

func show():
	ui.screen = "partner"
	menus.selected_champion = lead
	var page = menus._header("Choose a partner", true, back)
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var upright = menus.upright_pages()
	var cols = VBoxContainer.new() if upright else HBoxContainer.new()
	cols.name = "PartnerColumns"
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 10 if upright else 14)
	page.add_child(cols)
	_panel = PanelContainer.new()
	_panel.name = "PairPanel"
	_panel.add_theme_stylebox_override("panel", UITheme.glass(false, 14))
	if not upright:
		_panel.custom_minimum_size.x = 360.0 if UITheme.phone_pages else 420.0
	cols.add_child(_panel)
	_fill_panel()
	var right = PanelContainer.new()
	right.name = "PartnerPanel"
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_theme_stylebox_override("panel", UITheme.glass(false, 10))
	cols.add_child(right)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	right.add_child(v)
	var all = choices(ui, lead, adventure)
	if all.size() > RECOMMENDED:
		_count = menus._champion_filter_bar(v, all, _fill_list, UITheme.phone_pages)
	else:
		_count = null
	_scroll = ScrollContainer.new()
	_scroll.name = "PartnerScroll"
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(_scroll)
	_flow = HFlowContainer.new()
	_flow.name = "PartnerGrid"
	_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_flow.add_theme_constant_override("h_separation", 12)
	_flow.add_theme_constant_override("v_separation", 10)
	_scroll.add_child(_flow)
	_fill_list()
	ui.render_count += 1

# ---------- the pair you are looking at ----------
func _fill_panel():
	for k in _panel.get_children():
		_panel.remove_child(k)
		k.queue_free()
	var upright = menus.upright_pages()
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_panel.add_child(v)
	if second == "":
		var none = ui._add_label(v, "You need a second champion before two can travel together. Champion pages say how each one joins you.", 14, UITheme.TEXT)
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		return
	var room = v
	if not upright:   # what there is to say may be long: it scrolls, the button under it stays
		var scroll = ScrollContainer.new()
		scroll.name = "PairScroll"
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		v.add_child(scroll)
		room = VBoxContainer.new()
		room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		room.add_theme_constant_override("separation", 8)
		scroll.add_child(room)
	var r = _ratings.get(second, rating(ui, lead, second))
	if upright:
		var row = HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		room.add_child(row)
		row.add_child(faces(ui, lead, second, r["tier"], 128.0))
		var words = VBoxContainer.new()
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.add_theme_constant_override("separation", 4)
		row.add_child(words)
		_names(words)
		synergy_line(ui, words, r)
	else:
		room.add_child(faces(ui, lead, second, r["tier"], 150.0 if UITheme.phone_pages else (206.0 if ui.size.y < 900 else 264.0)))   # (264: the panel's whole width)
		_names(room)
		synergy_line(ui, room, r)
	reasons(ui, room, r, 2 if upright else 4)   # (a named pair's bonus is a line of its own below)
	for line in extras(ui, lead, second):
		var l = ui._add_label(room, line, 13, UITheme.GOLD)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not upright:
		var what = ui._add_label(room, WHAT, 12, UITheme.DIM)
		what.name = "PairWhat"
		what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var foot = HBoxContainer.new()
	foot.add_theme_constant_override("separation", 8)
	v.add_child(foot)
	if not must:
		var alone = ui._add_button(foot, "TRAVEL ALONE", choose.bind(""))
		alone.name = "TravelAlone"
		alone.custom_minimum_size.y = 56 if UITheme.phone_pages else 48
		alone.tooltip_text = "%s goes on their own" % PairSynergy.short_name(ui.db, lead)
	var go = UITheme.primary(ui._add_button(foot, "GO TOGETHER", choose.bind(second)))
	go.name = "TravelTogether"
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go.custom_minimum_size.y = 56 if UITheme.phone_pages else 48

func _names(parent):
	var t = ui._add_label(parent, "%s & %s" % [PairSynergy.short_name(ui.db, lead), PairSynergy.short_name(ui.db, second)], 18)
	t.name = "PairNames"
	UITheme.heading(t, 18, UITheme.GOLD_BRIGHT, 1, 700)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func choose(who: String):
	ui.sfx("click")
	done.call(who)

func pick(who: String):
	second = who
	ui.sfx("click")
	ui.sfx("champ:" + str(ui.db.champions[who]["card"]))
	_fill_panel()
	for w in _flow.find_children("Partner_*", "Button", true, false):   # the chosen one is lit
		var ring = w.get_node_or_null("Chosen")
		if ring != null:
			w.remove_child(ring)
			ring.queue_free()
		if w.get_meta("partner") == who:
			_light(w)

static func _light(w):
	var ring = Ring.new()
	ring.name = "Chosen"
	ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	w.add_child(ring)

# ---------- the list ----------
func _fill_list():
	if not is_instance_valid(_flow):
		return
	for k in _flow.get_children():
		_flow.remove_child(k)
		k.queue_free()
	var all = choices(ui, lead, adventure)
	var ids = menus.shown_champions(all) if _count != null else all
	menus._count_line(_count, ids.size(), all.size())
	if _count == null or (ids.size() == all.size() and all.size() > RECOMMENDED):   # (a search looks for somebody else)
		var best = _ranked(all).slice(0, RECOMMENDED)
		if not best.is_empty():
			_heading("Best with %s" % PairSynergy.short_name(ui.db, lead))
			for id in best:
				LazyList.slot(_flow, _tile() + Vector2(0, 22), _card.bind(id))
		if all.size() > RECOMMENDED:
			_heading("Everyone else", true)
		ids = ids.filter(func(id): return not best.has(id))
	elif not ids.is_empty():
		_heading("Found", true)
	if by_match:
		ids = _ranked(ids)
	for id in ids:
		LazyList.slot(_flow, _tile() + Vector2(0, 22), _card.bind(id))
	if all.is_empty() or (ids.is_empty() and _count != null and menus.champion_query != ""):
		ui._add_label(_flow, "No champion matches.", 13, UITheme.DIM)

# The list's own width, and portraits that fill it from edge to edge (as the champion list's do).
func _room() -> float:
	return max(300.0, menus.page_w() - (_panel.custom_minimum_size.x + 14.0 if not menus.upright_pages() else 0.0) - 46.0)

func _tile() -> Vector2:
	var base = ChampionPortrait.SIZE
	var n = max(1, int(floor((_room() + 12.0) / (base.x + 12.0))))
	var w = clamp(floor((_room() - 12.0 * (n - 1)) / n), base.x, base.x * 1.25)
	return Vector2(w, round(w * base.y / base.x))

func _heading(text, order := false):
	var row = HBoxContainer.new()
	row.custom_minimum_size.x = _room()
	_flow.add_child(row)
	var l = UITheme.caption(ui._add_label(row, text.to_upper(), 13))
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if order:
		var b = UITheme.chip(ui._add_button(row, "Best match first" if by_match else "Your usual order", _toggle_order), by_match)
		b.name = "PartnerOrder"
		b.set_meta("chip", true)
		b.tooltip_text = "Press to change the order: by how well they go together, or favourites first and the order chosen above"

func _toggle_order():
	by_match = not by_match
	ui.sfx("click")
	_fill_list()

func _card(slot, id):
	var c = ui.db.champions[id]
	var r = _ratings[id]
	var holder = VBoxContainer.new()
	holder.add_theme_constant_override("separation", 2)
	slot.add_child(holder)
	var w = ChampionPortrait.new().setup(c["name"], ui.db.art_file(c["card"]), ui.progression.level(id), ui.progression.stars(id), false).with_region(str(c.get("region", "")))
	menus.prestige_portrait(w, id)
	w.win_best = {}
	w.rating = r["tier"]   # (their synergy, not their power)
	w.favourite = Favourites.has(ui.profile, id)
	w.name = "Partner_" + id.replace(":", "_")
	w.set_meta("partner", id)
	w.custom_minimum_size = _tile()
	w.set_meta("zoom_card", c["card"])
	w.tooltip_text = "%s\nSynergy with %s: %s, %.1f of 10\n%s" % [c["name"], PairSynergy.short_name(ui.db, lead), r["tier"], r["score"],
		"\n".join(PackedStringArray(r["reasons"].map(func(x): return x["text"])))]
	w.pressed.connect(pick.bind(id))
	holder.add_child(w)
	if id == second:
		_light(w)
	var line = ui._add_label(holder, "SYNERGY %.1f" % r["score"], 11)
	UITheme.heading(line, 11, RatingParts.TIER_COLOURS[r["tier"]], 1, 600)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

# ---------- parts other pages use ----------
# The two of them side by side with their synergy's letter where they meet. `h` = height.
static func faces(ui, a: String, b: String, tier: String, h: float, press_a := Callable(), press_b := Callable()) -> Control:
	var box = Control.new()
	box.name = "PairFaces"
	var w = round(h * 0.72)
	box.custom_minimum_size = Vector2(w * 2 + 6, h)
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.add_child(row)
	for id in [a, b]:
		var c = ui.db.champions[id]
		var p = ArtTile.new()   # (cut at the face: at this size a whole portrait shows no one)
		p.face = true
		p.setup("", [], ui.db.art_file(c["card"]))
		p.name = "PairFace%d" % row.get_child_count()
		p.set_meta("compact", true)
		p.set_meta("zoom_card", c["card"])
		p.custom_minimum_size = Vector2(w, h)
		p.tooltip_text = c["name"]
		var press = press_a if id == a else press_b
		p.pressed.connect(press if press.is_valid() else func(): ui.open_card_zoom(ui._card_info(c["card"])))   # (else: their card, big)
		row.add_child(p)
	if tier != "":
		var s = RatingParts.TierBadge.new()
		s.name = "PairTier"
		s.letter = tier
		var side = clampf(h * 0.32, 26.0, 58.0)
		s.size = Vector2(side, side)
		s.position = Vector2(w + 3 - side / 2.0, h - side * 0.98)
		s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(s)
	return box

# "SYNERGY  9.4 / 10" with a bar.
static func synergy_line(ui, parent, r: Dictionary):
	var row = HBoxContainer.new()
	row.name = "PairSynergy"
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	var tone = RatingParts.TIER_COLOURS[r["tier"]]
	var l = ui._add_label(row, "SYNERGY %s" % r["tier"], 14)
	UITheme.heading(l, 14, tone, 1, 700)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	var bar = RatingParts.Bar.new()
	bar.share = r["score"] / 10.0
	bar.colour = tone
	row.add_child(bar)
	var n = ui._add_label(row, "%.1f / 10" % r["score"], 13, UITheme.TEXT)
	n.autowrap_mode = TextServer.AUTOWRAP_OFF

static func reasons(ui, parent, r: Dictionary, most: int):
	for x in r["reasons"].filter(func(e): return e["kind"] != "duo").slice(0, most):
		var l = ui._add_label(parent, x["text"], 13, UITheme.DIM if x["kind"] in ["apart", "slow"] else UITheme.TEXT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

# What else the two have together, a line each: their Team Ultimate and their duo bonus.
static func extras(ui, a: String, b: String) -> Array:
	var out = []
	if ui.team_on():
		var move = TeamUI.pair(ui.db, ui.db.champions[a], ui.db.champions[b])
		if not move.is_empty():
			out.append("Team Ultimate, %s: %s It charges faster for a sworn pair." % [move["name"], move["text"]])
	var duo = RunExtras.duo_for(ui.db, a, b)
	if duo != null:
		out.append("Duo bonus, %s: %s" % [duo["name"], ui.menus._duo_text(duo)])
	return out

# The pair in two lines above a START button: who they are, their synergy, and what is different from going alone.
static func block(ui, parent, a: String, b: String, change: Callable):
	const TERMS = "Both decks, relics and star powers. Half the XP each, no support champions, tougher enemies."
	if UITheme.phone_pages and not UITheme.upright:   # little height: the two and their synergy stand bottom left
		var line = ui._add_label(parent, "With %s. %s" % [PairSynergy.short_name(ui.db, b), TERMS], 12, UITheme.TEXT)
		line.name = "PairBlock"
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		return
	var r = rating(ui, a, b)
	var box = PanelContainer.new()
	box.name = "PairBlock"
	box.add_theme_stylebox_override("panel", UITheme.glass(false, 8))
	parent.add_child(box)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	row.add_child(faces(ui, a, b, r["tier"], 64.0))
	var v = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_theme_constant_override("separation", 2)
	row.add_child(v)
	synergy_line(ui, v, r)
	var l = ui._add_label(v, TERMS, 12, UITheme.TEXT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if change.is_valid():
		var hit = ui._add_button(box, "", change)
		hit.name = "PairBlockOpen"
		hit.set_meta("no_lift", true)
		hit.tooltip_text = "See why, or change the partner"
		for st in ["normal", "focus"]:
			hit.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		for st in ["hover", "pressed", "hover_pressed"]:
			hit.add_theme_stylebox_override(st, UITheme.box(Color(UITheme.GOLD, 0.06), Color(UITheme.GOLD, 0.55), 1, 10))

class Ring extends Control:
	func _init():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw():
		draw_rect(Rect2(Vector2.ZERO, size).grow(-1.5), UITheme.GOLD_BRIGHT, false, 3.0)
		draw_rect(Rect2(Vector2.ZERO, size).grow(-5), Color(UITheme.GOLD, 0.4), false, 1.0)
