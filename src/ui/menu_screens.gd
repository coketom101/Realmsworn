extends RefCounted
const WinMarks = preload("res://src/progression/win_marks.gd")
const Grudges = preload("res://src/adventure/grudges.gd")
const PersonalGoals = preload("res://src/adventure/personal_goals.gd")
const GoalUI = preload("res://src/ui/goal_ui.gd")
const Echoes = preload("res://src/adventure/echoes.gd")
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
const Favourites = preload("res://src/progression/favourites.gd")
const FavHeart = preload("res://src/ui/fav_heart.gd")
const Surprise = preload("res://src/progression/surprise.gd")
const ChampionRatings = preload("res://src/content/champion_ratings.gd")
const RatingParts = preload("res://src/ui/rating_parts.gd")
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
const STRONGHOLD_SCREEN = "res://src/ui/stronghold_screen.gd"   # your keep (src/progression/stronghold.gd)
const EXPEDITIONS_SCREEN = "res://src/ui/expeditions_screen.gd"   # champions out on missions (src/progression/expeditions.gd)
const FORGE_SCREEN = "res://src/ui/forge_screen.gd"   # the Relic Forge (src/progression/relic_forge.gd)
const FIELD_GUIDE = "res://src/ui/feature_guide.gd"   # every newer feature and when it opens (src/progression/intro_features.gd)
const BOUNTY_BOARD = "res://src/ui/bounty_board.gd"   # monster bounties (src/progression/bounties.gd)
const TEAM_SCREEN = "res://src/ui/team_screen.gd"   # the book of Team Ultimates (src/progression/team_book.gd)
const GILDED_SCREEN = "res://src/ui/gilded_screen.gd"   # the Gilded Collection book (src/progression/gilded_book.gd)
const TREASURE_UI = "res://src/ui/treasure_ui.gd"
const SETTINGS_SCREEN = "res://src/ui/settings_screen.gd"
const CardView = preload("res://src/ui/card_view.gd")
const ManaCurve = preload("res://src/ui/mana_curve.gd")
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
const TeamUI = preload("res://src/ui/team_ui.gd")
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
const Shell = preload("res://src/ui/shell.gd")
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
	t.name = "PageTitle"
	UITheme.heading(t, 28, UITheme.GOLD, 5, 700)
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# a long title ends in "..." rather than widen the page
	t.clip_text = true
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t.custom_minimum_size.x = 60
	t.tooltip_text = title
	t.mouse_filter = Control.MOUSE_FILTER_PASS
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if upright_pages():   # 600 wide: a smaller title
		top.add_theme_constant_override("separation", 12)
		UITheme.heading(t, 21, UITheme.GOLD, 2, 700)
	var cut = title.find("  -  ")
	if cut > 0:
		# "<name>  -  <part>" (a champion's Constellation, an adventure's Get ready): the name as a small line over the
		# part, as the adventure pages do (UI pass 16 upright; everywhere since the navigation bar took its width)
		var titles = VBoxContainer.new()
		titles.name = "TitleLines"
		titles.add_theme_constant_override("separation", 0 if upright_pages() else -4)
		titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		titles.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top.add_child(titles)
		top.move_child(titles, t.get_index())
		var kicker = UITheme.caption(ui._add_label(titles, title.substr(0, cut).to_upper(), 12))
		kicker.clip_text = true
		kicker.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		kicker.custom_minimum_size.x = 60
		t.get_parent().remove_child(t)
		titles.add_child(t)
		t.text = title.substr(cut + 5).to_upper()
		if not upright_pages():
			UITheme.heading(t, 22, UITheme.GOLD, 4, 700)
		t = titles
	if ui.message != "" and ui.toasts != null and ui.toasts.say(ui.message):
		ui.message = ""   # it slides in as a notice, once, and moves nothing on the page
	if ui.message != "":
		ui.message_shown_on = ui.screen
		if UITheme.phone_pages and not UITheme.upright:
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
		else:   # PC, and upright phones, whose 600 px bar squeezed the title to "BAT" beside it (UX round 1)
			var pm = ui._add_label(page, ui.message, 15 if not UITheme.upright else 14, UITheme.GOLD)
			pm.name = "PageMessage"
			pm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if Shell.shows_on(ui.screen) and not upright_pages() and not (UITheme.phone_pages and (ui.message != "" or ui.screen == "world_map")):   # (a phone's map bar holds its tabs)
		resources(top)
	return page

# ---------- hub pages (PoC look, 2026-12-08) ----------
# A hub page: the title bar with the hub's sections as tabs in it (src/ui/side_nav.gd bar(); upright phones a strip
# under it), then the open section's page over the full width. Returns the column the section builds into (a VBox
# like _header's page). Collection, Quests, Battles and Settings are hubs.
var quests_section = "quests"   # the open section of Quests: "quests" or "achievements"
var hub_foot = null   # the section list's foot (a page puts its own buttons there, e.g. Settings' Restore defaults)
var hub_key = ""      # "<hub>/<section>/<kid>" of the hub page drawn last (a new section's content fades in)

const HUB_FADE = 0.16
func hub_page(title, hub, section, kid = "", back_to = null) -> VBoxContainer:
	var page = _header(title, true, back_to)
	var content = VBoxContainer.new()
	content.name = "HubContent"
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 12)
	var nav
	if upright_pages():
		# 600 wide: the section list is a strip across the top, the page under it
		page.add_theme_constant_override("separation", 8)
		nav = SideNav.build(ui, page, hub_sections(hub), section, kid)
	else:
		nav = _tabs_in_title(page, content, hub_sections(hub), section, kid)
	hub_foot = nav["foot"]
	page.add_child(content)
	# game feel round 6: a section that keeps its screen (Settings tabs, Battles sections) swapped in at once while
	# a move to another screen crossfades; its content now fades in beside the section list, which stays put
	var key = "%s/%s/%s" % [hub, section, kid]
	if key != hub_key and hub_key.get_slice("/", 0) == str(hub) and ui.screen == ui._faded_screen and ui._crossfades() and content.is_inside_tree():
		content.modulate.a = 0.0
		content.create_tween().tween_property(content, "modulate:a", 1.0, HUB_FADE).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		var order = hub_sections(hub).map(func(s): return str(s.get("id", "")))
		MenuFx.page_turns(ui, content, order, hub_key.get_slice("/", 1), str(section))
	hub_key = key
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
				{"id": "cosmetics", "title": "Cosmetics", "badge": new_looks, "call": show_cosmetics, "name": "CosmeticsButton",
					"tip": "Card backs, board themes and Nexus styles your achievements unlock"},
				{"id": "pets", "title": "Pets", "call": func(): show_pets(), "name": "PetsButton", "tip": "Wear a pet, pet it, and adopt new ones with Pet Treats"},
				{"id": "treasures", "title": "Treasures", "call": show_treasures, "tip": "Every treasure you won from bosses, and where they level up"},
				{"id": "forge", "feature": "forge", "title": "Relic Forge", "call": show_forge, "name": "ForgeButton", "tip": "Design your own relics from the materials bosses drop"},
				{"id": "gilded", "feature": "gilded", "title": "Gilded", "call": show_gilded, "name": "GildedButton", "tip": "Your gold-foil Gilded cards by region, the pages they fill and the golden foes you beat"},
				{"id": "team_moves", "feature": "team_ults", "title": "Team Moves", "call": show_team_moves, "name": "TeamMovesButton", "tip": "What two champions can do together, and which of these moves you have used"},
				{"id": "codex", "title": "Codex", "call": show_codex, "kids": codex_kids, "tip": "Every card, keyword, relic, power, boss and region"},
				{"id": "cache", "title": "Weekly Cache", "call": show_cache, "tip": "It fills as you play this week and opens when the week turns over"}].filter(func(e): return ui.feature_open(e.get("feature", "")))   # (src/progression/intro_features.gd)
		"expeditions":
			return expeditions().hub_sections()
		"quests":
			var out = [
				{"id": "quests", "title": "Quests", "call": func(): quests_section = "quests"; show_quests(), "tip": "Legend level, daily, weekly and monthly quests"},
				{"id": "achievements", "title": "Achievements", "call": func(): quests_section = "achievements"; show_quests(),
					"kids": [{"id": "account", "title": "Account", "call": func(): _on_achievement_group("account")},
						{"id": "features", "title": "Features", "call": func(): _on_achievement_group("features"), "tip": "Goals for giants, rivals, fusions, your stronghold and the other newer features"},
						{"id": "champions", "title": "Champions", "call": func(): _on_achievement_group("champions")}]}]
			if ui.bounties_on():
				out.append({"id": "bounties", "title": "Bounties", "call": show_bounties, "badge": 0 if ui.Bounties.news(ui.profile).is_empty() else 1,
					"tip": "Track a monster over several adventures, find out what it fears, then hunt it"})
			return out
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
			out.append({"id": "field_guide", "title": "Guide", "call": show_field_guide, "name": "FieldGuideSection", "tip": "What every newer feature does, and when the next ones open"})
			out.append({"id": "credits", "title": "Credits", "call": show_credits, "tip": "Who made the art, music and sounds"})
			return out
	return []

# The upright phone layout (UITheme.upright) on a page: 600 wide, so columns stack and strips scroll sideways.
static func upright_pages() -> bool:
	return UITheme.upright and UITheme.phone_pages

# The width a page's own content has.
func page_w() -> float:
	return ui._content_w()

const PURSE_SLACK = 16.0

# The page's sections as tabs in the title's place in its bar: the navigation bar already says where you are. The purse
# goes where they need its room (Settings), and Back is only its chevron. `content` gets the open section's parts.
func _tabs_in_title(page, content, entries, section, kid = "") -> Dictionary:
	var top = page.get_child(0).get_child(0)
	var words = top.find_child("PageTitle", false, false)
	var at = words.get_index()
	top.remove_child(words)
	words.queue_free()
	UITheme.back_small(top.get_child(0))
	top.add_theme_constant_override("separation", 12)
	var need = SideNav.tabs_width(entries, section)
	var purse = top.find_child("Purse", true, false)
	# with a little to spare: the purse's numbers come out a few pixels wider than it asks for here, and a rich
	# save's Cards page ran off a sideways phone
	if purse != null and _bar_room(top) < need + PURSE_SLACK:
		top.remove_child(purse)
		purse.queue_free()
	var nav = SideNav.bar(ui, top, page, content, entries, section, kid, _bar_room(top))
	if nav["nav"].get_parent() == top:
		top.move_child(nav["nav"], at)
	return nav

