extends RefCounted
# The run bar (2026-12-22, UI overhaul part 3): the top of every page of a run in progress, the same on the map, in a
# shop and over a reward, so how you are doing never moves: your champion, the Nexus as a bar, what you carry, how far
# along the road you are, and the deck button. What changed since the last page counts up or down on the bar.
# (A finished run's page keeps the title bar with its number chips: AdventureScreens._layout.)
const PairRun = preload("res://src/adventure/pair_run.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")
const StatIcon = preload("res://src/ui/stat_icon.gd")
const AdventureFeel = preload("res://src/ui/adventure_feel.gd")
const Heist = preload("res://src/adventure/heist.gd")
const HeistUI = preload("res://src/ui/heist_ui.gd")
const HunterUI = preload("res://src/ui/hunter_ui.gd")
const GoldPour = preload("res://src/ui/drama/gold_pour.gd")
const MapHunter = preload("res://src/adventure/map_hunter.gd")
const DayNight = preload("res://src/adventure/day_night.gd")
const RoadRival = preload("res://src/adventure/road_rival.gd")
const RivalUI = preload("res://src/ui/rival_ui.gd")
const RiskIt = preload("res://src/adventure/risk_it.gd")

# 600 wide: these two are behind the DECK button right beside them (with them a late run's bar needed 650)
const UPRIGHT_LEFT_OUT = ["Powers", "Deck"]

static var last = {}   # {"run": key, "nexus", "gold"} as the last page showed them, for the count up or down

# Fills the bar's row `top` (upright phones: `under` is a second row for the road). Returns the road.
static func build(host, top, under, title: String) -> Control:
	var ui = host.ui
	var s = host.run().state
	var key = "%s|%s" % [s.get("adventure", ""), s.get("seed", 0)]
	var from = last if last.get("run", "") == key else {}
	var phone = UITheme.phone_pages
	var card = str(s.get("champion", ""))
	var champ_id = champion_of(host, s)
	var por = AdventureFeel.RoundPortrait.new().setup_round(str(ui.db.art_file(card)) if ui.db.cards.has(card) else "",
		ui.progression.level(champ_id) if champ_id != "" else 0, 60.0 if phone else 56.0)
	por.name = "RunChampionPortrait"
	if PairRun.on(s):   # two champions on one road
		var mate = PairRun.champions(s)[1]
		por.with_mate(str(ui.db.art_file(ui.db.champions[mate]["card"])), ui.progression.level(mate))
	por.set_meta("zoom_card", card)
	por.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	por.tooltip_text = "Your deck, powers and relics"
	por.pressed.connect(ui.open_run_viewer.bind("champion"))
	top.add_child(por)
	var hp = NexusBar.new().setup(int(s["nexus"]), int(s["max_nexus"]), int(from.get("nexus", s["nexus"])))
	hp.custom_minimum_size = Vector2(170 if under == null else 98, 30 if phone else 26)
	var regen = int(s.get("regen", 0))
	hp.tooltip_text = "Nexus health" + ("\nRegen %d: heals %d after every battle won" % [regen, regen] if regen > 0 else "")
	top.add_child(hp)
	var stats = HBoxContainer.new()
	stats.name = "RunStats"
	stats.add_theme_constant_override("separation", 16 if under == null else 8)
	stats.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(stats)
	for st in [["coin", int(s["gold"]), "Gold"], ["card", s["deck"].size(), "Deck", "Cards in your deck"],
			["power", s["powers"].size() + s.get("relics", []).size(), "Powers", "Powers and relics"],
			["reroll", int(s.get("rerolls", 0)), "Rerolls"], ["revive", int(s.get("revives", 0)), "Revives"]]:
		if int(st[1]) == 0 and st[2] in ["Rerolls", "Revives", "Powers"]:
			continue   # nothing to count yet
		if under != null and st[2] in UPRIGHT_LEFT_OUT:
			continue
		var pair = HBoxContainer.new()
		pair.name = "RunStat_" + st[2]
		pair.add_theme_constant_override("separation", 5)
		pair.tooltip_text = st[3] if st.size() > 3 else st[2]
		pair.mouse_filter = Control.MOUSE_FILTER_PASS
		stats.add_child(pair)
		pair.add_child(StatIcon.make(st[0], 20 if phone else 18))
		var n = Count.new().setup(int(st[1]), int(from.get("gold", st[1])) if st[2] == "Gold" else int(st[1]))
		var f = UITheme.ui_font(600, 0)
		if f != null:
			n.add_theme_font_override("font", f)
		n.add_theme_font_size_override("font_size", UITheme.fs(17))
		n.add_theme_color_override("font_color", UITheme.TEXT)
		pair.add_child(n)
		if st[2] == "Gold" and int(st[1]) > int(from.get("gold", st[1])):
			GoldPour.pour(ui, n, int(st[1]) - int(from["gold"]))   # coins stream into the purse
	if Heist.on(s):   # a heist: how loud it is, and what the bag is worth (src/ui/heist_ui.gd)
		HeistUI.add_stats(host, stats, under != null)
	if under != null and (PairRun.on(s) or Heist.on(s) or stats.get_child_count() >= 3):   # upright: two portraits, a way out or many numbers leave the bar less room
		hp.custom_minimum_size.x = 70
		stats.add_theme_constant_override("separation", 4)
	var road = Road.new().setup(steps_of(host), "%s  \u00b7  %s" % [host.run_name(), title.to_upper()])
	road.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	(under if under != null else top).add_child(road)
	ui.run_road = road
	last = {"run": key, "nexus": int(s["nexus"]), "gold": int(s["gold"])}
	return road

