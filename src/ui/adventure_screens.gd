extends RefCounted
# Adventure screens: map, rewards, shop, healer, events and the end of a run.
# Like the combat screen, these only read the run state and call AdventureRun methods.
const RunCodePanel = preload("res://src/ui/run_code_panel.gd")
const MapFog = preload("res://src/adventure/map_fog.gd")
const RunPacing = preload("res://src/adventure/run_pacing.gd")
const RunRecords = preload("res://src/progression/run_records.gd")
const IntroFeatures = preload("res://src/progression/intro_features.gd")
const Ascent = preload("res://src/adventure/ascent.gd")
const Oaths = preload("res://src/adventure/oaths.gd")
const CardView = preload("res://src/ui/card_view.gd")
const MenuFx = preload("res://src/ui/menu_fx.gd")
const ItemIcons = preload("res://src/ui/item_icons.gd")
const TouchInput = preload("res://src/ui/touch_input.gd")
const MapView = preload("res://src/ui/map_view.gd")
const MapPan = preload("res://src/ui/map_pan.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")
const RewardReveal = preload("res://src/ui/reward_reveal.gd")
const RewardFeel = preload("res://src/ui/reward_feel.gd")
const SceneBackdrop = preload("res://src/ui/scene_backdrop.gd")
const LazyList = preload("res://src/ui/lazy_list.gd")
const GirlfriendModeScript = preload("res://src/progression/girlfriend_mode.gd")
const NodeButton = preload("res://src/ui/node_button.gd")
const AdventureRunScript = preload("res://src/adventure/adventure_run.gd")
const ArtBanner = preload("res://src/ui/art_banner.gd")
const ArtTile = preload("res://src/ui/art_tile.gd")
const Wayfarers = preload("res://src/adventure/wayfarers.gd")
const RelicSets = preload("res://src/content/relic_sets.gd")
const DeckBonds = preload("res://src/content/deck_bonds.gd")
const Tutorial = preload("res://src/tutorial/tutorial.gd")
const AdventureFeel = preload("res://src/ui/adventure_feel.gd")
const PetScript = preload("res://src/ui/pet.gd")
const Synergies = preload("res://src/content/synergies.gd")
const StarEffects = preload("res://src/progression/star_effects.gd")
const SettingsModel = preload("res://src/ui/settings_model.gd")
const StatIcon = preload("res://src/ui/stat_icon.gd")
const NODE_SIZE = Vector2(130, 92)
const RARITY_COLORS = {"common": Color(0.75, 0.78, 0.85), "rare": Color(0.45, 0.70, 1.0), "epic": Color(0.80, 0.50, 1.0), "legendary": Color("#f3d48a")}
const NODE_GLYPHS = {"encounter": "battle", "elite": "elite", "boss": "boss", "shop": "shop", "healer": "healer", "card": "card",
	"power": "power", "relic": "relic", "gold": "gold", "event": "event", "item": "item", "champion": "champion",
	"upgrade": "upgrade", "removal": "removal", "treasure": "treasure", "trader": "shop"}
const COLUMN_GAP = 156
const ROW_GAP = 124
const MapLayout = preload("res://src/adventure/map_layout.gd")
const PrestigeBadge = preload("res://src/ui/prestige_badge.gd")
const Prestige = preload("res://src/progression/prestige.gd")
const StopGuide = preload("res://src/progression/stop_guide.gd")
const MAP_PAD = Vector2(24, 34)
var map_direction = "across"   # "across" (left to right) or "up" (bottom to top)

# The road's direction on this screen: a phone held upright runs it bottom to top, so the whole tall screen holds
# the road (UI review 2026-12-11: sideways it filled a third of the screen with three stops).
# The zoom a map opens at before the player zooms it: a road across a tall page is drawn bigger, so its stops and
# their names fill about three quarters of the page's height (UI pass 2026-12-11: at zoom 1 the road used a third
# of a PC page). Never below 1; upright roads (bottom to top) fill the page's width instead.
func auto_map_zoom(extent, dir) -> float:
	if dir == "up" and extent.x > 0.0:
		# upright (UI pass 22): the road is drawn as wide as the page allows, so its stops and their names read bigger
		# (at zoom 1 three columns of stops used about two thirds of the width); it pans up and down as before
		var page_w = ui.size.x if ui.is_inside_tree() and ui.size.x >= 300 else 600.0
		return clamp((page_w - 40.0) / extent.x, 1.0, 1.35)
	if dir == "up" or extent.y <= 0.0:
		return 1.0
	var page_h = ui.size.y if ui.is_inside_tree() and ui.size.y >= 400 else 800.0
	# PC (UI pass 65): the road takes more of the page's height (at 0.78 a 1080p map left its lower third empty and
	# drew stop names at 9 px); phones keep 0.78, their canvas is already filled
	var share = MAP_SHARE_PC if not UITheme.phone_pages else 0.78
	return clamp((page_h - MAP_PAGE_REST) * share / extent.y, 1.0, 1.45)

const MAP_PAGE_REST = 220.0   # title bar, the hint lines and the footer above and below the map
const MAP_SHARE_PC = 0.95

func map_dir() -> String:
	if UITheme.upright and UITheme.phone_pages:
		return "up"
	return map_direction
const NODE_LABELS = {"encounter": "Battle", "elite": "Elite battle", "boss": "BOSS", "shop": "Shop",
	"healer": "Healer", "card": "Card reward", "power": "Power reward", "relic": "Relic", "gold": "Gold", "event": "Event", "item": "Item", "champion": "Support",
	"upgrade": "Upgrade", "removal": "Card removal", "treasure": "Treasure", "trader": "Trader"}

var ui
var detail_label
var run_panel               # the run panel of the page being shown
var _footer                 # the page's footer, under its scroll list (page_footer())

# The strip under the page's scroll list, for the buttons that leave the screen: always on screen.
func page_footer():
	_footer.visible = true
	_footer.get_parent().visible = true
	return _footer
const RUN_PANEL_W = 270
const PHONE_GUIDED_PANEL_W = 380

# The width the run panel takes beside the page (itself and the gap): its contents may make it wider than
# RUN_PANEL_W (a deck row with a long name, a wide scroll bar on phones).
func run_panel_room() -> float:
	if drawer_mode:
		return 0.0   # the run panel waits behind the DECK button and takes no room beside the page
	var w = float(RUN_PANEL_W)
	if is_instance_valid(run_panel):
		w = max(w, run_panel.get_combined_minimum_size().x)
	return w + 14.0
# PoC feel part 4 (2026-12-06): on the map, rewards, events and healers the run panel is a drawer over the right
# edge, opened with the DECK button in the title bar, so the page has the whole width (never in guided runs: the
# coach lives in that panel).
var drawer_mode = false     # the page being shown keeps its run panel in the drawer
var drawer_open = false     # the drawer is open (kept from page to page)
const DRAWER_TOP = 68       # the drawer starts under the title bar
var stop_preview = null     # the map's open stop preview (AdventureFeel.stop_preview)
var reward_pick = -1        # the reward choice tapped once (PoC: tap to choose, then SELECT; a second tap takes it too)
var reward_select = null    # the SELECT button
var bar_pills = true        # the title bar shows the run's numbers (the map shows them at its bottom left instead)
var detail_scroll
const PHONE_ITEM_TEXT_W = 200
const PHONE_DETAIL_MIN_H = 44   # phone layout: the guided run's side panel also holds the guide
const DETAIL_MIN_H = 96    # the Details box: this tall, growing with its text up to DETAIL_MAX_H, then it scrolls
const DETAIL_MAX_H = 230
const PHONE_DETAIL_MAX_H = 150
var revealed_offer = ""     # the reward offer whose cards have already flipped over (shown once per offer)
var last_reveal_plan = []   # RewardReveal steps of the last reward screen, for tests

func _init(main_ui):
	ui = main_ui

func run():
	return ui.run

func db():
	return ui.db

# ---------- shared layout ----------
# Returns [main column, sidebar] with the run summary and the deck in the sidebar.
func _layout(title, drawer = false):
	ui._clear_screen()
	drawer_mode = drawer and not run().state.has("guided")
	var upright = UITheme.upright and UITheme.phone_pages
	if upright and not run().state.has("guided"):
		drawer_mode = true   # upright (600 wide): the run panel is always a drawer over the page
	stop_preview = null
	var page = VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	ui.screen_root.add_child(page)
	var s = run().state
	# the title bar: a dark strip with a gold hairline, holding Back, the titles and the run's numbers as chips
	var strip = PanelContainer.new()
	strip.name = "TitleBar"
	strip.add_theme_stylebox_override("panel", UITheme.title_bar())
	page.add_child(strip)
	var top = HBoxContainer.new()
	top.add_theme_constant_override("separation", BAR_STEPS[0][0])   # _fit_title_bar narrows it when the bar is full
	strip.add_child(top)
	if not run().is_over():
		var back = ui._add_button(top, "Back", ui.show_menu)
		UITheme.back(back)
		back.text = "<  SAVE & QUIT" if not upright else "<  QUIT"
		back.custom_minimum_size.x = 150 if not upright else 0
		back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	else:
		# a finished run: Back ends it (rewards are already applied) and goes to the adventure list, to start another
		var done = ui._add_button(top, "Back", ui.end_run_to_adventures)
		done.name = "EndRunBack"
		UITheme.back(done)
		done.text = "<  ADVENTURES" if not upright else "<  DONE"
		done.custom_minimum_size.x = 150 if not upright else 0
		done.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_title_prestige(top)
	var titles = VBoxContainer.new()
	titles.add_theme_constant_override("separation", -4)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(titles)
	var adv_name = run().adventure()["name"].to_upper()
	if run().prestige_tier() > 0:
		# tier first: a full bar trims the end of this line
		adv_name = "%s PRESTIGE  \u00b7  %s" % [Prestige.tier_name(run().prestige_tier()).to_upper(), adv_name]
	var bar_name = UITheme.caption(ui._add_label(titles, adv_name, 12))
	var title_fs = 26 if not upright else 20
	var bar_title = UITheme.heading(ui._add_label(titles, title.to_upper(), title_fs), title_fs, UITheme.GOLD, 5 if not upright else 2, 700)
	var pills = []
	# PoC (2026-12-08): the champion chip with the run's numbers sits at the bottom left of every run page
	var with_chip = bar_pills and not run().is_over()
	for pill in [["NEXUS", "%d / %d" % [s["nexus"], s["max_nexus"]], Color("#ffd27a")], ["GOLD", str(s["gold"]), UITheme.GOLD_BRIGHT],
			["DECK", str(s["deck"].size()), Color("#a8c4ff")], ["POWERS", str(s["powers"].size() + s.get("relics", []).size()), Color("#d8a8ff")],
			["REVIVES", str(int(s.get("revives", 0))), Color("#9ff0c0")], ["REROLLS", str(int(s.get("rerolls", 0))), Color("#9fd8f0")]]:
		if UITheme.phone and pill[0] in ["REVIVES", "REROLLS"] and pill[1] == "0":
			continue   # phones: no room for empty counts beside the bigger letters (the title would end in "...")
		if not bar_pills or with_chip or upright:
			continue   # (upright: a finished run's page lists its numbers itself)   # the map and every page of a run in progress show these in the champion chip instead
		pills.append(_pill(top, pill[0], pill[1], pill[2]))
	# a finished run's PC page (UI pass 67) keeps its six number chips in the bar: its DECK button goes in the footer
	if drawer_mode and not drawer_in_footer():
		drawer_toggle(top)
	_fit_title_bar(strip, top, [bar_name, bar_title], pills)
	var columns = HBoxContainer.new() if not upright else VBoxContainer.new()   # (upright guided runs: the guide above)
	columns.add_theme_constant_override("separation", 14 if not upright else 8)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(columns)
	# The page's own column sits in a scroll list that fills the room beside the run panel. Screens are sized to
	# fit it (the shop and the rewards shrink their cards), so normally nothing scrolls; but when one is still
	# taller or wider than the screen (a long event, large text, a small window), it scrolls here instead of
	# pushing its bottom buttons off the screen, where nothing could reach them.
	# A screen's way out (Leave shop, the buttons that end a run) goes in the footer under that list (page_footer()),
	# where no scrolling can move it.
	var page_side = VBoxContainer.new()
	page_side.name = "PageSide"
	page_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page_side.size_flags_vertical = Control.SIZE_EXPAND_FILL   # (upright: the columns are a VBox)
	page_side.add_theme_constant_override("separation", 10)
	columns.add_child(page_side)
	var page_scroll = ScrollContainer.new()
	page_scroll.name = "PageScroll"
	page_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page_side.add_child(page_scroll)
	var foot_row = HBoxContainer.new() if not upright else VBoxContainer.new()   # (upright: the chip over the buttons)
	foot_row.name = "PageFooterRow"
	foot_row.add_theme_constant_override("separation", 14 if not upright else 6)
	foot_row.visible = with_chip
	page_side.add_child(foot_row)
	if with_chip:
		var chip = champion_chip(true)
		chip.size_flags_vertical = Control.SIZE_SHRINK_END
		foot_row.add_child(chip)
	_footer = VBoxContainer.new()
	_footer.name = "PageFooter"
	_footer.visible = false
	_footer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_footer.size_flags_vertical = Control.SIZE_SHRINK_END
	foot_row.add_child(_footer)
	var main = VBoxContainer.new()
	main.name = "PageColumn"
	main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main.add_theme_constant_override("separation", 10)
	page_scroll.add_child(main)
	var side_panel = PanelContainer.new()
	side_panel.name = "RunPanel"
	side_panel.custom_minimum_size.x = RUN_PANEL_W
	if UITheme.phone_pages and run().state.has("guided") and not drawer_mode:
		side_panel.custom_minimum_size.x = PHONE_GUIDED_PANEL_W   # phones: the guide's tip in fewer, longer lines
	run_panel = side_panel
	side_panel.add_theme_stylebox_override("panel", UITheme.glass())
	if drawer_mode:
		# over the right edge of the page, under the title bar; the page underneath keeps the whole width
		var holder = Control.new()
		holder.name = "RunDrawer"
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.z_index = 15
		ui.screen_root.add_child(holder)
		side_panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
		side_panel.offset_left = -RUN_PANEL_W
		side_panel.offset_right = 0
		side_panel.offset_top = DRAWER_TOP
		side_panel.offset_bottom = 0
		side_panel.visible = drawer_open
		var solid = UITheme.glass()
		solid.bg_color = Color(0.02, 0.03, 0.09, 0.97)
		solid.border_color = Color(UITheme.GOLD, 0.5)
		solid.shadow_size = 18
		solid.shadow_color = Color(0, 0, 0, 0.6)
		side_panel.add_theme_stylebox_override("panel", solid)
		holder.add_child(side_panel)
	else:
		columns.add_child(side_panel)
		if upright:   # the guide's tip above the page, as wide as the screen, its run list in a short box
			side_panel.custom_minimum_size = Vector2(0, 440)
			columns.move_child(side_panel, 0)
	var side = VBoxContainer.new()
	side.add_theme_constant_override("separation", 6)
	side_panel.add_child(side)
	if ui.message != "":
		ui._add_label(main, ui.message, 15, ui.PROMPT_COLOR)
	_guide_box(side)
	_build_sidebar(side)
	# Hovering a card on these screens shows it large with its keywords and items (main._show_inspect).
	var hover = Control.new()
	hover.name = "InspectPanel"
	hover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hover.visible = false
	hover.z_index = 20
	hover.top_level = false
	ui.screen_root.add_child(hover)
	ui.inspect_panel = hover
	ui.inspect_label = null
	return [main, side]