# The room left in a title bar row beside what stands in it.
func _bar_room(top) -> float:
	var room = ui._content_w() - 24.0
	for c in top.get_children():
		room -= top.get_theme_constant("separation") + c.get_combined_minimum_size().x
	return room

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

# ---------- main menu ----------
# The home screen (rebuilt 2026-12-22, Thomas: "feel like a total new game to play"): one painting fills the whole
# window behind the navigation bar (src/ui/shell.gd), the region of the day's champion, or the road of the saved
# run. It drifts slowly and leans with the pointer; the champion's cards float over it, the words and PLAY stand at
# the lower left, your level and currencies at the top right and NEXT UP at the lower right.
func show_menu():
	_warm_codex_later()
	ui.screen = "menu"
	ui.run = null
	ui._clear_screen()
	ui.set_mood("menu")
	var phone = UITheme.phone_pages
	var upright = UITheme.upright and phone
	var page = Control.new()
	page.name = "HomePage"
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.screen_root.add_child(page)
	var saved = ui.saves.load_run(ui.PROFILE)
	var plan = home_play_plan()
	var go = {"continue": ui.resume_adventure, "adventures": show_champion_first}
	var hero = HomeParts.Hero.new()
	hero.name = "HomePicture"
	hero.art_file = _home_picture(saved, str(plan["art"]))
	hero.moves = ui.is_inside_tree() and ui.effects_level() != "off" and not UITheme.reduced_motion
	page.add_child(hero)
	hero.set_anchors_preset(Control.PRESET_FULL_RECT)
	hero.offset_left = -(ui.edge_margins[0] + ui.shell_inset[0])   # out to the window's own edges
	hero.offset_top = -(ui.edge_margins[1] + ui.shell_inset[1])
	hero.offset_right = ui.edge_margins[2] + ui.shell_inset[2]
	hero.offset_bottom = ui.edge_margins[3] + ui.shell_inset[3]
	var side = 0 if upright else (14 if phone else 26)
	# the top row: the wordmark, then your level and currencies
	var column = null
	if upright:
		column = VBoxContainer.new()
		column.name = "HomeColumn"
		column.add_theme_constant_override("separation", 10)
		column.set_anchors_preset(Control.PRESET_FULL_RECT)
		page.add_child(column)
	var top = HBoxContainer.new()
	top.name = "HomeTop"
	top.add_theme_constant_override("separation", 12 if upright else 20)
	if upright:
		column.add_child(top)
	else:
		page.add_child(top)
		top.anchor_right = 1.0
		top.offset_left = side
		top.offset_right = -side + (0 if phone else 12)
		top.offset_top = 0 if phone else 10
	var logo = _title_logo(top)
	if logo is TextureRect:
		var h = 50.0 if upright else (58.0 if phone else 72.0)
		logo.custom_minimum_size = Vector2(h * logo.texture.get_width() / float(logo.texture.get_height()), h)
	var fill = Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(fill)
	if upright:   # the places the five tabs at the foot have no room for
		var more = {}
		for e in ui.shell.entries():
			more[e["key"]] = e
		for k in ["battles", "create", "settings", "exit"]:
			var b = ui.shell.item(more[k], false, true)
			b.name = "Menu_" + k
			b.custom_minimum_size = Vector2(62, 56)
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			if k == "exit":
				b.set_meta("back", true)
			top.add_child(b)
		var purse = HBoxContainer.new()
		column.add_child(purse)
		resources(purse)
	else:
		resources(top)
	# the stage: everything that stands on the picture
	var stage = Control.new()
	stage.name = "HomeHero"
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if upright:
		stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
		column.add_child(stage)
	else:
		page.add_child(stage)
		stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		stage.offset_left = side
		stage.offset_top = 62 if phone else 90
		stage.offset_right = -side + (0 if phone else 12)
	_card_fan(stage)
	var fan = stage.get_node_or_null("CardFan")
	if fan != null:
		fan.centre_x = 0.72
		fan.centre_y = 0.38 if phone else 0.40
		fan.tall = 0.70 if phone else 0.66
		fan.lean = hero.moves
		if upright:
			fan.centre_x = 0.5
			fan.wide = 0.36
			fan.centre_y = 0.36
		fan.lay_out()
	_hero_words(stage, plan, saved, go)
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
	ui.whats_new().on_home(page)
	var corner = page.get_node_or_null("CornerOffers")
	if corner != null:
		corner.offset_right = -(0 if upright else (side if phone else side - 12))
		corner.offset_left = corner.offset_right
		corner.offset_top = -(6 if phone else 22)
		corner.offset_bottom = corner.offset_top
		if phone:
			corner.custom_minimum_size.x = 480
		if upright:   # above PLAY and its words
			corner.custom_minimum_size.x = 430
			corner.offset_top = -190
			corner.offset_bottom = corner.offset_top
	_next_goals(stage, upright, corner == null or corner.get_child_count() == 0, saved)
	if upright and fan != null:   # (a 16:9 phone: NEXT UP covered the top of the fan, UI pass 74)
		fan.keep_clear(stage.get_node_or_null("NextGoals"), stage.get_node_or_null("HeroText"))
	if fan != null and corner != null and corner.get_child_count() > 0:
		fan.keep_above(corner)   # UX round 6: NEW HERE? (and the download offers) covered the fan's lower half
	if fan != null and not upright and stage.get_node_or_null("NextGoals") != null:
		fan.keep_above(stage.get_node("NextGoals"))   # ...and NEXT UP its cards' feet
	ui.render_count += 1
	# Every visit to the main menu asks quietly whether a newer version is out (when one is due): a phone keeps
	# the game open for days, so asking only at start-up would miss releases.
	if ui.updater != null:
		ui.updater.auto_check(ui.SettingsModel.value(ui.profile.get("settings", {}), "update_check"))

# The home picture: the saved run's road, else a painting of the featured champion's region (another each day).
func _home_picture(saved, fallback) -> String:
	if saved == null:
		var ids = home_fan_cards()
		var champ = ids[1] if ids.size() > 1 else (ids[0] if not ids.is_empty() else "")
		if champ != "":
			var region = str(db().cards[champ].get("region", ""))
			for id in db().champions:
				if str(db().champions[id].get("card", "")) == champ:
					region = str(db().champions[id].get("region", region))
			var pic = preload("res://src/content/region_art.gd").find(region, 1 + int(ui.local_now() / 86400.0) % 4)
			if pic != "":
				return pic
	return fallback

# PLAY in the navigation bar: on with the saved run, else the world map.
func go_play():
	if ui.saves.load_run(ui.PROFILE) != null:
		ui.resume_adventure()
	else:
		show_champion_first()

# CREATE: the three making tools as picture tiles (a page of its own since the navigation bar, 2026-12-22).
func show_create():
	ui.screen = "create"
	var page = _header("Create")
	var upright = upright_pages()
	var row = HBoxContainer.new() if not upright else VBoxContainer.new()
	row.name = "CreateTiles"
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 18 if not upright else 12)
	page.add_child(row)
	var go = {"studio": ui.open_studio, "sandbox": ui.show_sandbox, "packs": ui.show_packs}
	for k in create_plan():
		var t = HomeParts.PictureTile.new()
		t.name = "Menu_" + k["key"]
		t.setup(k["title"], k["tip"], ArtFolder.find("backgrounds", k["art"]))
		t.pressed.connect(go[k["key"]])
		t.pressed.connect(ui._click)
		row.add_child(t)
	ui.render_count += 1

func create_plan() -> Array:
	var n = ui.packs.pack_ids().size() if ui.packs != null else 0
	return [{"key": "studio", "title": "Studio", "art": "gearhaven", "tip": "Make your own cards, powers, relics, decks, battles and champions"},
		{"key": "sandbox", "title": "Sandbox", "art": "iron_dominion", "tip": "Battle lab with every testing tool, and a separate profile with everything unlocked"},
		{"key": "packs", "title": "Packs", "art": "starweald", "tip": "Install, enable, order and back up content packs" + (". %d installed" % n if n > 0 else "")}]

# Your Legend level and the currencies champions grow on, as they stand now: the right end of every menu page's
# title bar and of the home screen. A press opens Quests, where they come from.
const PURSE = [["star_crystals", "star", "Star crystals: light a champion's stars"], ["gemstones", "gem", "Gemstones: bonus stars, Marks and treasures"],
	["stardust", "spark", "Stardust: relic levels and Marks"]]
func resources(parent) -> Control:
	var b = HomeParts.Purse.new()
	b.name = "Purse"
	var rows = []
	for c in PURSE:
		rows.append({"icon": c[1], "text": "MAX" if ui.profile.get("sandbox", false) else UITheme.amount(prog().currency(c[0]))})
	var lp = ui.goals.legend_progress() if ui.goals != null else [0, 0]
	b.setup(ui.goals.legend_level() if ui.goals != null else 1, float(lp[0]) / lp[1] if int(lp[1]) > 0 else 1.0, rows)
	b.tooltip_text = "Legend level %d%s\n%s" % [b.level, "  (%d / %d XP)" % [lp[0], lp[1]] if int(lp[1]) > 0 else "",
		"\n".join(PURSE.map(func(c): return c[2]))]
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(show_quests)
	b.pressed.connect(ui._click)
	parent.add_child(b)
	return b

# NEXT UP (src/ui/next_goals.gd, UI pass 57): bottom right of the picture panel (top on upright phones), where the
# corner notices sit too, so it waits while one is showing.
func _next_goals(hero, upright, corner_free, saved = null):
	if not upright and not corner_free:
		return
	var NextGoals = load("res://src/ui/next_goals.gd")
	var champ = NextGoals.champion_of(ui, saved)
	var go = {"claim": show_quests, "quest": show_quests, "cache": show_cache,
		"champion": show_champions.bind(champ) if db().champions.has(champ) else show_champions, "unlock": world_map}
	if db().champions.has(champ):
		go["star"] = show_constellation.bind(champ)
		go["prestige"] = show_constellation.bind(champ)
	var phone = UITheme.phone_pages
	var box = NextGoals.draw(ui, hero, go, champ, 0.0 if upright else (360.0 if phone else 420.0))
	if box == null:
		return
	if upright:
		box.anchor_right = 1.0
		return
	box.anchor_left = 1.0
	box.anchor_right = 1.0
	box.anchor_top = 1.0
	box.anchor_bottom = 1.0
	box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	box.offset_right = 0
	box.offset_bottom = -(6 if phone else 26)

const SURPRISE_TIP = "A champion, a star set and an adventure picked for you, with a small bonus for playing them."

