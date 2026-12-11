extends RefCounted
const WinMarks = preload("res://src/progression/win_marks.gd")
const KeyBindings = preload("res://src/ui/key_bindings.gd")
const CardLibrary = preload("res://src/content/card_library.gd")
# Main menu, adventure selection, champion collection (levels, rewards, relic loadouts) and single battles.
const UITheme = preload("res://src/ui/ui_theme.gd")
const MenuFx = preload("res://src/ui/menu_fx.gd")
const Ladder = preload("res://src/adventure/ladder.gd")
const HomeParts = preload("res://src/ui/home_parts.gd")
const SideNav = preload("res://src/ui/side_nav.gd")
const BATTLES_TABS = [["local", "Play local"], ["puzzles", "Puzzles"], ["sim", "Simulation"], ["tournament", "Tournament"], ["history", "History"], ["runs", "Runs"], ["set", "Set battles"]]
const GameInfo = preload("res://src/game_info.gd")
const Updater = preload("res://src/update/updater.gd")
const LOGO_WORDMARK = "res://assets/logo/wordmark.png"
const ChampionFilters = preload("res://src/content/champion_filters.gd")
const LazyList = preload("res://src/ui/lazy_list.gd")
const EntryFilter = preload("res://src/content/entry_filter.gd")
# Screens loaded the first time they open, so start-up does not compile them (see main.gd STUDIO_SCREEN).
const SIM_SCREEN = "res://src/ui/sim_screen.gd"
const TOURNAMENT_SCREEN = "res://src/ui/tournament_screen.gd"
const CODEX_SCREEN = "res://src/ui/codex_screen.gd"
const HISTORY_SCREEN = "res://src/ui/history_screen.gd"
const PUZZLES_SCREEN = "res://src/ui/puzzles_screen.gd"
const RUN_HISTORY_SCREEN = "res://src/ui/run_history_screen.gd"
const COSMETICS_SCREEN = "res://src/ui/cosmetics_screen.gd"
const PETS_SCREEN = "res://src/ui/pets_screen.gd"
const CACHE_SCREEN = "res://src/ui/cache_screen.gd"
const TREASURE_UI = "res://src/ui/treasure_ui.gd"
const SETTINGS_SCREEN = "res://src/ui/settings_screen.gd"
const CardView = preload("res://src/ui/card_view.gd")
const MapView = preload("res://src/ui/map_view.gd")
const NodeButton = preload("res://src/ui/node_button.gd")
const StarChart = preload("res://src/ui/star_chart.gd")
const LocalScreen = preload("res://src/ui/local_screen.gd")
const ArtTile = preload("res://src/ui/art_tile.gd")
const ArtBanner = preload("res://src/ui/art_banner.gd")
const ArtFolder = preload("res://src/content/art_folder.gd")
const ChampionPortrait = preload("res://src/ui/champion_portrait.gd")
const PowerFantasy = preload("res://src/engine/power_fantasy.gd")
const RelicRanks = preload("res://src/progression/relic_ranks.gd")
const Journeys = preload("res://src/progression/journeys.gd")
const Marks = preload("res://src/progression/marks.gd")
const RelicSets = preload("res://src/content/relic_sets.gd")
const RunExtras = preload("res://src/adventure/run_extras.gd")
const StatIcon = preload("res://src/ui/stat_icon.gd")
const ChampionGuide = preload("res://src/content/champion_guide.gd")
const TouchInput = preload("res://src/ui/touch_input.gd")
const StarEffects = preload("res://src/progression/star_effects.gd")
const ChampionStats = preload("res://src/progression/champion_stats.gd")
const RegionIcon = preload("res://src/ui/region_icon.gd")
const Prestige = preload("res://src/progression/prestige.gd")
const PrestigeLook = preload("res://src/ui/prestige_look.gd")
const PrestigeBadge = preload("res://src/ui/prestige_badge.gd")
const CURRENCY_NAMES = {"fragments": "Fragments", "wild_fragments": "Wild fragments", "star_crystals": "Star crystals",
	"nova_crystals": "Nova crystals", "gemstones": "Gemstones", "stardust": "Stardust", "pet_treats": "Pet Treats"}
const RARITY_COLORS = {"common": Color(0.75, 0.78, 0.85), "rare": Color(0.45, 0.70, 1.0), "epic": Color(0.80, 0.50, 1.0),
	"legendary": Color("#e2b85a")}

var ui
var selected_champion = ""

func _init(main_ui):
	ui = main_ui

func db():
	return ui.db

func prog():
	return ui.progression

func _panel(parent, min_size = Vector2.ZERO):
	var p = PanelContainer.new()
	p.custom_minimum_size = min_size
	parent.add_child(p)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	return v

func _header(title, back = true, back_to = null):
	ui._clear_screen()
	hub_room = 0.0
	ui.set_mood("screen")
	var page = VBoxContainer.new()
	page.add_theme_constant_override("separation", 12)
	ui.screen_root.add_child(page)
	# the title bar: a dark strip across the screen with a gold hairline under it
	var strip = PanelContainer.new()
	strip.name = "TitleBar"
	strip.add_theme_stylebox_override("panel", UITheme.title_bar())
	page.add_child(strip)
	var top = HBoxContainer.new()
	top.add_theme_constant_override("separation", 22)
	strip.add_child(top)
	if back:
		var b = ui._add_button(top, "Back", ui.show_menu if back_to == null else back_to)
		UITheme.back(b)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var t = ui._add_label(top, title.to_upper(), 30, UITheme.GOLD)
	UITheme.heading(t, 28, UITheme.GOLD, 5, 700)
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if upright_pages():   # (upright, 600 wide: a smaller title that ends in "..." rather than widen the page)
		top.add_theme_constant_override("separation", 12)
		UITheme.heading(t, 21, UITheme.GOLD, 2, 700)
		t.clip_text = true
		t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		t.custom_minimum_size.x = 60
		t.tooltip_text = title
		t.mouse_filter = Control.MOUSE_FILTER_PASS
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if ui.message != "":
		if UITheme.phone_pages:
			# Phone layout: the message sits in the title bar beside the title (up to three lines), so it takes
			# none of the page's height.
			t.size_flags_horizontal = Control.SIZE_FILL
			var m = ui._add_label(top, ui.message, 13, UITheme.GOLD)
			m.name = "PageMessage"
			m.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			m.max_lines_visible = 3
			m.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			m.tooltip_text = ui.message
			m.mouse_filter = Control.MOUSE_FILTER_PASS
		else:
			ui._add_label(page, ui.message, 15, UITheme.GOLD)
	return page

# ---------- hub pages (PoC look, 2026-12-08) ----------
# A hub page: the title bar, then the hub's section list down the left (src/ui/side_nav.gd) and the open section's
# page beside it. Returns the column the section builds into (a VBox like _header's page). Collection, Quests,
# Battles and Settings are hubs, so none of them needs a strip of tabs (Thomas: "tabs in tabs in tabs").
var quests_section = "quests"   # the open section of Quests: "quests" or "achievements"
var hub_room = 0.0    # width the open hub's section list takes from the page (0 on other pages); pages size by page_w()
var hub_foot = null   # the section list's foot (a page puts its own buttons there, e.g. Settings' Restore defaults)

func hub_page(title, hub, section, kid = "", back_to = null) -> VBoxContainer:
	var page = _header(title, true, back_to)
	hub_room = hub_nav_room()
	# upright (600 wide): the section list is a strip across the top that scrolls sideways, the page under it
	var cols = HBoxContainer.new() if not upright_pages() else VBoxContainer.new()
	cols.name = "HubColumns"
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", (14 if UITheme.phone_pages else 18) if not upright_pages() else 8)
	page.add_child(cols)
	var nav = SideNav.build(ui, cols, hub_sections(hub), section, kid)
	hub_foot = nav["foot"]
	var content = VBoxContainer.new()
	content.name = "HubContent"
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 12)
	cols.add_child(content)
	return content

# The sections of each hub, in the order the list shows them. The open section's kids are its own parts.
func hub_sections(hub) -> Array:
	match hub:
		"collection":
			var codex_kids = []
			if codex_screen != null and codex_screen.codex != null:
				for k in codex_screen.Codex.KINDS:
					var kname = codex_screen.Codex.KIND_NAMES[k]
					codex_kids.append({"id": k, "title": kname if UITheme.phone_pages else "%s  %d" % [kname, codex_screen.codex.count(k)],
						"tip": "%s  %d" % [kname, codex_screen.codex.count(k)],
						"name": "Tab_" + k, "call": func(): codex_screen.set_kind(k)})
			var new_looks = ui.cosmetics().unseen().size() if ui.cosmetics() != null else 0
			return [
				{"id": "cards", "title": "Cards", "call": func(): _open_cards("library"), "tip": "Every card with filters, and the deckbuilder",
					"kids": [{"id": "library", "title": "Library", "call": func(): _open_cards("library")},
						{"id": "decks", "title": "Deckbuilder", "call": func(): _open_cards("decks")}]},
				{"id": "cosmetics", "title": "Cosmetics" + ("  (%d new)" % new_looks if new_looks > 0 else ""), "call": show_cosmetics, "name": "CosmeticsButton",
					"tip": "Card backs, board themes and Nexus styles your achievements unlock"},
				{"id": "pets", "title": "Pets", "call": func(): show_pets(), "name": "PetsButton", "tip": "Wear a pet, pet it, and adopt new ones with Pet Treats"},
				{"id": "treasures", "title": "Treasures", "call": show_treasures, "tip": "Every treasure you won from bosses, and where they level up"},
				{"id": "codex", "title": "Codex", "call": show_codex, "kids": codex_kids, "tip": "Every card, keyword, relic, power, boss and region"},
				{"id": "cache", "title": "Weekly Cache", "call": show_cache, "tip": "It fills as you play this week and opens when the week turns over"}]
		"quests":
			return [
				{"id": "quests", "title": "Quests", "call": func(): quests_section = "quests"; show_quests(), "tip": "Legend level, daily, weekly and monthly quests"},
				{"id": "achievements", "title": "Achievements", "call": func(): quests_section = "achievements"; show_quests(),
					"kids": [{"id": "account", "title": "Account", "call": func(): _on_achievement_group("account")},
						{"id": "champions", "title": "Champions", "call": func(): _on_achievement_group("champions")}]}]
		"battles":
			var out = []
			for t in BATTLES_TABS:
				out.append({"id": t[0], "title": t[1], "call": func(): battles_tab = t[0]; show_battles()})
			return out
		"settings":
			var out = []
			if settings_screen == null:
				settings_screen = load(SETTINGS_SCREEN).new(self)
			for t in settings_screen.TABS:
				out.append({"id": t[0], "title": t[1], "call": settings_screen.set_tab.bind(t[0])})
			out.append({"id": "tutorial", "title": "Tutorial", "call": show_tutorials, "tip": "The guided first adventure, lessons and page tours"})
			out.append({"id": "credits", "title": "Credits", "call": show_credits, "tip": "Who made the art, music and sounds"})
			return out
	return []

# The width a page's own content has: the screen's, less a hub's section list.
# The upright phone layout (UITheme.upright) on a page: 600 wide, so columns stack and strips scroll sideways.
static func upright_pages() -> bool:
	return UITheme.upright and UITheme.phone_pages

func page_w() -> float:
	return ui._content_w() - hub_room

# How much width a hub's section list and its gap take from the page.
func hub_nav_room() -> float:
	if upright_pages():
		return 0.0   # (the upright section strip sits above the page)
	return float(SideNav.PHONE_NAV_W if UITheme.phone_pages else SideNav.NAV_W) + (14.0 if UITheme.phone_pages else 18.0)

func _open_cards(tab):
	if ui.cards_ui == null:
		ui.cards_ui = load(ui.CARDS_SCREEN).new(ui)
	ui.cards_ui.set_tab(tab)

# A thin gold line that fades out to the right.
func _rule():
	var r = Rule.new()
	r.custom_minimum_size = Vector2(0, 2)
	return r

class Rule extends Control:
	func _draw():
		var n = 24
		for i in range(n):
			var t = float(i) / n
			draw_rect(Rect2(size.x * t, 0, size.x / n + 1, 1), Color(0.89, 0.72, 0.35, 0.55 * (1.0 - t)))

# Menu entry: an outlined diamond and engraved caps; the diamond fills and the text turns gold on hover.
const HOME_LEFT = 120     # astralab sets its home list well in from the left edge
const MENU_ROW = 46

# The short gold line after the tagline.
class GoldRule extends Control:
	func _draw():
		draw_line(Vector2(0, size.y / 2), Vector2(size.x, size.y / 2), Color("#c9a45c"), 1.0, true)

class MenuItem extends Button:
	var caption = ""
	func _ready():
		flat = true
		alignment = HORIZONTAL_ALIGNMENT_LEFT
		focus_mode = Control.FOCUS_NONE
		mouse_entered.connect(queue_redraw)
		mouse_entered.connect(_hover_sound)
		mouse_exited.connect(queue_redraw)
	func _hover_sound():
		if hover_sound.is_valid() and not disabled:
			hover_sound.call()
	var hover_sound = Callable()
	func _draw():
		var c = Vector2(10, size.y / 2)
		var hot = is_hovered() and not disabled
		var col = Color("#e2b85a") if hot else Color(0.72, 0.62, 0.40, 0.9)
		var d = 5.0 if not hot else 6.0
		var pts = PackedVector2Array([c + Vector2(0, -d), c + Vector2(d, 0), c + Vector2(0, d), c + Vector2(-d, 0), c + Vector2(0, -d)])
		if hot:
			draw_colored_polygon(pts, Color(col, 0.9))
			draw_line(Vector2(36, size.y - 4), Vector2(size.x * 0.8, size.y - 4), Color(col, 0.35), 1.0)
		draw_polyline(pts, col, 1.5, true)

func _menu_item(parent, text, caption, callback, tip = ""):
	var b = MenuItem.new()
	b.hover_sound = ui.sfx.bind("hover")
	b.caption = caption
	b.text = "    " + text
	b.tooltip_text = tip
	b.custom_minimum_size = Vector2(460, MENU_ROW)
	var f = UITheme.display(700, 5)
	if f != null:
		b.add_theme_font_override("font", f)
	b.add_theme_font_size_override("font_size", UITheme.fs(25))
	b.add_theme_color_override("font_color", UITheme.TEXT)
	b.add_theme_color_override("font_hover_color", UITheme.GOLD_BRIGHT)
	b.pressed.connect(callback)
	b.pressed.connect(ui._click)
	parent.add_child(b)
	if caption != "":
		var m = MarginContainer.new()
		m.add_theme_constant_override("margin_left", 46)
		m.add_theme_constant_override("margin_top", -8)
		parent.add_child(m)
		var l = ui._add_label(m, caption, 13, UITheme.GOLD_DIM)
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
	return b

# ---------- main menu ----------
# The home screen like the PoC home (Thomas, 2026-12-08: "this is the design i am after for both pc and phone"; one
# layout for PC and phone): a left rail of icon buttons (Home, Play, Champions, Quests, Collection, Battles, Create,
# Settings, Exit), a row of sub-menu pills along the top (a group's screens when Collection or Create is open, else
# Home, Tutorial and Credits) and one big picture panel with PLAY (CONTINUE when a run is saved) and the featured
# champion's cards floating on its right. Notices (update, downloads, tutorial) keep their corner column.
func show_menu():
	_warm_codex_later()
	ui.screen = "menu"
	ui.run = null
	ui._clear_screen()
	ui.set_mood("menu")
	var phone = UITheme.phone_pages
	var page = Control.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.screen_root.add_child(page)
	var saved = ui.saves.load_run(ui.PROFILE)
	var go = {"cards": ui.show_cards, "pets": show_pets, "treasures": show_treasures, "codex": show_codex, "cache": show_cache, "battles": show_battles, "studio": ui.open_studio,
		"sandbox": ui.show_sandbox, "packs": ui.show_packs, "tutorial": show_tutorials, "settings": show_settings, "credits": show_credits,
		"exit": open_exit_confirm, "adventures": show_champion_first, "continue": ui.resume_adventure, "champions": show_champions, "quests": show_quests}
	var tiles = home_tiles_plan()
	var rail_w = HomeParts.PHONE_RAIL_W if phone else HomeParts.RAIL_W
	_home_rail(page, rail_w, go, tiles)
	var left = rail_w + (20 if phone else 28)
	var right = 20 if phone else 28
	# the top row: the wordmark, then the pills
	var upright = UITheme.upright and phone
	var column = null   # upright: the wordmark, the pills (wrapping) and the picture panel in one column
	if upright:
		column = VBoxContainer.new()
		column.name = "HomeColumn"
		column.add_theme_constant_override("separation", 8)
		page.add_child(column)
		column.anchor_right = 1.0
		column.anchor_bottom = 1.0
		column.offset_left = left - 6
		column.offset_right = -12
		column.offset_top = 8
		column.offset_bottom = -14
	var top = HBoxContainer.new() if not upright else VBoxContainer.new()
	top.name = "HomeTop"
	top.add_theme_constant_override("separation", 20 if not upright else 6)
	if upright:
		column.add_child(top)
	else:
		page.add_child(top)
		top.anchor_right = 1.0
		top.offset_left = left
		top.offset_right = -right
		top.offset_top = 10 if phone else 18
	var logo = _title_logo(top)
	if logo is TextureRect:
		var h = 64.0 if phone else 78.0
		if upright:
			h = 52.0
		logo.custom_minimum_size = Vector2(h * logo.texture.get_width() / float(logo.texture.get_height()), h)
	var pills = HBoxContainer.new() if not upright else HFlowContainer.new()
	if upright:
		pills.add_theme_constant_override("h_separation", 8)
		pills.add_theme_constant_override("v_separation", 8)
	pills.name = "HomePills"
	pills.add_theme_constant_override("separation", 10)
	pills.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(pills)
	_home_pills(pills, go)
	var fill = Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(fill)
	var mark = ui._add_label(top, "%s  %s" % [GameInfo.NAME.to_upper(), ui.VERSION], 12)
	mark.name = "HomeVersion"
	UITheme.heading(mark, 12, UITheme.FAINT, 4, 600)
	mark.autowrap_mode = TextServer.AUTOWRAP_OFF
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mark.visible = menu_group == "" and not upright   # a group's five pills need the room
	if upright:
		fill.queue_free()
		top.remove_child(fill)
	# the big picture panel
	var hero = HomeParts.Hero.new()
	hero.name = "HomeHero"
	hero.art_file = str(tiles[0]["art"])
	if upright:
		hero.size_flags_vertical = Control.SIZE_EXPAND_FILL
		column.add_child(hero)
	else:
		page.add_child(hero)
		hero.anchor_right = 1.0
		hero.anchor_bottom = 1.0
		hero.offset_left = left
		hero.offset_right = -right
		hero.offset_top = (10 + 64 + 12) if phone else (18 + 78 + 18)
		hero.offset_bottom = -(14 if phone else 22)
	_card_fan(hero)
	var fan = hero.get_node_or_null("CardFan")
	if fan != null:
		fan.centre_y = 0.40 if phone else 0.44
		fan.tall = 0.62 if phone else 0.66
		fan.lay_out()
	_hero_words(hero, tiles[0], saved, go)
	if saved == null and wants_tutorial_offer():
		_tutorial_offer(page)
	# One notice at a time in the corner (more would run off a phone screen): a card art or music download in
	# progress, else a new version (it brings its own art and music), else the card art offer, else the music offer.
	var art_busy = pack_busy("art") or pack_busy("music")
	_update_sig = update_signature()
	if wants_update_offer() and not art_busy:
		_update_offer(page)
	elif pack_offer_kind() != "":
		_pack_offer(page, pack_offer_kind())
	var corner = page.get_node_or_null("CornerOffers")
	if corner != null:
		corner.offset_top = -(30 if phone else 44)
		corner.offset_bottom = corner.offset_top
		if phone:
			corner.custom_minimum_size.x = 480
		if upright:   # above PLAY and its words, inside the picture panel
			corner.custom_minimum_size.x = 430
			corner.offset_top = -250
			corner.offset_bottom = -250
	ui.render_count += 1
	# Every visit to the main menu asks quietly whether a newer version is out (when one is due): a phone keeps
	# the game open for days, so asking only at start-up would miss releases.
	if ui.updater != null:
		ui.updater.auto_check(ui.SettingsModel.value(ui.profile.get("settings", {}), "update_check"))

# The rail: Home (this screen), Play, Champions, Quests, the two groups, Battles and Settings, with Exit and the
# version at the bottom. Play, Champions and Quests keep the old tile names (HomeTile*) for tools and tests.
func _home_rail(page, rail_w, go, tiles):
	var phone = UITheme.phone_pages
	var rail = HomeParts.Rail.new()
	rail.name = "HomeRail"
	page.add_child(rail)
	rail.anchor_bottom = 1.0
	rail.offset_left = 0
	rail.offset_right = rail_w
	rail.offset_top = 0
	rail.offset_bottom = 0
	var col = VBoxContainer.new()
	col.name = "HomeRailList"
	col.add_theme_constant_override("separation", 0)
	rail.add_child(col)
	col.anchor_right = 1.0
	col.anchor_bottom = 1.0
	col.offset_top = 2 if phone else 14
	col.offset_bottom = -(2 if phone else 10)
	var h = 62 if phone else 70
	var ready = ui.goals.claimable_count() if ui.goals != null else 0
	var entries = [
		{"name": "Menu_home", "icon": "home", "text": "HOME", "go": go_home, "chosen": menu_group == ""},
		{"name": "Menu_play", "icon": "play", "text": "PLAY", "go": go[tiles[0]["go"]], "tip": tiles[0]["lines"][0]},
		{"name": "HomeTileChampions", "icon": "champions", "text": "CHAMPIONS", "go": go["champions"], "tip": tiles[1]["lines"][0]},
		{"name": "HomeTileQuests", "icon": "quests", "text": "QUESTS", "go": go["quests"], "tip": tiles[2]["lines"][0], "badge": ready}]
	for e in menu_plan():
		if e["key"] in ["tutorial", "exit"]:
			continue   # Tutorial is a pill on Home; Exit sits at the bottom
		entries.append({"name": "Menu_" + e["key"], "icon": e["key"], "text": e["title"], "tip": e.get("tip", ""),
			"go": toggle_menu_group.bind(e["key"]) if e.has("kids") else go[e["key"]], "chosen": menu_group == e["key"]})
	for e in entries:
		_rail_button(col, e, h)
	var gap = Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.custom_minimum_size.y = 0
	col.add_child(gap)
	var ex = _rail_button(col, {"name": "Menu_exit", "icon": "exit", "text": "EXIT", "go": go["exit"], "tip": "Close the game (your progress and your run are saved as you play)"}, h)
	ex.set_meta("back", true)   # the Android back gesture on the home screen asks to leave the game

func go_home():
	menu_group = ""
	show_menu()

func _rail_button(col, e, h) -> Button:
	var b = HomeParts.RailButton.new()
	b.setup_rail(e["icon"], e["text"], h)
	b.name = e["name"]
	b.chosen = e.get("chosen", false)
	b.badge = int(e.get("badge", 0))
	b.tooltip_text = e.get("tip", "") if e.get("tip", "") != "" else e["text"].capitalize()
	b.hover_sound = ui.sfx.bind("hover")
	b.pressed.connect(e["go"])
	b.pressed.connect(ui._click)
	col.add_child(b)
	return b

# The pills along the top: the open group's screens, else Home, Tutorial (with lessons done) and Credits.
func _home_pills(row, go):
	var open = {}
	for e in menu_plan():
		if e.has("kids") and menu_group == e["key"]:
			open = e
	if not open.is_empty():
		for kid in open["kids"]:
			HomeParts.pill(row, kid["title"], go[kid["key"]], false, kid.get("tip", "")).name = "Menu_" + kid["key"]
		return
	HomeParts.pill(row, "HOME", func(): pass, true).name = "PillHome"
	for e in menu_plan():
		if e["key"] == "tutorial":
			var t = HomeParts.pill(row, "TUTORIAL", go["tutorial"], false, e.get("tip", "") + ("  (%s)" % e["caption"] if e.get("caption", "") != "" else ""))
			t.name = "Menu_tutorial"
	HomeParts.pill(row, "CREDITS", go["credits"], false, "Who made the art, music and sounds").name = "PillCredits"

