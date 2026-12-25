extends Control
# The VS intro before a battle (Realmsworn 2.0, astralab's layout and timings, our own drawing): the screen
# splits into two halves with a gold seam, each half showing its side's region picture, its name, region
# badges and its two champions; a VS diamond lands on the seam and GOES FIRST pops under whoever attacks first.
# After about five seconds (or a click) the halves slide away. Timings: docs/designs/astralab_ui_research.md.
#
#   plan(db, info, first) -> pure data for each side {name, deck, champions, regions, picture} (tested)
#   setup(ui, info, first) builds it; play() runs the animation (only inside the scene tree).
const SceneBackdrop = preload("res://src/ui/scene_backdrop.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const DeckBanner = preload("res://src/ui/deck_banner.gd")
const RegionArt = preload("res://src/content/region_art.gd")
const Motion = preload("res://src/ui/astral_motion.gd")

# A ranked foe's half gets a stamp over its name that slams down after the diamond (game feel round 7, from the
# engagement thread: elites got tougher and their arrival looked like any battle's).
const RANKS = {"elite": ["ELITE", Color("#ffb85a")], "boss": ["BOSS", Color("#ff6a5a")], "giant": ["GIANT", Color("#ff8a4a")], "monster": ["BOUNTY", Color("#a9e27c")], "rival": ["RIVAL", Color("#a9c2ff")], "echo": ["ECHO", Color("#74e6f0")], "risk": ["DOUBLE OR NOTHING", Color("#ff9a5c")]}
const STAMP_AT = 1.0      # seconds into the intro the stamp lands (the cards have risen by then)
const STAMP_FALL = 0.2
const HOLD = 5.0          # astralab starts leaving after about five seconds
const LEAVE = 0.75
const MISSION = Color("#ffcf7a")

var sides = []            # plan() output
var first = 0
var halves = []
var pictures = []
var names = []
var badges = []
var cards = []
var first_pill = null
var seam = null
var diamond = null
var tall = false          # upright: the halves are stacked
var _leaving = false
var stamp = null          # the ELITE / BOSS stamp on a ranked foe's half (null for a plain battle)
var _shake = null
var _ui = null            # the game (main.gd), for its sounds
# A dark veil behind the halves (2026-12-12, game feel): while they swept in, the gap between them showed the map
# fading out over the battle's opening hand. It darkens first and goes with the halves.
var veil = null
const VEIL_ALPHA = 0.9
const VEIL_IN = 0.15

# What each side shows. info = {"names": [a, b], "decks": [id, id]} as Play local sets main.intro, or
# {"sides": [{name, label, cards | deck, picture}, ...]} for adventure battles (main._run_intro): champions and
# regions come from the side's cards, the picture from its first region unless the side names one.
static func plan(db, info: Dictionary, first_side: int) -> Array:
	var out = []
	var regions_of = {}
	for cid in db.champions:
		regions_of[str(db.champions[cid].get("card", ""))] = str(db.champions[cid].get("region", ""))
	for side in range(2):
		var given = info["sides"][side] if info.has("sides") and info["sides"].size() > side else {}
		var deck_id = str(given.get("deck", info.get("decks", ["", ""])[side])) if not given.has("cards") else ""
		var deck = db.decks.get(deck_id, {})
		var cards_in = []
		if given.has("cards"):
			for c in given["cards"]:
				var b = db.base_of(str(c))
				if not cards_in.has(b):
					cards_in.append(b)
		else:
			cards_in = deck.get("cards", {}).keys()
			cards_in.sort()
		var champs = []
		for c in given.get("champions", []):
			if db.cards.has(c) and not champs.has(c):
				champs.append(c)
		for c in cards_in:
			if db.cards.has(c) and db.cards[c].get("champion", false) and champs.size() < 2 and not champs.has(c):
				champs.append(c)
		if champs.is_empty():   # a deck with no champion (most adventure foes) shows its two biggest units
			var units = cards_in.filter(func(c): return db.cards.has(c) and str(db.cards[c].get("type", "")) == "unit")
			units.sort_custom(func(a, b): return [int(db.cards[a].get("cost", 0)), a] > [int(db.cards[b].get("cost", 0)), b])
			champs = units.slice(0, 2)
		var regions = []
		for c in champs:
			var r = regions_of.get(c, str(db.cards[c].get("region", "")))
			if r != "" and not regions.has(r):
				regions.append(r)
		var picture = str(given.get("picture", ""))
		if picture == "" and not regions.is_empty():
			picture = RegionArt.find(regions[0], 1 + side)
		if picture == "" and not champs.is_empty():
			picture = db.art_file(champs[0])
		var nm = str(given.get("name", info.get("names", ["Player 1", "Player 2"])[side]))
		var rank = str(given.get("kind", ""))
		out.append({"name": nm, "deck": str(given.get("label", deck.get("name", deck_id))),
			"champions": champs if not given.get("alone", false) else [], "alone": bool(given.get("alone", false)), "regions": regions, "picture": picture, "first": side == first_side,
			"rank": rank if RANKS.has(rank) else ""})
	return out

func setup(ui, info: Dictionary, first_side: int) -> Control:
	name = "VsIntro"
	_ui = ui
	first = first_side
	sides = plan(ui.db, info, first_side)
	z_index = 50
	mouse_filter = Control.MOUSE_FILTER_STOP
	var w = max(size.x, 1.0)
	var h = max(size.y, 1.0)
	veil = ColorRect.new()
	veil.name = "Veil"
	veil.color = Color(0.02, 0.02, 0.04, VEIL_ALPHA)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.size = Vector2(w, h)
	add_child(veil)
	# an upright phone stacks the halves, the enemy's over yours, as they sit on the table; else they are side by side
	tall = h > w * 1.1
	var hw = w if tall else w / 2.0
	var hh = h / 2.0 if tall else h
	var top = hh * 0.17 if tall else h * 0.13
	for s in range(2):
		var half = Control.new()
		half.name = "Half%d" % s
		half.clip_contents = true
		half.mouse_filter = Control.MOUSE_FILTER_IGNORE
		half.size = Vector2(hw, hh)
		half.position = home_of(s)
		add_child(half)
		halves.append(half)
		var pic = Picture.new()
		pic.path = sides[s]["picture"]
		pic.size = half.size
		pic.pivot_offset = half.size / 2.0
		pic.toward_seam = 0.0 if tall else (1.0 if s == 0 else -1.0)
		if s == 1 and typeof(info.get("night")) == TYPE_DICTIONARY:   # their ground by moonlight (src/adventure/day_night.gd)
			pic.modulate = SceneBackdrop.NIGHT_TINT
		half.add_child(pic)
		pictures.append(pic)
		var cx = hw / 2.0
		if sides[s]["alone"]:   # a giant: its name at the foot of its painting, and nothing in front of it
			_giant_title(half, str(sides[s]["name"]), hw, hh, str(sides[s]["rank"]))
			continue
		var name_size = fit_size(str(sides[s]["name"]).to_upper(), 46, hw - 40.0)
		var nm = ui._add_label(half, sides[s]["name"].to_upper(), name_size)
		UITheme.heading(nm, name_size, Color("#f3e6c4") if s == 0 else Color("#e6ecf8"), 4, 700)
		nm.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
		nm.add_theme_constant_override("outline_size", 6)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.autowrap_mode = TextServer.AUTOWRAP_OFF
		nm.clip_text = true
		nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		nm.size = Vector2(hw - 40, 64)
		nm.position = Vector2(20, top)
		names.append(nm)
		var bd = Badges.new()
		bd.regions = sides[s]["regions"]
		bd.size = Vector2(hw, 30)
		bd.position = Vector2(0, top + 70)
		bd.mouse_filter = Control.MOUSE_FILTER_IGNORE
		half.add_child(bd)
		badges.append(bd)
		var ch = sides[s]["champions"]
		var ch_h = clamp(hh * (0.44 if tall else 0.5), 160.0, 560.0)
		var ch_w = ch_h * 0.46
		var gap = 12.0
		var row_w = ch.size() * ch_w + max(ch.size() - 1, 0) * gap
		var side_cards = []
		for i in range(ch.size()):
			var holder = Control.new()
			holder.size = Vector2(ch_w, ch_h + 26)
			holder.pivot_offset = Vector2(ch_w / 2.0, ch_h / 2.0)
			holder.position = Vector2(cx - row_w / 2.0 + i * (ch_w + gap), top + 112)
			holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
			half.add_child(holder)
			var card = CardWidget.new()
			var cinfo = ui._card_info(ch[i])
			cinfo["art_only"] = true
			card.setup(cinfo)
			card.size = Vector2(ch_w, ch_h)
			card.custom_minimum_size = card.size
			card.mouse_filter = Control.MOUSE_FILTER_IGNORE
			holder.add_child(card)
			var rim = Rim.new()
			rim.size = card.size
			rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
			holder.add_child(rim)
			var cn = ui._add_label(holder, str(ui.db.cards[ch[i]].get("name", "")).to_upper(), 11, Color("#c9cfe2"))
			UITheme.heading(cn, 11, Color("#c9cfe2"), 2, 600)
			cn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			cn.clip_text = true
			cn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			# A name keeps to its own picture's column, so two long names side by side never run into each other
			# (2.0 sweep: "Sandstorm Sorcerer" lay over "Bearer of the Golden Disc"); a long one takes two lines.
			var name_w = name_width(ch.size(), ch_w, gap)
			cn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if ch.size() > 1 else TextServer.AUTOWRAP_OFF
			cn.max_lines_visible = 2
			cn.size = Vector2(name_w, 36 if ch.size() > 1 else 20)
			cn.position = Vector2((ch_w - name_w) / 2.0, ch_h + 6)
			side_cards.append(holder)
		cards.append(side_cards)
		if sides[s]["rank"] != "":
			_stamp(half, sides[s]["rank"], cx, max(8.0, top - 58))
		if sides[s]["first"]:
			_goes_first(half, cx, top + 112 + ch_h + (50 if ch.size() > 1 else 40))
	seam = Seam.new()
	var seam_l = w if tall else h
	seam.size = Vector2(24, seam_l)
	seam.pivot_offset = Vector2(12, seam_l / 2.0)
	seam.position = Vector2(w / 2.0, h / 2.0) - seam.pivot_offset
	seam.rotation = PI / 2.0 if tall else 0.0
	seam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(seam)
	diamond = Diamond.new()
	diamond.name = "VsDiamond"
	diamond.size = Vector2(112, 112)
	diamond.pivot_offset = diamond.size / 2.0
	diamond.position = Vector2(w / 2.0 - 56, h * 0.5 - 56)
	diamond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(diamond)
	# A portent (src/adventure/portents.gd): one rule both sides play under, named under the VS diamond.
	var portent = info.get("portent", {})
	var kind = ["PORTENT", Color("#7fd6ff")]
	# or a living battlefield (src/engine/battlefield.gd) or a wild monster (src/engine/monster.gd): only ever one
	for other in [["battlefield", "LIVING BATTLEFIELD", Color("#ffb070")], ["monster", "WILD MONSTER", Color("#9be86a")]]:
		var line = info.get(other[0], {})
		if typeof(line) == TYPE_DICTIONARY and not line.is_empty():
			portent = line
			kind = [other[1], other[2]]
	if typeof(portent) == TYPE_DICTIONARY and str(portent.get("name", "")) != "":
		_rule_line("PortentLine", "%s: %s\n%s" % [kind[0], str(portent["name"]).to_upper(), str(portent.get("text", ""))], kind[1], w, h)
	# A battle with a mission (src/adventure/missions.gd): what wins it besides the enemy Nexus. (Never with a portent.)
	var mission = info.get("mission", {})
	if typeof(mission) == TYPE_DICTIONARY and str(mission.get("name", "")) != "":
		_rule_line("MissionLine", "MISSION: %s\n%s and you win" % [str(mission["name"]).to_upper(), str(mission.get("short", ""))], MISSION, w, h)
	# A battle at night (src/adventure/day_night.gd), above the VS diamond: it can come with any of the others.
	var night = info.get("night", {})
	if typeof(night) == TYPE_DICTIONARY and str(night.get("name", "")) != "":
		var nl = _rule_line("NightLine", "NIGHT: %s\n%s" % [str(night["name"]).to_upper(), str(night.get("text", ""))], Color("#b9c6ff"), w, h)
		nl.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		nl.position.y = h * 0.5 - 140
	gui_input.connect(func(e): if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed: leave(true))
	return self

func _goes_first(half: Control, cx: float, y: float):
	first_pill = Pill.new()
	first_pill.name = "GoesFirst"
	first_pill.text = "GOES FIRST"
	first_pill.size = Vector2(130, 28)
	first_pill.pivot_offset = first_pill.size / 2.0
	first_pill.position = Vector2(cx - 65, y)
	first_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	half.add_child(first_pill)

# ELITE, BOSS or GIANT, over the enemy's name.
func _stamp(half: Control, rank: String, cx: float, y: float):
	stamp = Stamp.new()
	stamp.name = "RankStamp"
	stamp.text = RANKS[rank][0]
	stamp.colour = RANKS[rank][1]
	stamp.size = Vector2(220, 46)
	stamp.pivot_offset = stamp.size / 2.0
	stamp.position = Vector2(cx - 110, y)
	stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	half.add_child(stamp)

# A giant's title: the stamp, its name in big letters and what it is called under it ("Karghul, the Walking Siege").
func _giant_title(half: Control, full: String, hw: float, hh: float, rank := "giant"):
	var y = hh * (0.5 if tall else 0.68)
	_stamp(half, rank, hw / 2.0, y - 58)
	var said = full.split(", ", true, 1)
	for i in range(said.size()):
		var words = said[i].to_upper()
		var fs = fit_size(words, 60 if i == 0 else 26, hw - 40.0)
		var l = _ui._add_label(half, words, fs)
		UITheme.heading(l, fs, Color("#ffe2c0") if i == 0 else Color("#ffb98a"), 4, 700)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		l.add_theme_constant_override("outline_size", 8)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.size = Vector2(hw - 40, 74 if i == 0 else 36)
		l.position = Vector2(20, y + (0 if i == 0 else 70))
		if i == 0:
			names.append(l)
	cards.append([])
	if first == 1:
		_goes_first(half, hw / 2.0, y - 96)

# A rule of this battle, under the VS diamond.
func _rule_line(id: String, text: String, colour: Color, w: float, h: float) -> Label:
	var pl = _ui._add_label(self, text, 18, colour)
	pl.name = id
	pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	pl.add_theme_constant_override("outline_size", 6)
	pl.size = Vector2(min(w - 40.0, 720.0), 70)
	pl.position = Vector2((w - pl.size.x) / 2.0, h * 0.5 + 70)
	pl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return pl

# Where a side's half stands, and where it waits off the screen.
func home_of(s: int) -> Vector2:
	if tall:
		return Vector2(0, size.y / 2.0 if s == 0 else 0.0)
	return Vector2(s * size.x / 2.0, 0)

func away_of(s: int) -> Vector2:
	if tall:
		return Vector2(0, size.y if s == 0 else -size.y / 2.0)
	return Vector2(-size.x / 2.0 if s == 0 else size.x, 0)

# The biggest letters, up to `most`, that show the whole of a name in `room`.
static func fit_size(text: String, most: int, room: float) -> int:
	var f = UITheme.display(700, 4)
	if f == null:
		return most
	var w = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, most).x + 8.0
	return most if w <= room else max(18, int(most * room / w))

