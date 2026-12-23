extends "res://tests/suite.gd"
# The UI overhaul of 2026-12-22, part 1: the navigation bar that stays beside every menu page (src/ui/shell.gd), the
# full-window home screen, the Create page, the level-and-currencies pill and the new button letters.
const Shell = preload("res://src/ui/shell.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")
const HomeParts = preload("res://src/ui/home_parts.gd")
const SideNav = preload("res://src/ui/side_nav.gd")
const QuestParts = preload("res://src/ui/quest_parts.gd")

func _last(ui, name) -> Variant:
	var all = ui.screen_root.find_children(name, "", true, false).filter(func(n): return not n.is_queued_for_deletion())
	return null if all.is_empty() else all[-1]

func test_bar_knows_its_place():
	check(Shell.place_of("champion") == "champions" and Shell.place_of("codex") == "collection", "a page belongs to a place")
	check(Shell.shows_on("quests") and Shell.shows_on("world_map"), "menu pages have the bar")
	for s in ["combat", "adventure", "studio", "sandbox", "packs", ""]:
		check(not Shell.shows_on(s) and Shell.inset(s) == [0, 0, 0, 0], "'%s' owns the whole screen" % s)
	check(Shell.inset("quests") == [Shell.RAIL_W, 0, 0, 0], "the rail takes its width from the left on PC")
	var keys = ["home", "play", "champions"]
	check(Shell.stepped(keys, "home", 1) == "play" and Shell.stepped(keys, "champions", 1) == "champions", "E steps on and stops at the end")
	check(Shell.stepped(keys, "home", -1) == "home" and Shell.stepped(keys, "lost", 1) == "home", "Q stops at the start; an unknown place starts at home")
	completed = true

func test_bar_stays_while_pages_change():
	var ui = make_ui(2201)
	ui.menus.show_menu()
	var bar = ui.shell.get_node_or_null("HomeRail")
	check(bar != null and ui.shell.here == "home", "home is lit")
	check(ui.shell_inset[0] == Shell.RAIL_W, "the page keeps clear of the rail")
	ui.shell.buttons["quests"].pressed.emit()
	check(ui.screen == "quests" and ui.shell.here == "quests", "one press goes from any page to another")
	check(ui.shell.get_node_or_null("HomeRail") == bar, "the bar is the same one, never rebuilt with a page")
	check(ui.shell.buttons["quests"].chosen and not ui.shell.buttons["home"].chosen, "only the open place is lit")
	check(not ui.shell.buttons["exit"].has_meta("back_last"), "the back gesture leaves the game only from home")
	ui.start_game("base:enc_hours", 7)
	check(not ui.shell.visible and ui.shell_inset == [0, 0, 0, 0], "a battle has no bar and its full width")
	ui.free()
	completed = true

func test_play_carries_on():
	var ui = make_ui(2202)
	ui.saves.delete_run(ui.PROFILE)
	ui.menus.show_menu()
	ui.shell.buttons["play"].pressed.emit()
	check(ui.shell.here == "play" and ui.run == null, "PLAY opens the world map")
	ui.start_adventure("base:adv_ashen_road", "base:starter_orla", 316)
	ui.menus.show_quests()
	ui.shell.buttons["play"].pressed.emit()
	check(ui.run != null and ui.screen == "adventure", "and goes on with a saved run from any page")
	ui.saves.delete_run(ui.PROFILE)
	ui.free()
	completed = true

func test_create_page():
	var ui = make_ui(2203)
	ui.menus.show_create()
	for k in ["Menu_studio", "Menu_sandbox", "Menu_packs"]:
		check(_last(ui, k) is Button, "%s is a tile" % k)
	_last(ui, "Menu_packs").pressed.emit()
	check(ui.screen == "packs", "a tile opens its tool")
	ui.free()
	completed = true

func test_purse_on_every_menu_page():
	var ui = make_ui(2204)
	ui.menus.show_menu()
	check(_last(ui, "Purse") != null, "home shows your level and currencies")
	ui.menus.show_quests()
	var purse = _last(ui, "Purse")
	check(purse != null and purse.level == ui.goals.legend_level(), "so does a menu page, with the Legend level")
	ui.free()
	completed = true

