extends RefCounted
# What a boss's plan (src/engine/enemy_plans.gd) looks like while you fight: one strip beside the enemy's portrait with
# the plan's picture, what it does next round and what stops it with a bar of how far you are (green once it is stopped
# and the boss is Vulnerable), a red mark on the unit it is after, and the moments it is announced, stopped or lands.
# It sits where a mission's strip would (BattleScreen._plan_strip); a hover or a tap tells the whole plan.
const UITheme = preload("res://src/ui/ui_theme.gd")
const EnemyPlans = preload("res://src/engine/enemy_plans.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")
const PowerIcon = preload("res://src/ui/adventure_feel.gd").PowerIcon
const Juice = preload("res://src/ui/battle_juice.gd")
const Painted = preload("res://src/ui/vfx/painted_fx.gd")

const DANGER = Color("#ff8a5c")
const SAFE = Color("#8be59a")
const HALF = Color("#ffd97a")
const OWN = Color("#d9a2ff")          # your own schemes, playing as a boss
const BAR = Vector2(640, 40)          # in the top bar: the most it takes, and the least (what stops it goes first)
const BAR_LEAST = 236.0
const TALL = 76.0                     # upright, on a row of its own

# Whether there is anything to show: a plan is coming, or the boss is Vulnerable after one.
static func showing(game) -> bool:
	return not EnemyPlans.coming(game).is_empty() or EnemyPlans.vulnerable(game)

# The whole plan, for the hover panel.
static func words(game) -> String:
	var now = EnemyPlans.coming(game)
	var pl = game.players[EnemyPlans.FOE]["plans"]
	var reward = "its Nexus takes %d%% more damage" % int(pl.get("vulnerable", 0))
	if now.is_empty() or now["state"] == "stopped":
		return "%s is stopped.\nThe boss is Vulnerable: %s until the end of Round %d." % [str(pl["last"].get("name", "Its plan")), reward, int(pl["open_until"])]
	var out = "Enemy plan: %s\nAt the start of Round %d: %s.\n\nStop it this round: %s." % [now["name"], int(now["round"]), EnemyPlans.move_words(game, now), EnemyPlans.answer_words(now)]
	out += "\nThen nothing happens and the boss is Vulnerable: %s until the end of Round %d." % [reward, int(now["round"])]
	var half = EnemyPlans.half_words(game, now)
	if half != "":
		out += "\n\nHalf is worth something too. %s." % half
	return out

static func make(game, tall: bool) -> Control:
	return Strip.new().setup(game, tall)