# The words on the big panel, bottom left: what PLAY does, its line, PLAY itself and the run's Abandon.
func _hero_words(hero, plan, saved, go):
	var phone = UITheme.phone_pages
	var v = VBoxContainer.new()
	v.name = "HeroText"
	v.add_theme_constant_override("separation", 4 if phone else 6)
	hero.add_child(v)
	v.anchor_top = 1.0
	v.anchor_bottom = 1.0
	v.offset_left = 8 if phone else 14
	v.offset_bottom = -(6 if phone else 26)
	v.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var kicker = ui._add_label(v, "YOUR ADVENTURE" if saved != null else "ADVENTURES", 13)
	UITheme.heading(kicker, 13 if not phone else 14, UITheme.GOLD, 5, 700)
	var adv_name = ""
	if saved != null:
		adv_name = saved["generated"].get("name", "") if saved.has("generated") else str(db().adventures.get(str(saved.get("adventure", "")), {}).get("name", ""))
	var title = ui._add_label(v, adv_name.to_upper() if adv_name != "" else "CHOOSE YOUR ROAD", 40)
	UITheme.heading(title, 34 if phone else 52, Color("#fff3d6"), 2, 800)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	var upright = UITheme.upright and phone
	if upright:   # the upright home is about 430 wide: the words wrap
		v.anchor_right = 1.0
		v.offset_right = 0
		v.offset_left = 0
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UITheme.heading(title, 30, Color("#fff3d6"), 1, 800)
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	title.add_theme_constant_override("shadow_offset_y", 3)
	var said = plan["line"]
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
	var play = ui._add_button(row, plan["title"] if saved != null else "PLAY", go[plan["go"]])
	play.name = "HomeTilePlay"
	HomeParts.gold_button(play)
	play.custom_minimum_size = Vector2(270, 64) if phone else Vector2(320, 76)
	play.add_theme_font_size_override("font_size", 26 if phone else 30)
	var f = UITheme.ui_font(600, 4)
	if f != null:
		play.add_theme_font_override("font", f)
	play.tooltip_text = plan["line"]
	if saved == null and Surprise.ready(db(), prog()):
		var any = ui._add_button(row, "Surprise me", ui.open_surprise)
		any.name = "SurpriseMe"
		any.tooltip_text = SURPRISE_TIP
		any.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		any.custom_minimum_size = Vector2(180, 56 if phone else 52)
	if saved != null:
		var ab = ui._add_button(row, "Abandon this run", ui.ask_abandon_run)
		ab.name = "AbandonRun"
		ab.flat = true
		ab.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ab.add_theme_font_size_override("font_size", UITheme.fs(13))
		ab.add_theme_color_override("font_color", UITheme.DIM)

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
	centre.add_child(box)
	load("res://src/ui/confirm_panel.gd").dress(shade, box)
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

# What the home screen's big button does: carry on with the saved run, else set out on a new adventure. {title,
# line, art, go}.
func home_play_plan() -> Dictionary:
	var saved = ui.saves.load_run(ui.PROFILE)
	var adv_id = ""
	if saved != null and db().adventures.has(str(saved.get("adventure", ""))):
		adv_id = str(saved["adventure"])
	elif not db().adventures.is_empty():
		var ids = db().adventures.keys()
		ids.sort()
		adv_id = "base:adv_ashen_road" if db().adventures.has("base:adv_ashen_road") else ids[0]
	var line = "Choose a road and a champion"
	if saved != null:
		var adv_name = saved["generated"].get("name", "") if saved.has("generated") else str(db().adventures.get(adv_id, {}).get("name", ""))
		line = "%s  -  Nexus %d/%d  -  %d gold" % [adv_name, int(saved.get("nexus", 0)), int(saved.get("max_nexus", 0)), int(saved.get("gold", 0))]
		if not ui.missing_content(saved).is_empty():
			line = "Needs content that is not loaded: enable its pack to continue"
	return {"title": "CONTINUE" if saved != null else "ADVENTURE", "line": line, "art": _play_art(saved, adv_id),
		"go": "continue" if saved != null else "adventures"}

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
	var centre_x = 0.68   # ...and its middle across (the words stand at the left)
	var wide = 0.20       # a card's width as a share of the fan's width at most
	var above = null   # upright (UI pass 74): the fan stays between the NEXT UP box above and the words below
	var below = null
	var notices = []   # boxes in the fan's lower right (offers, NEXT UP): the fan ends above their tops
	var _t = 0.0
	var lean = false     # the cards lean with the pointer, nearer than the picture behind them
	var _off = Vector2.ZERO
	func keep_above(node):
		notices.append(node)
		node.resized.connect(lay_out)
		lay_out.call_deferred()
	func keep_clear(top_node, bottom_node):
		above = top_node
		below = bottom_node
		for n in [above, below]:
			if n != null:
				n.resized.connect(lay_out)
		lay_out()
		lay_out.call_deferred()
	# The free band between `above` and `below` once they are laid out: [top, bottom] in the fan's own pixels.
	func _band() -> Array:
		var top = 0.0
		var bottom = size.y
		if is_instance_valid(above) and above.size.y > 0.0:
			top = above.position.y + above.size.y + 10.0
		if is_instance_valid(below) and below.size.y > 0.0:
			bottom = below.position.y - 8.0
		for n in notices:
			if is_instance_valid(n) and n.visible and n.size.y > 0.0 and is_inside_tree():
				bottom = min(bottom, n.global_position.y - global_position.y - 10.0)
		return [top, bottom]
	func _ready():
		resized.connect(lay_out)
		set_process(drift)
	func lay_out():
		var cards = get_children()
		var n = cards.size()
		if n == 0 or size.y <= 0:
			return
		var h = min(size.y * tall, size.x * wide * 1.4)
		var centre = Vector2(size.x * centre_x, size.y * centre_y)
		if above != null or below != null or not notices.is_empty():
			var band = _band()
			var free = max(80.0, band[1] - band[0])
			h = min(h, free * 0.92)
			centre.y = band[0] + free / 2.0
		var w = h / 1.4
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
		if lean:
			_off = _off.lerp(preload("res://src/ui/home_parts.gd").pointer_lean(self) * -16.0, 1.0 - exp(-6.0 * delta))
		var i = 0
		for c in get_children():
			if not c.has_meta("home_pos"):
				continue
			var k = c.get_meta("home_rot")
			var phase = TAU * (_t / DRIFT_S) + (float(c.get_meta("fan_slot", 0.0)) + 1.0) * TAU / 3.0
			c.position = c.get_meta("home_pos") + Vector2(0, sin(phase) * 7.0) + _off * (1.0 if float(c.get_meta("fan_slot", 0.0)) == 0.0 else 0.6)
			c.rotation = c.get_meta("home_rot") + deg_to_rad(sin(phase + 0.8) * 1.2)
			i += 1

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

static func _sorted(list):
	var out = list.duplicate()
	out.sort()
	return out

static func _duration(seconds):
	var s = max(0, int(seconds))
	if s >= 86400:
		return "%dd %dh" % [s / 86400, (s % 86400) / 3600]
	return "%dh %dm" % [s / 3600, (s % 3600) / 60]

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
	ui.get_tree().create_timer(4.0).timeout.connect(_warm_codex_now)

# The Codex screen's script compiles in the game's script warm-up (src/ui/script_warmup.gd) on a worker thread: wait
# for it, or load() here compiles it on the main thread (~110 ms on the home menu, more on a phone).
func _warm_codex_now():
	if not is_instance_valid(ui) or not ui.is_inside_tree():   # (the game was closed meanwhile)
		return
	if ui.warmup != null and is_instance_valid(ui.warmup) and not ui.warmup.done:
		ui.get_tree().create_timer(1.0).timeout.connect(_warm_codex_now)
		return
	if codex_screen == null:
		codex_screen = load(CODEX_SCREEN).new(ui)
	codex_screen.prewarm()

# ---------- weekly cache ----------
var cache_screen = null
var expeditions_screen = null

func expeditions():
	if expeditions_screen == null:
		expeditions_screen = load(EXPEDITIONS_SCREEN).new(ui, self)
	return expeditions_screen

func show_expeditions(back = null):
	expeditions().open(back)

var stronghold_screen = null

func stronghold():
	if stronghold_screen == null:
		stronghold_screen = load(STRONGHOLD_SCREEN).new(ui, self)
	return stronghold_screen

func show_stronghold(back = null):
	stronghold().open(back)

var forge_screen = null

func show_forge():
	if forge_screen == null:
		forge_screen = load(FORGE_SCREEN).new(ui, self)
	forge_screen.show()

var bounty_board = null

func show_bounties():
	if bounty_board == null:
		bounty_board = load(BOUNTY_BOARD).new(ui, self)
	bounty_board.show()

var feature_guide = null

func show_field_guide():
	if feature_guide == null:
		feature_guide = load(FIELD_GUIDE).new(ui, self)
	feature_guide.show()

var team_screen = null

func show_team_moves():
	if team_screen == null:
		team_screen = load(TEAM_SCREEN).new(ui, self)
	team_screen.show()

var gilded_screen = null

func show_gilded():
	if gilded_screen == null:
		gilded_screen = load(GILDED_SCREEN).new(ui, self)
	gilded_screen.show()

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

# Weekly Caches waiting to be opened: the navigation bar marks Collection while there are any.
func caches_waiting() -> int:
	if ui.goals == null:
		return 0
	var v = ui.vault()
	v.refresh(ui.local_now())
	return v.sealed().size() + v.pending().size()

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
	"draft": "spell", "double": "champion", "nightmare_week": "landmark", "trial": "relic", "world": "landmark", "ladder": "champion", "dark_heart": "landmark", "heist": "relic"}

# A painted picture per mode kind, reused from the screen backgrounds (art/backgrounds/<id>.jpg); a mode can name its own with "art".
const MODE_PICTURE = {"random": "thornwild", "daily": "starweald", "weekly": "iron_dominion", "monthly": "saltspire",
	"boss_rush": "cinderholt", "endless": "rift_below", "draft": "hollowfen", "double": "crimson_reach",
	"nightmare_week": "nightmare", "trial": "frostmere", "ladder": "beyond_spine_climb", "heist": "heist"}

static func mode_picture(m) -> String:
	if m.get("kind", "") == "dark_heart":
		return ArtFolder.find("dark", "heart")
	var id = str(m.get("art", MODE_PICTURE.get(m.get("kind", ""), "menu")))
	return ArtFolder.find("backgrounds", id)

# Game modes and the adventure champion choice live in res://src/ui/modes_screen.gd (loaded on first use); these forward to it.
const MODES_SCREEN = "res://src/ui/modes_screen.gd"
var _modes = null
func _modes_part():
	if _modes == null:
		_modes = load(MODES_SCREEN).new(self)
	return _modes

