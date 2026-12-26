extends RefCounted
# The Adventures page (Thomas, 2026-12-08: PoC's flow for PC and phone): a painted world map with a pin per place
# (src/content/world_maps.gd), the current champion at the bottom left (Champion page, Swap), the Journey and Game
# modes tiles on the left, and a side panel on the right when a pin is tapped: that place's adventures, the chosen
# one's picture and details, curses, and START. It replaces the old "Get ready" page as the way into a normal
# adventure; relics, stars, Marks and looks are set on the champion page. A second champion goes along through "Partner"
# (src/ui/pair_ui.gd). "More options" still opens the old page (testing profile) on the same choice.
const UITheme = preload("res://src/ui/ui_theme.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")
const ArtTile = preload("res://src/ui/art_tile.gd")
const Journeys = preload("res://src/progression/journeys.gd")
const LengthChoice = preload("res://src/ui/length_choice.gd")
const PairUI = preload("res://src/ui/pair_ui.gd")
const RunExtras = preload("res://src/adventure/run_extras.gd")
const Prestige = preload("res://src/progression/prestige.gd")
const WorldMaps = preload("res://src/content/world_maps.gd")
const WorldMapView = preload("res://src/ui/world_map_view.gd")
const MapPan = preload("res://src/ui/map_pan.gd")
const AdventurePicker = preload("res://src/ui/adventure_picker.gd")
const RegionIcon = preload("res://src/ui/region_icon.gd")
const Seasons = preload("res://src/adventure/seasons.gd")
const Expeditions = preload("res://src/progression/expeditions.gd")
const Stronghold = preload("res://src/progression/stronghold.gd")
const SettingsModel = preload("res://src/ui/settings_model.gd")

var menus
var ui
var champ = ""
var map_id = ""
var place_id = ""      # the side panel's place ("" = closed; WorldMaps.OTHER = adventures no pin lists)
var adventure = ""     # the chosen adventure
var journey = -1       # the chosen Journey leg (its adventure is `adventure`)
var prestige = 0
var back_to = null     # where Back goes (null: the home menu)
var view = null        # WorldMapView (tests read it)
var panel_scroll = null

# The left column (the tiles and the champion's box): on a sideways phone as wide as the box, so no pin hides under it.
func side_w() -> float:
	return 304.0 if UITheme.phone_pages and not UITheme.upright else 230.0

func _init(menu_screens):
	menus = menu_screens
	ui = menus.ui

func db():
	return ui.db

func prog():
	return ui.progression

# Opens the page on a champion (default: the one played last) with its next Journey leg chosen.
func open(champ_id = "", back = null):
	back_to = back
	champ = champ_id if champ_id != "" else menus.adventure_setup().last_champion()
	if champ == "" or not db().champions.has(champ):
		menus.show_roster(func(id): open(id, back), back if back != null else menus.show_menu)
		return
	ui.profile["last_champion"] = champ
	prestige = 0
	_choose_next_leg()
	show()

func _choose_next_leg():
	var next = menus.adventure_setup().next_leg(champ)
	adventure = str(next.get("adventure", ""))
	journey = int(next.get("index", -1))
	place_id = ""
	if adventure != "" and db().adventures.has(adventure):
		map_id = WorldMaps.map_for(adventure, db().adventures[adventure])

# Every adventure this champion can go on (normal first, then Nightmares).
func adventure_ids() -> Array:
	var ids = AdventurePicker.new(menus.adventure_setup()).adventure_ids(champ)
	return ids[0] + ids[1]

func groups() -> Dictionary:
	return WorldMaps.group(db().adventures, adventure_ids())

func maps_shown() -> Array:
	return WorldMaps.maps_with(db().adventures, adventure_ids())

