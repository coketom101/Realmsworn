extends HBoxContainer
# The champion tracker beside your deck pile: one round portrait per champion of yours that has not levelled up
# yet (on the board, in hand or still in the deck), with a ring that fills as its level-up counter grows and
# "value/needed" under it. Only your own side: the enemy's deck and hand are hidden information.
# entries() is pure data (tested); the widget only draws it.
const CardWidget = preload("res://src/ui/card_widget.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")

const MAX_SHOWN = 4
const BADGE_W = 52.0

# [{card, name, where, value, needed, ready, art_file}] for each different champion card of `side` that can still
# level up, board first, then hand, then deck; at most MAX_SHOWN.
static func entries(game, side) -> Array:
	var out = []
	var seen = {}
	var pl = game.players[side]
	var spots = []
	for u in pl["board"]:
		spots.append([u["card"], "board", int(u.get("kills", 0))])
	for cid in pl["hand"]:
		spots.append([cid, "hand", 0])
	for cid in pl["deck"]:
		spots.append([cid, "deck", 0])
	for s in spots:
		var cid = s[0]
		var c = game.db.cards.get(cid, {})
		if not c.get("champion", false):
			continue
		var key = str(c.get("name", cid))
		if seen.has(key):
			continue
		var pr = game.level_progress(side, cid, s[2])
		if pr == null:
			continue
		seen[key] = true
		var value = int(pr["value"])
		var needed = max(1, int(pr["needed"]))
		out.append({"card": cid, "name": key, "where": s[1], "value": min(value, needed), "needed": needed,
			"ready": value >= needed, "art_file": game.db.art_file(cid) if game.db.has_method("art_file") else ""})
		if out.size() >= MAX_SHOWN:
			break
	return out

static func spacing(n: int, room: float) -> int:
	return 4 if room <= 0.0 or n < 2 else mini(4, floori((room - n * BADGE_W) / (n - 1)))

# One portrait with its progress ring.
class Badge extends Control:
	var entry = {}
	func _init(e):
		entry = e
		custom_minimum_size = Vector2(BADGE_W, 66)
		mouse_filter = Control.MOUSE_FILTER_STOP
		tooltip_text = "%s (%s): level up %d / %d" % [e["name"], e["where"], e["value"], e["needed"]]

	func _draw():
		var c = Vector2(26, 25)
		var r = 22.0
		draw_circle(c, r + 3, Color(0.02, 0.03, 0.09, 0.9))
		var tex = CardWidget.texture_for(self, str(entry.get("art_file", "")), 64)   # (held here: a phone's small cache let the picture go and the faces turned white)
		if tex != null:
			# the face from the upper middle of the picture, inside a circle (a fan of triangles)
			var ts = tex.get_size()
			var side_len = min(ts.x, ts.y) * 0.62
			var src = Rect2(Vector2((ts.x - side_len) * 0.5, ts.y * 0.08), Vector2(side_len, side_len))
			var pts = PackedVector2Array()
			var uvs = PackedVector2Array()
			for i in range(24):
				var a = TAU * i / 24.0
				var d = Vector2(cos(a), sin(a))
				pts.append(c + d * r)
				uvs.append((src.position + src.size * (Vector2(0.5, 0.5) + d * 0.5)) / ts)
			draw_colored_polygon(pts, Color(1, 1, 1, 0.55 if entry["where"] == "deck" else 1.0), uvs, tex)
		else:
			draw_circle(c, r, Color(0.12, 0.14, 0.26))
		var frac = float(entry["value"]) / float(entry["needed"])
		draw_arc(c, r + 1.5, 0, TAU, 40, Color(1, 1, 1, 0.15), 3.0, true)
		var col = UITheme.GOLD_BRIGHT if entry["ready"] else UITheme.GOLD
		if frac > 0:
			draw_arc(c, r + 1.5, -PI / 2, -PI / 2 + TAU * frac, 40, col, 3.0, true)
		var font = ThemeDB.fallback_font
		var txt = "%d/%d" % [entry["value"], entry["needed"]]
		var fs = 11
		var w = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, Vector2(26 - w / 2, 63), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col if entry["ready"] else Color("#c8cde6"))

# room: the column's width; more portraits than fit side by side stand closer, like a hand of coins (four of them
# made the left column, and with it the whole page, wider than the screen).
func setup(game, side, room = 0.0) -> HBoxContainer:
	name = "ChampionTracker"
	var list = entries(game, side)
	add_theme_constant_override("separation", spacing(list.size(), room))
	for e in list:
		var b = Badge.new(e)
		b.name = "Track_" + str(e["name"]).replace(" ", "_").replace(",", "")
		add_child(b)
	return self