# The words on the big panel, bottom left: what PLAY does, its line, PLAY itself and the run's Abandon.
func _hero_words(hero, tile, saved, go):
	var phone = UITheme.phone_pages
	var v = VBoxContainer.new()
	v.name = "HeroText"
	v.add_theme_constant_override("separation", 4 if phone else 6)
	hero.add_child(v)
	v.anchor_top = 1.0
	v.anchor_bottom = 1.0
	v.offset_left = 26 if phone else 40
	v.offset_bottom = -(18 if phone else 30)
	v.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var kicker = ui._add_label(v, "YOUR ADVENTURE" if saved != null else "ADVENTURES", 13)
	UITheme.heading(kicker, 13 if not phone else 14, UITheme.GOLD, 5, 700)
	var adv_name = ""
	if saved != null:
		adv_name = saved["generated"].get("name", "") if saved.has("generated") else str(db().adventures.get(str(saved.get("adventure", "")), {}).get("name", ""))
	var title = ui._add_label(v, adv_name.to_upper() if adv_name != "" else "CHOOSE YOUR ROAD", 40)
	UITheme.heading(title, 30 if phone else 40, UITheme.GOLD_BRIGHT, 3, 800)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	var upright = UITheme.upright and phone
	if upright:   # the upright home is about 430 wide: the words wrap
		v.anchor_right = 1.0
		v.offset_right = -20
		v.offset_left = 20
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UITheme.heading(title, 26, UITheme.GOLD_BRIGHT, 2, 800)
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	title.add_theme_constant_override("shadow_offset_y", 3)
	var said = tile["lines"][0]
	if saved != null and adv_name != "" and said.begins_with(adv_name + "  -  "):
		said = said.substr(adv_name.length() + 5)   # the title already names the adventure
	var line = ui._add_label(v, said if saved != null else "Pick a place on the world map and set out with your champion", 15, UITheme.TEXT)
	line.autowrap_mode = TextServer.AUTOWRAP_OFF if not upright else TextServer.AUTOWRAP_WORD_SMART
	if not phone:
		var adv = ui.profile["adventures"]
		var stats = ui._add_label(v, "Adventures won %d   -   Battles won %d   -   Relics %d" % [adv["won"], ui.profile["wins"], _relic_count()], 12, UITheme.DIM)
		stats.autowrap_mode = TextServer.AUTOWRAP_OFF
	if ui.message != "":
		ui._add_label(v, ui.message, 14, UITheme.GOLD)
	if not ui.content_problems.is_empty():
		ui._add_label(v, "%d custom entr%s left out because of problems. Open Packs or the studio to see them." % [ui.content_problems.size(),
			"y" if ui.content_problems.size() == 1 else "ies"], 13, UITheme.GOLD)
	var gap = Control.new()
	gap.custom_minimum_size.y = 6 if phone else 10
	v.add_child(gap)
	var row = HBoxContainer.new() if not upright else VBoxContainer.new()   # (upright: Abandon goes under PLAY)
	row.add_theme_constant_override("separation", 18 if not upright else 4)
	v.add_child(row)
	var play = ui._add_button(row, tile["title"] if saved != null else "PLAY", go[tile["go"]])
	play.name = tile["name"]
	HomeParts.gold_button(play)
	play.custom_minimum_size = Vector2(250, 60) if phone else Vector2(280, 64)
	play.add_theme_font_size_override("font_size", 22 if phone else 24)
	var f = UITheme.display(800, 4)
	if f != null:
		play.add_theme_font_override("font", f)
	play.tooltip_text = tile["lines"][0]
	if saved != null:
		var ab = ui._add_button(row, "Abandon this run", ui.ask_abandon_run)
		ab.name = "AbandonRun"
		ab.flat = true
		ab.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ab.add_theme_font_size_override("font_size", UITheme.fs(13))
		ab.add_theme_color_override("font_color", UITheme.DIM)

# The home list (pure data, tested): [{key, title, caption, tip, kids}]. Entries with kids are groups that open in
# place (menu_group); the rest go straight to their screen.
var menu_group = ""

func menu_plan() -> Array:
	var lesson_ids = ui.Tutorial.lessons().map(func(l): return l["id"])
	if not ui.Tutorial.guided().is_empty():
		lesson_ids.append(ui.Tutorial.guided()["id"])
	var lessons_done = lesson_ids.filter(func(id): return ui.profile.get("tutorials", {}).has(id)).size()
	var n = ui.packs.pack_ids().size() if ui.packs != null else 0
	var cache = _cache_caption()
	var plan = [
		{"key": "collection", "title": "COLLECTION", "caption": "Cards, Pets, Treasures, Codex, Weekly Cache" + (("  -  " + cache) if cache != "" else ""),
			"tip": "Every card and the deckbuilder, your treasures, the Codex of everything in the game, and the Weekly Cache",
			"kids": [{"key": "cards", "title": "CARDS", "tip": "Every card with filters, and the deckbuilder for your own decks"},
				{"key": "pets", "title": "PETS", "tip": "Your pets: wear one, pet it, and adopt new ones with Pet Treats"},
				{"key": "treasures", "title": "TREASURES", "tip": "The Treasure Vault: every treasure you won from bosses, and where they level up to 10"},
				{"key": "codex", "title": "CODEX", "tip": "Every card, keyword, relic, power, boss and region, with lore and where to find each one"},
				{"key": "cache", "title": "WEEKLY CACHE", "tip": "The Weekly Cache: it fills as you play this week and opens when the week turns over"}]},
		{"key": "battles", "title": "BATTLES", "tip": "Play local, champion puzzles, simulation, tournaments, history of past battles, set battles"},
		{"key": "create", "title": "CREATE", "caption": "Studio, Sandbox, Packs" + (("  -  %d installed" % n) if n > 0 else ""),
			"tip": "Make your own content, test anything in the sandbox, and manage content packs",
			"kids": [{"key": "studio", "title": "STUDIO", "tip": "Make your own cards, powers, relics, decks, battles and champions"},
				{"key": "sandbox", "title": "SANDBOX", "tip": "Battle lab with every testing tool, and a separate profile with everything unlocked"},
				{"key": "packs", "title": "PACKS", "tip": "Install, enable, order and back up content packs"}]},
		{"key": "tutorial", "title": "TUTORIAL", "caption": "" if lessons_done == 0 or lessons_done >= lesson_ids.size() else "%d of %d lessons done" % [lessons_done, lesson_ids.size()],
			"tip": "A guided first adventure, short lessons (mana, attacking, blocking, spells, keywords, champions, a first battle) and a tour of the Adventure page"},
		{"key": "settings", "title": "SETTINGS", "tip": "Reward profile, display, sound and battle options"},
		{"key": "exit", "title": "EXIT", "tip": "Close the game (your progress and your run are saved as you play)"}]
	return plan

func toggle_menu_group(key):
	menu_group = "" if menu_group == key else key
	show_menu()

# Leaving the game: a small panel over the home screen, never an OS dialog. EXIT GAME saves and quits (on PC and
# on phones alike); STAY is its back button, so the back gesture closes it again.
func open_exit_confirm():
	var old = ui.screen_root.find_child("ExitConfirm", true, false)
	if old != null and old.visible:
		return
	var shade = ColorRect.new()
	shade.name = "ExitConfirm"
	shade.color = Color(0.0, 0.0, 0.02, 0.7)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in [SIDE_LEFT, SIDE_TOP]:
		shade.set_offset(side, -60.0)   # over the screen's edge margins too
	for side in [SIDE_RIGHT, SIDE_BOTTOM]:
		shade.set_offset(side, 60.0)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.z_index = 50
	ui.screen_root.add_child(shade)
	var centre = CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(centre)
	var box = PanelContainer.new()
	box.add_theme_stylebox_override("panel", UITheme.glow_box(Color(0.03, 0.04, 0.12, 0.98), UITheme.GOLD, Color(UITheme.GOLD, 0.25), 1, 12, 22))
	centre.add_child(box)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	box.add_child(v)
	var h = ui._add_label(v, "LEAVE %s?" % GameInfo.NAME.to_upper(), 20)
	UITheme.heading(h, 20, UITheme.GOLD, 4, 700)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var t = ui._add_label(v, "Your progress and your run are saved.", 14, UITheme.DIM)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	var stay = ui._add_button(row, "STAY", func():
		shade.queue_free()
		shade.visible = false)
	stay.name = "ExitStay"
	stay.set_meta("back", true)
	stay.custom_minimum_size = Vector2(140, 44)
	var leave = ui._add_button(row, "EXIT GAME", ui.quit_game)
	leave.name = "ExitGame"
	UITheme.primary(leave)
	leave.custom_minimum_size = Vector2(160, 44)
	ui._click()

# The home screen's picture tiles: one big tile for playing (Continue when a run is saved) and two beside each
# other under it, Champions and Quests. They go where the list beside them goes; the list stays the full menu.
const HOME_TILE_X = 600
func home_tiles_plan() -> Array:
	var saved = ui.saves.load_run(ui.PROFILE)
	var adv_id = ""
	if saved != null and db().adventures.has(str(saved.get("adventure", ""))):
		adv_id = str(saved["adventure"])
	elif not db().adventures.is_empty():
		var ids = db().adventures.keys()
		ids.sort()
		adv_id = "base:adv_ashen_road" if db().adventures.has("base:adv_ashen_road") else ids[0]
	var champ_card = ""
	if saved != null and db().cards.has(str(saved.get("champion", ""))):
		champ_card = str(saved["champion"])
	else:
		var champs = db().champions.keys()
		champs.sort()
		for id in champs:
			if db().cards.has(db().champions[id].get("card", "")) and prog().is_unlocked(id):
				champ_card = db().champions[id]["card"]
				break
	var ready = ui.goals.claimable_count() if ui.goals != null else 0
	var play_line = "Choose a road and a champion"
	if saved != null:
		var adv_name = saved["generated"].get("name", "") if saved.has("generated") else str(db().adventures.get(adv_id, {}).get("name", ""))
		play_line = "%s  -  Nexus %d/%d  -  %d gold" % [adv_name, int(saved.get("nexus", 0)), int(saved.get("max_nexus", 0)), int(saved.get("gold", 0))]
		if not ui.missing_content(saved).is_empty():
			play_line = "Needs content that is not loaded: enable its pack to continue"
	var quest_line = "Legend %d" % (ui.goals.legend_level() if ui.goals != null else 1)
	if ready > 0:
		quest_line += "  -  %d ready to claim" % ready
	var looks = ui.cosmetics().unseen().size() if ui.cosmetics() != null else 0
	if looks > 0:
		quest_line += "  -  %d new cosmetic%s" % [looks, "" if looks == 1 else "s"]
	return [
		{"name": "HomeTilePlay", "title": "CONTINUE" if saved != null else "ADVENTURE",
			"lines": [play_line],
			"art": _play_art(saved, adv_id), "go": "continue" if saved != null else "adventures"},
		{"name": "HomeTileChampions", "title": "CHAMPIONS", "lines": ["Levels, stars and relics"],
			"art": db().art_file(champ_card) if champ_card != "" else "", "go": "champions"},
		{"name": "HomeTileQuests", "title": "QUESTS", "lines": [quest_line],
			"art": ArtFolder.find("backgrounds", "starweald"), "go": "quests"}]

# The big home picture: the saved run's adventure, else the painted world map the Play button opens.
func _play_art(saved, adv_id) -> String:
	if saved == null:
		var m = ArtFolder.find("maps", "base_world")
		if m != "":
			return m
	return ArtFolder.find("adventures", adv_id) if adv_id != "" else ""

# Three cards floating on the right of the home screen, as astralab shows them: the featured champion in the
# middle, its champion spell tilted on the left and its levelled form tilted on the right, each drifting slowly
# (9 s loops, 3 s apart). Pure looks: the cards take no clicks.
func home_fan_cards() -> Array:
	var champ = ""
	var saved = ui.saves.load_run(ui.PROFILE)
	if saved != null and db().cards.has(str(saved.get("champion", ""))):
		champ = str(saved["champion"])
	else:
		var ids = []
		for id in db().champions:
			var card = str(db().champions[id].get("card", ""))
			if db().cards.has(card) and prog().is_unlocked(id) and ui.db.art_file(card) != "":
				ids.append(card)
		ids.sort()
		if not ids.is_empty():
			# a different champion each day keeps the home screen fresh
			champ = ids[int(ui.local_now() / 86400.0) % ids.size()]
	if champ == "":
		return []
	var spell = ""
	for id in db().cards:
		if str(db().cards[id].get("champion_spell_of", "")) == champ:
			spell = id
			break
	var forms = preload("res://src/content/card_forms.gd").chain(db(), champ)
	var level2 = forms[1]["id"] if forms.size() > 1 else ""
	var out = []
	for id in [spell, champ, level2]:
		if id != "" and db().cards.has(id):
			out.append(id)
	return out

func _card_fan(page):
	var ids = home_fan_cards()
	if ids.is_empty():
		return
	var fan = CardFan.new()
	fan.name = "CardFan"
	fan.set_anchors_preset(Control.PRESET_FULL_RECT)
	fan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fan.drift = ui.is_inside_tree() and ui.effects_level() != "off"
	page.add_child(fan)
	for i in range(ids.size()):
		var w = ui.CardWidget.new()
		w.setup(ui._card_info(ids[i]))
		w.mouse_filter = Control.MOUSE_FILTER_IGNORE
		w.set_meta("fan_slot", i - (ids.size() - 1) / 2.0)   # -1 left, 0 middle, 1 right
		fan.add_child(w)
	# the middle card on top
	if ids.size() == 3:
		fan.move_child(fan.get_child(1), 2)
	fan.lay_out()

class CardFan extends Control:
	const DRIFT_S = 9.0
	var drift = false
	var centre_y = 0.50   # the fan's middle, as a share of its height (the phone home lifts it above the notices)
	var tall = 0.46       # card height as a share of the fan's height
	var _t = 0.0
	func _ready():
		resized.connect(lay_out)
		set_process(drift)
	func lay_out():
		var cards = get_children()
		var n = cards.size()
		if n == 0 or size.y <= 0:
			return
		var h = min(size.y * tall, size.x * 0.20 * 1.4)
		var w = h / 1.4
		var centre = Vector2(size.x * 0.68, size.y * centre_y)
		for i in range(n):
			var c = cards[i]
			var side = float(c.get_meta("fan_slot", 0.0))
			var scale_by = 1.0 if side == 0 else 0.86
			var cs = Vector2(w, h) * scale_by
			c.custom_minimum_size = cs
			c.size = cs
			c.pivot_offset = cs / 2.0
			c.set_meta("home_pos", centre + Vector2(side * w * 0.80, abs(side) * h * 0.06) - cs / 2.0)
			c.set_meta("home_rot", deg_to_rad(side * 13.0))
			c.position = c.get_meta("home_pos")
			c.rotation = c.get_meta("home_rot")
	func _process(delta):
		_t += delta
		var i = 0
		for c in get_children():
			if not c.has_meta("home_pos"):
				continue
			var k = c.get_meta("home_rot")
			var phase = TAU * (_t / DRIFT_S) + (float(c.get_meta("fan_slot", 0.0)) + 1.0) * TAU / 3.0
			c.position = c.get_meta("home_pos") + Vector2(0, sin(phase) * 7.0)
			c.rotation = c.get_meta("home_rot") + deg_to_rad(sin(phase + 0.8) * 1.2)
			i += 1

func _home_tiles(page):
	var plan = home_tiles_plan()
	# Play starts champion first (Thomas, 2026-12-06): the champion, then its Journey or any adventure
	var go = {"continue": ui.resume_adventure, "adventures": show_champion_first, "champions": show_champions, "quests": show_quests}
	var spots = [Rect2(HOME_TILE_X, 120, 560, 250), Rect2(HOME_TILE_X, 386, 272, 190), Rect2(HOME_TILE_X + 288, 386, 272, 190)]
	for i in range(plan.size()):
		var p = plan[i]
		var tile = ArtTile.new()
		tile.name = p["name"]
		tile.setup(p["title"], p["lines"], p["art"])
		tile.position = spots[i].position
		tile.size = spots[i].size
		tile.custom_minimum_size = spots[i].size
		tile.pressed.connect(go[p["go"]])
		tile.pressed.connect(ui._click)
		page.add_child(tile)

# Sits a footer control on the bottom edge of its parent, however tall the screen is (phones keep the bottom
# edge clear of rounded corners, so the page is shorter there).
func _pin_bottom(c, x):
	c.anchor_top = 1.0
	c.anchor_bottom = 1.0
	c.offset_left = x
	c.offset_right = x
	c.offset_top = 0
	c.offset_bottom = 0
	c.grow_horizontal = Control.GROW_DIRECTION_END   # grows right and up to its own size from that corner
	c.grow_vertical = Control.GROW_DIRECTION_BEGIN

# The same from the right edge (astralab keeps Credits in the bottom right corner).
func _pin_bottom_right(c, from_right):
	_pin_bottom(c, 0)
	c.anchor_left = 1.0
	c.anchor_right = 1.0
	c.offset_left = -from_right
	c.offset_right = -from_right
	c.grow_horizontal = Control.GROW_DIRECTION_BEGIN

# ---------- codex ----------
var codex_screen = null

func show_codex():
	if codex_screen == null:
		codex_screen = load(CODEX_SCREEN).new(ui)
	codex_screen.show()

# Builds the Codex's index on a worker thread while the player is on the home menu (only in the running game).
var _codex_warm_asked = false
func _warm_codex_later():
	if _codex_warm_asked or not ui.is_inside_tree():
		return
	_codex_warm_asked = true
	ui.get_tree().create_timer(4.0).timeout.connect(func():
		if codex_screen == null:
			codex_screen = load(CODEX_SCREEN).new(ui)
		codex_screen.prewarm())

# ---------- weekly cache ----------
var cache_screen = null

var treasure_ui = null
func treasures():
	if treasure_ui == null:
		treasure_ui = load(TREASURE_UI).new(ui, self)
	return treasure_ui

func show_treasures():
	treasures().show_vault()

func show_cache():
	if cache_screen == null:
		cache_screen = load(CACHE_SCREEN).new(ui, self)
	cache_screen.show()

func _cache_caption():
	if ui.goals == null:
		return ""
	var v = ui.vault()
	v.refresh(ui.local_now())
	var waiting = v.sealed().size() + v.pending().size()
	if waiting > 0:
		return "%d ready to open" % waiting
	return "Tier %d  -  %d embers" % [v.tier(), v.points()] if v.points() > 0 else ""

func _relic_count():
	var n = 0
	for id in ui.profile["relics"]:
		n += int(ui.profile["relics"][id])
	return n

# ---------- adventure selection ----------
# PoC (2026-12-08): adventures are chosen on the painted world map (src/ui/world_map.gd); the old picture list and
# its By champion / Adventures / Modes tabs are gone. Callers that still say "the adventure list" land on the map.
func show_adventures():
	world_map().open()

# Adventure on the home menu (and "Start a new adventure"): the Adventures page (painted world map) on the champion
# played last (src/ui/world_map.gd).
func show_champion_first():
	world_map().open()

# ---------- game modes ----------
const MODE_ART = {"random": "spell", "daily": "unit", "weekly": "champion", "monthly": "relic", "boss_rush": "landmark", "endless": "equipment",
	"draft": "spell", "double": "champion", "nightmare_week": "landmark", "trial": "relic", "world": "landmark", "ladder": "champion"}

# A painted picture per mode kind, reused from the screen backgrounds (art/backgrounds/<id>.jpg); a mode can name its own with "art".
const MODE_PICTURE = {"random": "thornwild", "daily": "starweald", "weekly": "iron_dominion", "monthly": "saltspire",
	"boss_rush": "cinderholt", "endless": "rift_below", "draft": "hollowfen", "double": "crimson_reach",
	"nightmare_week": "nightmare", "trial": "frostmere", "ladder": "beyond_spine_climb"}

static func mode_picture(m) -> String:
	var id = str(m.get("art", MODE_PICTURE.get(m.get("kind", ""), "menu")))
	return ArtFolder.find("backgrounds", id)

func show_modes():
	ui.screen = "modes"
	var page = _header("Game modes", true, show_champion_first)
	_run_notice(page)
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	var list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 12)
	scroll.add_child(list)
	var now = ui.local_now()
	for id in ui.modes.order():
		var m = db().modes[id]
		var why = ui.modes.why_locked(id, now)
		var panel = PanelContainer.new()
		panel.name = "Mode_" + id.replace(":", "_")
		panel.add_theme_stylebox_override("panel", UITheme.glass())
		list.add_child(panel)
		var up = upright_pages()   # 600 wide: the picture over the words
		var row = HBoxContainer.new() if not up else VBoxContainer.new()
		row.add_theme_constant_override("separation", 20 if not up else 8)
		panel.add_child(row)
		var art = ui.CardWidget.new()
		art.name = "ModeArt"
		art.custom_minimum_size = Vector2(240, 150) if not up else Vector2(0, 150)
		art.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		art.setup({"art_only": true, "id": id, "kind": MODE_ART.get(m.get("kind", ""), "unit"), "art_file": mode_picture(m)})
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.dim = why != ""
		row.add_child(art)
		var col = VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 5)
		row.add_child(col)
		UITheme.upright_wrap(UITheme.heading(ui._add_label(col, m["name"].to_upper(), 24), 24 if not up else 20, UITheme.GOLD, 4 if not up else 2, 700))
		var meta = HBoxContainer.new() if not up else HFlowContainer.new()
		meta.add_theme_constant_override("separation", 14)
		col.add_child(meta)
		meta.add_child(StarRow.make(int(m.get("difficulty", 2)), 5))
		var key = ui.modes.period_key(id, now)
		var tag = "New map every run"
		match m.get("seed", ""):
			"day":
				tag = "Today's map: " + key
			"week":
				tag = "This week's %s, new in %s" % ["Nightmare" if m.get("kind", "") == "nightmare_week" else "map", _duration(ui.modes.seconds_left(id, now))]
			"month":
				tag = "This month's %s, new in %s" % ["ladder" if m.get("kind", "") == "ladder" else "trial", _duration(ui.modes.seconds_left(id, now))]
		ui._add_label(meta, tag, 13, UITheme.DIM)
		ui._add_label(col, m.get("description", ""), 14)
		# World adventures: the chapters in order, the checkpoints and the reward for finishing.
		if m.get("kind", "") == "world":
			var names = []
			for i in range(m.get("chapters", []).size()):
				var aid = m["chapters"][i]
				names.append("%d. %s" % [i + 1, db().adventures.get(aid, {}).get("name", aid)])
			ui._add_label(col, "Chapters:  " + "   ".join(PackedStringArray(names)), 13, UITheme.GOLD_DIM)
			ui._add_label(col, "Checkpoints: %d   -   Nexus heals %d between chapters" % [int(m.get("checkpoints", 1)), int(m.get("chapter_heal", 10))], 13, UITheme.DIM)
		# Champion Ladder: this month's rung, losses and next milestone, and the best month so far.
		if m.get("kind", "") == "ladder":
			var ls = Ladder.state(ui.modes.record(id), key)
			ui._add_label(col, Ladder.summary(m, ls), 13, UITheme.GOLD_DIM).name = "LadderLine"
			var lb = ui.modes.record(id).get("ladder_best", {})
			if not lb.is_empty():
				ui._add_label(col, "Best month: rung %d with %d loss%s (%s)" % [int(lb.get("rung", 0)), int(lb.get("losses", 0)), "" if int(lb.get("losses", 0)) == 1 else "es", str(lb.get("key", ""))], 12, UITheme.DIM)
		# What this period's seed picked: the Nightmare, the enemy twist and the rule twists.
		if why == "" and m.get("seed", "") != "":
			var built = ui.modes.build(id, now, 1)
			var adv = built["adventure"]
			if m.get("kind", "") == "nightmare_week" and adv.has("source"):
				ui._add_label(col, "This week: " + adv["name"], 13, UITheme.GOLD_DIM)
			for pw in built["opts"].get("enemy_powers", []):
				ui._add_label(col, "Enemies: " + str(db().ability_source(pw)["text"]), 13, UITheme.DIM)
			for t in built["twists"]:
				ui._add_label(col, "%s: %s" % [t["name"], ui.modes.twist_text(t)], 13, UITheme.DIM)
		var rec = ui.modes.record(id)
		var best = rec.get("best", {})
		if not best.is_empty():
			var line = "Best: "
			if m.get("kind", "") == "endless":
				line += "floor %d" % int(best.get("floor", 1))
			elif m.get("kind", "") == "world" and not best.get("won", false):
				line += "reached chapter %d" % int(best.get("floor", 1))
			else:
				line += ("won" if best.get("won", false) else "%d battles won" % int(best.get("battles", 0)))
			if db().champions.has(best.get("champion", "")):
				line += " with " + db().champions[best["champion"]]["name"]
			line += "   -   played %d time(s)" % int(rec.get("played", 0))
			ui._add_label(col, line, 12, UITheme.GOLD_DIM)
		var scores = ui.modes.high_scores(id)
		if not scores.is_empty():
			var sline = "High score: %d" % int(scores[0]["score"])
			if m.get("seed", "") != "":
				var today = ui.modes.high_scores(id, key)
				sline += "   -   %s: %s" % ["Today" if m.get("seed", "") == "day" else "This period", str(int(today[0]["score"])) if not today.is_empty() else "not played yet"]
			ui._add_label(col, sline, 12, UITheme.GOLD_DIM).name = "HighScoreLine"
		var foot = HBoxContainer.new()
		foot.add_theme_constant_override("separation", 14)
		col.add_child(foot)
		if not scores.is_empty():
			ui._add_button(foot, "High scores", show_high_scores.bind(id)).name = "HighScores"
		if why == "":
			UITheme.primary(ui._add_button(foot, "Choose champion", show_adventure_champions.bind("", id)))
			if int(m.get("attempts", 0)) > 0:
				var left = int(m["attempts"]) - (int(rec.get("attempts", 0)) if rec.get("key", "") == key else 0)
				ui._add_label(foot, "%d attempt%s left" % [left, "" if left == 1 else "s"], 12, UITheme.DIM)
		else:
			UITheme.heading(ui._add_label(col, "LOCKED  -  " + why, 13), 13, UITheme.FAINT, 2, 700)
	ui.render_count += 1

# A run in progress blocks a new one: say so above the modes with a way back into it, before a champion is picked.
func _run_notice(page):
	var saved = ui.saves.load_run(ui.PROFILE)
	if saved == null:
		return
	var panel = PanelContainer.new()
	panel.name = "RunInProgressNotice"
	panel.add_theme_stylebox_override("panel", UITheme.glass(false, 8))
	page.add_child(panel)
	var row = HBoxContainer.new() if not upright_pages() else VBoxContainer.new()
	row.add_theme_constant_override("separation", 14 if not upright_pages() else 6)
	panel.add_child(row)
	var what = ui.saved_run_name(saved)
	var l = ui._add_label(row, "You are on an adventure%s. Finish or abandon it before you start a mode." % ((": " + what) if what != "" else ""), 14, UITheme.GOLD)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var b = ui._add_button(row, "Continue it", ui.resume_adventure)
	b.name = "ContinueRun"
	UITheme.primary(b)