func show():
	if not db().champions.has(champ) or prog().why_locked(champ) != "":
		open("", back_to)
		return
	var shown = maps_shown()
	if not shown.has(map_id):
		map_id = shown[0] if not shown.is_empty() else ""
	var keep = panel_scroll.scroll_vertical if ui.screen == "world_map" and is_instance_valid(panel_scroll) else 0
	ui.screen = "world_map"
	var dark = ui.dark_ui().look(place_id)   # the Encroaching Dark (src/ui/dark_ui.gd)
	menus.selected_champion = champ
	var page = menus._header("Adventures", true, back)
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation", 0)
	if menus.upright_pages():   # upright (600 wide): the map tabs and RUN CODE get a strip of their own
		var strip = ScrollContainer.new()
		strip.name = "WorldMapTabStrip"
		strip.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		strip.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
		page.add_child(strip)
		var srow = HBoxContainer.new()
		srow.add_theme_constant_override("separation", 6)
		strip.add_child(srow)
		_map_tabs(srow, shown)
		# RUN CODE goes up into the title bar, beside ADVENTURES: in the strip it was cut off at the right edge
		_surprise_button(page.get_node("TitleBar").get_child(0))
		_run_code_button(page.get_node("TitleBar").get_child(0))
	else:
		_map_tabs(page.get_node("TitleBar").get_child(0), shown)
		_surprise_button(page.get_node("TitleBar").get_child(0))
		_run_code_button(page.get_node("TitleBar").get_child(0))
	var area = Control.new()
	area.name = "WorldMapArea"
	area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	area.clip_contents = true
	page.add_child(area)
	var g = groups()
	var m = WorldMaps.map_of(map_id)
	view = WorldMapView.new().setup(ArtFolder.find("maps", str(m.get("art", ""))))
	view.name = "WorldMapView"
	view.inset_left = side_w() + 16.0
	view.set_spots(m.get("places", []).filter(func(p): return g.has(p["id"])).map(func(p): return Vector2(float(p["x"]), float(p["y"]))))
	view.inset_top = DARK_ROOM if dark and not menus.upright_pages() and not banner_in_bar() else 0.0
	if menus.upright_pages():
		_upright_map(area)
	else:
		view.set_anchors_preset(Control.PRESET_FULL_RECT)
		area.add_child(view)
	var leg_adv = _leg_adventure()
	if dark:
		view.add_veil(ui.dark_ui().veil(view, m.get("places", [])))
	for p in m.get("places", []):
		if not g.has(p["id"]):
			continue
		var ids = g[p["id"]]
		var pr = WorldMaps.progress(ids, ui.profile["adventures"]["completed"])
		var open_ids = ids.filter(func(a): return prog().why_adventure_locked(a) == "")
		var region = str(p.get("regions", [""])[0]) if not p.get("regions", []).is_empty() else ""
		# reward slots (2026-12-10): "claimed of all" first-win slots of the place's adventures, else adventures done
		var slots = place_slots(ids)
		var pin = WorldMapView.Pin.new().setup_pin(p["name"], region, ("%d/%d" % [slots["used"], slots["count"]]) if slots["count"] > 0 else ("%d/%d" % pr), open_ids.is_empty())
		pin.name = "Pin_" + p["id"]
		pin.tooltip_text = "%s\n%d of %d adventures completed" % [p["name"], pr[0], pr[1]] + (("\n%d of %d rewards claimed (each adventure pays its first %d winning champions)" % [slots["used"], slots["count"], slots["per"]]) if slots["count"] > 0 else "")
		pin.chosen = p["id"] == place_id
		pin.glow = leg_adv != "" and ids.has(leg_adv)
		if dark:
			pin.dark = ui.dark_ui().pin_state(p["id"])
		pin.pressed.connect(open_place.bind(p["id"]))
		view.add_pin(pin, Vector2(float(p["x"]), float(p["y"])))
	_side(area, g)
	_champion_chip(area)
	if dark:
		_dark_banner(area)
	if menus.upright_pages():
		for t in area.get_node("WorldMapSide").get_children():
			t.custom_minimum_size = Vector2(0, UPRIGHT_TILE_H)
			t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if place_id != "":
		_panel(area, g)
		menus._restore_scroll(panel_scroll, keep)
	if dark:
		ui.dark_ui().story_soon(self)
	if ui.pairs_on() and not PairUI.choices(ui, champ, adventure).is_empty():
		ui.feature_look("pairs")   # (the first time two could go: src/ui/feature_cards.gd)
	ui.render_count += 1

func back():
	if back_to != null:
		back_to.call()
	else:
		menus.show_menu()

# The Encroaching Dark's banner: over the middle of the map, upright phones between the tiles and the map.
const DARK_ROOM = 58.0

# Sideways phones: in the title bar, where there is room for it, so the map keeps its height.
func banner_in_bar() -> bool:
	return UITheme.phone_pages and not menus.upright_pages() and ui._content_w() > 1060.0

func _dark_banner(area):
	var b = ui.dark_ui().banner(self)
	var h = ui.dark_ui().BANNER_H
	if banner_in_bar():
		var bar = area.get_parent().get_node("TitleBar").get_child(0)
		bar.add_child(b)
		bar.move_child(b, bar.get_node("PageTitle").get_index() + 1)
		b.custom_minimum_size = Vector2(252, h)
		b.title = "THE DARK NEARS" if not b.pips.is_empty() else "THE DARK"
		b.line = ui.dark_ui().status_line(true)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		return
	area.add_child(b)
	if menus.upright_pages():
		b.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		b.offset_left = 8
		b.offset_right = -8
		b.offset_top = UPRIGHT_TILE_H + 18.0
	else:
		var taken = panel_width() + 8.0 if place_id != "" else 0.0   # the open side panel
		var room = ui._content_w() - view.inset_left - taken
		var wide = min(430.0, room - 12.0)
		var mid = (view.inset_left - taken) / 2.0
		b.set_anchors_preset(Control.PRESET_CENTER_TOP)
		b.offset_left = mid - wide / 2.0
		b.offset_right = mid + wide / 2.0
		b.offset_top = 8.0
	b.offset_bottom = b.offset_top + h

