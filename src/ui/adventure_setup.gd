extends RefCounted
# Adventure setup ("ready" screen, Thomas 2026-12-06): after picking a champion for an adventure or a mode, this page
# lets the player change the champion's relics, constellation variant and stars, Mark and Journey leg before setting
# out, without going to the Champions section. It reuses the champion page's parts from menu_screens.gd (relic slots
# and picture picker, Marks, Gameplan); their buttons rebuild whichever page is showing (menus.refresh_champion).
# Champion first (Thomas, 2026-12-06: "choose the champion first, then the choice to do their journey or choose an
# adventure from the list"): the BY CHAMPION tab of the adventure list (where Play goes) and the Champions page open
# this page with no adventure yet, on its Adventure tab: the champion's Journey legs, then every adventure it can take.
# The EMBARK button sits under the page, outside every scroll list, so it stays on screen on phones.
const UITheme = preload("res://src/ui/ui_theme.gd")
const Journeys = preload("res://src/progression/journeys.gd")
const StatIcon = preload("res://src/ui/stat_icon.gd")
const LazyList = preload("res://src/ui/lazy_list.gd")
const ChampionPortrait = preload("res://src/ui/champion_portrait.gd")

const TABS = [["adventure", "Adventure"], ["relics", "Relics"], ["stars", "Stars"], ["marks", "Mark"], ["gameplan", "Gameplan"]]

var menus
var ui
# What the run will be: {adventure, mode, champion, second, curses, journey (leg index or -1), from ("champions" or
# "journeys" or "champion_page": where Back goes)}. JSON-safe, kept while the player moves between this page and the constellation.
var plan = {}
var tab = "relics"
var body_scroll = null   # the tab body's scroll list (tests read it)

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
	tab = start_tab if start_tab != "" else ("adventure" if from != "champions" else "relics")
	menus.relic_pick_slot = -1
	show()

# Champion first: the page opens on its Adventure tab with the champion's next open Journey leg chosen, if it has
# one (otherwise nothing is chosen yet). `from` is where Back goes: "journeys" (the BY CHAMPION list) or
# "champion_page" (the Champions section).
func open_champion(champ, from = "journeys"):
	var next = next_leg(champ)
	plan = {"adventure": str(next.get("adventure", "")), "mode": "", "champion": champ, "second": "",
		"curses": menus.chosen_curses.duplicate(), "journey": int(next.get("index", -1)), "from": from}
	tab = "adventure"
	menus.relic_pick_slot = -1
	show()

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
		return "Choose a Journey leg or an adventure on the Adventure tab."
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
	var cols = HBoxContainer.new()
	cols.name = "SetupColumns"
	cols.add_theme_constant_override("separation", 14)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(cols)
	_champion_column(cols, id)
	var right = VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 6)
	cols.add_child(right)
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
	var panel = PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", UITheme.glass())
	scroll.add_child(panel)
	var body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	panel.add_child(body)
	body_scroll = scroll
	menus.detail_scroll = scroll   # the relic picker scrolls itself into view in this list
	match tab:
		"stars":
			_stars_tab(body, id)
		"adventure":
			_adventure_tab(body, id)
		"marks":
			menus._marks_tab(body, id)
		"gameplan":
			menus._gameplan_tab(body, id)
		_:
			menus._relic_tab(body, id)
	_footer(page)
	menus._restore_scroll(scroll, keep)
	ui.render_count += 1

# A mode builds its own map, so a mode's setup has no Adventure tab.
func tabs_for() -> Array:
	if plan.get("mode", "") != "":
		return TABS.filter(func(t): return t[0] != "adventure")
	return TABS

func set_tab(t):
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