# A mode's high-score table (src/adventure/modes.gd), best first, stored on this device.
func show_high_scores(mode_id):
	ui.screen = "high_scores"
	var m = db().modes[mode_id]
	var page = _header(m["name"] + "  -  High scores", true, show_modes)
	var now = ui.local_now()
	var key = ui.modes.period_key(mode_id, now)
	UITheme.caption(ui._add_label(page, "YOUR BEST %d RUNS ON THIS DEVICE" % ui.modes.TABLE_SIZE, 13))
	ui._add_label(page, "Score: 100 per battle won, more for elites, bosses and secret bosses, 50 per flawless win, 1000 for finishing plus 10 per Nexus left, 800 per extra floor; then +10% per point of curse heat.", 12, UITheme.DIM)
	var panel = PanelContainer.new()
	panel.name = "ScoreTable"
	panel.add_theme_stylebox_override("panel", UITheme.glass())
	page.add_child(panel)
	var grid = GridContainer.new()
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 6)
	panel.add_child(grid)
	for h in ["#", "SCORE", "CHAMPION", "RESULT", "HEAT", "DATE", "SECRETS"]:
		UITheme.heading(ui._add_label(grid, h, 12), 12, UITheme.GOLD_DIM, 2, 700)
	var table = ui.modes.high_scores(mode_id)
	for i in range(table.size()):
		var e = table[i]
		var mine = key != "" and str(e.get("key", "")) == key
		var colour = UITheme.GOLD_BRIGHT if mine else UITheme.TEXT
		ui._add_label(grid, str(i + 1), 14, colour)
		ui._add_label(grid, str(int(e.get("score", 0))), 14, colour)
		var who = db().champions.get(e.get("champion", ""), {}).get("name", "?")
		if db().champions.has(e.get("second", "")):
			who += " + " + db().champions[e["second"]]["name"]
		ui._add_label(grid, who, 13, colour)
		var res = "won" if e.get("won", false) else "%d battles" % int(e.get("battles", 0))
		if int(e.get("floor", 1)) > 1:
			res += ", floor %d" % int(e["floor"])
		ui._add_label(grid, res, 13, colour)
		ui._add_label(grid, str(int(e.get("heat", 0))), 13, colour)
		ui._add_label(grid, str(e.get("key", "")) if str(e.get("key", "")) != "" else "-", 13, colour)
		ui._add_label(grid, str(int(e.get("secrets", 0))), 13, colour)
	if table.is_empty():
		ui._add_label(page, "No runs yet.", 14, UITheme.DIM)
	elif key != "":
		ui._add_label(page, "Gold rows are from this period's map.", 12, UITheme.DIM)
	ui.render_count += 1

static func _sorted(list):
	var out = list.duplicate()
	out.sort()
	return out

# Easiest first; Nightmare versions after the normal ones.
func adventure_order():
	var ids = db().adventures.keys()
	ids.sort_custom(func(a, b):
		var x = db().adventures[a]
		var y = db().adventures[b]
		var kx = [1 if x.get("nightmare", false) else 0, int(x.get("difficulty", 1)), a]
		var ky = [1 if y.get("nightmare", false) else 0, int(y.get("difficulty", 1)), b]
		return kx < ky)
	return ids

# Champion choice for an adventure, or for a game mode when `mode_id` is set (every champion can play a mode).
# Double-champion modes ask twice: `first` holds the champion already picked.
func show_adventure_champions(adv_id, mode_id = "", first = ""):
	ui.screen = "adventure_champions"
	var offers = mode_id != "" and int(db().modes[mode_id].get("champion_offers", 0)) > 0
	var ladder = mode_id != "" and db().modes[mode_id].get("kind", "") == "ladder"   # only champions with climbs left
	var adv = db().adventures[adv_id] if mode_id == "" else {"name": db().modes[mode_id]["name"], "champions": _sorted(ui.mode_champions(mode_id) if offers or ladder else db().champions.keys())}
	var double = mode_id != "" and db().modes[mode_id].get("kind", "") == "double"
	# A normal adventure with "Travel as a duo" on asks for a partner after the first champion.
	if mode_id == "" and (duo_on or first != ""):
		double = true
	ui.message = ""
	var page = _header(adv["name"], true, show_adventures if mode_id == "" else show_modes)
	var prompt = "CHOOSE YOUR CHAMPION"
	if double:
		prompt = "CHOOSE YOUR FIRST CHAMPION" if first == "" else "CHOOSE A SECOND CHAMPION TO JOIN %s" % db().champions[first]["name"].to_upper()
	elif offers:
		prompt = "THE ROAD OFFERS %d CHAMPIONS: CHOOSE ONE" % adv["champions"].size()
	elif ladder:
		prompt = "CHOOSE A CHAMPION TO CLIMB: EACH CLIMBS %d TIMES A MONTH" % Ladder.cfg(db().modes[mode_id])["uses"]
	_run_options(page, adv_id, mode_id, first)
	UITheme.upright_wrap(UITheme.caption(ui._add_label(page, prompt, 13)))
	var all = db().adventure_champions(adv).filter(func(c): return c != first)
	var flow = HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", 16)
	flow.add_theme_constant_override("v_separation", 12)
	var count = null
	if all.size() > 6:   # a short offer (draft modes) needs no search
		count = _champion_filter_bar(page, all, _fill_adventure_champions.bind(flow, all, adv_id, mode_id, first, double))
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	scroll.add_child(flow)
	pick_count = count
	_fill_adventure_champions(flow, all, adv_id, mode_id, first, double)
	ui.render_count += 1

var pick_count = null    # "N of M champions" on the adventure champion choice
var pick_flow = null     # its card list (tests read it)

func _fill_adventure_champions(flow, all, adv_id, mode_id, first, double):
	if not is_instance_valid(flow):
		return
	pick_flow = flow
	for k in flow.get_children():
		flow.remove_child(k)
		k.queue_free()
	var ids = shown_champions(all) if pick_count != null else all
	if pick_count != null:
		_count_line(pick_count, ids.size(), all.size())
	var slot_h = 184 + 22 + (34 if double and first != "" else 0)
	for champ in ids:
		LazyList.slot(flow, Vector2(132, slot_h), _adventure_champion_card.bind(champ, adv_id, mode_id, first, double))
	if ids.is_empty():
		ui._add_label(flow, "No champion matches. Clear the search or filters.", 13, UITheme.DIM)

# One champion on the adventure champion choice (built when it scrolls into view, see LazyList).
func _adventure_champion_card(slot, champ, adv_id, mode_id, first, double):
	var why = prog().why_locked(champ)
	var c = db().champions[champ]
	var holder = VBoxContainer.new()
	holder.add_theme_constant_override("separation", 2)
	slot.add_child(holder)
	# picking a champion sets out at once (2.6 playtest; the setup page only opens when it can't); a duo asks for the partner first
	var go = open_setup.bind(adv_id, mode_id, champ, "")
	if double and first == "":
		go = show_adventure_champions.bind(adv_id, mode_id, champ)
	elif double:
		go = open_setup.bind(adv_id, mode_id, first, champ)
	# a portrait with level and stars (PoC feel part 5); the full card opens with the card view
	var w = ChampionPortrait.new().setup(c["name"], db().art_file(c["card"]), prog().level(champ), prog().stars(champ), why != "").with_region(str(c.get("region", "")))
	prestige_portrait(w, champ)
	w.name = "Portrait_" + champ.replace(":", "_")
	w.set_meta("zoom_card", c["card"])
	w.pressed.connect(go)
	holder.add_child(w)
	w.tooltip_text = (("Start as %s" % c["name"]) if why == "" else why) + "\n" + champion_summary(champ)
	var lv_text = ("LEVEL %d" % prog().level(champ)) if why == "" else "LOCKED"
	if why == "" and mode_id != "" and db().modes[mode_id].get("kind", "") == "ladder":
		var m = db().modes[mode_id]
		lv_text += "  -  %d LEFT" % Ladder.uses_left(m, Ladder.state(ui.modes.record(mode_id), ui.modes.period_key(mode_id, ui.local_now())), champ)
	var lv = ui._add_label(holder, lv_text, 11)
	UITheme.heading(lv, 11, UITheme.GOLD_DIM if why == "" else UITheme.FAINT, 2, 700)
	lv.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Choosing a partner: the duo bonus this pair would get (named pairs stand out).
	if double and first != "":
		var duo = RunExtras.duo_for(db(), first, champ)
		if duo != null:
			var named = duo.has("champions")
			var dl = ui._add_label(holder, ("PAIR: " if named else "") + str(duo["name"]).to_upper(), 10)
			UITheme.heading(dl, 10, UITheme.GOLD_BRIGHT if named else UITheme.DIM, 1, 700)
			dl.name = "DuoBonus"
			dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			dl.custom_minimum_size.x = 132
			dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			w.tooltip_text += "\nDuo bonus - %s: %s" % [duo["name"], _duo_text(duo)]

func open_setup(adv_id, mode_id, champ, second):
	adventure_setup().set_out(adv_id, mode_id, champ, second, chosen_curses)

# A champion's gameplan in a few lines (hover or long-press on the adventure champion choice).
func champion_summary(champ) -> String:
	var lines = []
	var style = ChampionFilters.playstyle(db(), champ)
	if style != "":
		lines.append("%s: %s" % [ChampionFilters.label_of(style), ChampionFilters.hint_of(style)])
	for step in ChampionGuide.level_steps(db(), champ).slice(0, 2):
		lines.append("Level %d: %s" % [step["level"], step["text"]])
	var names = ChampionGuide.keywords(db(), champ).slice(0, 5).map(func(k): return k["name"])
	if not names.is_empty():
		lines.append("Keywords: " + ", ".join(PackedStringArray(names)))
	return "\n".join(PackedStringArray(lines))

# ---------- run options: curses and a partner champion (src/adventure/run_extras.gd) ----------
var chosen_curses = []   # curse ids for the next run (kept between screens)
var duo_on = false       # normal adventures: choose a partner after the first champion
var curses_open = false  # the curse list is shown

func _run_options(page, adv_id, mode_id, first):
	if db().curses.is_empty() and mode_id != "":
		return
	var won = int(ui.profile.get("adventures", {}).get("won", 0))
	chosen_curses = RunExtras.valid_curses(db(), chosen_curses, won)
	var panel = PanelContainer.new()
	panel.name = "RunOptions"
	panel.add_theme_stylebox_override("panel", UITheme.glass(false, 8))
	page.add_child(panel)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	var refresh = func(): show_adventure_champions(adv_id, mode_id, first)
	if not db().curses.is_empty():
		var heat = RunExtras.heat(db(), chosen_curses)
		var pct = RunExtras.reward_percent(heat, prog().economy().get("curses", {}))
		var label = "Curses (optional)" if chosen_curses.is_empty() else "Curses: %d, heat %d, +%d%% rewards" % [chosen_curses.size(), heat, pct]
		var b = ui._add_button(row, label + ("  (hide)" if curses_open else "  (show)"), func():
			curses_open = not curses_open
			refresh.call())
		b.name = "CursesToggle"
		b.tooltip_text = "Optional curses make the run harder. Each point of heat adds to the XP and rewards the run pays, and cursed runs earn extra gold per battle won."
		UITheme.chip(b, not chosen_curses.is_empty())
		var best = prog().best_heat(mode_id if mode_id != "" else adv_id)
		if best > 0:
			ui._add_label(row, "Best heat won here: %d" % best, 12, UITheme.GOLD_DIM)
	if mode_id == "" and first == "":
		var duo = CheckButton.new()
		duo.name = "DuoToggle"
		duo.text = "Travel as a duo"
		duo.button_pressed = duo_on
		duo.tooltip_text = "Choose a partner champion too: its signature cards join your deck, some pairs get a special bonus, and the partner earns half the XP."
		duo.toggled.connect(func(on):
			duo_on = on
			refresh.call())
		row.add_child(duo)
	if curses_open and not db().curses.is_empty():
		var flow = HFlowContainer.new()
		flow.name = "CurseList"
		flow.add_theme_constant_override("h_separation", 8)
		flow.add_theme_constant_override("v_separation", 6)
		v.add_child(flow)
		for id in RunExtras.curse_ids(db()):
			var c = db().curses[id]
			var on = chosen_curses.has(id)
			var why = "" if on else RunExtras.why_not_curse(db(), id, chosen_curses, won)
			var cb = Button.new()
			cb.name = "Curse_" + id.replace(":", "_")
			cb.toggle_mode = true
			cb.button_pressed = on
			cb.text = "%s  %s" % [c["name"], "*".repeat(int(c.get("heat", 1)))]
			cb.tooltip_text = "%s\nHeat %d.%s" % [c.get("text", ""), int(c.get("heat", 1)), ("\n" + why) if why != "" else ""]
			cb.disabled = why != ""
			cb.add_theme_font_size_override("font_size", UITheme.fs(13))
			if on:
				cb.add_theme_color_override("font_color", Color("#ff9a9a"))
				cb.add_theme_color_override("font_pressed_color", Color("#ff9a9a"))
			cb.toggled.connect(func(_p): toggle_curse(id, adv_id, mode_id, first))
			flow.add_child(cb)
		if not chosen_curses.is_empty():
			ui._add_button(flow, "Clear curses", func():
				chosen_curses = []
				refresh.call()).name = "ClearCurses"

func toggle_curse(id, adv_id = "", mode_id = "", first = ""):
	if chosen_curses.has(id):
		chosen_curses.erase(id)
	elif RunExtras.why_not_curse(db(), id, chosen_curses, int(ui.profile.get("adventures", {}).get("won", 0))) == "":
		chosen_curses.append(id)
	if ui.screen == "adventure_champions":
		show_adventure_champions(adv_id, mode_id, first)

func _duo_text(duo):
	var parts = [str(duo.get("text", ""))]
	for pw in duo.get("powers", []):
		if db().ability_source(pw) != null:
			parts.append(str(db().ability_source(pw).get("text", "")).trim_prefix("Duo. "))
	var st = duo.get("start", {})
	if int(st.get("nexus", 0)) != 0:
		parts.append("+%d max Nexus." % int(st["nexus"]))
	if int(st.get("gold", 0)) != 0:
		parts.append("+%d gold." % int(st["gold"]))
	if int(st.get("rerolls", 0)) != 0:
		parts.append("+%d reroll." % int(st["rerolls"]))
	return " ".join(PackedStringArray(parts))

# A row of drawn stars (difficulty, champion stars).
class StarRow extends Control:
	var filled = 0
	var total = 6
	var tier = 0   # prestige: stars lit at this tier take its colour, the rest the tier below's
	static func make(f, t):
		var r = StarRow.new()
		r.filled = f
		r.total = t
		r.custom_minimum_size = Vector2(t * 22, 20)
		r.tooltip_text = "%d of %d" % [f, t]
		return r
	# A champion's star row: after a prestige, the stars lit again at its tier in the tier's colour.
	static func for_champion(prog, champ_id):
		var t = prog.prestige_tier(champ_id)
		if t <= 0:
			return make(prog.stars(champ_id), 6)
		var r = make(prog.prestige_stars(champ_id), 6)
		r.tier = t
		r.name = "PrestigeStars"
		r.tooltip_text = "%s prestige: %d of 6 stars lit again" % [PrestigeLook.Prestige.tier_name(t), r.filled]
		return r
	func _draw():
		for i in range(total):
			var c = Vector2(10 + i * 22, 10)
			var pts = PrestigeLook.star_points(c, 9.0, 0.42)
			if tier > 0:
				var col = PrestigeLook.colour(tier if i < filled else tier - 1)
				draw_colored_polygon(pts, col if i < filled else col.darkened(0.35))
				draw_polyline(pts, Color(1, 1, 1, 0.6) if i < filled and tier >= 2 else col, 1.2, true)
				continue
			if i < filled:
				draw_colored_polygon(pts, Color("#e2b85a"))
			draw_polyline(pts, Color("#e2b85a") if i < filled else Color("#4a5280"), 1.2, true)

# ---------- champions ----------
# The champion page (Thomas, 2026-12-08: menus laid out the way Path of Champions lays them out, on PC and phone):
# CHAMPIONS on the home screen opens the roster, a full-screen grid of portraits. A portrait opens that champion's
# own page, the one place where everything about it changes: a list on the left (Overview, Constellation, Champion
# level, Starting deck, Relics, Marks, Looks), the section in the middle, and the champion card on the right with
# PLAY ADVENTURE under it. SWAP CHAMPION (bottom left) goes back to the roster.
var champion_tab = "gameplan"
var champion_back = null   # where the champion page's Back goes (null: the roster)

# The sections of the champion page, in the left list. "constellation" opens the full-screen star map.
const CHAMPION_SECTIONS = [["gameplan", "Overview"], ["constellation", "Constellation"], ["rewards", "Champion level"],
	["deck", "Starting deck"], ["relics", "Relics"], ["marks", "Marks"], ["looks", "Looks"]]

# With no champion: the roster. With one: its champion page (the same champion again keeps the section's place).
func show_champions(champ_id = ""):
	if champ_id == "":
		show_roster()
		return
	var keep_detail = detail_scroll.scroll_vertical if ui.screen == "champion" and champ_id == selected_champion and is_instance_valid(detail_scroll) else 0
	if champ_id != selected_champion:
		relic_pick_slot = -1
	selected_champion = champ_id
	if not db().champions.has(selected_champion):
		selected_champion = db().champions.keys()[0]
	ui.screen = "champion"
	var id = selected_champion
	var c = db().champions[id]
	var page = _header(c["name"], true, champion_back if champion_back != null else show_roster)
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if upright_pages():
		_champion_page_upright(page, id, keep_detail)
		return
	var cols = HBoxContainer.new()
	cols.name = "ChampionPage"
	cols.add_theme_constant_override("separation", 18 if not UITheme.phone_pages else 12)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(cols)
	_champion_nav(cols, id)
	var scroll = ScrollContainer.new()
	scroll.name = "ChampionTabScroll"
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cols.add_child(scroll)
	var detail = VBoxContainer.new()
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.add_theme_constant_override("separation", 12)
	scroll.add_child(detail)
	_champion_detail(detail, id)
	detail_scroll = scroll
	_champion_card_column(cols, id)
	_restore_scroll(scroll, keep_detail)
	ui.render_count += 1

# The roster: every champion as a portrait, with search and filters over it. A tap opens the champion's page,
# or, when a page asked for a champion (Swap champion on the adventure pages), hands it back (roster_pick).
var roster_pick = null   # Callable(champ_id) while choosing a champion for another page; null opens the champion page
var roster_back = null   # where the roster's Back goes (null: the home screen)

func show_roster(pick = null, back_to = null):
	var keep = roster_scroll.scroll_vertical if ui.screen == "champions" and is_instance_valid(roster_scroll) else 0
	if ui.screen != "champions":
		roster_pick = pick
		roster_back = back_to
	ui.screen = "champions"
	var page = _header("Champions" if roster_pick == null else "Choose a champion", true, roster_back if roster_back != null else ui.show_menu)
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_roster(page, keep)
	ui.render_count += 1

var detail_scroll = null   # the champion page's section scroll list

func _roster(parent, keep = 0):
	var panel = PanelContainer.new()
	panel.name = "RosterPanel"
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", UITheme.glass())
	parent.add_child(panel)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var scroll = ScrollContainer.new()
	scroll.name = "RosterScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var grid = HFlowContainer.new()
	grid.name = "RosterGrid"
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 12)
	var count = _champion_filter_bar(v, db().champions.keys(), _fill_roster.bind(grid), UITheme.phone_pages)
	v.add_child(scroll)
	scroll.add_child(grid)
	roster_grid = grid
	roster_count = count
	_fill_roster(grid)
	roster_scroll = scroll
	_restore_scroll(scroll, keep)

var roster_scroll = null   # the roster's scroll list (it stays where it was when the page is drawn again)

var roster_grid = null    # the roster's portrait grid (tests read it)
var roster_count = null   # "N of M champions" under the filters

const ROSTER_TILE = Vector2(132, 184)

func _fill_roster(grid):
	if not is_instance_valid(grid):
		return
	for k in grid.get_children():
		grid.remove_child(k)
		k.queue_free()
	var all = db().champions.keys()
	all.sort_custom(func(a, b): return [0 if prog().is_unlocked(a) else 1, str(db().champions[a]["name"])] < [0 if prog().is_unlocked(b) else 1, str(db().champions[b]["name"])])
	var ids = shown_champions(all)
	_count_line(roster_count, ids.size(), db().champions.size())
	for id in ids:
		LazyList.slot(grid, ROSTER_TILE + Vector2(0, 22), _roster_card.bind(id))
	if ids.is_empty():
		ui._add_label(grid, "No champion matches.", 13, UITheme.DIM)

# One roster entry (built when it scrolls into view, see LazyList): the champion's portrait with its level, stars,
# region crest, prestige and win seal.
func _roster_card(slot, id):
	var c = db().champions[id]
	var why = prog().why_locked(id)
	var holder = VBoxContainer.new()
	holder.add_theme_constant_override("separation", 2)
	slot.add_child(holder)
	var w = ChampionPortrait.new().setup(c["name"], db().art_file(c["card"]), prog().level(id), prog().stars(id), why != "").with_region(str(c.get("region", "")))
	prestige_portrait(w, id)
	w.name = "Roster_" + id.replace(":", "_")
	w.set_meta("roster_champ", id)
	w.set_meta("zoom_card", c["card"])
	w.tooltip_text = c["name"] + ("" if why == "" else "\n" + why) + "\n" + champion_summary(id)
	w.pressed.connect(pick_champion.bind(id))
	holder.add_child(w)
	var lv = ui._add_label(holder, "LV %d%s" % [prog().level(id), "" if why == "" else "  -  LOCKED"], 11)
	UITheme.heading(lv, 11, UITheme.GOLD_DIM if why == "" else UITheme.FAINT, 2, 700)
	lv.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

# The left column of the champion page: the portrait with level, XP and stars, the list of sections, and SWAP
# CHAMPION at the foot.
func _champion_nav(cols, id):
	var c = db().champions[id]
	var left = VBoxContainer.new()
	left.name = "ChampionNav"
	left.custom_minimum_size.x = 230 if UITheme.phone_pages else 250
	left.add_theme_constant_override("separation", 2 if UITheme.phone_pages else 4)
	cols.add_child(left)
	var top = HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	left.add_child(top)
	var w = ChampionPortrait.new().setup("", db().art_file(c["card"]), prog().level(id), prog().stars(id), prog().why_locked(id) != "").with_region(str(c.get("region", "")))
	prestige_portrait(w, id)
	w.name = "ChampionPortrait"
	w.set_meta("zoom_card", c["card"])
	w.custom_minimum_size = Vector2(64, 88) if UITheme.phone_pages else Vector2(96, 132)
	w.pressed.connect(func(): ui.open_card_zoom(ui._card_info(c["card"])))
	top.add_child(w)
	var info = VBoxContainer.new()
	info.add_theme_constant_override("separation", 2)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(info)
	var lvl = prog().level(id)
	var xp = prog().xp_progress(id)
	UITheme.heading(ui._add_label(info, "LEVEL %d" % lvl, 18), 18, Color.WHITE, 2, 800).name = "ChampionLevel"
	var bar = ProgressBar.new()
	bar.name = "XpBar"
	bar.max_value = max(1, xp[1])
	bar.value = xp[0] if xp[1] > 0 else 1
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 8)
	bar.tooltip_text = "Max level" if xp[1] == 0 else "%d / %d XP to the next level" % [xp[0], xp[1]]
	info.add_child(bar)
	var srow = HBoxContainer.new()
	srow.add_theme_constant_override("separation", 6)
	info.add_child(srow)
	var badge = prestige_badge(id, 22.0)
	if badge != null:
		srow.add_child(badge)
	srow.add_child(StarRow.for_champion(prog(), id))
	var tier = prog().prestige_tier(id)
	if tier > 0:
		var pl = ui._add_label(info, "%s PRESTIGE" % Prestige.tier_name(tier).to_upper(), 11)
		pl.name = "NavPrestige"
		UITheme.heading(pl, 11, PrestigeLook.colour(tier), 2, 700)
	var sp = Control.new()
	sp.custom_minimum_size.y = 6
	left.add_child(sp)
	for t in CHAMPION_SECTIONS:
		var on = champion_tab == t[0] or (t[0] == "gameplan" and champion_tab in ["journey", "record"])
		var b = ui._add_button(left, ("◆  " if on else "     ") + t[1].to_upper(), _on_champion_tab.bind(id, t[0]))
		b.name = "ChampionSection_" + t[0]
		b.set_meta("chip", true)   # phones: 48 px rows (seven 56 px buttons ran off a phone's screen)
		b.flat = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y = 42 if UITheme.phone_pages else 40
		var f = UITheme.display(700 if on else 500, 2)
		if f != null:
			b.add_theme_font_override("font", f)
		b.add_theme_font_size_override("font_size", UITheme.fs(16))
		b.add_theme_color_override("font_color", UITheme.TEXT if on else UITheme.DIM)
		b.add_theme_color_override("font_hover_color", UITheme.GOLD_BRIGHT)
		var slim = StyleBoxEmpty.new()   # the theme's button margins made seven rows too tall for a phone
		slim.content_margin_left = 4
		slim.content_margin_top = 2
		slim.content_margin_bottom = 2
		for st in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
			b.add_theme_stylebox_override(st, slim)
	var fill = Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(fill)
	var swap = ui._add_button(left, "Swap champion", show_roster)
	swap.name = "SwapChampion"
	swap.set_meta("chip", true)
	swap.custom_minimum_size.y = 44 if UITheme.phone_pages else 40
	swap.tooltip_text = "Every champion"