# The maps along the title bar (Regions, Worlds Beyond, Astralab), only those with adventures for this champion.
func _map_tabs(bar, shown):
	if shown.size() < 2:
		return
	var row = HBoxContainer.new()
	row.name = "WorldMapTabs"
	row.add_theme_constant_override("separation", 6)
	row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_child(row)
	for mid in shown:
		var b = UITheme.tab(ui._add_button(row, str(WorldMaps.map_of(mid).get("name", mid)), set_map.bind(mid)), mid == map_id)
		b.name = "MapTab_" + mid
		b.custom_minimum_size = Vector2(0, 48 if UITheme.phone_pages else 38)
		b.set_meta("chip", true)

# A champion, a star set and an adventure picked for you (src/ui/surprise_panel.gd).
func _surprise_button(bar):
	if UITheme.upright or not menus.Surprise.ready(db(), prog()):   # (no room beside the title upright: home has it)
		return
	var b = ui._add_button(bar, "SURPRISE ME", ui.open_surprise)
	b.name = "SurpriseOpen"
	b.custom_minimum_size = Vector2(0, 48 if UITheme.phone_pages else 38)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.set_meta("chip", true)
	b.tooltip_text = menus.SURPRISE_TIP

# Play a friend's shared run (src/ui/run_code_panel.gd).
func _run_code_button(bar):
	var b = ui._add_button(bar, "RUN CODE", ui.open_run_code)
	b.name = "RunCodeOpen"
	b.custom_minimum_size = Vector2(0, 48 if UITheme.phone_pages else 38)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.set_meta("chip", true)
	b.tooltip_text = "Play a friend's run from their run code: the same map, offers and battles."

func set_map(mid):
	if mid == map_id:
		return
	map_id = mid
	place_id = ""
	ui.sfx("click")
	show()

# Upright (600 wide): the side tiles are a row above the map and the champion chip sits under it; the picture
# fills the height between them and is wider than the screen, so a finger drag moves it sideways (MapPan, as the
# adventure map). A 600 px wide picture put the nine region pins on top of each other.
const UPRIGHT_MAP_FOOT = 166.0   # the champion chip under the map
const UPRIGHT_MAP_PAD = 90.0     # room left and right of the picture, for the pins on its edges
func _upright_map(area):
	var pan = MapPan.new()
	pan.name = "WorldMapPan"
	pan.set_anchors_preset(Control.PRESET_FULL_RECT)
	pan.offset_top = UPRIGHT_TILE_H + 20.0
	pan.offset_bottom = -UPRIGHT_MAP_FOOT
	area.add_child(pan)
	view.inset_left = UPRIGHT_MAP_PAD
	view.inset_right = UPRIGHT_MAP_PAD
	var h = 560.0
	pan.set_content(view, upright_extent(h))
	pan.focus_on(upright_extent(h) / 2.0)
	pan.resized.connect(func():
		if pan.size.y > 1 and not is_equal_approx(pan.extent.y, pan.size.y):
			var ext = upright_extent(pan.size.y)
			pan.extent = ext
			view.custom_minimum_size = ext
			view.size = ext
			pan.focus_on(_upright_focus(ext)))
	_edge_arrows(area, pan)

# Upright: round arrows on the map's left and right edges while more of it lies that way (UI pass 16: the map
# showed four of twelve places with nothing to say the rest were a drag away). A tap glides the map most of a view.
func _edge_arrows(area, pan):
	var arrows = []
	for dir in [-1, 1]:
		var b = Button.new()
		b.name = "WorldMapMore" + ("Left" if dir < 0 else "Right")
		b.text = "\u2039" if dir < 0 else "\u203a"
		b.add_theme_font_override("font", UITheme.symbols())
		b.add_theme_font_size_override("font_size", 34)
		b.add_theme_color_override("font_color", UITheme.GOLD_BRIGHT)
		var box = UITheme.glass(false, 26)
		b.add_theme_stylebox_override("normal", box)
		b.add_theme_stylebox_override("hover", box)
		b.add_theme_stylebox_override("pressed", box)
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.custom_minimum_size = Vector2(52, 52)
		b.size = Vector2(52, 52)
		b.tooltip_text = "More of the map this way (or drag it)"
		b.set_anchors_preset(Control.PRESET_CENTER_LEFT if dir < 0 else Control.PRESET_CENTER_RIGHT)
		var y = (UPRIGHT_TILE_H + 20.0 - UPRIGHT_MAP_FOOT) / 2.0
		b.offset_top = y - 26
		b.offset_bottom = y + 26
		b.offset_left = 8 if dir < 0 else -60
		b.offset_right = 60 if dir < 0 else -8
		b.pressed.connect(func(): _glide_by(pan, -dir * pan.view_size().x * 0.6))
		area.add_child(b)
		arrows.append(b)
	var show = func(at):
		var r = pan.room()
		arrows[0].visible = at.x < -2.0
		arrows[1].visible = at.x > -r.x + 2.0
	var before = pan.moved
	pan.moved = func(at):
		if before.is_valid():
			before.call(at)
		show.call(at)
	show.call(pan.offset)