func show_modes():
	return _modes_part().show_modes()

func show_high_scores(mode_id):
	return _modes_part().show_high_scores(mode_id)

func adventure_order():
	return _modes_part().adventure_order()

func show_adventure_champions(adv_id, mode_id = "", first = ""):
	return _modes_part().show_adventure_champions(adv_id, mode_id, first)

func open_setup(adv_id, mode_id, champ, second):
	return _modes_part().open_setup(adv_id, mode_id, champ, second)

func champion_summary(champ) -> String:
	return _modes_part().champion_summary(champ)

func toggle_curse(id, adv_id = "", mode_id = "", first = ""):
	return _modes_part().toggle_curse(id, adv_id, mode_id, first)

func _duo_text(duo):
	return _modes_part()._duo_text(duo)


var pick_count = null    # "N of M champions" on the adventure champion choice
var pick_flow = null     # its card list (tests read it)

# ---------- run options: curses and a partner champion (src/adventure/run_extras.gd) ----------
var chosen_curses = []   # curse ids for the next run (kept between screens)
var duo_on = false       # normal adventures: choose a partner after the first champion
var curses_open = false  # the curse list is shown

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
			draw_polyline(pts, Color("#e2b85a") if i < filled else Color("#8a93c0"), 1.2, true)

# ---------- champions ----------
# The champion page (Thomas, 2026-12-08: menus laid out the way Path of Champions lays them out, on PC and phone):
# CHAMPIONS on the home screen opens the roster, a full-screen grid of portraits. A portrait opens that champion's
# own page, the one place where everything about it changes: its sections as tabs in the title bar (Champion, Overview,
# Constellation, Level, Deck, Relics, Marks, Looks). It opens on the showroom (src/ui/champion_showroom.gd: the champion
# fills the window); the other sections stand under the tabs with, on the right, the champion's painting with its name, level, PLAY ADVENTURE, SWAP CHAMPION (the roster) and arrows to the next one.
var champion_tab = "showroom"
var champion_back = null   # where the champion page's Back goes (null: the roster)

# The sections of the champion page. "constellation" opens the full-screen star map.
const CHAMPION_SECTIONS = [["showroom", "Champion"], ["gameplan", "Overview"], ["constellation", "Constellation"], ["rewards", "Level"],
	["deck", "Deck"], ["relics", "Relics"], ["marks", "Marks"], ["looks", "Looks"]]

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
	prog().seen_champion(id)   # its NEW ribbon goes once its page has been opened (UI pass 59)
	var c = db().champions[id]
	var page = _header("Champions", true, champion_back if champion_back != null else show_roster)
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if champion_tab == "constellation":   # (a screen of its own)
		champion_tab = "showroom"
	if upright_pages():
		_champion_page_upright(page, id, keep_detail)
		return
	if champion_tab != "showroom":
		_champion_picture(page, id)
	var entries = CHAMPION_SECTIONS.map(func(t): return {"id": t[0], "title": t[1], "name": "ChampionSection_" + t[0], "call": _on_champion_tab.bind(id, t[0])})
	_tabs_in_title(page, null, entries, "gameplan" if champion_tab in ["journey", "record"] else champion_tab)
	if champion_tab == "showroom":
		detail_scroll = null
		showroom().build(page, id)
		ui.render_count += 1
		return
	var cols = HBoxContainer.new()
	cols.name = "ChampionPage"
	cols.add_theme_constant_override("separation", int(CHAMPION_GAP))
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(cols)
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
	_champion_side(cols, id)
	_restore_scroll(scroll, keep_detail)
	ui.render_count += 1

const CHAMPION_GAP = 18.0

# The painting behind the page's right side, out to the window's edges.
func _champion_picture(page, id):
	var back = Control.new()
	back.name = "ChampionPicture"
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.get_parent().add_child(back)
	page.get_parent().move_child(back, page.get_index())
	var pic = HomeParts.SidePicture.new()
	pic.art_file = db().art_file(db().champions[id]["card"])
	back.add_child(pic)
	if upright_pages():
		pic.across = true
		pic.anchor_right = 1.0
		pic.offset_left = -(ui.edge_margins[0] + ui.shell_inset[0])
		pic.offset_right = ui.edge_margins[2] + ui.shell_inset[2]
		pic.offset_top = 60.0
		pic.offset_bottom = 60.0 + UPRIGHT_HERO_H + 40.0
		return
	pic.anchor_left = 1.0
	pic.anchor_right = 1.0
	pic.anchor_bottom = 1.0
	pic.offset_left = -champion_side_w() * 1.62
	pic.offset_right = ui.edge_margins[2] + ui.shell_inset[2]
	pic.offset_top = 66.0 if UITheme.phone_pages else 58.0   # from under the title bar, so the face is clear of it
	pic.offset_bottom = ui.edge_margins[3] + ui.shell_inset[3]

# Over the painting: the champion's name, level and stars, PLAY ADVENTURE, and the way to the next champion. A press on
# the painting opens the champion's card with its levels and the items it starts with.
func _champion_side(cols, id) -> Control:
	var c = db().champions[id]
	var phone = UITheme.phone_pages
	var side = VBoxContainer.new()
	side.name = "ChampionSide"
	if not upright_pages():
		side.custom_minimum_size.x = champion_side_w()
	side.add_theme_constant_override("separation", 6)
	cols.add_child(side)
	var info_card = ui._card_info(_champion_card_with_items(id))
	var card = ui._add_button(side, "", func(): ui.open_card_zoom(info_card))
	card.name = "ChampionCard"
	card.set_meta("zoom_card", c["card"])
	card.set_meta("no_lift", true)
	card.tooltip_text = "See the card, its levels and its items"
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size.y = 60
	for st in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		card.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	var top = HBoxContainer.new()
	side.add_child(top)
	var land = UITheme.caption(ui._add_label(top, CardLibrary.clean_region(str(c.get("region", ""))).to_upper(), 13))
	land.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	land.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	favourite_heart(top, id)
	var name = ui._add_label(side, str(c["name"]).to_upper(), 30)
	name.name = "ChampionName"
	UITheme.heading(name, 24 if phone else 30, UITheme.GOLD_BRIGHT, 2, 700)
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name.add_theme_constant_override("line_spacing", -6)
	champion_stars_row(side, id)
	_level_line(side, id)
	champion_go(side, id)
	return side

# The heart that makes a champion a favourite, on its page.
func favourite_heart(parent, id):
	parent.add_child(FavHeart.new().setup(ui, id, 24.0, 44.0 if UITheme.touch else 34.0))

# The champion's lit stars and its prestige.
func champion_stars_row(side, id):
	var srow = HBoxContainer.new()
	srow.add_theme_constant_override("separation", 6)
	side.add_child(srow)
	var badge = prestige_badge(id, 22.0)
	if badge != null:
		srow.add_child(badge)
	srow.add_child(StarRow.for_champion(prog(), id))
	var tier = prog().prestige_tier(id)
	if tier > 0:
		var pl = ui._add_label(srow, "%s PRESTIGE" % Prestige.tier_name(tier).to_upper(), 12)
		pl.name = "NavPrestige"
		pl.autowrap_mode = TextServer.AUTOWRAP_OFF
		UITheme.heading(pl, 12, PrestigeLook.colour(tier), 1, 700)

# PLAY ADVENTURE, and the way to the next champion.
func champion_go(side, id):
	var phone = UITheme.phone_pages
	var why = prog().why_locked(id)
	var go = UITheme.primary(ui._add_button(side, "Play adventure", play_champion.bind(id)))
	go.name = "ChampionAdventure"
	go.custom_minimum_size.y = 56 if phone else 54
	go.disabled = why != ""
	go.tooltip_text = why if why != "" else "Set out with this champion"
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	side.add_child(row)
	for step in [-1, 0, 1]:
		if step == 0:
			_swap_button(row)
			row.get_child(-1).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			continue
		var b = ui._add_button(row, "", step_champion.bind(step))
		b.name = "ChampionPrev" if step < 0 else "ChampionNext"
		b.icon = UITheme.side_chevron(UITheme.TEXT, step > 0)
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.set_meta("chip", true)
		b.tooltip_text = "The champion before" if step < 0 else "The next champion"
		b.custom_minimum_size = Vector2(52, 44) if phone else Vector2(44, 40)

# The champion page's first section, the champion across the whole window (loaded on first use).
const SHOWROOM = "res://src/ui/champion_showroom.gd"
var _showroom = null

func showroom():
	if _showroom == null:
		_showroom = load(SHOWROOM).new(self)
	return _showroom

# The next (or the one before) of your unlocked champions as the roster lists them, the open section kept.
func step_champion(step: int):
	var ids = Favourites.first(ui.profile, roster_order(db().champions.keys()).filter(func(c): return prog().is_unlocked(c)))
	if ids.is_empty():
		return
	var at = ids.find(selected_champion)
	show_champions(ids[posmod(at + step, ids.size())] if at >= 0 else ids[0])

# Champions as the roster lists them: unlocked first, then by name.
func roster_order(ids) -> Array:
	var all = ids.duplicate()
	all.sort_custom(func(a, b): return [0 if prog().is_unlocked(a) else 1, str(db().champions[a]["name"])] < [0 if prog().is_unlocked(b) else 1, str(db().champions[b]["name"])])
	return all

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
	grid.add_theme_constant_override("h_separation", int(ROSTER_GAP))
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
const ROSTER_GAP = 14.0
const ROSTER_FRAME = 48.0   # the panel's margins and the scroll bar

# The roster's portrait size (UI pass 46): as many 132 px columns as fit, then each grown (up to 1.25x) so the row
# ends at the panel's edge instead of leaving a strip on the right.
func roster_tile() -> Vector2:
	var room = page_w() - ROSTER_FRAME
	if room <= ROSTER_TILE.x:
		return ROSTER_TILE
	var n = max(1, int(floor((room + ROSTER_GAP) / (ROSTER_TILE.x + ROSTER_GAP))))
	var w = clamp(floor((room - ROSTER_GAP * (n - 1)) / n), ROSTER_TILE.x, ROSTER_TILE.x * 1.25)
	return Vector2(w, round(w * ROSTER_TILE.y / ROSTER_TILE.x))