# How wide a button is with `text` in it: its font and padding, measured directly (a Button outside the scene tree
# has no theme cache yet and reports no text width).
static func button_text_w(b, text) -> float:
	var font = b.get_theme_font("font")
	if font == null:
		return 0.0
	return ceil(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x + b.get_theme_stylebox("normal").get_minimum_size().x)

# The DECK & POWERS button that opens the run panel's drawer, added to `parent` (the title bar, or a finished run's
# footer on PC).
func drawer_toggle(parent, gold := true) -> Button:
	var tog = ui._add_button(parent, "DECK", toggle_drawer)
	if gold:
		UITheme.primary(tog)
	tog.name = "RunPanelToggle"
	# sized for the wider of its two texts: the bar is fitted once, and toggle_drawer only swaps the text (2.2
	# sweep: a bar fitted with HIDE DECK grew 61 px past a 1280-wide window when the drawer closed)
	var closed_text = "DECK" if UITheme.phone else "DECK & POWERS"
	tog.text = "HIDE DECK" if drawer_open else closed_text
	tog.custom_minimum_size.x = max(120.0 if UITheme.phone else 150.0, button_text_w(tog, closed_text), button_text_w(tog, "HIDE DECK"))
	tog.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tog.tooltip_text = "Your deck, powers and relics, and the details of whatever you hover."
	return tog

# A finished run on PC: the title bar holds all six number chips, so the drawer button sits in the page footer.
func drawer_in_footer() -> bool:
	return run().is_over() and not UITheme.phone_pages

# The DECK button: opens or closes the run panel's drawer without redrawing the page.
func toggle_drawer():
	drawer_open = not drawer_open
	if is_instance_valid(run_panel) and drawer_mode:
		run_panel.visible = drawer_open
	var tog = ui.screen_root.find_children("RunPanelToggle", "", true, false)
	for t in tog:
		if t.is_visible_in_tree() or not ui.is_inside_tree():
			t.text = "HIDE DECK" if drawer_open else ("DECK" if UITheme.phone else "DECK & POWERS")
	ui.sfx("cloth")

# The guided adventure's coach: a tip for this screen at the top of the run panel, a gold ring around what the tip
# talks about (a map stop, the reward row, Leave shop...), and a way out. Its last screen opens the Adventure page tour.
func _guide_box(side):
	if not run().state.has("guided"):
		return
	var entry = Tutorial.guided_entry(Tutorial.guided(), run().state["status"], run().state.get("node", ""))
	var tip = Tutorial.text_of(entry, UITheme.touch, UITheme.upright and UITheme.phone_pages)
	if tip == "":
		return
	var box = PanelContainer.new()
	box.name = "GuideTip"
	box.add_theme_stylebox_override("panel", UITheme.glow_box(Color(0.03, 0.05, 0.15, 0.97), UITheme.GOLD, Color(UITheme.GOLD, 0.25), 1, 10, 10))
	side.add_child(box)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	box.add_child(v)
	# Phone layout: Skip tutorial sits on the GUIDE line, so the run list under the guide keeps its room.
	var head = v
	if UITheme.phone_pages:
		head = HBoxContainer.new()
		v.add_child(head)
	var gl = UITheme.heading(ui._add_label(head, "GUIDE", 12), 12, UITheme.GOLD, 3, 700)
	var text = ui._add_label(v, tip, 13)
	text.custom_minimum_size.x = 240
	text.name = "GuideText"
	if UITheme.phone_pages:
		gl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if run().state["status"] == "won":
		# under the box, not in it: a wide button in the box made its words wrap later than they were drawn
		var tour = UITheme.primary(ui._add_button(side, "SHOW ME THE ADVENTURE PAGE", ui.guided_to_tour))
		tour.name = "GuideTour"
		tour.tooltip_text = "A short tour of the page where every adventure starts."
	var point = str(entry.get("point", ""))
	if point != "":
		var old = ui.screen_root.get_node_or_null("GuideLayer")
		if old != null:   # the last page's ring (freed at the end of the frame) would push this one's name to @...
			ui.screen_root.remove_child(old)
			old.queue_free()
		var layer = Control.new()   # a plain layer: screen_root is a MarginContainer and would size the ring itself
		layer.name = "GuideLayer"
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.z_index = 30
		ui.screen_root.add_child(layer)
		var ring = ui.CoachRing.new()
		ring.name = "GuidePoint"
		ring.names = Array(point.trim_prefix("stop:").split("|")).map(func(x): return "Stop_" + x) if point.begins_with("stop:") else [point]
		ring.search_root = ui.screen_root
		ring.calm = ui.effects_level() == "off" or UITheme.reduced_motion
		layer.add_child(ring)
	if not run().is_over():
		var skip = ui._add_button(head, "Skip tutorial", ui.skip_guided_tutorial)
		skip.name = "SkipTutorial"
		skip.flat = true
		skip.add_theme_font_size_override("font_size", 12)
		skip.add_theme_color_override("font_color", UITheme.FAINT)
		skip.size_flags_horizontal = Control.SIZE_SHRINK_END
		skip.tooltip_text = "End the guided adventure. You can play it again from Tutorial on the main menu."

func _pill(parent, name, value, color):
	var p = PanelContainer.new()
	var st = UITheme.box(Color(0.03, 0.04, 0.12, 0.85), Color(color, 0.35), 1, 14)
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 2
	st.content_margin_bottom = 2
	p.add_theme_stylebox_override("panel", st)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(p)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	p.add_child(row)
	UITheme.caption(ui._add_label(row, name, 10), UITheme.DIM)
	var v = ui._add_label(row, value, 16)
	UITheme.heading(v, 16, color, 1, 800)
	return p

# The title bar never asks for more width than the page has. Late in a run on a 1280-wide window its numbers (three
# figures of gold, a two-figure deck) and the DECK & POWERS button added up to about 30 px more, and a bar that is too
# wide pushes the right edge of the whole page off the screen (0.39 sweep). It gives way in steps: closer spacing,
# slimmer chips, then the titles end in "..." (the full words show when you hold or hover them).
# Each step: [gap between the bar's parts, slim chips, how many of the two title lines are cut short (widest first)].
const BAR_STEPS = [[12, false, 0], [8, false, 0], [5, false, 0], [5, true, 0], [5, true, 1], [5, true, 2]]
const BAR_SLIM = 12   # what a slim chip gives back: 4 px of padding on each side and 4 px between its name and number
# The prestige badge beside Back (src/ui/prestige_badge.gd): the run's prestige difficulty, else the champion's tier.
func _title_prestige(top):
	var cid = str(run().state.get("champion_id", ""))
	if not db().champions.has(cid):
		return
	var badge = PrestigeBadge.for_run(run().prestige_tier(), ui.progression.prestige_tier(cid),
		str(db().champions[cid].get("region", "")), 34.0)
	if badge != null:
		badge.name = "TitlePrestige"
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top.add_child(badge)

var bar_fit = 0       # the step the last title bar stopped at (0 = it fitted as designed); for tests

# The first step at which the bar fits `room`. name_w and head_w are the two title lines, rest is the width of
# everything else in the bar, chips and gaps are counts. Worked out with sums, not by measuring the bar again after
# each change, so it gives the same answer outside the scene tree (containers there ignore their spacing overrides).
static func title_bar_step(name_w, head_w, rest, chips, gaps, room) -> int:
	for i in range(BAR_STEPS.size()):
		var st = BAR_STEPS[i]
		var titles = [max(name_w, head_w), min(name_w, head_w), 0.0][st[2]]
		if rest + titles + st[0] * gaps - (BAR_SLIM * chips if st[1] else 0) <= room:
			return i
	return BAR_STEPS.size() - 1

func _fit_title_bar(strip, top, titles, pills):
	var rest = 0.0
	for c in top.get_children():
		if c != titles[0].get_parent():
			rest += c.get_combined_minimum_size().x
	for l in titles:
		l.update_minimum_size()   # turning wrapping off (UITheme.heading) leaves the old one-pixel width cached
	var widths = titles.map(func(l): return l.get_combined_minimum_size().x)
	var room = ui._content_w() - strip.get_theme_stylebox("panel").get_minimum_size().x
	bar_fit = title_bar_step(widths[0], widths[1], rest, pills.size(), top.get_child_count() - 1, room)
	var st = BAR_STEPS[bar_fit]
	top.add_theme_constant_override("separation", st[0])
	if st[1]:
		for p in pills:
			var box = p.get_theme_stylebox("panel").duplicate()
			box.content_margin_left = 6
			box.content_margin_right = 6
			p.add_theme_stylebox_override("panel", box)
			p.get_child(0).add_theme_constant_override("separation", 4)
	var by_width = titles.duplicate()
	by_width.sort_custom(func(a, b): return a.get_combined_minimum_size().x > b.get_combined_minimum_size().x)
	for label in by_width.slice(0, st[2]):
		label.tooltip_text = label.text
		label.mouse_filter = Control.MOUSE_FILTER_PASS
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		label.clip_text = true

func _build_sidebar(side):
	var s = run().state
	side.add_theme_constant_override("separation", 8)
	# Everything in the run with pictures: champion, deck cards, powers and relics, items (run_viewer.gd).
	var all = ui._add_button(side, "VIEW ALL" if UITheme.phone_pages else "VIEW ALL: CARDS, POWERS, ITEMS", ui.open_run_viewer.bind("deck"))
	all.name = "RunViewerOpen"
	UITheme.primary(all)
	all.tooltip_text = "See every card in your deck, your champion, powers, relics and items, with pictures."
	side.add_child(UITheme.SectionTitle.new("Details"))
	# Nothing in this panel may ask for more height than the page has: a panel taller than the screen pushes the
	# bottom of every adventure screen off it (0.37, Thomas's phone: a run with many powers and relics lost the
	# shop's Leave button that way). So the details sit in a box of a set height that scrolls when the text is
	# longer, and everything under them (duo, curses, powers, relics, the deck) shares one scroll list.
	detail_scroll = ScrollContainer.new()
	detail_scroll.name = "DetailScroll"
	detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	detail_scroll.custom_minimum_size.y = PHONE_DETAIL_MIN_H if UITheme.phone_pages else DETAIL_MIN_H
	side.add_child(detail_scroll)
	detail_label = ui._add_label(detail_scroll, "Hold a finger on anything to see its details." if UITheme.touch else "Hover over anything to see its details.", 13)
	detail_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_label.custom_minimum_size.x = 0
	var run_scroll = ScrollContainer.new()
	run_scroll.name = "RunScroll"
	run_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	run_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side.add_child(run_scroll)
	side = VBoxContainer.new()
	side.name = "RunList"
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 8)
	run_scroll.add_child(side)
	# Duo partner and curses taken for this run (src/adventure/run_extras.gd).
	if db().champions.has(s.get("second_champion", "")):
		var duo = db().duos.get(s.get("duo", ""), {})
		var dl = ui._add_label(side, "Duo with %s%s" % [db().champions[s["second_champion"]]["name"], ("  -  " + duo["name"]) if duo.has("name") else ""], 13, UITheme.GOLD_BRIGHT)
		dl.name = "RunDuo"
		_hover(dl, str(duo.get("text", "Two champions travel together.")))
	if not s.get("curses", []).is_empty():
		var names = []
		var climb = int(s.get("ascent", 0))
		if climb > 0:   # the Ascent's level curses read as one entry (src/adventure/ascent.gd)
			names.append("Ascent %d" % climb)
		for id in s["curses"]:
			if not Ascent.is_level(db(), id):
				names.append(db().curses.get(id, {}).get("name", id))
		var cl = ui._add_label(side, "Curses (heat %d): %s" % [int(s.get("heat", 0)), ", ".join(PackedStringArray(names))], 12, Color("#e07a7a"))
		cl.name = "RunCurses"
		var texts = []
		for id in s["curses"]:
			texts.append("%s: %s" % [db().curses.get(id, {}).get("name", id), db().curses.get(id, {}).get("text", "")])
		_hover(cl, "\n".join(PackedStringArray(texts)))
	var feats = RunRecords.live(s)   # feats still in reach, with progress (engagement round 33)
	if not feats.is_empty() and not s.get("status", "") in ["won", "lost"]:
		var words = []
		var texts = []
		for f in feats:
			words.append(f["name"] + ("" if f["progress"] == "" else " " + f["progress"]))
			texts.append("%s: %s" % [f["name"], f["text"]])
		var fl = ui._add_label(side, "Feats in reach: " + ", ".join(PackedStringArray(words)), 12, UITheme.GOLD)
		fl.name = "RunFeats"
		fl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_hover(fl, "Win under these limits to earn a feat (paid once per adventure):\n" + "\n".join(PackedStringArray(texts)))
	if str(s.get("share_code", "")) != "":   # the run's shareable code (src/adventure/run_code.gd)
		RunCodePanel.code_row(ui, side, s["share_code"])
	var owned = s["powers"] + s.get("relics", [])
	side.add_child(UITheme.SectionTitle.new("Powers and relics", str(owned.size()) if not owned.is_empty() else ""))
	if owned.is_empty():
		ui._add_label(side, "(none yet)", 13, ui.DIM_COLOR)
	var shown = {}
	for id in owned:
		if shown.has(id):
			continue
		shown[id] = true
		var p = db().ability_source(id)
		var copies = s["powers"].count(id)
		var l = ui._add_label(side, "%s%s  -  %s" % [p["name"], "" if copies < 2 else " x%d" % copies, p["text"]], 12)
		_refs(l, id)
		l.add_theme_color_override("font_color", {"rare": Color("#8fc0ff"), "epic": Color("#d0a0ff"), "legendary": UITheme.GOLD_BRIGHT}.get(p.get("rarity", "common"), UITheme.TEXT))
	# Relic set bonuses that the run's relics turn on (src/content/relic_sets.gd).
	for pw in RelicSets.bonus_powers(db(), s.get("relics", [])):
		var sp = db().powers[pw]
		var sl = ui._add_label(side, "Set bonus: %s  -  %s" % [sp["name"], sp["text"]], 12)
		sl.name = "SetBonus_" + pw.replace(":", "_")
		_refs(sl, pw)
		sl.add_theme_color_override("font_color", UITheme.GOLD)
	_bonds_section(side, s)
	side.add_child(UITheme.SectionTitle.new("Deck", str(s["deck"].size())))
	var rows = VBoxContainer.new()
	rows.name = "DeckRows"
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 3)
	side.add_child(rows)
	for line in deck_rows():
		rows.add_child(_deck_row(line))

# Deck Bonds (src/content/deck_bonds.gd): the keywords and kinds of unit the deck is built around, each with its
# count toward the next tier and the tiers it has turned on. Rows "Bond_<id>"; hover shows every tier.
const BOND_ROWS = 8
func _bonds_section(side, s):
	if db().deck_bonds.is_empty() or s.has("guided"):
		return
	var list = DeckBonds.progress(db(), s["deck"], DeckBonds.SHOW_FROM)
	if list.is_empty():
		return
	var on = list.filter(func(e): return e["tier"] > 0).size()
	side.add_child(UITheme.SectionTitle.new("Deck Bonds", ("%d on" % on) if on > 0 else ""))
	if not bonds_live():
		ui._add_label(side, "(off in Settings > Gameplay)", 12, ui.DIM_COLOR)
	for e in list.slice(0, BOND_ROWS):
		side.add_child(bond_row(e))

func bonds_live() -> bool:
	return ui.has_method("bonds_on") and (ui.bonds_live == null or bool(ui.bonds_live)) and \
		bool(SettingsModel.value(ui.profile.get("settings", {}) if ui.profile != null else {}, "deck_bonds"))