# The arrival, the hold and the exit (astralab's numbers).
func play():
	if not is_inside_tree():
		return
	var t = create_tween().set_parallel(true)
	veil.modulate.a = 0.0
	t.tween_property(veil, "modulate:a", 1.0, VEIL_IN)
	for s in range(2):
		Motion.prop(t, halves[s], "position", away_of(s), home_of(s), 0.6, Motion.SLIDE_IN)
	for p in pictures:
		Motion.prop(t, p, "scale", Vector2(1.12, 1.12), Vector2.ONE, 7.0, Motion.SLIDE_IN)
	Motion.prop(t, seam, "scale", Vector2(1, 0), Vector2.ONE, 0.5, Motion.SLIDE_IN, 0.25)
	diamond.modulate.a = 0.0
	t.tween_property(diamond, "modulate:a", 1.0, 0.2).set_delay(0.45)
	Motion.prop(t, diamond, "scale", Vector2(2.2, 2.2), Vector2.ONE, 0.45, Motion.OVERSHOOT, 0.45)
	for nm in names:
		nm.modulate.a = 0.0
		t.tween_property(nm, "modulate:a", 1.0, 0.5).set_delay(0.45)
		Motion.prop(t, nm, "position", nm.position + Vector2(0, 18), nm.position, 0.5, Motion.SLIDE_IN, 0.45)
	for b in badges:
		b.modulate.a = 0.0
		t.tween_property(b, "modulate:a", 1.0, 0.4).set_delay(0.6)
	for side_cards in cards:
		for i in range(side_cards.size()):
			var c = side_cards[i]
			c.modulate.a = 0.0
			t.tween_property(c, "modulate:a", 1.0, 0.3).set_delay(0.8 + i * 0.08)
			Motion.prop(t, c, "scale", Vector2(0.86, 0.86), Vector2.ONE, 0.55, Motion.OVERSHOOT, 0.8 + i * 0.08)
	if first_pill != null:
		first_pill.modulate.a = 0.0
		t.tween_property(first_pill, "modulate:a", 1.0, 0.2).set_delay(1.5)
		Motion.prop(t, first_pill, "scale", Vector2(0.6, 0.6), Vector2.ONE, 0.45, Motion.OVERSHOOT, 1.5)
	var cues = [[0.0, "vs_whoosh"], [0.45, "vs_impact"], [0.8, "rise"], [1.5, "kw_pop"]]
	if stamp != null:
		# the rank stamp falls from big onto the half, which jolts under it, with the heaviest thud
		stamp.modulate.a = 0.0
		t.tween_property(stamp, "modulate:a", 1.0, STAMP_FALL * 0.5).set_delay(STAMP_AT - STAMP_FALL)
		t.tween_property(stamp, "scale", Vector2.ONE, STAMP_FALL).from(Vector2.ONE * 2.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).set_delay(STAMP_AT - STAMP_FALL)
		t.tween_callback(_jolt.bind(stamp.get_parent())).set_delay(STAMP_AT)
		cues.append([STAMP_AT, "land_3"])
	# sounds: the halves sweep in, the diamond lands, the cards rise, GOES FIRST pops
	for cue in cues:
		t.tween_callback(_sfx.bind(cue[1])).set_delay(cue[0])
	# its own timer: the 7 s picture zoom in the tween above must not hold the exit back
	create_tween().tween_callback(leave.bind(false)).set_delay(HOLD)