func _glide_by(pan, dx):
	var last = {"v": 0.0}
	var step = func(v):
		pan.pan_by(Vector2(v - last["v"], 0))
		last["v"] = v
	if not pan.is_inside_tree() or UITheme.reduced_motion:
		step.call(dx)
		return
	ui.sfx("click")
	var t = pan.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_method(step, 0.0, dx, 0.35)

# The map's size at a height: the picture's 3:2 at that height, plus the pads.
static func upright_extent(h) -> Vector2:
	return Vector2(round(h * 1.5 + UPRIGHT_MAP_PAD * 2.0), round(h))

# Where the upright map opens: on the chosen place, else the Journey's next place, else the middle.
func _upright_focus(ext) -> Vector2:
	for p in view.pins:
		if is_instance_valid(p[0]) and (p[0].chosen or p[0].glow):
			var r = view.picture_rect(Vector2(1536, 1024))
			return r.position + r.size * p[1]
	return ext / 2.0

# ---------- the left side: Journey, Game modes, adventures with no pin ----------
const UPRIGHT_TILE_H = 96.0
const SIDE_ROOM = 312.0   # what a phone held sideways has above the champion's box
func _side(area, g):
	var upright = menus.upright_pages()
	var col = VBoxContainer.new() if not upright else HBoxContainer.new()
	col.name = "WorldMapSide"
	col.position = Vector2(12, 12)
	col.custom_minimum_size.x = side_w()
	col.add_theme_constant_override("separation", 10 if not upright else 8)
	area.add_child(col)
	var tile_h = 104.0 if UITheme.phone_pages else 116.0
	if upright:   # a row across the top: the tiles share the width
		col.set_anchors_preset(Control.PRESET_TOP_WIDE)
		col.offset_left = 8
		col.offset_right = -8
		col.offset_top = 10
		tile_h = UPRIGHT_TILE_H   # (show() then lets the tiles share the row's width)
	var j = Journeys.new(db(), prog())
	var legs = j.legs(champ)
	if not legs.is_empty():
		var done = legs.filter(func(l): return l["done"]).size()
		var next = menus.adventure_setup().next_leg(champ)
		var t = ArtTile.new()
		t.name = "JourneyTile"
		t.custom_minimum_size = Vector2(side_w(), tile_h)
		t.tag = "%d/%d" % [done, legs.size()]
		t.selected = journey >= 0
		var line = ("Next: " + str(next["name"])) if not next.is_empty() else "Every leg done"
		var pic = AdventurePicker.new(menus.adventure_setup()).leg_picture(champ, next if not next.is_empty() else legs[legs.size() - 1])
		t.setup("JOURNEY", [line], pic)
		t.tooltip_text = str(j.template_for(champ).get("name", "Journey")) + "\n" + line
		if next.is_empty():
			t.disabled = true
		else:
			t.pressed.connect(choose_leg.bind(int(next["index"])))
		col.add_child(t)
	var modes = ArtTile.new()
	modes.name = "ModesTile"
	modes.custom_minimum_size = Vector2(side_w(), tile_h * 0.8)
	modes.setup("GAME MODES", ["Endless, drafts, daily runs"], ArtFolder.find("backgrounds", "rift_below"))
	modes.pressed.connect(menus.show_modes)
	col.add_child(modes)
	if ui.feature_open("stronghold"):   # (a new player meets these later: src/progression/intro_features.gd)
		_stronghold_tile(col, tile_h)
	_season_tile(col, tile_h)
	if g.has(WorldMaps.OTHER):
		var other = ArtTile.new()
		other.name = "OtherTile"
		other.custom_minimum_size = Vector2(side_w(), tile_h * 0.8)
		other.selected = place_id == WorldMaps.OTHER
		other.setup("MORE ADVENTURES", ["%d more" % g[WorldMaps.OTHER].size()], ArtFolder.find("backgrounds", "menu"))
		other.pressed.connect(open_place.bind(WorldMaps.OTHER))
		col.add_child(other)
	if UITheme.phone_pages and not upright:   # they all stand above the champion's box
		var sum = 0.0
		for t in col.get_children():
			sum += t.custom_minimum_size.y
		var k = (SIDE_ROOM - 8.0 * (col.get_child_count() - 1)) / max(1.0, sum)
		if k < 1.0:
			col.add_theme_constant_override("separation", 8)
			for t in col.get_children():
				t.custom_minimum_size.y = floor(t.custom_minimum_size.y * k)

# Your keep and the champions out on missions from it (src/ui/stronghold_screen.gd, expeditions_screen.gd): who is out or
# back with a story, and whether a room can be built on.
func _stronghold_tile(col, tile_h):
	var t = ArtTile.new()
	t.name = "StrongholdTile"
	t.custom_minimum_size = Vector2(side_w(), tile_h * 0.8)
	var out = Expeditions.state(ui.profile).get("away", []).size()
	var back = Expeditions.waiting(ui.profile, ui.local_now()).size()
	var build = not Stronghold.ready(ui.profile).is_empty()
	# a gold rim and one line say it (clean-up 2026-12-23: a tag as well lay over the name on phones)
	t.selected = back > 0 or build
	var line = "%d back with a story" % back if back > 0 else "Ready to build" if build else "Expeditions: %d out" % out if out > 0 else "Rooms and expeditions"
	t.setup("STRONGHOLD", [line], ArtFolder.find("stronghold", Stronghold.look(Stronghold.levels(ui.profile) / 3)))
	t.tooltip_text = "Your home between adventures. Build its rooms with stone for lasting perks, and send champions you are not playing on missions."
	t.pressed.connect(func():
		if back > 0:
			menus.show_expeditions(show)
		else:
			menus.show_stronghold(show))
	col.add_child(t)

