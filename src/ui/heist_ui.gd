extends RefCounted
# A heist run on screen (2026-12-22; rules in src/adventure/heist.gd): the alarm meter, the map's meter and RUN FOR IT
# button, the sheet that shows the alarm's stages, your bag and what waits at the way out, the battle bar's alarm chip,
# and the lines a heist adds to stops, the camp, the shop and the results. The loot page is src/ui/haul_screen.gd.
# `host` is the AdventureScreens, `ui` the running main.gd. All drawn in code but the loot's pictures (art/heists).
const Heist = preload("res://src/adventure/heist.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const ConfirmPanel = preload("res://src/ui/confirm_panel.gd")
const StatIcon = preload("res://src/ui/stat_icon.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")
const XpResults = preload("res://src/ui/xp_results.gd")

const TONES = {"quiet": Color("#6fc7b0"), "suspicious": Color("#e8c060"), "searching": Color("#f0913c"), "lockdown": Color("#ee4b45")}
const CRYSTAL = Color("#8fe6ff")   # star crystals beside stardust: the same star, another colour
const SHEET = "HeistSheet"

static func tone(level: int) -> Color:
	return TONES.get(str(Heist.stage_at(level)["id"]), UITheme.GOLD)

static func art(id: String) -> String:
	return ArtFolder.find("heists", id)

# What an alarm level does to the enemies ahead, in one line.
static func effect_text(state, level: int) -> String:
	var what = extras_text(state, level)
	return "Enemies ahead are as usual." if what == "" else "Enemies ahead start with %s." % what

# "30% more Nexus and a guard on the board" ("" while quiet).
static func extras_text(state, level: int) -> String:
	var bits = []
	if Heist.percent_at(level) > 0:
		bits.append("%d%% more Nexus" % Heist.percent_at(level))
	if Heist.power_at(state, level) > 0:
		bits.append("%d%% stronger units" % Heist.power_at(state, level))
	var s = Heist.stage_at(level)
	if int(s["guard"]) > 0:
		bits.append("a guard on the board" if int(s["guard"]) == 1 else "%d guards on the board" % int(s["guard"]))
	if int(s["gems"]) > 0:
		bits.append("%d more mana gem%s" % [int(s["gems"]), "" if int(s["gems"]) == 1 else "s"])
	if bits.is_empty():
		return ""
	var last = bits.pop_back()
	return last if bits.is_empty() else ", ".join(PackedStringArray(bits)) + " and " + last

static func rises_text() -> String:
	var a = Heist.data()["alarm"]
	return "Fights raise it by %d, elites and the vault by %d, a fight of %d rounds or more by %d on top, and noisy loot by its own noise." % [
		int(a["encounter"]), int(a["elite"]), int(a["loud_from"]), int(a["loud"])]

# ---------- the map ----------
# The meter at the left of the map's footer (upright: beside the question). It opens the sheet.
static func add_meter(host, row) -> Variant:
	var s = host.run().state
	if not Heist.on(s):
		return null
	var level = Heist.alarm(s)
	var m = Meter.new().setup(level, int(s["heist"].get("rise", {}).get("from", level)) if _fresh(s) else level)
	m.tooltip_text = "Alarm %d of %d: %s\n%s\n%s" % [level, Heist.alarm_max(), Heist.stage(s)["name"], effect_text(s, level), rises_text()]
	m.pressed.connect(open_sheet.bind(host, false))
	row.add_child(m)
	return m

# The run bar's two numbers on every page of the run: the alarm in its stage's colour and the bag's worth.
static func add_stats(host, stats, narrow: bool):
	var s = host.run().state
	var level = Heist.alarm(s)
	var status = str(s.get("status", ""))
	var metered = status == "map" or (status == "reward" and str(s.get("offer", {}).get("kind", "")) == "haul")   # the meter on the page says it bigger
	var list = [] if metered else [["bell", str(level), tone(level), "Alarm %d of %d: %s" % [level, Heist.alarm_max(), Heist.stage(s)["name"]], "Alarm"]]
	if not narrow and not s["heist"]["bag"].is_empty():
		list.append(["sack", str(Heist.bag_value(s)), UITheme.TEXT, carry_text(s), "Haul"])
	for l in list:
		var pair = HBoxContainer.new()
		pair.name = "RunStat_" + l[4]
		pair.add_theme_constant_override("separation", 5)
		pair.tooltip_text = l[3]
		pair.mouse_filter = Control.MOUSE_FILTER_PASS
		stats.add_child(pair)
		pair.add_child(StatIcon.make(l[0], 20, l[2] if l[0] == "bell" else null))
		var n = host.ui._add_label(pair, l[1], 17, l[2])
		n.autowrap_mode = TextServer.AUTOWRAP_OFF
		n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var f = UITheme.ui_font(600, 0)
		if f != null:
			n.add_theme_font_override("font", f)

static var _seen = ""   # the rise the map or the loot page has already shown moving
static func _fresh(s) -> bool:
	var key = "%s|%s|%s" % [s.get("seed", 0), s.get("completed", []).size(), JSON.stringify(s["heist"].get("rise", {}))]
	if key == _seen:
		return false
	_seen = key
	return true

# RUN FOR IT in the map's footer: closed until you have won enough to be worth chasing.
static func add_exit(host, row) -> Variant:
	var run = host.run()
	if not Heist.on(run.state):
		return null
	var why = Heist.why_not_leave(run)
	var left = int(Heist.data()["min_wins"]) - int(run.state["stats"]["wins"])
	var words = "RUN AFTER %d WIN%s" % [left, "" if left == 1 else "S"] if why != "" else ("SLIP OUT" if Heist.quiet(run.state) else "RUN FOR IT")
	var b = UITheme.pick(host.ui._add_button(row, words, open_sheet.bind(host, true)))
	b.name = "HeistLeave"
	b.disabled = why != ""
	b.tooltip_text = why if why != "" else "Leave now with everything in your bag"
	b.custom_minimum_size = Vector2(170, 44 if UITheme.touch else 34)
	return b

# ---------- the sheet ----------
# The alarm's stages on one side, your bag on the other; `leaving` adds what waits at the way out and the button.
static func open_sheet(host, leaving: bool) -> Control:
	var ui = host.ui
	var run = host.run()
	var s = run.state
	var phone = UITheme.phone_pages
	var upright = phone and UITheme.upright
	var can = leaving and Heist.why_not_leave(run) == ""
	host.close_stop_preview()
	for c in ui.screen_root.get_children():
		if c.name == SHEET:
			c.name = SHEET + "Old"
			c.queue_free()
	var shade = ColorRect.new()
	shade.name = SHEET
	shade.color = Color(0.0, 0.0, 0.02, 0.7)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in [SIDE_LEFT, SIDE_TOP]:
		shade.set_offset(side, -60.0)
	for side in [SIDE_RIGHT, SIDE_BOTTOM]:
		shade.set_offset(side, 60.0)
	shade.z_index = 60
	ui.screen_root.add_child(shade)
	var close = func():
		if is_instance_valid(shade):
			shade.visible = false
			shade.queue_free()
	shade.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			close.call())
	var centre = CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.add_child(centre)
	var box = PanelContainer.new()
	box.name = "HeistSheetPanel"
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	centre.add_child(box)
	ConfirmPanel.dress(shade, box)
	var w = 520.0 if upright else (1060.0 if phone and ui._content_w() >= 1180.0 else 840.0)   # (sideways phones: wide, so each stage is one line)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10 if phone else 14)
	box.add_child(v)
	var title = "THE JOB SO FAR"
	if leaving:
		title = "SLIP OUT NOW?" if Heist.quiet(s) else "FIGHT YOUR WAY OUT?"
	var h = ui._add_label(v, title, 22)
	h.name = "HeistSheetTitle"
	UITheme.heading(h, 22, UITheme.GOLD, 4 if not upright else 2, 700)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var t = ui._add_label(v, leave_text(run) if leaving else rises_text(), 15, UITheme.TEXT if leaving else UITheme.DIM)
	t.name = "HeistSheetText"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size.x = w
	var cols = VBoxContainer.new() if upright else HBoxContainer.new()
	cols.add_theme_constant_override("separation", 10 if upright else 24)
	v.add_child(cols)
	var half = w if upright else (w - 24.0) / 2.0
	_stages(ui, cols, Heist.alarm(s), half)
	_bag(ui, cols, s, half)
	var row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	var no = ui._add_button(row, "Stay" if can else "Close", close)
	no.name = SHEET + "No"
	no.set_meta("back", true)
	no.custom_minimum_size = Vector2(170, 52 if phone else 44)
	if can:
		var yes = UITheme.primary(ui._add_button(row, "SLIP OUT" if Heist.quiet(s) else "RUN FOR IT", func():
			close.call()
			_leave(host)))
		yes.name = SHEET + "Yes"
		yes.custom_minimum_size = Vector2(220, 52 if phone else 44)
	ui.sfx("click")
	return shade

