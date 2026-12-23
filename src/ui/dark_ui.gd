extends RefCounted
# The look and the story of the Encroaching Dark (rules: src/progression/encroaching_dark.gd).
#  - main calls at_start() when a run sets out and after_run() when it ends;
#  - the world map (src/ui/world_map.gd) calls look() when it is drawn, puts a Veil of smoke over the places the Dark holds
#    (under the pins), a Banner over the map (what it holds, where it reaches next) and this file's blocks in its side panel;
#    the place "~dark" is the overview: every held place, the road to the Heart and the perks you have won;
#  - what happened since the last look is told one moment at a time by story(), over the map: the place's dark painting, and
#    for a freed place the same land in daylight coming through it.
const UITheme = preload("res://src/ui/ui_theme.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")
const RegionArt = preload("res://src/content/region_art.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const ConfirmPanel = preload("res://src/ui/confirm_panel.gd")
const WorldMaps = preload("res://src/content/world_maps.gd")
const Dark = preload("res://src/progression/encroaching_dark.gd")
const RunStory = preload("res://src/progression/run_story.gd")
const SMOKE = "res://assets/dark/smoke.webp"

const OVERVIEW = "~dark"
const VIOLET = Color("#b48cff")
const VIOLET_DEEP = Color("#5a2fb0")
const DAWN = Color("#ffd98a")
const BANNER_H = 46.0
const LEVEL_COLOURS = [Color("#9d86d8"), Color("#8a5cf0"), Color("#d04ae0")]

var ui
var moments = []   # story moments still to tell, oldest first

func _init(main_ui):
	ui = main_ui

# ---------- a run ----------
func at_start():
	var run = ui.run
	if run == null or not ui.pending_code.is_empty():   # a shared run is the same for everyone
		return
	var champs = [str(run.state.get("champion_id", ""))]
	if str(run.state.get("second", "")) != "":
		champs.append(str(run.state["second"]))
	var fixed = run.state.has("mode_id") and not ui.modes.fixed_progress(run.state["mode_id"]).is_empty()
	var perks = Dark.perks_of(ui.db, ui.profile, champs) if not fixed else []
	if not perks.is_empty():
		run.state["lasting"] = perks
	if ui.dark_on():
		Dark.at_start(ui.db, ui.profile, run)

func after_run():
	var s = ui.run.state
	if not ui.dark_on() and not s.has("dark") and str(s.get("mode_id", "")) != str(Dark.data().get("mode", "?")):
		return
	var out = Dark.after_run(ui.db, ui.profile, s, open_places())
	if out.is_empty():
		return
	for k in out.get("reward", {}):
		ui.progression.add_currency(k, int(out["reward"][k]))
	s["result"]["dark"] = out
	if out.get("heart", false):
		RunStory.note(s, "dawn", {"place": "The Heart of the Dark", "how": "You broke it, and every place it held is free."}, "dark:heart")
	elif out.get("freed", false) or out.get("turned", false):
		var place = str(out["place"])
		var lands = Dark.place_info(place).get("regions", []).filter(func(r): return RegionArt.find(r, 1) != "")
		RunStory.note(s, "dawn", {"place": Dark.place_name(place), "how": "The Dark is gone, and the people are coming home." if out.get("freed", false) else "The Dark reached for it. You turned it away."},
			"region:%s:1" % lands[0] if not lands.is_empty() else "dark:" + place)

func open_places() -> Dictionary:
	return Dark.open_places(ui.db, func(a): return ui.progression.why_adventure_locked(a))

# [[tag, text, colour]] for the end of a run.
func result_lines(d) -> Array:
	var out = []
	if d.get("heart", false):
		return [["THE HEART IS BROKEN", "Every place the Dark held is free, and their perks are yours. It sleeps for now.", DAWN]]
	if d.get("woke", false):
		return [["THE DARK", "Something woke while you were away. Look at the world map.", VIOLET]]
	var place = str(d.get("place", ""))
	if d.get("freed", false):
		var p = ui.db.ability_source(str(d.get("perk", "")))
		out.append(["DAWN", "%s is free! New perk for %s: %s" % [Dark.place_name(place), Dark.perk_for(place), "%s. %s" % [p["name"], p["text"]] if p != null else ""], DAWN])
		if not d.get("reward", {}).is_empty():
			out.append(["DAWN GIFT", ui.adventure_ui._bundle_text(d["reward"]), DAWN])
	elif d.get("turned", false):
		out.append(["DAWN", "You turned the Dark away from %s before it fell." % Dark.place_name(place), DAWN])
	elif place != "":
		out.append(["THE DARK", "%s: %d of %d wins to free it." % [Dark.place_name(place), int(d.get("wins", 0)), int(d.get("need", 3))], VIOLET])
	if str(d.get("fell", "")) != "":
		out.append(["THE DARK", "%s has fallen to the Dark." % Dark.place_name(d["fell"]), VIOLET])
	return out

# A chip on the adventure map: how dark this road is, its curse and what it pays. Null on other roads.
func add_chip(row) -> Variant:
	var d = ui.run.state.get("dark", {})
	if typeof(d) != TYPE_DICTIONARY or d.is_empty():
		return null
	var names = d.get("curses", []).map(func(c): return str(ui.db.powers.get(c, {}).get("name", "")))
	var chip = Label.new()
	chip.name = "DarkChip"
	chip.text = "%s: %s" % [str(Dark.level_info(d["level"]).get("name", "")).to_upper(), ", ".join(PackedStringArray(names))]
	chip.mouse_filter = Control.MOUSE_FILTER_STOP
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.add_theme_font_size_override("font_size", UITheme.fs(13))
	chip.add_theme_color_override("font_color", Color("#dccbff"))
	var box = UITheme.box(Color(VIOLET_DEEP, 0.34), Color(VIOLET, 0.6), 1, 12)
	box.set_content_margin_all(5)
	box.content_margin_left = 12
	box.content_margin_right = 12
	chip.add_theme_stylebox_override("normal", box)
	var lines = ["The Dark holds this land. Every enemy here has:"]
	for c in d.get("curses", []):
		lines.append(_plain(ui.db.powers.get(c, {})))
	chip.tooltip_text = "\n".join(PackedStringArray(lines + [pay_text(d)]))
	row.add_child(chip)
	return chip

static func _plain(p) -> String:
	return "%s: %s" % [p.get("name", ""), str(p.get("text", "")).trim_prefix("Dark curse. ")]

# What a dark road pays, in words.
static func pay_text(d) -> String:
	var r = d.get("run", {})
	var bits = ["+%d%% XP and rewards" % int(d.get("pay", 0)), "+%d%% gold" % int(r.get("gold_percent", 0))]
	if int(r.get("reward_options", 0)) > 0:
		bits.append("%d more choice in every reward" % int(r["reward_options"]))
	return ", ".join(PackedStringArray(bits))

# ---------- the world map ----------
var _looking = ""   # the dark place the open panel shows (the music goes low with it)

func looking_at_dark() -> bool:
	return _looking != ""

# The world map is about to be drawn with `place` open: wakes the Dark when it is time and picks up what there is to tell.
# True when the campaign is on the map at all.
func look(place = "") -> bool:
	_looking = ""
	if not ui.dark_on():
		return false
	if not Dark.awake(ui.profile) and Dark.wake(ui.db, ui.profile, open_places(), int(Time.get_unix_time_from_system()) & 0xffffff):
		ui.saves.save(ui.PROFILE, ui.profile)
	var news = Dark.take_news(ui.profile)
	if not news.is_empty():
		moments.append_array(news)
		ui.saves.save(ui.PROFILE, ui.profile)
	if place == OVERVIEW or Dark.is_held(ui.profile, place):
		_looking = place
	return not Dark.state(ui.profile).is_empty()

# What a pin shows of the campaign: {level, wins, need} held, {next: runs} reached for, {dawn: rank} freed, {} nothing.
func pin_state(place) -> Dictionary:
	if Dark.is_held(ui.profile, place):
		return {"level": Dark.level_of(ui.profile, place), "wins": Dark.wins_at(ui.profile, place), "need": Dark.num("wins_to_free")}
	if Dark.threatened(ui.profile) == place and Dark.awake(ui.profile):
		return {"next": Dark.runs_left(ui.profile)}
	var f = Dark.state(ui.profile).get("freed", {}).get(place, {})
	return {"dawn": int(f.get("rank", 1))} if not f.is_empty() else {}

static func runs_text(n) -> String:
	return "after your next run" if int(n) <= 1 else "in %d runs" % int(n)

# The campaign in one line, for the banner (`short`: the phone's title bar).
func status_line(short = false) -> String:
	if not Dark.awake(ui.profile):
		return "Asleep" if short else "The Heart is broken. The Dark sleeps."
	if Dark.why_no_heart(ui.profile) == "":
		return "The Heart is open" if short else "The road to the Heart is open"
	var next = Dark.threatened(ui.profile)
	if next != "" and short:
		return Dark.place_name(next)
	if next != "":
		return "Reaches %s %s" % [Dark.place_name(next), runs_text(Dark.runs_left(ui.profile))]
	return "Holds %d places" % Dark.held(ui.profile).size()

func banner(world) -> Button:
	var b = Banner.new()
	b.name = "DarkBanner"
	var asleep = not Dark.awake(ui.profile)
	b.asleep = asleep
	b.title = "THE ENCROACHING DARK"
	b.line = status_line()
	b.pips = [Dark.num("spread_every") - Dark.runs_left(ui.profile), Dark.num("spread_every")] if not asleep and Dark.threatened(ui.profile) != "" else []
	b.count = Dark.held(ui.profile).size()
	b.chosen = world.place_id == OVERVIEW
	b.moving = ui.effects_level() == "full" and not UITheme.reduced_motion
	b.tooltip_text = "The Encroaching Dark: every few adventures it takes one more place of the map. Tap to see all of it."
	b.pressed.connect(world.open_place.bind(OVERVIEW))
	return b

# The smoke over every held place of the map shown (a layer between the painting and the pins).
func veil(view, places) -> Control:
	var v = Veil.new()
	v.name = "DarkVeil"
	v.view = view
	v.moving = ui.effects_level() == "full" and not UITheme.reduced_motion
	for p in places:
		var at = Vector2(float(p["x"]), float(p["y"]))
		var st = pin_state(p["id"])
		if st.has("level"):
			v.add_cloud(at, int(st["level"]))
		elif st.has("next"):
			var from = Vector2(-1, -1)
			for q in places:
				if Dark.is_held(ui.profile, q["id"]):
					var qa = Vector2(float(q["x"]), float(q["y"]))
					if from.x < 0 or qa.distance_to(at) < from.distance_to(at):
						from = qa
			v.reach_from = from
			v.reach_to = at
		elif st.has("dawn"):
			v.add_dawn(at)
	return v

# ---------- the side panel ----------
func _para(parent, text, size = 13, color = UITheme.TEXT) -> Label:
	var l = ui._add_label(parent, text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

func _box(parent, node_name, color) -> VBoxContainer:
	var p = PanelContainer.new()
	p.name = node_name
	var sb = UITheme.box(Color(color, 0.10), Color(color, 0.42), 1, 10)
	sb.set_content_margin_all(10)
	p.add_theme_stylebox_override("panel", sb)
	parent.add_child(p)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	return v

# A power with its picture: a curse or a perk.
func power_row(parent, id, color, extra = "") -> HBoxContainer:
	var p = ui.db.ability_source(id)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	if p == null:
		return row
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.set_meta("ref_source", id)
	row.add_child(Icon.new().setup(ArtFolder.find("powers", str(id).get_slice("^", 0)), color, 44.0))
	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(col)
	_para(col, str(p["name"]) + extra, 14, color)
	_para(col, str(p["text"]).trim_prefix("Dark curse. "), 13)
	return row

# The block a place's panel opens with: held, reached for, or freed. Nothing for any other place.
func place_block(body, place):
	var st = pin_state(place)
	if st.is_empty():
		return
	var row = Dark.data().get("places", {}).get(place, {})
	if st.has("level"):
		var d = Dark.terms(ui.db, ui.profile, place)
		var box = _box(body, "DarkBlock", LEVEL_COLOURS[clamp(int(st["level"]), 0, 2)])
		var head = HBoxContainer.new()
		box.add_child(head)
		var t = _para(head, "HELD BY THE DARK", 14, VIOLET)
		UITheme.heading(t, 14, VIOLET, 2, 700)
		head.add_child(Pips.new().setup(int(st["wins"]), int(st["need"]), DAWN))
		_para(box, Dark.story(place, "fell"), 13, UITheme.DIM)
		_para(box, "%s falls here. Every enemy on this land's roads has:" % str(Dark.level_info(st["level"])["name"]), 13)
		for c in d["curses"]:
			power_row(box, c, VIOLET)
		_para(box, "Dark roads pay " + pay_text(d) + ".", 13, UITheme.GOLD_BRIGHT)
		var left = int(st["need"]) - int(st["wins"])
		_para(box, "Win %d more here to free it (a Nightmare counts as %d). Then %s keep this for good:" % [left, Dark.num("nightmare_wins"), Dark.perk_for(place)], 13)
		var rank = min(Dark.num("max_rank"), int(Dark.state(ui.profile).get("freed", {}).get(place, {}).get("rank", 0)) + 1)
		power_row(box, Dark.perk_id(place, rank), DAWN)
	elif st.has("next"):
		var box = _box(body, "DarkBlock", VIOLET)
		var t = _para(box, "THE DARK IS COMING", 14, VIOLET)
		UITheme.heading(t, 14, VIOLET, 2, 700)
		_para(box, "It reaches %s %s. Win an adventure here first and it turns away." % [Dark.place_name(place), runs_text(st["next"])], 13)
	elif row.has("perk"):
		var box = _box(body, "DawnBlock", DAWN)
		var t = _para(box, "FREED FROM THE DARK", 14, DAWN)
		UITheme.heading(t, 14, DAWN, 2, 700)
		_para(box, Dark.story(place, "freed"), 13, UITheme.DIM)
		power_row(box, Dark.perk_id(place, st["dawn"]), DAWN)
		var safe = Dark.safe_left(ui.profile, place)
		_para(box, "For %s, in every adventure. %s" % [Dark.perk_for(place), ("The Dark can't come back for %d runs." % safe) if safe > 0 else "The Dark may come back; free it again for a stronger perk." if int(st["dawn"]) < Dark.num("max_rank") else "The Dark may come back, but the perk stays."], 13)

# The painting of a place's panel when the Dark holds it ("" else).
func panel_picture(place) -> String:
	return ArtFolder.find("dark", place) if Dark.is_held(ui.profile, place) else ""

# The overview: what it is, what it holds, the road to its Heart, what you have won.
func overview(world, body):
	var pic = Painting.new()
	pic.name = "DarkPicture"
	pic.art_file = ArtFolder.find("dark", "heart")
	pic.custom_minimum_size = Vector2(0, 140 if UITheme.phone_pages else 160)
	body.add_child(pic)
	var s = Dark.state(ui.profile)
	if not Dark.awake(ui.profile):
		_para(body, "You broke its Heart. It wakes again in %d runs, a little stronger." % max(1, int(s.get("rest", 0)) - int(s.get("runs", 0))), 14)
	else:
		_para(body, "Every %d adventures the Dark takes one more place. Its roads are harder and pay more. Win %d there to free a place: its champions keep a perk for good." % [Dark.num("spread_every"), Dark.num("wins_to_free")], 13, UITheme.DIM)
		_heart_box(world, body)
		_section(body, "THE DARK HOLDS")
		for p in Dark.held(ui.profile):
			_place_row(world, body, p, VIOLET, "%s, %d of %d wins" % [Dark.level_info(Dark.level_of(ui.profile, p))["name"], Dark.wins_at(ui.profile, p), Dark.num("wins_to_free")])
		if Dark.held(ui.profile).is_empty():
			_para(body, "Nothing. The whole map is free.", 13)
		var next = Dark.threatened(ui.profile)
		if next != "":
			_section(body, "IT REACHES FOR")
			_place_row(world, body, next, Color("#8f86b8"), "Falls " + runs_text(Dark.runs_left(ui.profile)))
	var freed = s.get("freed", {})
	if not freed.is_empty():
		_section(body, "YOUR PERKS")
		for p in freed:
			power_row(body, Dark.perk_id(p, freed[p].get("rank", 1)), DAWN, "  (%s)" % Dark.perk_for(p))

func _section(body, text):
	var l = _para(body, text, 13, UITheme.GOLD_DIM)
	UITheme.caption(l, UITheme.GOLD_DIM)

func _place_row(world, body, place, color, line):
	var b = PlaceRow.new()
	b.name = "DarkPlace_" + place
	b.setup(Dark.place_name(place), line, ArtFolder.find("dark", place), color)
	b.tooltip_text = "Show %s on the map" % Dark.place_name(place)
	b.pressed.connect(func(): go_to(world, place))
	body.add_child(b)

# Opens a place's own panel, on whichever map it is.
func go_to(world, place):
	for m in WorldMaps.maps():
		if m.get("places", []).any(func(p): return p["id"] == place):
			world.map_id = m["id"]
	world.open_place(place)

func _heart_box(world, body):
	var why = Dark.why_no_heart(ui.profile)
	var box = _box(body, "HeartBox", Color("#ff5a7a") if why == "" else VIOLET_DEEP)
	var head = HBoxContainer.new()
	box.add_child(head)
	var tone = Color("#ff9aa8") if why == "" else VIOLET
	var t = _para(head, "THE HEART OF THE DARK", 14, tone)
	UITheme.heading(t, 14, tone, 2, 700)
	head.add_child(Pips.new().setup(min(Dark.num("heart_after"), int(Dark.state(ui.profile).get("broken", 0))), Dark.num("heart_after"), DAWN))
	if why != "":
		_para(box, why, 13)
		return
	_para(box, "The way is open: the lost bosses of the lands you freed, then the Unlit King. Break the Heart and every place it holds goes free.", 13)
	var go = UITheme.primary(ui._add_button(box, "SET OUT FOR THE HEART", set_out_for_heart.bind(world)))
	go.name = "HeartStart"
	go.custom_minimum_size.y = 52

func set_out_for_heart(world):
	ui.menus.adventure_setup().set_out("", str(Dark.data()["mode"]), world.champ, "", [])

# ---------- story moments ----------
# {title, text, line (what it means), picture, light (the daylight picture that comes through), go (place to open), color}
func moment(n) -> Dictionary:
	var place = str(n.get("place", ""))
	var its = Dark.place_name(place)
	var out = {"title": "", "text": "", "line": "", "picture": ArtFolder.find("dark", place), "light": "", "go": place, "color": VIOLET, "sound": "defeat"}
	match str(n.get("t", "")):
		"woke":
			out["title"] = "THE DARK WAKES" if int(n.get("chapter", 1)) <= 1 else "THE DARK WAKES AGAIN"
			out["picture"] = ArtFolder.find("dark", "heart")
			out["text"] = "A bell rang under the earth, and no one had hung a bell there. By morning there was no morning."
			out["line"] = "%s: taken. Dark roads are harder and pay more. Win %d there to free a place and earn a lasting perk." % [names_of(n.get("places", [place])), Dark.num("wins_to_free")]
			out["go"] = OVERVIEW
		"fell":
			out["title"] = "%s HAS FALLEN" % its.to_upper()
			out["text"] = Dark.story(place, "fell")
			out["line"] = "The Dark holds %d place%s now." % [Dark.held(ui.profile).size(), "" if Dark.held(ui.profile).size() == 1 else "s"]
		"darker":
			out["title"] = "THE DARK DEEPENS"
			out["text"] = "The last lamps went out in %s." % names_of(n.get("places", [place]))
			out["line"] = "Enemies there are tougher, and the roads pay more."
		"freed":
			out["title"] = "DAWN OVER %s" % its.to_upper()
			out["text"] = Dark.story(place, "freed")
			var p = ui.db.ability_source(Dark.perk_id(place, n.get("rank", 1)))
			out["line"] = "%s now have %s: %s" % [Dark.perk_for(place).capitalize() if Dark.perk_for(place) == "every champion" else Dark.perk_for(place), p["name"], p["text"]] if p != null else ""
			if n.get("heart", false):
				out["line"] += "\nThe road to the Heart of the Dark is open."
				out["go"] = OVERVIEW
			out["light"] = daylight(place)
			out["color"] = DAWN
			out["sound"] = "victory"
		"dawn":
			out["title"] = "THE HEART IS BROKEN"
			out["text"] = "The crown had one candle left. You lit it, and the sky remembered how."
			out["line"] = "Every place goes free%s. The Dark sleeps, for now." % ((": " + names_of(n.get("places", []))) if not n.get("places", []).is_empty() else "")
			out["picture"] = ArtFolder.find("dark", "heart")
			out["light"] = ArtFolder.find("backgrounds", "menu")
			out["go"] = OVERVIEW
			out["color"] = DAWN
			out["sound"] = "victory"
	return out

static func names_of(places) -> String:
	var names = places.map(func(p): return Dark.place_name(p))
	if names.size() < 2:
		return "".join(PackedStringArray(names))
	return ", ".join(PackedStringArray(names.slice(0, -1))) + " and " + str(names[-1])

# The place in daylight: a regional painting, else the picture of one of its adventures.
func daylight(place) -> String:
	for r in Dark.place_info(place).get("regions", []):
		var a = RegionArt.find(r, 1)
		if a != "":
			return a
	for a in ui.db.adventures:
		if WorldMaps.place_of(a, ui.db.adventures[a])["place"] == place and ArtFolder.find("adventures", a) != "":
			return ArtFolder.find("adventures", a)
	return ""

# The first moment comes once the map has slid in and been seen; one that is missed (another page) waits for next time.
func story_soon(world):
	if moments.is_empty():
		return
	if not ui.is_inside_tree():
		story(world)
		return
	ui.get_tree().create_timer(0.7).timeout.connect(func():
		if ui.screen == "world_map" and ui.screen_root.find_child("DarkStory", true, false) == null:
			story(world))

# Tells the next moment over the map. CONTINUE goes to the next one (or closes), LOOK opens the place.
func story(world):
	if moments.is_empty():
		return
	var m = moment(moments.pop_front())
	var old = ui.screen_root.find_child("DarkStory", true, false)
	if old != null:
		old.name = "DarkStoryOld"
		old.queue_free()
	var shade = ColorRect.new()
	shade.name = "DarkStory"
	shade.color = Color(0, 0, 0.02, 0.86)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.z_index = 60
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in [SIDE_LEFT, SIDE_TOP]:   # over the screen's edge margins too, as ConfirmPanel
		shade.set_offset(side, -60.0)
	for side in [SIDE_RIGHT, SIDE_BOTTOM]:
		shade.set_offset(side, 60.0)
	ui.screen_root.add_child(shade)
	var centre = CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(centre)
	var box = PanelContainer.new()
	centre.add_child(box)
	ConfirmPanel.dress(shade, box)
	var sb = ConfirmPanel.modal_box()
	sb.set_content_margin_all(0)
	sb.content_margin_bottom = 20
	sb.border_color = Color(m["color"], 0.6)
	box.add_theme_stylebox_override("panel", sb)
	var up = UITheme.upright and UITheme.phone_pages
	var w = min(760.0, ui._content_w() - 40.0) if not up else 548.0
	var col = VBoxContainer.new()
	col.custom_minimum_size.x = w
	col.add_theme_constant_override("separation", 12)
	box.add_child(col)
	var pic = Painting.new()
	pic.name = "StoryPicture"
	pic.art_file = m["picture"]
	pic.light_file = m["light"]
	pic.title = m["title"]
	pic.color = m["color"]
	pic.custom_minimum_size = Vector2(w, w * (0.40 if not UITheme.phone_pages else 0.34 if not up else 0.62))
	pic.moving = ui.effects_level() != "off" and not UITheme.reduced_motion
	col.add_child(pic)
	var words = MarginContainer.new()
	for side in ["left", "right"]:
		words.add_theme_constant_override("margin_" + side, 26)
	col.add_child(words)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	words.add_child(v)
	var story_text = _para(v, m["text"], 17, Color("#e8e4f4"))
	story_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	story_text.name = "StoryText"
	var line = _para(v, m["line"], 14, m["color"])
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.name = "StoryLine"
	var row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	var close = func():
		shade.visible = false
		shade.queue_free()
	if moments.is_empty():
		var look_b = ui._add_button(row, "SHOW ME", func():
			close.call()
			if m["go"] == OVERVIEW:
				world.open_place(OVERVIEW)
			else:
				go_to(world, m["go"]))
		look_b.name = "StoryLook"
		look_b.custom_minimum_size = Vector2(170, 52 if UITheme.touch else 46)
	var next = UITheme.primary(ui._add_button(row, "CONTINUE", func():
		close.call()
		story(world)))
	next.name = "StoryContinue"
	next.set_meta("back", true)
	next.custom_minimum_size = Vector2(190, 52 if UITheme.touch else 46)
	ui.sfx(m["sound"])

# ---------- drawn parts ----------
# A power's picture in a round rim.
class Icon extends Control:
	var file = ""
	var rim = Color.WHITE
	func setup(path, color, side) -> Control:
		file = path
		rim = color
		custom_minimum_size = Vector2(side, side)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		return self
	func _draw():
		var r = Rect2(Vector2.ZERO, size).grow(-1)
		var tex = CardWidget.texture_for(self, file, 128)
		if tex != null:
			draw_texture_rect(tex, r, false)
		var sb = StyleBoxFlat.new()
		sb.draw_center = false
		sb.border_color = Color(rim, 0.8)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(4)
		draw_style_box(sb, r)

# Wins toward something, as small suns: lit ones are won.
class Pips extends Control:
	var have = 0
	var need = 3
	var color = Color.WHITE
	func setup(now, whole, c) -> Control:
		have = now
		need = whole
		color = c
		custom_minimum_size = Vector2(need * 20 + 2, 20)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		return self
	func _draw():
		for i in range(need):
			Pips.sun(self, Vector2(11 + i * 20, size.y / 2.0), 5.0, i < have, color)
	static func sun(on: CanvasItem, c: Vector2, r: float, lit: bool, tone: Color):
		on.draw_circle(c, r + 2.5, Color(0.02, 0.01, 0.06, 0.9))
		if not lit:
			on.draw_arc(c, r, 0, TAU, 18, Color(tone, 0.45), 1.5, true)
			return
		on.draw_circle(c, r, tone)
		for i in range(8):
			var d = Vector2.from_angle(TAU * i / 8.0)
			on.draw_line(c + d * (r + 1.0), c + d * (r + 3.5), tone, 1.5, true)

# A painting that fills its box, with a title over its foot; `light_file` comes up through it like a sunrise.
class Painting extends Control:
	var art_file = ""
	var light_file = ""
	var title = ""
	var color = Color.WHITE
	var moving = false
	var dawn = 0.0:
		set(v):
			dawn = v
			queue_redraw()
	func _ready():
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		if light_file == "":
			return
		if not moving:
			dawn = 1.0
			return
		var t = create_tween()
		t.tween_interval(0.7)
		t.tween_property(self, "dawn", 1.0, 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	func _cover(tex, a):
		var ts = tex.get_size()
		var k = max(size.x / ts.x, size.y / ts.y)
		var src = size / k
		draw_texture_rect_region(tex, Rect2(Vector2.ZERO, size), Rect2((ts - src) * Vector2(0.5, 0.4), src), Color(1, 1, 1, a))
	func _draw():
		draw_rect(Rect2(Vector2.ZERO, size), Color("#07060f"))
		var dark = CardWidget.texture_for(self, art_file, 1152)
		if dark != null and dawn < 1.0:
			_cover(dark, 1.0)
		if light_file != "" and dawn > 0.0:
			var light = CardWidget.texture_for(self, light_file, 1152)
			if light != null:
				_cover(light, dawn)
			var glow = sin(dawn * PI) * 0.5   # the flash of the sun coming over the edge
			if glow > 0.01:
				var warm = Color(1.0, 0.86, 0.55, glow)
				draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]),
					PackedColorArray([Color(warm, 0.0), Color(warm, 0.0), warm, warm]))
		if title == "":
			return
		var veil = Color(0.03, 0.03, 0.09, 0.94)
		var top = size.y * 0.45
		draw_polygon(PackedVector2Array([Vector2(0, top), Vector2(size.x, top), size, Vector2(0, size.y)]),
			PackedColorArray([Color(veil, 0.0), Color(veil, 0.0), veil, veil]))
		var font = UITheme.display(700, 3)
		if font == null:
			font = get_theme_default_font()
		var fs = UITheme.fs(30)
		while fs > 14 and font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > size.x - 40:
			fs -= 1
		var tw = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var at = Vector2((size.x - tw) / 2.0, size.y - 18)
		draw_string_outline(font, at, title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0, 0, 0, 0.8))
		draw_string(font, at, title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color.lightened(0.25))

