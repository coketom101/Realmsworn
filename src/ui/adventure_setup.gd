extends RefCounted
# Adventure setup ("ready" screen, Thomas 2026-12-06): after picking a champion for an adventure or a mode, this page
# lets the player change the champion's relics, constellation variant and stars, Mark and Journey leg before setting
# out, without going to the Champions section. It reuses the champion page's parts from menu_screens.gd (relic slots
# and picture picker, Marks, Gameplan); their buttons rebuild whichever page is showing (menus.refresh_champion).
# Champion first (Thomas, 2026-12-06: "choose the champion first, then the choice to do their journey or choose an
# adventure from the list"): the BY CHAMPION tab of the adventure list (where Play goes) and the Champions page open
# this page with the champion's next Journey leg chosen. CHOOSE ADVENTURE (Thomas, 2026-12-06: "after done edit my
# champion") opens the paged picture picker (src/ui/adventure_picker.gd): the Journey's legs with their regional
# paintings, then every adventure the champion can take.
# The EMBARK button sits under the page, outside every scroll list, so it stays on screen on phones.
# One screen (Thomas, 2026-12-08: "we click adventure we can choose the champion and adventure, change all the details
# we want"): Adventure on the home menu opens this page straight away (open_home) on the champion played last. Its
# tabs choose the champion (Champion) and the Journey leg or adventure (Adventure) in place, and set everything else
# a run takes: relics and treasure, stars, Mark, the champion's own looks (card back, board, Nexus, pet; Looks),
# the deck, and curses and a duo partner (Options). The paged picture choice is still one tap away.
const PowerDials = preload("res://src/engine/power_dials.gd")
const Prestige = preload("res://src/progression/prestige.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")
const MenuFx = preload("res://src/ui/menu_fx.gd")
const Journeys = preload("res://src/progression/journeys.gd")
const StatIcon = preload("res://src/ui/stat_icon.gd")
const LazyList = preload("res://src/ui/lazy_list.gd")
const ChampionPortrait = preload("res://src/ui/champion_portrait.gd")
const Favourites = preload("res://src/progression/favourites.gd")

# PoC (2026-12-08, Thomas: "tabs in tabs in tabs"): this page holds only what an adventure needs. Stars, Marks,
# looks, the starting deck and the plan live on the champion page (its row "Champion page" opens it).
const TABS = [["champion", "Champion"], ["adventure", "Adventure"], ["relics", "Relics"], ["options", "Options"]]
const SideNav = preload("res://src/ui/side_nav.gd")
const Cosmetics = preload("res://src/progression/cosmetics.gd")
const ArtTile = preload("res://src/ui/art_tile.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")
const RegionIcon = preload("res://src/ui/region_icon.gd")
const LengthChoice = preload("res://src/ui/length_choice.gd")
const TeamUI = preload("res://src/ui/team_ui.gd")
const RunExtras = preload("res://src/adventure/run_extras.gd")
const Ascent = preload("res://src/adventure/ascent.gd")
const AdventurePicker = preload("res://src/ui/adventure_picker.gd")
const LocalScreen = preload("res://src/ui/local_screen.gd")
const DeckBanner = preload("res://src/ui/deck_banner.gd")
const TestBenchTab = preload("res://src/ui/test_bench_tab.gd")
const TestBench = preload("res://src/progression/test_bench.gd")

var menus
var ui
# What the run will be: {adventure, mode, champion, second, curses, journey (leg index or -1), from ("champions" or
# "journeys" or "champion_page": where Back goes)}. JSON-safe, kept while the player moves between this page and the constellation.
var plan = {}
var tab = "relics"
var body_scroll = null   # the tab body's scroll list (tests read it)
var picker = null        # AdventurePicker (the paged adventure choice)
var bench = null         # TestBenchTab (the TEST tab, testing profile only)

func _init(menu_screens):
	menus = menu_screens
	ui = menus.ui

func db():
	return ui.db

func prog():
	return ui.progression

# Opens the page for a champion. `mode` is a mode id ("" for a normal adventure); `second` a partner champion.
# For a normal adventure that is the champion's next open Journey leg, the run counts as that leg.
func open(adventure_id, mode_id, champ, second = "", curses = [], from = "champions", start_tab = ""):
	plan = {"adventure": adventure_id, "mode": mode_id, "champion": champ, "second": second,
		"curses": curses.duplicate(), "journey": -1, "from": from}
	if mode_id == "" and adventure_id != "":
		plan["journey"] = leg_for_adventure(champ, adventure_id)
	tab = start_tab if start_tab != "" and start_tab != "adventure" else "relics"
	menus.relic_pick_slot = -1
	_sting(champ)
	show()
	if start_tab == "adventure":
		open_picker()

# Sets out at once with this plan (2.6 playtest, Thomas: choosing an adventure, a mode's champion or Play again goes
# straight into the run, never to this page first). Only when the run can't start does the page open, with why.
func set_out(adventure_id, mode_id, champ, second = "", curses = [], from = "champions"):
	plan = {"adventure": adventure_id, "mode": mode_id, "champion": champ, "second": second,
		"curses": curses.duplicate(), "journey": -1, "from": from}
	if mode_id == "" and adventure_id != "":
		plan["journey"] = leg_for_adventure(champ, adventure_id)
	var why = why_not_embark()
	if why != "":
		ui.message = why
		open(adventure_id, mode_id, champ, second, curses, from)
		return
	embark()

# Adventure on the home menu: the one-screen page on the champion played last (else the first you can play), with
# its next Journey leg chosen and the Champion tab open, so the champion and the adventure are both picked here.
func open_home():
	var champ = last_champion()
	if champ == "":
		menus.show_champion_first()   # the world map asks for a champion first
		return
	open_champion(champ, "home", "champion")

func last_champion() -> String:
	var last = str(ui.profile.get("last_champion", "")) if ui.profile != null else ""
	if db().champions.has(last) and prog().why_locked(last) == "":
		return last
	if db().champions.has(menus.selected_champion) and prog().why_locked(menus.selected_champion) == "":
		return menus.selected_champion
	var ids = db().champions.keys()
	ids.sort_custom(func(a, b): return str(db().champions[a]["name"]) < str(db().champions[b]["name"]))
	for id in ids:
		if prog().why_locked(id) == "":
			return id
	return ""

# Champion first: the page opens on the champion's relics with its next open Journey leg chosen, if it has one
# (otherwise nothing is chosen yet); CHOOSE ADVENTURE shows every choice in pictures. `from` is where Back goes: "journeys" (the BY CHAMPION list) or
# "champion_page" (the Champions section).
func open_champion(champ, from = "journeys", start_tab = "relics"):
	var next = next_leg(champ)
	plan = {"adventure": str(next.get("adventure", "")), "mode": "", "champion": champ, "second": "",
		"curses": menus.chosen_curses.duplicate(), "journey": int(next.get("index", -1)), "from": from}
	tab = start_tab
	menus.relic_pick_slot = -1
	_sting(champ)
	show()

# The champion's signature sting as its page opens (SoundMap: every champion has its own).
func _sting(champ):
	var card = str(db().champions.get(champ, {}).get("card", ""))
	if card != "":
		ui.sfx("champ:" + card)