# The upright champion page (600 wide): the champion card with its level, XP and stars beside it and PLAY
# ADVENTURE / Swap champion under them, the sections as a strip that scrolls sideways, then the open section.
# Same node names as the sideways page (ChampionCard, ChampionSection_<id>, ChampionAdventure, SwapChampion...).
func _champion_page_upright(page, id, keep_detail):
	var c = db().champions[id]
	var head = HBoxContainer.new()
	head.name = "ChampionPage"
	head.add_theme_constant_override("separation", 12)
	page.add_child(head)
	var size = Vector2(108, 151)
	var holder = Control.new()
	holder.custom_minimum_size = size + Vector2(4, 6)
	head.add_child(holder)
	var info_card = ui._card_info(_champion_card_with_items(id))
	var card = ui._card_widget(holder, info_card, "none", size, true, func(): ui.open_card_zoom(info_card), "")
	card.name = "ChampionCard"
	card.set_meta("zoom_card", c["card"])
	var info = VBoxContainer.new()
	info.add_theme_constant_override("separation", 4)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(info)
	var lvl = prog().level(id)
	var xp = prog().xp_progress(id)
	UITheme.heading(ui._add_label(info, "LEVEL %d" % lvl, 18), 18, Color.WHITE, 2, 800).name = "ChampionLevel"
	var bar = ProgressBar.new()
	bar.name = "XpBar"
	bar.max_value = max(1, xp[1])
	bar.value = xp[0] if xp[1] > 0 else 1
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 8)
	bar.tooltip_text = "Max level" if xp[1] == 0 else "%d / %d XP to the next level" % [xp[0], xp[1]]
	info.add_child(bar)
	var srow = HBoxContainer.new()
	srow.add_theme_constant_override("separation", 6)
	info.add_child(srow)
	var badge = prestige_badge(id, 22.0)
	if badge != null:
		srow.add_child(badge)
	srow.add_child(StarRow.for_champion(prog(), id))
	var tier = prog().prestige_tier(id)
	if tier > 0:
		var pl = ui._add_label(info, "%s PRESTIGE" % Prestige.tier_name(tier).to_upper(), 11)
		pl.name = "NavPrestige"
		UITheme.heading(pl, 11, PrestigeLook.colour(tier), 2, 700)
	var gap = Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info.add_child(gap)
	var buttons = HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	info.add_child(buttons)
	var why = prog().why_locked(id)
	var go = UITheme.primary(ui._add_button(buttons, "Play adventure", play_champion.bind(id)))
	go.name = "ChampionAdventure"
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go.disabled = why != ""
	go.tooltip_text = why if why != "" else "Set out with this champion"
	var swap = ui._add_button(buttons, "Swap", show_roster)
	swap.name = "SwapChampion"
	swap.tooltip_text = "Every champion"
	# the sections, a strip that scrolls sideways
	var strip = ScrollContainer.new()
	strip.name = "ChampionNav"
	strip.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	strip.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	page.add_child(strip)
	var tabs = HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 4)
	strip.add_child(tabs)
	for t in CHAMPION_SECTIONS:
		var on = champion_tab == t[0] or (t[0] == "gameplan" and champion_tab in ["journey", "record"])
		var b = SideNav.row(ui, tabs, t[1], on, _on_champion_tab.bind(id, t[0]), false)
		b.name = "ChampionSection_" + t[0]
		SideNav.strip_button(b)
	var scroll = ScrollContainer.new()
	scroll.name = "ChampionTabScroll"
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	var detail = VBoxContainer.new()
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.add_theme_constant_override("separation", 12)
	scroll.add_child(detail)
	_champion_detail(detail, id)
	detail_scroll = scroll
	_restore_scroll(scroll, keep_detail)
	ui.render_count += 1

# The right column: the champion card (its items show on its edge) and PLAY ADVENTURE under it.
func _champion_card_column(cols, id):
	var c = db().champions[id]
	var right = VBoxContainer.new()
	right.name = "ChampionCardColumn"
	right.add_theme_constant_override("separation", 10)
	cols.add_child(right)
	var size = Vector2(176, 246) if UITheme.phone_pages else Vector2(220, 308)
	var holder = Control.new()
	holder.custom_minimum_size = size + Vector2(4, 6)
	right.add_child(holder)
	var info = ui._card_info(_champion_card_with_items(id))
	var card = ui._card_widget(holder, info, "none", size, true, func(): ui.open_card_zoom(info), "")
	card.name = "ChampionCard"
	card.set_meta("zoom_card", c["card"])
	var fill = Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(fill)
	var why = prog().why_locked(id)
	var go = UITheme.primary(ui._add_button(right, "Play adventure", play_champion.bind(id)))
	go.name = "ChampionAdventure"
	go.custom_minimum_size = Vector2(size.x, 56 if UITheme.phone_pages else 50)
	go.disabled = why != ""
	go.tooltip_text = why if why != "" else "Set out with this champion"

# The champion card as it starts every adventure: with the items its levels and stars put on it.
func _champion_card_with_items(id) -> String:
	var card = str(db().champions[id]["card"])
	var b = prog().start_bonuses(id)
	for e in b.get("items", []):
		if e is Dictionary and str(e.get("card", "")) == card and db().items.has(str(e.get("item", ""))):
			card = db().with_item(card, str(e["item"]))
	return card

# PLAY ADVENTURE: the adventures, with this champion chosen.
func play_champion(id):
	if prog().why_locked(id) != "":
		return
	ui.profile["last_champion"] = id
	world_map().open(id, show_champions.bind(id))

# ---------- champion search and filters (Champions roster and adventure champion choice) ----------
var champion_query = ""    # search text
var champion_region = ""   # "" = every region
var champion_style = ""    # "" = every playstyle; a category ("aggro"), or "category/theme" (ChampionFilters)
var champion_level = ""    # "" = every skill level (ChampionFilters.DIFFICULTIES)

# The champions of `ids` that pass the search and filters, in the same order.
func shown_champions(ids):
	return ChampionFilters.filter(db(), ids, champion_query, champion_region, champion_style, champion_level)

func set_champion_filters(query = null, region = null, style = null, level = null):
	if query != null:
		champion_query = str(query)
	if region != null:
		champion_region = str(region)
	if style != null:
		champion_style = str(style)
	if level != null:
		champion_level = str(level)

func _count_line(label, n, total):
	if label != null and is_instance_valid(label):
		label.text = ("%d champions" % total) if n == total else ("%d of %d champions" % [n, total])

func _filter_pick(bar, narrow, width):
	var pick = OptionButton.new()
	pick.custom_minimum_size.x = 0 if narrow else width
	pick.fit_to_longest_item = false
	pick.clip_text = true
	bar.add_child(pick)
	return pick

func _pick_item(pick, label, value, tip = "", disabled = false, icon = null):
	if icon != null:
		pick.add_icon_item(icon, label)
	else:
		pick.add_item(label)
	pick.set_item_metadata(pick.item_count - 1, value)
	if tip != "":
		pick.set_item_tooltip(pick.item_count - 1, tip)
	pick.set_item_disabled(pick.item_count - 1, disabled)

# Search box, region, playstyle and skill level pickers and a Clear button. The playstyle picker lists each
# category (Aggro, Midrange, ...) with its themes indented under it. `refill` redraws the champion list (the
# box keeps the keyboard while you type). `narrow` stacks them for the roster column. Returns the count label.
func _champion_filter_bar(parent, ids, refill, narrow = false):
	var bar = VBoxContainer.new() if narrow else HFlowContainer.new()
	bar.add_theme_constant_override("separation", 6)
	if not narrow:
		bar.add_theme_constant_override("h_separation", 10)
		bar.add_theme_constant_override("v_separation", 6)
	parent.add_child(bar)
	var search = LineEdit.new()
	search.placeholder_text = "Search champions"
	search.text = champion_query
	search.clear_button_enabled = true
	search.custom_minimum_size.x = 0 if narrow else 240
	search.tooltip_text = "Search by name, region, playstyle, skill level or card text"
	bar.add_child(search)
	var picks_box = bar
	if narrow and UITheme.phone_pages:
		# phones: the three lists and Clear fold away behind FILTERS (they took the roster's whole height there)
		bar.remove_child(search)
		var top = HBoxContainer.new()
		top.add_theme_constant_override("separation", 6)
		bar.add_child(top)
		search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(search)
		picks_box = VBoxContainer.new()
		picks_box.name = "FilterPicks"
		picks_box.add_theme_constant_override("separation", 6)
		var any = champion_region != "" or champion_style != "" or champion_level != ""
		picks_box.visible = filters_open or any
		var tog = ui._add_button(top, "Filters" + (" *" if any else ""), func():
			filters_open = not picks_box.visible
			picks_box.visible = filters_open)
		tog.name = "FiltersToggle"
		tog.tooltip_text = "Region, playstyle and skill level"
		bar.add_child(picks_box)
	var region = _filter_pick(picks_box, narrow, 210)
	region.name = "RegionFilter"
	RegionIcon.size_icons(region, UITheme.fs(20))
	_pick_item(region, "All regions", "")
	for r in ChampionFilters.regions(db(), ids):
		_pick_item(region, r, r, "", false, RegionIcon.texture(r))
	var style = _filter_pick(picks_box, narrow, 210)
	_pick_item(style, "All playstyles", "")
	for ch in ChampionFilters.style_choices(db(), ids):
		var theme = ch[0].get_slice("/", 1)
		_pick_item(style, ("      " + ch[1]) if ch[2] == 1 else ch[1].to_upper(), ch[0],
			ChampionFilters.hint_of(theme if ch[2] == 1 else ch[0]))
	var level = _filter_pick(picks_box, narrow, 170)
	_pick_item(level, "All skill levels", "")
	for d in ChampionFilters.DIFFICULTIES:
		_pick_item(level, d[1], d[0], d[2])
	for pick in [[region, champion_region], [style, champion_style], [level, champion_level]]:
		var at = 0
		for i in range(pick[0].item_count):
			if pick[0].get_item_metadata(i) == pick[1]:
				at = i
		pick[0].select(at)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	(picks_box if picks_box != bar else bar).add_child(row)
	var count = ui._add_label(row, "", 11, UITheme.DIM)
	count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	count.autowrap_mode = TextServer.AUTOWRAP_OFF
	var clear = ui._add_button(row, "Clear", func():
		set_champion_filters("", "", "", "")
		search.text = ""
		region.select(0)
		style.select(0)
		level.select(0)
		refill.call())
	clear.tooltip_text = "Show every champion again"
	search.text_changed.connect(func(t):
		set_champion_filters(t)
		refill.call())
	region.item_selected.connect(func(i):
		set_champion_filters(null, region.get_item_metadata(i))
		refill.call())
	style.item_selected.connect(func(i):
		set_champion_filters(null, null, style.get_item_metadata(i))
		refill.call())
	level.item_selected.connect(func(i):
		set_champion_filters(null, null, null, level.get_item_metadata(i))
		refill.call())
	return count

var filters_open = false   # phones: the champion filter lists unfolded (FILTERS)

const LEVEL_COLOURS = {"beginner": Color("#7fd08a"), "intermediate": Color("#e2b85a"), "expert": Color("#e07a6a")}

# Playstyle, themes and skill level as small tags under a champion's description (Champions page).
func _profile_tags(parent, id):
	var row = HFlowContainer.new()
	row.name = "ProfileTags"
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 6)
	parent.add_child(row)
	var style = ChampionFilters.playstyle(db(), id)
	_tag(row, ChampionFilters.label_of(style).to_upper(), UITheme.GOLD, "Playstyle: " + ChampionFilters.hint_of(style))
	for t in ChampionFilters.themes(db(), id):
		_tag(row, ChampionFilters.label_of(t), UITheme.DIM, ChampionFilters.hint_of(t))
	var lvl = ChampionFilters.difficulty(db(), id)
	_tag(row, "SKILL: " + ChampionFilters.label_of(lvl).to_upper(), LEVEL_COLOURS.get(lvl, UITheme.GOLD), ChampionFilters.hint_of(lvl))

func _tag(row, text, colour, tip):
	var p = PanelContainer.new()
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.04, 0.12, 0.7)
	sb.border_color = Color(colour, 0.7)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	p.add_theme_stylebox_override("panel", sb)
	p.tooltip_text = tip
	row.add_child(p)
	var l = ui._add_label(p, text, 12, colour)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

# Kept for older callers and tests.
func ids_sorted(list):
	for id in db().champions:
		ui._add_button(list, db().champions[id]["name"], show_champions.bind(id))

func _champion_detail(box, id):
	var c = db().champions[id]
	if champion_tab == "constellation":
		champion_tab = "gameplan"
	var body_panel = PanelContainer.new()
	body_panel.name = "ChampionTabBody"
	body_panel.add_theme_stylebox_override("panel", UITheme.glass())
	box.add_child(body_panel)
	var body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	body_panel.add_child(body)
	var why = prog().why_locked(id)
	if why != "":
		ui._add_label(body, "LOCKED: " + why, 15, UITheme.GOLD)
	match champion_tab:
		"rewards":
			_level_section(body, id)
		"deck":
			starting_deck_view(body, id)
		"journey":
			_journey_tab(body, id)
		"marks":
			_marks_tab(body, id)
		"relics":
			_relic_tab(body, id)
		"looks":
			adventure_setup()._looks_tab(body, id)
		_:
			_overview_section(body, id)

# Overview: what kind of champion it is (playstyle and skill level), what it brings to every adventure, how to play
# it, its Journey and its record.
func _overview_section(body, id):
	var c = db().champions[id]
	var boxes = HBoxContainer.new()
	boxes.name = "OverviewBoxes"
	boxes.add_theme_constant_override("separation", 12)
	body.add_child(boxes)
	var style = ChampionFilters.playstyle(db(), id)
	var lvl = ChampionFilters.difficulty(db(), id)
	var ptier = prog().prestige_tier(id)
	for b in [[ChampionFilters.label_of(style), "Playstyle", Color("#e2785a"), ChampionFilters.hint_of(style)],
			[ChampionFilters.label_of(lvl), "Difficulty", LEVEL_COLOURS.get(lvl, UITheme.GOLD), ChampionFilters.hint_of(lvl)],
			[Prestige.tier_name(ptier) if ptier > 0 else "Not yet", "Prestige", PrestigeLook.colour(ptier) if ptier > 0 else UITheme.DIM,
				"Prestige tiers (Bronze to Diamond) power up stars, bonus stars and Marks. Prestige from the Constellation once all six stars are lit."]]:
		var p = PanelContainer.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.add_theme_stylebox_override("panel", UITheme.glass(false, 10))
		p.tooltip_text = b[3]
		boxes.add_child(p)
		var v = VBoxContainer.new()
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		p.add_child(v)
		var big = ui._add_label(v, str(b[0]).to_upper(), 20)
		UITheme.heading(big, 20 if not UITheme.upright else 15, b[2], 3 if not UITheme.upright else 1, 700)
		big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var small = ui._add_label(v, b[1], 13, UITheme.DIM)
		small.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UITheme.caption(ui._add_label(body, CardLibrary.clean_region(c.get("region", "")).to_upper(), 12))
	var d = ui._add_label(body, c.get("description", ""), 15, UITheme.TEXT)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_profile_tags(body, id)
	if ui.profile.get("sandbox", false):
		var lrow = HBoxContainer.new()
		lrow.add_theme_constant_override("separation", 10)
		body.add_child(lrow)
		ui._add_label(lrow, "Sandbox level", 13, UITheme.DIM)
		var set_lvl = SpinBox.new()
		set_lvl.min_value = 1
		set_lvl.max_value = prog().max_level(id)
		set_lvl.value = prog().level(id)
		set_lvl.tooltip_text = "Sandbox: set the level directly"
		set_lvl.value_changed.connect(func(v):
			prog().set_level(id, int(v))
			ui.saves.save(ui.PROFILE, ui.profile)
			show_champions(id))
		lrow.add_child(set_lvl)
	var b = prog().start_bonuses(id)
	_bonus_chips(body, id, b)
	var crow = HFlowContainer.new()
	crow.add_theme_constant_override("h_separation", 10)
	crow.add_theme_constant_override("v_separation", 6)
	body.add_child(crow)
	_stat_chip(crow, "shard", str(prog().currency(prog().currency_key(id, "fragments"))), "%s fragments: spend them on the constellation" % c["name"].get_slice(",", 0))
	var rec = ChampionStats.short_text(champion_stats(id))
	if rec != "":
		_stat_chip(crow, "sword", rec, "Adventures with %s" % c["name"].get_slice(",", 0)).name = "RecordChip"
	if ui.goals != null and not ui.goals.achievements(id).is_empty():
		var n = ui.goals.achievement_count(id)
		var ach = ui._add_button(crow, "Achievements %d / %d" % n, _show_champion_achievements.bind(id))
		ach.tooltip_text = "This champion's achievements on the Quests screen"
	var plan = VBoxContainer.new()
	plan.add_theme_constant_override("separation", 8)
	body.add_child(plan)
	_gameplan_tab(plan, id)
	body.add_child(UITheme.SectionTitle.new("Journey"))
	_journey_tab(body, id)
	body.add_child(UITheme.SectionTitle.new("Record"))
	_record_tab(body, id)

# Champion level: every level reward, the ones reached lit.
func _level_section(body, id):
	var lvl = prog().level(id)
	var xp = prog().xp_progress(id)
	var head = ui._add_label(body, ("LEVEL %d OF %d" % [lvl, prog().max_level(id)]) + ("" if xp[1] == 0 else "  -  %d / %d XP to the next level" % [xp[0], xp[1]]), 13)
	UITheme.upright_wrap(UITheme.heading(head, 13, UITheme.GOLD, 2, 700))
	for e in prog().all_rewards(id):
		var got = int(e["level"]) <= lvl
		var r = HBoxContainer.new()
		r.add_theme_constant_override("separation", 12)
		body.add_child(r)
		var lab = ui._add_label(r, "LV %d" % int(e["level"]), 13)
		UITheme.heading(lab, 13, UITheme.GOLD if got else UITheme.FAINT, 1, 800)
		lab.custom_minimum_size.x = 56
		lab.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var ic = _reward_icon(r, e.get("reward", {}))
		ic.modulate = Color.WHITE if got else Color(1, 1, 1, 0.45)
		var t = ui._add_label(r, prog().reward_text(id, e), 13, UITheme.TEXT if got else UITheme.DIM)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if got:
			ui._add_label(r, "✓", 16, Color("#7fd08a")).size_flags_vertical = Control.SIZE_SHRINK_CENTER

# A champion's starting deck as cards (the champion page's Starting deck section): a count line,
# then every card once with how many copies, cheapest first. Cards gained from stars and levels are counted in.
# Click (or tap) a card to see it full size.
func starting_deck_view(body, id, card_size = Vector2(96, 132)):
	var c = db().champions.get(id, {})
	if c.is_empty() or not db().decks.has(str(c.get("starter_deck", ""))):
		ui._add_label(body, "This champion has no starting deck.", 13, UITheme.DIM)
		return
	var b = prog().start_bonuses(id)
	var cards = db().deck_list(c["starter_deck"]) + b.get("cards", [])
	var counts = {}
	var kinds = {}
	for cid in cards:
		counts[cid] = counts.get(cid, 0) + 1
		var k = CardView.kind_of(db().cards[cid]) if db().cards.has(cid) else "card"
		kinds[k] = kinds.get(k, 0) + 1
	var parts = []
	for k in ["champion", "unit", "spell", "equipment", "landmark"]:
		if kinds.has(k):
			parts.append("%d %s" % [kinds[k], k + ("s" if kinds[k] != 1 else "")])
	var head = ui._add_label(body, "STARTING DECK  -  %d CARDS" % cards.size(), 13)
	head.name = "StartingDeckCount"
	UITheme.heading(head, 13, UITheme.GOLD, 2, 700)
	ui._add_label(body, ", ".join(PackedStringArray(parts)) + ("  (with cards from stars and levels)" if not b.get("cards", []).is_empty() else "")
		+ ("  -  tap a card to read it" if UITheme.touch else "  -  click a card to read it"), 12, UITheme.DIM)
	var ids = counts.keys().filter(func(x): return db().cards.has(x))
	ids.sort_custom(func(x, y): return [db().cards[x]["cost"], db().cards[x]["name"]] < [db().cards[y]["cost"], db().cards[y]["name"]])
	var flow = HFlowContainer.new()
	flow.name = "StartingDeck"
	flow.add_theme_constant_override("h_separation", 12)
	flow.add_theme_constant_override("v_separation", 10)
	body.add_child(flow)
	for cid in ids:
		var holder = VBoxContainer.new()
		holder.add_theme_constant_override("separation", 0)
		flow.add_child(holder)
		var info = ui._card_info(cid)
		var w = ui._card_widget(holder, info, "none", card_size, true, func(): ui.open_card_zoom(info), "")
		w.name = "DeckCard_" + cid.replace(":", "_")
		w.tooltip_text = CardView.card_info(db(), cid)
		w.set_meta("zoom_card", cid)
		var n = ui._add_label(holder, "x%d" % counts[cid], 13)
		UITheme.heading(n, 13, UITheme.GOLD, 1, 800)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

# A champion's record (src/progression/champion_stats.gd): wins, best adventure, Nightmare clears, recent runs.
func champion_stats(id) -> Dictionary:
	var runs = ui.run_history.filtered(id) if ui.run_history != null else []
	return ChampionStats.summary(db(), prog().record(id).get("adventures", {}), runs)

func _record_tab(body, id):
	var st = champion_stats(id)
	var who = db().champions[id]["name"].get_slice(",", 0)
	if st["played"] == 0 and st["recent"]["runs"] == 0:
		var none = ui._add_label(body, "No adventures with %s yet. Their wins, best adventure and Nightmare clears show here." % who, 15, UITheme.DIM)
		none.name = "RecordEmpty"
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		return
	var tiles = HFlowContainer.new()
	tiles.name = "RecordTiles"
	tiles.add_theme_constant_override("h_separation", 10)
	tiles.add_theme_constant_override("v_separation", 10)
	body.add_child(tiles)
	_record_tile(tiles, str(st["won"]), "WINS", Color("#7fd08a"))
	_record_tile(tiles, str(st["lost"]), "LOSSES", Color("#e07a6a"))
	_record_tile(tiles, "%d%%" % st["win_rate"], "WIN RATE", UITheme.GOLD_BRIGHT)
	_record_tile(tiles, str(st["cleared"]), "ADVENTURES CLEARED", UITheme.GOLD_BRIGHT)
	_record_tile(tiles, str(st["nightmare_clears"]), "NIGHTMARE CLEARS", Color("#e07a7a"))
	UITheme.caption(ui._add_label(body, "BEST ADVENTURE", 13))
	if st["best"].is_empty():
		ui._add_label(body, "No adventure won yet.", 14, UITheme.DIM).name = "RecordBest"
	else:
		var best = HFlowContainer.new()
		best.name = "RecordBest"
		best.add_theme_constant_override("h_separation", 10)
		body.add_child(best)
		UITheme.heading(ui._add_label(best, st["best"]["name"].to_upper(), 18), 18, UITheme.GOLD_BRIGHT, 2, 800)
		if st["best"]["difficulty"] > 0:
			UITheme.heading(ui._add_label(best, "%d★" % st["best"]["difficulty"], 18), 18, UITheme.GOLD, 1, 800)
		if st["best"]["nightmare"] and not st["best"]["name"].to_lower().begins_with("nightmare"):
			_tag(best, "NIGHTMARE", Color("#e07a7a"), "A Nightmare adventure")
		_tag(best, "won %d" % st["best"]["won"], UITheme.GOLD, "Times won with %s" % who)
	var rc = st["recent"]
	if rc["runs"] > 0:
		UITheme.caption(ui._add_label(body, "RECENT RUNS (LAST %d)" % rc["runs"], 13))
		var rt = HFlowContainer.new()
		rt.name = "RecordRecent"
		rt.add_theme_constant_override("h_separation", 10)
		rt.add_theme_constant_override("v_separation", 10)
		body.add_child(rt)
		_record_tile(rt, str(rc["battles_won"]), "BATTLES WON", UITheme.GOLD_BRIGHT)
		_record_tile(rt, str(rc["dealt"]), "DAMAGE DEALT", UITheme.GOLD_BRIGHT)
		_record_tile(rt, str(rc["best_hit"]), "BIGGEST HIT", UITheme.GOLD_BRIGHT)
		if rc["fastest_win"] > 0:
			_record_tile(rt, str(rc["fastest_win"]), "FASTEST WIN (ROUNDS)", UITheme.GOLD_BRIGHT)
		var last = HFlowContainer.new()
		last.name = "RecordLast"
		last.add_theme_constant_override("h_separation", 6)
		body.add_child(last)
		for r in rc["last"]:
			_tag(last, {"won": "WON", "lost": "LOST"}.get(r, "LEFT"), {"won": Color("#7fd08a"), "lost": Color("#e07a6a")}.get(r, UITheme.DIM),
				{"won": "Won", "lost": "Lost"}.get(r, "Left before the end"))
	if not st["rows"].is_empty():
		UITheme.caption(ui._add_label(body, "EVERY ADVENTURE", 13))
		for row in st["rows"]:
			var line = HBoxContainer.new()
			line.name = "RecordRow"
			line.add_theme_constant_override("separation", 12)
			body.add_child(line)
			var nm = ui._add_label(line, row["name"] + ("  (Nightmare)" if row["nightmare"] and not row["name"].to_lower().begins_with("nightmare") else ""), 14, UITheme.TEXT)
			nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			if row["difficulty"] > 0:
				var d = ui._add_label(line, "%d★" % row["difficulty"], 14, UITheme.GOLD)
				d.custom_minimum_size.x = 44
			var wl = ui._add_label(line, "%d won  %d lost" % [row["won"], row["lost"]], 14, UITheme.DIM)
			wl.custom_minimum_size.x = 130

# A big number with its name under it (Record tab).
func _record_tile(parent, value, caption, colour):
	var p = PanelContainer.new()
	p.name = "RecordTile"
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.04, 0.12, 0.75)
	sb.border_color = Color(colour, 0.5)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size.x = 150
	parent.add_child(p)
	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	p.add_child(col)
	var v = ui._add_label(col, value, 28)
	UITheme.heading(v, 28, colour, 1, 800)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var c = ui._add_label(col, caption, 11, UITheme.DIM)
	c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return p