# One bond: the keyword's icon (a tier badge for a kind of unit), its name and count, and a pip per tier.
func bond_row(e) -> Control:
	var row = HBoxContainer.new()
	row.name = "Bond_" + str(e["id"]).replace(":", "_").replace("=", "_")
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	var path = ArtFolder.keyword_icon(e["match"]) if e["kind"] == "keyword" else ""
	var tex = ui.CardWidget.texture(path) if path != "" else null
	if tex != null:
		var icon = TextureRect.new()
		icon.texture = tex
		icon.custom_minimum_size = Vector2(20, 20)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(icon)
	var l = ui._add_label(row, DeckBonds.line(e), 12)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_color", UITheme.GOLD_BRIGHT if e["tier"] > 0 else UITheme.TEXT)
	var pips = ""
	for t in e["tiers"]:
		pips += "\u25c6" if t["active"] else "\u25c7"
	var p = ui._add_label(row, pips, 12)
	p.add_theme_color_override("font_color", UITheme.GOLD if e["tier"] > 0 else ui.DIM_COLOR)
	_hover(row, DeckBonds.hover(e))
	row.tooltip_text = DeckBonds.hover(e)
	return row

# What an offered card adds to the deck's bonds ("" when nothing): "Deck Bonds: Elusive Bond 6 -> 8 (turns on II)".
func bond_note(card_id, copies := 1) -> String:
	if run() == null or db().deck_bonds.is_empty() or run().state.has("guided"):
		return ""
	var bits = []
	for f in DeckBonds.feeds(db(), run().state["deck"], card_id, copies):
		if f["have"] < 1 and f["tier_text"] == "":
			continue   # a brand-new bond of one or two cards is noise
		bits.append("%s %d -> %d%s" % [f["name"], f["have"], f["after"], (" (turns on %s)" % f["tier_text"]) if f["tier_text"] != "" else ""])
	return ("Deck Bonds: " + ", ".join(PackedStringArray(bits))) if not bits.is_empty() else ""

# True when taking the card turns a bond tier on (the offer gets a BOND ribbon).
func bond_tier_up(card_id, copies := 1) -> bool:
	if run() == null or db().deck_bonds.is_empty() or run().state.has("guided"):
		return false
	return DeckBonds.feeds(db(), run().state["deck"], card_id, copies).any(func(f): return f["tier_text"] != "")

# A small "BOND" ribbon across the bottom of an offered card that turns a bond tier on.
func _bond_badge(widget, scale = 1.0):
	var tag = Label.new()
	tag.name = "BondBadge"
	tag.text = "BOND UP"
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.heading(tag, max(9, int(round(11 * scale))), Color("#bfe8ff"), 2, 800)
	var st = StyleBoxFlat.new()
	st.bg_color = Color(0.02, 0.05, 0.09, 0.88)
	st.border_color = Color("#5aa0d0")
	st.set_border_width_all(1)
	st.set_corner_radius_all(4)
	st.content_margin_left = 6
	st.content_margin_right = 6
	tag.add_theme_stylebox_override("normal", st)
	tag.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	tag.position.y += 8
	widget.add_child(tag)

# The deck as rows for the run panel: [{id, name, cost, copies, items}] by cost, then name.
func deck_rows() -> Array:
	var counts = {}
	for id in run().state["deck"]:
		counts[id] = counts.get(id, 0) + 1
	var ids = counts.keys()
	ids.sort_custom(func(a, b): return [db().cards[a]["cost"], db().cards[a]["name"]] < [db().cards[b]["cost"], db().cards[b]["name"]])
	var out = []
	for id in ids:
		var names = []
		for iid in db().cards[id].get("items", []):
			names.append(db().items.get(iid, {}).get("name", iid))
		out.append({"id": id, "name": db().cards[id]["name"], "cost": int(db().cards[id]["cost"]), "copies": counts[id], "items": names})
	return out

# One deck row: a cost gem, the name (items under it) and the number of copies, on a slim dark bar
# tinted at its left edge by the card's type.
func _deck_row(line):
	var bar = PanelContainer.new()
	var st = UITheme.box(Color(0.05, 0.06, 0.16, 0.85), Color(0, 0, 0, 0), 0, 6)
	st.border_width_left = 3
	var data = db().cards[line["id"]]
	st.border_color = ui.CardWidget.FRAME_COLORS.get(CardView.kind_of(data), ui.CardWidget.FRAME_COLORS["unit"])
	st.content_margin_left = 6
	st.content_margin_right = 8
	st.content_margin_top = 2
	st.content_margin_bottom = 2
	bar.add_theme_stylebox_override("panel", st)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	bar.add_child(row)
	var gem = PanelContainer.new()
	var gs = UITheme.box(Color("#13245e"), Color(UITheme.GOLD, 0.7), 1, 11)
	gs.content_margin_left = 0
	gs.content_margin_right = 0
	gem.add_theme_stylebox_override("panel", gs)
	gem.custom_minimum_size = Vector2(22, 22)
	row.add_child(gem)
	var c = ui._add_label(gem, str(line["cost"]), 12)
	c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UITheme.heading(c, 12, Color.WHITE, 0, 800)
	var name = ui._add_label(row, line["name"], 12)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not line["items"].is_empty():
		# the card's items as their pictures (hover or tap the row for their names and texts)
		var pips = ItemIcons.row(data.get("items", []), db().items, 16.0)
		pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(pips)
	var n = ui._add_label(row, "x%d" % line["copies"], 12, UITheme.GOLD_BRIGHT if line["copies"] > 1 else UITheme.DIM)
	n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var hover_text = "%s (%d): %s" % [line["name"], line["cost"], data.get("text", "")]
	for iid in data.get("items", []):
		hover_text += "\nItem: %s - %s" % [db().items.get(iid, {}).get("name", iid), db().items.get(iid, {}).get("text", "")]
	_hover(bar, hover_text)
	bar.mouse_filter = Control.MOUSE_FILTER_PASS
	# A tap (or click) on a deck row opens the card full size (card_zoom.gd); right-click works as on any card.
	bar.set_meta("zoom_card", line["id"])
	bar.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				bar.set_meta("press_at", e.position)
			elif bar.has_meta("press_at") and e.position.distance_to(bar.get_meta("press_at")) < 12.0:
				bar.remove_meta("press_at")
				ui.open_card_zoom(ui._card_info(line["id"])))
	return bar

func deck_summary():
	var counts = {}
	for id in run().state["deck"]:
		counts[id] = counts.get(id, 0) + 1
	var ids = counts.keys()
	ids.sort_custom(func(a, b): return [db().cards[a]["cost"], db().cards[a]["name"]] < [db().cards[b]["cost"], db().cards[b]["name"]])
	var out = []
	for id in ids:
		var line = "%dx %s (%d)" % [counts[id], db().cards[id]["name"], db().cards[id]["cost"]]
		var names = []
		for iid in db().cards[id].get("items", []):
			names.append(db().items.get(iid, {}).get("name", iid))
		if not names.is_empty():
			line += " + " + ", ".join(PackedStringArray(names))
		out.append(line)
	return out

func _detail(text):
	if is_instance_valid(detail_label):
		detail_label.text = text
	# The box grows with the text up to DETAIL_MAX_H; longer text scrolls inside it and never makes the panel
	# taller. It only grows while a screen is up, never shrinks back: the lists under it would jump about as a
	# finger scrolling them passes over one row after another.
	if is_instance_valid(detail_scroll):
		var width = max(detail_scroll.size.x - 10.0, 200.0)
		var font = detail_label.get_theme_font("font")
		var need = font.get_multiline_string_size(str(text), HORIZONTAL_ALIGNMENT_LEFT, width, detail_label.get_theme_font_size("font_size")).y
		detail_scroll.custom_minimum_size.y = max(detail_scroll.custom_minimum_size.y, clamp(need + 6.0, PHONE_DETAIL_MIN_H, PHONE_DETAIL_MAX_H) if UITheme.phone_pages else clamp(need + 6.0, DETAIL_MIN_H, DETAIL_MAX_H))
		detail_scroll.scroll_vertical = 0

func _hover(control, text):
	control.mouse_entered.connect(_detail.bind(text))

# Hovering (or a long-press on) `control` shows the cards and keywords `id` names beside it (ref_peek.gd).
func _refs(control, id):
	control.set_meta("ref_source", id)
	if control.mouse_filter == Control.MOUSE_FILTER_IGNORE:
		control.mouse_filter = Control.MOUSE_FILTER_PASS

# The map's line about hidden stops: one sentence for one or two hints.
static func secret_hint_line(hints: Array) -> String:
	if hints.size() == 1:
		return "A secret stop is hidden on this road. To find it: %s." % hints[0]
	return "Two secret stops are hidden on this road. To find them: %s, and %s." % [hints[0], hints[1]]

# ---------- map ----------
func show_map():
	bar_pills = false   # PoC's map (2026-12-08): the run's numbers sit with the champion at the bottom left
	var parts = _layout("Map", true)
	bar_pills = true
	var main = parts[0]
	map_token = null
	token_walking = false
	var open = run().available_nodes()
	ui._add_label(main, "Choose your next stop: glowing nodes are open." if not open.is_empty() else "", 15, ui.PROMPT_COLOR)
	if run().can_claim_comeback():
		var cb = UITheme.primary(ui._add_button(main, "Claim your comeback boon: a free power", _on_comeback))
		cb.name = "ComebackBoon"
		cb.tooltip_text = "Your last adventure with this champion ended early. Choose a power for this one."
	if str(run().state.get("notice", "")) != "":
		ui._add_label(main, str(run().state["notice"]), 14, UITheme.GOLD_BRIGHT).name = "RunNotice"
	# Hints for hidden stops (at most two; stops hidden behind another hidden stop give none).
	var hints = []
	for n in run().adventure()["nodes"]:
		if run().is_hidden(n) and hints.size() < 2:
			var behind = n.get("secret", {}).get("visited", []).any(func(v): return run().node(v) != null and run().node(v).has("secret"))
			var h = run().secret_hint(n)
			if not behind and h != "" and not hints.has(h):
				hints.append(h)
	# one line for both (2.6 playtest, Thomas: the map's text repeated itself, two lines saying the same first half)
	if not hints.is_empty():
		var hint = ui._add_label(main, secret_hint_line(hints), 13, Color(0.78, 0.6, 1.0))
		hint.name = "SecretHint"
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	# the map sits on a glass panel under a section title, like the run panel beside it
	# PoC's map (2026-12-08): the road fills the page on the painted backdrop, no box around it
	var panel = PanelContainer.new()
	panel.name = "MapPanel"
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	main.add_child(panel)
	var inner = VBoxContainer.new()
	inner.add_theme_constant_override("separation", 6)
	panel.add_child(inner)
	# The map is bigger than its panel: MapPan moves it under the mouse or a finger and zooms it. It opens centred
	# on the stops you can go to next, at the zoom you last used.
	var pan = MapPan.new()
	pan.name = "MapPan"
	inner.add_child(pan)
	var view = MapView.new()
	var nodes = run().adventure()["nodes"].filter(func(n): return not run().is_hidden(n))
	var dir = map_dir()
	var centers = map_centers_for(nodes, run().adventure(), dir)
	var extent = Vector2.ZERO
	for id in centers:
		extent = extent.max(centers[id] + NODE_SIZE / 2 + MAP_PAD)
	if dir == "up":
		extent.y += 150.0   # the road starts at the bottom: room to scroll its first stops above the champion chip
		pan.foot_cover = 130.0   # ...and "you are here" opens in the middle of the part above it
	pan.zoom = clamp(ui.map_zoom if ui.map_zoom > 0.0 else auto_map_zoom(extent, dir), MapPan.ZOOM_MIN, MapPan.ZOOM_MAX)
	pan.set_content(view, extent)
	pan.zoom_changed = func(z): ui.map_zoom = z
	# "You are here": the middle of where you stand and the stops you can go to next. The map opens there; after a
	# stop it starts where the last map was and glides over, and Back to me returns there after looking around.
	var here = []
	for id in open:
		if centers.has(id):
			here.append(centers[id])
	if centers.has(run().state.get("position", "")):
		here.append(centers[run().state["position"]])
	if not here.is_empty():
		var lo = here[0]
		var hi = here[0]
		for c in here:
			lo = lo.min(c)
			hi = hi.max(c)
		var back = UITheme.primary(Button.new())
		back.name = "BackToMe"
		back.add_theme_font_size_override("font_size", UITheme.fs(13))
		back.text = "BACK TO ME"
		back.tooltip_text = "Centre the map on where you are."
		back.focus_mode = Control.FOCUS_NONE
		back.size = Vector2(132, 44 if UITheme.touch else 34)
		pan.set_home_button(back)
		var key = "%s|%s" % [run().state.get("adventure", ""), run().state.get("seed", 0)]
		pan.smooth = not UITheme.reduced_motion and ui.effects_level() != "off"
		pan.open_on((lo + hi) / 2, ui.map_last.get("offset") if ui.map_last.get("key", "") == key else null)
		pan.moved = func(o): ui.map_last = {"key": key, "offset": o}
	var done = run().state["completed"]
	for n in nodes:
		for nxt in n["next"]:
			if not centers.has(nxt):
				continue   # a secret stop that is still hidden
			var travelled = done.has(n["id"]) and (done.has(nxt) or open.has(nxt))
			var color = Color(0.89, 0.72, 0.35) if travelled else Color(0.45, 0.52, 0.85, 0.55)
			view.lines.append([centers[n["id"]], centers[nxt], color, 3.0 if travelled else 1.5, 1 if dir == "up" else 0])
	var fog = MapFog.fogged(run().adventure(), run().state) if ui.has_method("map_fog_on") and ui.map_fog_on() else {}
	for n in nodes:
		var state = "open" if open.has(n["id"]) else ("done" if done.has(n["id"]) else "locked")
		if fog.has(str(n["id"])) and state == "locked":   # map fog: too far ahead to see
			var fb = NodeButton.new()
			fb.name = "Stop_" + str(n["id"]).validate_node_name()
			fb.set_meta("fogged", true)
			fb.setup("fog", "locked", "UNKNOWN", "", 24.0)
			fb.position = centers[n["id"]] - fb.center()
			_hover(fb, "Too far ahead to see. Come closer to find out what waits here (champion levels raise your map sight: %d steps)." % MapFog.sight(run().state))
			view.add_child(fb)
			continue
		if n["id"] == run().state.get("position", "") and not open.has(n["id"]):
			state = "current"
		var b = NodeButton.new()
		b.name = "Stop_" + str(n["id"]).validate_node_name()
		var label = ("SECRET " + node_label(n).to_upper()) if n.has("secret") else node_label(n)
		b.setup(NODE_GLYPHS.get(n["type"], "battle"), state, label, n.get("name", ""),
			30.0 if n["type"] == "boss" or n.has("secret") else 24.0)
		var fx = run().node_effect(n)
		if fx != "" and state != "done":
			b.mark = db().ability_source(fx)["name"]
		b.tier = run().stop_tier(n)
		if state == "open" and run().trial_for(n) != "":
			b.trial = "taken" if run().trial_taken(n) else "offered"   # an amber trial badge (battle trials)
		if n["type"] in ["encounter", "elite", "boss"]:   # battles show the face of who you meet there
			var face = AdventureFeel.enemy_art(db(), n)
			if face != "":
				b.picture = ui.CardWidget.card_texture(face, 128, false)
		b.position = centers[n["id"]] - b.center()
		b.pressed.connect(_on_stop.bind(n["id"]))
		_hover(b, node_details(n))
		if AdventureFeel.previews(n) and state != "done":
			b.set_meta("preview_stop", str(n["id"]))   # hold (phone) or right-click (PC): its preview, open or not
		view.add_child(b)
		if b.trial != "":
			view.add_child(_trial_badge(b, str(n["id"])))
	# a way to give up the run, under the map (asks first: main.ask_abandon_run; Thomas, 2.2 playtest). Guided runs
	# have their own Skip tutorial in the coach's box.
	if not run().state.has("guided") and not run().is_over():
		var foot = page_footer()
		var row = HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_END
		foot.add_child(row)
		# the quick power switch (power dials, Thomas 2026-12-09: Balanced any time, from the next battle on)
		var pw = ui._add_button(row, "POWER: " + ui.power_preset_name().to_upper(), func():
			ui.toggle_balanced()
			show_map())
		pw.name = "MapPowerSwitch"
		pw.flat = true
		pw.focus_mode = Control.FOCUS_NONE
		pw.tooltip_text = "Tap to switch between Balanced (fair fights, +25% XP and gold) and Power Fantasy, from the next battle on. More choices in Settings > Power."
		pw.add_theme_font_size_override("font_size", UITheme.fs(12))
		pw.add_theme_color_override("font_color", UITheme.GOLD_DIM)
		pw.custom_minimum_size = Vector2(150, 44 if UITheme.touch else 26)
		var ab = ui._add_button(row, "ABANDON RUN", ui.ask_abandon_run)
		ab.name = "MapAbandonRun"
		ab.flat = true
		ab.focus_mode = Control.FOCUS_NONE
		ab.tooltip_text = "End this adventure now (asks first). Its rewards are lost."
		ab.add_theme_font_size_override("font_size", UITheme.fs(12))
		ab.add_theme_color_override("font_color", UITheme.FAINT)
		ab.add_theme_color_override("font_hover_color", Color(1.0, 0.62, 0.55))
		ab.custom_minimum_size = Vector2(150, 44 if UITheme.touch else 26)
	# your champion stands on the road where you are (PoC feel part 4)
	var at = AdventureFeel.token_stop(run().state, nodes)
	if centers.has(at):
		var champ = str(run().state.get("champion", ""))
		var token = AdventureFeel.ChampionToken.new().setup(str(db().art_file(champ)) if db().cards.has(champ) else "")
		token.moving = not UITheme.reduced_motion and ui.effects_level() != "off"
		token.position = AdventureFeel.token_spot(centers[at], token.size, NODE_SIZE, dir)
		view.add_child(token)
		# your pet walks beside the champion (src/progression/pets.gd); it moves with the token
		if ui.pet_kind() != "":
			var pet = PetScript.new(ui.pet_kind(), 52.0)
			pet.name = "MapPet"
			pet.can_sleep = false
			pet.position = Vector2(-58, token.size.y - 50) if dir != "up" else Vector2(token.size.x + 4, token.size.y - 50)   # beside the token, clear of the stop
			pet.on_pat = ui.pet_patted
			pet.on_sound = ui.pet_sound
			token.add_child(pet)
		map_token = token
		map_centers = centers
	_map_hud(pan)
	view.queue_redraw()
	ui.render_count += 1