# The champion's open legs (not done, not locked): the first is the one to play next.
func open_legs(champ) -> Array:
	return Journeys.new(db(), prog()).legs(champ).filter(func(l): return not l["done"] and l["why"] == "")

func next_leg(champ) -> Dictionary:
	var legs = open_legs(champ)
	return legs[0] if not legs.is_empty() else {}

func leg_for_adventure(champ, adventure_id) -> int:
	for l in open_legs(champ):
		if l["adventure"] == adventure_id:
			return int(l["index"])
	return -1

func champion():
	return str(plan.get("champion", ""))

# The page's title: the adventure or mode it sets out on.
func title() -> String:
	if plan.get("mode", "") != "":
		return str(db().modes.get(plan["mode"], {}).get("name", "Adventure"))
	if db().adventures.has(plan.get("adventure", "")):
		return str(db().adventures[plan["adventure"]]["name"])
	return "Champion Journey"

# Why the run can't start from here ("" when it can).
func why_not_embark() -> String:
	if not db().champions.has(champion()):
		return "Choose a champion."
	if prog().why_locked(champion()) != "":
		return prog().why_locked(champion())
	var second = str(plan.get("second", ""))
	if second != "" and (not db().champions.has(second) or prog().why_locked(second) != ""):
		return prog().why_locked(second) if db().champions.has(second) else "Choose a partner champion."
	if plan.get("mode", "") == "" and not db().adventures.has(plan.get("adventure", "")):
		return "Choose a Journey leg or an adventure (CHOOSE ADVENTURE)."
	return ""

func show():
	var id = champion()
	if not db().champions.has(id):
		menus.show_adventures()
		return
	if not tabs_for().any(func(t): return t[0] == tab):
		tab = "relics"   # e.g. the Test tab after leaving the testing profile
	var keep = body_scroll.scroll_vertical if ui.screen == "adventure_setup" and is_instance_valid(body_scroll) else 0
	ui.screen = "adventure_setup"
	menus.selected_champion = id
	var page = menus._header(title() + ("  -  TESTING" if testing() else "  -  Get ready"), true, back)
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# astralab's Play local layout (Realmsworn 2.0): a centred column with two panels side by side (the champion
	# and the adventure on the left, its relics/stars/Mark on the right) and the START bar under them.
	var col = menus.centred_column(page, 1240.0)
	col.custom_minimum_size.x = clamp(ui._content_w() - 20.0, 600.0, 1240.0)   # as wide as Play local's column
	col.add_theme_constant_override("separation", 12)
	# upright (600 wide): one column; the sections strip (Champion, Adventure, Relics, Options) holds what the
	# left panel shows, so that panel is left out
	var upright = menus.upright_pages()
	if upright:
		# the page's whole width (UI pass 11: sized to its content it was a 300 px strip down the middle, and the
		# champion list a single column of portraits)
		col.custom_minimum_size.x = max(0.0, menus.page_w() - 24.0)
	var cols = HBoxContainer.new()
	cols.name = "SetupColumns"
	cols.add_theme_constant_override("separation", 14)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(cols)
	if not upright:
		_champion_column(cols, id)
	var right_panel = PanelContainer.new()
	right_panel.name = "SetupLoadout"
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(right_panel)
	var right = VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	right_panel.add_child(right)
	# a section list down the left of the panel, like the champion page and the hubs (PoC), instead of a tab strip
	var split = HBoxContainer.new() if not upright else VBoxContainer.new()
	split.name = "SetupSplit"
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 10)
	right.add_child(split)
	var entries = []
	for t in tabs_for():
		entries.append({"id": t[0], "title": t[1], "call": set_tab.bind(t[0]), "name": "SetupTab_" + t[0]})
	var nav = SideNav.build(ui, split, entries, tab)
	nav["nav"].name = "SetupTabs"
	nav["nav"].custom_minimum_size.x = (196.0 if UITheme.phone_pages else 190.0) if not upright else 0.0
	var page_b = SideNav.row(ui, nav["foot"], "Champion page", false, open_champion_page)
	page_b.name = "SetupChampionPage"
	page_b.tooltip_text = "Stars, Marks, looks, the starting deck and how this champion plays"
	right = VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(right)
	var scroll = ScrollContainer.new()
	scroll.name = "SetupBody"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	var body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 8)
	scroll.add_child(body)
	body_scroll = scroll
	menus.detail_scroll = scroll   # the relic picker scrolls itself into view in this list
	match tab:
		"champion":
			_champion_tab(body, id)
		"adventure":
			_adventure_tab(body, id)
		"options":
			_options_tab(body)
		"test":
			if bench == null:
				bench = TestBenchTab.new(self)
			bench.draw(body, id)
		_:
			menus._relic_tab(body, id)
	_footer(col)
	menus._restore_scroll(scroll, keep)
	ui.render_count += 1
	ui.page_tours().on_page("adventure_setup")   # the page tour's box (new players get it once by themselves)

# A mode builds its own map, so a mode's setup has no Adventure tab.
# A mode builds its own map and may offer only some champions (chosen on its own list), so a mode's setup has no
# Champion or Adventure tab.
func tabs_for() -> Array:
	var out = TABS
	if plan.get("mode", "") != "":
		out = TABS.filter(func(t): return t[0] != "adventure" and t[0] != "champion")
	if testing():
		out = [["test", "Test"]] + out   # the testing profile's champion test bench comes first
	return out

# ---------- the testing profile (the sandbox profile: a separate save with everything unlocked) ----------
func testing() -> bool:
	return TestBench.active(ui.profile)

# Switches to the testing profile and opens this champion's TEST tab (Options > Testing).
func enter_testing():
	_switch_profile("sandbox", "test")
	ui.message = "Testing profile: everything is unlocked and nothing here changes your real save."

func leave_testing():
	_switch_profile("default", "relics")
	ui.message = "Back on your own profile."

func _switch_profile(name, start_tab):
	var champ = champion()
	var keep = plan.duplicate(true)
	ui.use_profile(name)
	if not db().champions.has(champ) or prog().why_locked(champ) != "":
		open_home()
		return
	plan = keep
	plan["prestige"] = 0
	plan["journey"] = leg_for_adventure(champ, str(plan.get("adventure", ""))) if plan.get("mode", "") == "" else -1
	if plan.get("mode", "") == "" and db().adventures.has(str(plan.get("adventure", ""))) and prog().why_adventure_locked(plan["adventure"]) != "":
		var next = next_leg(champ)
		plan["adventure"] = str(next.get("adventure", ""))
		plan["journey"] = int(next.get("index", -1))
	tab = start_tab
	menus.relic_pick_slot = -1
	show()

# The champion page (stars, Marks, looks, deck, plan); its Back comes back here.
func open_champion_page():
	menus.champion_back = show
	menus.champion_tab = "showroom"
	menus.show_champions(champion())

func set_tab(t):
	if t == "adventure":
		plan["seen_choice"] = true
	if t != tab:
		menus.relic_pick_slot = -1
		if is_instance_valid(body_scroll):
			body_scroll.scroll_vertical = 0
	tab = t
	show()