# The champion on the left: card, level, stars and what it brings to every adventure (its own scroll list, so a
# short phone screen never pushes the EMBARK button off).
func _champion_column(cols, id):
	var c = db().champions[id]
	var scroll = ScrollContainer.new()
	scroll.name = "SetupChampion"
	scroll.custom_minimum_size.x = 280
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cols.add_child(scroll)
	var panel = PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", UITheme.glass())
	scroll.add_child(panel)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	var hold = CenterContainer.new()
	v.add_child(hold)
	var card_box = Control.new()
	card_box.custom_minimum_size = Vector2(150, 210)
	hold.add_child(card_box)
	var w = ui._card_widget(card_box, ui._card_info(c["card"]), "none", Vector2(150, 210), false, func(): pass, "")
	w.set_meta("zoom_card", c["card"])
	var name = ui._add_label(v, str(c["name"]).to_upper(), 18)
	UITheme.heading(name, 18, UITheme.GOLD, 2, 800)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var lrow = HBoxContainer.new()
	lrow.alignment = BoxContainer.ALIGNMENT_CENTER
	lrow.add_theme_constant_override("separation", 10)
	v.add_child(lrow)
	UITheme.heading(ui._add_label(lrow, "LEVEL %d" % prog().level(id), 14), 14, Color.WHITE, 2, 800)
	lrow.add_child(menus.get_script().StarRow.make(prog().stars(id), 6))
	if plan.get("second", "") != "" and db().champions.has(plan["second"]):
		var duo = ui._add_label(v, "WITH " + str(db().champions[plan["second"]]["name"]).to_upper(), 12)
		UITheme.heading(duo, 12, UITheme.GOLD_BRIGHT, 1, 700)
		duo.name = "SetupPartner"
		duo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menus._bonus_chips(v, id, prog().start_bonuses(id))
	var relics = prog().equipped_relics(id)
	var rl = ui._add_label(v, "Relics: %d equipped" % relics.size(), 12, UITheme.DIM)
	rl.name = "SetupRelicCount"
	var change = ui._add_button(v, "Change champion", back)
	change.name = "SetupChangeChampion"

# The bottom bar: what the run will be and EMBARK.
func _footer(page):
	var bar = PanelContainer.new()
	bar.name = "SetupFooter"
	bar.add_theme_stylebox_override("panel", UITheme.title_bar())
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
	var why = why_not_embark()
	var go = UITheme.primary(ui._add_button(row, "EMBARK", embark))
	go.name = "Embark"
	go.custom_minimum_size = Vector2(220, 50)
	go.disabled = why != ""
	go.tooltip_text = why if why != "" else "Set out with these relics and stars"

func summary() -> String:
	var bits = []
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
		show()
		return
	ui.message = ""
	var id = champion()
	var second = str(plan.get("second", ""))
	var curses = plan.get("curses", []).duplicate()
	if plan.get("mode", "") != "":
		ui.start_mode(plan["mode"], id, -1, second, curses)
	elif int(plan.get("journey", -1)) >= 0:
		ui.start_journey(id, int(plan["journey"]), -1, second, curses)
	else:
		ui.start_adventure(plan["adventure"], id, -1, second, curses)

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
	if why == "":
		prog().unlock_node(const_id, node_id)
		ui.saves.save(ui.PROFILE, ui.profile)
		ui.sfx("buy")
		ui.message = "Unlocked " + prog().const_node(const_id, node_id)["name"] + "."
	show()

# The full star map; its Back comes here.
func open_constellation():
	menus.show_constellation(champion(), show)

# ---------- Adventure: the champion's Journey legs, then every adventure it can take ----------
func _adventure_tab(body, id):
	var j = Journeys.new(db(), prog())
	var t = j.template_for(id)
	body.add_child(UITheme.SectionTitle.new("Journey: " + str(t.get("name", "Journey"))))
	ui._add_label(body, str(t.get("description", "")), 12, UITheme.DIM).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ui._add_label(body, "Choose a leg to set out on it; the first clear pays the reward. Playing a leg's adventure with this champion counts by itself.", 12, UITheme.FAINT).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var chosen = int(plan.get("journey", -1))
	for leg in j.legs(id):
		var row = HBoxContainer.new()
		row.name = "SetupLeg%d" % leg["index"]
		row.add_theme_constant_override("separation", 12)
		body.add_child(row)
		var mark = ui._add_label(row, "DONE" if leg["done"] else ("%d★" % leg["stars"]), 13)
		UITheme.heading(mark, 13, UITheme.GOLD if leg["done"] else (UITheme.TEXT if leg["why"] == "" else UITheme.FAINT), 1, 800)
		mark.custom_minimum_size.x = 56
		var col = VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		var adv_name = db().adventures.get(leg["adventure"], {}).get("name", "?")
		var on = int(leg["index"]) == chosen
		UITheme.heading(ui._add_label(col, "%s  -  %s" % [leg["name"].to_upper(), adv_name], 14), 14,
			UITheme.GOLD if on else (UITheme.GOLD_BRIGHT if leg["why"] == "" else UITheme.DIM), 1, 700)
		var story = ui._add_label(col, leg["outro"] if leg["done"] else leg["intro"], 12, UITheme.TEXT if leg["why"] == "" else UITheme.FAINT)
		story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ui._add_label(col, "First clear: " + menus._journey_reward_text(leg["reward"]) + ("" if leg["why"] == "" or leg["done"] else "   (" + leg["why"] + ")"), 12, UITheme.GOLD_DIM).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if leg["done"] or leg["why"] != "":
			continue
		if on:
			var tag = ui._add_label(row, "CHOSEN", 13)
			UITheme.heading(tag, 13, UITheme.GOLD, 2, 800)
			tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var off = ui._add_button(row, "Clear", choose_leg.bind(-1))
			off.name = "ClearLeg"
			off.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		else:
			var b = UITheme.primary(ui._add_button(row, "Choose", choose_leg.bind(int(leg["index"]))))
			b.name = "ChooseLeg%d" % leg["index"]
			b.custom_minimum_size = Vector2(120, 40)
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	_adventure_list(body, id)