# Champion Journey (src/progression/journeys.gd): the champion's story legs, what each pays the first time,
# and a button to set out on the next open one.
func _journey_tab(body, id):
	var j = Journeys.new(db(), prog())
	var t = j.template_for(id)
	ui._add_label(body, str(t.get("description", "")), 12, UITheme.DIM)
	for leg in j.legs(id):
		var row = HBoxContainer.new()
		row.name = "JourneyLeg%d" % leg["index"]
		row.add_theme_constant_override("separation", 12)
		body.add_child(row)
		var mark = ui._add_label(row, "DONE" if leg["done"] else ("%d★" % leg["stars"]), 13)
		UITheme.heading(mark, 13, UITheme.GOLD if leg["done"] else (UITheme.TEXT if leg["why"] == "" else UITheme.FAINT), 1, 800)
		mark.custom_minimum_size.x = 56
		var col = VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		var adv_name = db().adventures.get(leg["adventure"], {}).get("name", "?")
		UITheme.upright_wrap(UITheme.heading(ui._add_label(col, "%s  -  %s" % [leg["name"].to_upper(), adv_name], 14), 14, UITheme.GOLD_BRIGHT if leg["why"] == "" else UITheme.DIM, 1, 700))
		ui._add_label(col, leg["outro"] if leg["done"] else leg["intro"], 12, UITheme.TEXT if leg["why"] == "" else UITheme.FAINT)
		ui._add_label(col, "First clear: " + _journey_reward_text(leg["reward"]) + ("" if leg["why"] == "" or leg["done"] else "   (" + leg["why"] + ")"), 12, UITheme.GOLD_DIM)
		if not leg["done"] and leg["why"] == "":
			# one way to set out: the Adventures map with this leg chosen and its side panel open (START)
			var b = UITheme.primary(ui._add_button(row, "Play", open_leg.bind(id, int(leg["index"]))))
			b.name = "JourneyGetReady%d" % leg["index"]
			b.custom_minimum_size.x = 140 if not UITheme.upright else 96
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER

func open_leg(id, index):
	world_map().open(id, show_champions.bind(id))
	world_map().choose_leg(index)

# Champion Marks (src/progression/marks.gd): every champion has a mark of its own (tools/champion_marks.py), bought
# once and bound once the slot opens. Shared marks bought before 2026-12-05 are listed under it.
func _marks_tab(body, id):
	var m = Marks.new(db(), prog())
	for slot in Marks.SLOTS:
		# the 6-star slot shows once the champion has a 6-star mark of its own (overhaul content adds them)
		if slot == 6 and m.own_mark(id, 6) == "":
			continue
		_mark_slot(body, id, m, slot)

# One mark slot (3-star or 6-star): its heading, then each mark that fits it.
func _mark_slot(body, id, m, slot):
	var Medallion = preload("res://src/ui/mark_medallion.gd")
	var cur = m.bound(id, slot)
	var need = m.slot_stars(id, slot)
	var head = "%d-star mark slot: %s" % [slot, db().marks[cur]["name"] if cur != "" else "empty"]
	if prog().stars(id) < need:
		head = "The %d-star mark slot opens at %d stars (%d now)." % [slot, need, prog().stars(id)]
	var hl = ui._add_label(body, head.to_upper(), 14)
	hl.name = "MarkSlot%d" % slot
	UITheme.heading(hl, 14, UITheme.GOLD_BRIGHT, 1, 700)
	if slot == 3:
		ui._add_label(body, "Each champion has marks of its own that bend its game plan. Buy one once; while it is bound, its power is with this champion from the start of every adventure.", 12, UITheme.DIM)
	else:
		ui._add_label(body, "A second, stronger mark for a champion with all six stars. It is carried together with the 3-star mark.", 12, UITheme.DIM)
	var shared_shown = false
	for mid in m.ids_for(id, slot):
		var mk = db().marks[mid]
		if m.is_shared(mid) and not shared_shown:
			shared_shown = true
			UITheme.heading(ui._add_label(body, "SHARED MARKS YOU OWN", 13), 13, UITheme.GOLD_DIM, 1, 700)
		var row = HBoxContainer.new()
		row.name = "Mark_" + mid.replace(":", "_")
		row.set_meta("ref_source", mid)
		row.add_theme_constant_override("separation", 16)
		body.add_child(row)
		var own = not m.is_shared(mid)
		var pic = db().art_file(db().champions[id]["card"]) if own else ""
		var medal = Medallion.new().setup(pic, m.owned(mid) and prog().stars(id) >= int(mk.get("stars", 3)), 92 if own else 64)
		medal.name = "MarkIcon"
		medal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(medal)
		var col = VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 4)
		row.add_child(col)
		var pw = db().powers[mk["power"]]
		UITheme.heading(ui._add_label(col, "%s  (%d★)" % [mk["name"].to_upper(), int(mk.get("stars", 3))], 15 if own else 13), 15 if own else 13,
			UITheme.GOLD if mid == cur else UITheme.TEXT, 1, 700)
		ui._add_label(col, str(pw.get("text", "")), 13, UITheme.TEXT)
		if str(mk.get("text", "")) != "":
			ui._add_label(col, "\"%s\"" % str(mk["text"]), 12, UITheme.FAINT)
		var state = "Bound to this champion." if mid == cur else ("Owned." if m.owned(mid) else "Costs " + _bundle_cost_text(mk.get("cost", {})) + ".")
		ui._add_label(col, state, 11, UITheme.GOLD_DIM)
		if not m.owned(mid):
			var why = m.why_cannot_buy(mid)
			var b = ui._add_button(row, "Buy: " + _bundle_cost_text(mk.get("cost", {})), _on_buy_mark.bind(id, mid))
			b.disabled = why != ""
			b.tooltip_text = why
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		elif mid == cur:
			ui._add_button(row, "Unbind", _on_unbind_mark.bind(id, slot)).size_flags_vertical = Control.SIZE_SHRINK_CENTER
		else:
			var why = m.why_cannot_bind(id, mid)
			var b = ui._add_button(row, "Bind", _on_bind_mark.bind(id, mid))
			b.disabled = why != ""
			b.tooltip_text = why
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER

func _bundle_cost_text(cost) -> String:
	var bits = []
	for k in cost:
		bits.append("%d %s" % [int(cost[k]), CURRENCY_NAMES.get(k, k).to_lower()])
	return ", ".join(PackedStringArray(bits))

func _on_buy_mark(champ_id, mid):
	Marks.new(db(), prog()).buy(mid)
	ui.saves.save(ui.PROFILE, ui.profile)
	refresh_champion(champ_id)

func _on_bind_mark(champ_id, mid):
	Marks.new(db(), prog()).bind(champ_id, mid)
	ui.saves.save(ui.PROFILE, ui.profile)
	refresh_champion(champ_id)

func _on_unbind_mark(champ_id, slot = 3):
	Marks.new(db(), prog()).unbind(champ_id, slot)
	ui.saves.save(ui.PROFILE, ui.profile)
	refresh_champion(champ_id)

func _journey_reward_text(r) -> String:
	var bits = []
	for k in r:
		if k == "relic_rarity":
			bits.append("a %s relic" % str(r[k]))
		else:
			bits.append("%d %s" % [int(r[k]), CURRENCY_NAMES.get(k, k)])
	return ", ".join(PackedStringArray(bits))

# Rebuilds the page a champion part (relic slot, mark, build) was changed on: the champion page or the adventure
# setup page (src/ui/adventure_setup.gd), which shows the same parts.
func refresh_champion(id):
	if ui.screen == "adventure_setup" and setup != null:
		setup.show()
	else:
		show_champions(id)

# The adventure setup page: relics, stars, mark and Journey leg before setting out (loaded on first use).
const ADVENTURE_SETUP = "res://src/ui/adventure_setup.gd"
var setup = null

func adventure_setup():
	if setup == null:
		setup = load(ADVENTURE_SETUP).new(self)
	return setup

# The Adventures page: the painted world map with its side panel (src/ui/world_map.gd).
const WORLD_MAP = "res://src/ui/world_map.gd"
var world = null

func world_map():
	if world == null:
		world = load(WORLD_MAP).new(self)
	return world

func _on_champion_tab(id, tab):
	if tab == "constellation":   # the star map is a full screen of its own; Back comes here
		show_constellation(id, show_champions.bind(id))
		return
	if tab != champion_tab:
		relic_pick_slot = -1
		if is_instance_valid(detail_scroll):
			detail_scroll.scroll_vertical = 0
	champion_tab = tab
	show_champions(id)

# A roster tap: the champion's page, or (while another page asked for a champion) back to that page with it.
func pick_champion(id):
	if roster_pick != null:
		var cb = roster_pick
		roster_pick = null
		cb.call(id)
		return
	champion_back = null
	if id != selected_champion:
		champion_tab = "gameplan"
	show_champions(id)

# ---------- small icon helpers (src/ui/stat_icon.gd draws the symbols) ----------
# An icon and a value side by side, with an explanation on hover (PC) and on long-press (phone).
func _stat_chip(parent, kind, value, tip):
	var p = PanelContainer.new()
	p.name = "Chip_" + kind
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.04, 0.12, 0.7)
	sb.border_color = Color(StatIcon.COLOURS.get(kind, UITheme.GOLD), 0.55)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 8
	sb.content_margin_right = 10
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	p.add_theme_stylebox_override("panel", sb)
	p.tooltip_text = tip
	parent.add_child(p)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(row)
	row.add_child(StatIcon.make(kind, 18))
	var l = ui._add_label(row, value, 13, UITheme.TEXT)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

# What the champion's levels and stars add to every adventure, as icons with numbers.
func _bonus_chips(parent, id, b):
	var row = HFlowContainer.new()
	row.name = "AdventureBonuses"
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 6)
	parent.add_child(row)
	var cap = ui._add_label(row, "EVERY ADVENTURE", 11)
	UITheme.caption(cap)
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_stat_chip(row, "heart", "+%d" % int(b["max_nexus"]), "+%d max Nexus health in every adventure" % int(b["max_nexus"]))
	_stat_chip(row, "coin", "+%d" % int(b["start_gold"]), "Start every adventure with %d more gold" % int(b["start_gold"]))
	_stat_chip(row, "heal", "+%d" % int(b["heal_bonus"]), "Healers and rests heal %d more" % int(b["heal_bonus"]))
	var sig = prog().signature_owned(id)
	_stat_chip(row, "gem", "%d%s" % [int(b["relic_slots"]), " + 1" if sig else ""],
		"%d relic slot%s%s" % [int(b["relic_slots"]), "" if int(b["relic_slots"]) == 1 else "s", " plus the signature slot" if sig else ""])
	if int(b.get("rerolls", 0)) > 0:
		_stat_chip(row, "reroll", str(int(b["rerolls"])), "%d reward reroll%s per adventure" % [int(b["rerolls"]), "" if int(b["rerolls"]) == 1 else "s"])
	if int(b.get("revives", 0)) > 0:
		_stat_chip(row, "revive", str(int(b["revives"])), "%d revive%s: a lost battle can be fought again" % [int(b["revives"]), "" if int(b["revives"]) == 1 else "s"])

# A relic's picture, square (relics without a picture show a drawn gem).
func _relic_icon(parent, rid, side, faded = false):
	var art = ArtFolder.find("relics", RelicRanks.base_of(rid))
	var icon
	if art == "":
		icon = StatIcon.make("relic", side)
	else:
		icon = ui.CardWidget.new()
		icon.custom_minimum_size = Vector2(side, side)
		icon.setup({"art_only": true, "id": rid, "kind": "spell", "art_file": art})
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.name = "RelicIcon"
	icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	if faded:
		icon.modulate = Color(1, 1, 1, 0.35)
	parent.add_child(icon)
	_relic_level_mark(icon, rid, side)
	return icon

# An owned relic's level on its picture: a gold rim from level 5 (bright and thicker when Ascended) and the level
# in a corner badge from level 2. Drawn in code, no art.
func _relic_level_mark(icon, rid, side):
	var base = RelicRanks.base_of(rid)
	if prog() == null or not db().relics.has(base) or prog().owned(base) <= 0:
		return
	var rank = prog().relic_rank(base)
	if rank < 2:
		return
	var ascended = prog().relic_ascended(base)
	if rank >= 5:
		var rim = Panel.new()
		rim.name = "LevelRim"
		rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rim.set_anchors_preset(Control.PRESET_FULL_RECT)
		var sb = StyleBoxFlat.new()
		sb.draw_center = false
		sb.border_color = UITheme.GOLD_BRIGHT if ascended else UITheme.GOLD
		sb.set_border_width_all(3 if ascended else 2)
		sb.set_corner_radius_all(4)
		if ascended:
			sb.shadow_color = Color(UITheme.GOLD_BRIGHT, 0.55)
			sb.shadow_size = 6
		rim.add_theme_stylebox_override("panel", sb)
		icon.add_child(rim)
	if side < 40:
		return
	var badge = Label.new()
	badge.name = "LevelBadge"
	badge.text = "ASC" if ascended else RelicRanks.numeral(rank)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_theme_font_size_override("font_size", max(10, int(side / 5)))
	badge.add_theme_color_override("font_color", UITheme.GOLD_BRIGHT if rank >= 5 else UITheme.TEXT)
	badge.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	badge.add_theme_constant_override("outline_size", 4)
	badge.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	badge.grow_vertical = Control.GROW_DIRECTION_BEGIN
	badge.offset_right = -3
	badge.offset_bottom = -1
	icon.add_child(badge)

# A small square picture for a level reward: the relic, item or card it gives, else a drawn symbol.
func _reward_icon(parent, reward, side = 34):
	for rid in reward.get("relics", []):
		if db().relics.has(rid):
			return _relic_icon(parent, rid, side)
	for pair in reward.get("items", []):
		if typeof(pair) == TYPE_DICTIONARY and ArtFolder.find("items", str(pair.get("item", ""))) != "":
			var w = ui.CardWidget.new()
			w.custom_minimum_size = Vector2(side, side)
			w.setup({"art_only": true, "id": pair["item"], "kind": "spell", "art_file": ArtFolder.find("items", str(pair["item"]))})
			w.mouse_filter = Control.MOUSE_FILTER_IGNORE
			w.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			parent.add_child(w)
			return w
	for cid in reward.get("cards", []):
		if db().cards.has(cid) and db().art_file(cid) != "":
			var w = ui.CardWidget.new()
			w.custom_minimum_size = Vector2(side, side)
			w.setup({"art_only": true, "id": cid, "kind": str(db().cards[cid].get("type", "spell")), "art_file": db().art_file(cid)})
			w.mouse_filter = Control.MOUSE_FILTER_IGNORE
			w.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			parent.add_child(w)
			return w
	var kind = "star"
	for pair in [["max_nexus", "heart"], ["start_gold", "coin"], ["heal_bonus", "heal"], ["relic_slots", "gem"], ["rerolls", "reroll"],
			["revives", "revive"], ["powers", "power"], ["items", "item"], ["cards", "card"], ["relics", "relic"]]:
		if reward.has(pair[0]):
			kind = pair[1]
			break
	var holder = CenterContainer.new()
	holder.custom_minimum_size = Vector2(side, side)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(holder)
	holder.add_child(StatIcon.make(kind, int(side * 0.7)))
	return holder

# ---------- Gameplan tab: how the champion plays (src/content/champion_guide.gd) ----------
func _gameplan_tab(body, id):
	body.name = "GameplanBody"
	UITheme.caption(ui._add_label(body, "HOW TO PLAY", 13))
	for line in ChampionGuide.plan(db(), id):
		var row = HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		body.add_child(row)
		var ic = StatIcon.make(line["icon"], 22)
		ic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(ic)
		var col = VBoxContainer.new()
		col.add_theme_constant_override("separation", 0)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		UITheme.heading(ui._add_label(col, str(line["title"]).to_upper(), 13), 13, UITheme.GOLD_BRIGHT, 1, 700)
		var t = ui._add_label(col, str(line["text"]), 13, UITheme.TEXT)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var kws = ChampionGuide.keywords(db(), id)
	if not kws.is_empty():
		UITheme.caption(ui._add_label(body, "KEYWORDS", 13))
		var grid = HFlowContainer.new()
		grid.name = "ChampionKeywords"
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 10)
		body.add_child(grid)
		for kw in kws:
			_keyword_tile(grid, kw)
	# the champion and each levelled form, small, with full text on hover / long-press
	var forms = ChampionGuide.forms(db(), id)
	if forms.size() > 1:
		UITheme.caption(ui._add_label(body, "CHAMPION FORMS", 13))
		var flow = HFlowContainer.new()
		flow.name = "ChampionForms"
		flow.add_theme_constant_override("h_separation", 12)
		flow.add_theme_constant_override("v_separation", 8)
		body.add_child(flow)
		for f in forms:
			var holder = VBoxContainer.new()
			holder.add_theme_constant_override("separation", 2)
			flow.add_child(holder)
			var w = ui._card_widget(holder, ui._card_info(f[0]), "none", Vector2(112, 156), false, func(): pass, CardView.card_info(db(), f[0]))
			w.tooltip_text = CardView.card_info(db(), f[0])
			var lv = ui._add_label(holder, "LEVEL %d" % int(f[1]), 11)
			UITheme.heading(lv, 11, UITheme.GOLD_DIM, 2, 700)
			lv.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var d = ChampionGuide.deck_summary(db(), id)
	if d["cards"] > 0:
		UITheme.caption(ui._add_label(body, "STARTING DECK AT A GLANCE", 13))
		var row = HFlowContainer.new()
		row.name = "DeckGlance"
		row.add_theme_constant_override("h_separation", 8)
		row.add_theme_constant_override("v_separation", 6)
		body.add_child(row)
		_stat_chip(row, "card", "%d cards" % d["cards"], "Cards in the starting deck")
		_stat_chip(row, "unit", "%d units" % d["units"], "Units and champions")
		_stat_chip(row, "spell", "%d spells" % d["spells"], "Spells")
		if d["other"] > 0:
			_stat_chip(row, "item", "%d other" % d["other"], "Landmarks and equipment")
		_stat_chip(row, "coin", "avg cost %.1f" % d["avg_cost"], "Average mana cost")

# One keyword: its icon, name, how many starting cards use it, and its rules text.
func _keyword_tile(parent, kw):
	var p = PanelContainer.new()
	p.name = "Keyword_" + str(kw["id"]).replace(":", "_")
	p.custom_minimum_size.x = 300
	var sb = UITheme.glass(false, 8)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	if kw.get("harmful", false):
		sb.border_color = Color(UITheme.BAD, 0.45)
	p.add_theme_stylebox_override("panel", sb)
	parent.add_child(p)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	p.add_child(row)
	var tex = ui.CardWidget.texture(ArtFolder.keyword_icon(kw["id"]))
	if tex != null:
		var icon = TextureRect.new()
		icon.name = "KeywordIcon"
		icon.texture = tex
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(40, 40)
		icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(icon)
	else:
		row.add_child(StatIcon.make("spark", 32))
	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var head = HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	col.add_child(head)
	UITheme.heading(ui._add_label(head, str(kw["name"]).to_upper(), 13), 13, UITheme.GOLD, 2, 700)
	var where = "CHAMPION" if kw["on_champion"] and int(kw["cards"]) == 0 else ("CHAMPION + %d CARDS" % int(kw["cards"]) if kw["on_champion"] else "%d CARDS" % int(kw["cards"]))
	var tag = ui._add_label(head, where, 10, UITheme.DIM)
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tag.tooltip_text = "Used by the champion and %d starting cards" % int(kw["cards"]) if kw["on_champion"] else "Used by %d starting cards" % int(kw["cards"])
	var t = ui._add_label(col, str(kw["text"]), 12, UITheme.TEXT)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size.x = 230

# ---------- Relics tab: slots, the relic picker, saved builds and the inventory ----------
var relic_pick_slot = -1    # the slot whose relic picker is open (-1: none)
var relic_picker = null     # the open picker panel (tests read it)