# One place of the overview: its dark painting behind its name.
class PlaceRow extends Button:
	var label = ""
	var line = ""
	var file = ""
	var tone = Color.WHITE
	func setup(name_text, sub, picture, color):
		label = str(name_text).to_upper()
		line = str(sub)
		file = picture
		tone = color
		flat = true
		clip_contents = true
		custom_minimum_size = Vector2(0, 58)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
	func _draw():
		var r = Rect2(Vector2.ZERO, size)
		var tex = CardWidget.texture_for(self, file, 768)
		if tex != null:
			var ts = tex.get_size()
			var h = ts.x * size.y / max(1.0, size.x)
			draw_texture_rect_region(tex, r, Rect2(0, (ts.y - h) * 0.45, ts.x, h), Color(1.5, 1.45, 1.6) if is_hovered() else Color(1.2, 1.15, 1.3))
		var veil = Color(0.03, 0.02, 0.08, 0.86)
		draw_polygon(PackedVector2Array([r.position, Vector2(size.x * 0.75, 0), Vector2(size.x * 0.75, size.y), Vector2(0, size.y)]),
			PackedColorArray([veil, Color(veil, 0.0), Color(veil, 0.0), veil]))
		var font = UITheme.display(700, 1)
		if font == null:
			font = get_theme_default_font()
		var fs = UITheme.fs(15)
		draw_string(font, Vector2(14, size.y / 2.0 - 2), label, HORIZONTAL_ALIGNMENT_LEFT, size.x - 24, fs, Color.WHITE)
		draw_string(get_theme_default_font(), Vector2(14, size.y / 2.0 + UITheme.fs(13) + 2), line, HORIZONTAL_ALIGNMENT_LEFT, size.x - 24, UITheme.fs(13), tone.lightened(0.3))
		var rim = StyleBoxFlat.new()
		rim.draw_center = false
		rim.set_border_width_all(1)
		rim.set_corner_radius_all(8)
		rim.border_color = Color(tone, 1.0 if is_hovered() else 0.55)
		draw_style_box(rim, r)