func back():
	if plan.get("from", "") == "world_map":
		menus.world_map().show()
	elif plan.get("from", "") == "home":
		menus.show_menu()
	elif plan.get("from", "") == "journeys":
		menus.show_champion_first()
	elif plan.get("from", "") == "champion_page":
		menus.show_champions(champion())
	elif plan.get("second", "") != "":
		menus.show_adventure_champions(plan.get("adventure", ""), plan.get("mode", ""), champion())
	else:
		menus.show_adventure_champions(plan.get("adventure", ""), plan.get("mode", ""))

# The left panel (astralab's PLAYER panel): CHAMPION with its banner, level, stars and what it brings to every
# adventure, then ADVENTURE with the chosen Journey leg's or adventure's picture (tap it to choose another). Its own
# scroll list, so a short phone screen never pushes the EMBARK button off.
const LEFT_W = 400.0
const BANNER_H = 132.0
func _champion_column(cols, id):
	var c = db().champions[id]
	var scroll = ScrollContainer.new()
	scroll.name = "SetupChampion"
	scroll.custom_minimum_size.x = min(LEFT_W, max(300.0, ui._content_w() * 0.32))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cols.add_child(scroll)
	var panel = PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(panel)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	_panel_head(v, "CHAMPION", "Ready", true)
	var banner = _banner(v, [db().art_file(c["card"])], [str(c.get("region", ""))], str(c["name"]).to_upper(), "")
	banner.name = "SetupChampionBanner"
	banner.set_meta("zoom_card", c["card"])
	banner.tooltip_text = str(c["name"])
	banner.pressed.connect(func(): ui.open_card_zoom(ui._card_info(c["card"])) if plan.get("mode", "") != "" else set_tab("champion"))
	var lrow = HBoxContainer.new()
	lrow.add_theme_constant_override("separation", 10)
	v.add_child(lrow)
	UITheme.heading(ui._add_label(lrow, "LEVEL %d" % prog().level(id), 14), 14, Color.WHITE, 2, 800)
	var badge = menus.prestige_badge(id, 26.0)
	if badge != null:
		lrow.add_child(badge)
	lrow.add_child(menus.get_script().StarRow.for_champion(prog(), id))
	if plan.get("second", "") != "" and db().champions.has(plan["second"]):
		var duo = ui._add_label(v, "WITH " + str(db().champions[plan["second"]]["name"]).to_upper(), 12)
		UITheme.heading(duo, 12, UITheme.GOLD_BRIGHT, 1, 700)
		duo.name = "SetupPartner"
	menus._bonus_chips(v, id, prog().start_bonuses(id))
	var relics = prog().equipped_relics(id)
	var rl = ui._add_label(v, "Relics: %d equipped" % relics.size(), 12, UITheme.DIM)
	rl.name = "SetupRelicCount"
	var change = ui._add_button(v, "Change champion", back if plan.get("mode", "") != "" else set_tab.bind("champion"))
	change.name = "SetupChangeChampion"
	# the adventure half
	var where = _adventure_line()
	_panel_head(v, "ADVENTURE", "Ready" if where["ready"] else "Choose one", where["ready"])
	var adv_banner = _banner(v, [where["picture"]] if where["picture"] != "" else [], [], where["title"], where["sub"])
	adv_banner.name = "SetupAdventureBanner"
	if plan.get("mode", "") == "":
		adv_banner.pressed.connect(set_tab.bind("adventure"))
		adv_banner.tooltip_text = "Choose a Journey leg or any adventure"
	else:
		adv_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE

# What the ADVENTURE half shows: the Journey leg, the adventure or the mode, with its picture.
func _adventure_line() -> Dictionary:
	var champ = champion()
	if plan.get("mode", "") != "":
		var m = db().modes.get(plan["mode"], {})
		return {"title": str(m.get("name", plan["mode"])).to_upper(), "sub": "Its own map", "picture": "", "ready": true}
	var pic = AdventurePicker.new(self).backdrop_picture()
	var leg = int(plan.get("journey", -1))
	if leg >= 0:
		var l = Journeys.new(db(), prog()).leg(champ, leg)
		if not l.is_empty():
			return {"title": str(l["name"]).to_upper(), "picture": pic, "ready": true,
				"sub": "Journey leg %d  -  %s" % [leg + 1, db().adventures.get(l["adventure"], {}).get("name", "?")]}
	var aid = str(plan.get("adventure", ""))
	if db().adventures.has(aid):
		var adv = db().adventures[aid]
		var diff = int(adv.get("difficulty", 1))
		return {"title": str(adv["name"]).to_upper(), "picture": pic, "ready": true,
			"sub": ("Nightmare %d" % diff) if adv.get("nightmare", false) else "%s  -  %d %s" % [str(adv.get("region", "Adventure")), diff, "star" if diff == 1 else "stars"]}
	return {"title": "CHOOSE AN ADVENTURE", "sub": "Tap to see every adventure", "picture": "", "ready": false}

# A panel's title row: gold caps on the left, a status dot and word on the right (astralab's "PLAYER 1 ... Ready").
func _panel_head(parent, text, state, ready):
	var head = HBoxContainer.new()
	parent.add_child(head)
	var t = ui._add_label(head, text, 19)
	UITheme.heading(t, 19, UITheme.GOLD, 4, 700)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var dot = LocalScreen.ReadyDot.new()
	dot.custom_minimum_size = Vector2(12, 12)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.modulate = Color.WHITE if ready else Color(1.0, 0.75, 0.3)
	head.add_child(dot)
	ui._add_label(head, state, 13, UITheme.READY if ready else UITheme.GOLD).size_flags_vertical = Control.SIZE_SHRINK_CENTER

# A wide picture banner with a gold rim (astralab's chosen-deck banner): the picture, its name in serif caps along
# the bottom and a smaller line under it.
func _banner(parent, pictures: Array, regions: Array, title_text: String, sub: String) -> Button:
	var b = Button.new()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_contents = true
	b.custom_minimum_size = Vector2(240, BANNER_H)
	var style = UITheme.glow_box(Color(0.03, 0.05, 0.14, 0.95), Color("#f0d58a"), Color(UITheme.GOLD, 0.30), 1, 6, 10)
	style.content_margin_left = 0
	style.content_margin_right = 0
	for st in ["normal", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, style)
	var hot = style.duplicate()
	hot.border_color = UITheme.GOLD_BRIGHT
	b.add_theme_stylebox_override("hover", hot)
	b.add_theme_stylebox_override("hover_pressed", hot)
	parent.add_child(b)
	if not pictures.is_empty():
		var strip = DeckBanner.new().setup(pictures, regions.filter(func(r): return r != ""))
		strip.set_anchors_preset(Control.PRESET_FULL_RECT)
		strip.offset_left = 1
		strip.offset_top = 1
		strip.offset_right = -1
		strip.offset_bottom = -1
		b.add_child(strip)
	var name = ui._add_label(b, title_text, 16, Color("#f4ecd8"))
	UITheme.heading(name, 16, Color("#f4ecd8"), 1, 700)
	name.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	name.add_theme_constant_override("outline_size", 4)
	name.autowrap_mode = TextServer.AUTOWRAP_OFF
	name.clip_text = true
	name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name.anchor_right = 1
	name.anchor_top = 1
	name.anchor_bottom = 1
	name.offset_left = 14
	name.offset_right = -10
	name.offset_top = -50 if sub != "" else -36
	name.offset_bottom = -28 if sub != "" else -12
	if sub != "":
		var line = ui._add_label(b, sub, 12, Color("#d8dcea"))
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.clip_text = true
		line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		line.anchor_right = 1
		line.anchor_top = 1
		line.anchor_bottom = 1
		line.offset_left = 14
		line.offset_right = -10
		line.offset_top = -26
		line.offset_bottom = -8
	if pictures.is_empty():
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return b