# The stamped half shakes a few pixels and settles back where it was.
func _jolt(half):
	if not is_instance_valid(half) or _leaving:
		return
	var home = half.position
	_shake = create_tween()
	for k in [Vector2(9, 5), Vector2(-7, -3), Vector2(4, 2), Vector2(-2, -1)]:
		_shake.tween_property(half, "position", home + k, 0.045)
	_shake.tween_property(half, "position", home, 0.06)

# How wide a picture's name may be: alone it may reach well past its picture, in a row it stops short of the
# next name.
static func name_width(count, card_w, gap) -> float:
	return card_w + 90.0 if count <= 1 else card_w + gap - 4.0

func _sfx(sound_name):
	if _ui != null and is_instance_valid(_ui) and _ui.has_method("sfx"):
		_ui.sfx(sound_name)

# The halves slide back out the way they came (a click hurries it).
func leave(hurry: bool):
	if _leaving or not is_inside_tree():
		if not is_inside_tree():
			queue_free()
		return
	_leaving = true
	if _shake != null and _shake.is_valid():
		_shake.kill()
	_sfx("vs_whoosh")
	var d = 0.3 if hurry else LEAVE
	var t = create_tween().set_parallel(true)
	for s in range(2):
		Motion.prop(t, halves[s], "position", halves[s].position, away_of(s), d, Motion.SLIDE_OUT)
	t.tween_property(diamond, "modulate:a", 0.0, d * 0.6)
	t.tween_property(seam, "modulate:a", 0.0, d * 0.6)
	if veil != null:
		t.tween_property(veil, "modulate:a", 0.0, d * 0.8)
	t.chain().tween_callback(queue_free)

