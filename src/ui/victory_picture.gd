extends Control
# A won run as one picture to keep and share (Thomas, 2026-12-25): the champion in the form the run reached, the name
# the run earned, the road, the best hit with the card that dealt it, a few numbers, the final deck and the run code.
# It draws a run history entry (run_recap.history_entry + run_story.keep), so the end page and any won run in
# Battles > Runs make the same picture. Everything is drawn here in fixed pixels, never in the page's letter sizes, so
# a phone and a PC save the same picture. share_win.gd shows it, saves it and hands it to other apps.
#
# facts(entry, db) is what it says and shows (pure, tested); shape "tall" (a phone's and a feed's 4:5) or "wide"
# (16:9, a PC's). Pictures load on worker threads: finished() once a drawing with all of them has been shown.
const UITheme = preload("res://src/ui/ui_theme.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const RunStory = preload("res://src/progression/run_story.gd")
const RunRecords = preload("res://src/progression/run_records.gd")
const Prestige = preload("res://src/progression/prestige.gd")
const WORDMARK = "res://assets/logo/wordmark.png"
const SIZES = {"tall": Vector2(1080, 1350), "wide": Vector2(1920, 1080)}
const NIGHT = Color("#070a16")
const ART = Vector2(704, 905)   # the shape of a card's picture
const TILE_ASPECT = 0.76        # a deck tile's width / height
const TILE_MIN = 54.0           # tiles never get narrower: what does not fit is counted instead
const TILE_MAX = 118.0

var shape = "tall"
var told = {}          # facts() of the run
var mark = null        # the wordmark (a drawing does not keep a picture in memory by itself)
var waiting = false    # the last drawing still missed a picture (it draws itself again when that one is in)
var drawn_at = -1      # the frame of the last drawing that had everything

# ---------- what the picture says ----------
static func can_show(entry) -> bool:
	return typeof(entry) == TYPE_DICTIONARY and str(entry.get("status", "")) == "won" and str(entry.get("champion_card", "")) != ""

static func facts(entry: Dictionary, db) -> Dictionary:
	var t = entry.get("totals", {})
	var name = RunStory.first_name(str(entry.get("champion_name", "")))
	var form = str(entry.get("form", ""))
	if not db.cards.has(form):
		form = str(entry.get("champion_card", ""))
	var both = db.cards.has(str(entry.get("partner_form", "")))   # two champions on one adventure (src/adventure/pair_run.gd)
	if both:
		name += " & " + RunStory.first_name(str(db.champions.get(str(entry.get("partner", "")), {}).get("name", "")))
	var stats = [["BATTLES WON", str(int(t.get("won", 0)))], ["ROUNDS", str(int(t.get("rounds", 0)))], ["NEXUS DAMAGE", str(int(t.get("dealt", 0)))]]
	if int(entry.get("seconds", 0)) > 0:
		stats.append(["TIME", RunRecords.clock(int(entry["seconds"]))])
	else:
		stats.append(["FOES FELLED", str(int(t.get("kills", 0)))])
	var deck = []
	var cards = 0
	for e in entry.get("deck", []):
		if db.cards.has(str(e.get("id", ""))):   # (a pack that is off now takes its cards along)
			deck.append(e)
			cards += int(e.get("n", 1))
	return {"name": name, "epithet": str(entry.get("epithet", "")) if str(entry.get("epithet", "")) != "" else "the Victorious",
		"art": str(db.art_file(form)) if db.cards.has(form) else "", "art2": str(db.art_file(str(entry["partner_form"]))) if both else "", "road": str(entry.get("adventure_name", "")),
		"stars": 0 if entry.get("nightmare", false) else clampi(int(entry.get("difficulty", 0)), 0, 10),
		"tags": tags(entry), "hit": hit(entry, db), "stats": stats, "deck": deck, "cards": cards,
		"rims": deck.map(func(e): return rim_of(db.cards[str(e["id"])])),
		"files": deck.map(func(e): return str(db.art_file(str(e["id"])))),
		"code": str(entry.get("code", "")),
		"date": date_of(int(entry.get("time", 0)))}

static func tags(entry: Dictionary) -> Array:
	var out = []
	if entry.get("nightmare", false) and int(entry.get("difficulty", 0)) > 0:
		out.append("NIGHTMARE %d" % int(entry["difficulty"]))
	if int(entry.get("ascent", 0)) > 0:
		out.append("ASCENT %d" % int(entry["ascent"]))
	if int(entry.get("prestige", 0)) > 0:
		out.append(Prestige.tier_name(entry["prestige"]).to_upper() + " PRESTIGE")
	if int(entry.get("floor", 0)) > 1:
		out.append("FLOOR %d" % int(entry["floor"]))
	return out

# The biggest single hit: {"dmg", "name" (the card or power that dealt it, "" unknown), "file", "line"}; {} = none kept.
static func hit(entry: Dictionary, db) -> Dictionary:
	var h = entry.get("best_hit", {})
	var dmg = int(h.get("dmg", 0)) if typeof(h) == TYPE_DICTIONARY else 0
	if dmg <= 0:   # a run from before the hits were kept has its number only
		dmg = int(entry.get("totals", {}).get("best_hit", 0))
		h = {}
	if dmg <= 0:
		return {}
	var from = str(h.get("from", ""))
	var id = from.substr(from.find(":") + 1)
	var what = (db.cards.get(id, {}) if from.begins_with("card:") else db.powers.get(id, {})) if from != "" else {}
	var line = ""
	if str(h.get("foe", "")) != "":
		line = "against %s" % str(h["foe"])
		if int(h.get("round", 0)) > 0:
			line += ", round %d" % int(h["round"])
	return {"dmg": dmg, "name": str(what.get("name", "")), "file": RunStory.picture(db, from) if not what.is_empty() else "", "line": line}

static func rim_of(card: Dictionary) -> Color:
	return Color("#ffd36a") if card.get("champion", false) else CardWidget.RARITY_GEMS.get(str(card.get("rarity", "")), Color("#7f88a8")).darkened(0.15)

static func date_of(time: int) -> String:
	if time <= 0:
		return ""
	var d = Time.get_datetime_dict_from_unix_time(time + int(Time.get_time_zone_from_system().get("bias", 0)) * 60)
	return "%d %s %d" % [d["day"], ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"][int(d["month"]) - 1], d["year"]]

# What goes with the picture when it is sent to somebody.
static func caption(entry: Dictionary, db) -> String:
	var f = facts(entry, db)
	var out = "%s %s beat %s in Realmsworn." % [f["name"], f["epithet"], f["road"] if f["road"] != "" else "the road"]
	if not f["hit"].is_empty():
		out += " Best hit: %d." % f["hit"]["dmg"]
	if f["code"] != "":
		out += " Play the same run with code %s" % f["code"]
	return out

# ---------- the deck's tiles ----------
# How `n` tiles fill a room: {"cols", "rows", "tile" (Vector2), "shown"}. The biggest tiles that let all of them in;
# when even the smallest do not fit, the last place counts the rest ("+n").
static func deal(n: int, room: Vector2, gap := 8.0) -> Dictionary:
	var best = {"cols": 0, "rows": 0, "tile": Vector2.ZERO, "shown": 0}
	if n <= 0:
		return best
	for rows in range(1, 13):
		var h = (room.y - gap * (rows - 1)) / rows
		var w = min(h * TILE_ASPECT, TILE_MAX)
		if w < TILE_MIN:
			break
		var cols = int(floor((room.x + gap) / (w + gap)))
		var need = int(ceil(float(n) / rows))
		if cols < need:   # a little narrower may let them all in with these rows
			var tight = (room.x - gap * (need - 1)) / need
			if tight >= TILE_MIN:
				w = tight
				cols = need
		var shown = min(n, cols * rows)
		if shown > best["shown"] or (shown == best["shown"] and w >= best["tile"].x * 0.9):   # (as big, or nearly: more rows fill the room)
			best = {"cols": min(cols, need) if shown == n else cols, "rows": rows, "tile": Vector2(w, w / TILE_ASPECT), "shown": shown}
	if best["shown"] < n and best["shown"] > 0:
		best["shown"] -= 1   # the last place says how many more
	return best

# ---------- drawing ----------
func setup(entry: Dictionary, db, new_shape := "tall") -> Control:
	told = facts(entry, db)
	shape = new_shape if SIZES.has(new_shape) else "tall"
	size = SIZES[shape]
	custom_minimum_size = size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	return self

func _draw():
	waiting = false
	if told.is_empty():
		return
	draw_rect(Rect2(Vector2.ZERO, size), NIGHT)
	if shape == "wide":
		_wide()
	else:
		_tall()
	drawn_at = -1 if waiting else Engine.get_frames_drawn()
	# a thin gold frame, as the game's own panels have
	draw_rect(Rect2(Vector2.ZERO, size).grow(-14), Color(UITheme.GOLD, 0.55), false, 2.0)
	for c in [Vector2(14, 14), Vector2(size.x - 14, 14), Vector2(14, size.y - 14), size - Vector2(14, 14)]:
		_diamond(c, 9, UITheme.GOLD_BRIGHT)

# Everything is in and on the viewport's picture.
func finished() -> bool:
	return drawn_at >= 0 and Engine.get_frames_drawn() > drawn_at + 1

func _tall():
	_hero(Rect2(0, 0, size.x, 860), 0.5, 800.0)
	_fade(Rect2(0, 380, size.x, 480), Color(NIGHT, 0.0), NIGHT)
	_fade(Rect2(0, 0, size.x, 170), Color(NIGHT, 0.75), Color(NIGHT, 0.0))
	_wordmark(Rect2(40, 36, 300, 58))
	var y = 44.0
	for t in told["tags"]:
		_tag(t, Vector2(size.x - 44 - _tag_width(t), y))
		y += 46
	_title(size.x / 2.0, 622, size.x - 110)
	_hit(Rect2(48, 800, 540, 186))
	_stats(Rect2(612, 800, 420, 186), 2)
	_deck(Rect2(48, 1002, size.x - 96, 270))
	_foot(Rect2(48, 1282, size.x - 96, 34))

func _wide():
	_hero(Rect2(0, 0, 1000, size.y), 0.42, 840.0)
	_fade_side(Rect2(560, 0, 440, size.y), Color(NIGHT, 0.0), NIGHT)
	_fade(Rect2(0, size.y - 260, 1000, 260), Color(NIGHT, 0.0), Color(NIGHT, 0.8))
	_wordmark(Rect2(52, size.y - 122, 380, 73))
	var x = 880.0
	var w = size.x - x - 56.0
	var tagged = not told["tags"].is_empty()
	_title(x + w / 2.0, 172 if tagged else 200, w)
	if tagged:
		_tags_row(x + w / 2.0, 338)
	_hit(Rect2(x, 408, 540, 196))
	_stats(Rect2(x + 564, 408, w - 564, 196), 2)
	_deck(Rect2(x, 634, w, 340))
	_foot(Rect2(x, 1000, w, 34))

# The champion: its picture big and sharp in the middle of `r`, melting at both sides into a soft, wide copy of itself.
func _hero(r: Rect2, at: float, wide: float):
	if told["art"] == "":
		return
	var soft = _picture(told["art"], 200)
	if soft != null:
		_cover(soft, r, 0.12, Color(0.62, 0.64, 0.74))
	if told["art2"] != "":   # two champions share the room, each melting into the other
		for i in range(2):
			var mid = r.position.x + r.size.x * at + (i - 0.5) * minf(r.size.x * 0.46, wide * 0.6)
			_figure(told[["art", "art2"][i]], r, mid, minf(wide, r.size.x * 0.62), r.size.x * 0.3)
		return
	_figure(told["art"], r, r.position.x + r.size.x * at, wide)

# One champion's picture round the line `cx`, no further than `reach` to each side (0 = all of it), melting at its sides.
func _figure(file: String, r: Rect2, cx: float, wide: float, reach := 0.0):
	var art = _picture(file, ART.x)
	if art == null:
		return
	var h = wide * ART.y / ART.x
	var top = 0.0
	if h < r.size.y:   # never a gap below: the picture fills the room's height
		h = r.size.y
		wide = h * ART.x / ART.y
	elif h > r.size.y:
		top = (h - r.size.y) * minf(CardWidget.art_focus(file, art, wide / r.size.y), 0.35)
	var x = cx - wide / 2.0
	var melt = 0.2
	var side = maxf(0.0, 0.5 - reach / wide) if reach > 0.0 else 0.0
	var cuts = [side, side + melt, 1.0 - side - melt, 1.0 - side]
	var edge = x + wide * side <= 0.0   # it touches the edge: nothing to melt into there
	if edge:
		cuts[1] = side + 0.0001
	for i in range(3):
		var a = cuts[i]
		var b = cuts[i + 1]
		var ca = Color(1, 1, 1, 0.0 if i == 0 and not edge else 1.0)
		var cb = Color(1, 1, 1, 0.0 if i == 2 else 1.0)
		var v0 = top / h
		var v1 = (top + r.size.y) / h
		draw_polygon(PackedVector2Array([Vector2(x + wide * a, r.position.y), Vector2(x + wide * b, r.position.y), Vector2(x + wide * b, r.end.y), Vector2(x + wide * a, r.end.y)]),
			PackedColorArray([ca, cb, cb, ca]), PackedVector2Array([Vector2(a, v0), Vector2(b, v0), Vector2(b, v1), Vector2(a, v1)]), art)

# VICTORY, the name the run earned and the road it won.
func _title(cx: float, y: float, w: float):
	var big = UITheme.display(900, 10)
	_line(big, "VICTORY", Vector2(cx, y), 112, UITheme.GOLD_BRIGHT, 0, w, 10)
	var half = minf(w / 2.0, 330.0)
	for side in [-1, 1]:
		var from = Vector2(cx + side * 26, y + 27)
		draw_polyline_colors(PackedVector2Array([from, from + Vector2(side * (half - 26), 0)]), PackedColorArray([UITheme.GOLD, Color(UITheme.GOLD, 0.0)]), 2.0, true)
	_diamond(Vector2(cx, y + 27), 8, UITheme.GOLD)
	_line(UITheme.display(700, 1), "%s %s" % [told["name"], told["epithet"]], Vector2(cx, y + 90), 56, Color.WHITE, 0, w, 8)
	var f = UITheme.ui_font(500, 1)
	var road = str(told["road"])
	var stars = int(told["stars"])
	var room = w - (stars * 28 + 16 if stars > 0 else 0)
	var px = _fit(f, road, 30, room)
	var tw = _width(f, road, px)
	var whole = tw + (stars * 28 + 16 if stars > 0 else 0)
	_line(f, road, Vector2(cx - whole / 2.0, y + 138), px, UITheme.TEXT, -1, room, 6)
	for i in range(stars):
		_star(Vector2(cx - whole / 2.0 + tw + 16 + 14 + i * 28, y + 127), 12, UITheme.GOLD_BRIGHT)

# The best hit: the card that dealt it, the number and whom it struck.
func _hit(r: Rect2):
	_panel(r)
	var h = told["hit"]
	if h.is_empty():
		_caption("BEST HIT", r.position + Vector2(24, 36))
		_line(UITheme.ui_font(500, 0), "Won without a blow to a Nexus.", r.position + Vector2(24, 84), 24, UITheme.DIM, -1, r.size.x - 48)
		return
	var x = r.position.x + 24
	if h["file"] != "":
		var pic = Rect2(r.position + Vector2(14, 14), Vector2((r.size.y - 28) * 0.82, r.size.y - 28))
		draw_rect(pic, Color(0.05, 0.06, 0.11))
		var tex = _picture(h["file"], pic.size.x * 2)
		if tex != null:
			_cover(tex, pic, CardWidget.art_focus(h["file"], tex, pic.size.x / pic.size.y))
		draw_rect(pic, Color(UITheme.GOLD, 0.9), false, 2.0)
		x = pic.end.x + 22
	var w = r.end.x - x - 18
	_caption("BEST HIT", Vector2(x, r.position.y + 38))
	_line(UITheme.display(900, 0), str(h["dmg"]), Vector2(x, r.position.y + 112), 84, Color("#ff8a5c"), -1, w, 8)
	var y = r.position.y + 144
	if h["name"] != "":
		_line(UITheme.ui_font(700, 0), h["name"], Vector2(x, y), 25, Color.WHITE, -1, w)
		y += 26
	if h["line"] != "":
		_line(UITheme.ui_font(500, 0), h["line"], Vector2(x, y), 19, UITheme.DIM, -1, w)

func _stats(r: Rect2, cols: int):
	_panel(r)
	var cell = Vector2(r.size.x / cols, r.size.y / ceil(told["stats"].size() / float(cols)))
	for i in range(told["stats"].size()):
		var s = told["stats"][i]
		var c = r.position + Vector2((i % cols + 0.5) * cell.x, (i / cols + 0.5) * cell.y)
		_line(UITheme.display(700, 0), s[1], c + Vector2(0, 8), 42, Color.WHITE, 0, cell.x - 20)
		_line(UITheme.ui_font(600, 1), s[0], c + Vector2(0, 32), 16, UITheme.GOLD, 0, cell.x - 16)
	draw_line(r.position + Vector2(cell.x, 22), r.position + Vector2(cell.x, r.size.y - 22), UITheme.HAIR_BRIGHT, 1.0)
	draw_line(r.position + Vector2(22, cell.y), r.position + Vector2(r.size.x - 22, cell.y), UITheme.HAIR_BRIGHT, 1.0)

func _deck(r: Rect2):
	var n = told["deck"].size()
	if n == 0:
		return
	_caption("FINAL DECK", r.position + Vector2(2, 22))
	_line(UITheme.ui_font(600, 0), "%d cards" % told["cards"], Vector2(r.end.x - 2, r.position.y + 22), 20, UITheme.DIM, 1, 260)
	var gap = 8.0
	var room = Rect2(r.position + Vector2(0, 36), r.size - Vector2(0, 36))
	var d = deal(n, room.size, gap)
	var step = d["tile"] + Vector2(gap, gap)
	room.position.y += (room.size.y - ceil(float(min(n, d["cols"] * d["rows"])) / d["cols"]) * step.y + gap) / 2.0
	for i in range(d["shown"] + (1 if d["shown"] < n else 0)):
		var row = i / int(d["cols"])
		var in_row = min(int(d["cols"]), min(n, int(d["cols"]) * int(d["rows"])) - row * int(d["cols"]))
		var left = room.position.x + (room.size.x - (in_row * step.x - gap)) / 2.0
		var tile = Rect2(Vector2(left + (i % int(d["cols"])) * step.x, room.position.y + row * step.y), d["tile"])
		if i == d["shown"]:
			_panel(tile)
			_line(UITheme.ui_font(700, 0), "+%d" % (n - d["shown"]), tile.get_center() + Vector2(0, 9), 26, UITheme.TEXT, 0, tile.size.x - 6)
		else:
			_tile(tile, i)

func _tile(r: Rect2, i: int):
	var e = told["deck"][i]
	draw_rect(r, Color(0.05, 0.06, 0.11))
	var file = told["files"][i]
	var tex = _picture(file, r.size.x * 1.3) if file != "" else null
	if tex != null:
		_cover(tex, r, CardWidget.art_focus(file, tex, r.size.x / r.size.y))
	var rim = told["rims"][i]
	draw_rect(r.grow(-1), rim, false, 2.0)
	if int(e.get("n", 1)) > 1:
		var f = UITheme.ui_font(700, 0)
		var px = int(clampf(r.size.x * 0.24, 17, 24))
		var s = "x%d" % int(e["n"])
		var w = _width(f, s, px)
		draw_rect(Rect2(r.end.x - w - 12, r.end.y - px - 6, w + 10, px + 4), Color(0.02, 0.02, 0.05, 0.86))
		_line(f, s, Vector2(r.end.x - w - 7, r.end.y - 7), px, Color("#fff3d8"))

func _foot(r: Rect2):
	var f = UITheme.ui_font(500, 0)
	var y = r.position.y + 24
	if told["code"] != "":
		var lead = "Play the same run:"
		_line(f, lead, Vector2(r.position.x + 2, y), 20, UITheme.DIM)
		_line(UITheme.ui_font(700, 1), told["code"], Vector2(r.position.x + 12 + _width(f, lead, 20), y), 21, UITheme.GOLD_BRIGHT, -1, r.size.x - 420)
	_line(f, told["date"], Vector2(r.end.x - 2, y), 20, UITheme.DIM, 1, 240)

# ---------- small parts ----------
func _tag_width(t: String) -> float:
	return _width(UITheme.ui_font(700, 1), t, 20) + 28

func _tag(t: String, at: Vector2):
	var r = Rect2(at, Vector2(_tag_width(t), 38))
	draw_style_box(UITheme.box(Color(0.03, 0.04, 0.09, 0.78), Color(UITheme.GOLD, 0.8), 1, 19), r)
	_line(UITheme.ui_font(700, 1), t, Vector2(r.get_center().x, at.y + 26), 20, UITheme.GOLD_BRIGHT, 0)

func _tags_row(cx: float, y: float):
	var whole = told["tags"].reduce(func(w, t): return w + _tag_width(t) + 12, -12.0)
	var x = cx - whole / 2.0
	for t in told["tags"]:
		_tag(t, Vector2(x, y))
		x += _tag_width(t) + 12

func _wordmark(r: Rect2):
	if mark == null:
		mark = load(WORDMARK)
	if mark != null:
		draw_texture_rect(mark, r, false)

func _panel(r: Rect2):
	draw_style_box(UITheme.box(Color(0.075, 0.095, 0.19, 0.86), UITheme.HAIR_BRIGHT, 1, 12), r)

func _caption(text: String, at: Vector2):
	_line(UITheme.ui_font(700, 2), text, at, 20, UITheme.GOLD)

func _picture(file: String, width: float) -> Variant:
	var tex = CardWidget.texture_for(self, file, width)
	if tex == null and CardWidget.pending_art:
		waiting = true
	return tex

# `tex` filling `r`, cut round `focus` (0 = its top, 1 = its bottom).
func _cover(tex, r: Rect2, focus := 0.5, tint := Color.WHITE):
	var ts = tex.get_size()
	var cut = r.size / max(r.size.x / ts.x, r.size.y / ts.y)
	draw_texture_rect_region(tex, r, Rect2(Vector2((ts.x - cut.x) / 2, (ts.y - cut.y) * focus), cut), tint)

func _fade(r: Rect2, top: Color, bottom: Color):
	draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([top, top, bottom, bottom]))

func _fade_side(r: Rect2, left: Color, right: Color):
	draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([left, right, right, left]))