# PoC's map corners (2026-12-08): your champion with its level and the run's numbers at the bottom left, zoom in,
# zoom out and back to me down the right. Over the map, not in the page's column, so the road keeps its room.
func _map_hud(pan):
	var layer = Control.new()
	layer.name = "MapHud"
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.z_index = 12
	ui.screen_root.add_child(layer)
	var chip = champion_chip(false)
	chip.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	chip.anchor_top = 1.0
	chip.anchor_bottom = 1.0
	chip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	chip.offset_left = 12
	# upright phones: the footer's POWER and ABANDON RUN share the bottom edge, so the chip stands above them
	var lift = 64.0 if UITheme.upright and UITheme.phone_pages and _footer != null and is_instance_valid(_footer) and _footer.visible else 0.0
	chip.offset_top = -12 - lift
	chip.offset_bottom = -12 - lift
	layer.add_child(chip)
	# zoom and back to me down the right
	var side = VBoxContainer.new()
	side.name = "MapZoom"
	side.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	side.anchor_left = 1.0
	side.anchor_right = 1.0
	side.anchor_top = 0.5
	side.anchor_bottom = 0.5
	side.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	side.grow_vertical = Control.GROW_DIRECTION_BOTH
	side.offset_right = -14
	side.add_theme_constant_override("separation", 8)
	if UITheme.upright and UITheme.phone_pages:
		# upright (UI pass 22): bottom right, beside the champion chip, so the wider road's names stay clear of them
		side.anchor_top = 1.0
		side.anchor_bottom = 1.0
		side.grow_vertical = Control.GROW_DIRECTION_BEGIN
		side.offset_top = -12 - lift
		side.offset_bottom = -12 - lift
	layer.add_child(side)
	for z in [["+", 1.2, "Zoom in"], ["-", 1.0 / 1.2, "Zoom out"]]:
		var b = ui._add_button(side, z[0], func(): pan.zoom_at(pan.size / 2.0, z[1]))
		b.name = "MapZoom" + ("In" if z[1] > 1.0 else "Out")
		b.custom_minimum_size = Vector2(52, 52) if UITheme.touch else Vector2(44, 44)
		b.tooltip_text = z[2]
		b.set_meta("compact", true)
		b.add_theme_font_size_override("font_size", UITheme.fs(22))

# PoC's champion chip (2026-12-08): your champion's round portrait with its level, and the run's numbers (Nexus,
# gold, deck, powers, rerolls, revives) beside it. The map floats it over its bottom left corner; every other run
# page has it at the left of its footer, where the title bar's number pills used to be. `compact` is the footer's
# smaller one. Tapping the portrait opens the run viewer (deck, powers, relics).
func champion_chip(compact = true) -> PanelContainer:
	var s = run().state
	var chip = PanelContainer.new()
	chip.name = "RunChampionChip"
	var sb = UITheme.glass(false, 14)
	sb.bg_color = Color(0.02, 0.03, 0.09, 0.9)
	if compact:
		sb.content_margin_top = 4
		sb.content_margin_bottom = 4
	chip.add_theme_stylebox_override("panel", sb)
	chip.mouse_filter = Control.MOUSE_FILTER_STOP
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10 if compact else 12)
	chip.add_child(row)
	var card = str(s.get("champion", ""))
	var champ_id = str(s.get("champion_id", ""))
	if not db().champions.has(champ_id):
		champ_id = ""
		for id in db().champions:
			if db().champions[id].get("card", "") == card:
				champ_id = id
				break
	var size = (56.0 if UITheme.phone_pages else 52.0) if compact else (84.0 if UITheme.phone_pages else 80.0)
	var por = AdventureFeel.RoundPortrait.new().setup_round(str(db().art_file(card)) if db().cards.has(card) else "",
		ui.progression.level(champ_id) if champ_id != "" else 0, size)
	por.name = "RunChampionPortrait"
	por.set_meta("zoom_card", card)
	por.tooltip_text = "Your deck, powers and relics"
	por.pressed.connect(ui.open_run_viewer.bind("champion"))
	row.add_child(por)
	var stats = HBoxContainer.new()
	stats.name = "RunStats"
	stats.add_theme_constant_override("separation", 12 if compact else 14)
	stats.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(stats)
	# Regen (run pacing): Nexus health healed after every battle won, told in the Nexus tooltip.
	var nexus_tip = "Nexus health" + ("\nRegen %d: heals %d after every battle won" % [int(s.get("regen", 0)), int(s.get("regen", 0))] if int(s.get("regen", 0)) > 0 else "")
	for st in [["heart", "%d/%d" % [s["nexus"], s["max_nexus"]], nexus_tip, "Nexus"], ["coin", str(s["gold"]), "Gold", "Gold"],
			["card", str(s["deck"].size()), "Cards in your deck", "Deck"], ["power", str(s["powers"].size() + s.get("relics", []).size()), "Powers and relics", "Powers"],
			["reroll", str(int(s.get("rerolls", 0))), "Rerolls", "Rerolls"], ["revive", str(int(s.get("revives", 0))), "Revives", "Revives"]]:
		var col = VBoxContainer.new()
		col.name = "RunStat_" + st[3]
		col.add_theme_constant_override("separation", 0)
		col.tooltip_text = st[2]
		col.mouse_filter = Control.MOUSE_FILTER_PASS
		stats.add_child(col)
		var ic = StatIcon.make(st[0], 20 if UITheme.phone_pages else 18)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(ic)
		var v = ui._add_label(col, st[1], 16 if compact else 17)
		UITheme.heading(v, 16 if compact else 17, UITheme.TEXT, 1, 800)
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return chip

# Pixel centres of the stops on the map: columns from MapLayout (the road's order) and lanes it sorted so roads
# cross as little as they can. "across" runs left to right, "up" from the bottom of the map to the top.
static func map_centers_for(nodes, adv, direction = "across") -> Dictionary:
	var spots = MapLayout.arrange(nodes, adv)
	var centers = {}
	if spots.is_empty():
		return centers
	var lo = Vector2(INF, INF)
	var hi = Vector2(-INF, -INF)
	for id in spots:
		lo = lo.min(spots[id])
		hi = hi.max(spots[id])
	for id in spots:
		var p = spots[id] - lo
		if direction == "up":
			centers[id] = MAP_PAD + NODE_SIZE / 2 + Vector2(p.y * COLUMN_GAP, (hi.x - lo.x - p.x) * ROW_GAP)
		else:
			centers[id] = MAP_PAD + NODE_SIZE / 2 + Vector2(p.x * COLUMN_GAP, p.y * ROW_GAP)
	return centers

# Map caption of a stop: a boss with more stops after it is a mid-boss; item stops for champions say so.
func node_label(n):
	if run().is_midboss(n):
		return "Mid-boss"
	if n["type"] == "item" and n.get("reward", {}).get("target", "") == "champion":
		return "Champion item"
	return NODE_LABELS.get(n["type"], n["type"])

# drawn: the stop preview draws the enemy's style and powers itself (AdventureFeel.enemy_brief), so leave them out.
func node_details(n, drawn = false):
	var lines = ["%s: %s" % [node_label(n), n.get("name", "")]]
	if n.get("description", "") != "":
		lines.append(n["description"])
	if n["type"] in ["encounter", "elite", "boss"]:
		var foe = run().foes().playable(n["enemy"])
		var deck_name = db().decks[foe["deck"]]["name"] if foe.has("deck") and db().decks.has(foe["deck"]) else "custom deck"
		var nexus = run().enemy_base_nexus(n)
		var grown = run().enemy_nexus_bonus(nexus)
		lines.append("Enemy: %s, Nexus %d%s" % [deck_name, nexus + grown, (" (+%d for your strength)" % grown) if grown > 0 else ""])
		var style = run().foes().archetype_text(foe)
		if style != "" and not drawn:
			lines.append(style)
		var growth = run().enemy_power_growth()
		if growth > 0.0:
			var mult = run().enemy_power_mult(growth)
			var gems = run().enemy_extra_gems(growth)
			lines.append("Enemy grows with your powers: stats +%d%%, effects +%d%%%s" % [int(round((mult["unit_stats"] - 1.0) * 100)),
				int(round((mult["effects"] - 1.0) * 100)), (", +%d starting mana" % gems) if gems > 0 and not foe.has("gems") else ""])
		var fx = run().node_effect(n)
		if fx != "" and not drawn:
			lines.append("Enemy effect: %s - %s" % [db().ability_source(fx)["name"], db().ability_source(fx)["text"].trim_prefix("Enemy effect. ")])
		for pw in ([] if drawn else foe.get("powers", [])):
			lines.append("Enemy power: %s - %s" % [db().powers[pw]["name"], db().powers[pw]["text"]])
		# Run pacing (src/adventure/run_pacing.gd): a mid-boss win gives back some of the health lost.
		var back = RunPacing.recovery_percent(run().adventure())
		if run().is_midboss(n) and not n.has("secret") and back > 0:
			lines.append("Win: recover %s of the Nexus health you have lost." % ("all" if back >= 100 else "%d%%" % back))
	if n["type"] == "healer":
		lines.append("Heals %d Nexus health." % int(n.get("heal", run().adventure().get("healer_amount", 8))))
	if n["type"] == "upgrade":
		lines.append("Choose one of your cards to upgrade for the rest of this adventure.")
	if n["type"] == "removal":
		var k = int(n.get("removals", 1))
		lines.append("Remove up to %d card%s from your deck for free." % [k, "" if k == 1 else "s"])
	if n["type"] == "treasure" and not n.has("reward"):
		lines.append("Gold and a choice of rare or better powers.")
	if n.has("secret"):
		lines.append("A secret stop: it appeared because you met its condition.")
	var tier = run().stop_tier(n)
	if tier != "common":
		lines.append(tier_text(tier))
	if n["type"] == "trader":
		var t = run().wayfarers().trader_for(n)
		var wares = []
		for sv in t.get("services", []):
			wares.append(sv.get("label", sv.get("service", "")))
		if not wares.is_empty():
			lines.append("Sells: " + ", ".join(PackedStringArray(wares)))
	var r = n.get("reward", {})
	var bits = []
	if r.has("gold"):
		bits.append("%d gold" % int(r["gold"]))
	var step = r
	while typeof(step) == TYPE_DICTIONARY:
		if step.get("choose", "") == "item" and step.get("target", "") == "champion":
			bits.append("choose an item for a champion")
		elif step.get("choose", "") == "champion":
			bits.append("choose a support champion (their support cards come with items)" if int(step.get("support_items", 1)) > 0 else "choose a support champion")
		elif step.get("choose", "") != "":
			bits.append("choose a " + step["choose"])
		step = step.get("then")
	if not bits.is_empty() and not drawn:   # (the stop preview draws what a win pays as chips, UI pass 55)
		lines.append("Reward: " + ", ".join(PackedStringArray(bits)))
	return CardView.join_lines(lines)

# What a rare or epic stop adds, for the map hover and the trader screen.
func tier_text(tier) -> String:
	var cfg = run().wayfarers().tier_rules().get("tiers", {}).get(tier, {})
	var bits = []
	if int(cfg.get("extra_options", 0)) > 0:
		bits.append("+%d option" % int(cfg["extra_options"]))
	if int(cfg.get("bonus_gold", 0)) > 0:
		bits.append("+%d gold" % int(cfg["bonus_gold"]))
	if str(cfg.get("min_rarity", "")) != "":
		bits.append("powers and relics %s or better" % cfg["min_rarity"])
	if int(cfg.get("heal_bonus", 0)) > 0:
		bits.append("healers +%d" % int(cfg["heal_bonus"]))
	if float(cfg.get("price_mult", 1.0)) < 1.0:
		bits.append("prices -%d%%" % int(round(100 - 100 * float(cfg["price_mult"]))))
	return "%s stop: %s." % [tier.capitalize(), ", ".join(PackedStringArray(bits))]

func _on_comeback():
	run().claim_comeback()
	ui.save_run()
	ui.show_run()

# A stop on the map was pressed. An open stop is entered at once (Thomas, 0.40 playtest: a box before every battle
# got in the way); a battle you can't reach yet shows who waits there (StopPreview, without a go button), and so
# does every battle stop with Settings > Gameplay "Battle details before going in" on. Hovering a stop, or a
# long-press on a phone, still shows its details.
func _on_stop(id):
	var n = run().node(id)
	if n != null and AdventureFeel.previews(n) and (not run().available_nodes().has(id) or preview_battles()):
		open_stop_preview(id)
	elif n != null and run().available_nodes().has(id) and not run().state.has("guided") and preview_battles() and not token_walking:
		open_stop_popup(id)
	else:
		_on_node(id)