# A side's region picture, covering its half, dark toward the bottom and the seam.
class Picture extends Control:
	var path = ""
	var toward_seam = 1.0
	var _tex = null
	var _tries = 0
	func _ready():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_process(path != "")
	func _process(_d):
		_tries += 1
		_tex = CardWidget.card_texture(path, 1152.0, true)
		if _tex != null or _tries > 600:
			set_process(false)
			queue_redraw()
	func _draw():
		draw_rect(Rect2(Vector2.ZERO, size), Color("#0b1030"))
		if _tex != null:
			var ts = _tex.get_size()
			var k = max(size.x / ts.x, size.y / ts.y)
			var src = size / k
			draw_texture_rect_region(_tex, Rect2(Vector2.ZERO, size), Rect2((ts - src) / 2.0, src))
		var w = size.x
		var h = size.y
		var dark = Color(0.02, 0.03, 0.09)
		draw_rect(Rect2(Vector2.ZERO, size), Color(dark, 0.18))
		draw_polygon(PackedVector2Array([Vector2(0, h * 0.55), Vector2(w, h * 0.55), Vector2(w, h), Vector2(0, h)]),
			PackedColorArray([Color(dark, 0), Color(dark, 0), Color(dark, 0.85), Color(dark, 0.85)]))
		if toward_seam == 0.0:
			return
		var edge = w if toward_seam > 0 else 0.0
		var inner = w * 0.7 if toward_seam > 0 else w * 0.3
		draw_polygon(PackedVector2Array([Vector2(inner, 0), Vector2(edge, 0), Vector2(edge, h), Vector2(inner, h)]),
			PackedColorArray([Color(dark, 0), Color(dark, 0.45), Color(dark, 0.45), Color(dark, 0)]))