# The rule season every adventure started now gets (src/adventure/seasons.gd); a tap opens Settings > Gameplay,
# where it can be turned off. Not shown when seasons are off or on the sandbox profile.
func _season_tile(col, tile_h):
	var st = ui.profile.get("settings", {}) if ui.profile != null else {}
	if ui.profile == null or ui.profile.get("sandbox", false) or not bool(SettingsModel.value(st, "rule_seasons")) or not ui.feature_open("seasons"):
		return
	var now = ui.local_now()
	var s = Seasons.current(db(), now)
	if s.is_empty():
		return
	var t = ArtTile.new()
	t.name = "SeasonTile"
	t.custom_minimum_size = Vector2(side_w(), tile_h * 0.7)
	var left = Seasons.days_left(now)
	t.setup(str(s["name"]).to_upper(), ["%d day%s left" % [left, "" if left == 1 else "s"]], ArtFolder.find("backgrounds", "starweald"))
	t.tooltip_text = "%s\n%s\nEvery adventure you start this season has it. Next: %s.\nTap to turn seasons off in Settings." % [s["name"], s["text"], Seasons.next_name(now)]
	t.pressed.connect(open_season_settings)
	col.add_child(t)

func open_season_settings():
	menus.show_settings()
	menus.settings_screen.open_advanced("gameplay")

# ---------- the champion at the bottom left ----------
func _champion_chip(area):
	var c = db().champions[champ]
	var chip = PanelContainer.new()
	chip.name = "ChampionChip"
	chip.add_theme_stylebox_override("panel", UITheme.glass(false, 12))
	chip.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	chip.anchor_top = 1.0
	chip.anchor_bottom = 1.0
	chip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	chip.offset_left = 12
	chip.offset_bottom = -12
	chip.offset_top = -12
	area.add_child(chip)
	# a sideways phone: the buttons under the face, so that the box keeps to the side column (beside it they reached
	# over the map and covered a place)
	var low = UITheme.phone_pages and not UITheme.upright
	var stack = VBoxContainer.new()
	stack.add_theme_constant_override("separation", 8)
	chip.add_child(stack)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	stack.add_child(row)
	var second = partner()
	if second != "":   # two go together: both of them, with the letter of their synergy between them
		var r = PairUI.rating(ui, champ, second)
		var two = PairUI.faces(ui, champ, second, r["tier"], 82.0 if UITheme.phone_pages else 90.0, open_champion_page, open_partners)
		two.name = "ChipPair"
		two.get_node("PairTier").tooltip_text = "Synergy: %s, %.1f of 10" % [r["tier"], r["score"]]
		row.add_child(two)
	else:   # the painting cut at the face: a whole small portrait with its badges showed no champion at this size
		var por = ArtTile.new()
		por.name = "ChipPortrait"
		por.face = true
		por.custom_minimum_size = Vector2(82, 88) if UITheme.phone_pages else Vector2(92, 104)
		por.setup("", [], db().art_file(c["card"]))
		por.set_meta("zoom_card", c["card"])
		por.tooltip_text = "%s: champion page" % c["name"]
		por.pressed.connect(open_champion_page)
		row.add_child(por)
	var info = VBoxContainer.new()
	info.add_theme_constant_override("separation", 2)
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(info)
	var n = ui._add_label(info, str(c["name"]) if second == "" else "%s & %s" % [PairUI.PairSynergy.short_name(db(), champ), PairUI.PairSynergy.short_name(db(), second)], 15, UITheme.GOLD_BRIGHT)
	UITheme.heading(n, 15, UITheme.GOLD_BRIGHT, 1, 700)
	n.custom_minimum_size.x = 150 if not low else 120
	if low:
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n.clip_text = true
	n.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	ui._add_label(info, "LEVEL %d" % prog().level(champ) if second == "" else "LEVELS %d AND %d" % [prog().level(champ), prog().level(second)], 12, UITheme.TEXT)
	if second == "":
		var stars = menus.StarRow.for_champion(prog(), champ)
		stars.custom_minimum_size = Vector2(110, 16)
		info.add_child(stars)
	var btns = HBoxContainer.new()
	btns.add_theme_constant_override("separation", 6)
	(info if not low else stack).add_child(btns)
	if second == "" or not (UITheme.upright and UITheme.phone_pages):   # (no room beside two faces; a tap on the first opens it)
		var page_b = ui._add_button(btns, "Champion", open_champion_page)
		page_b.name = "ChipChampionPage"
		page_b.set_meta("chip", true)
		page_b.tooltip_text = "Relics, stars, Marks, deck and looks"
	var swap = ui._add_button(btns, "Swap", swap_champion)
	swap.name = "ChipSwap"
	swap.set_meta("chip", true)
	if ui.pairs_on() and not PairUI.choices(ui, champ, adventure).is_empty():
		var add = ui._add_button(btns, "+ Partner" if second == "" else "Partner", open_partners)
		add.name = "ChipPartnerPage"
		add.set_meta("chip", true)
		add.tooltip_text = "Take a second champion along: both decks and star powers, half the XP each" if second == "" else "Change the partner, or go alone"
	if low:
		chip.custom_minimum_size.x = side_w()
		for b in btns.get_children():
			UITheme.chip(b, false)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL

# The second champion that goes along on this adventure ("" = alone, the usual way).
func partner() -> String:
	return PairUI.partner_of(ui, champ, adventure)

func open_partners():
	menus.pair_ui().open(champ, partner(), adventure, func(who):
		PairUI.remember(ui, champ, who)
		show(), show)

func open_champion_page():
	menus.champion_back = show
	menus.champion_tab = "showroom"
	menus.show_champions(champ)

func swap_champion():
	menus.show_roster(func(id):
		champ = id
		ui.profile["last_champion"] = id
		prestige = 0
		_choose_next_leg()
		show(), show)

# ---------- choosing ----------
func open_place(pid):
	place_id = pid
	var ids = groups().get(pid, [])
	if not ids.has(adventure):
		var playable = ids.filter(func(a): return prog().why_adventure_locked(a) == "")
		adventure = playable[0] if not playable.is_empty() else (ids[0] if not ids.is_empty() else "")
		journey = menus.adventure_setup().leg_for_adventure(champ, adventure) if adventure != "" else -1
	ui.sfx("click")
	show()

func choose_adventure(aid):
	adventure = aid
	journey = menus.adventure_setup().leg_for_adventure(champ, aid)
	ui.sfx("click")
	show()

func choose_leg(index):
	var leg = Journeys.new(db(), prog()).leg(champ, index)
	if leg.is_empty():
		return
	adventure = str(leg["adventure"])
	journey = int(index)
	if db().adventures.has(adventure):
		var at = WorldMaps.place_of(adventure, db().adventures[adventure])
		place_id = at["place"]
		if at["map"] != "":
			map_id = at["map"]
	ui.sfx("click")
	show()

func close_panel():
	place_id = ""
	show()

func _leg_adventure() -> String:
	var next = menus.adventure_setup().next_leg(champ)
	return str(next.get("adventure", ""))

# ---------- the side panel ----------
func panel_width() -> float:
	return 440.0 if UITheme.phone_pages else 430.0

func _panel(area, g):
	var ids = g.get(place_id, [])
	var panel = PanelContainer.new()
	panel.name = "WorldMapPanel"
	var sb = UITheme.glass(false, 0)
	sb.bg_color = Color(0.03, 0.045, 0.11, 0.96)
	panel.add_theme_stylebox_override("panel", sb)
	panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	panel.anchor_left = 1.0
	panel.offset_left = -panel_width()
	panel.offset_right = 0
	panel.offset_top = 0
	panel.offset_bottom = 0
	if menus.upright_pages():   # upright: a sheet over the lower part of the map, the screen's width
		panel.set_anchors_preset(Control.PRESET_FULL_RECT)
		panel.anchor_top = 0.42
		panel.offset_left = 0
		panel.offset_right = 0
		panel.offset_top = 0
		panel.offset_bottom = 0
	area.add_child(panel)
	var overview = place_id == ui.dark_ui().OVERVIEW   # the Encroaching Dark's own page: no adventures, no START
	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	panel.add_child(col)
	var head = HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	col.add_child(head)
	var p = WorldMaps.place(map_id, place_id)
	var region = str(p.get("regions", [""])[0]) if not p.get("regions", []).is_empty() else ""
	if region != "" and RegionIcon.has_icon(region):
		head.add_child(RegionIcon.make(region, 30))
	var t = ui._add_label(head, str(p.get("name", "More adventures" if not overview else "The Encroaching Dark")).to_upper(), 20, UITheme.GOLD)
	UITheme.heading(t, 20, UITheme.GOLD, 2, 700)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.clip_text = true
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var x = ui._add_button(head, "X", close_panel)
	x.name = "ClosePanel"
	x.set_meta("chip", true)
	x.tooltip_text = "Close"
	x.custom_minimum_size = Vector2(48, 44)
	x.size_flags_horizontal = Control.SIZE_SHRINK_END
	var scroll = ScrollContainer.new()
	scroll.name = "PanelScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	panel_scroll = scroll
	var body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 8)
	scroll.add_child(body)
	if overview:
		ui.dark_ui().overview(self, body)
		return
	if ui.dark_on():
		ui.dark_ui().place_block(body, place_id)
	if ids.size() > 1:
		for aid in ids:
			_adventure_row(body, aid)
	if db().adventures.has(adventure) and ids.has(adventure):
		_details(body, adventure)
	var why_now = why_not_start()
	if why_now != "":
		# a locked START says why in words beside it (UI review 2026-12-11: the reason was only in a tooltip,
		# which phones never show)
		var lock = ui._add_label(col, "Locked: " + why_now, 14, Color("#e8a07a"))
		lock.name = "StartLock"
		lock.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if db().adventures.has(adventure) and ids.has(adventure) and prog().why_adventure_locked(adventure) == "":
		LengthChoice.block(ui, col, adventure, show)
	if partner() != "" and db().adventures.has(adventure) and ids.has(adventure):
		PairUI.block(ui, col, champ, partner(), open_partners)
	var foot = HBoxContainer.new()
	foot.add_theme_constant_override("separation", 8)
	col.add_child(foot)
	var more = ui._add_button(foot, "More options", more_options)
	more.name = "MoreOptions"
	more.tooltip_text = "Relics, curses, Ascent and the testing profile"
	var why = why_not_start()
	var go = UITheme.primary(ui._add_button(foot, "START", start))
	go.name = "StartAdventure"
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go.custom_minimum_size.y = 56 if UITheme.phone_pages else 50
	go.disabled = why != ""
	go.tooltip_text = why if why != "" else "Set out with this champion" if partner() == "" else "Set out with both champions"