func _relic_tab(body, id):
	var slots = prog().loadout(id)
	if relic_pick_slot >= slots.size():
		relic_pick_slot = -1
	var slot_row = HFlowContainer.new()
	slot_row.name = "RelicSlots"
	slot_row.add_theme_constant_override("h_separation", 12)
	slot_row.add_theme_constant_override("v_separation", 12)
	body.add_child(slot_row)
	_signature_slot(slot_row, id)
	for i in range(3):
		var panel = PanelContainer.new()
		panel.name = "RelicSlot%d" % i
		panel.custom_minimum_size = Vector2(240, 150)
		panel.add_theme_stylebox_override("panel", UITheme.glass(relic_pick_slot == i, 8))
		slot_row.add_child(panel)
		var v = VBoxContainer.new()
		v.add_theme_constant_override("separation", 6)
		panel.add_child(v)
		UITheme.caption(ui._add_label(v, "SLOT %d" % (i + 1), 12))
		if i >= slots.size():
			var lrow = HBoxContainer.new()
			lrow.add_theme_constant_override("separation", 8)
			v.add_child(lrow)
			lrow.add_child(StatIcon.make("lock", 22))
			ui._add_label(lrow, "Unlocks at a higher level.", 13, UITheme.FAINT)
			continue
		if slots[i] != "":
			_relic_face(v, slots[i])
		else:
			ui._add_label(v, "Empty. Choose a relic to take into every adventure.", 12, UITheme.DIM).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var brow = HBoxContainer.new()
		brow.add_theme_constant_override("separation", 8)
		v.add_child(brow)
		var choose = ui._add_button(brow, "Close" if relic_pick_slot == i else ("Change" if slots[i] != "" else "Choose relic"), _on_relic_slot.bind(id, i))
		choose.name = "ChooseRelic%d" % i
		if slots[i] == "" and relic_pick_slot != i:
			UITheme.primary(choose)
		if slots[i] != "":
			var rm = ui._add_button(brow, "Remove", _on_relic_set.bind(id, i, ""))
			rm.name = "RemoveRelic%d" % i
	if relic_pick_slot >= 0:
		_relic_picker(body, id, relic_pick_slot)
	treasures().slot_section(body, id)
	_relic_set_lines(body, prog().equipped_relics(id))
	_builds_section(body, id)
	UITheme.caption(ui._add_label(body, "RELIC INVENTORY", 13))
	if _relic_ids().is_empty():
		ui._add_label(body, "No relics yet. Bosses and some rewards give relics; champion levels unlock signature relics.", 13, UITheme.DIM)
	if not _relic_ids().is_empty():
		ui._add_label(body, "Level a relic up to 10 to raise its numbers for every champion; at level 10 it is Ascended and every effect happens twice. A relic you find again gives it a free level up to level 5, then turns into wild fragments and gemstones.", 12, UITheme.FAINT)
	for rid in _sorted_relics(_relic_ids()):
		var rank = prog().relic_rank(rid)
		var r = db().ability_source(prog().ranked_relic(rid))
		var line = HBoxContainer.new()
		line.name = "Inventory_" + rid.replace(":", "_")
		line.set_meta("ref_source", prog().ranked_relic(rid))   # hover: the cards and keywords it names (ref_peek.gd)
		line.add_theme_constant_override("separation", 10)
		body.add_child(line)
		_relic_icon(line, rid, 44)
		var col = VBoxContainer.new()
		col.add_theme_constant_override("separation", 0)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(col)
		var colour = RARITY_COLORS.get(r.get("rarity", "common"), UITheme.TEXT)
		var title = ui._add_label(col, "%s  -  %s" % [(r["name"] if rank > 1 else r["name"] + " " + RelicRanks.numeral(1)), str(r.get("rarity", "common")).capitalize()], 13)
		UITheme.heading(title, 13, colour, 1, 700)
		var l = ui._add_label(col, r["text"], 12, UITheme.TEXT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if rank < prog().max_relic_rank():
			var cost = prog().relic_upgrade_cost(rid)
			var why = prog().why_cannot_upgrade_relic(rid)
			var b = ui._add_button(line, "Level up to %d" % (rank + 1), _on_upgrade_relic.bind(id, rid))
			b.name = "Upgrade_" + rid.replace(":", "_")
			b.disabled = why != ""
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var next = db().ability_source(RelicRanks.ranked_id(rid, rank + 1))
			b.tooltip_text = "Costs %s.%s" % [", ".join(PackedStringArray(cost.keys().map(func(k): return "%d %s" % [int(cost[k]), CURRENCY_NAMES.get(k, k).to_lower()]))),
				("\nNext: " + next["text"]) if next != null else ""] + ("\n" + why if why != "" else "")
		else:
			ui._add_label(line, "Ascended" if prog().relic_ascended(rid) else "Max level", 12, UITheme.GOLD_DIM).size_flags_vertical = Control.SIZE_SHRINK_CENTER

const RARITY_ORDER = ["legendary", "epic", "rare", "common"]

func _sorted_relics(ids):
	var out = ids.duplicate()
	out.sort_custom(func(a, b):
		var ra = RARITY_ORDER.find(str(db().relics[a].get("rarity", "common")))
		var rb = RARITY_ORDER.find(str(db().relics[b].get("rarity", "common")))
		if ra != rb:
			return ra < rb
		return str(db().relics[a]["name"]) < str(db().relics[b]["name"]))
	return out

# A relic in a slot: its picture, name, rarity and full text.
func _relic_face(parent, rid, faded = false):
	var r = db().ability_source(prog().ranked_relic(rid))
	var row = HBoxContainer.new()
	row.name = "RelicFace"
	row.set_meta("ref_source", prog().ranked_relic(rid))
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	_relic_icon(row, rid, 64, faded)
	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var colour = RARITY_COLORS.get(r.get("rarity", "common"), UITheme.TEXT)
	var name = ui._add_label(col, str(r["name"]), 14)
	UITheme.heading(name, 14, colour, 1, 700)
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var t = ui._add_label(col, str(r["text"]), 12, UITheme.TEXT)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size.x = 150
	return row

# The relic picker: every relic this slot can take, as a grid of cards that each show the relic's picture, name,
# rarity and full text. One tap or click equips it (Thomas, 2026-12-09: the old picker showed the hovered relic in a
# panel above the tiles, so moving the mouse up to its Equip button passed over other tiles and changed the relic,
# and the panel's height changed with each text and moved the tiles). Nothing here changes on hover; the cards keep
# their order and size, and a relic in another slot moves (or swaps) into this one.
func _relic_picker(body, id, slot):
	var panel = PanelContainer.new()
	panel.name = "RelicPicker"
	panel.add_theme_stylebox_override("panel", UITheme.glow_box(Color(0.03, 0.05, 0.15, 0.95), UITheme.GOLD_DIM, Color(0, 0, 0, 0.5), 1, 10, 8))
	body.add_child(panel)
	relic_picker = panel
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var choices = relic_choices(id, slot)
	v.add_child(UITheme.SectionTitle.new("Choose a relic for slot %d" % (slot + 1), "%d owned" % choices.size()))
	if choices.is_empty():
		ui._add_label(v, "No relics to choose from yet. Bosses and some rewards give relics.", 13, UITheme.DIM)
		return
	ui._add_label(v, "%s a relic to put it in slot %d." % ["Tap" if TouchInput.is_touch() else "Click", slot + 1], 12, UITheme.DIM)
	# many relics: a search box and rarity/keyword filters (src/ui/filter_bar.gd), typing refills only the cards
	var entries = relic_entries(choices)
	if choices.size() > RELIC_FILTER_FROM:
		if relic_bar == null:
			relic_bar = load("res://src/ui/filter_bar.gd").new(ui, {"text": "", "rarities": [], "keywords": []}, func(): refresh_champion(id), _fill_relic_grid)
			relic_bar.name_prefix = "Relic"
		relic_bar.changed = func(): refresh_champion(id)
		relic_bar.build(v, {"rarities": EntryFilter.rarities(entries), "keywords": func(): return EntryFilter.keyword_counts(db(), entries),
			"placeholder": "Search relics", "drawer_h": 200})
	var grid = VBoxContainer.new()
	grid.name = "RelicGrid"
	v.add_child(grid)
	relic_grid = [grid, id, slot, entries]
	_fill_relic_grid()

const RELIC_FILTER_FROM = 8   # the picker gets its filter bar from this many relics
var relic_bar = null          # the relic picker's FilterBar (kept while the page redraws)
var relic_grid = []           # [grid box, champion, slot, entries] of the open picker, refilled as you type

# The picker's relics as filter entries {id, rid, name, text, rarity, kind} (ranked relics read as their level).
func relic_entries(choices) -> Array:
	var out = []
	for rid in choices:
		var r = db().ability_source(prog().ranked_relic(rid))
		if r == null:
			continue
		out.append({"id": rid, "name": str(r.get("name", rid)), "text": str(r.get("text", "")), "rarity": str(r.get("rarity", "common")), "kind": "relic"})
	return out

func _fill_relic_grid():
	if relic_grid.is_empty() or not is_instance_valid(relic_grid[0]):
		return
	var box = relic_grid[0]
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	var id = relic_grid[1]
	var slot = relic_grid[2]
	var shown = relic_grid[3]
	if relic_bar != null and relic_grid[3].size() > RELIC_FILTER_FROM:
		shown = EntryFilter.filter(db(), shown, relic_bar.filters)
	if shown.is_empty():
		ui._add_label(box, "No relic matches. Try fewer words or take a filter off.", 13, UITheme.DIM)
		return
	var current = prog().loadout(id)[slot]
	var builds = []
	for e in shown:
		builds.append(_relic_choice.bind(id, slot, e["id"], current))
	# a LazyList grid: the sandbox owns every relic (hundreds), so only the cards near the screen are built
	if box.is_inside_tree():
		LazyList.grid(box, relic_card_size(), builds, Vector2(10, 10))
	else:
		var flow = HFlowContainer.new()
		flow.name = "RelicChoices"
		flow.add_theme_constant_override("h_separation", 10)
		flow.add_theme_constant_override("v_separation", 10)
		box.add_child(flow)
		LazyList.grid(flow, relic_card_size(), builds)

# The relics a slot's picker lists, in a fixed order (rarity, then name): the one in the slot, relics it can take
# and relics in another slot (picking one of those moves it here).
func relic_choices(id, slot) -> Array:
	var current = prog().loadout(id)[slot]
	var out = []
	for rid in _sorted_relics(_relic_ids()):
		var why = prog().why_cannot_equip(id, slot, rid)
		if rid == current or why == "" or (why == "That relic is already equipped." and _can_move_relic(id, slot, rid)):
			out.append(rid)
	return out

static func relic_card_size() -> Vector2:
	return Vector2(340, 138) if UITheme.phone_pages else Vector2(320, 112)

# One relic card of the picker: the whole card is the button.
func _relic_choice(cell, id, slot, rid, current):
	var r = db().ability_source(prog().ranked_relic(rid))
	var b = Button.new()
	b.name = "RelicChoice_" + rid.replace(":", "_")
	b.set_meta("ref_source", prog().ranked_relic(rid))
	b.custom_minimum_size = relic_card_size()
	b.clip_contents = true
	var half = db().relic_half(rid)   # two-half relics (tools/relic_halves.py)
	var full_text = str(r["text"]) + (" Card: " + str(db().items[half]["text"]) if half != "" else "")
	b.tooltip_text = "%s (%s)\n%s" % [r["name"], str(r.get("rarity", "common")).capitalize(), full_text]
	cell.add_child(b)
	var colour = RARITY_COLORS.get(r.get("rarity", "common"), UITheme.TEXT)
	_style_tile(b, colour, rid == current)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	b.add_child(row)
	var icon = _relic_icon(row, rid, 64 if UITheme.phone_pages else 56)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)
	var name = ui._add_label(col, str(r["name"]), 13)
	UITheme.heading(name, 13, colour, 1, 700)
	name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name.clip_text = true
	var sub = str(r.get("rarity", "common")).capitalize()
	var rank = prog().relic_rank(rid)
	if rank > 1:
		sub += "  -  level %d" % rank
	var sub_colour = UITheme.DIM
	var from = prog().loadout(id).find(rid)
	if rid == current:
		sub += "  -  EQUIPPED"
		sub_colour = UITheme.GOLD
	elif from >= 0 and from != slot:
		sub += "  -  in slot %d" % (from + 1)
		sub_colour = UITheme.GOLD_DIM
	var sl = ui._add_label(col, sub, 11, sub_colour)
	sl.name = "RelicChoiceState"
	sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t = ui._add_label(col, full_text, 12, UITheme.TEXT)
	t.name = "RelicChoiceText"
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.max_lines_visible = 3
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for l in [name, t]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.pressed.connect(pick_relic.bind(id, slot, rid))
	return b

func _style_tile(b, colour, chosen):
	var s = UITheme.box(Color(colour, 0.16) if chosen else Color(0.03, 0.05, 0.14, 0.85), colour if chosen else Color(colour, 0.35), 2 if chosen else 1, 8)
	var h = s.duplicate()
	h.border_color = colour
	for st in ["normal", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, s)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("hover_pressed", h)

# Would `rid`, equipped in another slot, be allowed here once it leaves that slot?
func _can_move_relic(id, slot, rid) -> bool:
	var from = prog().loadout(id).find(rid)
	if from < 0 or from == slot:
		return false
	var saved = prog().profile["loadouts"]
	var had = saved.has(id)
	var keep = saved.get(id, []).duplicate()
	prog().equip_relic(id, from, "")
	var ok = prog().why_cannot_equip(id, slot, rid) == ""
	if had:
		saved[id] = keep
	else:
		saved.erase(id)
	return ok

# A tap on a relic card: equip it in the slot and close the picker. A relic from another slot moves here, and the
# relic this slot held goes to that slot when it may. Tapping the relic already in the slot just closes the picker.
func pick_relic(id, slot, rid):
	_show_relic_slot(slot)
	var before = prog().loadout(id)
	if rid != before[slot]:
		var from = before.find(rid)
		if from >= 0 and from != slot and prog().why_cannot_equip(id, slot, rid) != "" and _can_move_relic(id, slot, rid):
			prog().equip_relic(id, from, "")
			prog().equip_relic(id, slot, rid)
			if before[slot] != "":
				prog().equip_relic(id, from, before[slot])
			ui.saves.save(ui.PROFILE, ui.profile)
			relic_pick_slot = -1
			ui.message = ""
			ui.sfx("equip")
			MenuFx.relic_set(ui, slot)
			refresh_champion(id)
		else:
			_on_relic_set(id, slot, rid)
	else:
		relic_pick_slot = -1
		refresh_champion(id)

# Before the picker closes: when the slot's panel is scrolled up out of view (a pick far down a long list), scroll
# the list up to it, so the page that is rebuilt next (it keeps the scroll place) shows the slot with its new relic.
func _show_relic_slot(slot):
	var sc = detail_scroll
	if not is_instance_valid(sc) or not sc.is_inside_tree():
		return
	var panel = sc.find_child("RelicSlot%d" % slot, true, false)
	if panel == null:
		return
	var top = panel.global_position.y - sc.global_position.y
	if top < 0 or top + panel.size.y > sc.size.y:
		sc.scroll_vertical = int(max(0.0, sc.scroll_vertical + top - 60))

func _on_relic_slot(id, slot):
	relic_pick_slot = -1 if relic_pick_slot == slot else slot
	refresh_champion(id)
	if relic_pick_slot >= 0:
		_scroll_to(detail_scroll, relic_picker)

# Bring a part of the page into view once it has been laid out (the relic picker opens below the slots).
func _scroll_to(sc, target):
	if not is_instance_valid(sc) or not is_instance_valid(target) or not sc.is_inside_tree():
		return
	var tree = sc.get_tree()
	await tree.process_frame
	await tree.process_frame
	if is_instance_valid(sc) and is_instance_valid(target):
		sc.scroll_vertical = int(max(0.0, target.global_position.y - sc.global_position.y + sc.scroll_vertical - 150))

func _on_relic_set(id, slot, rid):
	var why = prog().why_cannot_equip(id, slot, rid)
	ui.message = why
	if why != "":
		ui.sfx("deny")
	if why == "":
		prog().equip_relic(id, slot, rid)
		ui.saves.save(ui.PROFILE, ui.profile)
		relic_pick_slot = -1
		if rid != "":
			ui.sfx("equip")
			MenuFx.relic_set(ui, slot)
	refresh_champion(id)

# The signature slot: holds only this champion's signature relic, fills itself once the relic is owned, and can
# be switched off (Progression.signature_on).
func _signature_slot(slot_row, id):
	var panel = PanelContainer.new()
	panel.name = "SignatureSlot"
	panel.custom_minimum_size = Vector2(240, 150)
	panel.add_theme_stylebox_override("panel", UITheme.glass(false, 8))
	slot_row.add_child(panel)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	UITheme.caption(ui._add_label(v, "SIGNATURE", 12))
	var sig = prog().signature_relic(id)
	if sig == "":
		ui._add_label(v, "No signature relic.", 13, UITheme.FAINT)
		return
	_relic_face(v, sig, not prog().signature_on(id))
	var half = db().relic_half(sig)   # its card half rides on the champion card (tools/relic_halves.py)
	if half != "":
		var hl = ui._add_label(v, "On the champion card: " + str(db().items[half]["text"]), 12, UITheme.GOLD_DIM)
		hl.name = "SignatureHalf"
		hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hl.custom_minimum_size.x = 220
	if not prog().signature_owned(id):
		ui._add_label(v, prog().why_no_signature(id), 12, UITheme.FAINT).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		return
	var on = prog().signature_on(id)
	var b = ui._add_button(v, "Switch off" if on else "Switch on", _on_signature_toggle.bind(id, not on))
	b.name = "SignatureToggle"
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN

func _on_signature_toggle(id, on):
	prog().set_signature_on(id, on)
	ui.saves.save(ui.PROFILE, ui.profile)
	refresh_champion(id)

# Relic sets (src/content/relic_sets.gd): which sets the equipped relics belong to and the bonuses they turn on.
func _relic_set_lines(body, equipped):
	var sets = RelicSets.progress(db(), equipped)
	for st in sets:
		var row = HBoxContainer.new()
		row.name = "RelicSet"
		row.add_theme_constant_override("separation", 10)
		body.add_child(row)
		row.add_child(StatIcon.make("gem", 20, UITheme.GOLD if st["active"] else UITheme.DIM))
		var col = VBoxContainer.new()
		col.add_theme_constant_override("separation", 0)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		UITheme.heading(ui._add_label(col, "SET: %s  %d / %d" % [st["name"].to_upper(), int(st["have"]), int(st["size"])], 12), 12,
			UITheme.GOLD if st["active"] else UITheme.DIM, 1, 700)
		for b in st["bonuses"]:
			var l = ui._add_label(col, "%s %d relics: %s" % ["ON" if b["active"] else "-", int(b["count"]), b["text"]], 12,
				UITheme.TEXT if b["active"] else UITheme.FAINT)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

# Saved relic builds: name the current loadout and switch between builds outside an adventure.
func _builds_section(body, id):
	UITheme.caption(ui._add_label(body, "SAVED BUILDS", 13))
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	body.add_child(row)
	var name_box = LineEdit.new()
	name_box.placeholder_text = "Build name"
	name_box.custom_minimum_size.x = 220 if not upright_pages() else 0
	name_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL if upright_pages() else Control.SIZE_FILL
	name_box.max_length = 30
	row.add_child(name_box)
	ui._add_button(row, "Save current relics", _on_save_build.bind(id, name_box))
	var builds = prog().relic_builds(id)
	if builds.is_empty():
		ui._add_label(body, "No saved builds yet. Equip relics, name the build and save it.", 13, UITheme.DIM)
	for i in range(builds.size()):
		var b = builds[i]
		var line = HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		body.add_child(line)
		var names = []
		for rid in b["relics"]:
			if str(rid) != "":
				names.append(db().relics.get(rid, {}).get("name", "(missing relic)"))
		var l = ui._add_label(line, "%s:  %s" % [b["name"], ", ".join(PackedStringArray(names)) if not names.is_empty() else "(no relics)"], 13)
		l.custom_minimum_size.x = 420
		if upright_pages():   # 600 wide: the names wrap beside the two buttons
			l.custom_minimum_size.x = 0
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ui._add_button(line, "Equip", _on_apply_build.bind(id, i))
		ui._add_button(line, "Delete", _on_delete_build.bind(id, i))

func _on_save_build(id, name_box):
	ui.message = prog().save_relic_build(id, name_box.text)
	if ui.message == "":
		ui.message = "Build saved."
		ui.saves.save(ui.PROFILE, ui.profile)
	refresh_champion(id)

func _on_apply_build(id, index):
	var problems = prog().apply_relic_build(id, index)
	ui.message = "Build equipped." if problems.is_empty() else "Equipped what was possible. " + " ".join(PackedStringArray(problems))
	ui.saves.save(ui.PROFILE, ui.profile)
	refresh_champion(id)

func _on_delete_build(id, index):
	prog().delete_relic_build(id, index)
	ui.saves.save(ui.PROFILE, ui.profile)
	refresh_champion(id)

func _relic_ids():
	var out = []
	for rid in db().relics:
		if str(rid).contains(RelicRanks.SEP):   # upgraded relics are built from these, not listed
			continue
		if int(ui.profile["relics"].get(rid, 0)) > 0 or ui.profile.get("sandbox", false):
			out.append(rid)
	return out

func _on_upgrade_relic(champ_id, relic_id):
	ui.message = prog().why_cannot_upgrade_relic(relic_id)
	if ui.message == "":
		prog().upgrade_relic(relic_id)
		ui.sfx("gem")
		ui.message = "%s upgraded." % db().relics[relic_id]["name"]
		ui.save_profile()
	refresh_champion(champ_id)

# ---------- quests, challenges and achievements ----------
const PERIOD_TITLES = {"daily": "DAILY QUESTS", "weekly": "WEEKLY QUESTS", "monthly": "MONTHLY CHALLENGES"}
var quests_scroll = null       # the Quests page's scroll list (tests read it)
var quest_filter = "open"      # achievements shown: "open" or "all"
var achievement_group = "account"   # "account" or "champions"
var achievement_champion = ""  # the champion shown on the Champions tab

func show_quests():
	var keep = quests_scroll.scroll_vertical if ui.screen == "quests" and is_instance_valid(quests_scroll) else 0
	ui.screen = "quests"
	var g = ui.goals
	var now = ui.local_now()
	if g.refresh(now):
		ui.saves.save(ui.PROFILE, ui.profile)
	var top = hub_page("Quests", "quests", quests_section, achievement_group if quests_section == "achievements" else "")
	# The whole page scrolls as one list, so the achievements get the full screen height (on a phone the quest
	# panels above them used to leave only a sliver for their own small list).
	var page_scroll = ScrollContainer.new()
	page_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	top.add_child(page_scroll)
	quests_scroll = page_scroll
	_restore_scroll(page_scroll, keep)   # claiming or switching a tab redraws the page: stay where you were
	var page = VBoxContainer.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation", 12)
	page_scroll.add_child(page)
	if quests_section == "achievements":
		_achievements_section(page, g, now)
		ui.render_count += 1
		return
	# Legend level
	var legend_box = _panel(page)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	legend_box.add_child(row)
	var lvl = g.legend_level()
	UITheme.heading(ui._add_label(row, "LEGEND %d" % lvl, 24), 24 if not upright_pages() else 20, UITheme.GOLD_BRIGHT, 3 if not upright_pages() else 1, 800)
	var col = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var pr = g.legend_progress()
	var bar = ProgressBar.new()
	bar.custom_minimum_size = Vector2(300 if not upright_pages() else 120, 12)
	bar.show_percentage = false
	bar.max_value = max(1, pr[1])
	bar.value = pr[0] if pr[1] > 0 else 1
	col.add_child(bar)
	var next = g.legend_rewards_at(lvl + 1)
	var line = "Max level" if pr[1] == 0 else "%d / %d XP to level %d" % [pr[0], pr[1], lvl + 1]
	if not next.is_empty():
		line += "   -   next reward: " + str(next[0].get("text", ""))
	ui._add_label(col, line, 12, UITheme.DIM)
	var ready = g.claimable_count()
	if ready > 0:
		var all_b = ui._add_button(row, "Claim all (%d)" % ready, _on_claim_all)
		UITheme.primary(all_b)
		if upright_pages():
			all_b.custom_minimum_size.x = 150
		all_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ui._add_label(legend_box, "Legend XP comes from every adventure you finish and from quests. Battles, adventures, modes and tournaments all count.", 12, UITheme.FAINT)
	# Rotating quests (upright, 600 wide: daily, weekly and monthly one under the other)
	var cols = HBoxContainer.new() if not upright_pages() else VBoxContainer.new()
	cols.add_theme_constant_override("separation", 14)
	page.add_child(cols)
	for period in ["daily", "weekly", "monthly"]:
		var box = _panel(cols, Vector2(0, 0))
		box.get_parent().size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var head = VBoxContainer.new()   # the title over its timer: three columns beside the section list are narrow
		head.add_theme_constant_override("separation", 0)
		box.add_child(head)
		var t = ui._add_label(head, PERIOD_TITLES[period], 14)
		UITheme.caption(t)
		var when = "new in " + _duration(g.time_left(period, now))
		if g.rerolls_for(period) > 0:
			when += "  -  swaps left: %d" % g.rerolls_left(period)
		ui._add_label(head, when, 11, UITheme.FAINT)
		if g.active(period).is_empty():
			ui._add_label(box, "No quests available.", 13, UITheme.DIM)
		for id in g.active(period):
			_quest_row(box, id, now)
	ui.render_count += 1

# The Achievements section of Quests: Account or one champion's (the section list picks which), claimed or not.
func _achievements_section(page, g, now):
	var ach_head = HBoxContainer.new()
	ach_head.add_theme_constant_override("separation", 12)
	page.add_child(ach_head)
	var at = ui._add_label(ach_head, "ACHIEVEMENTS", 14)
	UITheme.caption(at)
	var acc = g.achievement_count("account")
	var champs = _achievement_champions()
	var cdone = 0
	var ctotal = 0
	for c in champs:
		var n = g.achievement_count(c)
		cdone += n[0]
		ctotal += n[1]
	ui._add_label(ach_head, ("Account  %d / %d" % acc) if achievement_group != "champions" else ("Champions  %d / %d" % [cdone, ctotal]), 13, UITheme.DIM).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var spacer = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ach_head.add_child(spacer)
	for f in [["open", "Not claimed"], ["all", "All"]]:
		UITheme.tab(ui._add_button(ach_head, f[1], _on_quest_filter.bind(f[0])), quest_filter == f[0])
	var group = "account"
	if achievement_group == "champions":
		if not champs.has(achievement_champion):
			achievement_champion = _first_ready_champion(champs)
		group = achievement_champion
		var pick_row = HBoxContainer.new()
		pick_row.add_theme_constant_override("separation", 10)
		page.add_child(pick_row)
		ui._add_label(pick_row, "Champion", 13, UITheme.DIM)
		var pick = OptionButton.new()
		pick.custom_minimum_size.x = 320
		for c in champs:
			var n = g.achievement_count(c)
			var waiting = g.achievements(c).filter(func(x): return g.can_claim(x)).size()
			pick.add_item("%s   %d / %d%s" % [db().champions[c]["name"], n[0], n[1], ("   (%d ready)" % waiting) if waiting > 0 else ""])
			pick.set_item_metadata(pick.item_count - 1, c)
		pick.select(max(0, champs.find(achievement_champion)))
		pick.item_selected.connect(func(i): _on_achievement_champion(pick.get_item_metadata(i)))
		pick_row.add_child(pick)
		if champs.is_empty():
			ui._add_label(page, "Unlock a champion to see their achievements.", 13, UITheme.DIM)
	var grid = GridContainer.new()
	grid.columns = max(1, int((page_w() + 14.0) / (390.0 + 14.0)))
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 10)
	page.add_child(grid)
	var list = g.achievements(group) if group != "" else []
	if quest_filter == "open":
		list = list.filter(func(id): return not g.is_claimed(id))
	# Ready to claim first, then the closest to done.
	var keys = g.batch(func():
		var k = {}
		for id in list:
			k[id] = [not g.can_claim(id), -float(g.progress(id)) / max(1, int(g.quest(id)["target"]))]
		return k)
	list.sort_custom(func(a, b): return keys[a] < keys[b])
	for id in list:
		# Cells build as they scroll into view (LazyList); a built cell grows to fit its text.
		LazyList.slot(grid, Vector2(390, 96), func(slot): _quest_row(_panel(slot, Vector2(390, 0)), id, now), true)
	if list.is_empty() and group != "":
		ui._add_label(grid, "Every achievement here is claimed." if quest_filter == "open" else "No achievements.", 13, UITheme.DIM)

# Puts a redrawn page's scroll list back where it was, once the new page has been laid out.
func _restore_scroll(sc, v):
	if v <= 0 or not sc.is_inside_tree():
		return
	# twice: on the first frame the rebuilt details may not be laid out yet, so the scroll range is still too
	# short and the place is clamped to the top (choosing or levelling a treasure jumped back up, 2026-12-08)
	var tree = sc.get_tree()
	await tree.process_frame
	if is_instance_valid(sc):
		sc.scroll_vertical = v
	await tree.process_frame
	if is_instance_valid(sc) and sc.scroll_vertical < v:
		sc.scroll_vertical = v

# Unlocked champions, in roster order, for the Champions achievement tab.
func _achievement_champions():
	var out = []
	for c in db().champions:
		if prog().is_unlocked(c) and not ui.goals.achievements(c).is_empty():
			out.append(c)
	out.sort_custom(func(a, b): return str(db().champions[a]["name"]) < str(db().champions[b]["name"]))
	return out

func _show_champion_achievements(champ):
	achievement_group = "champions"
	achievement_champion = champ
	show_quests()

func _first_ready_champion(champs):
	for c in champs:
		if ui.goals.achievements(c).any(func(x): return ui.goals.can_claim(x)):
			return c
	return champs[0] if not champs.is_empty() else ""

func _quest_row(box, id, now = -1):
	var g = ui.goals
	var q = g.quest(id)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	var col = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 2)
	row.add_child(col)
	var name = ui._add_label(col, q["name"], 14)
	UITheme.heading(name, 14, UITheme.GOLD if not g.is_claimed(id) else UITheme.FAINT, 1, 700)
	var text = ui._add_label(col, q["text"], 12, UITheme.TEXT if not g.is_claimed(id) else UITheme.FAINT)
	# Wrapping lets the three quest columns share the screen width.
	for l in [name, text]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var bar = ProgressBar.new()
	bar.custom_minimum_size = Vector2(110, 8)   # three quest columns beside the section list on a 1280 screen
	bar.show_percentage = false
	bar.max_value = int(q["target"])
	bar.value = g.progress(id)
	col.add_child(bar)
	ui._add_label(col, "%d / %d   -   %s" % [g.progress(id), int(q["target"]), _reward_text(q.get("reward", {}), q.get("champion", ""))], 11, UITheme.DIM).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var buttons = VBoxContainer.new()
	buttons.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(buttons)
	if g.is_claimed(id):
		ui._add_label(buttons, "CLAIMED", 11, UITheme.FAINT)
	else:
		var b = ui._add_button(buttons, "Claim", _on_claim.bind(id))
		b.disabled = not g.can_claim(id)
		if g.can_claim(id):
			UITheme.primary(b)
		if now >= 0 and g.can_reroll(id, now):
			var swap = ui._add_button(buttons, "Swap", _on_reroll.bind(id))
			swap.tooltip_text = "Replace this quest with another one (%d swap%s left)." % [g.rerolls_left(q["period"]), "" if g.rerolls_left(q["period"]) == 1 else "s"]

const REWARD_NAMES = {"legend_xp": "Legend XP", "fragments": "fragments", "wild_fragments": "wild fragments", "star_crystals": "star crystals",
	"nova_crystals": "Nova crystals", "gemstones": "gemstones", "stardust": "stardust", "pet_treats": "Pet Treats"}