# The paged picture choice of a Journey leg or an adventure; its Back comes here.
func open_picker():
	if plan.get("mode", "") != "":
		return
	if picker == null:
		picker = AdventurePicker.new(self)
	plan["seen_choice"] = true
	picker.open()

# The bottom bar: what the run will be, CHOOSE ADVENTURE (on this page, not for modes) and EMBARK.
func _footer(page):
	var bar = PanelContainer.new()
	bar.name = "SetupFooter"
	page.add_child(bar)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var upright = menus.upright_pages()
	var line_box = row
	if upright:   # 600 wide: the summary over a row of buttons that share the width
		var stack = VBoxContainer.new()
		stack.add_theme_constant_override("separation", 6)
		bar.add_child(stack)
		line_box = stack
		row = HFlowContainer.new()
		row.add_theme_constant_override("h_separation", 8)
		row.add_theme_constant_override("v_separation", 6)
		stack.add_child(row)
	else:
		bar.add_child(row)
	var line = ui._add_label(line_box, summary(), 13, UITheme.TEXT)
	if upright:
		line_box.move_child(line, 0)
	line.name = "SetupSummary"
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.max_lines_visible = 2
	if ui.screen == "adventure_setup" and plan.get("mode", "") == "":
		# champion first, the picture choice is the next step until it has been seen once
		var has = db().adventures.has(plan.get("adventure", "")) and (plan.get("from", "") == "champions" or plan.get("seen_choice", false))
		var pick = ui._add_button(row, "CHANGE ADVENTURE" if has else "CHOOSE ADVENTURE", set_tab.bind("adventure"))
		pick.name = "ChooseAdventure"
		pick.custom_minimum_size = Vector2(220, 50)
		pick.tooltip_text = "Every Journey leg and adventure (the Adventure tab)"
		if not has:
			UITheme.primary(pick)
	_prestige_dial(row)
	if plan.get("mode", "") == "":
		var under = row
		if not upright and row.has_node("PrestigeDial"):   # no room beside the tiers: the length goes under the summary
			under = VBoxContainer.new()
			under.add_theme_constant_override("separation", 4)
			under.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(under)
			row.move_child(under, 0)
			line.reparent(under, false)
			line.max_lines_visible = 1
			line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		LengthChoice.buttons(ui, under, str(plan.get("adventure", "")), _redraw_length, under == row)
	var why = why_not_embark()
	var go = UITheme.primary(ui._add_button(row, "EMBARK", embark))
	go.name = "Embark"
	go.custom_minimum_size = Vector2(220, 50)
	go.disabled = why != ""
	go.tooltip_text = why if why != "" else "Set out with these relics and stars"
	if upright:
		for b in [row.get_node_or_null("ChooseAdventure"), go]:
			if b != null:
				b.custom_minimum_size.x = 0
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL

# Prestige adventure tier (src/progression/prestige.gd): Normal up to the champion's own tier. Hidden until the
# champion has prestiged; modes build their own maps and keep Normal.
func _prestige_dial(row):
	var top = prog().prestige_tier(champion())
	if top <= 0 or plan.get("mode", "") != "":
		return
	var dial = HBoxContainer.new()
	dial.name = "PrestigeDial"
	dial.add_theme_constant_override("separation", 4)
	dial.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(dial)
	for t in range(top + 1):
		var b = UITheme.tab(ui._add_button(dial, Prestige.tier_name(t).to_upper(), set_prestige.bind(t)), prestige_choice() == t)
		b.name = "PrestigeTier_%d" % t
		b.custom_minimum_size = Vector2(84, 38)
		b.tooltip_text = "Normal enemies" if t == 0 else "%s adventure: much stronger enemies, %s rewards" % [Prestige.tier_name(t), "x" + str(Prestige.pick(prog().prestige_rules(), "reward_mult", t))]

# The length buttons stand under the picker's pages too (AdventurePicker uses this footer).
func _redraw_length():
	if ui.screen == "choose_adventure":
		picker.show()
	else:
		show()

# Whether this plan sets out at the quick length (src/adventure/short_road.gd).
func quick() -> bool:
	return plan.get("mode", "") == "" and LengthChoice.ShortRoad.wanted(ui.profile) and LengthChoice.ShortRoad.fits(db().adventures.get(plan.get("adventure", ""), {}))

func prestige_choice() -> int:
	return clamp(int(plan.get("prestige", 0)), 0, prog().prestige_tier(champion()))

func set_prestige(t):
	plan["prestige"] = int(t)
	show()

func summary() -> String:
	var bits = []
	if prestige_choice() > 0 and plan.get("mode", "") == "":
		bits.append("%s prestige" % Prestige.tier_name(prestige_choice()))
	var leg = int(plan.get("journey", -1))
	if leg >= 0:
		var l = Journeys.new(db(), prog()).leg(champion(), leg)
		if not l.is_empty():
			bits.append("Journey leg %d: %s (%s)" % [leg + 1, l["name"], db().adventures.get(l["adventure"], {}).get("name", "?")])
	elif plan.get("mode", "") == "" and db().adventures.has(plan.get("adventure", "")):
		bits.append(str(db().adventures[plan["adventure"]]["name"]))
	if quick():
		bits.append("Quick length")
	elif plan.get("mode", "") == "" and ascent_choice() > 0:
		bits.append("Ascent %d" % ascent_choice())
	var cs = plan.get("curses", [])
	if not cs.is_empty():
		bits.append("%d curse%s" % [cs.size(), "" if cs.size() == 1 else "s"])
	var why = why_not_embark()
	if why != "":
		bits.append(why)
	return "   -   ".join(PackedStringArray(bits))

func embark():
	if why_not_embark() != "":
		ui.message = why_not_embark()
		ui.sfx("deny")
		show()
		return
	ui.message = ""
	var id = champion()
	ui.profile["last_champion"] = id   # Adventure on the home menu opens on it next time
	var second = str(plan.get("second", ""))
	var curses = plan.get("curses", []).duplicate()
	var tier = prestige_choice()
	if plan.get("mode", "") != "":
		ui.start_mode(plan["mode"], id, -1, second, curses)
	elif int(plan.get("journey", -1)) >= 0:
		ui.start_journey(id, int(plan["journey"]), -1, second, curses, tier, quick())
	else:
		ui.start_adventure(plan["adventure"], id, -1, second, curses, tier, quick())

