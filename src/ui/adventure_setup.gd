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
const Prestige = preload("res://src/progression/prestige.gd")
const UITheme = preload("res://src/ui/ui_theme.gd")
const Journeys = preload("res://src/progression/journeys.gd")
const StatIcon = preload("res://src/ui/stat_icon.gd")
const LazyList = preload("res://src/ui/lazy_list.gd")
const ChampionPortrait = preload("res://src/ui/champion_portrait.gd")

const TABS = [["relics", "Relics"], ["stars", "Stars"], ["marks", "Mark"], ["deck", "Deck"], ["gameplan", "Gameplan"]]
const AdventurePicker = preload("res://src/ui/adventure_picker.gd")
const LocalScreen = preload("res://src/ui/local_screen.gd")
const DeckBanner = preload("res://src/ui/deck_banner.gd")

var menus
var ui
# What the run will be: {adventure, mode, champion, second, curses, journey (leg index or -1), from ("champions" or
# "journeys" or "champion_page": where Back goes)}. JSON-safe, kept while the player moves between this page and the constellation.
var plan = {}
var tab = "relics"
var body_scroll = null   # the tab body's scroll list (tests read it)
var picker = null        # AdventurePicker (the paged adventure choice)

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

# Champion first: the page opens on the champion's relics with its next open Journey leg chosen, if it has one
# (otherwise nothing is chosen yet); CHOOSE ADVENTURE shows every choice in pictures. `from` is where Back goes: "journeys" (the BY CHAMPION list) or
# "champion_page" (the Champions section).
func open_champion(champ, from = "journeys"):
	var next = next_leg(champ)
	plan = {"adventure": str(next.get("adventure", "")), "mode": "", "champion": champ, "second": "",
		"curses": menus.chosen_curses.duplicate(), "journey": int(next.get("index", -1)), "from": from}
	tab = "relics"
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
	var keep = body_scroll.scroll_vertical if ui.screen == "adventure_setup" and is_instance_valid(body_scroll) else 0
	ui.screen = "adventure_setup"
	menus.selected_champion = id
	var page = menus._header(title() + "  -  Get ready", true, back)
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# astralab's Play local layout (Realmsworn 2.0): a centred column with two panels side by side (the champion
	# and the adventure on the left, its relics/stars/Mark on the right) and the START bar under them.
	var col = menus.centred_column(page, 1240.0)
	col.custom_minimum_size.x = clamp(ui._content_w() - 20.0, 600.0, 1240.0)   # as wide as Play local's column
	col.add_theme_constant_override("separation", 12)
	var cols = HBoxContainer.new()
	cols.name = "SetupColumns"
	cols.add_theme_constant_override("separation", 14)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(cols)
	_champion_column(cols, id)
	var right_panel = PanelContainer.new()
	right_panel.name = "SetupLoadout"
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(right_panel)
	var right = VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	right_panel.add_child(right)
	var tabs = HFlowContainer.new()
	tabs.name = "SetupTabs"
	tabs.add_theme_constant_override("h_separation", 4)
	right.add_child(tabs)
	for t in tabs_for():
		var b = UITheme.tab(ui._add_button(tabs, t[1], set_tab.bind(t[0])), tab == t[0])
		b.name = "SetupTab_" + t[0]
		b.custom_minimum_size = Vector2(120, 38)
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
		"stars":
			_stars_tab(body, id)
		"marks":
			menus._marks_tab(body, id)
		"gameplan":
			menus._gameplan_tab(body, id)
		"deck":
			menus.starting_deck_view(body, id, Vector2(108, 150))
		_:
			menus._relic_tab(body, id)
	_footer(col)
	menus._restore_scroll(scroll, keep)
	ui.render_count += 1

# A mode builds its own map, so a mode's setup has no Adventure tab.
func tabs_for() -> Array:
	if plan.get("mode", "") != "":
		return TABS.filter(func(t): return t[0] != "adventure")
	return TABS

func set_tab(t):
	if t == "adventure":
		open_picker()
		return
	if t != tab:
		menus.relic_pick_slot = -1
		if is_instance_valid(body_scroll):
			body_scroll.scroll_vertical = 0
	tab = t
	show()