# The gold seam between the halves: a bright core in a soft glow.
class Seam extends Control:
	func _draw():
		var c = size.x / 2.0
		for i in range(5):
			var wdt = 2.0 + i * 4.0
			draw_rect(Rect2(c - wdt / 2.0, 0, wdt, size.y), Color(0.95, 0.80, 0.45, 0.10 - i * 0.015))
		draw_rect(Rect2(c - 1.0, 0, 2.0, size.y), Color("#f0d58a"))

# The VS mark: a square turned 45 degrees, dark inside, a gold rim.
class Diamond extends Control:
	func _draw():
		var c = size / 2.0
		var r = min(size.x, size.y) / 2.0 - 6.0
		var pts = PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
		var glow = PackedVector2Array([c + Vector2(0, -r - 5), c + Vector2(r + 5, 0), c + Vector2(0, r + 5), c + Vector2(-r - 5, 0)])
		draw_colored_polygon(glow, Color(0.95, 0.80, 0.45, 0.18))
		draw_colored_polygon(pts, Color("#0d1236"))
		var rim = pts.duplicate()
		rim.append(pts[0])
		draw_polyline(rim, Color("#e3bf6c"), 2.4, true)
		var inner = PackedVector2Array()
		for p in pts:
			inner.append(c + (p - c) * 0.84)
		inner.append(inner[0])
		draw_polyline(inner, Color(0.89, 0.75, 0.42, 0.45), 1.0, true)
		var f = UITheme.display(700, 0)
		var fs = int(r * 0.62)
		var tw = f.get_string_size("VS", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(f, Vector2(c.x - tw / 2.0, c.y + fs * 0.36), "VS", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#f3e6c4"))

# A thin gold frame around a champion picture.
class Rim extends Control:
	func _draw():
		draw_rect(Rect2(Vector2.ZERO, size), Color("#d9b768"), false, 2.0)
		draw_rect(Rect2(Vector2(3, 3), size - Vector2(6, 6)), Color(0.85, 0.72, 0.42, 0.35), false, 1.0)

# Region badges in a centred row.
class Badges extends Control:
	var regions = []
	func _draw():
		var r = 13.0
		var n = regions.size()
		for i in range(n):
			var cx = size.x / 2.0 + (i - (n - 1) / 2.0) * (r * 2 + 10)
			DeckBanner.region_badge(self, Vector2(cx, size.y / 2.0), r, str(regions[i]))

# GOES FIRST: a dark pill with a gold rim.
class Pill extends Control:
	var text = ""
	func _draw():
		var box = StyleBoxFlat.new()
		box.bg_color = Color("#151a3c")
		box.border_color = Color("#d9b768")
		box.set_border_width_all(1)
		box.set_corner_radius_all(int(size.y / 2))
		box.shadow_color = Color(0.95, 0.8, 0.45, 0.25)
		box.shadow_size = 6
		draw_style_box(box, Rect2(Vector2.ZERO, size))
		var f = UITheme.display(700, 3)
		var fs = 12
		var tw = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(f, Vector2((size.x - tw) / 2.0, size.y / 2.0 + fs * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#f0d58a"))

# ELITE / BOSS: a dark plate edged and lettered in the rank's colour, a glow behind it, between two short rules.
class Stamp extends Control:
	var text = ""
	var colour = Color.WHITE
	func _draw():
		var box = StyleBoxFlat.new()
		box.bg_color = Color(0.05, 0.03, 0.06, 0.88)
		box.border_color = colour
		box.set_border_width_all(2)
		box.set_corner_radius_all(4)
		box.shadow_color = Color(colour, 0.45)
		box.shadow_size = 14
		draw_style_box(box, Rect2(Vector2.ZERO, size))
		var y = size.y / 2.0
		draw_line(Vector2(10, y), Vector2(34, y), Color(colour, 0.7), 2.0)
		draw_line(Vector2(size.x - 34, y), Vector2(size.x - 10, y), Color(colour, 0.7), 2.0)
		var f = UITheme.display(700, 6)
		var fs = 26
		var tw = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(f, Vector2((size.x - tw) / 2.0, y + fs * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, colour.lightened(0.2))