class Strip extends Control:
	var title = ""
	var line = ""
	var ask = ""
	var state = "coming"
	var got = 0
	var need = 1
	var half = false     # it would land at half strength as things stand
	var bar = true       # a count to fill; a mark and an unhurt Nexus are yes or no
	var broken = false   # an answer that can't be met any more this round
	var tall = false
	var icon = null
	var tint = null      # a colour of its own instead of the plan's (your own schemes, src/ui/scheme_ui.gd)

	func setup(game, over: bool):
		tall = over
		var now = EnemyPlans.coming(game)
		var pl = game.players[EnemyPlans.FOE]["plans"]
		if now.is_empty() or now["state"] == "stopped":
			state = "stopped"
			title = "BOSS VULNERABLE"
			line = "Its Nexus takes %d%% more damage" % int(pl.get("vulnerable", 0))
			ask = "Until the end of Round %d" % int(pl["open_until"])
			bar = false
		else:
			title = "NEXT ROUND: " + str(now["name"]).to_upper()
			line = EnemyPlans.move_words(game, now)
			ask = "Stop it: " + _small_first(EnemyPlans.answer_words(now))
			got = int(now["got"])
			need = int(now["need"])
			half = EnemyPlans.is_half(game, now)
			bar = now["answer"] in ["nexus", "kill", "board", "cards"]
			broken = now["fought"] if now["answer"] == "mark" else EnemyPlans.lost(game, now) > 0 if now["answer"] == "shield" else false
		var art = now.get("art", "")
		if art == "":
			for p in pl["list"]:
				if p["id"] == pl["last"].get("id", ""):
					art = p["art"]
		return finish(art)
	# Once the words and numbers are set.
	func finish(art) -> Control:
		name = "PlanStrip"
		icon = PowerIcon.new().setup(ArtFolder.find("powers", str(art)), colour(), _icon_side())
		add_child(icon)
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_HELP
		return self
	func _small_first(text: String) -> String:
		return text.left(1).to_lower() + text.substr(1)
	func _icon_side() -> float:
		return 60.0 if tall else 34.0
	func colour() -> Color:
		if tint != null:
			return tint
		return SAFE if state == "stopped" else HALF if half else DANGER
	func _font(w):
		var f = UITheme.ui_font(w, 1)
		return f if f != null else ThemeDB.fallback_font
	func _big() -> int:
		return 18 if tall else 13
	func _small() -> int:
		return 16 if tall else 12
	func _wide(text: String, w: int, fs: int) -> float:
		return _font(w).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x

	# Where the words start, how wide what stops it is (0: no room, only its bar shows) and where its bar lies.
	func _left() -> float:
		return _icon_side() + 16.0
	func _ask_w() -> float:
		var w = _wide(ask, 600, _small()) + (_wide("%d/%d" % [need, need], 700, _small()) + 10.0 if bar else 0.0)
		var words = min(170.0, max(_wide(title, 700, _big()), _wide(line, 500, _small())))   # (longer words are cut with "...")
		return w if not tall and size.x - _left() - words - 34.0 >= w else 0.0
	func _bar_rect() -> Rect2:
		if tall:
			return Rect2(_left(), size.y - 11.0, size.x - _left() - 14.0, 5.0)
		var w = _ask_w()
		return Rect2(size.x - 12.0 - w, size.y - 12.0, w, 5.0) if w > 0.0 else Rect2(_left(), size.y - 5.0, size.x - _left() - 10.0, 3.0)

	func _notification(what):
		if what == NOTIFICATION_RESIZED and icon != null:
			icon.position = Vector2(7.0, (size.y - _icon_side()) / 2.0)

	func _draw():
		var c = colour()
		draw_style_box(UITheme.box(Color(0.03, 0.016, 0.03, 0.94), Color(c, 0.75), 2, 9), Rect2(Vector2.ZERO, size))
		var x = _left()
		var w = _ask_w()
		var room = size.x - x - (w + 26.0 if w > 0.0 else 10.0)
		var count = "%d/%d" % [got, need] if bar and state != "stopped" else ""
		var pale = Color(0.9, 0.91, 0.97)
		if tall:
			_say(Vector2(x, 21), title, 700, _big(), c.lightened(0.15), room)
			_say(Vector2(x, 41), line, 500, _small(), pale, room)
			var cw = _wide(count, 700, _small()) + 8.0 if count != "" else 0.0
			_say(Vector2(x, 60), ask, 600, _small(), c.lightened(0.3), room - cw)
			if count != "":
				_say(Vector2(size.x - 14.0 - cw + 8.0, 60), count, 700, _small(), pale, cw)
		else:
			_say(Vector2(x, 16), title, 700, _big(), c.lightened(0.15), room)
			_say(Vector2(x, 32), line if w > 0.0 else ask, 500, _small(), pale, room)   # in a narrow bar what stops it goes first
			if w > 0.0:
				var at = size.x - 12.0 - w
				draw_line(Vector2(at - 12, 9), Vector2(at - 12, size.y - 9), Color(c, 0.3), 1.0)
				_say(Vector2(at, 16 if bar else 24), ask, 600, _small(), c.lightened(0.3), w)
				if count != "":
					_say(Vector2(size.x - 12.0 - _wide(count, 700, _small()), 16), count, 700, _small(), pale, 60)
		if state == "stopped" or not bar:
			if broken:   # the chance is gone this round
				var y = _bar_rect().get_center().y
				draw_line(Vector2(x, y), Vector2(size.x - 14, y), Color(DANGER, 0.5), 2.0)
			return
		var r = _bar_rect()
		draw_rect(r, Color(1, 1, 1, 0.13))
		draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(float(got) / need, 0.0, 1.0), r.size.y)), HALF if half else c)
		if need > 1:   # half way there it lands at half strength
			var mid = r.position.x + r.size.x * ceilf(need / 2.0) / need
			draw_line(Vector2(mid, r.position.y - 2), Vector2(mid, r.end.y + 2), Color(1, 1, 1, 0.75), 1.5)
	func _say(at: Vector2, text: String, weight: int, fs: int, col: Color, room: float):
		draw_string(_font(weight), at, _cut(text, weight, fs, room), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	# Cut with "..." where it doesn't fit (the tap tells it whole).
	func _cut(text: String, weight: int, fs: int, room: float) -> String:
		if _wide(text, weight, fs) <= room:
			return text
		var out = text
		while out.length() > 3 and _wide(out + "...", weight, fs) > room:
			out = out.left(out.length() - 1)
		return out.strip_edges() + "..."

# The unit a plan is after: red corners round its card and a word on it.
class Mark extends Control:
	func setup(card_size: Vector2) -> Control:   # yours to save, or marked by your own scheme (src/ui/scheme_ui.gd)
		name = "PlanMark"
		size = card_size
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		return self
	func _draw():
		var l = min(size.x, size.y) * 0.24
		var r = Rect2(Vector2.ZERO, size).grow(3.0)
		for k in [[Vector2(0, 0), Vector2(1, 1)], [Vector2(1, 0), Vector2(-1, 1)], [Vector2(0, 1), Vector2(1, -1)], [Vector2(1, 1), Vector2(-1, -1)]]:
			var p = r.position + r.size * k[0]
			for col in [[Color(0, 0, 0, 0.75), 6.0], [DANGER, 3.0]]:
				draw_polyline(PackedVector2Array([p + Vector2(l * k[1].x, 0), p, p + Vector2(0, l * k[1].y)]), col[0], col[1])
		var f = UITheme.ui_font(700, 1)
		f = f if f != null else ThemeDB.fallback_font
		var fs = 12
		var w = f.get_string_size("MARKED", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 14.0
		var box = Rect2((size.x - w) / 2.0, size.y * 0.42 - 9.0, w, 18.0)   # (over the picture, clear of its name)
		draw_style_box(UITheme.box(Color(0.16, 0.02, 0.02, 0.92), DANGER, 1, 5), box)
		draw_string(f, box.position + Vector2(7, 13.5), "MARKED", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, DANGER.lightened(0.45))

# ---------- the moments ----------
# The steps a plan adds to a battle's animation plan. It is announced after everything else has settled.
static func steps(events: Array, out: Array, full: bool) -> Array:
	var more = []
	var last = out.reduce(func(most, st): return max(most, float(st["at"])), 0.0)
	for e in events:
		if str(e.get("t", "")) != "plan":
			continue
		var how = str(e["how"])
		var at = last + 0.35 if how in ["coming", "bluff", "stopped"] else 0.0 if how in ["full", "half"] else last * 0.5
		more.append({"anim": "plan_" + how, "at": at, "name": str(e.get("name", "")), "words": str(e.get("words", "")), "move": str(e.get("move", "")), "full": full, "own": int(e.get("p", EnemyPlans.FOE)) == EnemyPlans.HERO})
	return out + more

static func play(layer: Control, s: Dictionary, strip, center: Vector2):
	var at = float(s["at"])
	var there = is_instance_valid(strip)
	var fs = 34 if UITheme.upright else 44
	center -= Vector2(0, 78)   # in the enemy's empty lane, over the round's banner
	if s.get("own", false):   # playing as the boss: good news and bad news change places
		if s["anim"] == "plan_stopped":
			Juice.callout(layer, "SCHEME STOPPED", center, at, DANGER, fs, s["full"], "You are Vulnerable", 1.0)
			return
		if s["anim"] == "plan_bluff":
			Juice.callout(layer, "BLUFF!", center, at, OWN, fs, s["full"], "%s: %s" % [s["name"], s["words"]], 1.1)
			return
	var tone = OWN if s.get("own", false) else DANGER
	match s["anim"]:
		"plan_coming":
			Juice.callout(layer, s["name"].to_upper(), center, at, tone, fs, s["full"], "Next round: " + s["words"], 1.1)
			if there:
				Juice.ring(layer, strip.get_global_rect().get_center(), tone, at + 0.2, 1.2)
		"plan_step":
			if there:
				strip.pivot_offset = strip.size / 2.0
				var t = Juice._tw(strip)
				t.tween_interval(at)
				t.tween_property(strip, "scale", Vector2(1.03, 1.1), 0.07)
				t.tween_property(strip, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		"plan_stopped":
			Juice.callout(layer, "PLAN STOPPED", center, at, SAFE, fs, s["full"], "The boss is Vulnerable", 1.0)
			if there:
				Painted.play(layer, "level_up", strip.get_global_rect().get_center(), at, {"scale": 0.6})
		"plan_full", "plan_half":
			Juice.callout(layer, s["name"].to_upper(), center, at, HALF if s["anim"] == "plan_half" else tone, fs, s["full"], s["words"], 0.9)
		"plan_gone":
			Juice.callout(layer, s["name"].to_upper(), center, at, HALF, fs - 10, s["full"], "It has lost its target", 0.7)