func back():
	if plan.get("from", "") == "journeys":
		show_champion_first()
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
	banner.pressed.connect(func(): ui.open_card_zoom(ui._card_info(c["card"])))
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
	var change = ui._add_button(v, "Change champion", back)
	change.name = "SetupChangeChampion"
	# the adventure half
	var where = _adventure_line()
	_panel_head(v, "ADVENTURE", "Ready" if where["ready"] else "Choose one", where["ready"])
	var adv_banner = _banner(v, [where["picture"]] if where["picture"] != "" else [], [], where["title"], where["sub"])
	adv_banner.name = "SetupAdventureBanner"
	if plan.get("mode", "") == "":
		adv_banner.pressed.connect(open_picker)
		adv_banner.tooltip_text = "Every Journey leg and adventure in pictures"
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
	bar.add_child(row)
	var line = ui._add_label(row, summary(), 13, UITheme.TEXT)
	line.name = "SetupSummary"
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.max_lines_visible = 2
	if ui.screen == "adventure_setup" and plan.get("mode", "") == "":
		# champion first, the picture choice is the next step until it has been seen once
		var has = db().adventures.has(plan.get("adventure", "")) and (plan.get("from", "") == "champions" or plan.get("seen_choice", false))
		var pick = ui._add_button(row, "CHANGE ADVENTURE" if has else "CHOOSE ADVENTURE", open_picker)
		pick.name = "ChooseAdventure"
		pick.custom_minimum_size = Vector2(220, 50)
		pick.tooltip_text = "Every Journey leg and adventure in pictures"
		if not has:
			UITheme.primary(pick)
	_prestige_dial(row)
	var why = why_not_embark()
	var go = UITheme.primary(ui._add_button(row, "EMBARK", embark))
	go.name = "Embark"
	go.custom_minimum_size = Vector2(220, 50)
	go.disabled = why != ""
	go.tooltip_text = why if why != "" else "Set out with these relics and stars"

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
	var second = str(plan.get("second", ""))
	var curses = plan.get("curses", []).duplicate()
	var tier = prestige_choice()
	if plan.get("mode", "") != "":
		ui.start_mode(plan["mode"], id, -1, second, curses)
	elif int(plan.get("journey", -1)) >= 0:
		ui.start_journey(id, int(plan["journey"]), -1, second, curses, tier)
	else:
		ui.start_adventure(plan["adventure"], id, -1, second, curses, tier)

# ---------- Stars: the constellation variant and every star as a row (phones have no hover) ----------
func _stars_tab(body, id):
	var ids = prog().constellations_for(id)
	var cur = prog().active_constellation(id)
	if ids.is_empty() or cur == "":
		ui._add_label(body, "This champion has no constellation yet.", 13, UITheme.DIM)
		return
	if ids.size() > 1:
		UITheme.caption(ui._add_label(body, "CONSTELLATION VARIANT", 12))
		var vrow = HFlowContainer.new()
		vrow.name = "Variants"
		vrow.add_theme_constant_override("h_separation", 8)
		vrow.add_theme_constant_override("v_separation", 6)
		body.add_child(vrow)
		for cid in ids:
			var b = UITheme.tab(ui._add_button(vrow, str(db().constellations[cid]["name"]), set_variant.bind(cid)), cid == cur)
			b.name = "Variant_" + cid.replace(":", "_")
			b.custom_minimum_size.y = 38
	var head = HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	body.add_child(head)
	UITheme.heading(ui._add_label(head, str(db().constellations[cur]["name"]).to_upper(), 15), 15, UITheme.GOLD_BRIGHT, 1, 700).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var map = ui._add_button(head, "Open star map", open_constellation)
	map.name = "OpenStarMap"
	ui._add_label(body, menus._currency_line(id), 12, UITheme.DIM).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var nodes = db().constellations[cur]["nodes"].duplicate()
	# main stars first (1 to 6), then the bonus stars
	nodes.sort_custom(func(a, b): return [0 if a["kind"] == "star" else 1, int(a.get("star", 9)), str(a["id"])] < [0 if b["kind"] == "star" else 1, int(b.get("star", 9)), str(b["id"])])
	for n in nodes:
		_star_row(body, id, cur, n)