func _fill_roster(grid):
	if not is_instance_valid(grid):
		return
	for k in grid.get_children():
		grid.remove_child(k)
		k.queue_free()
	var ids = shown_champions(roster_order(db().champions.keys()))
	_count_line(roster_count, ids.size(), db().champions.size())
	var tile = roster_tile()
	var liked = ids.filter(func(id): return Favourites.has(ui.profile, id)).size()   # (they come first)
	for i in range(ids.size()):
		if liked > 0 and (i == 0 or i == liked):
			_roster_heading(grid, "Your favourites" if i == 0 else "Every other champion", tile)
		LazyList.slot(grid, tile + Vector2(0, 22), _roster_card.bind(ids[i], tile))
	if ids.is_empty():
		ui._add_label(grid, "No champion matches.", 13, UITheme.DIM)

# A line of its own in the grid, as wide as a row of portraits.
func _roster_heading(grid, text, tile):
	var l = UITheme.caption(ui._add_label(grid, text.to_upper(), 13))
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.custom_minimum_size.x = max(tile.x, page_w() - ROSTER_FRAME)

# One roster entry (built when it scrolls into view, see LazyList): the champion's portrait with its level, stars,
# region crest, prestige and win seal.
func _roster_card(slot, id, tile = ROSTER_TILE):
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
	w.custom_minimum_size = tile
	holder.add_child(w)
	if why == "":   # the heart under the crest marks a favourite without opening its page
		w.favourite = false
		var heart = FavHeart.new().setup(ui, id, 16.0, 44.0 if UITheme.touch else 34.0, func(): _fill_roster.call_deferred(roster_grid))
		heart.shy = not UITheme.touch
		heart.set_meta("no_key_focus", true)   # (the arrow keys go from portrait to portrait; the page has its own heart)
		heart.stand(w.heart_at(tile), tile)
		w.add_child(heart)
		w.draw.connect(heart.queue_redraw)
	if why != "":   # (the level is on the portrait)
		var lock = ui._add_label(holder, "LOCKED", 11)
		UITheme.heading(lock, 11, UITheme.FAINT, 2, 600)
		lock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _swap_button(parent):
	var swap = ui._add_button(parent, "Swap champion", show_roster)
	swap.name = "SwapChampion"
	swap.set_meta("chip", true)
	swap.custom_minimum_size.y = 44 if UITheme.phone_pages else 40
	swap.tooltip_text = "Every champion"

# The upright champion page (600 wide): the painting across the top with the same words and buttons over its foot, the
# sections as a strip, then the open one.
const UPRIGHT_HERO_H = 400.0
func _champion_page_upright(page, id, keep_detail):
	var showing = champion_tab == "showroom"
	if not showing:
		_champion_picture(page, id)
		var side = _champion_side(page, id)
		side.custom_minimum_size.y = UPRIGHT_HERO_H
	# the sections, a strip that wraps onto a second line (UI review 2026-12-11: a sideways strip hid "Looks" and
	# "Marks" past the edge with nothing to say they were there)
	var strip = ScrollContainer.new()
	strip.name = "ChampionNav"
	strip.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	strip.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(strip)
	var tabs = HFlowContainer.new()
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.add_theme_constant_override("h_separation", 0)
	tabs.add_theme_constant_override("v_separation", 4)
	strip.add_child(tabs)
	for t in CHAMPION_SECTIONS:
		var on = champion_tab == t[0] or (t[0] == "gameplan" and champion_tab in ["journey", "record"])
		var word = "Stars" if t[0] == "constellation" else t[1]   # (a short word: eight tabs on one line)
		var b = SideNav.row(ui, tabs, word, on, _on_champion_tab.bind(id, t[0]), false)
		b.name = "ChampionSection_" + t[0]
		SideNav.strip_tab(b, on)   # an even bar of tabs, the open one underlined (UI pass 69)
		SideNav.slim(b)
	if showing:
		detail_scroll = null
		showroom().build(page, id)
		ui.render_count += 1
		return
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
var champion_sort = ""     # the order they are shown in (ChampionRatings.SORTS)

# The champions of `ids` that pass the search and filters, in the same order, your favourites first.
func shown_champions(ids):
	return Favourites.first(ui.profile, ChampionRatings.sorted(db(), ChampionFilters.filter(db(), ids, champion_query, champion_region, champion_style, champion_level),
		champion_sort, prog().active_constellation))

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
	pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL if narrow else Control.SIZE_FILL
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
	var picks = bar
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
		var any = champion_region != "" or champion_style != "" or champion_level != "" or champion_sort != ""
		picks_box.visible = filters_open or any
		var tog = ui._add_button(top, "Filters" + (" *" if any else ""), func():
			filters_open = not picks_box.visible
			picks_box.visible = filters_open)
		tog.name = "FiltersToggle"
		tog.tooltip_text = "Region, playstyle, skill level and order"
		bar.add_child(picks_box)
		picks = GridContainer.new()   # two beside each other on a phone held sideways: four rows left no room for the champions
		picks.columns = 1 if UITheme.upright else 2
		picks.add_theme_constant_override("h_separation", 6)
		picks.add_theme_constant_override("v_separation", 6)
		picks_box.add_child(picks)
	var region = _filter_pick(picks, narrow, 210)
	region.name = "RegionFilter"
	RegionIcon.size_icons(region, UITheme.fs(20))
	_pick_item(region, "All regions", "")
	for r in ChampionFilters.regions(db(), ids):
		_pick_item(region, r, r, "", false, RegionIcon.texture(r))
	var style = _filter_pick(picks, narrow, 210)
	_pick_item(style, "All playstyles", "")
	for ch in ChampionFilters.style_choices(db(), ids):
		var theme = ch[0].get_slice("/", 1)
		_pick_item(style, ("      " + ch[1]) if ch[2] == 1 else ch[1].to_upper(), ch[0],
			ChampionFilters.hint_of(theme if ch[2] == 1 else ch[0]))
	var level = _filter_pick(picks, narrow, 170)
	_pick_item(level, "All skill levels", "")
	for d in ChampionFilters.DIFFICULTIES:
		_pick_item(level, d[1], d[0], d[2])
	var order = _filter_pick(picks, narrow, 200)
	order.name = "ChampionSort"
	for e in ChampionRatings.SORTS:
		_pick_item(order, e[1], e[0], e[2])
	for pick in [[region, champion_region], [style, champion_style], [level, champion_level], [order, champion_sort]]:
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
		champion_sort = ""
		order.select(0)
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
	order.item_selected.connect(func(i):
		champion_sort = str(order.get_item_metadata(i))
		refill.call())
	return count

var filters_open = false   # phones: the champion filter lists unfolded (FILTERS)

const LEVEL_COLOURS = {"beginner": Color("#7fd08a"), "intermediate": Color("#e2b85a"), "expert": Color("#e07a6a")}

# Playstyle, themes and skill level as small tags under a champion's description (Champions page).
func _profile_tags(parent, id, themes_only = false):
	var row = HFlowContainer.new()
	row.name = "ProfileTags"
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 6)
	parent.add_child(row)
	var style = ChampionFilters.playstyle(db(), id)
	if not themes_only:
		_tag(row, ChampionFilters.label_of(style).to_upper(), UITheme.GOLD, "Playstyle: " + ChampionFilters.hint_of(style))
	for t in ChampionFilters.themes(db(), id):
		_tag(row, ChampionFilters.label_of(t), UITheme.DIM, ChampionFilters.hint_of(t))
	var lvl = ChampionFilters.difficulty(db(), id)
	if not themes_only:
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

func _champion_detail(box, id):
	var c = db().champions[id]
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
	# who they are: region, the one-line pitch, the themes (UI pass 2026-12-11: the old page repeated playstyle and
	# skill as tags under the boxes and opened on a wall of small lines)
	var hero = VBoxContainer.new()
	hero.name = "OverviewHero"
	hero.add_theme_constant_override("separation", 4)
	body.add_child(hero)
	var d = ui._add_label(hero, c.get("description", ""), 19 if not UITheme.upright else 16, UITheme.TEXT)
	d.name = "OverviewPitch"
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_profile_tags(hero, id, true)
	var boxes = GridContainer.new() if UITheme.upright else HBoxContainer.new()
	boxes.name = "OverviewBoxes"
	if boxes is GridContainer:
		boxes.columns = 3 if RatingParts.rating(self, id).is_empty() else 2
		boxes.add_theme_constant_override("h_separation", 8)
	else:
		boxes.add_theme_constant_override("separation", 12)
	body.add_child(boxes)
	var style = ChampionFilters.playstyle(db(), id)
	var lvl = ChampionFilters.difficulty(db(), id)
	var ptier = prog().prestige_tier(id)
	var lit = int(prog().stars(id))
	# the third box names what it is in its small line, as the other two do (UX round 1: "NONE YET / Ready on the
	# Constellation" did not say it was about prestige)
	var prestige_big = Prestige.tier_name(ptier) if ptier > 0 else ("Ready" if lit >= 6 else "%d / 6 stars" % lit)
	var prestige_note = "Prestige" if ptier > 0 else ("Prestige on the Constellation" if lit >= 6 else "Prestige at six stars")
	var prestige_tone = PrestigeLook.colour(ptier) if ptier > 0 else (UITheme.GOLD_BRIGHT if lit >= 6 else UITheme.DIM)
	var facts = [[ChampionFilters.label_of(style), "Playstyle", Color("#e2785a"), ChampionFilters.hint_of(style), "sword"],
			[ChampionFilters.label_of(lvl), "Difficulty", LEVEL_COLOURS.get(lvl, UITheme.GOLD), ChampionFilters.hint_of(lvl), "star"],
			[prestige_big, prestige_note, prestige_tone,
				"Prestige tiers (Bronze to Diamond) power up stars, bonus stars and Marks. Prestige from the Constellation once all six stars are lit.", "gem"]]
	if RatingParts.panel(self, body, id) != null:
		facts.remove_at(1)   # (the ratings say how hard it is to play)
	for b in facts:
		var p = PanelContainer.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.add_theme_stylebox_override("panel", UITheme.glass(false, 10))
		p.tooltip_text = b[3]
		boxes.add_child(p)
		var v = VBoxContainer.new()
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_theme_constant_override("separation", 2)
		p.add_child(v)
		var big = ui._add_label(v, str(b[0]).to_upper(), 20)
		var up_fs = 14 if str(b[0]).length() <= 10 else 12   # upright: "INTERMEDIATE" needed 139 px of 132 (UI pass 17)
		UITheme.heading(big, up_fs if UITheme.upright else (17 if UITheme.phone_pages else 18), b[2], 1, 700)
		big.clip_text = true   # a long word ("INTERMEDIATE") may not widen the page
		big.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var small = ui._add_label(v, b[1], 13 if not UITheme.upright else 11, UITheme.DIM)
		small.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		small.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
	body.add_child(UITheme.SectionTitle.new("Every adventure starts with"))
	_bonus_tiles(body, id, prog().start_bonuses(id))
	var crow = HFlowContainer.new()
	crow.add_theme_constant_override("h_separation", 10)
	crow.add_theme_constant_override("v_separation", 6)
	body.add_child(crow)
	_stat_chip(crow, "shard", "%s fragments" % UITheme.amount(int(prog().currency(prog().currency_key(id, "fragments")))), "%s fragments: spend them on the constellation" % c["name"].get_slice(",", 0))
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