# Reward slots of a place's adventures, added up: {used, count, per} (count 0 when the reward profile has none).
func place_slots(ids) -> Dictionary:
	var out = {"used": 0, "count": 0, "per": 0}
	for aid in ids:
		var rs = prog().reward_slots(aid)
		out["used"] += int(rs["used"])
		out["count"] += int(rs["count"])
		out["per"] = int(rs["count"])
	return out

func _adventure_row(body, aid):
	var adv = db().adventures[aid]
	var why = prog().why_adventure_locked(aid)
	var done = int(ui.profile["adventures"]["completed"].get(aid, 0))
	var b = Button.new()
	b.name = "AdvRow_" + aid.replace(":", "_")
	var diff = int(adv.get("difficulty", 1))
	var mark = "  ✓" if done > 0 else ""
	var rs = prog().reward_slots(aid)
	if int(rs["count"]) > 0:
		mark += "   %d/%d" % [int(rs["used"]), int(rs["count"])]
	b.text = "%s%s   %s" % [str(adv["name"]), mark, ("NIGHTMARE %d" % diff) if adv.get("nightmare", false) else "★".repeat(min(diff, 10))]
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.tooltip_text = str(adv.get("description", "")) if why == "" else "Locked: " + why
	b.disabled = why != ""
	b.set_meta("chip", true)
	UITheme.chip(b, aid == adventure)
	b.pressed.connect(choose_adventure.bind(aid))
	body.add_child(b)

func _details(body, aid):
	var adv = db().adventures[aid]
	var tile = ArtTile.new()
	tile.name = "PanelPicture"
	tile.custom_minimum_size = Vector2(panel_width() - 40.0, 150 if UITheme.phone_pages else 170)
	var diff = int(adv.get("difficulty", 1))
	tile.stars = diff
	tile.star_total = max(3, diff)
	if adv.get("nightmare", false):
		tile.tag = "NIGHTMARE"
		tile.tag_color = Color(1.0, 0.45, 0.5)
	var its_dark = ui.dark_ui().panel_picture(place_id) if ui.dark_on() else ""
	tile.setup(str(adv["name"]).to_upper(), [], its_dark if its_dark != "" else ArtFolder.find("adventures", aid))
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(tile)
	var lines = []
	var locked = prog().why_adventure_locked(aid)
	if locked != "":
		lines.append(["Locked: " + locked, UITheme.bad()])
	if journey >= 0:
		var leg = Journeys.new(db(), prog()).leg(champ, journey)
		if not leg.is_empty():
			lines.append(["JOURNEY LEG %d: %s" % [journey + 1, str(leg["name"]).to_upper()], UITheme.GOLD_BRIGHT])
			lines.append([str(leg.get("intro", "")), UITheme.TEXT])
			lines.append(["First clear: " + menus._journey_reward_text(leg["reward"]), UITheme.GOLD])
	lines.append([str(adv.get("description", "")), UITheme.DIM])
	var done = int(ui.profile["adventures"]["completed"].get(aid, 0))
	lines.append([("Completed %d time%s" % [done, "" if done == 1 else "s"]) if done > 0 else "Not completed yet", UITheme.TEXT])
	# Reward slots: how many first-win rewards are left here, and the champions who have won it.
	var rs = prog().reward_slots(aid)
	if int(rs["count"]) > 0:
		var left = int(rs["count"]) - int(rs["used"])
		lines.append(["REWARDS %d OF %d CLAIMED" % [int(rs["used"]), int(rs["count"])] + (("  -  %d left for new champions" % left) if left > 0 else "  -  all claimed"), UITheme.GOLD if left > 0 else UITheme.DIM])
	var won_by = prog().adventure_winners(aid)
	if not won_by.is_empty():
		var names = won_by.slice(0, 12).map(func(c): return str(db().champions[c]["name"]))
		lines.append(["Won with: " + ", ".join(PackedStringArray(names)) + ((" and %d more" % (won_by.size() - 12)) if won_by.size() > 12 else ""), UITheme.TEXT])
	var stars = prog().stars(champ)
	var want = clamp(int(ceil(diff * 0.6)), 0, 6)
	if not adv.get("nightmare", false) and want > 0:
		lines.append(["Suggested: %d star%s (you have %d)" % [want, "" if want == 1 else "s", stars], UITheme.GOOD if stars >= want else UITheme.DIM])
	for l in lines:
		if str(l[0]) == "":
			continue
		var lab = ui._add_label(body, str(l[0]), 13, l[1])
		lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_prestige_row(body)
	_curses(body)