func _reward_text(r, champ):
	var parts = []
	for k in r:
		if k == "relics":
			for rid in r[k]:
				parts.append(db().relics.get(rid, {}).get("name", rid))
		else:
			var label = REWARD_NAMES.get(k, k)
			if k == "fragments" and champ != "":
				label = ui.goals.short_name(db().champions.get(champ, {}).get("name", "")) + " fragments"
			parts.append("%d %s" % [int(r[k]), label])
	return ", ".join(PackedStringArray(parts))

static func _duration(seconds):
	var s = max(0, int(seconds))
	if s >= 86400:
		return "%dd %dh" % [s / 86400, (s % 86400) / 3600]
	return "%dh %dm" % [s / 3600, (s % 3600) / 60]

func _on_quest_filter(f):
	quest_filter = f
	show_quests()

func _on_achievement_group(grp):
	achievement_group = grp
	quests_section = "achievements"
	show_quests()

func _on_achievement_champion(champ):
	achievement_champion = champ
	show_quests()

func _on_claim(id):
	var levels = ui.goals.claim(id)
	ui.sfx("fanfare" if not levels.is_empty() else "coins")
	ui.message = "Claimed %s." % ui.goals.quest(id)["name"]
	if not levels.is_empty():
		ui.message += "  Legend level %d!" % int(levels[-1])
	ui.saves.save(ui.PROFILE, ui.profile)
	show_quests()

func _on_claim_all():
	var out = ui.goals.claim_all()
	if not out["claimed"].is_empty():
		ui.sfx("fanfare" if not out["legend_levels"].is_empty() else "coins")
		ui.message = "Claimed %d reward%s." % [out["claimed"].size(), "" if out["claimed"].size() == 1 else "s"]
		if not out["legend_levels"].is_empty():
			ui.message += "  Legend level %d!" % int(out["legend_levels"][-1])
	ui.saves.save(ui.PROFILE, ui.profile)
	show_quests()

func _on_reroll(id):
	var new_id = ui.goals.reroll(id, ui.local_now())
	if new_id != "":
		ui.sfx("dice")
		ui.message = "Swapped for %s." % ui.goals.quest(new_id)["name"]
		ui.saves.save(ui.PROFILE, ui.profile)
	show_quests()

# ---------- single battles ----------
# ---------- cosmetics ----------
var cosmetics_screen = null

func show_cosmetics():
	ui.screen = "cosmetics"
	var page = hub_page("Collection", "collection", "cosmetics")
	if cosmetics_screen == null:
		cosmetics_screen = load(COSMETICS_SCREEN).new(ui)
	cosmetics_screen.show(page)
	ui.message = ""
	ui.render_count += 1

# ---------- pets ----------
var pets_screen = null
var pets_back = null   # where Back goes (the home list, Quests or Cosmetics)

func show_pets(back_to = null):
	pets_back = back_to
	ui.screen = "pets"
	var page = hub_page("Collection", "collection", "pets", "", pets_back)
	if pets_screen == null:
		pets_screen = load(PETS_SCREEN).new(ui)
	pets_screen.show(page)
	ui.render_count += 1

var battles_tab = "local"
var local = null
var sim_screen = null
var history_screen = null
var puzzles_screen = null
var run_history_screen = null
var tournament_screen = null

func tournament():
	if tournament_screen == null:
		tournament_screen = load(TOURNAMENT_SCREEN).new(ui)
	return tournament_screen

# astralab keeps its list pages in one centred column (about two thirds of a wide screen).
func centred_column(page, most = 1240.0) -> VBoxContainer:
	var centre = HBoxContainer.new()
	centre.size_flags_vertical = Control.SIZE_EXPAND_FILL
	centre.alignment = BoxContainer.ALIGNMENT_CENTER
	page.add_child(centre)
	var col = VBoxContainer.new()
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var room = page_w()
	col.custom_minimum_size = Vector2(min(room, max(most * 0.62, min(most, room * 0.68))), 0)
	col.add_theme_constant_override("separation", 10)
	centre.add_child(col)
	return col

func show_battles():
	ui.screen = "battles"
	var page = hub_page("Battles", "battles", battles_tab)
	if battles_tab == "local":
		if local == null:
			local = LocalScreen.new(ui)
		local.show(page)
		ui.render_count += 1
		return
	if battles_tab == "puzzles":
		if puzzles_screen == null:
			puzzles_screen = load(PUZZLES_SCREEN).new(ui)
		puzzles_screen.show(centred_column(page))
		ui.render_count += 1
		return
	if battles_tab == "history":
		if history_screen == null:
			history_screen = load(HISTORY_SCREEN).new(ui)
		history_screen.show(centred_column(page))
		ui.render_count += 1
		return
	if battles_tab == "runs":
		if run_history_screen == null:
			run_history_screen = load(RUN_HISTORY_SCREEN).new(ui)
		run_history_screen.show(centred_column(page))
		ui.render_count += 1
		return
	if battles_tab == "tournament":
		tournament().show(centred_column(page))
		ui.render_count += 1
		return
	if battles_tab == "sim":
		if sim_screen == null:
			sim_screen = load(SIM_SCREEN).new(ui)
		sim_screen.show(page)
		ui.render_count += 1
		return
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	var grid = GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	scroll.add_child(grid)
	var ids = db().encounters.keys()
	ids.sort()
	ids.reverse()
	for id in ids:
		var enc = db().encounters[id]
		var mine = db().decks[enc["player"]["deck"]] if db().decks.has(enc["player"].get("deck", "")) else {"name": "Custom"}
		var theirs = db().decks[enc["enemy"]["deck"]] if db().decks.has(enc["enemy"].get("deck", "")) else {"name": "Custom"}
		var panel = PanelContainer.new()
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(panel)
		var row = HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		panel.add_child(row)
		var art = ui.CardWidget.new()
		art.custom_minimum_size = Vector2(110, 110)
		art.setup({"art_only": true, "id": id, "kind": "spell"})
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(art)
		var col = VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		var t = ui._add_label(col, enc["name"].to_upper(), 17)
		UITheme.heading(t, 17, UITheme.GOLD, 2, 700)
		t.clip_text = true
		ui._add_label(col, "%s  vs  %s" % [mine["name"], theirs["name"]], 12, UITheme.DIM)
		ui._add_label(col, enc.get("description", ""), 12)
		var go = ui._add_button(row, "Fight", ui.start_game.bind(id))
		UITheme.primary(go)
		go.custom_minimum_size = Vector2(90, 40)
		go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ui.render_count += 1

# ---------- tutorial ----------
# A brand-new profile is offered the guided adventure once, on the main menu (Start or Skip).
func wants_tutorial_offer() -> bool:
	var p = ui.profile
	return not p.get("tutorial_prompted", false) and p.get("tutorials", {}).is_empty() and int(p.get("adventures", {}).get("started", 0)) == 0 \
		and not ui.Tutorial.guided().is_empty() and ui.PROFILE != "sandbox"

func _tutorial_offer(page):
	var panel = PanelContainer.new()
	panel.name = "TutorialOffer"
	panel.add_theme_stylebox_override("panel", UITheme.glow_box(Color(0.03, 0.05, 0.15, 0.95), UITheme.GOLD, Color(UITheme.GOLD, 0.25), 1, 10, 12))
	_corner(page).add_child(panel)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	UITheme.heading(ui._add_label(v, "NEW HERE?", 14), 14, UITheme.GOLD, 3, 700)
	ui._add_label(v, "Take the guided tutorial: a short first adventure that teaches battles, the map, rewards and relics, then a tour of the Adventure page.", 14)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	UITheme.primary(ui._add_button(row, "Start tutorial", ui.start_guided_tutorial)).name = "StartTutorial"
	ui._add_button(row, "Skip", ui.skip_guided_tutorial).name = "SkipTutorialOffer"

# ---------- phone downloads: card art (src/content/art_pack.gd) and music (src/content/music_pack.gd) ----------
# Phones download the card pictures and most of the music separately; until they are in, the main menu offers them
# in the notice column, one at a time: a download in progress first, then the card art, then the music.
const PACK_WORDS = {
	"art": {"node": "Art", "title": "CARD ART", "new_title": "NEW CARD ART", "filter": "Card art",
		"offer": "Card pictures are a separate download (%s) so the app stays small. Until then cards show drawn art.",
		"newer": "This version has new card pictures (%s). Your current ones stay until you update."},
	"music": {"node": "Music", "title": "MUSIC", "new_title": "NEW MUSIC", "filter": "Music",
		"offer": "The full soundtrack, with music for every region and boss, is a separate download (%s) so the app stays small. Until then a few core tracks play.",
		"newer": "This version has new music (%s). Your current music plays until you update."},
	# the Windows zip build's picture download (src/content/pc_art.gd, a zip; updates fetch only changed pictures)
	"art_pc": {"node": "Art", "title": "CARD ART", "new_title": "NEW CARD ART", "filter": "Card art", "ext": "*.zip",
		"offer": "Card pictures are a separate download (%s) so the game download stays small. Until then cards show drawn art.",
		"newer": "This version has new or changed card pictures (%s to download). Your current ones show until then.",
		"check": "Your card pictures need a check against this version (up to %s to download, usually far less)."},
	# the Windows build's pack (tools/windows/pc_audio.py) also holds the keyword, region and champion sounds
	"music_pc": {"node": "Music", "title": "MUSIC & SOUNDS", "new_title": "NEW MUSIC & SOUNDS", "filter": "Music and sounds",
		"offer": "The full soundtrack and the keyword, region and champion sounds are a separate download (%s) so the game download stays small. Until then a few core tracks and simpler sounds play.",
		"newer": "This version has new music and sounds (%s). Your current ones play until it is in."},
}

func _pack_words(kind) -> Dictionary:
	if kind == "music":
		return PACK_WORDS["music_pc"] if ui.MusicPack.sounds() else PACK_WORDS["music"]
	return PACK_WORDS["art_pc"] if ui.PcArt.split() else PACK_WORDS["art"]

func _pack(kind):
	return ui.MusicPack if kind == "music" else ui.art_pack()

func _pack_download(kind):
	return ui.music_download if kind == "music" else ui.art_download

func pack_busy(kind) -> bool:
	var dl = _pack_download(kind)
	return dl != null and (dl.busy or dl.installing)

func _pack_wanted(kind) -> bool:
	var hidden = ui.music_offer_hidden if kind == "music" else ui.art_offer_hidden
	return pack_busy(kind) or (_pack(kind).status() in ["missing", "outdated", "unchecked"] and not hidden)

func wants_art_offer() -> bool:
	return _pack_wanted("art")

func wants_music_offer() -> bool:
	return _pack_wanted("music")

# Which download the home screen offers now ("art", "music" or "").
func pack_offer_kind() -> String:
	for kind in ["art", "music"]:
		if pack_busy(kind):
			return kind
	for kind in ["art", "music"]:
		if _pack_wanted(kind):
			return kind
	return ""

func _pack_offer(parent, kind):
	var w = _pack_words(kind)
	var pack = _pack(kind)
	var nm = w["node"]
	var panel = PanelContainer.new()
	panel.name = nm + "Offer"
	panel.add_theme_stylebox_override("panel", UITheme.glow_box(Color(0.03, 0.05, 0.15, 0.95), UITheme.GOLD, Color(UITheme.GOLD, 0.25), 1, 10, 12))
	_corner(parent).add_child(panel)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	var status = pack.status()
	var outdated = status in ["outdated", "unchecked"]
	UITheme.heading(ui._add_label(v, w["new_title"] if outdated else w["title"], 14), 14, UITheme.GOLD, 3, 700)
	var dl = _pack_download(kind)
	if dl != null and (dl.busy or dl.installing):
		var text = ui._add_label(v, dl.status_text(), 14)
		text.name = nm + "Status"
		var bar = ProgressBar.new()
		bar.name = nm + "Progress"
		bar.custom_minimum_size = Vector2(0, 14)
		bar.show_percentage = false
		bar.max_value = 1.0
		bar.value = dl.progress()
		v.add_child(bar)
		var cancel = ui._add_button(v, "Cancel", func():
			dl.cancel()
			show_menu())
		cancel.name = nm + "Cancel"
		cancel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		var timer = Timer.new()
		timer.wait_time = 0.25
		timer.autostart = true
		timer.timeout.connect(func():
			text.text = dl.status_text()
			bar.value = dl.progress())
		panel.add_child(timer)
		return
	ui._add_label(v, (w["check"] if status == "unchecked" else w["newer"] if outdated else w["offer"]) % pack.size_text(), 14)
	if dl != null and dl.last_error != "":
		ui._add_label(v, dl.last_error, 13, Color(1.0, 0.6, 0.55)).name = nm + "Error"
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	UITheme.primary(ui._add_button(row, "Download" if status == "unchecked" else "Download (%s)" % pack.size_text(), func():
		if kind == "music":
			ui.start_music_download()
		else:
			ui.start_art_download()
		show_menu())).name = nm + "Download"
	ui._add_button(row, "Install from file", _pick_pack_file.bind(kind)).name = nm + "FromFile"
	ui._add_button(row, "Later", func():
		if kind == "music":
			ui.music_offer_hidden = true
		else:
			ui.art_offer_hidden = true
		show_menu()).name = nm + "Later"

# Offline install: the .pck from the release page, picked with the system file picker.
func _pick_pack_file(kind):
	var dialog = FileDialog.new()
	dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.filters = PackedStringArray([str(_pack_words(kind).get("ext", "*.pck")) + " ; " + _pack_words(kind)["filter"]])
	dialog.title = "Choose %s" % _pack(kind).file_name()
	if OS.has_feature("android"):
		dialog.use_native_dialog = true   # the system file picker; it hands back a content:// path FileAccess can read
	dialog.size = Vector2i(900, 600)
	dialog.file_selected.connect(func(path):
		dialog.queue_free()
		if kind == "music":
			ui.install_music_file(path)
		else:
			ui.install_art_file(path))
	dialog.canceled.connect(func(): dialog.queue_free())
	ui.add_child(dialog)
	dialog.popup_centered()

# ---------- in-game updates (src/update/) ----------
# Notices on the home screen (tutorial, update, card art; one column so several never overlap). The column sits in
# the bottom right corner above Credits and grows upwards, so it always ends on the screen: 2.0 and 2.1 put it under
# the menu list, which already reaches the bottom of an 800 px high page, and the Update now button was below the
# screen on PC and phone (found 2026-12-07 with 2.0 against the live 2.1 release).
const CORNER_RIGHT = 40
const CORNER_BOTTOM = 44
func _corner(page) -> VBoxContainer:
	var col = page.get_node_or_null("CornerOffers")
	if col == null:
		col = VBoxContainer.new()
		col.name = "CornerOffers"
		col.custom_minimum_size.x = 520
		col.z_index = 5
		col.add_theme_constant_override("separation", 10)
		page.add_child(col)
		_pin_bottom_right(col, CORNER_RIGHT)
		col.offset_top = -CORNER_BOTTOM
		col.offset_bottom = -CORNER_BOTTOM
	return col

# What the main menu shows about updates. The menu is only rebuilt when this changes, so the quiet check that runs
# each time the menu opens never redraws it under the player's finger unless it found something.
var _update_sig = []
func update_signature() -> Array:
	var u = ui.updater
	if u == null:
		return []
	return [wants_update_offer(), "idle" if u.quiet() else u.phase, u.message if not u.quiet() else "", u.notice, str(u.offer().get("version", ""))]

func wants_update_offer() -> bool:
	var u = ui.updater
	if u == null:
		return false
	if (u.busy() and not u.quiet()) or u.phase in ["ready", "error"] or u.notice != "":
		return true
	return not ui.update_offer_hidden and Updater.can_install(u.kind) and not u.offer().is_empty() and \
		Updater.asset_name(u.offer(), u.kind) != ""

func _update_offer(parent):
	var panel = PanelContainer.new()
	panel.name = "UpdateOffer"
	panel.add_theme_stylebox_override("panel", UITheme.glow_box(Color(0.03, 0.05, 0.15, 0.95), UITheme.GOLD, Color(UITheme.GOLD, 0.25), 1, 10, 12))
	_corner(parent).add_child(panel)
	update_box(panel, false)

# The update panel's contents, shared by the main menu and Settings > Updates (`in_settings`).
func update_box(parent, in_settings):
	var u = ui.updater
	var v = VBoxContainer.new()
	v.name = "UpdateBox"
	v.add_theme_constant_override("separation", 6)
	parent.add_child(v)
	var rel = u.offer(in_settings) if u != null else {}
	if u == null:
		UITheme.heading(ui._add_label(v, "UPDATES", 14), 14, UITheme.GOLD, 3, 700)
		_wrapped(v, "This is Realmsworn %s. Updates are checked in the installed game (Windows download and Android). This copy runs from the Godot editor or a tool, so it never updates itself." % ui.VERSION)
		_releases_button(v)
		return
	var title = "UPDATES"
	match "idle" if u.quiet() and not in_settings else u.phase:
		"checking":
			title = "CHECKING FOR UPDATES"
		"downloading", "unpacking":
			title = "UPDATING"
		"ready":
			title = "UPDATE READY"
		"error":
			title = "UPDATE PROBLEM"
		_:
			if u.notice != "" and not in_settings:
				title = "UPDATED" if u.notice.begins_with("Updated") else "UPDATE PROBLEM"
			elif not rel.is_empty():
				title = "UPDATE AVAILABLE"
	UITheme.heading(ui._add_label(v, title, 14), 14, UITheme.GOLD, 3, 700)
	if u.notice != "" and not in_settings and not u.busy() and u.phase != "ready":
		_wrapped(v, u.notice)
		ui._add_button(v, "OK", func():
			u.notice = ""
			show_menu()).name = "UpdateNoticeOk"
		return
	if u.phase in ["downloading", "unpacking"]:
		var text = _wrapped(v, u.status_text())
		text.name = "UpdateStatus"
		var bar = ProgressBar.new()
		bar.name = "UpdateProgress"
		bar.custom_minimum_size = Vector2(0, 14)
		bar.show_percentage = false
		bar.max_value = 1.0
		bar.value = max(0.0, u.progress())
		v.add_child(bar)
		if u.phase == "downloading":
			var cancel = ui._add_button(v, "Cancel", u.cancel)
			cancel.name = "UpdateCancel"
			cancel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		var timer = Timer.new()
		timer.wait_time = 0.25
		timer.autostart = true
		timer.timeout.connect(func():
			text.text = u.status_text()
			bar.value = max(0.0, u.progress()))
		v.add_child(timer)
		return
	if u.phase == "ready":
		_wrapped(v, u.message)
		var go = UITheme.primary(ui._add_button(v, "Restart and update" if u.kind == "windows_zip" else "Install update", u.install))
		go.name = "UpdateInstall"
		go.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		return
	if u.phase == "error" or (u.message != "" and in_settings):
		var l = _wrapped(v, u.message)
		l.name = "UpdateMessage"
		if u.phase == "error":
			l.add_theme_color_override("font_color", Color(1.0, 0.6, 0.55))
	if in_settings:
		_wrapped(v, "This is Realmsworn %s (%s)." % [ui.VERSION, _build_name(u.kind)], UITheme.DIM)
	if u.kind == "store":
		_wrapped(v, "Updates come from the Microsoft Store.", UITheme.DIM)
		return
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	if not rel.is_empty():
		var asset = Updater.asset_name(rel, u.kind)
		_wrapped(v, "Realmsworn %s is out (you have %s).%s" % [rel["version"], ui.VERSION,
			" You skipped it earlier." if in_settings and str(u.state().get("skipped", "")) == str(rel["version"]) else ""])
		# The menu panel stays short so it fits under the card fan (Thomas, 2026-12-07: "not cover the cards");
		# Settings shows the notes.
		var notes = Updater.notes_preview(rel.get("notes", ""), 8) if in_settings else ""
		if notes != "":
			_wrapped(v, notes, UITheme.DIM, 12).name = "UpdateNotes"
		v.add_child(row)
		if asset != "":
			var mb = max(1, int(round(int(rel["assets"][asset]["size"]) / 1000000.0)))
			UITheme.primary(ui._add_button(row, "Update now (%d MB)" % mb, u.download)).name = "UpdateNow"
		if not in_settings:
			ui._add_button(row, "Later", func():
				ui.update_offer_hidden = true
				show_menu()).name = "UpdateLater"
			ui._add_button(row, "Skip version", u.skip.bind(rel["version"])).name = "UpdateSkip"
	else:
		v.add_child(row)
	if in_settings or u.phase == "error":
		if u.phase == "error" and not rel.is_empty():
			ui._add_button(row, "Try again", u.download).name = "UpdateRetry"
		else:
			ui._add_button(row, "Check now", u.check.bind(true)).name = "UpdateCheck"
		_releases_button(row)

func _build_name(kind) -> String:
	match kind:
		"windows_zip":
			return "Windows download"
		"android":
			return "Android"
		"store":
			return "Microsoft Store"
	return "not an installed build"

func _releases_button(parent):
	var b = ui._add_button(parent, "Releases page", func(): OS.shell_open(Updater.RELEASES_PAGE))
	b.name = "UpdateReleases"
	b.tooltip_text = Updater.RELEASES_PAGE
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN

func _wrapped(parent, text, colour = null, size = 14):
	var l = ui._add_label(parent, text, size, colour if colour != null else ui.TEXT_COLOR)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 440
	return l

# The update service changed: rebuild what shows it.
func refresh_update_box():
	if ui.screen == "menu":
		if update_signature() != _update_sig:
			show_menu()
	elif ui.screen == "settings" and settings_screen != null and settings_screen.tab == "updates":
		show_settings()

func show_tutorials():
	ui.screen = "tutorials"
	var page = hub_page("Settings", "settings", "tutorial")
	ui._add_label(page, "A guide at your side: a first adventure, short lessons (each one a small battle; the tips move on as you play) and page tours.", 14, UITheme.DIM)
	var done = ui.profile.get("tutorials", {})
	var all = ui.Tutorial.lessons()
	var g = ui.Tutorial.guided()
	if not g.is_empty():
		var gp = PanelContainer.new()
		gp.name = "GuidedAdventure"
		gp.add_theme_stylebox_override("panel", UITheme.glass(true))
		gp.custom_minimum_size = Vector2(1214, 0) if not upright_pages() else Vector2.ZERO
		page.add_child(gp)
		var grow = HBoxContainer.new()
		grow.add_theme_constant_override("separation", 14)
		gp.add_child(grow)
		var gcol = VBoxContainer.new()
		gcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grow.add_child(gcol)
		UITheme.caption(ui._add_label(gcol, "GUIDED ADVENTURE", 12))
		UITheme.upright_wrap(UITheme.heading(ui._add_label(gcol, str(g.get("name", "")).to_upper(), 22), 22, UITheme.GOLD, 3, 700))
		ui._add_label(gcol, str(g.get("description", "")), 13, UITheme.DIM)
		var champ = ui.db.champions.get(g.get("champion", ""), {})
		ui._add_label(gcol, ("You play %s. " % champ["name"] if champ.has("name") else "") + ("Done" if done.has(g["id"]) else "About 15 minutes. Finish it once to keep your first relic."), 12, UITheme.GOOD if done.has(g["id"]) else UITheme.FAINT)
		var gb = ui._add_button(grow, "Again" if done.has(g["id"]) else "Start", ui.start_guided_tutorial)
		gb.name = "StartGuided"
		if not done.has(g["id"]):
			UITheme.primary(gb)
		gb.custom_minimum_size = Vector2(110, 44)
		gb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		UITheme.caption(ui._add_label(page, "LESSONS", 12))
	var grid = GridContainer.new()
	grid.columns = 2 if not upright_pages() else 1   # (upright, 600 wide: one lesson a row)
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	# the lessons and the page tours scroll under the guided adventure (seven lessons do not fit a page)
	var ls = ScrollContainer.new()
	ls.name = "LessonScroll"
	ls.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ls.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(ls)
	var lcol = VBoxContainer.new()
	lcol.add_theme_constant_override("separation", 14)
	ls.add_child(lcol)
	lcol.add_child(grid)
	for i in range(all.size()):
		var l = all[i]
		var panel = PanelContainer.new()
		panel.custom_minimum_size = Vector2(600, 96) if not upright_pages() else Vector2(0, 96)
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(panel)
		var row = HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		panel.add_child(row)
		var num = ui._add_label(row, str(i + 1), 34)
		UITheme.heading(num, 34, UITheme.GOLD if done.has(l["id"]) else UITheme.DIM, 0, 800)
		num.custom_minimum_size.x = 40
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var col = VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		var t = ui._add_label(col, str(l["name"]).to_upper(), 17)
		UITheme.heading(t, 17, UITheme.GOLD, 2, 700)
		ui._add_label(col, str(l.get("description", "")), 13, UITheme.DIM)
		if done.has(l["id"]):
			ui._add_label(col, "Done", 12, UITheme.GOOD)
		var go = ui._add_button(row, "Play" if not done.has(l["id"]) else "Again", ui.start_tutorial.bind(l["id"]))
		go.name = "Lesson_" + str(l["id"])
		if not done.has(l["id"]):
			UITheme.primary(go)
		go.custom_minimum_size = Vector2(100, 40)
		go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var tours = ui.Tutorial.tours()
	if not tours.is_empty():
		UITheme.caption(ui._add_label(lcol, "PAGE TOURS", 12))
		for tr in tours:
			var tp = PanelContainer.new()
			tp.name = "TourPanel_" + str(tr["id"])
			tp.custom_minimum_size = Vector2(600, 80) if not upright_pages() else Vector2(0, 80)
			tp.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if not upright_pages() else Control.SIZE_FILL
			lcol.add_child(tp)
			var trow = HBoxContainer.new()
			trow.add_theme_constant_override("separation", 14)
			tp.add_child(trow)
			var tcol = VBoxContainer.new()
			tcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			trow.add_child(tcol)
			UITheme.heading(ui._add_label(tcol, str(tr.get("name", "")).to_upper(), 17), 17, UITheme.GOLD, 2, 700)
			ui._add_label(tcol, str(tr.get("description", "")), 13, UITheme.DIM)
			var seen = done.has(ui.Tutorial.tour_key(tr["id"]))
			var tb = ui._add_button(trow, "Again" if seen else "Show me", func(): ui.page_tours().start(tr["id"], true))
			tb.name = "Tour_" + str(tr["id"])
			if not seen:
				UITheme.primary(tb)
			tb.custom_minimum_size = Vector2(110, 40)
			tb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ui.render_count += 1