# What the champion's levels and stars add to every adventure, as tiles that name themselves (icon, number and a
# word: the chips with only "+12" beside a heart needed a hover to read). Names Chip_<kind>, tooltips explain more.
func _bonus_tiles(parent, id, b):
	var grid = GridContainer.new()
	grid.name = "AdventureBonuses"
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	parent.add_child(grid)
	var sig = prog().signature_owned(id)
	var tiles = [["heart", "+%d" % int(b["max_nexus"]), "Nexus health", "+%d max Nexus health in every adventure" % int(b["max_nexus"])],
		["coin", "+%d" % int(b["start_gold"]), "Gold", "Start every adventure with %d more gold" % int(b["start_gold"])],
		["heal", "+%d" % int(b["heal_bonus"]), "Healing", "Healers and rests heal %d more" % int(b["heal_bonus"])],
		["gem", "%d%s" % [int(b["relic_slots"]), "+1" if sig else ""], "Relic slots",
			"%d relic slot%s%s" % [int(b["relic_slots"]), "" if int(b["relic_slots"]) == 1 else "s", " plus the signature slot" if sig else ""]]]
	if int(b.get("rerolls", 0)) > 0:
		tiles.append(["reroll", str(int(b["rerolls"])), "Rerolls", "%d reward reroll%s per adventure" % [int(b["rerolls"]), "" if int(b["rerolls"]) == 1 else "s"]])
	if int(b.get("revives", 0)) > 0:
		tiles.append(["revive", str(int(b["revives"])), "Revives", "%d revive%s: a lost battle can be fought again" % [int(b["revives"]), "" if int(b["revives"]) == 1 else "s"]])
	grid.columns = 3 if UITheme.phone_pages else tiles.size()   # (phones: two rows of three, six did not fit 1333)
	for t in tiles:
		var p = PanelContainer.new()
		p.name = "Chip_" + t[0]
		p.tooltip_text = t[3]
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var sb = UITheme.box(UITheme.SURFACE_2, UITheme.HAIR, 1, 10)   # one quiet rim for all: the icon has the colour
		sb.content_margin_left = 7   # (10 made six tiles 12 px too wide beside the navigation bar at 1280)
		sb.content_margin_right = 7
		sb.content_margin_top = 6
		sb.content_margin_bottom = 6
		p.add_theme_stylebox_override("panel", sb)
		grid.add_child(p)
		var row = HBoxContainer.new()
		row.add_theme_constant_override("separation", 7)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(row)
		var ic = StatIcon.make(t[0], 26 if not UITheme.upright else 22)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(ic)
		var col = VBoxContainer.new()
		col.add_theme_constant_override("separation", -2)
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(col)
		var big = ui._add_label(col, t[1], 20 if not UITheme.upright else 17)
		UITheme.heading(big, 19 if not UITheme.upright else 17, UITheme.GOLD_BRIGHT, 1, 700)
		big.mouse_filter = Control.MOUSE_FILTER_IGNORE
		big.autowrap_mode = TextServer.AUTOWRAP_OFF
		var word = ui._add_label(col, t[2], 12, UITheme.DIM)
		word.mouse_filter = Control.MOUSE_FILTER_IGNORE
		word.autowrap_mode = TextServer.AUTOWRAP_OFF

# Champion level: every level reward, the ones reached lit. Rewards of one level share a tile with a level badge;
# a wide PC section shows the tiles two a row (UI pass 37: one thin row per reward left most of the section empty).
const LEVEL_TWO_COLUMNS_W = 760.0
const MASTERY_TONE = Color("#c38bff")

# Past the last level (UI pass 47): the Mastery rank as a lit tile above the level tiles, with its own bar and what
# the next rank pays, so a maxed champion's page shows the goal still ahead instead of a wall of ticks.
func _mastery_tile(body, id, mp: Array):
	var tile = PanelContainer.new()
	tile.name = "MasteryTile"
	var st = UITheme.glass(true, 8)
	st.set_content_margin_all(10)
	st.content_margin_left = 12
	st.border_color = Color(MASTERY_TONE, 0.85)
	tile.add_theme_stylebox_override("panel", st)
	body.add_child(tile)
	var r = HBoxContainer.new()
	r.add_theme_constant_override("separation", 14)
	tile.add_child(r)
	var badge = VBoxContainer.new()
	badge.custom_minimum_size.x = 76
	badge.alignment = BoxContainer.ALIGNMENT_CENTER
	badge.add_theme_constant_override("separation", -4)
	r.add_child(badge)
	var rank = prog().mastery(id)
	for part in [["MASTERY", 10], [str(rank), 28]]:
		var lab = ui._add_label(badge, part[0], part[1])
		UITheme.heading(lab, part[1], MASTERY_TONE, 1, 800)
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var col = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 6)
	r.add_child(col)
	var top = HBoxContainer.new()
	col.add_child(top)
	var title = ui._add_label(top, "NEXT RANK", 12)
	UITheme.heading(title, 12, UITheme.GOLD_BRIGHT, 2, 800)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var count = ui._add_label(top, "%d / %d XP" % [int(mp[0]), int(mp[1])], 12, UITheme.DIM)
	count.name = "MasteryCount"
	var bar = ProgressBar.new()
	bar.name = "MasteryBar"
	bar.show_percentage = false
	bar.max_value = max(1, int(mp[1]))
	bar.value = int(mp[0])
	bar.custom_minimum_size = Vector2(0, 10)
	var fill = StyleBoxFlat.new()
	fill.bg_color = MASTERY_TONE
	fill.set_corner_radius_all(5)
	var back = StyleBoxFlat.new()
	back.bg_color = Color(1, 1, 1, 0.08)
	back.set_corner_radius_all(5)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", back)
	col.add_child(bar)
	var pays = ui._add_label(col, "Rank %d pays %s" % [rank + 1, prog().mastery_text(rank + 1)], 13, UITheme.TEXT)
	pays.name = "MasteryPays"
	pays.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _level_section(body, id):
	var lvl = prog().level(id)
	var xp = prog().xp_progress(id)
	var more = "" if xp[1] == 0 else "  -  %d / %d XP to the next level" % [xp[0], xp[1]]
	var mp = prog().mastery_progress(id)   # past the last level: Mastery ranks (Progression.MASTERY), a tile of their own
	var head = ui._add_label(body, ("LEVEL %d OF %d" % [lvl, prog().max_level(id)]) + more, 13)
	UITheme.upright_wrap(UITheme.heading(head, 13, UITheme.GOLD, 2, 700))
	var groups = []
	for e in prog().all_rewards(id):
		if groups.is_empty() or int(groups[-1][0]) != int(e["level"]):
			groups.append([int(e["level"]), []])
		groups[-1][1].append(e)
	var earned = groups.filter(func(gr): return gr[0] <= lvl).size()
	var line = ui._add_label(body, "%d of %d reward levels reached" % [earned, groups.size()], 12, UITheme.DIM)
	line.name = "LevelRewardsCount"
	var bar = ProgressBar.new()
	bar.name = "LevelRewardsBar"
	bar.show_percentage = false
	bar.max_value = max(1, groups.size())
	bar.value = earned
	bar.custom_minimum_size = Vector2(0, 8)
	var fill = StyleBoxFlat.new()
	fill.bg_color = UITheme.GOLD
	fill.set_corner_radius_all(4)
	var back = StyleBoxFlat.new()
	back.bg_color = Color(1, 1, 1, 0.08)
	back.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", back)
	body.add_child(bar)
	if mp[1] > 0:
		_mastery_tile(body, id, mp)
	var grid = GridContainer.new()
	grid.name = "LevelRewards"
	grid.columns = 2 if not UITheme.phone_pages and champion_section_w() >= LEVEL_TWO_COLUMNS_W else 1
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	body.add_child(grid)
	var next_shown = false
	for grp in groups:
		var got = grp[0] <= lvl
		var next = not got and not next_shown
		if next:
			next_shown = true
		var tile = PanelContainer.new()
		tile.name = "LevelTile%d" % grp[0]
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var st = UITheme.glass(next, 8)
		st.set_content_margin_all(8)
		st.content_margin_left = 10
		if not got and not next:
			st.bg_color = Color(st.bg_color, 0.5)
		tile.add_theme_stylebox_override("panel", st)
		grid.add_child(tile)
		var r = HBoxContainer.new()
		r.add_theme_constant_override("separation", 12)
		tile.add_child(r)
		var badge = VBoxContainer.new()
		badge.custom_minimum_size.x = 46
		badge.alignment = BoxContainer.ALIGNMENT_CENTER
		badge.add_theme_constant_override("separation", -4)
		r.add_child(badge)
		for part in [["LV", 10], [str(grp[0]), 22]]:
			var lab = ui._add_label(badge, part[0], part[1])
			UITheme.heading(lab, part[1], UITheme.GOLD if got or next else UITheme.FAINT, 1, 800)
			lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var list = VBoxContainer.new()
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.alignment = BoxContainer.ALIGNMENT_CENTER
		list.add_theme_constant_override("separation", 6)
		r.add_child(list)
		for e in grp[1]:
			var row = HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			list.add_child(row)
			var ic = _reward_icon(row, e.get("reward", {}))
			ic.modulate = Color.WHITE if got else Color(1, 1, 1, 0.45)
			var t = ui._add_label(row, prog().reward_text(id, e), 13, UITheme.TEXT if got else UITheme.DIM)
			t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if got:
			ui._add_label(r, "✓", 16, Color("#7fd08a")).size_flags_vertical = Control.SIZE_SHRINK_CENTER
		elif next:
			var nl = ui._add_label(r, "NEXT", 11)
			UITheme.heading(nl, 11, UITheme.GOLD, 1, 800)
			nl.size_flags_vertical = Control.SIZE_SHRINK_CENTER

# A champion's starting deck as cards (the champion page's Starting deck section): a count line,
# then every card once with how many copies, cheapest first. Cards gained from stars and levels are counted in.
# Click (or tap) a card to see it full size.
# (The room the champion page leaves its section: the page less the name and buttons beside it.)
func champion_side_w() -> float:
	if UITheme.phone_pages:
		return 290.0
	return clampf(ui._content_w() * 0.27, 300.0, 400.0)