# What leaving now means.
static func leave_text(run) -> String:
	var why = Heist.why_not_leave(run)
	if why != "":
		return why
	var carried = carry_text(run.state)
	if Heist.quiet(run.state):
		return "%s Nobody is looking for you: you walk out without a fight, and the job is done." % carried
	return "%s The captain of the guard waits at the way out with %s. Win and it is all yours. %s" % [carried, extras_text(run.state, Heist.alarm(run.state)),
		"Lose and the best piece is gone, even if you get up again." if int(run.state.get("revives", 0)) > 0 else "Lose and the bag is gone."]

static func carry_text(state) -> String:
	var bag = state["heist"].get("bag", [])
	return "Your bag is empty." if bag.is_empty() else "You carry %d piece%s, a haul of %d." % [bag.size(), "" if bag.size() == 1 else "s", Heist.bag_value(state)]

static func _leave(host):
	var ui = host.ui
	var quiet = Heist.quiet(host.run().state)
	if not Heist.leave(host.run()):
		return
	ui.sfx("door" if quiet else "gong")
	ui.save_run()
	ui.show_run()

# The four stages, the one you are in lit.
static func _stages(ui, parent, level: int, w: float):
	var col = VBoxContainer.new()
	col.name = "HeistStages"
	col.custom_minimum_size.x = w
	col.add_theme_constant_override("separation", 6)
	parent.add_child(col)
	col.add_child(UITheme.SectionTitle.new("The alarm", "%d of %d" % [level, Heist.alarm_max()]))
	var stages = Heist.data()["stages"]
	for i in range(stages.size()):
		var st = stages[i]
		var here = Heist.stage_at(level)["id"] == st["id"]
		var c = TONES.get(str(st["id"]), UITheme.GOLD)
		var p = PanelContainer.new()
		var sb = UITheme.box(Color(c, 0.18 if here else 0.04), Color(c, 0.85 if here else 0.25), 1, 8)
		sb.set_content_margin_all(7)
		p.add_theme_stylebox_override("panel", sb)
		col.add_child(p)
		var line = VBoxContainer.new()
		line.add_theme_constant_override("separation", 1)
		p.add_child(line)
		var to = int(stages[i + 1]["from"]) - 1 if i + 1 < stages.size() else Heist.alarm_max()
		var nm = ui._add_label(line, "%s  %d-%d%s" % [str(st["name"]).to_upper(), int(st["from"]), to, "   YOU ARE HERE" if here else ""], 13)
		UITheme.heading(nm, 13, c if here else Color(c, 0.75), 1, 700)
		var words = ui._add_label(line, str(st["text"]), 13, UITheme.TEXT if here else UITheme.DIM)
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.custom_minimum_size.x = w - 16.0