# Any other open stop (PoC's flow, 2026-12-08): a small card above it with its picture, what it is and TRAVEL.
# Tapping the map elsewhere closes it. Off with "Battle details before going in" (then a tap goes straight there).
func open_stop_popup(id):
	close_stop_preview()
	var n = run().node(id)
	var veil = Control.new()
	veil.name = "StopPopup"
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	veil.z_index = 30
	veil.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			close_stop_preview())
	var panel = PanelContainer.new()
	panel.name = "StopPopupPanel"
	var sb = UITheme.glass(false, 10)
	sb.bg_color = Color(0.03, 0.04, 0.10, 0.97)
	sb.border_color = Color(UITheme.GOLD, 0.6)
	sb.shadow_size = 14
	sb.shadow_color = Color(0, 0, 0, 0.6)
	panel.add_theme_stylebox_override("panel", sb)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var w = 330.0 if UITheme.phone_pages else 300.0
	panel.custom_minimum_size = Vector2(w, 0)
	veil.add_child(panel)
	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	var pic = AdventureFeel.EnemyBanner.new()
	pic.name = "StopPopupArt"
	pic.art_file = scene_file(scene_id(n), "")
	if pic.art_file == "":
		pic.art_file = ArtFolder.find("adventures", str(run().state.get("adventure", "")))
	# a sideways phone has little height: with the stop's sentence the picture gets shorter, so the card still fits
	# above or below a stop at the map's closest zoom (tools/stop_popup_check.gd)
	var pic_h = 110 if UITheme.phone_pages else 120
	if StopGuide.purpose(run(), n) != "" and UITheme.phone_pages and not UITheme.upright:
		pic_h = 64
	pic.custom_minimum_size = Vector2(w - 24, pic_h)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(pic)
	var kind = ui._add_label(box, node_label(n).to_upper(), 22, UITheme.GOLD)
	UITheme.heading(kind, 22, UITheme.GOLD, 4, 700)
	kind.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if str(n.get("name", "")) != "":
		var nm = ui._add_label(box, str(n["name"]), 14, UITheme.TEXT)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nm.custom_minimum_size.x = w - 24   # its wrap width from the start, so the card knows its real height
	# What the stop does (engagement round 36: on a phone there are no hover details), with NEW on a kind of stop a
	# new player has never entered (src/progression/stop_guide.gd).
	var what = StopGuide.purpose(run(), n)
	if what != "":
		if StopGuide.is_new(ui.progression, str(n.get("type", ""))):
			var fresh = ui._add_label(box, "NEW TO YOU", 12, UITheme.GOLD)
			UITheme.heading(fresh, 12, UITheme.GOLD, 3, 700)
			fresh.name = "StopPopupNew"
			fresh.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var wl = ui._add_label(box, what, 13, UITheme.DIM)
		wl.name = "StopPopupWhat"
		wl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		wl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		wl.custom_minimum_size.x = w - 24
	var go = UITheme.primary(ui._add_button(box, "TRAVEL", go_from_preview.bind(str(id))))
	go.name = "StopTravel"
	go.custom_minimum_size.y = 54 if UITheme.phone_pages else 46
	stop_preview = veil
	ui.screen_root.add_child(veil)
	# Above the stop when there is room, else below it, else beside it, and always wholly on the screen (2.6
	# playtest, Thomas: the card opened below a stop and he had to drag the map up to reach TRAVEL). Placed again
	# whenever the card's size settles, so the guess before layout never leaves it cut off.
	var stop = ui.screen_root.find_child("Stop_" + str(id).validate_node_name(), true, false)
	var place = func():
		if not is_instance_valid(panel) or not is_instance_valid(veil):
			return
		var screen = veil.get_global_rect()
		if veil.is_inside_tree():
			screen = screen.intersection(veil.get_viewport_rect())
		var at = Rect2()
		if is_instance_valid(stop) and stop.is_inside_tree():
			at = stop.get_global_rect()
		panel.reset_size()   # a wrapped name first asks for a tall card; the card shrinks back once it has its width
		panel.global_position = popup_spot(at, panel.size, screen)
	panel.resized.connect(place)
	# The page is a MarginContainer: it fits the veil inside the screen's edge margins only at its next sort, after
	# this first placement, and that moved the card down and right past the screen's edge on a sideways phone.
	veil.item_rect_changed.connect(place)
	place.call()
	AdventureFeel.ease_in(ui, veil, panel, "pop")
	ui.sfx("click")

# Where a stop's TRAVEL card goes (global top-left corner): above the stop `at` when it fits, else below, else to
# its right or left, and always inside `screen` (8 px in). An empty `at` (the stop is not on the page) puts it in
# the middle.
static func popup_spot(at: Rect2, card: Vector2, screen: Rect2, gap := 10.0) -> Vector2:
	var inner = screen.grow(-8.0)
	var clamp_in = func(p: Vector2) -> Vector2:
		return Vector2(clamp(p.x, inner.position.x, max(inner.position.x, inner.end.x - card.x)),
			clamp(p.y, inner.position.y, max(inner.position.y, inner.end.y - card.y)))
	if at.size == Vector2.ZERO:
		return clamp_in.call(inner.get_center() - card / 2.0)
	var cx = at.get_center().x - card.x / 2.0
	var cy = at.get_center().y - card.y / 2.0
	if at.position.y - gap - card.y >= inner.position.y:
		return clamp_in.call(Vector2(cx, at.position.y - gap - card.y))
	if at.end.y + gap + card.y <= inner.end.y:
		return clamp_in.call(Vector2(cx, at.end.y + gap))
	if at.end.x + gap + card.x <= inner.end.x:
		return clamp_in.call(Vector2(at.end.x + gap, cy))
	if at.position.x - gap - card.x >= inner.position.x:
		return clamp_in.call(Vector2(at.position.x - gap - card.x, cy))
	return clamp_in.call(Vector2(cx, cy))

# Holding a finger on a battle stop (or right-clicking it) shows its preview even when a tap would go straight in
# (main.zoom_at asks here when no card is under the point). True when one opened.
func preview_at(pos) -> bool:
	if ui.run == null or ui.screen != "adventure" or str(ui.run.state.get("status", "")) != "map" or stop_preview != null \
			or not is_instance_valid(ui.screen_root):
		return false
	var hit = _stop_at(ui.screen_root, pos)
	if hit == null:
		return false
	open_stop_preview(str(hit.get_meta("preview_stop")))
	return stop_preview != null

func _stop_at(n, pos) -> Variant:
	if n is CanvasItem and not n.visible:
		return null
	if n is Control and n.clip_contents and not n.get_global_rect().has_point(pos):
		return null
	if n is Control and n.has_meta("preview_stop"):
		return n if n.get_global_rect().has_point(pos) else null
	for c in n.get_children():
		var hit = _stop_at(c, pos)
		if hit != null:
			return hit
	return null

# Battle trials: a tap on a stop still goes straight in (Thomas, 0.40 playtest), so the trial has its own small
# button on the orb's badge; it opens the stop's preview, where TAKE THE TRIAL is.
func _trial_badge(b, id) -> Control:
	var tb = Button.new()
	tb.name = "TrialBadge_" + id.replace(":", "_")
	tb.flat = true
	tb.focus_mode = Control.FOCUS_NONE
	var side = 34.0 if UITheme.touch else 24.0
	tb.custom_minimum_size = Vector2(side, side)
	tb.size = tb.custom_minimum_size
	var c = b.position + b.center() + Vector2(-b.radius * 0.72, -b.radius * 0.72)
	tb.position = c - tb.size / 2
	for st in ["normal", "hover", "pressed", "focus"]:
		tb.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	tb.tooltip_text = ("Trial taken: the enemy has one more effect, and you win more gold" if b.trial == "taken"
		else "Optional trial: give this enemy one more effect for extra gold. Tap to see it.")
	tb.pressed.connect(open_stop_preview.bind(id))
	return tb

func preview_battles() -> bool:
	return bool(SettingsModel.value(ui.profile.get("settings", {}), "stop_preview"))

func open_stop_preview(id):
	close_stop_preview()
	var n = run().node(id)
	if n == null:
		return
	stop_preview = AdventureFeel.stop_preview(self, n, run().available_nodes().has(id))
	ui.screen_root.add_child(stop_preview)
	AdventureFeel.ease_in(ui, stop_preview, stop_preview.find_child("StopPreviewPanel", false, false), "sheet" if UITheme.upright and UITheme.phone_pages else "slide")
	_show_stop_above_sheet(id)

# Upright phones: the stop preview is a sheet over the lower part of the page, so the map moves the chosen stop into
# the part still showing above it.
func _show_stop_above_sheet(id):
	if not (UITheme.upright and UITheme.phone_pages):
		return
	var pan = ui.screen_root.find_child("MapPan", true, false)
	if pan == null:
		return
	var nodes = run().adventure()["nodes"].filter(func(x): return not run().is_hidden(x))
	var centers = map_centers_for(nodes, run().adventure(), map_dir())
	if not centers.has(id):
		return
	var sheet_top = ui.screen_root.get_global_rect().size.y * AdventureFeel.UPRIGHT_SHEET_TOP
	pan.show_above(centers[id], sheet_top)

func close_stop_preview():
	if stop_preview != null and is_instance_valid(stop_preview):
		if stop_preview.get_parent() != null:
			stop_preview.get_parent().remove_child(stop_preview)
		stop_preview.queue_free()
	stop_preview = null
	var pan = ui.screen_root.find_child("MapPan", true, false) if ui.screen_root != null else null
	if pan != null and pan.get("tail") != null:
		pan.clear_tail()

func go_from_preview(id):
	close_stop_preview()
	_on_node(id)

func _on_node(id):
	if not run().available_nodes().has(id):
		ui.message = "You can't go there now. Pick a stop with a green border."
		show_map()
		return
	if token_walking or _walk_token_to(id):
		return   # the champion walks there first; the stop opens when the token arrives
	_enter_node(id)

func _enter_node(id, sound = true):
	token_walking = false
	ui.message = ""
	if sound:
		ui.sfx("map_move")
	var n = run().node(id)
	if n != null and ui.progression != null:
		if StopGuide.saw(ui.progression, str(n.get("type", ""))):
			ui.save_profile()
	run().enter(id)
	ui.save_run()
	ui.show_run()