func champion_section_w() -> float:
	if upright_pages():
		return ui._content_w() - 24.0
	return ui._content_w() - champion_side_w() - CHAMPION_GAP - 46.0

# The starting deck's cards as big as the section lets them be, in at most two rows (UI review 2026-12-11: ten
# 96 px cards in one strip left two thirds of the section empty). Never smaller than the old 96x132.
func deck_card_size(kinds: int, room: float) -> Vector2:
	var per_row = max(1, int(ceil(kinds / 2.0)))
	var w = floor((room - 12.0 * (per_row - 1)) / per_row)
	w = clamp(w, 96.0, 150.0 if UITheme.phone_pages else 178.0)
	return Vector2(w, round(w * 1.375))

func starting_deck_view(body, id, card_size = null):
	var c = db().champions.get(id, {})
	if c.is_empty() or not db().decks.has(str(c.get("starter_deck", ""))):
		ui._add_label(body, "This champion has no starting deck.", 13, UITheme.DIM)
		return
	var b = prog().start_bonuses(id)
	var cards = prog().starting_deck(id) + b.get("cards", [])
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
	if card_size == null:
		card_size = deck_card_size(ids.size(), champion_section_w())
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
	# the deck's mana curve under the cards (UI pass 33)
	var curve_head = ui._add_label(body, "MANA CURVE", 13)
	UITheme.heading(curve_head, 13, UITheme.GOLD, 2, 700)
	ui._add_label(body, "Units gold, spells and other cards blue.", 12, UITheme.DIM)
	var curve = ManaCurve.new()
	curve.name = "ManaCurve"
	body.add_child(curve)
	curve.setup(cards.filter(func(x): return db().cards.has(x)).map(func(x): return [int(db().cards[x].get("cost", 0)),
		CardView.kind_of(db().cards[x]) in ["unit", "champion"]]))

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
	var settled = Grudges.settled_by(ui.profile, id)   # grudge foes this champion beat (src/adventure/grudges.gd)
	if settled > 0:
		_record_tile(tiles, str(settled), "GRUDGES SETTLED", Grudges.COLOR)
	var echoes = Echoes.beaten_by(ui.profile, id)   # old decks of yours this champion beat (src/adventure/echoes.gd)
	if echoes > 0:
		_record_tile(tiles, str(echoes), "ECHOES BEATEN", Echoes.COLOR)
	var goals = PersonalGoals.reached(ui.profile, id).size()   # its own goals, each counted once (src/adventure/personal_goals.gd)
	if goals > 0:
		_record_tile(tiles, str(goals), "PERSONAL GOALS", GoalUI.TINT)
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
	# a wide PC section (UI pass 36): each slot on a panel of its own, side by side, its mark a big medallion over its
	# words (two thin rows left three quarters of the page bare)
	var wide = not UITheme.phone_pages and champion_section_w() >= MARK_COLUMNS_W
	var cols = null
	if wide:
		cols = HBoxContainer.new()
		cols.name = "MarkColumns"
		cols.add_theme_constant_override("separation", 16)
		body.add_child(cols)
	for slot in Marks.SLOTS:
		# the 6-star slot shows once the champion has a 6-star mark of its own (overhaul content adds them)
		if slot == 6 and m.own_mark(id, 6) == "":
			continue
		if not wide:
			_mark_slot(body, id, m, slot)
			continue
		var panel = PanelContainer.new()
		panel.name = "MarkPanel%d" % slot
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		panel.add_theme_stylebox_override("panel", UITheme.glass(false, 10))
		cols.add_child(panel)
		var inner = VBoxContainer.new()
		inner.add_theme_constant_override("separation", 8)
		panel.add_child(inner)
		_mark_slot(inner, id, m, slot, true)

const MARK_COLUMNS_W = 900.0   # the section width from which the mark slots stand side by side
const MARK_BIG = 230           # a mark's medallion there

# One mark slot (3-star or 6-star): its heading, then each mark that fits it.
func _mark_slot(body, id, m, slot, big = false):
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
		var own = not m.is_shared(mid)
		var tall = big and own   # big: the medallion over the words, centred
		var row = HBoxContainer.new() if not tall else VBoxContainer.new()
		row.name = "Mark_" + mid.replace(":", "_")
		row.set_meta("ref_source", mid)
		row.add_theme_constant_override("separation", 16 if not tall else 10)
		body.add_child(row)
		var pic = db().art_file(db().champions[id]["card"]) if own else ""
		var medal = Medallion.new().setup(pic, m.owned(mid) and prog().stars(id) >= int(mk.get("stars", 3)), (MARK_BIG if tall else 92) if own else 64)
		medal.name = "MarkIcon"
		medal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if tall:
			medal.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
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
		if upright_pages():   # 600 wide: long mark names wrap (the 6-star one widened the upright page to 658)
			for l in col.get_children():
				if l is Label:
					l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if tall:   # the words centred under the big medallion, a size up
			for l in col.get_children():
				if l is Label:
					l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
					l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
					l.add_theme_font_size_override("font_size", l.get_theme_font_size("font_size") + 2)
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
		if tall and row.get_child(-1) is Button:   # its button centred under the words, not a bar across the panel
			var act = row.get_child(-1)
			act.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			act.custom_minimum_size = Vector2(240, 44)
			if not act.disabled:
				UITheme.primary(act)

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
const PAIR_UI = "res://src/ui/pair_ui.gd"
var world = null

# The page where a partner is chosen (two champions on one adventure).
var _pair = null
func pair_ui():
	if _pair == null:
		_pair = load(PAIR_UI).new(self)
	return _pair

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
	var was = champion_tab
	var room = detail_scroll.get_global_rect() if is_instance_valid(detail_scroll) else Rect2()
	champion_tab = tab
	show_champions(id)
	if tab != was and is_instance_valid(detail_scroll):
		MenuFx.page_turns(ui, detail_scroll, CHAMPION_SECTIONS.map(func(t): return str(t[0])), was, str(tab), room)

# A roster tap: the champion's page, or (while another page asked for a champion) back to that page with it.
func pick_champion(id):
	if roster_pick != null:
		var cb = roster_pick
		roster_pick = null
		cb.call(id)
		return
	champion_back = null
	if id != selected_champion:
		champion_tab = "showroom"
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
			["revives", "revive"], ["powers", "power"], ["items", "item"], ["cards", "card"], ["relics", "relic"], ["currencies", "shard"]]:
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
	body.add_child(UITheme.SectionTitle.new("How to play"))
	# the plan as cards in two columns (one upright), each with its icon, a title and a line (UI pass 2026-12-11)
	var cards = GridContainer.new()
	cards.name = "HowToPlay"
	cards.columns = 1 if UITheme.upright else 2
	cards.add_theme_constant_override("h_separation", 10)
	cards.add_theme_constant_override("v_separation", 10)
	body.add_child(cards)
	for line in ChampionGuide.plan(db(), id, prog().active_constellation(id)):
		if str(line["title"]).begins_with("Skill: "):
			continue   # the Difficulty box above says it
		var card = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", UITheme.glass(false, 10))
		cards.add_child(card)
		var row = HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)
		var ic = StatIcon.make(line["icon"], 28)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(ic)
		var col = VBoxContainer.new()
		col.add_theme_constant_override("separation", 2)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		var head = ui._add_label(col, str(line["title"]).to_upper(), 14)
		UITheme.heading(head, 14, UITheme.GOLD_BRIGHT, 1, 700)
		head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # a long relic name wraps inside its half of the row
		var t = ui._add_label(col, str(line["text"]), 14, UITheme.TEXT)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var kws = ChampionGuide.keywords(db(), id, prog().active_constellation(id))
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
			var w = ui._card_widget(holder, ui._card_info(f[0]), "none", (Vector2(112, 156) if UITheme.upright else Vector2(150, 208)), false, func(): pass, CardView.card_info(db(), f[0]))
			w.tooltip_text = CardView.card_info(db(), f[0])
			var lv = ui._add_label(holder, "LEVEL %d" % int(f[1]), 11)
			UITheme.heading(lv, 11, UITheme.GOLD_DIM, 2, 700)
			lv.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var d = ChampionGuide.deck_summary(db(), id, prog().active_constellation(id))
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

# The Relics tab lives in src/ui/relics_tab.gd (loaded on first use); these forward to it.
const RELICS_TAB = "res://src/ui/relics_tab.gd"
var _relics = null
func _relics_part():
	if _relics == null:
		_relics = load(RELICS_TAB).new(self)
	return _relics

func _relic_tab(body, id):
	return _relics_part()._relic_tab(body, id)

func _sorted_relics(ids):
	return _relics_part()._sorted_relics(ids)

func relic_entries(choices) -> Array:
	return _relics_part().relic_entries(choices)

func relic_choices(id, slot) -> Array:
	return _relics_part().relic_choices(id, slot)

func _style_tile(b, colour, chosen):
	return _relics_part()._style_tile(b, colour, chosen)

func _on_relic_slot(id, slot):
	return _relics_part()._on_relic_slot(id, slot)

func _scroll_to(sc, target):
	return await _relics_part()._scroll_to(sc, target)

func _on_relic_set(id, slot, rid):
	return _relics_part()._on_relic_set(id, slot, rid)

func _on_save_build(id, name_box):
	return _relics_part()._on_save_build(id, name_box)

func _on_apply_build(id, index):
	return _relics_part()._on_apply_build(id, index)

func _on_delete_build(id, index):
	return _relics_part()._on_delete_build(id, index)

func _relic_ids():
	return _relics_part()._relic_ids()


const RARITY_ORDER = ["legendary", "epic", "rare", "common"]

const RELIC_FILTER_FROM = 8   # the picker gets its filter bar from this many relics
var relic_bar = null          # the relic picker's FilterBar (kept while the page redraws)
var relic_grid = []           # [grid box, champion, slot, entries] of the open picker, refilled as you type

# ---------- quests, challenges and achievements ----------
var quests_scroll = null       # the Quests page's scroll list (tests read it)
var quest_filter = "open"      # achievements shown: "open" or "all"
var achievement_group = "account"   # "account", "features" or "champions"
var achievement_champion = ""  # the champion shown on the Champions tab

# The Quests page and achievements live in res://src/ui/quests_screen.gd (loaded on first use); these forward to it.
const QUESTS_SCREEN = "res://src/ui/quests_screen.gd"
var _quests = null
func _quests_part():
	if _quests == null:
		_quests = load(QUESTS_SCREEN).new(self)
	return _quests