# ---------- constellation ----------
var constellation_back = null   # where the star map's Back goes (the adventure setup page opens it too)

var star_selected = {}   # champion id -> the star whose details show (kept across redraws)

func show_constellation(champ_id, back_to = null):
	if back_to != null or ui.screen != "constellation":
		constellation_back = back_to
	ui.screen = "constellation"
	selected_champion = champ_id
	var c = db().champions[champ_id]
	var page = _header("%s  -  Constellation" % c["name"], true, constellation_back)
	var upright = upright_pages()   # 600 wide: the chips wrap, the star details sit under the chart
	var row = HBoxContainer.new() if not upright else HFlowContainer.new()
	row.add_theme_constant_override("separation", 10)
	if upright:
		row.add_theme_constant_override("h_separation", 8)
		row.add_theme_constant_override("v_separation", 6)
	page.add_child(row)
	var const_id = prog().active_constellation(champ_id)
	var pick = OptionButton.new()
	pick.name = "ConstellationVariant"
	pick.custom_minimum_size.x = 240
	pick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var ids = prog().constellations_for(champ_id)
	for i in range(ids.size()):
		pick.add_item(db().constellations[ids[i]]["name"])
		pick.set_item_metadata(i, ids[i])
	pick.select(max(0, ids.find(const_id)))
	pick.item_selected.connect(_on_variant.bind(champ_id, pick))
	pick.disabled = ui.saves.load_run(ui.PROFILE) != null
	if pick.disabled:
		pick.tooltip_text = "Finish or abandon your adventure to switch variants."
	row.add_child(pick)
	if not upright:
		var spacer = Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(spacer)
	# what you can spend, as chips (the champion's own fragments first)
	for chip in [["shard", "fragments"], ["shard", "wild_fragments"], ["star", "star_crystals"], ["spark", "nova_crystals"], ["gem", "gemstones"], ["star", "stardust"]]:
		var amount = prog().currency(prog().currency_key(champ_id, chip[1]))
		var label = "%s %d" % [CURRENCY_NAMES[chip[1]], amount]
		if UITheme.phone:
			label = "%d" % amount   # phones: the icon and the number (the name is the chip's hint): six chips ran off the edge
		_stat_chip(row, chip[0], label, CURRENCY_NAMES[chip[1]]).name = "Currency_" + chip[1]
	if const_id == "":
		ui._add_label(page, "This champion has no constellation yet.")
		ui.render_count += 1
		return
	var cols = HBoxContainer.new() if not upright else VBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 14 if not upright else 8)
	page.add_child(cols)
	var nodes = db().constellations[const_id]["nodes"]
	var states = {}
	var lit = 0
	for n in nodes:
		var open = prog().node_unlocked(const_id, n["id"])
		states[n["id"]] = "done" if open else ("open" if prog().why_cannot_unlock(const_id, n["id"]) == "" else "locked")
		if open and n.get("kind", "") == "star":
			lit = max(lit, int(n.get("star", 0)))
	var chart = StarChart.new().setup(nodes, states, db().art_file(c["card"]), c["name"], lit)
	var ptier = prog().prestige_tier(champ_id)
	if ptier > 0:   # prestige: each star wears the ring of the tier its power plays at
		var node_tiers = {}
		for n in nodes:
			node_tiers[n["id"]] = prog().node_tier(champ_id, const_id, n["id"])
		chart.set_prestige(node_tiers, ptier)
	cols.add_child(chart)
	# the star details: picture, words, cost and the unlock button
	var detail_panel = PanelContainer.new()
	detail_panel.name = "StarDetails"
	detail_panel.custom_minimum_size = Vector2(330, 0) if not upright else Vector2(0, 330)
	detail_panel.add_theme_stylebox_override("panel", UITheme.glass())
	detail_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL if not upright else Control.SIZE_FILL
	var side = VBoxContainer.new()   # the Prestige button (when there is one) sits over the star details
	side.name = "StarSide"
	side.add_theme_constant_override("separation", 8)
	cols.add_child(side)
	_prestige_button(side, champ_id)
	side.add_child(detail_panel)
	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	detail_panel.add_child(box)
	var chosen = str(star_selected.get(champ_id, ""))
	if prog().const_node(const_id, chosen) == null:
		chosen = ""
	if chosen == "":   # open on the next star you can take, else the first one
		for n in nodes:
			if states[n["id"]] == "open" and n.get("kind", "") == "star":
				chosen = n["id"]
				break
		if chosen == "":
			for n in nodes:
				if states[n["id"]] == "open":
					chosen = n["id"]
					break
		if chosen == "" and not nodes.is_empty():
			chosen = nodes[0]["id"]
	for n in nodes:
		var star = n.get("kind", "") == "star"
		var b = NodeButton.new()
		var parts = n["name"].split(": ", true, 1)
		b.setup("star" if star else "bonus", states[n["id"]], parts[0], parts[1] if parts.size() > 1 else "", chart.STAR_R if star else chart.BONUS_R)
		b.name = "Star_" + str(n["id"])
		b.set_meta("ref_source", n)   # its power's (or bonus star's) cards and keywords beside it (ref_peek.gd)
		b.picture = star_picture(n)
		b.selected = n["id"] == chosen
		b.pressed.connect(_on_star.bind(champ_id, const_id, n["id"]))
		b.mouse_entered.connect(_fill_star_details.bind(box, champ_id, const_id, n, false))
		b.mouse_exited.connect(func():
			if is_instance_valid(box):
				_fill_star_details(box, champ_id, const_id, _const_node_or_empty(const_id, star_selected.get(champ_id, chosen)), true))
		chart.add_star(n["id"], b)
	star_selected[champ_id] = chosen
	chart._place()
	_fill_star_details(box, champ_id, const_id, _const_node_or_empty(const_id, chosen), true)
	ui.render_count += 1

func _const_node_or_empty(const_id, node_id):
	var n = prog().const_node(const_id, node_id)
	return n if n != null else {}

# The details panel for one star: its picture, name, words, cost, state, and (for the chosen one) the unlock button.
func _fill_star_details(box, champ_id, const_id, n, chosen):
	for k in box.get_children():
		box.remove_child(k)
		k.queue_free()
	UITheme.caption(ui._add_label(box, "STAR DETAILS" if chosen else "LOOKING AT", 13))
	if n.is_empty():
		ui._add_label(box, "Choose a star to see what it does.", 14, UITheme.DIM)
		return
	var head = HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	box.add_child(head)
	var pic = star_picture(n)
	if pic != null:
		var tr = TextureRect.new()
		tr.name = "StarPicture"
		tr.texture = pic
		tr.custom_minimum_size = Vector2(72, 72)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		head.add_child(tr)
	var title = ui._add_label(head, str(n["name"]), 17, UITheme.GOLD_BRIGHT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var scroll = ScrollContainer.new()
	scroll.name = "StarText"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var text = ui._add_label(scroll, _star_text(const_id, n, not chosen).trim_prefix(str(n["name"])).strip_edges(), 14)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not chosen:
		return
	var why = prog().why_cannot_unlock(const_id, n["id"])
	if prog().node_unlocked(const_id, n["id"]):
		ui._add_label(box, "UNLOCKED", 14, UITheme.GOLD)
	else:
		if why != "":
			ui._add_label(box, why, 13, UITheme.DIM).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var go = UITheme.primary(ui._add_button(box, "Unlock", _unlock_star.bind(champ_id, const_id, n["id"])))
		go.name = "UnlockStar"
		go.custom_minimum_size = Vector2(0, 48 if UITheme.touch else 40)
		go.disabled = why != ""
		go.tooltip_text = why

# The picture of a star's power (the first power it gives that has one), or null: the map and the Stars tab show it.
func star_picture(n) -> Variant:
	for src in StarEffects.picture_source(n.get("effect", {})):
		var path = ArtFolder.find(src[0], src[1])
		if path != "":
			# a thumbnail (star pictures show at 100 px or less): decoded once, then read from user://art_thumbs, so a
			# constellation of 11+ stars no longer decodes every full-size picture each time it opens
			var tex = ui.CardWidget.card_texture(path, 100)
			if tex != null:
				return tex
	return null

func _currency_line(champ_id):
	var parts = []
	for name in ["fragments", "wild_fragments", "star_crystals", "nova_crystals", "gemstones", "stardust"]:
		parts.append("%s %d" % [CURRENCY_NAMES[name], prog().currency(prog().currency_key(champ_id, name))])
	return "   |   ".join(PackedStringArray(parts))

# A champion's prestige badge (its region crest in the tier colour), or null before its first prestige.
func prestige_badge(champ_id, px = 28.0) -> Variant:
	var tier = prog().prestige_tier(champ_id)
	if tier <= 0 or not db().champions.has(champ_id):
		return null
	return PrestigeBadge.make(tier, str(db().champions[champ_id].get("region", "")), px)

# Puts a champion's prestige look on a ChampionPortrait (nothing before its first prestige).
func prestige_portrait(w, champ_id):
	# Win marks: the seal of the hardest adventure this champion has beaten (src/progression/win_marks.gd).
	w.win_best = WinMarks.champion_best(db(), ui.profile, champ_id)
	w.win_text = WinMarks.best_text(w.win_best)
	var tier = prog().prestige_tier(champ_id)
	if tier > 0:
		w.set_prestige(tier, prog().prestige_stars(champ_id), str(db().champions[champ_id].get("region", "")))

# The champion a constellation belongs to ("" when none).
func _const_champion(const_id) -> String:
	var con = db().constellations.get(const_id, {})
	var champ = str(con.get("champion", ""))
	if champ != "" and db().champions.has(champ):
		return champ
	if selected_champion != null and db().champions.has(str(selected_champion)):
		return str(selected_champion)
	return ""

# Prestige on the constellation page: a PRESTIGE button once every star and bonus star is lit (it asks first),
# and after the first prestige a disabled tier badge that tells you what is still to light.
func _prestige_button(row, champ_id):
	var tier = prog().prestige_tier(champ_id)
	var why = prog().why_cannot_prestige(champ_id)
	if tier <= 0 and why != "":
		return
	var text = "PRESTIGE" if why == "" else "%s PRESTIGE" % PrestigeLook.label(tier)
	var b = ui._add_button(row, text, open_prestige_confirm.bind(champ_id))
	b.name = "PrestigeButton"
	b.custom_minimum_size = Vector2(0, 48 if UITheme.touch else 42)
	var col = PrestigeLook.colour(tier + 1 if why == "" else tier)
	b.add_theme_color_override("font_color", col)
	b.add_theme_color_override("font_disabled_color", col)
	b.add_theme_stylebox_override("normal", UITheme.glow_box(Color(0.04, 0.05, 0.12, 0.95), col, Color(PrestigeLook.glow(tier + 1 if why == "" else tier), 0.35), 2, 10, 8))
	b.disabled = why != ""
	b.tooltip_text = why if why != "" else "Start %s: your stars start again at 0 and every power you have stays on." % Prestige.tier_name(tier + 1)

# Asks before a prestige: what the next tier gives and that every power stays on.
func open_prestige_confirm(champ_id):
	if prog().why_cannot_prestige(champ_id) != "":
		return
	var old = ui.screen_root.find_child("PrestigeConfirm", true, false)
	if old != null and old.visible:
		return
	var next = prog().prestige_tier(champ_id) + 1
	var col = PrestigeLook.colour(next)
	var shade = ColorRect.new()
	shade.name = "PrestigeConfirm"
	shade.color = Color(0.0, 0.0, 0.02, 0.7)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in [SIDE_LEFT, SIDE_TOP]:
		shade.set_offset(side, -60.0)
	for side in [SIDE_RIGHT, SIDE_BOTTOM]:
		shade.set_offset(side, 60.0)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.z_index = 50
	ui.screen_root.add_child(shade)
	var centre = CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(centre)
	var box = PanelContainer.new()
	box.add_theme_stylebox_override("panel", UITheme.glow_box(Color(0.03, 0.04, 0.12, 0.98), col, Color(PrestigeLook.glow(next), 0.35), 2, 12, 22))
	centre.add_child(box)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.custom_minimum_size.x = 440
	box.add_child(v)
	var h = ui._add_label(v, "%s PRESTIGE" % PrestigeLook.label(next), 20)
	UITheme.heading(h, 20, col, 4, 700)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var rules = prog().prestige_rules()
	var lines = [
		"%s starts again at 0 stars. Every power you have stays on." % db().champions[champ_id]["name"],
		"Light each star and bonus star again to make it %s: numbers x%s, and its powers fire %s." % [Prestige.tier_name(next),
			_plain_number(Prestige.pick(rules, "scale", next)), "twice" if int(Prestige.pick(rules, "fires", next)) == 2 else ("three times" if int(Prestige.pick(rules, "fires", next)) >= 3 else "once")],
		"Stars cost x%s. %s adventures open for this champion." % [_plain_number(Prestige.pick(rules, "cost_mult", next)), Prestige.tier_name(next)],
	]
	for line in lines:
		var t = ui._add_label(v, line, 14, UITheme.DIM if line != lines[0] else UITheme.TEXT)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	var stay = ui._add_button(row, "NOT YET", func():
		shade.queue_free()
		shade.visible = false)
	stay.name = "PrestigeCancel"
	stay.set_meta("back", true)
	stay.custom_minimum_size = Vector2(140, 44)
	var go = ui._add_button(row, "PRESTIGE", func():
		shade.queue_free()
		shade.visible = false
		_do_prestige(champ_id))
	go.name = "PrestigeGo"
	UITheme.primary(go)
	go.custom_minimum_size = Vector2(160, 44)
	ui._click()

# 3 for 3.0, 1.5 for 1.5.
static func _plain_number(v) -> String:
	return str(int(v)) if float(v) == float(int(v)) else str(snappedf(float(v), 0.01))

func _do_prestige(champ_id):
	if not prog().prestige(champ_id):
		ui.message = prog().why_cannot_prestige(champ_id)
		ui.sfx("deny")
	else:
		ui.saves.save(ui.PROFILE, ui.profile)
		ui.sfx("star")
		ui.message = "%s reached %s prestige." % [db().champions[champ_id]["name"], Prestige.tier_name(prog().prestige_tier(champ_id))]
		MenuFx.prestige(ui, Prestige.tier_name(prog().prestige_tier(champ_id)), PrestigeLook.colour(prog().prestige_tier(champ_id)))
		star_selected.erase(champ_id)
	show_constellation(champ_id)

func _star_text(const_id, n, with_state = true):
	var lines = [n["name"]]
	if str(n.get("text", "")) != "":
		lines.append(str(n["text"]))
	var champ_id = _const_champion(const_id)
	var ptier = prog().prestige_tier(champ_id) if champ_id != "" else 0
	var effect = n.get("effect", {})
	if ptier > 0 and str(n.get("kind", "")) in ["star", "bonus"]:
		# after a prestige the words are the tier's version; until lit again the star plays at the tier below
		effect = Prestige.tier_effect(db(), effect, ptier)
		var now = prog().node_tier(champ_id, const_id, n["id"])
		if now < ptier:
			lines.append("Below: its %s version. Until you light it again at %s, it plays at %s." % [Prestige.tier_name(ptier), Prestige.tier_name(ptier), Prestige.tier_name(now)])
		else:
			lines.append("Lit at %s." % Prestige.tier_name(ptier))
	lines.append_array(StarEffects.describe(db(), effect))
	if n.has("replaces"):
		lines.append("Replaces the power of %s." % prog().const_node(const_id, n["replaces"])["name"])
	var cost = []
	var price = prog().node_cost(const_id, n["id"])
	for k in price:
		cost.append("%d %s" % [int(price[k]), CURRENCY_NAMES.get(k, k).to_lower()])
	lines.append("Cost: " + (", ".join(PackedStringArray(cost)) if not cost.is_empty() else "free"))
	var why = prog().why_cannot_unlock(const_id, n["id"])
	if with_state:
		lines.append("UNLOCKED" if prog().node_unlocked(const_id, n["id"]) else ("Available" if why == "" else why))
	return CardView.join_lines(lines, "\n\n")

# Pressing a star shows it (phones have no hover); pressing the shown star again unlocks it when it can be.
func _on_star(champ_id, const_id, node_id):
	if star_selected.get(champ_id, "") == node_id and prog().why_cannot_unlock(const_id, node_id) == "" and not prog().node_unlocked(const_id, node_id):
		_unlock_star(champ_id, const_id, node_id)
		return
	star_selected[champ_id] = node_id
	ui.message = ""
	ui.sfx("select")
	show_constellation(champ_id)

func _unlock_star(champ_id, const_id, node_id):
	var why = prog().why_cannot_unlock(const_id, node_id)
	ui.message = why
	if why != "":
		ui.sfx("deny")
	if why == "":
		prog().unlock_node(const_id, node_id)
		ui.saves.save(ui.PROFILE, ui.profile)
		ui.sfx("star")
		ui.message = "Unlocked " + prog().const_node(const_id, node_id)["name"] + "."
		star_selected.erase(champ_id)   # move on to the next star you can take
		MenuFx.star_unlocked(ui, node_id)
	show_constellation(champ_id)

func _on_variant(index, champ_id, pick):
	prog().set_active_constellation(champ_id, pick.get_item_metadata(index))
	ui.saves.save(ui.PROFILE, ui.profile)
	show_constellation(champ_id)

# ---------- settings ----------
# The Settings screen lives in settings_screen.gd (tabs: gameplay, display, sound, accessibility, controls).
var settings_screen = null

func show_settings():
	if settings_screen == null:
		settings_screen = load(SETTINGS_SCREEN).new(self)
	settings_screen.show()

# ---------- credits ----------
# Everyone whose work ships with the game: the music (from the loaded music content, packs included).
func show_credits():
	ui.screen = "credits"
	var page = hub_page("Settings", "settings", "credits")
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	var v = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 6)
	scroll.add_child(v)
	UITheme.caption(ui._add_label(v, "MUSIC", 13))
	var lines = credit_lines()
	if lines.is_empty():
		ui._add_label(v, "No music tracks are loaded.", 13, UITheme.DIM)
	ui._add_label(v, "Every track is free to use. CC0 tracks need no credit, but these composers deserve one. Thank you!", 12, UITheme.DIM)
	for line in lines:
		var row = VBoxContainer.new()
		row.add_theme_constant_override("separation", 0)
		v.add_child(row)
		ui._add_label(row, line[0], 15, UITheme.TEXT)
		ui._add_label(row, line[1], 12, UITheme.DIM)
	UITheme.caption(ui._add_label(v, "SOUND EFFECTS", 13))
	ui._add_label(v, "From these free CC0 sound packs, trimmed and levelled for the game. Anything else you hear is made by the game's own code.", 12, UITheme.DIM)
	for line in sfx_credit_lines():
		var row = VBoxContainer.new()
		row.add_theme_constant_override("separation", 0)
		v.add_child(row)
		ui._add_label(row, line[0], 15, UITheme.TEXT)
		ui._add_label(row, line[1], 12, UITheme.DIM)
	UITheme.caption(ui._add_label(v, "ART", 13))
	var found_art = art_credit_lines()
	ui._add_label(v, "Card, relic, power and adventure pictures were made for this game%s. Fonts: Cinzel, SIL Open Font License; DejaVu Sans (symbols), DejaVu Fonts licence." % (
		", except the found artworks listed below" if not found_art.is_empty() else ""), 12, UITheme.DIM)
	for line in found_art:
		var row = VBoxContainer.new()
		row.add_theme_constant_override("separation", 0)
		v.add_child(row)
		ui._add_label(row, line[0], 15, UITheme.TEXT)
		ui._add_label(row, line[1], 12, UITheme.DIM)
	UITheme.caption(ui._add_label(v, "BACKGROUNDS", 13))
	ui._add_label(v, "Screen backgrounds, listed with where they show. Original ones were made for this game; any found art says its licence and source.", 12, UITheme.DIM)
	for line in background_credit_lines():
		var row = VBoxContainer.new()
		row.add_theme_constant_override("separation", 0)
		v.add_child(row)
		ui._add_label(row, line[0], 15, UITheme.TEXT)
		ui._add_label(row, line[1], 12, UITheme.DIM)
	ui.render_count += 1

# [title line, detail line] for each music piece: "Title - Author", "Licence - used for - source".
func credit_lines():
	var out = []
	if ui.music_lib == null:
		return out
	for c in ui.music_lib.credits():
		var uses = ", ".join(PackedStringArray(c["used_for"].map(func(u): return str(u).replace("_", " "))))
		var bits = [str(c["license"])]
		if uses != "":
			bits.append(uses)
		if str(c["source_url"]) != "":
			bits.append(str(c["source_url"]))
		out.append(["%s  -  %s" % [c["name"], c["author"]], "   -   ".join(PackedStringArray(bits))])
	return out

# [title line, detail line] for each painted background (assets/backgrounds/backgrounds.json).
func background_credit_lines():
	return ui.backgrounds.credit_lines() if ui.backgrounds != null else []

# Found artworks (public domain, CC0) used as card and relic pictures: res://assets/credits/art_*.json, one file per
# tool that fetched them. [title line, detail line] each, the line naming the card it shows. None ship today: the
# museum pictures of Worlds Beyond and boss loot were replaced with themed art made for the game (2026-12-05).
const ART_CREDIT_DIR = "res://assets/credits"

func art_credit_lines():
	var out = []
	if not DirAccess.dir_exists_absolute(ART_CREDIT_DIR):
		return out
	var names = Array(DirAccess.get_files_at(ART_CREDIT_DIR)).filter(func(n): return n.begins_with("art_") and n.ends_with(".json"))
	names.sort()
	for n in names:
		var data = JSON.parse_string(FileAccess.get_file_as_string(ART_CREDIT_DIR.path_join(n)))
		if not data is Dictionary:
			continue
		for c in data.get("credits", []):
			var id = str(c.get("id", ""))
			var shown = ui.db.cards.get(id, ui.db.relics.get(id, {})).get("name", id) if ui.db != null else id
			out.append(["%s  -  %s" % [c.get("title", ""), c.get("artist", "")],
				"%s   -   %s, %s   -   %s   -   %s" % [shown, c.get("source", ""), c.get("date", ""), c.get("license", ""), c.get("page", "")]])
	return out

# [title line, detail line] for each sound pack in assets/sfx/sfx.json.
func sfx_credit_lines():
	var out = []
	for c in ui.Sound.manifest().get("credits", []):
		out.append(["%s  -  %s" % [c.get("title", ""), c.get("author", "")], "%s   -   %s   -   %s" % [c.get("license", ""),
			", ".join(PackedStringArray(c.get("used_for", []))), c.get("source_url", "")]])
	return out

# "x1 - win: 10 fragments, 15 gemstones - per battle: 2 fragments"
static func economy_summary(eco):
	var parts = ["x%d" % int(eco.get("multiplier", 1))]
	var win = eco.get("default_rewards", {}).get("win", {})
	var bits = []
	for k in win:
		if k != "relics":
			bits.append("%d %s" % [int(win[k]), k.replace("_", " ")])
	if not bits.is_empty():
		parts.append("win: " + ", ".join(PackedStringArray(bits)))
	var per = eco.get("per_battle_win", {})
	if not per.is_empty():
		var pb = []
		for k in per:
			pb.append("%d %s" % [int(per[k]), k.replace("_", " ")])
		parts.append("per battle: " + ", ".join(PackedStringArray(pb)))
	return "  -  ".join(PackedStringArray(parts))

func set_economy(id):
	set_setting("economy", id)

func open_art_folder():
	var root = ArtFolder.main_folder()
	ArtFolder.make_folders(root)
	OS.shell_open(ProjectSettings.globalize_path(root))

func reload_art():
	ArtFolder.reset()
	ui.CardWidget._textures = {}
	ui.message = "Art reloaded."
	show_settings()

# ---------- settings changes (the Settings screen and tests call these) ----------
func capture_key(id):
	ui.key_capture = id
	if settings_screen == null:
		settings_screen = load(SETTINGS_SCREEN).new(self)
	settings_screen.tab = "controls"
	show_settings()

func reset_keys():
	KeyBindings.reset(ui.profile["settings"])
	ui.key_capture = ""
	ui.save_profile()
	show_settings()

func set_setting(key, value):
	ui.profile["settings"][key] = value
	ui.save_profile()
	ui.apply_settings()
	show_settings()


# The Realmsworn wordmark (assets/logo/wordmark.png, drawn by tools/art/logo/make_logo.py); a text title stands
# in if the picture is missing. Its tooltip and name carry the game's name for screen readers and tests.
func _title_logo(parent):
	var tex = load(LOGO_WORDMARK) if ResourceLoader.exists(LOGO_WORDMARK) else null
	if tex is Texture2D:
		var pic = TextureRect.new()
		pic.name = "TitleLogo"
		pic.texture = tex
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
		var h = UITheme.fs(118)
		pic.custom_minimum_size = Vector2(h * tex.get_width() / float(tex.get_height()), h)
		pic.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		pic.tooltip_text = GameInfo.NAME
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(pic)
		return pic
	var t2 = ui._add_label(parent, GameInfo.NAME.to_upper(), 78)
	t2.name = "TitleLogo"
	UITheme.heading(t2, 78, Color("#d6a64e"), 4, 900)
	t2.add_theme_color_override("font_outline_color", Color("#2a1a06"))
	t2.add_theme_constant_override("outline_size", 6)
	t2.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	t2.add_theme_constant_override("shadow_offset_y", 4)
	return t2