# Picks an adventure; when it is the champion's next open Journey leg, the run counts as that leg. `redraw` false:
# the caller (the picker) redraws its own page.
func choose_adventure(aid, redraw = true):
	if not db().adventures.has(aid) or prog().why_adventure_locked(aid) != "":
		ui.message = prog().why_adventure_locked(aid) if db().adventures.has(aid) else "No such adventure."
	else:
		plan["adventure"] = aid
		plan["journey"] = leg_for_adventure(champion(), aid)
		ui.message = ""
		ui.sfx("click")
	if redraw:
		show()

# Picks a Journey leg (its adventure becomes the run's), or -1 to play the adventure without counting as a leg.
func choose_leg(index, redraw = true):
	if index < 0:
		plan["journey"] = -1
	else:
		var leg = Journeys.new(db(), prog()).leg(champion(), index)
		if leg.is_empty() or leg["why"] != "" or leg["done"]:
			ui.message = leg.get("why", "That leg is not open.")
		else:
			plan["journey"] = index
			plan["adventure"] = leg["adventure"]
			ui.message = ""
			ui.sfx("click")
	if redraw:
		show()

var pick_flow = null   # the champion portraits (tests read it)
var pick_count = null

func _champion_tab(body, id):
	var all = db().champions.keys()
	all.sort_custom(func(a, b): return [0 if prog().is_unlocked(a) else 1, str(db().champions[a]["name"])] < [0 if prog().is_unlocked(b) else 1, str(db().champions[b]["name"])])
	var flow = HFlowContainer.new()
	flow.name = "SetupChampions"
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", 12)
	flow.add_theme_constant_override("v_separation", 10)
	pick_count = menus._champion_filter_bar(body, all, _fill_champions.bind(flow, all, id), UITheme.phone_pages)
	body.add_child(flow)
	_fill_champions(flow, all, id)

func _fill_champions(flow, all, chosen):
	if not is_instance_valid(flow):
		return
	pick_flow = flow
	for k in flow.get_children():
		flow.remove_child(k)
		k.queue_free()
	var ids = menus.shown_champions(all)
	if pick_count != null:
		menus._count_line(pick_count, ids.size(), all.size())
	for champ in ids:
		LazyList.slot(flow, Vector2(132, 184 + 22), _champion_pick.bind(champ, chosen))
	if ids.is_empty():
		ui._add_label(flow, "No champion matches. Clear the search or filters.", 13, UITheme.DIM)

func _champion_pick(slot, champ, chosen):
	var why = prog().why_locked(champ)
	var c = db().champions[champ]
	var holder = VBoxContainer.new()
	holder.add_theme_constant_override("separation", 2)
	slot.add_child(holder)
	var w = ChampionPortrait.new().setup(c["name"], db().art_file(c["card"]), prog().level(champ), prog().stars(champ), why != "").with_region(str(c.get("region", "")))
	menus.prestige_portrait(w, champ)
	w.name = "SetupPick_" + champ.replace(":", "_")
	w.set_meta("zoom_card", c["card"])
	w.tooltip_text = (why if why != "" else "Set out as %s" % c["name"]) + "\n" + menus.champion_summary(champ)
	w.pressed.connect(pick_champion.bind(champ))
	holder.add_child(w)
	var line = "CHOSEN" if champ == chosen else ("LOCKED" if why != "" else "LEVEL %d" % prog().level(champ))
	var lv = ui._add_label(holder, line, 11)
	UITheme.heading(lv, 11, UITheme.GOLD_BRIGHT if champ == chosen else (UITheme.GOLD_DIM if why == "" else UITheme.FAINT), 2, 800 if champ == chosen else 700)
	lv.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

# Makes `champ` the run's champion. The chosen adventure stays when the champion may take it (and counts as its
# Journey leg when it is the next one); otherwise the champion's next Journey leg is chosen.
func pick_champion(champ):
	if not db().champions.has(champ):
		return
	var why = prog().why_locked(champ)
	if why != "":
		ui.message = why
		ui.sfx("deny")
		show()
		return
	ui.message = ""
	plan["champion"] = champ
	if str(plan.get("second", "")) == champ:
		plan["second"] = ""
	var aid = str(plan.get("adventure", ""))
	var keep = plan.get("seen_choice", false) and db().adventures.has(aid) and db().adventure_champions(db().adventures[aid]).has(champ) \
		and prog().why_adventure_locked(aid) == ""
	if keep:
		plan["journey"] = leg_for_adventure(champ, aid)
	else:
		var next = next_leg(champ)
		plan["adventure"] = str(next.get("adventure", "")) if not next.is_empty() else (aid if db().adventures.has(aid) and db().adventure_champions(db().adventures[aid]).has(champ) else "")
		plan["journey"] = int(next.get("index", -1))
	menus.selected_champion = champ
	menus.relic_pick_slot = -1
	picker = null
	_sting(champ)
	show()

# ---------- one screen: the Adventure tab ----------
# The champion's Journey legs, then every adventure it may take and the Nightmares, as picture tiles; a tap chooses
# one. The paged full-screen pictures and the game modes are a button away.
const LEG_TILE = Vector2(220, 250)
const ADV_TILE = Vector2(300, 170)

func _adventure_tab(body, champ):
	var tools_row = HFlowContainer.new()   # (wraps: a row was 14 px too wide on a 1280 phone page, UI pass 15)
	tools_row.add_theme_constant_override("separation", 10)
	tools_row.add_theme_constant_override("h_separation", 8)
	tools_row.add_theme_constant_override("v_separation", 6)
	body.add_child(tools_row)
	var pages = ui._add_button(tools_row, "Full-screen pictures", open_picker)
	pages.name = "OpenPicturePages"
	pages.tooltip_text = "Every Journey leg and adventure as big pictures, page by page"
	var modes = ui._add_button(tools_row, "Game modes", menus.show_modes)
	modes.name = "OpenModes"
	modes.tooltip_text = "Endless, boss rush, drafts, daily and weekly runs (each picks its own champions)"
	var hint = ui._add_label(tools_row, "Tap a picture to choose it.", 12, UITheme.FAINT)
	hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hint.visible = not menus.upright_pages()
	var j = Journeys.new(db(), prog())
	var legs = j.legs(champ)
	var pick = AdventurePicker.new(self)
	if not legs.is_empty():
		var done = legs.filter(func(l): return l["done"]).size()
		body.add_child(UITheme.SectionTitle.new(str(j.template_for(champ).get("name", "Journey")), "%d of %d legs done" % [done, legs.size()]))
		var row = HFlowContainer.new()
		row.name = "SetupLegs"
		row.add_theme_constant_override("h_separation", 12)
		row.add_theme_constant_override("v_separation", 12)
		body.add_child(row)
		var chosen = int(plan.get("journey", -1))
		for leg in legs:
			var adv = db().adventures.get(leg["adventure"], {})
			var tile = ArtTile.new()
			tile.name = "ChooseLeg%d" % leg["index"]
			tile.custom_minimum_size = _leg_size(legs.size())
			var diff = int(adv.get("difficulty", 1))
			tile.stars = diff
			tile.star_total = max(3, diff)
			tile.selected = int(leg["index"]) == chosen
			tile.tag = "DONE" if leg["done"] else ("CHOSEN" if tile.selected else "LEG %d" % (int(leg["index"]) + 1))
			tile.locked_reason = leg["why"] if not leg["done"] else ""
			tile.crest = str(db().champions.get(champ, {}).get("region", ""))
			var reward = "First clear: " + menus._journey_reward_text(leg["reward"])
			tile.setup(str(leg["name"]).to_upper(), [str(adv.get("name", "?")), reward], pick.leg_picture(champ, leg))
			tile.tooltip_text = "%s\n%s\n%s" % [leg["outro"] if leg["done"] else leg["intro"], adv.get("name", "?"), reward] if leg["why"] == "" else "Locked: " + leg["why"]
			if leg["done"] or leg["why"] != "":
				tile.disabled = true
			else:
				tile.pressed.connect(choose_leg.bind(int(leg["index"])))
			row.add_child(tile)
	var ids = pick.adventure_ids(champ)
	for group in [[ids[0], "Adventures", "SetupAdventures"], [ids[1], "Nightmares", "SetupNightmares"]]:
		if group[0].is_empty():
			continue
		body.add_child(UITheme.SectionTitle.new(group[1], "%d" % group[0].size()))
		var flow = HFlowContainer.new()
		flow.name = group[2]
		flow.add_theme_constant_override("h_separation", 12)
		flow.add_theme_constant_override("v_separation", 12)
		body.add_child(flow)
		for aid in group[0]:
			LazyList.slot(flow, _tile_size(ADV_TILE), _adventure_tile.bind(aid, champ))