# The campaign over the map: a black sun, its name, what comes next, and the runs left as lamps going out.
class Banner extends Button:
	var title = ""
	var line = ""
	var pips = []      # [lamps gone out, lamps in all]
	var count = 0
	var chosen = false
	var asleep = false
	var moving = false
	var beat = 0.0:
		set(v):
			beat = v
			queue_redraw()
	func _ready():
		flat = true
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		if moving and not asleep:
			var t = create_tween().set_loops()
			t.tween_property(self, "beat", 1.0, 1.6).set_trans(Tween.TRANS_SINE)
			t.tween_property(self, "beat", 0.0, 1.6).set_trans(Tween.TRANS_SINE)
	func _draw():
		var tone = DAWN if asleep else VIOLET
		var sb = StyleBoxFlat.new()
		sb.bg_color = Color(0.045, 0.02, 0.10, 0.94)
		sb.set_corner_radius_all(int(size.y / 2.0))
		sb.set_border_width_all(1)
		sb.border_color = Color(tone, 1.0 if chosen or is_hovered() else 0.55)
		sb.shadow_color = Color(tone, 0.16 + 0.14 * beat)
		sb.shadow_size = 10
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		var c = Vector2(size.y / 2.0 + 2, size.y / 2.0)
		for i in range(4):
			draw_circle(c, 17.0 - i * 1.5 + beat * 1.5, Color(tone, 0.10 + 0.07 * i))
		draw_circle(c, 11.0, Color("#050308") if not asleep else DAWN)
		var font = UITheme.display(700, 1)
		var small = get_theme_default_font()
		if font == null:
			font = small
		if count > 0:
			var n = str(count)
			var nf = UITheme.fs(13)
			draw_string(font, c + Vector2(-font.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, nf).x / 2.0, nf * 0.36), n, HORIZONTAL_ALIGNMENT_LEFT, -1, nf, Color("#e6d8ff"))
		var x = size.y + 6
		var right = size.x - 18
		if not pips.is_empty():
			right -= int(pips[1]) * 17
			for i in range(int(pips[1])):
				var at = Vector2(right + 12 + i * 17, size.y / 2.0)
				var out = i < int(pips[0])
				draw_circle(at, 5.5, Color(0, 0, 0, 0.7))
				if out:
					draw_arc(at, 4.5, 0, TAU, 14, Color(0.6, 0.55, 0.75, 0.6), 1.2, true)
				else:
					draw_circle(at, 7.0, Color(DAWN, 0.18))
					draw_circle(at, 4.0, DAWN)
		var fs = UITheme.fs(13)
		while fs > 10 and font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > right - x:
			fs -= 1
		draw_string(font, Vector2(x, size.y / 2.0 - 3), title, HORIZONTAL_ALIGNMENT_LEFT, right - x, fs, tone.lightened(0.2))
		draw_string(small, Vector2(x, size.y / 2.0 + UITheme.fs(12) + 1), line, HORIZONTAL_ALIGNMENT_LEFT, right - x, UITheme.fs(12), UITheme.TEXT)