# Prestige adventure tiers, once the champion has prestiged.
func _prestige_row(body):
	var top = prog().prestige_tier(champ)
	if top <= 0:
		return
	var row = HFlowContainer.new()
	row.name = "PanelPrestige"
	row.add_theme_constant_override("h_separation", 6)
	body.add_child(row)
	for t in range(top + 1):
		var b = UITheme.chip(ui._add_button(row, Prestige.tier_name(t), set_prestige.bind(t)), clamp(prestige, 0, top) == t)
		b.name = "PanelPrestige_%d" % t
		b.set_meta("chip", true)

func set_prestige(t):
	prestige = int(t)
	show()

func curses() -> Array:
	var won = int(ui.profile.get("adventures", {}).get("won", 0))
	menus.chosen_curses = RunExtras.valid_curses(db(), menus.chosen_curses, won)
	return menus.chosen_curses

func _curses(body):
	if db().curses.is_empty():
		return
	var cs = curses()
	var won = int(ui.profile.get("adventures", {}).get("won", 0))
	var heat = RunExtras.heat(db(), cs)
	var pct = RunExtras.reward_percent(heat, prog().economy().get("curses", {}))
	# closed: one button and the curses you chose; open: all of them (sixteen chips stood under every adventure)
	var open = menus.curses_open
	var words = "Curses: heat %d, +%d%% rewards" % [heat, pct] if heat > 0 else "Curses: harder runs pay more"
	var toggle = UITheme.chip(ui._add_button(body, words + ("  (hide)" if open else "  (show)"), toggle_curse_list), heat > 0)
	toggle.name = "PanelCursesTitle"
	toggle.set_meta("chip", true)
	toggle.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	if not open and cs.is_empty():
		return
	var flow = HFlowContainer.new()
	flow.name = "PanelCurses"
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	body.add_child(flow)
	for cid in RunExtras.curse_ids(db()):
		var c = db().curses[cid]
		var on = cs.has(cid)
		if not open and not on:
			continue
		var why = "" if on else RunExtras.why_not_curse(db(), cid, cs, won)
		var b = Button.new()
		b.name = "PanelCurse_" + cid.replace(":", "_")
		b.text = str(c["name"])
		b.tooltip_text = "%s\nHeat %d.%s" % [c.get("text", ""), int(c.get("heat", 1)), ("\n" + why) if why != "" else ""]
		b.disabled = why != ""
		b.set_meta("chip", true)
		UITheme.chip(b, on)
		b.pressed.connect(toggle_curse.bind(cid))
		flow.add_child(b)

func toggle_curse_list():
	menus.curses_open = not menus.curses_open
	ui.sfx("click")
	show()

func toggle_curse(cid):
	var cs = curses()
	if cs.has(cid):
		cs.erase(cid)
	elif RunExtras.why_not_curse(db(), cid, cs, int(ui.profile.get("adventures", {}).get("won", 0))) == "":
		cs.append(cid)
	menus.chosen_curses = cs
	ui.sfx("click")
	show()

# ---------- setting out ----------
func plan() -> Dictionary:
	return {"adventure": adventure, "mode": "", "champion": champ, "second": partner(), "curses": curses().duplicate(),
		"journey": journey, "from": "world_map", "prestige": clamp(prestige, 0, prog().prestige_tier(champ))}

func why_not_start() -> String:
	if not db().adventures.has(adventure):
		return "Choose an adventure."
	if prog().why_adventure_locked(adventure) != "":
		return prog().why_adventure_locked(adventure)
	var s = menus.adventure_setup()
	s.plan = plan()
	return s.why_not_embark()

func start():
	var why = why_not_start()
	if why != "":
		ui.message = why
		ui.sfx("deny")
		show()
		return
	var s = menus.adventure_setup()
	s.plan = plan()
	s.embark()

func more_options():
	var s = menus.adventure_setup()
	s.open(adventure, "", champ, partner(), curses(), "world_map", "options")
	s.plan["journey"] = journey
	s.plan["prestige"] = clamp(prestige, 0, prog().prestige_tier(champ))
	s.show()