# Journey legs side by side in one row when they fit (never narrower than 150).
# The width inside the right panel's scroll list (the page column less the left panel, gaps, margins and scroll bar).
func _right_room() -> float:
	if menus.upright_pages():   # upright: one column the page's width
		return menus.page_w() - 40.0
	var col = clamp(ui._content_w() - 20.0, 600.0, 1240.0)
	return col - min(LEFT_W, max(300.0, ui._content_w() * 0.32)) - 14.0 - 48.0

func _leg_size(n) -> Vector2:
	var room = _right_room()
	var w = clamp((room - 12.0 * (n - 1)) / max(1, n), 150.0, LEG_TILE.x)
	return Vector2(floor(w), LEG_TILE.y)

# Tiles shrink a little on narrow right panels (phones) so two still fit side by side.
func _tile_size(want: Vector2) -> Vector2:
	var room = _right_room()
	var k = clamp((room - 12.0) / 2.0 / want.x, 0.6, 1.0) if room < want.x * 2.0 + 12.0 else 1.0
	return (want * k).floor()

func _adventure_tile(slot, aid, champ):
	var adv = db().adventures[aid]
	var why = prog().why_adventure_locked(aid)
	var diff = int(adv.get("difficulty", 1))
	var done = int(ui.profile["adventures"]["completed"].get(aid, 0))
	var tile = ArtTile.new()
	tile.name = "ChooseAdv_" + aid.replace(":", "_")
	tile.custom_minimum_size = _tile_size(ADV_TILE)
	tile.stars = diff
	tile.star_total = max(3, diff)
	tile.locked_reason = why
	tile.selected = aid == str(plan.get("adventure", "")) and int(plan.get("journey", -1)) < 0
	if tile.selected:
		tile.tag = "CHOSEN"
	elif adv.get("nightmare", false):
		tile.tag = "NIGHTMARE"
		tile.tag_color = Color(1.0, 0.45, 0.5)
		tile.title_color = Color(1.0, 0.62, 0.62)
	elif adv.has("region"):
		tile.tag = str(adv["region"])
	if RegionIcon.has_icon(adv.get("region", "")):
		tile.crest = str(adv["region"])
	var record = "Completed %d time%s" % [done, "" if done == 1 else "s"] if done > 0 else "Not completed yet"
	var leg = leg_for_adventure(champ, aid)
	if leg >= 0:
		record += "  -  Journey leg %d" % (leg + 1)
	tile.setup(str(adv["name"]).to_upper(), [record], ArtFolder.find("adventures", aid))
	tile.tooltip_text = str(adv.get("description", "")) if why == "" else "Locked: " + why
	if why == "":
		tile.pressed.connect(choose_adventure.bind(aid))
	else:
		tile.disabled = true
	slot.add_child(tile)

# ---------- Looks (cosmetics per champion), drawn on the champion page's Looks section ----------
# The champion's own card back, board theme, Nexus style and pet (Thomas, 2026-12-08: "applied to champion instead, to
# choose different card backs, board colours and pets"). "Usual" follows Quests > Cosmetics; locked looks say how to
# unlock them; a champion's own pet joins its adventures with its perk.
const COSMETICS_SCREEN = "res://src/ui/cosmetics_screen.gd"
const LOOK_TILE = Vector2(150, 150)
var _cos_screen = null

func _looks_tab(body, champ):
	var cos = ui.cosmetics()
	if cos == null:
		return
	if _cos_screen == null:
		_cos_screen = load(COSMETICS_SCREEN).new(ui)
	var name = str(db().champions[champ]["name"])
	var intro = ui._add_label(body, "%s's own looks, shown in its adventures. Usual follows Quests > Cosmetics. Achievements unlock more; pets are adopted with Pet Treats." % name, 13, UITheme.DIM)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for slot in Cosmetics.SLOTS:
		var own = cos.champion_choice(champ, slot)
		var ids = cos.in_slot(slot)
		var locked = 0
		if slot == "pet":   # a hundred pets: only yours are listed here
			locked = ids.filter(func(x): return not cos.is_owned(x)).size()
			ids = ids.filter(func(x): return cos.is_owned(x) and str(cos.items[x].get("look", {}).get("kind", "")) != "")
		body.add_child(UITheme.SectionTitle.new(Cosmetics.SLOT_NAMES[slot], "Own look" if own != "" else "Usual"))
		var flow = HFlowContainer.new()
		flow.name = "Looks_" + slot
		flow.add_theme_constant_override("h_separation", 10)
		flow.add_theme_constant_override("v_separation", 10)
		body.add_child(flow)
		var usual = cos.usual(slot)
		var ub = _look_tile(flow, cos, usual, "Usual: " + str(cos.items.get(usual, {}).get("name", "-")), own == "", true)
		ub.name = "LookUsual_" + slot
		ub.pressed.connect(set_look.bind(champ, slot, ""))
		for id in ids:
			var b = _look_tile(flow, cos, id, str(cos.items[id].get("name", id)), own == id, cos.is_owned(id))
			b.name = "Look_" + str(id).replace(":", "_")
			if cos.is_owned(id):
				b.pressed.connect(set_look.bind(champ, slot, id))
		if slot == "pet":
			var more = ui._add_button(flow, "Adopt pets (%d more)" % locked if locked > 0 else "Open Pets", func(): menus.show_pets(menus.refresh_champion.bind(champ)))
			more.name = "LooksOpenPets"
			more.custom_minimum_size = LOOK_TILE * Vector2(1, 0.5)
			more.size_flags_vertical = Control.SIZE_SHRINK_CENTER