# What is in the bag: a small picture, a name and what it pays for each piece, then the total.
static func _bag(ui, parent, state, w: float):
	var col = VBoxContainer.new()
	col.name = "HeistBag"
	col.custom_minimum_size.x = w
	col.add_theme_constant_override("separation", 6)
	parent.add_child(col)
	var bag = state["heist"].get("bag", [])
	col.add_child(UITheme.SectionTitle.new("Your bag", "haul %d" % Heist.bag_value(state) if not bag.is_empty() else ""))
	if bag.is_empty():
		ui._add_label(col, "Nothing yet. After every fight you win you may lift one piece.", 14, UITheme.DIM).custom_minimum_size.x = w
		return
	for b in bag:
		var row = HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		col.add_child(row)
		var pic = Picture.new().setup(art(b["id"]), Vector2(42, 42))
		row.add_child(pic)
		var nm = ui._add_label(row, str(Heist.piece(b["id"]).get("name", "")), 14)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pays_row(ui, row, b["pays"], 15, str(b.get("relic", "")) != "")
	var foot = HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	col.add_child(foot)
	var all = ui._add_label(foot, "ALL TOGETHER", 13)
	UITheme.heading(all, 13, UITheme.GOLD, 1, 700)
	all.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	all.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pays_row(ui, foot, Heist.bag_total(state), 15, false)