# PoC feel part 6: your champion's token walks along the road to the stop you chose (a little hop on the way), and
# the stop opens when it arrives. Returns false when there is nothing to walk (no map on screen, effects off, or the
# token is already there): then the stop opens at once, as in tests.
var map_token = null       # the map's champion token (AdventureFeel.ChampionToken), while the map is on screen
var map_centers = {}       # the map's stop centres, in the map view's coordinates
var token_walking = false  # the token is on its way: further taps wait
var last_walk = {}         # {"stop", "from", "to", "time"} of the last walk (tests and tools read it)
func _walk_token_to(id) -> bool:
	if not is_instance_valid(map_token) or not map_token.is_inside_tree() or map_token.is_queued_for_deletion():
		return false
	if not map_centers.has(id) or ui.effects_level() == "off" or UITheme.reduced_motion:
		return false
	var from = map_token.position
	var to = AdventureFeel.token_spot(map_centers[id], map_token.size, NODE_SIZE, map_dir())
	var time = AdventureFeel.walk_time(from, to)
	if time <= 0.0:
		return false
	token_walking = true
	last_walk = {"stop": id, "from": from, "to": to, "time": time}
	close_stop_preview()
	ui.sfx("map_move")
	var token = map_token
	MenuFx.walk(ui, token, time)
	var t = token.create_tween()
	t.tween_method(func(f): token.position = AdventureFeel.walk_point(from, to, f), 0.0, 1.0, time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_interval(0.08)
	t.tween_callback(_enter_node.bind(id, false))
	return true

# The reward choice and draft pages live in res://src/ui/reward_screens.gd (loaded on first use); these forward to it.
const REWARD_SCREENS = "res://src/ui/reward_screens.gd"
var _rewards = null
func _rewards_part():
	if _rewards == null:
		_rewards = load(REWARD_SCREENS).new(self)
	return _rewards

func show_reward():
	return _rewards_part().show_reward()

func reward_room() -> Vector2:
	return _rewards_part().reward_room()

func _build_reward_row(parent, offer, scale, wrap):
	return _rewards_part()._build_reward_row(parent, offer, scale, wrap)

func arrival(card_id, extra = "") -> String:
	return _rewards_part().arrival(card_id, extra)

func arrival_note(card_id, extra = "") -> String:
	return _rewards_part().arrival_note(card_id, extra)

func synergy_names(card_id) -> String:
	return _rewards_part().synergy_names(card_id)

func _reveal_rewards(offer, faces):
	return _rewards_part()._reveal_rewards(offer, faces)

func reward_rarity(kind, id):
	return _rewards_part().reward_rarity(kind, id)

func _on_reroll():
	return _rewards_part()._on_reroll()

func _support_offer(parent, champ_id, copies, on_press, items = [], scale = 1.0, reward = false):
	return _rewards_part()._support_offer(parent, champ_id, copies, on_press, items, scale, reward)

func show_draft():
	return _rewards_part().show_draft()

func _on_draft_reroll():
	return _rewards_part()._on_draft_reroll()

func _on_draft(i):
	return _rewards_part()._on_draft(i)


const REWARD_CARD = Vector2(204, 286)    # a card, power or relic to choose at full size
const REWARD_SCALE_MIN = 0.6
const ITEM_WORDS_W = 200.0   # an item reward's words beside its card at most this wide
const PHONE_PAGE_REST = 46   # the phone layout's bigger letters and buttons make the rest of a shop page taller...
const PHONE_CHIP_REST = 24   # phones: the footer with the champion chip is a little taller than the old button row
const PHONE_REWARD_REST = 20 # ...and of a reward page (whose title and prompt are smaller on phones)
const REWARD_PAGE_REST = 272             # the reward page's height around the choices (title bar, panel, titles,
                                         # Reroll and Skip), without the screen's edge margins
var reward_scale = 1.0                   # the size the last reward's choices were drawn at (tests and tools read it)
var reward_grow = 1.0                    # how much bigger than size 1 they were drawn on a roomy page (RewardFeel.grow)
var _reward_faces = []

# A support champion offer, PoC style (2026-12-08): one column per champion with its round portrait, name, synergy
# and a card row for everything that joins your deck (cost, name, copies, rarity, the items it arrives with). Tap a
# row to see that card big; tap the column to choose it, then SELECT (a second tap takes it). Same on PC and phones.
# Returns the column (the reward reveal and the choice dimming use it).
const SUPPORT_COL_W = 330
const SUPPORT_COL_W_WIDE = 420   # ...on a wide PC page, under a picture of the champion this tall:
const SUPPORT_BANNER_H = 210
const SUPPORT_ROW_H = 44
var last_support_panels = []   # [{champion, cards: [shown card ids]}] of the last support screen, for tests

# ---------- defeat with a revive left ----------
func show_defeated():
	# the defeat painting fills the page and the choice sits in the side panel, run panel in the drawer, as the
	# event, healer and trader pages do (UX round 1: the run panel's long power list took half the page)
	var parts = _layout("Defeated", true)
	var main = parts[0]
	var n = run().current_node()
	var left = int(run().state.get("revives", 0))
	var text = "Your Nexus fell. Spend a revive to fight this battle again from the start (your Nexus health is as it was before the battle), or end the adventure."
	var cps = run().checkpoints_left()
	if run().state.has("world"):
		text = "Your Nexus fell. Spend a revive to fight this battle again, go back to the checkpoint at the start of this chapter (with the deck, Nexus and gold you had then), or end the world adventure. Chapter rewards you banked are kept either way."
	var box = _scene(main, n.get("name", "Battle"), text, "champion", "defeat", true)
	var wins = int(run().state.get("stats", {}).get("wins", 0))
	if wins > 0:   # how far the road has come, as a reason to revive
		var far = ui._add_label(box, "%s won on this road so far." % UITheme.counted(wins, "battles"), 14, UITheme.DIM)
		far.name = "DefeatSoFar"
		far.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var rb = ui._add_button(box, "Revive (%d left)" % left, _on_revive)   # short: the gold caps are wide
	rb.custom_minimum_size = Vector2(300, 46)
	rb.disabled = left <= 0
	if left > 0:
		UITheme.primary(rb)
	if run().state.has("world"):
		var cb = ui._add_button(box, "Back to the chapter checkpoint (%d left)" % cps, _on_checkpoint)
		cb.name = "CheckpointButton"
		cb.custom_minimum_size = Vector2(300, 46)
		cb.disabled = not run().can_restore_checkpoint()
		if left <= 0 and not cb.disabled:
			UITheme.primary(cb)
	ui._add_button(box, "End the adventure", _on_give_up).custom_minimum_size = Vector2(300, 40)
	ui.render_count += 1

func _on_revive():
	ui.sfx("level_up")
	run().use_revive()
	ui.save_run()
	ui.show_run()

func _on_checkpoint():
	run().restore_checkpoint()
	ui.save_run()
	ui.show_run()

# ---------- world adventures ----------
# Between chapters: what the chapter banked, what the run has banked so far, and the way on to the next chapter.
func show_chapter():
	var w = run().state["world"]
	var parts = _layout("Chapter complete")
	var main = parts[0]
	var done = int(w["chapter"]) + 1
	var total = w["chapters"].size()
	var next_id = w["chapters"][done] if done < total else ""
	var next_name = db().adventures.get(next_id, {}).get("name", next_id)
	var lines = ["Chapter %d of %d is done. Your deck, powers, gold and support champions carry on." % [done, total]]
	var got = w.get("last_reward", {})
	if not got.is_empty():
		lines.append("Banked for this chapter: " + _bundle_text(got) + ".")
	lines.append("Banked so far: " + (_bundle_text(w.get("earned", {})) if not w.get("earned", {}).is_empty() else "nothing yet") + ". You keep it even if a later chapter falls.")
	lines.append("Next: Chapter %d, %s. Your Nexus heals %d on the way. Checkpoints left: %d." % [done + 1, next_name, int(w.get("heal", 10)), int(w.get("checkpoints", 0))])
	if not w.get("win", {}).is_empty():
		lines.append("Finish every chapter for: " + _bundle_text(w["win"]) + ".")
	var box = _scene(main, w.get("name", "World adventure"), "\n".join(PackedStringArray(lines)), "landmark")
	var b = ui._add_button(box, "Begin chapter %d" % (done + 1), _on_next_chapter)
	b.name = "NextChapter"
	UITheme.primary(b).custom_minimum_size = Vector2(300, 46)
	ui.render_count += 1

# Several adventures in one phrase, the shared word once (UX round 1): "3 adventures (A, B, C)", or "5 Nightmares
# (A, B, ...)" when every name starts "Nightmare: " (the lines repeated "the adventure" / "Nightmare:" before each).
const NIGHTMARE_PREFIX = "Nightmare: "
# UX round 4: at most GROUP_NAMES names, then "and n more" (an unlock of seven adventures ran to five lines).
const GROUP_NAMES = 3
func adventure_group(ids: Array) -> String:
	var names = ids.map(func(id): return str(db().adventures.get(id, {}).get("name", id)))
	var word = "adventures"
	if names.all(func(n): return n.begins_with(NIGHTMARE_PREFIX)):
		word = "Nightmares"
		names = names.map(func(n): return n.trim_prefix(NIGHTMARE_PREFIX))
	var shown = ", ".join(PackedStringArray(names.slice(0, GROUP_NAMES)))
	if names.size() > GROUP_NAMES:
		shown += " and %d more" % (names.size() - GROUP_NAMES)
	return "%d %s (%s)" % [names.size(), word, shown]

func _bundle_text(bundle):
	var parts = []
	for k in bundle:
		if k == "relics":
			parts.append("%d relic%s" % [bundle[k].size(), "" if bundle[k].size() == 1 else "s"])
		else:
			var word = str(k).replace("_", " ") + ("s" if k == "free_level" else "")
			parts.append(UITheme.counted(int(bundle[k]), word))
	return ", ".join(PackedStringArray(parts))

func _on_next_chapter():
	ui.sfx("fanfare")
	run().next_chapter()
	ui.save_run()
	ui.show_run()

func _on_give_up():
	run().give_up()
	ui.save_run()
	ui.show_run()

# An item offer: the card as it would look with the item, with the item's name and text above it.
# `beside` (sideways phone rewards, UI pass 10): the item's picture and words stand beside the card instead of
# above it, so the three cards keep the page's height and line up at the top whatever the words' length.
func _item_offer(parent, item_id, card_id, on_press, card_size, mark = "playable", icon_side = 72, beside = false, words_room = 0.0):
	var it = db().items[item_id]
	if beside and words_room > 0.0:
		return _item_offer_plate(parent, it, item_id, card_id, on_press, card_size, mark, words_room)
	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	var pair = null
	if beside:
		pair = HBoxContainer.new()
		pair.name = "ItemOfferPair"
		pair.add_theme_constant_override("separation", 10)
		parent.add_child(pair)
		col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	else:
		parent.add_child(col)
	item_icon(col, item_id, int(icon_side * 0.75) if UITheme.phone_pages else icon_side)
	var title = ui._add_label(col, it["name"].to_upper(), 14)
	UITheme.heading(title, 14, RARITY_COLORS.get(it.get("rarity", "common"), UITheme.TEXT), 2, 800)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sub = ui._add_label(col, it["text"], 12, UITheme.DIM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.custom_minimum_size.x = max(card_size.x, 110.0)   # a small card keeps readable lines of text above it
	if beside:
		var words_w = round(clamp(card_size.x * 0.95, 130.0, ITEM_WORDS_W if UITheme.phone_pages else ITEM_WORDS_W * 1.25))
		if not UITheme.phone_pages:   # PC: the words read at the size of the card's own
			UITheme.heading(title, 21, RARITY_COLORS.get(it.get("rarity", "common"), UITheme.TEXT), 2, 800)
			sub.add_theme_font_size_override("font_size", UITheme.fs(18))
			sub.add_theme_color_override("font_color", UITheme.TEXT)
		for l in [title, sub]:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size.x = words_w
		col.get_child(0).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		sub.max_lines_visible = 6
		sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		sub.tooltip_text = it["text"]
		sub.mouse_filter = Control.MOUSE_FILTER_PASS
		var shown_b = db().with_item(card_id, item_id)
		shown_b = shown_b if shown_b != "" else card_id
		var detail_b = "%s (%s item)\n%s\n\nOn:\n%s" % [it["name"], it.get("rarity", "common"), it["text"], CardView.card_info(db(), shown_b)]
		var cb = ui._card_widget(pair, ui._card_info(shown_b), mark, card_size, false, on_press, detail_b)
		cb.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		pair.add_child(col)
		_hover(cb, detail_b)
		return cb
	if UITheme.phone_pages:
		# phones: wider lines, fewer of them; shrunk with the row (icon_side is 72 x its scale), or three upgrade
		# choices of two versions each never fit one row on a sideways phone and the third went below the page
		sub.custom_minimum_size.x = max(card_size.x, round(PHONE_ITEM_TEXT_W * clamp(icon_side / 72.0, 0.75, 1.0)))
		sub.max_lines_visible = 3   # the rest on hold (the card's details name the whole item)
		sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		sub.tooltip_text = it["text"]
		sub.mouse_filter = Control.MOUSE_FILTER_PASS
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var preview = db().with_item(card_id, item_id)
	var shown = preview if preview != "" else card_id
	var detail = "%s (%s item)\n%s\n\nOn:\n%s" % [it["name"], it.get("rarity", "common"), it["text"], CardView.card_info(db(), shown)]
	var b = ui._card_widget(col, ui._card_info(shown), mark, card_size, false, on_press, detail)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER   # the card keeps its shape when the text above it is wider
	_hover(b, detail)
	return b

# Upright phones (UI pass 72): one choice a row, the card on the left and the item on a plate filling the rest of
# the row (its words had a 200 px column beside the card and a third of the row stood empty). The whole plate takes
# the tap, like the card.
const ITEM_PLATE_MAX = 340.0
const ITEM_PLATE_ICON = 64
const ITEM_PLATE_ICON_SMALL = 40

func _item_offer_plate(parent, it, item_id, card_id, on_press, card_size, mark, words_room):
	var pair = HBoxContainer.new()
	pair.name = "ItemOfferPair"
	pair.add_theme_constant_override("separation", 10)
	parent.add_child(pair)
	var shown = db().with_item(card_id, item_id)
	shown = shown if shown != "" else card_id
	var detail = "%s (%s item)\n%s\n\nOn:\n%s" % [it["name"], it.get("rarity", "common"), it["text"], CardView.card_info(db(), shown)]
	var cb = ui._card_widget(pair, ui._card_info(shown), mark, card_size, false, on_press, detail)
	cb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_hover(cb, detail)
	_item_plate(pair, it, item_id, on_press, detail, words_room)
	return cb

# The item plate itself (picture, rarity, name, words; a tap anywhere on it calls `on_press`), `room` wide at most.
func _item_plate(pair, it, item_id, on_press, detail, words_room, compact = false) -> PanelContainer:
	var rarity = str(it.get("rarity", "common"))
	var tone = RARITY_COLORS.get(rarity, UITheme.GOLD)
	var plate = PanelContainer.new()
	plate.name = "ItemOfferPlate"
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.035, 0.045, 0.11, 0.82)
	sb.border_color = Color(tone, 0.45)
	sb.set_border_width_all(1)
	sb.border_width_left = 3
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(8 if compact else 12)
	sb.content_margin_left = 12 if compact else 14
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 6
	sb.anti_aliasing = true
	plate.add_theme_stylebox_override("panel", sb)
	var w = round(min(words_room, ITEM_PLATE_MAX))
	plate.custom_minimum_size.x = w
	plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	plate.mouse_filter = Control.MOUSE_FILTER_PASS
	pair.add_child(plate)
	var inner = w - 26.0
	var body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 4 if compact else 8)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(body)
	var icon_side = ITEM_PLATE_ICON_SMALL if compact else ITEM_PLATE_ICON
	var top = HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(top)
	var icon = item_icon(top, item_id, icon_side)
	if icon != null:
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var names = VBoxContainer.new()
	names.add_theme_constant_override("separation", 2)
	names.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(names)
	var kind = ui._add_label(names, "%s ITEM" % rarity.to_upper(), 11, Color(tone, 0.85))
	UITheme.heading(kind, 11, Color(tone, 0.85), 2, 600)
	var title = ui._add_label(names, str(it["name"]).to_upper(), 16)
	UITheme.heading(title, 16, tone, 1, 800)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.max_lines_visible = 2
	title.custom_minimum_size.x = max(100.0, inner - icon_side - 10.0)
	var rule = ColorRect.new()
	rule.color = Color(tone, 0.25)
	rule.custom_minimum_size = Vector2(inner, 1)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(rule)
	var sub = ui._add_label(body, it["text"], 14, UITheme.TEXT)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.custom_minimum_size.x = inner
	sub.max_lines_visible = 3 if compact else 7
	sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if compact:   # (an upgrade's versions: the name and its words, no rarity line or rule)
		kind.visible = false
		rule.visible = false
	for l in [kind, title, sub]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# a see-through button over the plate: a tap on the words chooses like a tap on the card
	var tap = Button.new()
	tap.name = "ItemPlateTap"
	tap.flat = true
	tap.focus_mode = Control.FOCUS_NONE
	tap.mouse_filter = Control.MOUSE_FILTER_PASS
	tap.tooltip_text = "%s: %s" % [it["name"], it["text"]]
	tap.pressed.connect(on_press)
	tap.set_meta("ref_source", item_id)
	plate.add_child(tap)
	_hover(tap, detail)
	return plate

# The item's picture (art/items/<id>), centred, when there is one. Returns the TextureRect or null.
func item_icon(parent, item_id, side) -> Variant:
	# a copy at about the size it is shown (a 512 px picture shown at 72 px wasted memory on phones)
	var tex = ui.CardWidget.card_texture(ArtFolder.find("items", item_id), side, false)
	if tex == null:
		return null
	var icon = TextureRect.new()
	icon.name = "ItemIcon"
	icon.texture = tex
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(side, side)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	parent.add_child(icon)
	return icon

func power_info(id):
	var p = db().ability_source(id)
	if typeof(p.get("oath")) == TYPE_DICTIONARY:   # an Oath and the Vow it turns into (src/adventure/oaths.gd)
		var vow = db().powers.get(str(p["oath"].get("becomes", "")), {})
		var done = Oaths.progress(run(), id) if run() != null else ""
		return {"id": id, "name": p["name"], "kind": "champion", "type": "power",
			"text": "%s\n\nVow: %s" % [p["text"], vow.get("text", "")],
			"subtitle": "Oath, " + (done if done != "" else "keep it for %d wins" % Oaths.wins_needed(db(), id)),
			"art_file": ArtFolder.find("powers", id)}
	if p.has("vow_of"):
		return {"id": id, "name": p["name"], "kind": "champion", "type": "power", "text": p["text"],
			"subtitle": "Vow (a kept Oath)", "art_file": ArtFolder.find("powers", id)}
	if typeof(p.get("quest")) == TYPE_DICTIONARY:   # a quest relic and what it becomes (AdventureRun._quest_relics)
		var done_v = db().relics.get(str(p["quest"].get("becomes", "")), {})
		var got = run().quest_progress(id) if run() != null else []
		return {"id": id, "name": p["name"], "kind": "spell", "type": "power",
			"text": "%s\n\nBecomes %s: %s" % [p["text"], done_v.get("name", "?"), done_v.get("text", "")],
			"subtitle": "Quest relic, %d of %d" % got if got.size() == 2 else "Quest relic",
			"art_file": ArtFolder.find("relics", id)}
	var guest = guest_star_of(id)
	if guest != "":   # another champion's star power (src/adventure/guest_stars.gd)
		return {"id": id, "name": p["name"], "kind": "champion", "type": "power", "text": p["text"],
			"subtitle": "Guest star from " + guest, "art_file": ArtFolder.find("powers", id)}
	var half = db().relic_half(id) if db().relics.has(str(id).get_slice("+", 0)) else ""
	return {"id": id, "name": p["name"], "kind": "champion" if p.get("rarity", "") in ["epic", "legendary"] else "spell",
		"type": "power", "text": p["text"] + ("\n\nOn the champion card: " + db().items[half]["text"] if half != "" else ""), "subtitle": p.get("rarity", "common").capitalize() + (" relic" if db().relics.has(id) else (" %s power" % db().champions[p["champion"]]["name"].get_slice(",", 0) if p.has("champion") and db().champions.has(p["champion"]) and p.get("kind", "") != "star_power" else " power")),
		"art_file": ArtFolder.find("relics" if db().relics.has(id) else "powers", id)}

# The owner's short name when this power is another champion's star power in this run, else "".
func guest_star_of(id) -> String:
	var p = db().powers.get(str(id), {})
	if p.get("kind", "") != "star_power" or run() == null or run().run_champions().has(str(p.get("champion", ""))):
		return ""
	return str(db().champions.get(str(p.get("champion", "")), {}).get("name", "another champion")).get_slice(",", 0)

func power_face(id):
	var p = db().ability_source(id)
	var sets = RelicSets.describe(db(), id) if db().relics.has(RelicSets.RelicRanks.base_of(id)) else ""
	return "%s\n%s power\n\n%s%s" % [p["name"], p.get("rarity", "common").capitalize(), p["text"], ("\n\n" + sets) if sets != "" else ""]

