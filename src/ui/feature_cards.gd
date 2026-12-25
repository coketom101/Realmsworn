extends RefCounted
# A short explanation the first time a newer feature is in front of you (2026-12-23): a picture, its name, two
# sentences and GOT IT. The features and their words are assets/intro/features.json (src/progression/intro_features.gd).
#  - Once per feature and profile (profile["intro"]["met"], noted when the card is closed), also for old saves: they
#    have every feature, but nobody told them about it. At most one card per visit to a page.
#  - On the map a card is about something on the next two stops, nearest first (ahead()); what isn't at a stop
#    (Ultimates, Deck Bonds, the season...) waits until PACE stops after the last card.
#  - Setting "feature_cards" (NO MORE TIPS on the card turns it off); the Field Guide keeps every card
#    (src/ui/feature_guide.gd). Only the real game, or a test or tool that sets main.feature_cards_live, shows them,
#    never in the guided adventure or a page tour.
# main.show_run asks after each page of a run, the pages of a feature ask for themselves (main.feature_look).
const UITheme = preload("res://src/ui/ui_theme.gd")
const StatIcon = preload("res://src/ui/stat_icon.gd")
const StoryPanel = preload("res://src/ui/story_panel.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const IntroFeatures = preload("res://src/progression/intro_features.gd")
const RunStory = preload("res://src/progression/run_story.gd")
const DayNight = preload("res://src/adventure/day_night.gd")
const RoadRival = preload("res://src/adventure/road_rival.gd")
const MapHunter = preload("res://src/adventure/map_hunter.gd")
const Gilded = preload("res://src/adventure/gilded.gd")
const Recruits = preload("res://src/adventure/recruits.gd")
const RiskIt = preload("res://src/adventure/risk_it.gd")
const CampFusion = preload("res://src/adventure/camp_fusion.gd")
const DeckBonds = preload("res://src/content/deck_bonds.gd")
const Bounties = preload("res://src/progression/bounties.gd")
const Giants = preload("res://src/adventure/giants.gd")
const Plans = preload("res://src/adventure/plans.gd")
const Tides = preload("res://src/adventure/tides.gd")
const BossChoice = preload("res://src/adventure/boss_choice.gd")
const Goals = preload("res://src/adventure/personal_goals.gd")
const Oaths = preload("res://src/adventure/oaths.gd")

const NODE = "FeatureCard"
const WAIT = 0.8          # the page has slid in and been seen
const PACE = 2            # stops between a card and one about something that can wait
const AWAY = -1           # not here
# What each page of a run may explain; every other page explains the feature it is named after.
const PAGES = {
	"map": ["heroics", "team_ults", "plans", "last_stand", "tide", "day_night", "trials", "personal_goals", "grudges", "bonds", "portents", "bounties", "giants", "gilded", "echoes", "missions", "boss_choice", "rival", "ground", "monsters", "hunter", "seasons"],
	"healer": ["fusion"],
	"reward": ["oaths", "recruits", "risk", "gilded"],
}

var ui

func _init(main_ui):
	ui = main_ui

# ---------- when ----------
func look(page):
	var id = pick(page)
	if id == "":
		return
	if not ui.is_inside_tree():
		open(id)
		return
	var root = weakref(ui.screen_root)   # the page may be gone by then, and a lambda must not hold a freed control
	var at = ui.screen
	ui.get_tree().create_timer(WAIT).timeout.connect(func():
		if root.get_ref() != null and ui.screen_root == root.get_ref() and ui.screen == at and not busy() and pick(page) == id:
			open(id))

# Something else is open over the page: the card waits for the next visit.
func busy() -> bool:
	if ui.page_tour != null and ui.page_tour.active:
		return true
	if ui.screen == "adventure" and ui.adventure_ui != null and is_instance_valid(ui.adventure_ui.stop_preview):
		return true
	return ui.screen_root.find_children("*", "ColorRect", true, false).any(func(c): return c.has_meta("modal") and c.visible)

# The feature to explain on this page now ("" for none).
func pick(page) -> String:
	if ui.profile == null or (PAGES.has(page) and (ui.run == null or ui.run.state.has("guided"))):   # (null: the run was left)
		return ""
	var met = IntroFeatures.met(ui.profile)
	var stops = ahead(ui.run) if page == "map" else {}
	var best = ""
	var near = 99
	for id in IntroFeatures.ids():   # their own order breaks ties
		if met.has(id) or not PAGES.get(page, [page]).has(id):
			continue
		var d = distance(page, id, stops)
		if d == AWAY or (page == "map" and d == 0 and not _rested()):
			continue
		if d < near:
			near = d
			best = id
	return best

func _rested() -> bool:
	var s = ui.run.state
	return not s.has("card_at") or s.get("completed", []).size() - int(s["card_at"]) >= PACE

# {stop id: steps} of the stops within two steps of you.
static func ahead(run) -> Dictionary:
	var out = {}
	for id in run.available_nodes():
		out[id] = 1
	for id in out.keys():
		for to in run.node(id).get("next", []):
			var n = run.node(to)
			if n != null and not run.is_hidden(n) and not out.has(to):
				out[to] = 2
	return out

# How near the feature is on this page: 0 = here and now, 1 or 2 stops ahead, AWAY = nowhere in sight.
func distance(page, id, stops := {}) -> int:
	var run = ui.run
	if not PAGES.has(page):
		return 0 if ui.feature_open(id) else AWAY
	if run == null:
		return AWAY
	match id:
		"heroics": return 0 if ui.heroics_on() else AWAY
		"team_ults": return 0 if ui.team_on() and not run.my_team().is_empty() else AWAY   # (a second champion has joined)
		"plans": return _nearest(stops, func(n): return not Plans.for_stop(run, n).is_empty()) if ui.plans_on() else AWAY
		"last_stand": return _nearest(stops, func(n): return ["elite", "boss"].has(str(n.get("type", "")))) if ui.last_stand_on() and run.can_last_stand() else AWAY
		"tide": return _nearest(stops, func(n): return ["encounter", "elite", "boss"].has(str(n.get("type", ""))) and Tides.fits(run, n)) if ui.tide_on() else AWAY
		"day_night": return 0 if DayNight.now(run) or (DayNight.on(run.state) and DayNight.stops_left(run) in [1, 2]) else AWAY
		"trials": return _nearest(stops, func(n): return run.trial_for(n) != "")
		"personal_goals": return 0 if Goals.active(run.state) else AWAY
		"grudges": return _nearest(stops, func(n): return n.has("grudge"))
		"echoes": return _nearest(stops, func(n): return n.has("echo"))
		"bonds": return 0 if ui.bonds_on() and not DeckBonds.bonus_powers(run.db, run.state["deck"]).is_empty() else AWAY
		"portents": return _nearest(stops, func(n): return run.portent_for(n) != "")
		"bounties": return _nearest(stops, func(n): return Bounties.tracks_at(run.state, n["id"]) != "")
		"giants": return _nearest(stops, func(n): return not Giants.of_enemy(n.get("enemy", {})).is_empty())
		"missions": return _nearest(stops, func(n): return not run.mission_for(n).is_empty())
		"ground": return _nearest(stops, func(n): return run.battlefield_for(n) != "")
		"monsters": return _nearest(stops, func(n): return run.monster_for(n) != "")
		"boss_choice": return _nearest(stops, func(n): return BossChoice.open_at(run, n["id"]))
		"rival": return 0 if RoadRival.active(run.state) else AWAY
		"hunter": return 0 if MapHunter.active(run.state) else AWAY
		"seasons": return 0 if not run.state.get("season", {}).is_empty() else AWAY
		"fusion": return 0 if CampFusion.can(run) else AWAY
		"oaths": return 0 if str(run.state.get("offer", {}).get("pool", "")) == Oaths.POOL else AWAY
		"recruits": return 0 if not Recruits.offered(run).is_empty() else AWAY
		"risk": return 0 if RiskIt.can(run) else AWAY
		"gilded":
			if page == "reward":
				return 0 if not run.state.get("offer", {}).get("gilded", {}).is_empty() else AWAY
			return _nearest(stops, func(n): return Gilded.is_golden(run, n))
	return AWAY

func _nearest(stops, holds: Callable) -> int:
	var best = AWAY
	for id in stops:
		if (best == AWAY or stops[id] < best) and holds.call(ui.run.node(id)):
			best = stops[id]
	return best

# ---------- the card ----------
# `reading` = opened from the Field Guide: nothing to turn off, and no page waits behind it.
func open(id, reading := false) -> Variant:
	var f = IntroFeatures.entry(id)
	if f.is_empty():
		return null
	var tint = Color(str(f["tint"]))
	var pic = Banner.new()
	pic.name = "FeaturePicture"
	pic.art_file = picture(f)
	pic.title = str(f["name"])
	pic.tint = tint
	pic.icon = str(f["icon"])
	pic.over = "" if reading else "NEW"
	var panel = StoryPanel.open(ui, NODE, tint, pic)
	for i in range(f["how"].size()):
		StoryPanel.line(ui, panel["body"], str(f["how"][i]), 16, Color("#eceaf6") if i == 0 else UITheme.TEXT).name = "FeatureText%d" % i
	if not reading:
		StoryPanel.line(ui, panel["body"], "Read it again any time in Settings > Guide.", 12, UITheme.FAINT)
	var close = func():
		_met(id)
		panel["close"].call()
	if not reading:
		var off = ui._add_button(panel["row"], "NO MORE TIPS", func():
			close.call()
			ui.profile["settings"]["feature_cards"] = false
			ui.save_profile()
			if ui.toasts != null:
				ui.toasts.say("No more tips. The Guide in Settings explains every feature."))
		off.name = "FeatureOff"
		off.custom_minimum_size = Vector2(170, 52 if UITheme.touch else 44)
	var go = UITheme.primary(ui._add_button(panel["row"], "CLOSE" if reading else "GOT IT", close))
	go.name = "FeatureGotIt"
	go.set_meta("back", true)
	go.custom_minimum_size = Vector2(190, 52 if UITheme.touch else 44)
	ui.sfx("rise")
	return panel["shade"]

func _met(id):
	IntroFeatures.meet(ui.profile, id)
	if ui.run != null and ui.screen == "adventure":
		ui.run.state["card_at"] = ui.run.state.get("completed", []).size()
	ui.saves.save(ui.PROFILE, ui.profile)

func picture(f) -> String:
	var pic = str(f.get("pic", ""))
	if pic == "champion":   # the one you play, else the one you played last
		var champ = str(ui.run.state.get("champion_id", "")) if ui.run != null else str(ui.menus.selected_champion) if ui.menus != null else ""
		pic = "card:" + str(ui.db.champions[champ]["card"]) if ui.db.champions.has(champ) else "card:base:veyra"
	return RunStory.picture(ui.db, pic)

# Shared by the drawn parts here and in feature_guide.gd.
class Kit:
	# The picture filling `box`, cut around its subject (a tall card picture keeps its face).
	static func cover(on: CanvasItem, tex, path, box: Rect2, tone: Color):
		if tex == null or tex.get_height() <= 0 or box.size.y <= 0.0:
			return
		var ts = Vector2(tex.get_size())
		var part = box.size / max(box.size.x / ts.x, box.size.y / ts.y)
		var room = ts - part
		on.draw_texture_rect_region(tex, box, Rect2(Vector2(room.x * 0.5, room.y * CardWidget.art_focus(path, tex, box.size.x / box.size.y)), part), tone)

# The painting with the feature's name across its foot.
class Banner extends Control:
	var art_file = ""
	var title = ""
	var over = ""
	var icon = "star"
	var tint = Color.WHITE
	func _init():
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _ready():
		var mark = StatIcon.make(icon, 26, tint)
		mark.name = "FeatureIcon"
		mark.size_flags_vertical = 0
		add_child(mark)
		resized.connect(_place)
		_place()
	func _place():
		var mark = get_node_or_null("FeatureIcon")
		if mark != null:
			mark.size = mark.custom_minimum_size
			mark.position = Vector2((size.x - _words().x) / 2.0 - 38.0, size.y - 16.0 - (_words().y + mark.size.y) / 2.0 + 4.0)
	func _font() -> Font:
		var f = UITheme.display(700, 2)
		return f if f != null else ThemeDB.fallback_font
	func _size() -> int:
		var fs = UITheme.fs(26)
		while fs > 13 and _font().get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > size.x - 110.0:
			fs -= 1
		return fs
	func _words() -> Vector2:
		return Vector2(_font().get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, _size()).x, _size())
	func _draw():
		draw_rect(Rect2(Vector2.ZERO, size), Color("#0a0f26"))
		var tex = CardWidget.texture_for(self, art_file, size.x)
		Kit.cover(self, tex, art_file, Rect2(Vector2.ZERO, size), Color.WHITE)
		var veil = Color(0.045, 0.06, 0.14)
		draw_polygon(PackedVector2Array([Vector2(0, size.y * 0.42), Vector2(size.x, size.y * 0.42), size, Vector2(0, size.y)]),
			PackedColorArray([Color(veil, 0.0), Color(veil, 0.0), Color(veil, 0.96), Color(veil, 0.96)]))
		var fs = _size()
		var y = size.y - 16.0
		draw_string_outline(_font(), Vector2(0, y), title, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, 5, Color(0, 0, 0, 0.7))
		draw_string(_font(), Vector2(0, y), title, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, tint.lightened(0.25))
		if over != "":
			draw_string(UITheme.ui_font(700, 4), Vector2(0, y - fs - 6.0), over, HORIZONTAL_ALIGNMENT_CENTER, size.x, UITheme.fs(12), tint)