func test_picture_covers_its_box():
	for box in [Vector2(1422, 800), Vector2(600, 1333)]:
		var r = HomeParts.Picture.cover(Vector2(1152, 768), box)
		check(r.position.x >= -0.01 and r.position.y >= -0.01 and r.end.x <= 1152.01 and r.end.y <= 768.01, "the cut stays inside the picture")
		check(absf(r.size.x / r.size.y - box.x / box.y) < 0.01, "and has the window's shape")
	check(UITheme.ui_font(600, 1) != null and UITheme.ui_font(600, 1) == UITheme.ui_font(600, 1), "button letters load once")
	completed = true

const Toasts = preload("res://src/ui/toasts.gd")

func test_notices_only_for_what_is_new():
	check(Toasts.news({"a": true}, ["a", "b"]) == ["b"], "only what was not there at the last look")
	var many = []
	for i in range(6):
		many.append({"kind": "quest", "title": "T", "line": str(i)})
	var cut = Toasts.trimmed(many, 3)
	check(cut.size() == 3 and cut[2]["title"] == "AND 4 MORE", "a long list ends in one line for the rest")
	var ui = make_ui(2205)
	ui.menus.show_menu()
	var t = Toasts.new(ui)
	check(t.look() == [], "the first look only learns what is there")
	ui.progression.profile["new_champions"] = ["base:champ_veyra"]
	var out = t.look()
	check(out.size() == 1 and out[0]["kind"] == "champion" and str(out[0]["line"]) == str(ui.db.champions["base:champ_veyra"]["name"]), "a new champion is told by name")
	check(t.look() == [], "once")
	t.free()
	ui.free()
	completed = true

# ---------- part 2: the menu pages ----------
func test_hub_sections_are_tabs():
	var ui = make_ui(2210)
	ui.menus.show_quests()
	var tabs = _last(ui, "HubTabs")
	check(tabs != null and tabs.find_child("SideNavList", true, false).get_child_count() >= 2, "a hub page shows its sections as tabs")
	var entries = [{"id": "a", "title": "One"}, {"id": "b", "title": "Another", "badge": 3}]
	var w = SideNav.tabs_width(entries, "a")
	check(w > SideNav.tabs_width(entries.slice(0, 1), "a") and w > 60.0, "the room they need grows with every tab (%d px)" % w)
	ui.free()
	completed = true

func test_quest_page_parts():
	check(QuestParts.stops_in(100.0) == 2 and QuestParts.stops_in(5000.0) == QuestParts.MOST_STOPS and QuestParts.stops_in(520.0) == 5, "the reward track shows as many levels as fit")
	var ui = make_ui(2211)
	ui.menus.show_quests()
	var cards = ui.screen_root.find_children("QuestCard", "", true, false) + ui.screen_root.find_children("*QuestCard*", "", true, false)
	check(not cards.is_empty(), "every quest is a card")
	check(not ui.screen_root.find_children("QuestRing", "", true, false).is_empty(), "with a ring that fills")
	ui.free()
	completed = true

func test_arrows_step_through_champions():
	var ui = make_ui(2212)
	var m = ui.menus
	var mine = m.roster_order(ui.db.champions.keys()).filter(func(c): return ui.progression.is_unlocked(c))
	check(mine.size() > 1, "a few champions are unlocked")
	m.show_champions(mine[0])
	check(_last(ui, "ChampionPicture") != null and _last(ui, "ChampionNext") != null, "the page is built round the painting")
	m.step_champion(1)
	check(m.selected_champion == mine[1], "the arrow opens the next champion")
	m.step_champion(-1)
	m.step_champion(-1)
	check(m.selected_champion == mine[-1], "and goes round from the first to the last")
	ui.free()
	completed = true

func test_a_message_notice_needs_the_screen():
	var t = Toasts.new(null)
	check(not t.say("Saved"), "outside the scene tree the page shows the words itself")
	var said = Toasts.Notice.new()
	said.setup({"kind": "message", "title": "", "line": "Not enough gold.", "icon": ""})
	var words = said.find_children("*", "Label", true, false)
	check(words.size() == 1 and words[0].get_minimum_size().y > 10.0, "a message's words have room to show")
	said.free()
	t.free()
	completed = true