static func champion_of(host, s) -> String:
	var id = str(s.get("champion_id", ""))
	if host.db().champions.has(id):
		return id
	for c in host.db().champions:
		if host.db().champions[c].get("card", "") == str(s.get("champion", "")):
			return c
	return ""

# The road as one step per column of the map: [{kind: "stop"|"boss"|"final", done, here, hunter (it stands there), rival (they do)}] (hidden stops left out).
static func steps_of(host) -> Array:
	var run = host.run()
	var s = run.state
	var at = str(s.get("node", "")) if s.get("status", "") != "map" and str(s.get("node", "")) != "" else str(s.get("position", ""))
	if at == MapHunter.ID:   # its fight is not a stop of the map: at the stop it caught you at, else where you stood
		at = str(s["hunter"].get("then", ""))
		at = at if at != "" else str(s.get("position", ""))
	if at == RoadRival.ID:   # nor is the rival's duel: you stand before the last boss
		at = str(s.get("position", ""))
	if at == RiskIt.ID:   # nor is the battle you risk a reward for: at the stop that paid it
		at = str(s["risk"].get("fight", {}).get("at", ""))
	var hunted = HunterUI.road_column(run)
	var ahead = run.node(RivalUI.stands_at(run))
	var cols = {}
	for n in run.adventure().get("nodes", []):
		if n.has("secret") or run.node(n["id"]) == null:
			continue
		var x = int(n.get("x", 0))
		var c = cols.get(x, {"kind": "stop", "done": false, "here": false})
		if str(n.get("type", "")) == "boss":
			c["kind"] = "final" if run.is_final_boss(n) else "boss"
		if s.get("completed", []).has(n["id"]):
			c["done"] = true
		if n["id"] == at:
			c["here"] = true
		if DayNight.is_night(run, n):
			c["night"] = true
		cols[x] = c
	var xs = cols.keys()
	xs.sort()
	if cols.has(hunted):
		cols[hunted]["hunter"] = true
	if ahead != null and cols.has(int(ahead.get("x", 0))):
		cols[int(ahead.get("x", 0))]["rival"] = true
	return xs.map(func(x): return cols[x])