func _star_row(body, id, const_id, n):
	var open = prog().node_unlocked(const_id, n["id"])
	var why = prog().why_cannot_unlock(const_id, n["id"])
	var row = HBoxContainer.new()
	row.name = "Star_" + str(n["id"])
	row.add_theme_constant_override("separation", 12)
	body.add_child(row)
	var pic = menus.star_picture(n)
	var icon
	if pic != null:
		# the star power's own picture (a drawn star when it has none), dimmed until the star is unlocked
		icon = TextureRect.new()
		icon.name = "StarPicture"
		icon.texture = pic
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(56, 56)
		icon.modulate = Color.WHITE if open else (Color(0.85, 0.85, 0.9) if why == "" else Color(0.45, 0.45, 0.5))
	else:
		icon = StatIcon.make("star", 26, UITheme.GOLD if open else (UITheme.TEXT if why == "" else UITheme.FAINT))
	icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(icon)
	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	UITheme.heading(ui._add_label(col, str(n["name"]), 14), 14, UITheme.GOLD if open else (UITheme.TEXT if why == "" else UITheme.DIM), 1, 700)
	var parts = str(menus._star_text(const_id, n)).split("\n\n")
	var text = "\n".join(PackedStringArray(Array(parts).slice(1)))
	var l = ui._add_label(col, text, 12, UITheme.TEXT if open or why == "" else UITheme.FAINT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not open and why == "":
		var b = UITheme.primary(ui._add_button(row, "Unlock", unlock_star.bind(const_id, n["id"])))
		b.name = "Unlock_" + str(n["id"])
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.custom_minimum_size = Vector2(110, 40)

func set_variant(const_id):
	prog().set_active_constellation(champion(), const_id)
	ui.saves.save(ui.PROFILE, ui.profile)
	show()

func unlock_star(const_id, node_id):
	var why = prog().why_cannot_unlock(const_id, node_id)
	ui.message = why
	if why != "":
		ui.sfx("deny")
	if why == "":
		prog().unlock_node(const_id, node_id)
		ui.saves.save(ui.PROFILE, ui.profile)
		ui.sfx("star")
		ui.message = "Unlocked " + prog().const_node(const_id, node_id)["name"] + "."
	show()

# The full star map; its Back comes here.
func open_constellation():
	menus.show_constellation(champion(), show)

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

# ---------- champion first: the BY CHAMPION tab of the adventure list (where Play goes) ----------
func show_champion_first():
	ui.screen = "journey_champions"
	var page = menus._header("Choose an adventure")
	ui.message = ""
	menus._adventure_tabs(page, "journeys")
	UITheme.caption(ui._add_label(page, "CHOOSE A CHAMPION, THEN ITS JOURNEY OR ANY ADVENTURE", 13))
	var all = db().champions.keys()
	# champions you can play first, then by name
	all.sort_custom(func(a, b): return [0 if prog().is_unlocked(a) else 1, str(db().champions[a]["name"])] < [0 if prog().is_unlocked(b) else 1, str(db().champions[b]["name"])])
	var flow = HFlowContainer.new()
	flow.name = "JourneyChampions"
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", 16)
	flow.add_theme_constant_override("v_separation", 12)
	var count = menus._champion_filter_bar(page, all, _fill_journey_champions.bind(flow, all))
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	scroll.add_child(flow)
	journey_count = count
	_fill_journey_champions(flow, all)
	ui.render_count += 1

var journey_count = null
var journey_flow = null   # tests read it

func _fill_journey_champions(flow, all):
	if not is_instance_valid(flow):
		return
	journey_flow = flow
	for k in flow.get_children():
		flow.remove_child(k)
		k.queue_free()
	var ids = menus.shown_champions(all)
	if journey_count != null:
		menus._count_line(journey_count, ids.size(), all.size())
	for champ in ids:
		LazyList.slot(flow, Vector2(132, 184 + 40), _journey_champion_card.bind(champ))
	if ids.is_empty():
		ui._add_label(flow, "No champion matches. Clear the search or filters.", 13, UITheme.DIM)

func _journey_champion_card(slot, champ):
	var why = prog().why_locked(champ)
	var c = db().champions[champ]
	var holder = VBoxContainer.new()
	holder.add_theme_constant_override("separation", 2)
	slot.add_child(holder)
	# the same portrait as the adventure champion choice; the full card opens with the card view
	var w = ChampionPortrait.new().setup(c["name"], db().art_file(c["card"]), prog().level(champ), prog().stars(champ), why != "").with_region(str(c.get("region", "")))
	var w = ChampionPortrait.new().setup(c["name"], db().art_file(c["card"]), prog().level(champ), prog().stars(champ), why != "")
	menus.prestige_portrait(w, champ)
	w.name = "JourneyPick_" + champ.replace(":", "_")
	w.set_meta("zoom_card", c["card"])
	w.pressed.connect(open_champion.bind(champ, "journeys"))
	holder.add_child(w)
	var legs = Journeys.new(db(), prog()).legs(champ)
	var done = legs.filter(func(l): return l["done"]).size()
	w.tooltip_text = (why if why != "" else "Set out with %s: its Journey or any adventure" % c["name"])
	var line = "LOCKED" if why != "" else ("JOURNEY DONE" if done >= legs.size() and not legs.is_empty() else "LEGS %d / %d" % [done, legs.size()])
	var lv = ui._add_label(holder, line, 11)
	UITheme.heading(lv, 11, UITheme.GOLD_DIM if why == "" else UITheme.FAINT, 2, 700)
	lv.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var nl = ui._add_label(holder, ("Next: " + next_leg(champ).get("name", "")) if why == "" and not next_leg(champ).is_empty() else "", 10, UITheme.DIM)
	nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nl.custom_minimum_size.x = 132
	nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nl.max_lines_visible = 2