# A tap on a reward choice: the first chooses it (the others dim, SELECT lights), a second tap on it takes it. The
# guided adventure takes it at once (its coach says "tap a reward").
func _press_reward(i):
	if run().state.has("guided") or i == reward_pick:
		_on_reward(i)
		return
	reward_pick = i
	ui.sfx("click")
	RewardFeel.mark_pick(_reward_faces, i)
	RewardFeel.mark_pick(last_support_panels, i)
	if is_instance_valid(reward_select):
		reward_select.disabled = false

func take_selected_reward():
	if reward_pick >= 0:
		_on_reward(reward_pick)

func _on_reward(i):
	if i >= 0:
		ui.sfx("reward")
	# the chosen reward lifts off the page and flies into your run (RewardFeel.take_away/fly_home)
	var picked = RewardFeel.take_away(ui, _reward_faces[i]) if i >= 0 and i < _reward_faces.size() else null
	run().choose_reward(i)
	ui.save_run()
	ui.show_run()
	if picked != null:
		RewardFeel.fly_home(ui, picked)

# An upgrade offer: one framed group per card with each upgraded version side by side; clicking a version takes it.
# Returns the first version's card (the reward reveal flips it).
const UPGRADE_CARD = Vector2(150, 210)
func _upgrade_offer(parent, option, i, on_pick = Callable(), card_size = UPGRADE_CARD, can = true, icon_side = 72, single_size = REWARD_CARD):
	var versions = AdventureRunScript.upgrade_versions(option)
	if versions.size() <= 1:
		var press = on_pick.bind(0) if on_pick.is_valid() else _on_reward.bind(i)
		return _item_offer(parent, versions[0], option["card"], press, card_size if on_pick.is_valid() else single_size, "playable" if can else "none", icon_side)
	if UITheme.upright and UITheme.phone_pages and not on_pick.is_valid():
		return _upgrade_rows(parent, option, versions, i, single_size)
	var panel = PanelContainer.new()
	panel.name = "UpgradeChoice"
	panel.add_theme_stylebox_override("panel", UITheme.glass())
	parent.add_child(panel)
	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)
	var title = ui._add_label(col, db().cards.get(option["card"], {}).get("name", "Card").to_upper(), 14)
	UITheme.heading(title, 14, UITheme.GOLD_BRIGHT, 2, 800)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.custom_minimum_size.x = card_size.x * 2   # a long card name wraps between words, not wider than its versions
	title.autowrap_mode = TextServer.AUTOWRAP_WORD
	if not UITheme.phone_pages:   # (on phones the page's prompt already says it: the versions get the height)
		var sub = ui._add_label(col, "Choose one version", 12, UITheme.DIM)
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	col.add_child(row)
	var first = null
	for v in range(versions.size()):
		var press = on_pick.bind(v) if on_pick.is_valid() else _on_upgrade.bind(i, v)
		var b = _item_offer(row, versions[v], option["card"], press, card_size, "playable" if can else "none", icon_side)
		b.name = "Version%d" % v
		if not can:
			b.dim = true
		if first == null:
			first = b
	return first

# Upright phones (UI pass 74): a card with two or more upgraded versions is one panel, the card on the left and a
# plate for each version beside it (two versions side by side under a name came out as stamp-sized cards between
# lines of words, and three such choices ran past a 16:9 phone's page). A tap on a plate takes that version.
const UPGRADE_ROW_CARD = Vector2(118, 165)
func _upgrade_rows(parent, option, versions, i, room_card):
	var panel = PanelContainer.new()
	panel.name = "UpgradeChoice"
	var sb = UITheme.glass()
	sb.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", sb)
	parent.add_child(panel)
	var row = HBoxContainer.new()
	row.name = "UpgradeRow"
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)
	var card_id = str(option["card"])
	var card_size = UPGRADE_ROW_CARD
	var info = ui._card_info(card_id)
	var cb = ui._card_widget(row, info, "none", card_size, false, func(): ui.open_card_zoom(info), CardView.card_info(db(), card_id))
	cb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var plates = VBoxContainer.new()
	plates.add_theme_constant_override("separation", 6)
	plates.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(plates)
	var room = UPGRADE_ROWS_W - card_size.x - 10.0 - 20.0
	for v in range(versions.size()):
		var item_id = str(versions[v])
		if not db().items.has(item_id):
			continue
		var it = db().items[item_id]
		var shown = db().with_item(card_id, item_id)
		shown = shown if shown != "" else card_id
		var detail = "%s (%s item)\n%s\n\nOn:\n%s" % [it["name"], it.get("rarity", "common"), it["text"], CardView.card_info(db(), shown)]
		var plate = _item_plate(plates, it, item_id, _on_upgrade.bind(i, v), detail, room, true)
		plate.name = "Version%d" % v
	return cb
const UPGRADE_ROWS_W = 540.0   # an upright upgrade panel's width

func _on_upgrade(i, v):
	ui.sfx("reward")
	run().choose_upgrade(i, v)
	ui.save_run()
	ui.show_run()

# The shop, healer, card removal, event and trader pages live in res://src/ui/stop_screens.gd (loaded on first use);
# these forward to it.
const STOP_SCREENS = "res://src/ui/stop_screens.gd"
var _stops = null
func _stops_part():
	if _stops == null:
		_stops = load(STOP_SCREENS).new(self)
	return _stops

func show_shop():
	return _stops_part().show_shop()

func ware_room(with_panel, bar = 0.0) -> Vector2:
	return _stops_part().ware_room(with_panel, bar)

func _fit_row(build: Callable, room, least_scale) -> Array:
	return _stops_part()._fit_row(build, room, least_scale)

func _settle_labels(node) -> float:
	return _stops_part()._settle_labels(node)

func _on_buy(i):
	return _stops_part()._on_buy(i)

func _on_remove(i):
	return _stops_part()._on_remove(i)

func _on_leave():
	return _stops_part()._on_leave()

func show_healer():
	return _stops_part().show_healer()

func show_removal():
	return _stops_part().show_removal()

func _on_purge(i):
	return _stops_part()._on_purge(i)

static func scene_id(n) -> String:
	return load("res://src/ui/stop_screens.gd").scene_id(n)

static func scene_file(id, fallback = "") -> String:
	return load("res://src/ui/stop_screens.gd").scene_file(id, fallback)

func _scene(main, title, text, kind, scene = "", backdrop = false):
	return _stops_part()._scene(main, title, text, kind, scene, backdrop)

func _on_heal():
	return _stops_part()._on_heal()

func show_event():
	return _stops_part().show_event()

func show_trader():
	return _stops_part().show_trader()

static func _cost_text(cost) -> String:
	return load("res://src/ui/stop_screens.gd")._cost_text(cost)

func _on_pick(i):
	return _stops_part()._on_pick(i)

static func change_sounds(before, after) -> Array:
	return load("res://src/ui/stop_screens.gd").change_sounds(before, after)

const ShopStallAwning = 24               # room at the top of the shop counter for its stall's awning
const WARE_CARD = Vector2(150, 210)      # a card or power for sale at full size
const WARE_VERSION = Vector2(120, 168)   # each card of an upgrade offer
const WARE_SCALE_MIN = 0.55
const WARE_PANEL_SCALE = 0.85            # wares smaller than this: the run panel makes room for them
const WARE_PAGE_REST = 305               # the shop page's height around the wares (title bar, titles, one row of
                                         # removal chips, Leave shop), without the screen's edge margins
var ware_scale = 1.0                     # the size the shop's wares were last drawn at (tests and tools read it)

class Coin extends Control:
	func _draw():
		var c = size / 2
		var r = min(size.x, size.y) / 2 - 1
		draw_circle(c, r, Color("#8a6420"))
		draw_circle(c, r * 0.8, Color("#e2b85a"))
		draw_arc(c, r * 0.55, 0, TAU, 16, Color("#8a6420"), 1.2, true)

# PoC's stop panel (2026-12-08): the scene fills the page behind, and the story sits in a tall panel down the right
# (its picture on top, the name, the words, then the choices), like the enemy panel of a battle stop. Returns the
# column the choices go in.
const SCENE_PANEL_W = 500
const PHONE_SCENE_PANEL_W = 540

# ---------- trader ----------
# A trader's services: each button pays and uses one; deck services pick a card first, trade_power a power.
var trader_pick = -1   # the service waiting for a card or power choice (-1 = none)

# ---------- end of run ----------
func show_end():
	var won = run().state["status"] == "won"
	# the run panel in its drawer on every layout (UI pass 18 sideways phones, pass 67 PC): the page is the results
	var parts = _layout("Victory!" if won else "Defeat", true)
	var main = parts[0]
	var st = run().state["stats"]
	var result = run().state.get("result", {})
	var champ = run().state.get("champion_id", "")
	var has_champ = champ != "" and db().champions.has(champ)
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main.add_child(scroll)
	var body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	scroll.add_child(body)
	# the hero: your champion's card and painting, the verdict and the XP bar filling up through any level-ups
	var hero_panel = PanelContainer.new()
	hero_panel.name = "ResultsHero"
	hero_panel.add_theme_stylebox_override("panel", UITheme.glass(won))
	body.add_child(hero_panel)
	if has_champ:
		var banner = ArtBanner.new()
		banner.name = "HeroBanner"
		if won:
			banner.tint = Color(0.10, 0.08, 0.06)   # the warm glass of a won run
		hero_panel.add_child(banner.setup(db().art_file(db().champions[champ]["card"])))
	var hero = HBoxContainer.new()
	var phone = UITheme.phone_pages
	hero.add_theme_constant_override("separation", 14 if phone else 22)
	hero_panel.add_child(hero)
	if has_champ:
		# Phone layout: a smaller card, so the name, level and XP line keep their width beside it.
		var card_size = Vector2(120, 169) if phone else Vector2(160, 225)
		var holder = Control.new()
		holder.custom_minimum_size = card_size + Vector2(4, 5)
		hero.add_child(holder)
		ui._card_widget(holder, ui._card_info(db().champions[champ]["card"]), "none", card_size, false, func(): pass, "")
	var info = VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 8)
	hero.add_child(info)
	UITheme.caption(ui._add_label(info, run().adventure()["name"].to_upper(), 13))
	UITheme.heading(ui._add_label(info, "VICTORY" if won else "DEFEAT", 40), 40 if not UITheme.upright else 32, UITheme.GOLD_BRIGHT if won else Color("#e07a7a"), 8 if not UITheme.upright else 4, 800)
	ui._add_label(info, "You completed the adventure!" if won else "Your adventure has ended.", 16, ui.PROMPT_COLOR)
	if has_champ and not result.is_empty():
		var xp = xp_bar_plan(int(result.get("xp", 0)), result.get("levels", []), ui.progression.level(champ), ui.progression.xp_progress(champ))
		var lrow = HBoxContainer.new()
		lrow.add_theme_constant_override("separation", 14)
		info.add_child(lrow)
		var lname = UITheme.heading(ui._add_label(lrow, "%s  -  LEVEL %d" % [db().champions[champ]["name"].to_upper(), xp["level"]], 20), 20, Color.WHITE, 2, 800)
		if UITheme.upright and phone:   # 600 wide: the name takes two lines beside the card
			lname.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lname.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var gained = ui._add_label(lrow, "+%d XP" % int(result.get("xp", 0)), 16, UITheme.GOLD_BRIGHT)
		gained.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		# PoC feel part 6: the bar fills through every level reached, with a LEVEL UP flash at each, and the XP counts up
		var now_xp = int(ui.progression.record(champ)["xp"])
		var totals = []
		for lvl in range(1, int(ui.progression.max_level(champ)) + 1):
			totals.append(int(ui.progression.total_xp_for_level(champ, lvl)))
		var segs = RewardFeel.xp_segments(now_xp - int(result.get("xp", 0)), now_xp, totals)
		var animate = info.is_inside_tree() and ui.effects_level() != "off"
		var bar = RewardFeel.XpFill.new()
		bar.count_label = gained
		bar.sound = ui.sfx
		if str(db().champions[champ].get("card", "")) != "":
			bar.level_sound = "champ_up:" + str(db().champions[champ]["card"])
		bar.setup(segs, int(result.get("xp", 0)), animate)
		if animate:
			gained.text = "+0 XP"
		info.add_child(bar)
		ui._add_label(info, xp["caption"], 12, UITheme.DIM)
		if not result.get("levels", []).is_empty():
			var chips = HFlowContainer.new()
			chips.name = "LevelRewards"
			chips.add_theme_constant_override("h_separation", 8)
			chips.add_theme_constant_override("v_separation", 6)
			info.add_child(chips)
			for lvl in result["levels"]:
				var texts = []
				for e in ui.progression.rewards_at(champ, int(lvl)):
					texts.append(e.get("text", ""))
				_result_chip(chips, "LEVEL %d" % int(lvl), ", ".join(PackedStringArray(texts)) if not texts.is_empty() else "Level up!", UITheme.GOLD_BRIGHT)
	# the run in numbers
	var stats_panel = _results_panel(body, "ResultsStats", "The run")
	var tiles = result_stats(st)
	# the recap: damage dealt over the run, best plays and the powers picked (src/progression/run_recap.gd)
	var tot = ui.RunRecap.totals(run().state)
	if tot["battles"] > 0:
		tiles += recap_stats(tot)
	# UI pass 67: the tiles share the panel's width in even rows (they were 138 px boxes from the left, the rest of the
	# row empty)
	var grid = GridContainer.new()
	grid.name = "ResultsStatGrid"
	grid.columns = stat_columns(tiles.size(), UITheme.upright and phone)
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	stats_panel.add_child(grid)
	for t in tiles:
		_stat_tile(grid, t[0], t[1])
	# Rewards: currencies, relics, the cache, legend, quests, worlds and modes. They come before the best plays and
	# the powers picked: after a long run that list fills more than a page, and what the run paid was far below
	# it (Thomas, 0.37: "there have been times where I can not see details such as rewards").
	var lines = result_lines(result, run().state, won)
	var relics = run().state.get("relics_found", []).filter(func(r): return db().relics.has(r))
	if not lines.is_empty() or not relics.is_empty():
		var rewards = _results_panel(body, "ResultsRewards", "Rewards")
		var flow = _results_flow(rewards)
		for rid in relics:
			_result_chip(flow, "RELIC", "%s - %s" % [db().relics[rid]["name"], db().relics[rid]["text"]], Color("#d8a8ff"))
		for l in lines:
			_result_chip(flow, l[0], l[1], l[2])
	var best = ui.RunRecap.highlights(run().state, db())
	if not best.is_empty():
		var hp = _results_panel(body, "ResultsHighlights", "Best plays")
		var hflow = _results_flow(hp)
		for h in best:
			_result_chip(hflow, h["title"], h["text"], UITheme.GOLD_BRIGHT)
	var picked = ui.RunRecap.powers_picked(run().state, db())
	if not picked.is_empty():
		var pp = _results_panel(body, "ResultsPowers", "Powers picked (%d)" % picked.size())
		var pflow = _results_flow(pp)
		for pw in picked:
			var chip_tag = pw["rarity"].to_upper() if pw["rarity"] != "" else "POWER"
			_result_chip(pflow, chip_tag, "%s - %s" % [pw["name"], pw["text"]] if pw["text"] != "" else pw["name"], RECAP_RARITY.get(pw["rarity"], Color("#9fc6ff")))
	var foot = HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_END
	page_footer().add_child(foot)
	foot.add_theme_constant_override("separation", 12)
	if drawer_mode and drawer_in_footer():
		var tog = drawer_toggle(foot, false)   # a plain button beside the end buttons: Start a new adventure stays the gold one
		tog.custom_minimum_size.y = 46
	# Starting a new adventure goes to the adventure list (Thomas, 2026-12-06: it used to end at the main menu);
	# Play again opens the setup page of this adventure and champion, where relics and stars can change first.
	var home = ui._add_button(foot, "Main menu", ui.end_run)
	home.name = "EndRunMenu"
	home.custom_minimum_size = Vector2(170, 46)
	if not ui.play_again_plan().is_empty():
		var same = ui._add_button(foot, "Play again", ui.end_run_play_again)
		same.name = "EndRunPlayAgain"
		same.custom_minimum_size = Vector2(190, 46)
		same.tooltip_text = "The same adventure with the same champion: change relics and stars first, then set out"
	var again = UITheme.primary(ui._add_button(foot, "Start a new adventure", ui.end_run_to_adventures))
	again.name = "EndRunAdventures"
	again.custom_minimum_size = Vector2(280, 46)
	if UITheme.upright and UITheme.phone_pages:   # 600 wide: the three share the row
		for b in foot.get_children():
			b.custom_minimum_size.x = 0
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		again.text = "New adventure"
		foot.add_theme_constant_override("separation", 6)
	ui.render_count += 1