func _diamond(c: Vector2, r: float, tone: Color):
	draw_colored_polygon(PackedVector2Array([c - Vector2(0, r), c + Vector2(r, 0), c + Vector2(0, r), c - Vector2(r, 0)]), tone)

func _star(c: Vector2, r: float, tone: Color):
	var pts = PackedVector2Array()
	for i in range(10):
		pts.append(c + Vector2.from_angle(-PI / 2 + PI * i / 5.0) * (r if i % 2 == 0 else r * 0.42))
	draw_colored_polygon(pts, tone)

func _width(f, text: String, px: int) -> float:
	return f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x if f != null else 0.0

# The biggest letters up to `px` that keep `text` within `w`.
func _fit(f, text: String, px: int, w: float) -> int:
	while px > 14 and _width(f, text, px) > w:
		px -= 1
	return px

# One line of text on the base line `at`: side -1 from there, 0 around it, 1 up to it; shrunk to fit `w`; `shade` puts
# a dark soft edge round it, for letters over a picture.
func _line(f, text: String, at: Vector2, px: int, tone: Color, side := -1, w := 0.0, shade := 0):
	if f == null or text == "":
		return
	if w > 0.0:
		px = _fit(f, text, px, w)
	var tw = _width(f, text, px)
	var from = at - Vector2(tw * (side + 1) / 2.0, 0)
	if shade > 0:
		draw_string_outline(f, from + Vector2(0, 3), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, shade, Color(0.01, 0.015, 0.05, 0.55))
	draw_string(f, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, tone)