# Icons and amounts of a {currency: amount} bundle; `relic` adds a relic.
static func pays_row(ui, parent, pays: Dictionary, size: int, relic: bool, words := false) -> Control:
	var row = HBoxContainer.new() if not words else HFlowContainer.new()   # (on the loot page three kinds may take two lines)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 5)
	row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	var list = []
	for k in XpResults.TILE_KINDS:
		if pays.has(k):
			list.append([XpResults.TILE_KINDS[k][0], str(int(pays[k])), XpResults.TILE_KINDS[k][1], CRYSTAL if k == "star_crystals" else null])
	if relic:
		list.append(["relic", "1", "Relic", null])
	for i in list:
		var part = row
		if words:   # an amount never parts from its icon
			part = HBoxContainer.new()
			part.add_theme_constant_override("separation", 5)
			part.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(part)
		part.add_child(StatIcon.make(i[0], size + 3, i[3]))
		var l = ui._add_label(part, i[1] + (" " + (i[2] if i[1] != "1" else i[2].trim_suffix("s")).to_lower() if words else ""), size, UITheme.GOLD_BRIGHT)
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.tooltip_text = i[2]
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return row

# ---------- stops, the camp and the shop ----------
# What a battle stop of a heist means for the alarm ("" elsewhere).
static func stop_text(run, n) -> String:
	if not Heist.on(run.state) or not str(n.get("type", "")) in ["encounter", "elite", "boss"]:
		return ""
	var level = Heist.alarm(run.state)
	if str(n["id"]) == Heist.EXIT and Heist.quiet(run.state):
		return "Alarm %d, Quiet: nobody stands here now. You would walk straight out." % level
	return "Alarm %d, %s. %s" % [level, Heist.stage(run.state)["name"], effect_text(run.state, level)]

static func label(run, n) -> String:
	if not Heist.on(run.state):
		return ""
	return {Heist.VAULT: "The vault", Heist.EXIT: "The way out"}.get(str(n["id"]), "")

# The stop preview's chips: the loot you may lift there and what the fight adds to the alarm.
static func stakes(run, n) -> Array:
	if run == null or not Heist.on(run.state) or str(n["id"]) == Heist.EXIT:
		return []
	return [["bell", "ALARM +%d" % int(Heist.data()["alarm"].get(str(n["type"]), 1)), false], ["sack", "The vault's best" if str(n["id"]) == Heist.VAULT else "A piece of loot", true]]

# LIE LOW at the camp: in place of the rest.
static func lie_low(host):
	host.ui.sfx("cloth")
	Heist.lie_low(host.run())
	host.ui.save_run()
	host.ui.show_run()