# A number that counts from what the last page showed to what it is now.
class Count extends Label:
	var value = 0.0:
		set(v):
			value = v
			text = UITheme.amount(int(round(v)))
	func setup(now: int, was: int):
		value = now
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if was != now:
			tree_entered.connect(_roll.bind(was, now), CONNECT_ONE_SHOT)
		return self
	func _roll(was, now):
		if UITheme.reduced_motion:
			return
		custom_minimum_size.x = get_minimum_size().x
		value = was
		var tw = create_tween()
		tw.tween_interval(0.25)
		tw.tween_property(self, "value", float(now), 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		add_theme_color_override("font_color", UITheme.GOLD_BRIGHT if now > was else UITheme.BAD)
		tw.tween_callback(func(): add_theme_color_override("font_color", UITheme.TEXT))

# The Nexus as a bar with its number on it; after damage or healing the change runs along it.
class NexusBar extends Control:
	var most = 1
	var shown = 0.0:
		set(v):
			shown = v
			queue_redraw()
	var now = 0
	func setup(value: int, top: int, was: int):
		name = "NexusBar"
		now = value
		most = max(1, top)
		shown = float(value)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_PASS
		if was != value:
			tree_entered.connect(_move.bind(was), CONNECT_ONE_SHOT)
		return self
	func _move(was):
		if UITheme.reduced_motion:
			return
		shown = float(was)
		var tw = create_tween()
		tw.tween_interval(0.25)
		tw.tween_property(self, "shown", float(now), 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	func _draw():
		var back = StyleBoxFlat.new()
		back.bg_color = Color(0.02, 0.025, 0.07, 0.95)
		back.border_color = UITheme.HAIR_BRIGHT
		back.set_border_width_all(1)
		back.set_corner_radius_all(6)
		back.corner_detail = 1
		draw_style_box(back, Rect2(Vector2.ZERO, size))
		var room = size - Vector2(4, 4)
		var low = min(shown, float(now))
		var high = max(shown, float(now))
		_fill(room, high, Color("#f0e2c4") if shown > now else UITheme.READY)
		_fill(room, low, Color("#c8434a") if float(now) / most > 0.35 else Color("#e0602f"))
		var f = UITheme.ui_font(600, 1)
		if f == null:
			f = ThemeDB.fallback_font
		var t = "%s / %s" % [UITheme.amount(int(round(shown))), UITheme.amount(most)]
		var fs = 15
		var w = f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		if w > size.x - 12.0:
			fs = int(fs * (size.x - 12.0) / w)
			w = size.x - 12.0
		var at = Vector2((size.x - w) / 2.0, size.y / 2.0 + fs * 0.36)
		draw_string_outline(f, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.6))
		draw_string(f, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
	func _fill(room, value, col):
		var w = room.x * clampf(value / most, 0.0, 1.0)
		if w < 1.0:
			return
		var sb = StyleBoxFlat.new()
		sb.bg_color = col
		sb.set_corner_radius_all(4)
		draw_style_box(sb, Rect2(Vector2(2, 2), Vector2(w, room.y)))

# How far along the road you are: the adventure and the page's name over a line of steps, bosses as diamonds.
class Road extends Control:
	var steps = []
	var words = ""
	func setup(list, text):
		name = "RunRoad"
		steps = list
		words = text
		tooltip_text = text
		custom_minimum_size = Vector2(120, 42)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_PASS
		resized.connect(queue_redraw)
		return self
	func _draw():
		var f = UITheme.ui_font(600, 1)
		if f == null:
			f = ThemeDB.fallback_font
		var fs = 14
		var t = words
		while t.length() > 4 and f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > size.x - 8.0:
			t = t.trim_suffix("...").left(-1).strip_edges() + "..."
		var w = f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(f, Vector2((size.x - w) / 2.0, 15), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UITheme.GOLD)
		if steps.size() < 2:
			return
		var long = min(size.x - 24.0, (steps.size() - 1) * 26.0)
		var x0 = (size.x - long) / 2.0
		var y = 31.0
		var gap = long / (steps.size() - 1)
		var here = 0
		for i in range(steps.size()):
			if steps[i]["here"]:
				here = i
		for i in range(steps.size()):   # the road's nights (src/adventure/day_night.gd): a dark blue bed under them
			if steps[i].get("night", false):
				var from = x0 + gap * (i - 0.5)
				draw_rect(Rect2(from, y - 8, gap, 16), Color("#2c3f9c", 0.55))
				if i == 0 or not steps[i - 1].get("night", false):
					draw_circle(Vector2(from, y), 8, Color("#2c3f9c", 0.55))
				if i == steps.size() - 1 or not steps[i + 1].get("night", false):
					draw_circle(Vector2(from + gap, y), 8, Color("#2c3f9c", 0.55))
		draw_line(Vector2(x0, y), Vector2(x0 + long, y), Color(1, 1, 1, 0.13), 2.0)
		if here > 0:
			draw_line(Vector2(x0, y), Vector2(x0 + gap * here, y), UITheme.GOLD, 2.0)
		for i in range(steps.size()):
			var c = Vector2(x0 + gap * i, y)
			var st = steps[i]
			var past = i <= here and (here > 0 or steps[0]["here"])
			if st["kind"] != "stop":
				var r = 7.5 if st["kind"] == "final" else 5.5
				var tone = UITheme.GOLD if past else Color("#e0605a")
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), tone)
			else:
				draw_circle(c, 3.0, UITheme.GOLD if past else Color("#56608c"))
			if st.get("hunter", false):   # the Hunter on your trail: a crimson claw mark over the step
				draw_colored_polygon(PackedVector2Array([c + Vector2(-5, -8), c + Vector2(5, -8), c + Vector2(0, 1)]), HunterUI.RED)
				draw_arc(c, 7.0, 0, TAU, 20, HunterUI.RED, 1.5, true)
			if st.get("rival", false):   # your rival ahead: a blue pennant over the step
				draw_line(c, c + Vector2(0, -12), RivalUI.BLUE_SOFT, 1.5, true)
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, -12), c + Vector2(8, -9), c + Vector2(0, -6)]), RivalUI.BLUE)
			if st["here"]:
				draw_circle(c, 6.0, UITheme.GOLD_BRIGHT)
				draw_arc(c, 9.0, 0, TAU, 24, Color(UITheme.GOLD, 0.6), 1.5, true)