func _look_tile(flow, cos, id, label, worn, owned) -> Button:
	var b = Button.new()
	b.custom_minimum_size = LOOK_TILE
	b.toggle_mode = false
	b.clip_contents = true
	var sb = UITheme.glass(worn, 10)
	if worn:
		sb.border_color = UITheme.GOLD_BRIGHT
	for st in ["normal", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(st, sb)
	var hot = sb.duplicate()
	hot.border_color = UITheme.GOLD_BRIGHT
	b.add_theme_stylebox_override("hover", hot)
	b.tooltip_text = str(cos.items.get(id, {}).get("text", "")) + ("" if owned else "\n" + cos.unlock_text(id))
	if not owned:
		b.disabled = true
	flow.add_child(b)
	var holder = CenterContainer.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.offset_bottom = -30
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(holder)
	if cos.items.has(id):
		var item = cos.items[id]
		var pv = _cos_screen.preview(item) if str(item.get("slot", "")) != "pet" or str(item.get("look", {}).get("kind", "")) == "" \
			else PetPreview.make(str(item.get("look", {}).get("kind", "")))
		if pv is Control:
			pv.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if str(item.get("slot", "")) == "board":
				pv.custom_minimum_size = Vector2(130, 92)
			elif str(item.get("slot", "")) == "card_back":
				pv.custom_minimum_size = Vector2(70, 98)
			holder.add_child(pv)
	if not owned:
		holder.modulate = Color(0.45, 0.45, 0.5, 1.0)
	var l = ui._add_label(b, label, 12, UITheme.GOLD_BRIGHT if worn else (UITheme.TEXT if owned else UITheme.FAINT))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.anchor_right = 1
	l.anchor_top = 1
	l.anchor_bottom = 1
	l.offset_left = 6
	l.offset_right = -6
	l.offset_top = -28
	l.offset_bottom = -6
	if not owned:   # how to unlock it, on the tile (phones have no hover)
		holder.offset_bottom = -46
		l.offset_top = -46
		l.offset_bottom = -26
		var how = ui._add_label(b, cos.unlock_text(id), 10, UITheme.GOLD_DIM)
		how.name = "LookUnlock"
		how.mouse_filter = Control.MOUSE_FILTER_IGNORE
		how.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		how.clip_text = true
		how.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		how.anchor_right = 1
		how.anchor_top = 1
		how.anchor_bottom = 1
		how.offset_left = 4
		how.offset_right = -4
		how.offset_top = -26
		how.offset_bottom = -6
	return b

# A pet on a Looks tile: drawn small and still (a moving pet per tile would keep every tile redrawing).
class PetPreview:
	const PetScript = preload("res://src/ui/pet.gd")
	static func make(kind) -> Control:
		var pet = PetScript.new(kind, 92.0)
		pet.can_sleep = false
		return pet

# Gives the champion its own look for a slot ("" = back to the usual one).
func set_look(champ, slot, id):
	var cos = ui.cosmetics()
	if cos == null:
		return
	if id == "":
		cos.clear_for(champ, slot)
	elif not cos.equip_for(champ, id):
		ui.message = cos.unlock_text(id)
		ui.sfx("deny")
		menus.refresh_champion(champ)
		return
	ui.save_profile()
	ui.apply_cosmetics()
	ui.sfx("click")
	menus.refresh_champion(champ)

# ---------- one screen: the Options tab (curses and a duo partner) ----------
func _options_tab(body):
	_power_section(body)
	_testing_section(body)
	var won = int(ui.profile.get("adventures", {}).get("won", 0))
	plan["curses"] = _picked_curses(plan.get("curses", []), won)
	if plan.get("mode", "") == "":
		_ascent_section(body)
	if not RunExtras.curse_ids(db()).is_empty():
		var heat = RunExtras.heat(db(), plan["curses"])
		var pct = RunExtras.reward_percent(heat, prog().economy().get("curses", {}))
		body.add_child(UITheme.SectionTitle.new("Curses", "heat %d, +%d%% rewards" % [heat, pct] if heat > 0 else "optional"))
		var why_line = ui._add_label(body, "Curses make the run harder. Each point of heat adds to the XP and rewards the run pays, and cursed runs earn extra gold per battle won.", 12, UITheme.DIM)
		why_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var flow = HFlowContainer.new()
		flow.name = "SetupCurses"
		flow.add_theme_constant_override("h_separation", 8)
		flow.add_theme_constant_override("v_separation", 6)
		body.add_child(flow)
		for cid in RunExtras.curse_ids(db()):
			var c = db().curses[cid]
			var on = plan["curses"].has(cid)
			var why = "" if on else RunExtras.why_not_curse(db(), cid, _ascent_curses() + plan["curses"], won)
			var cb = Button.new()
			cb.name = "SetupCurse_" + cid.replace(":", "_")
			cb.text = "%s  %s" % [c["name"], "*".repeat(int(c.get("heat", 1)))]
			cb.tooltip_text = "%s\nHeat %d.%s" % [c.get("text", ""), int(c.get("heat", 1)), ("\n" + why) if why != "" else ""]
			cb.disabled = why != ""
			UITheme.chip(cb, on)
			cb.pressed.connect(toggle_curse.bind(cid))
			flow.add_child(cb)
	if plan.get("mode", "") != "":
		return
	var second = str(plan.get("second", ""))
	body.add_child(UITheme.SectionTitle.new("Duo partner", str(db().champions[second]["name"]) if db().champions.has(second) else "none"))
	var line = ui._add_label(body, "Travel as a duo: the partner's signature cards join your deck, some pairs get a special bonus, and the partner earns half the XP.", 12, UITheme.DIM)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var none = UITheme.chip(ui._add_button(body, "No partner", set_partner.bind("")), second == "")
	none.name = "SetupNoPartner"
	none.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var flow2 = HFlowContainer.new()
	flow2.name = "SetupPartners"
	flow2.add_theme_constant_override("h_separation", 12)
	flow2.add_theme_constant_override("v_separation", 10)
	body.add_child(flow2)
	var aid = str(plan.get("adventure", ""))
	var all = db().champions.keys().filter(func(x): return x != champion() and prog().why_locked(x) == "" \
		and (not db().adventures.has(aid) or db().adventure_champions(db().adventures[aid]).has(x)))
	all.sort_custom(func(a, b): return str(db().champions[a]["name"]) < str(db().champions[b]["name"]))
	for champ in Favourites.first(ui.profile, all):
		LazyList.slot(flow2, Vector2(132, 184 + 22), _partner_pick.bind(champ, second))

# ---------- Options > Ascent (src/adventure/ascent.gd) ----------
# The level this run takes (normal adventures only; game modes ignore the Ascent).
func ascent_choice() -> int:
	return Ascent.chosen(db(), ui.profile) if plan.get("mode", "") == "" else 0

func _ascent_curses() -> Array:
	return Ascent.curses_for(db(), ascent_choice())

# The picked curses that still fit: unlocked, no clashes, and none repeating an Ascent rule.
func _picked_curses(ids, won) -> Array:
	var asc = _ascent_curses()
	var ok = RunExtras.valid_curses(db(), asc + ids.filter(func(id): return not Ascent.is_level(db(), id)), won)
	return ok.filter(func(id): return not asc.has(id))

func _ascent_section(body):
	var top = Ascent.max_level(db())
	if top <= 0:
		return
	var open_to = Ascent.unlocked(db(), ui.profile)
	var level = ascent_choice()
	var heat = RunExtras.heat(db(), _ascent_curses())
	var pct = RunExtras.reward_percent(heat, prog().economy().get("curses", {}))
	var sub = ("level %d of %d, +%d%% rewards" % [level, top, pct]) if level > 0 else ("off" if open_to > 0 else "locked")
	body.add_child(UITheme.SectionTitle.new("Ascent", sub))
	var line = ui._add_label(body, "Climb the Ascent: each level adds one more rule against you, and the rules add up. Winning at your highest level opens the next, and the first win at every level pays a reward. Each level also counts as a point of heat.", 12, UITheme.DIM)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var flow = HFlowContainer.new()
	flow.name = "SetupAscent"
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	body.add_child(flow)
	var cleared = Ascent.record(ui.profile)["cleared"]
	for n in range(0, min(top, open_to + 1) + 1):
		var b = Button.new()
		b.name = "SetupAscent_%d" % n
		b.text = "Off" if n == 0 else str(n)
		b.custom_minimum_size = Vector2(56 if n == 0 else 44, 48 if UITheme.phone_pages else 34)
		var why = Ascent.why_not(db(), ui.profile, n)
		b.disabled = why != ""
		if n == 0:
			b.tooltip_text = "No Ascent rules."
		else:
			b.tooltip_text = "Ascent %d: %s\n%s%s" % [n, Ascent.short_name(db(), n), db().curses[Ascent.level_id(db(), n)].get("text", ""),
				("\n" + why) if why != "" else ("\nCleared." if cleared.has(n) else "")]
		UITheme.chip(b, n == level)
		b.pressed.connect(set_ascent.bind(n))
		flow.add_child(b)
	if level > 0:
		var rules = VBoxContainer.new()
		rules.name = "SetupAscentRules"
		rules.add_theme_constant_override("separation", 2)
		body.add_child(rules)
		for r in Ascent.rules_text(db(), level):
			var l = ui._add_label(rules, "%d.  %s" % [r[0], r[1]], 12, UITheme.GOLD_BRIGHT if r[0] == level else UITheme.TEXT)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var notes = []
	if level > 0 and not cleared.has(level):
		notes.append("First win at Ascent %d pays %s." % [level, _bundle_words(Ascent.first_clear(db(), level))])
	notes.append(Ascent.unlock_hint(db(), ui.profile))
	var hint = ui._add_label(body, " ".join(PackedStringArray(notes)), 12, UITheme.DIM)
	hint.name = "SetupAscentHint"
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func set_ascent(n):
	Ascent.choose(db(), ui.profile, n)
	plan["curses"] = _picked_curses(plan.get("curses", []), int(ui.profile.get("adventures", {}).get("won", 0)))
	menus.chosen_curses = plan["curses"].duplicate()
	ui.save_profile()
	ui.sfx("click")
	show()

func _bundle_words(bundle) -> String:
	var parts = []
	for k in bundle:
		parts.append("%d %s" % [int(bundle[k]), str(k).replace("_", " ")])
	return ", ".join(PackedStringArray(parts))

# Options > Power: the quick switch between Balanced and Power Fantasy (power dials; every dial in Settings).
func _power_section(body):
	body.add_child(UITheme.SectionTitle.new("Power", ui.power_preset_name()))
	var line = ui._add_label(body, "Balanced: fair fights that last several rounds, so you have to attack and plan to win, for 25% more XP and gold. Power Fantasy: mighty champions and cards. You can switch any time; each dial is in Settings > Power.", 12, UITheme.DIM)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var row = HFlowContainer.new()
	row.name = "SetupPower"
	row.add_theme_constant_override("h_separation", 8)
	body.add_child(row)
	var bal = ui.is_balanced()
	var b1 = UITheme.chip(ui._add_button(row, "Balanced", _set_power.bind(true)), bal)
	b1.name = "SetupPowerBalanced"
	var b2 = UITheme.chip(ui._add_button(row, ui.power_preset_name() if not bal else "Power Fantasy", _set_power.bind(false)), not bal)
	b2.name = "SetupPowerFantasy"
	var now = PowerDials.choice(db(), ui.profile.get("settings", {}))
	if now["preset"] != PowerDials.CLASSIC:   # every dial's step, so a Custom choice is readable here too
		var dials = ui._add_label(body, PowerDials.describe(db(), now.get("steps", {})), 11, UITheme.DIM)
		dials.name = "SetupPowerDials"
		dials.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _set_power(balanced):
	if balanced != ui.is_balanced():
		ui.toggle_balanced()
	ui.sfx("click")
	show()

# Options > Testing: the way into (and out of) the testing profile from this page.
func _testing_section(body):
	var on = testing()
	body.add_child(UITheme.SectionTitle.new("Testing", "testing profile on" if on else "your own profile"))
	var line = ui._add_label(body, "The testing profile is a separate save: every champion, star, relic, Mark and treasure unlocked, and its Test tab sets each champion's level, prestige tier, stars and items. Your real save never changes there." if not on else "You are on the testing profile. Its Test tab sets this champion up; your real save is untouched.", 12, UITheme.DIM)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var b = ui._add_button(body, "Back to my profile" if on else "Switch to the testing profile", leave_testing if on else enter_testing)
	b.name = "TestingProfile"
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.custom_minimum_size = Vector2(260, 56 if UITheme.phone_pages else 40)
	if not on:
		UITheme.pick(b)

func _partner_pick(slot, champ, chosen):
	var c = db().champions[champ]
	var holder = VBoxContainer.new()
	holder.add_theme_constant_override("separation", 2)
	slot.add_child(holder)
	var w = ChampionPortrait.new().setup(c["name"], db().art_file(c["card"]), prog().level(champ), prog().stars(champ), false).with_region(str(c.get("region", "")))
	w.name = "SetupPartner_" + champ.replace(":", "_")
	w.set_meta("zoom_card", c["card"])
	w.favourite = Favourites.has(ui.profile, champ)
	w.pressed.connect(set_partner.bind(champ))
	var duo = RunExtras.duo_for(db(), champion(), champ)
	w.tooltip_text = "Travel with %s" % c["name"] + ("\nDuo bonus - %s: %s" % [duo["name"], menus._duo_text(duo)] if duo != null else "") + TeamUI.pair_tip(ui, champion(), champ)
	holder.add_child(w)
	var text = "PARTNER" if champ == chosen else (str(duo["name"]).to_upper() if duo != null and duo.has("champions") else "")
	var lv = ui._add_label(holder, text, 10)
	UITheme.heading(lv, 10, UITheme.GOLD_BRIGHT, 1, 700)
	lv.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lv.custom_minimum_size.x = 132
	lv.clip_text = true

func set_partner(champ):
	plan["second"] = "" if champ == champion() else str(champ)
	ui.sfx("click")
	show()

func toggle_curse(cid):
	var cs = plan.get("curses", [])
	if cs.has(cid):
		cs.erase(cid)
	elif RunExtras.why_not_curse(db(), cid, _ascent_curses() + cs, int(ui.profile.get("adventures", {}).get("won", 0))) == "":
		cs.append(cid)
	plan["curses"] = cs
	menus.chosen_curses = cs.duplicate()
	ui.sfx("click")
	show()