static func lie_low_line(run) -> String:
	var level = Heist.alarm(run.state)
	var after = max(0, level - int(Heist.data()["lay_low"]))
	if level <= 0:
		return "Nobody is looking for you"
	return "Alarm %d to %d: %s" % [level, after, Heist.stage_at(after)["name"]]

# The fence takes gold to calm the watch, once at each shop.
static func add_bribe(host, row) -> Variant:
	var run = host.run()
	if not Heist.on(run.state):
		return null
	var why = Heist.why_no_bribe(run)
	var b = host.ui._add_button(row, "Bribe the watch: %d gold, alarm -%d" % [Heist.bribe_price(), int(Heist.data()["bribe"]["alarm"])], func():
		if Heist.bribe(run):
			host.ui.sfx("coins")
			host.ui.save_run()
			host.ui.show_run())
	b.name = "HeistBribe"
	b.disabled = why != ""
	b.tooltip_text = why if why != "" else "Alarm %d now: %s" % [Heist.alarm(run.state), Heist.stage(run.state)["name"]]
	return b

# What a lost fight costs the bag, for the page that offers a revive.
static func defeat_text(state) -> String:
	var b = Heist.dearest(state) if Heist.on(state) else {}
	return "" if b.is_empty() else " If you get up again you drop the best piece in your bag, %s. If you give up they take it all." % str(Heist.piece(b["id"])["name"])

# ---------- battles ----------
# The battle bar's chip: the alarm this fight was started under; from the loud round on it says so.
static func battle_chip(ui, bar) -> Variant:
	if ui.run == null or not Heist.on(ui.run.state) or ui.game == null or ui.run.state.get("status", "") != "combat":
		return null
	var level = Heist.alarm(ui.run.state)
	var a = Heist.data()["alarm"]
	var loud = int(ui.game.round_num) >= int(a["loud_from"])
	var c = tone(level) if not loud else TONES["lockdown"]
	var b = Button.new()
	b.name = "AlarmChip"
	b.text = ("ALARM %d: " % level) + ("LOUD FIGHT" if loud else str(Heist.stage(ui.run.state)["name"]).to_upper())
	b.set_meta("urgent", loud)   # a warning keeps its own chip on a crowded bar (BattleScreen._merge_rules)
	b.focus_mode = Control.FOCUS_NONE
	UITheme.chip(b, false)
	b.add_theme_color_override("font_color", c)
	var text = "Alarm %d of %d, %s.\n%s\n%s" % [level, Heist.alarm_max(), Heist.stage(ui.run.state)["name"], effect_text(ui.run.state, level).replace("Enemies ahead start", "This enemy started").replace("Enemies ahead are", "This enemy is"),
		"This fight is loud: the alarm rises by %d more." % int(a["loud"]) if loud else "A fight that reaches Round %d is loud: the alarm rises by %d more." % [int(a["loud_from"]), int(a["loud"])]]
	b.tooltip_text = text
	b.mouse_entered.connect(ui._on_inspect.bind(text))
	b.pressed.connect(ui._on_inspect.bind(text))
	b.set_meta("tap_tip", true)
	bar.add_child(b)
	return b

# ---------- the end ----------
# [[tag, text, colour]] for the results page.
static func result_lines(state, record: Dictionary) -> Array:
	if not Heist.on(state):
		return []
	var names = state["heist"].get("bag", []).map(func(b): return str(Heist.piece(b["id"]).get("name", "")))
	var list = ", ".join(PackedStringArray(names)) if not names.is_empty() else "nothing"
	if state["heist"].get("settled", "") != "out":
		return [["CAUGHT", "The bag is gone: %s." % list if not names.is_empty() else "They caught you with an empty bag.", TONES["lockdown"]]]
	return [["HAUL", "%s with %s. A haul of %d%s" % ["You slipped out unseen" if state["heist"].get("clean", false) else "You fought your way out", list,
		int(record.get("value", 0)), ", your best yet!" if record.get("best", false) else "."], UITheme.GOLD_BRIGHT]]