# Smoke over the held places. Each cloud is a dark stain, a violet glow and a few turning puffs of one small picture, moved
# by tweens on plain sprites: no shader, nothing full-screen, nothing worked out per frame.
class Veil extends Control:
	var view = null       # the WorldMapView: where the painting is drawn
	var moving = false
	var clouds = []       # [{at, level, node}]
	var dawns = []
	var reach_from = Vector2(-1, -1)
	var reach_to = Vector2(-1, -1)
	static var _stain = null

	func _init():
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)
		resized.connect(place)

	func add_cloud(at: Vector2, level: int):
		clouds.append({"at": at, "level": level, "node": null})

	func add_dawn(at: Vector2):
		dawns.append(at)

	static func stain() -> GradientTexture2D:
		if _stain == null:
			var g = Gradient.new()
			g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
			g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.75), Color(1, 1, 1, 0)])
			_stain = GradientTexture2D.new()
			_stain.gradient = g
			_stain.width = 128
			_stain.height = 128
			_stain.fill = GradientTexture2D.FILL_RADIAL
			_stain.fill_from = Vector2(0.5, 0.5)
			_stain.fill_to = Vector2(1.0, 0.5)
		return _stain

	func _ready():
		var smoke = load(SMOKE)
		for i in range(clouds.size()):
			var c = clouds[i]
			var n = Node2D.new()
			add_child(n)
			c["node"] = n
			_sprite(n, Veil.stain(), Color(0.012, 0.0, 0.035, 0.86), 2.6, Vector2.ZERO)
			_sprite(n, Veil.stain(), Color(LEVEL_COLOURS[clamp(c["level"], 0, 2)], 0.30), 1.5, Vector2.ZERO)
			var puffs = 6 + 2 * c["level"]
			for k in range(puffs):   # a violet rim of smoke behind, black smoke rolling over it
				var ang = TAU * k / float(puffs) + i
				var rim = k % 2 == 0
				var s = _sprite(n, smoke, Color("#6b45b8") if rim else Color("#1c1130"), 1.05 + 0.16 * (k % 3), Vector2.from_angle(ang) * Vector2(82.0, 62.0) * (1.0 if rim else 0.62))
				s.rotation = ang * 2.0
				if moving:
					var t = s.create_tween().set_loops()
					t.tween_property(s, "rotation", s.rotation + (TAU if k % 2 == 0 else -TAU), 46.0 + 9.0 * k)
			if moving:
				var b = n.create_tween().set_loops()
				b.tween_property(n, "modulate", Color(1.12, 1.08, 1.2, 0.90), 2.4 + 0.3 * (i % 3)).set_trans(Tween.TRANS_SINE)
				b.tween_property(n, "modulate", Color.WHITE, 2.4 + 0.3 * (i % 3)).set_trans(Tween.TRANS_SINE)
		place()

	func _sprite(parent, tex, tone, grow, at) -> Sprite2D:
		var s = Sprite2D.new()
		s.texture = tex
		s.modulate = tone
		s.position = at
		s.scale = Vector2.ONE * grow * (128.0 / tex.get_width())
		parent.add_child(s)
		return s

	func point(at: Vector2) -> Vector2:
		var r = view.picture_rect(Vector2(1536, 1024))
		return r.position + r.size * at

	func place():
		if view == null:
			return
		var k = view.picture_rect(Vector2(1536, 1024)).size.x / 1000.0
		for c in clouds:
			if c["node"] != null:
				c["node"].position = point(c["at"])
				c["node"].scale = Vector2.ONE * clamp(k, 0.7, 1.5) * (0.9 + 0.12 * c["level"])
		queue_redraw()

	func _draw():
		if view == null:
			return
		for d in dawns:   # morning light on the lands you freed
			var side = 170.0
			draw_texture_rect(Veil.stain(), Rect2(point(d) - Vector2(side, side) / 2.0, Vector2(side, side)), false, Color(1.0, 0.82, 0.45, 0.30))
		if reach_to.x < 0 or reach_from.x < 0:
			return
		# the trail it creeps along
		var a = point(reach_from)
		var b = point(reach_to)
		var mid = (a + b) / 2.0 + (b - a).orthogonal() * 0.16
		var steps = int(clamp(a.distance_to(b) / 13.0, 6, 60))
		for i in range(1, steps):
			var t = float(i) / steps
			var p = a.lerp(mid, t).lerp(mid.lerp(b, t), t)
			var r = 6.0 - 3.6 * t
			draw_circle(p, r + 2.0, Color(0.02, 0.0, 0.05, 0.55))
			draw_circle(p, r, Color(VIOLET_DEEP.lerp(VIOLET, t), 0.9 - 0.35 * t))