func show_quests():
	return _quests_part().show_quests()

func _restore_scroll(sc, v):
	return await _quests_part()._restore_scroll(sc, v)

func _show_champion_achievements(champ):
	return _quests_part()._show_champion_achievements(champ)

func _reward_text(r, champ):
	return _quests_part()._reward_text(r, champ)

func _on_quest_filter(f):
	return _quests_part()._on_quest_filter(f)

func _on_achievement_group(grp):
	return _quests_part()._on_achievement_group(grp)

func _on_achievement_champion(champ):
	return _quests_part()._on_achievement_champion(champ)

func _on_claim(id):
	return _quests_part()._on_claim(id)

func _on_claim_all():
	return _quests_part()._on_claim_all()

func _on_reroll(id):
	return _quests_part()._on_reroll(id)


const REWARD_NAMES = {"legend_xp": "Legend XP", "fragments": "fragments", "wild_fragments": "wild fragments", "star_crystals": "star crystals",
	"nova_crystals": "Nova crystals", "gemstones": "gemstones", "stardust": "stardust", "pet_treats": "Pet Treats"}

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
# The champion's level and XP bar beside its portrait (champion page and its side column). Past the last level the
# bar fills toward the next Mastery rank in violet, with "MASTERY n" under it (UI pass 55, from the engagement
# thread: a full gold "Max level" bar said nothing while Mastery XP was being earned).
func _level_line(info, id):
	var xp = prog().xp_progress(id)
	var lv_label = ui._add_label(info, "LEVEL %d" % prog().level(id), 18)
	UITheme.heading(lv_label, 18, Color.WHITE, 2, 800).name = "ChampionLevel"
	lv_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	var mp = prog().mastery_progress(id)
	var bar = ProgressBar.new()
	bar.name = "XpBar"
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 8)
	if int(xp[1]) == 0 and int(mp[1]) > 0:
		bar.max_value = int(mp[1])
		bar.value = int(mp[0])
		var fill = StyleBoxFlat.new()
		fill.bg_color = MASTERY_TONE
		fill.set_corner_radius_all(3)
		bar.add_theme_stylebox_override("fill", fill)
		var rank = int(prog().mastery(id))
		bar.tooltip_text = "Mastery %d: %d / %d XP to the next rank" % [rank, int(mp[0]), int(mp[1])]
		info.add_child(bar)
		var ml = ui._add_label(info, "MASTERY %d" % rank, 11)
		ml.name = "ChampionMastery"
		ml.autowrap_mode = TextServer.AUTOWRAP_OFF
		UITheme.heading(ml, 11, MASTERY_TONE, 2, 800)
		return
	bar.max_value = max(1, xp[1])
	bar.value = xp[0] if xp[1] > 0 else 1
	bar.tooltip_text = "Max level" if xp[1] == 0 else "%d / %d XP to the next level" % [xp[0], xp[1]]
	info.add_child(bar)

func centred_column(page, most = 1240.0) -> VBoxContainer:
	var centre = HBoxContainer.new()
	centre.size_flags_vertical = Control.SIZE_EXPAND_FILL
	centre.alignment = BoxContainer.ALIGNMENT_CENTER
	page.add_child(centre)
	var col = VBoxContainer.new()
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var room = page_w()
	col.custom_minimum_size = Vector2(min(room, max(most * 0.62, min(most, room * 0.68))), 0)
	if UITheme.phone_pages:   # (a phone has no width to spare: a 68% column wrapped History rows to four lines, UI pass 54)
		col.custom_minimum_size.x = room
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
		puzzles_screen.show(page)   # (picture tiles use the whole width)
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
		tournament().show(page)   # the whole width: in a centred column the bracket and the pairings ran off to the side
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
		UITheme.pick(go)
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
	panel.add_theme_stylebox_override("panel", UITheme.panel_box(14))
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

# The download offers and the update box live in res://src/ui/menu_offers.gd (loaded on first use); these forward to it.
const MENU_OFFERS = "res://src/ui/menu_offers.gd"
var _offers = null
func _offers_part():
	if _offers == null:
		_offers = load(MENU_OFFERS).new(self)
	return _offers

func _pack_words(kind) -> Dictionary:
	return _offers_part()._pack_words(kind)

func _pack(kind):
	return _offers_part()._pack(kind)

func pack_busy(kind) -> bool:
	return _offers_part().pack_busy(kind)

func pack_offer_kind() -> String:
	return _offers_part().pack_offer_kind()

func _pack_offer(parent, kind):
	return _offers_part()._pack_offer(parent, kind)

func _corner(page) -> VBoxContainer:
	return _offers_part()._corner(page)

func update_signature() -> Array:
	return _offers_part().update_signature()

func wants_update_offer() -> bool:
	return _offers_part().wants_update_offer()

func _update_offer(parent):
	return _offers_part()._update_offer(parent)

func update_box(parent, in_settings):
	return _offers_part().update_box(parent, in_settings)

func refresh_update_box():
	return _offers_part().refresh_update_box()

# ---------- in-game updates (src/update/) ----------
# Notices on the home screen (tutorial, update, card art; one column so several never overlap). The column sits in
# the bottom right corner above Credits and grows upwards, so it always ends on the screen: 2.0 and 2.1 put it under
# the menu list, which already reaches the bottom of an 800 px high page, and the Update now button was below the
# screen on PC and phone (found 2026-12-07 with 2.0 against the live 2.1 release).
const CORNER_RIGHT = 40
const CORNER_BOTTOM = 44

# What the main menu shows about updates. The menu is only rebuilt when this changes, so the quiet check that runs
# each time the menu opens never redraws it under the player's finger unless it found something.
var _update_sig = []

const LESSON_W_MIN = 480.0

func show_tutorials():
	ui.screen = "tutorials"
	var page = hub_page("Settings", "settings", "tutorial")
	ui._add_label(page, "A guide at your side: a first adventure, short lessons (each one a small battle; the tips move on as you play) and page tours.", 14, UITheme.DIM)
	var done = ui.profile.get("tutorials", {})
	var all = ui.Tutorial.lessons()
	var g = ui.Tutorial.guided()
	# lessons two a row, three on a wide PC page (UI pass 48: two capped at 600 left a third of a 1080p page empty)
	var lesson_cols = 1 if upright_pages() else clampi(int(floor((page_w() - 16.0 + 14.0) / (LESSON_W_MIN + 14.0))), 2, 3)
	var lesson_w = clamp(floor((page_w() - 16.0 - 14.0 * (lesson_cols - 1)) / max(1, lesson_cols)), 300.0, 600.0)
	if not g.is_empty():
		var gp = PanelContainer.new()
		gp.name = "GuidedAdventure"
		gp.add_theme_stylebox_override("panel", UITheme.glass(true))
		gp.custom_minimum_size = Vector2(lesson_w * lesson_cols + 14.0 * (lesson_cols - 1), 0) if not upright_pages() else Vector2.ZERO   # (the lesson columns below)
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
	grid.columns = lesson_cols   # (upright, 600 wide: one lesson a row; sized to the page's width, a fixed 600 each
	# ran the page 140 px past a sideways phone, UI pass 15)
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
		panel.custom_minimum_size = Vector2(lesson_w, 96) if not upright_pages() else Vector2(0, 96)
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
			UITheme.pick(go)
		go.custom_minimum_size = Vector2(100, 40)
		go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var tours = ui.Tutorial.tours()
	if not tours.is_empty():
		UITheme.caption(ui._add_label(lcol, "PAGE TOURS", 12))
		for tr in tours:
			var tp = PanelContainer.new()
			tp.name = "TourPanel_" + str(tr["id"])
			tp.custom_minimum_size = Vector2(lesson_w, 80) if not upright_pages() else Vector2(0, 80)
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
				UITheme.pick(tb)
			tb.custom_minimum_size = Vector2(110, 40)
			tb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var guide = UITheme.pick(ui._add_button(lcol, "Guide: what every feature does", show_field_guide))
	guide.name = "OpenFieldGuide"
	guide.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	guide.custom_minimum_size = Vector2(320, 48 if UITheme.touch else 40)
	var again = HBoxContainer.new()
	again.name = "TutorialButtons"
	again.add_theme_constant_override("separation", 12)
	lcol.add_child(again)
	var reset = ui._add_button(again, "Start over", settings_screen._on_reset_tutorial)
	reset.name = "ResetTutorial"
	reset.tooltip_text = "Forget which lessons and tours you have seen: the main menu offers the tutorial again and the tours play by themselves."
	reset.custom_minimum_size = Vector2(160, 44 if UITheme.touch else 36)
	var why = ui._add_label(again, "Shows the first-time offer and the page tours again.", 12, UITheme.DIM)
	why.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	why.size_flags_horizontal = Control.SIZE_EXPAND_FILL   # (with no width it wrapped one letter a line, UI pass 48)
	ui.render_count += 1

# ---------- constellation ----------
var constellation_back = null   # where the star map's Back goes (the adventure setup page opens it too)

var star_selected = {}   # champion id -> the star whose details show (kept across redraws)

# The star map lives in src/ui/constellation_screen.gd (loaded on first use); these forward to it.
const CONSTELLATION_SCREEN = "res://src/ui/constellation_screen.gd"
var _stars = null
func _stars_part():
	if _stars == null:
		_stars = load(CONSTELLATION_SCREEN).new(self)
	return _stars

func show_constellation(champ_id, back_to = null):
	return _stars_part().show_constellation(champ_id, back_to)

func star_picture(n) -> Variant:
	return _stars_part().star_picture(n)

func prestige_badge(champ_id, px = 28.0) -> Variant:
	return _stars_part().prestige_badge(champ_id, px)

func prestige_portrait(w, champ_id):
	return _stars_part().prestige_portrait(w, champ_id)

func open_prestige_confirm(champ_id):
	return _stars_part().open_prestige_confirm(champ_id)

func _do_prestige(champ_id):
	return _stars_part()._do_prestige(champ_id)

func _star_text(const_id, n, with_state = true):
	return _stars_part()._star_text(const_id, n, with_state)

func _on_star(champ_id, const_id, node_id):
	return _stars_part()._on_star(champ_id, const_id, node_id)

func _unlock_star(champ_id, const_id, node_id):
	return _stars_part()._unlock_star(champ_id, const_id, node_id)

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
	ui._add_label(v, "Card, relic, power and adventure pictures were made for this game%s. Fonts: Cinzel and Oswald, SIL Open Font License; DejaVu Sans (symbols), DejaVu Fonts licence." % (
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