# ---------- drawn parts ----------
# The alarm: a bell, the stage's name and ten steps in the colours of their stages. `preview` lights the steps a piece
# of loot would add. It fills up from `was` when it enters the page.
class Meter extends Button:
	var level = 0
	var preview = 0:
		set(v):
			preview = v
			queue_redraw()
	var shown = 0.0:
		set(v):
			shown = v
			queue_redraw()
	var _swing = 0.0:
		set(v):
			_swing = v
			queue_redraw()
	func setup(now: int, was: int, w := 250.0):
		name = "AlarmMeter"
		level = now
		shown = float(now)
		flat = true
		text = ""
		custom_minimum_size = Vector2(w, 46)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if was != now:
			tree_entered.connect(_rise.bind(was), CONNECT_ONE_SHOT)
		return self
	func _rise(was):
		if UITheme.reduced_motion:
			return
		shown = float(was)
		var t = create_tween()
		t.tween_interval(0.35)
		t.tween_property(self, "shown", float(level), 0.25 * abs(level - was)).set_trans(Tween.TRANS_SINE)
		var bell = create_tween()
		bell.tween_interval(0.35)
		for a in [0.45, -0.4, 0.3, -0.2, 0.1, 0.0]:
			bell.tween_property(self, "_swing", a, 0.11).set_trans(Tween.TRANS_SINE)
	func _draw():
		var full = int(Heist.alarm_max())
		var at = level + preview
		var c = tone_of(at)
		draw_style_box(UITheme.box(Color(0.02, 0.025, 0.07, 0.86), Color(c, 0.65 if not is_hovered() else 1.0), 1, 8), Rect2(Vector2.ZERO, size))
		var y = round((size.y - 46.0) / 2.0)   # (a phone's buttons are taller)
		draw_set_transform(Vector2(24, 12 + y), _swing)
		StatIcon.draw_bell(self, Vector2(0, 11), 13.0, c)
		draw_set_transform(Vector2.ZERO)
		var f = UITheme.ui_font(700, 1)
		if f == null:
			f = ThemeDB.fallback_font
		var name_text = str(Heist.stage_at(at)["name"]).to_upper()
		draw_string(f, Vector2(46, 19 + y), "ALARM %d" % at, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UITheme.TEXT)
		var nw = f.get_string_size(name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		draw_string(f, Vector2(size.x - 12 - nw, 19 + y), name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, c)
		var x = 46.0
		var step = (size.x - 12.0 - x) / full
		for i in range(full):
			var sc = tone_of(i + 1)
			var r = Rect2(x + step * i, 27 + y, step - 3.0, 10)
			draw_rect(r, Color(sc, 0.2))
			var part = clampf(shown - i, 0.0, 1.0)
			if part > 0.0:
				draw_rect(Rect2(r.position, Vector2(r.size.x * part, r.size.y)), sc)
			if i >= level and i < at:
				draw_rect(r, Color(sc, 0.65))
				draw_rect(r, Color.WHITE, false, 1.5)
	static func tone_of(n: int) -> Color:
		return TONES.get(str(Heist.stage_at(n)["id"]), UITheme.GOLD)

# A piece's picture, cut to its box; a sack while it has none.
class Picture extends Control:
	var file = ""
	var _tex = null
	func setup(path: String, box: Vector2):
		file = path
		custom_minimum_size = box
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		return self
	func _draw():
		if file != "":
			_tex = CardWidget.texture_for(self, file, int(size.x))
		draw_style_box(UITheme.box(Color(0.03, 0.03, 0.07, 0.9), Color(UITheme.GOLD, 0.5), 1, 6), Rect2(Vector2.ZERO, size))
		if _tex == null:
			StatIcon.draw_sack(self, size / 2.0, min(size.x, size.y) * 0.32, StatIcon.COLOURS["sack"])
			return
		var t = _tex.get_size()
		var k = max(size.x / t.x, size.y / t.y)
		var cut = size / k
		draw_texture_rect_region(_tex, Rect2(Vector2(2, 2), size - Vector2(4, 4)), Rect2((t - cut) / 2.0, cut))