# Every adventure the champion may take, easiest first, as rows with a Choose button (locked ones say why).
func _adventure_list(body, id):
	body.add_child(UITheme.SectionTitle.new("Or choose an adventure"))
	for aid in menus.adventure_order():
		var adv = db().adventures[aid]
		if adv.get("generated", false) or not db().adventure_champions(adv).has(id):
			continue
		var why = prog().why_adventure_locked(aid)
		var on = plan.get("adventure", "") == aid
		var row = HBoxContainer.new()
		row.name = "SetupAdv_" + aid.replace(":", "_")
		row.add_theme_constant_override("separation", 12)
		body.add_child(row)
		var stars = menus.get_script().StarRow.make(int(adv.get("difficulty", 1)), max(3, int(adv.get("difficulty", 1))))
		stars.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(stars)
		var col = VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 0)
		row.add_child(col)
		var title = str(adv["name"]).to_upper() + ("  -  NIGHTMARE" if adv.get("nightmare", false) else "")
		UITheme.heading(ui._add_label(col, title, 14), 14, UITheme.GOLD if on else (UITheme.GOLD_BRIGHT if why == "" else UITheme.DIM), 1, 700)
		var done = int(ui.profile["adventures"]["completed"].get(aid, 0))
		var line = str(adv.get("region", ""))
		line += ("  -  " if line != "" else "") + ("completed %d time%s" % [done, "" if done == 1 else "s"] if done > 0 else "not completed yet")
		if why != "":
			line += "  -  locked: " + why
		var l = ui._add_label(col, line, 12, UITheme.DIM if why == "" else UITheme.FAINT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if why != "":
			continue
		if on:
			var tag = ui._add_label(row, "CHOSEN", 13)
			UITheme.heading(tag, 13, UITheme.GOLD, 2, 800)
			tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		else:
			var b = ui._add_button(row, "Choose", choose_adventure.bind(aid))
			b.name = "ChooseAdv_" + aid.replace(":", "_")
			b.custom_minimum_size = Vector2(120, 40)
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER

# Picks an adventure from the list; when it is the champion's next open Journey leg, the run counts as that leg.
func choose_adventure(aid):
	if not db().adventures.has(aid) or prog().why_adventure_locked(aid) != "":
		ui.message = prog().why_adventure_locked(aid) if db().adventures.has(aid) else "No such adventure."
		show()
		return
	plan["adventure"] = aid
	plan["journey"] = leg_for_adventure(champion(), aid)
	ui.message = ""
	show()

# Picks a Journey leg (its adventure becomes the run's), or -1 to play the adventure without counting as a leg.
func choose_leg(index):
	if index < 0:
		plan["journey"] = -1
		show()
		return
	var leg = Journeys.new(db(), prog()).leg(champion(), index)
	if leg.is_empty() or leg["why"] != "" or leg["done"]:
		ui.message = leg.get("why", "That leg is not open.")
		show()
		return
	plan["journey"] = index
	plan["adventure"] = leg["adventure"]
	ui.message = ""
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
	var w = ChampionPortrait.new().setup(c["name"], db().art_file(c["card"]), prog().level(champ), prog().stars(champ), why != "")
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