# ---------- results screen helpers ----------
# Where the XP bar starts and ends (0..1 of the current level) and its caption. When the run levelled the champion
# up, the bar fills from empty to the new level's progress; otherwise from before the run's XP to now.
static func xp_bar_plan(gained, levels, level_now, progress) -> Dictionary:
	var into = int(progress[0])
	var needed = int(progress[1])
	if needed <= 0:
		return {"level": level_now, "from": 1.0, "to": 1.0, "caption": "Max level"}
	var to = clamp(float(into) / needed, 0.0, 1.0)
	var from = 0.0 if not levels.is_empty() else clamp(float(into - gained) / needed, 0.0, 1.0)
	var caption = "%d / %d XP to level %d" % [into, needed, level_now + 1]
	if not levels.is_empty():
		caption = "Reached level %d!   " % int(levels[-1]) + caption
	return {"level": level_now, "from": from, "to": to, "caption": caption}

# Colours of the power rarities on the results screen.
const RECAP_RARITY = {"common": Color("#b8c4d8"), "rare": Color("#6fb6ff"), "epic": Color("#d08cff"), "legendary": Color("#ffc65a")}

# Columns of the results page's stat tiles (UI pass 67): one row of up to six, two even rows past that; upright
# (600 wide) three a row.
static func stat_columns(n: int, upright: bool) -> int:
	if upright:
		return min(3, max(n, 1))
	return max(n, 1) if n <= 6 else int(ceil(n / 2.0))

# The rows of reward, best-play and power chips on the results page (UI pass 67): upright one chip a row across the
# page; wider, a flow whose chips stretch to fill each line, so no row ends in a ragged gap.
func _results_flow(parent) -> Container:
	var flow
	if UITheme.upright and UITheme.phone_pages:
		flow = VBoxContainer.new()
		flow.add_theme_constant_override("separation", 6)
	else:
		flow = HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 8)
		flow.add_theme_constant_override("v_separation", 8)
	flow.name = "ResultsFlow"
	parent.add_child(flow)
	return flow

# [[number text, caption]] for the recap tiles (run_recap.totals).
static func recap_stats(tot) -> Array:
	return [[str(int(tot.get("dealt", 0))), "Nexus damage dealt"], [str(int(tot.get("best_hit", 0))), "Biggest hit"],
		[str(int(tot.get("cards", 0))), "Cards played"], [str(int(tot.get("kills", 0))), "Enemies destroyed"]]

# [[number text, caption]] for the run's stat tiles.
static func result_stats(st) -> Array:
	return [[str(int(st.get("wins", 0))), "Battles won"], [str(int(st.get("gold_earned", 0))), "Gold earned"],
		[str(int(st.get("cards_added", 0))), "Cards added"], [str(int(st.get("cards_removed", 0))), "Cards removed"],
		[str(int(st.get("powers_gained", 0))), "Powers gained"], [str(int(st.get("damage_taken", 0))), "Nexus damage taken"]]

# [[tag, text, colour]] for every reward line of a finished run (relics found are shown apart).
# "The Starfall and Moonward Isles" for a list of champion ids (their regions, most first, at most three).
func _regions_of(champs: Array) -> String:
	var count = {}
	for id in champs:
		var r = str(db().champions.get(id, {}).get("region", ""))
		if r != "":
			count[r] = int(count.get(r, 0)) + 1
	var regions = count.keys()
	regions.sort_custom(func(a, b): return count[a] > count[b])
	if regions.size() > 3:
		return "%s and more" % ", ".join(PackedStringArray(regions.slice(0, 3)))
	return " and ".join(PackedStringArray(regions)) if not regions.is_empty() else "new lands"

func result_lines(result, state, won) -> Array:
	var out = []
	if not result.get("currencies", {}).is_empty():
		out.append(["REWARDS", _bundle_text(result["currencies"]), UITheme.GOLD_BRIGHT])
	if not result.get("converted", {}).is_empty():
		out.append(["CONVERTED", "Duplicates and spare progress: " + _bundle_text(result["converted"]), UITheme.DIM])
	if not result.get("treasury", []).is_empty():
		var names = result["treasury"].map(func(id): return db().cards.get(id, {}).get("name", id))
		out.append(["TREASURE VAULT", "New treasure won for good: %s. Choose it on a champion's Relics tab to carry it into an adventure." % ", ".join(PackedStringArray(names)), UITheme.GOLD_BRIGHT])
	if not result.get("treasure_levels", []).is_empty():
		var names = result["treasure_levels"].map(func(id): return db().cards.get(id, {}).get("name", id))
		out.append(["TREASURE LEVELS", "Won again, so it gained a free level: %s." % ", ".join(PackedStringArray(names)), UITheme.GOLD_BRIGHT])
	var opened = result.get("unlocked", {})   # champions and adventures this run opened (Progression.apply_run)
	if typeof(opened) == TYPE_DICTIONARY and not opened.is_empty():
		var names = []
		var champs = opened.get("champions", [])
		if champs.size() > 4:   # a ladder step: "10 champions of The Starfall"
			names.append("%d champions of %s" % [champs.size(), _regions_of(champs)])
		else:
			for id in champs:
				names.append(db().champions.get(id, {}).get("name", id))
		var advs = opened.get("adventures", [])
		if advs.size() == 1:
			names.append("the adventure " + str(db().adventures.get(advs[0], {}).get("name", advs[0])))
		elif advs.size() > 1:
			names.append(adventure_group(advs))
		out.append(["UNLOCKED", "New: %s." % ", ".join(PackedStringArray(names)), UITheme.GOLD_BRIGHT])
	for f in result.get("features", []):   # a road feature this win opened for a new player (src/progression/intro_features.gd)
		var info = IntroFeatures.FEATURES.get(str(f), {})
		if not info.is_empty():
			out.append(["NEW ON THE ROAD", "%s: %s." % [info["name"], info["text"]], UITheme.GOLD_BRIGHT])
	var next = result.get("next_unlock", {})
	if typeof(next) == TYPE_DICTIONARY and not next.is_empty():
		var parts = []
		var champs = next.get("champions", [])
		if not champs.is_empty():
			parts.append(("%d champions of %s" % [champs.size(), _regions_of(champs)]) if champs.size() > 2 else ", ".join(PackedStringArray(champs.map(func(id): return db().champions.get(id, {}).get("name", id)))))
		var next_advs = next.get("adventures", [])
		if next_advs.size() == 1:
			parts.append(str(db().adventures.get(next_advs[0], {}).get("name", next_advs[0])))
		elif next_advs.size() > 1:
			parts.append(adventure_group(next_advs))
		if not parts.is_empty():
			out.append(["NEXT", "Win %d more adventure%s to unlock %s." % [int(next["wins"]), "" if int(next["wins"]) == 1 else "s", " and ".join(PackedStringArray(parts))], UITheme.GOLD])
	if not result.get("first_win", {}).is_empty():
		out.append(["FIRST VICTORY", "First victory here with this champion: " + _bundle_text(result["first_win"]), UITheme.GOLD_BRIGHT])
	if not result.get("ascent", {}).is_empty():   # the Ascent (src/adventure/ascent.gd)
		var aline = Ascent.result_text(db(), result["ascent"])
		if not result["ascent"].get("rewards", {}).is_empty():
			aline += " First-clear reward: %s." % _bundle_text(result["ascent"]["rewards"])
		out.append(["ASCENT", aline, UITheme.GOLD_BRIGHT])
	if not result.get("records", {}).is_empty():   # run records (src/progression/run_records.gd)
		var rline = RunRecords.result_text(result["records"])
		if not result["records"].get("rewards", {}).is_empty():
			rline += ". New feat reward: %s" % _bundle_text(result["records"]["rewards"])
		if rline != "":
			out.append(["RECORDS", rline + ".", UITheme.GOLD_BRIGHT])
	if not result.get("reward_slot", {}).is_empty():
		var rs = result["reward_slot"]
		out.append(["REWARD SLOT", "Reward %d of %d for this adventure: %s" % [int(rs["slot"]), int(rs["count"]), _bundle_text(rs.get("rewards", {}))], UITheme.GOLD_BRIGHT])
	if not result.get("journey", {}).is_empty():
		var j = result["journey"]
		var got = _bundle_text(j.get("currencies", {}))
		if j.has("relic") and db().relics.has(j["relic"]):
			got += (", " if got != "" else "") + "the relic " + db().relics[j["relic"]]["name"]
		var jline = "Leg complete: %s. %s" % [j.get("leg", ""), j.get("outro", "")]
		if got != "":
			jline += " Reward: %s." % got
		out.append(["JOURNEY", jline.strip_edges(), UITheme.GOLD_BRIGHT])
	var w = state.get("world", {})
	if typeof(w) == TYPE_DICTIONARY and not w.is_empty():
		out.append(["WORLD", "%s: %d of %d chapters finished" % [w.get("name", "World"), int(w["chapter"]) + (1 if won else 0), w["chapters"].size()], UITheme.GOLD_BRIGHT])
	var vault = result.get("vault", {})
	if int(vault.get("points", 0)) > 0:
		var vline = "+%d embers" % int(vault["points"])
		if not vault.get("tiers", []).is_empty():
			vline += ", tier %d reached!" % int(vault["tiers"][-1])
		elif ui.has_method("vault"):   # how far to the next tier (UI pass 56: ties the run to the cache page)
			var v = ui.vault()
			if v.to_next() > 0:
				vline += ", %d more to tier %d" % [v.to_next(), v.tier() + 1]
		out.append(["WEEKLY CACHE", vline, UITheme.GOLD])
	var mode = result.get("mode", {})
	if not mode.is_empty():
		var mline = "Floor reached: %d" % int(mode.get("floor", 1)) if state.get("mode", "") == "endless" else "Battles won: %d" % int(mode.get("battles", 0))
		if mode.get("new_best", false):
			mline += ". New best!"
		out.append(["MODE", mline, UITheme.GOLD_BRIGHT])
		if mode.has("score"):
			var sline = "%d points" % int(mode["score"])
			if int(mode.get("rank", 0)) > 0:
				sline += ", #%d on your high-score table%s" % [int(mode["rank"]), "!" if int(mode["rank"]) == 1 else ""]
			out.append(["SCORE", sline, UITheme.GOLD_BRIGHT])
	if int(result.get("curse_bonus", 0)) > 0:
		out.append(["CURSES", "Heat %d: +%d%% XP and rewards" % [int(state.get("heat", 0)), int(result["curse_bonus"])], Color("#e07a7a")])
	if not state.get("secret_bosses", []).is_empty():
		var sb = []
		for id in state["secret_bosses"]:
			var nd = run().node(id) if run() != null else null
			sb.append(str(nd.get("name", id)) if nd != null else str(id))
		out.append(["SECRET", "Secret boss defeated: " + ", ".join(PackedStringArray(sb)), Color(0.78, 0.6, 1.0)])
	var partner = result.get("partner", {})
	if db().champions.has(partner.get("champion", "")):
		var pline = "%s earned %d XP as your partner" % [db().champions[partner["champion"]]["name"], int(partner.get("xp", 0))]
		if not partner.get("levels", []).is_empty():
			pline += " and reached level %d" % int(partner["levels"][-1])
		out.append(["DUO", pline + ".", UITheme.GOLD])
	if int(result.get("legend_xp", 0)) > 0:
		var legend_line = "+%d Legend XP" % int(result["legend_xp"])
		if not result.get("legend_levels", []).is_empty():
			legend_line += ", Legend level %d!" % int(result["legend_levels"][-1])
		out.append(["LEGEND", legend_line, ui.PROMPT_COLOR])
	for qid in result.get("quests_done", []):
		if ui.goals != null and ui.goals.has_quest(qid):
			var kind = "ACHIEVEMENT" if ui.goals.quest(qid).get("period", "") == "achievement" else "QUEST"
			out.append([kind, "%s complete (claim it on the Quests screen)" % ui.goals.quest(qid)["name"], UITheme.GOLD_BRIGHT])
	for near in result.get("quests_near", []):   # goals one more run may finish (Goals.near_done)
		if ui.goals != null and ui.goals.has_quest(near[0]):
			out.append(["ALMOST", "%s: %d / %d" % [ui.goals.quest(near[0])["name"], int(near[1]), int(near[2])], UITheme.GOLD])
	return out

func _results_panel(parent, panel_name, title):
	var panel = PanelContainer.new()
	panel.name = panel_name
	panel.add_theme_stylebox_override("panel", UITheme.glass())
	parent.add_child(panel)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	v.add_child(UITheme.SectionTitle.new(title))
	return v

# The icon beside each results number (captions of result_stats and recap_stats).
const STAT_ICONS = {"Battles won": "sword", "Gold earned": "coin", "Cards added": "card", "Cards removed": "card",
	"Powers gained": "power", "Nexus damage taken": "heart", "Nexus damage dealt": "spark", "Biggest hit": "sword",
	"Cards played": "spell", "Enemies destroyed": "unit"}

func _stat_tile(parent, number, caption):
	var tile = PanelContainer.new()
	tile.name = "StatTile_" + caption.replace(" ", "_")
	tile.add_theme_stylebox_override("panel", UITheme.glass(false, 8))
	tile.custom_minimum_size = Vector2(138 if not (UITheme.upright and UITheme.phone_pages) else 0, 0)
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL   # tiles share their row (UI pass 67)
	parent.add_child(tile)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", -2)
	tile.add_child(v)
	# UI pass 67: each number wears its icon (a sword for battles, a coin for gold ...), bigger on PC
	var big = not UITheme.phone_pages
	var line = HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_theme_constant_override("separation", 8)
	v.add_child(line)
	if STAT_ICONS.has(caption):
		line.add_child(StatIcon.make(STAT_ICONS[caption], 24 if big else 18))
	var n = ui._add_label(line, number, 36 if big else 30)
	UITheme.heading(n, 36 if big else 30, Color.WHITE, 1, 800)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var c = ui._add_label(v, caption, 13 if big else 12, UITheme.DIM)
	c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _result_chip(parent, tag, text, colour):
	var chip = PanelContainer.new()
	chip.name = "ResultChip"
	chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL   # fills its line of the results flow (UI pass 67)
	var sb = UITheme.glass(false, 14)
	sb.border_color = Color(colour, 0.6)
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	chip.add_theme_stylebox_override("panel", sb)
	parent.add_child(chip)
	var h = HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	chip.add_child(h)
	var t = ui._add_label(h, tag, 11)
	UITheme.heading(t, 11, colour, 2, 800)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var l = ui._add_label(h, text, 13)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var upright = UITheme.upright and UITheme.phone_pages
	if text.length() > (70 if not upright else 40):
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 380 if not upright else 240   # fits the results hero at the 1280 layout (upright: 600)
	else:
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
	return chip
