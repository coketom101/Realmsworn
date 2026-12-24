extends RefCounted
# The star map (constellation screen): stars, their details and unlocking, constellation variants, and champion
# prestige (badges, portraits, the prestige confirm). Split out of src/ui/menu_screens.gd (refactor, 2026-12-11);
# MenuScreens loads it on first use and forwards its public calls here. `host` is the MenuScreens, `ui` the running
# main.gd; MenuScreens' constants and inner classes are read as Host.<NAME>.
const ChampionMark = preload("res://src/ui/champion_mark.gd")
const Host = preload("res://src/ui/menu_screens.gd")
const CardRefs = preload("res://src/ui/card_refs.gd")
const StatIcon = preload("res://src/ui/stat_icon.gd")

var ui
var host:
	get: return ui.menus

var sky = null   # the star chart on the page now

func _moves() -> bool:
	return ui.is_inside_tree() and ui.effects_level() != "off" and not Host.UITheme.reduced_motion

func _init(screens):
	ui = screens.ui

const STAR_ASLEEP = Color(0.36, 0.4, 0.58)   # a star's picture before it is lit

func show_constellation(champ_id, back_to = null):
	if back_to != null or ui.screen != "constellation":
		host.constellation_back = back_to
	ui.screen = "constellation"
	host.selected_champion = champ_id
	var c = host.db().champions[champ_id]
	var page = host._header("%s  -  Constellation" % c["name"], true, host.constellation_back)
	var upright = host.upright_pages()   # 600 wide: the chips wrap, the star details sit under the chart
	var row = HBoxContainer.new() if not upright else HFlowContainer.new()
	row.add_theme_constant_override("separation", 10)
	if upright:
		row.add_theme_constant_override("h_separation", 8)
		row.add_theme_constant_override("v_separation", 6)
	page.add_child(row)
	var const_id = host.prog().active_constellation(champ_id)
	var pick = OptionButton.new()
	pick.name = "ConstellationVariant"
	pick.custom_minimum_size.x = 240 if ui._content_w() >= 1300 else 200   # (a 1280 window: 240 and the six named chips ran 4 px past it)
	pick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if not upright:   # a long variant name ends in "..." instead of pushing the currency chips past the edge (2.6.7 check)
		pick.fit_to_longest_item = false
		pick.clip_text = true
	else:   # a line of its own, and the six currencies side by side under it (they stood in two uneven rows)
		pick.custom_minimum_size.x = ui._content_w() * 0.8
		pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ids = host.prog().constellations_for(champ_id)
	for i in range(ids.size()):
		pick.add_item(host.db().constellations[ids[i]]["name"])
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
	var in_bar = page.find_child("Purse", true, false) != null   # the title bar already counts three of them
	for chip in [["shard", "fragments"], ["shard", "wild_fragments"], ["star", "star_crystals"], ["spark", "nova_crystals"], ["gem", "gemstones"], ["star", "stardust"]]:
		if in_bar and Host.PURSE.any(func(c): return c[0] == chip[1]):
			continue
		var amount = host.prog().currency(host.prog().currency_key(champ_id, chip[1]))
		var label = "%s %s" % [Host.CURRENCY_NAMES[chip[1]], Host.UITheme.amount(amount)]
		if Host.UITheme.phone:
			label = Host.UITheme.amount(amount)   # phones: the icon and the number (the name is the chip's hint): six chips ran off the edge
		var purse = host._stat_chip(row, chip[0], label, Host.CURRENCY_NAMES[chip[1]])
		purse.name = "Currency_" + chip[1]
		purse.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if const_id == "":
		ui._add_label(page, "This champion has no constellation yet.")
		ui.render_count += 1
		return
	var cols = HBoxContainer.new() if not upright else VBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 14 if not upright else 8)
	page.add_child(cols)
	var nodes = host.db().constellations[const_id]["nodes"]
	var states = {}
	var lit = 0
	for n in nodes:
		var open = host.prog().node_unlocked(const_id, n["id"])
		states[n["id"]] = "done" if open else ("open" if host.prog().why_cannot_unlock(const_id, n["id"]) == "" else "locked")
		if open and n.get("kind", "") == "star":
			lit = max(lit, int(n.get("star", 0)))
	var chart = Host.StarChart.new().setup(nodes, states, host.db().art_file(c["card"]), c["name"], lit)
	var ptier = host.prog().prestige_tier(champ_id)
	if ptier > 0:   # prestige: each star wears the ring of the tier its power plays at
		var node_tiers = {}
		for n in nodes:
			node_tiers[n["id"]] = host.prog().node_tier(champ_id, const_id, n["id"])
		chart.set_prestige(node_tiers, ptier)
	chart.set_mood(ChampionMark.colour(c["card"]), _moves())
	cols.add_child(chart)
	sky = chart
	# the star details: picture, words, cost and the unlock button
	var detail_panel = PanelContainer.new()
	detail_panel.name = "StarDetails"
	detail_panel.custom_minimum_size = Vector2(DETAIL_W_WIDE if big_details() and ui._content_w() >= 1500 else 330, 0) if not upright else Vector2(0, UPRIGHT_DETAIL_H)
	detail_panel.add_theme_stylebox_override("panel", Host.UITheme.glass())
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
	var chosen = str(host.star_selected.get(champ_id, ""))
	if host.prog().const_node(const_id, chosen) == null:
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
		var b = Host.NodeButton.new()
		var parts = n["name"].split(": ", true, 1)
		b.setup("star" if star else "bonus", states[n["id"]], parts[0], parts[1] if parts.size() > 1 else "", chart.STAR_R if star else chart.BONUS_R)
		b.name = "Star_" + str(n["id"])
		b.set_meta("ref_source", n)   # its power's (or bonus star's) cards and keywords beside it (ref_peek.gd)
		b.picture = star_picture(n)
		b.asleep = STAR_ASLEEP
		b.selected = n["id"] == chosen
		b.pressed.connect(_on_star.bind(champ_id, const_id, n["id"]))
		b.mouse_entered.connect(_fill_star_details.bind(box, champ_id, const_id, n, false))
		b.mouse_exited.connect(func():
			if is_instance_valid(box):
				_fill_star_details(box, champ_id, const_id, _const_node_or_empty(const_id, host.star_selected.get(champ_id, chosen)), true))
		chart.add_star(n["id"], b)
	host.star_selected[champ_id] = chosen
	chart._place()
	_fill_star_details(box, champ_id, const_id, _const_node_or_empty(const_id, chosen), true)
	ui.render_count += 1

func _const_node_or_empty(const_id, node_id):
	var n = host.prog().const_node(const_id, node_id)
	return n if n != null else {}

# The details panel for one star: its picture, name, words, cost, state, and (for the chosen one) the unlock button.
func _fill_star_details(box, champ_id, const_id, n, chosen):
	for k in box.get_children():
		box.remove_child(k)
		k.queue_free()
	Host.UITheme.caption(ui._add_label(box, "STAR DETAILS" if chosen else "LOOKING AT", 13))
	if n.is_empty():
		ui._add_label(box, "Choose a star to see what it does.", 14, Host.UITheme.DIM)
		return
	if big_details():
		_big_star_details(box, const_id, n, chosen)
		_star_state(box, const_id, n)   # (by the title: what it costs, or LIT)
	else:
		_star_head(box, n)
		_star_state(box, const_id, n)   # phones too (pass 64): the price as chips, LIT once bought
	var scroll = ScrollContainer.new()
	scroll.name = "StarText"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var words = _star_text(const_id, n, false, true).trim_prefix(str(n["name"])).strip_edges()
	var text = ui._add_label(scroll, words, 15 if big_details() else 14)
	text.name = "StarWords"
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if big_details():
		_star_cards(box, n)
		if ui.size.y >= LADDER_MIN_H or not ui.is_inside_tree():
			_star_ladder(box, const_id, n)
	_star_action(box, champ_id, const_id, n, chosen)

# PC (UI pass 41): the star details as a side panel of their own, the star's picture big and centred, its place
# ("1 STAR") over its name, and the cards it makes as small cards under the words (the panel was mostly empty).
const DETAIL_W_WIDE = 380
const UPRIGHT_DETAIL_H = 390   # upright: under the chart; 330 squeezed a locked star's words to one line and a half (UX round 1)
const BIG_PICTURE = 168.0
# A short PC window (under LADDER_MIN_H, the 800 layout of 1280x800 and 1920x1080): a smaller picture for a star you
# can't unlock yet, so its wrapped price chips, its reason and the Unlock button still fit (2.6.7 check: the page ran
# 10 px below the window and the words were cut to two lines).
const SHORT_PICTURE = 120.0
const STAR_CARD = Vector2(84, 118)

func big_details() -> bool:
	return not Host.UITheme.phone_pages

func _big_star_details(box, const_id, n, chosen):
	var pic = star_picture(n, 224)
	if pic != null:
		var mid = CenterContainer.new()
		box.add_child(mid)
		var tr = TextureRect.new()
		tr.name = "StarPicture"
		tr.texture = pic
		var px = BIG_PICTURE
		if chosen and ui.size.y < LADDER_MIN_H and not host.prog().node_unlocked(const_id, n["id"]) \
				and host.prog().why_cannot_unlock(const_id, n["id"]) != "":
			px = SHORT_PICTURE   # (the reason line and the wrapped price need the room)
		tr.custom_minimum_size = Vector2(px, px)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		mid.add_child(tr)
	var parts = str(n["name"]).split(": ", true, 1)
	if parts.size() > 1:
		var place = ui._add_label(box, parts[0].to_upper(), 12)
		Host.UITheme.heading(place, 12, Host.UITheme.GOLD, 3, 700)
		place.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var title = ui._add_label(box, parts[-1], 20)
	title.name = "StarTitle"
	Host.UITheme.heading(title, 20, Host.UITheme.GOLD_BRIGHT, 1, 700)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var rule = ColorRect.new()
	rule.color = Color(Host.UITheme.GOLD, 0.35)
	rule.custom_minimum_size = Vector2(0, 1)
	box.add_child(rule)

# The cards a star makes, summons or names (CardRefs), as small cards to click open.
func _star_cards(box, n):
	var ids = CardRefs.cards(host.db(), n).filter(func(x): return host.db().cards.has(x)).slice(0, 4)
	if ids.is_empty():
		return
	Host.UITheme.caption(ui._add_label(box, "CARDS IT BRINGS", 12))
	var flow = HFlowContainer.new()
	flow.name = "StarCards"
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	box.add_child(flow)
	for cid in ids:
		var info = ui._card_info(cid)
		var w = ui._card_widget(flow, info, "none", STAR_CARD, true, func(): ui.open_card_zoom(info), "")
		w.set_meta("zoom_card", cid)
		w.tooltip_text = Host.CardView.card_info(host.db(), cid)

# PC (UI pass 63): the price as currency chips (or a LIT seal once bought) instead of a "Cost:" line in the words,
# and on tall windows the champion's six stars as a short ladder under them, the one shown picked out.
const LADDER_MIN_H = 900
const CURRENCY_ICONS = {"fragments": "shard", "wild_fragments": "shard", "star_crystals": "star", "nova_crystals": "spark",
	"gemstones": "gem", "stardust": "star", "pet_treats": "heart"}

func _star_state(box, const_id, n):
	var row = HFlowContainer.new()
	row.name = "StarPrice"
	row.alignment = FlowContainer.ALIGNMENT_CENTER if big_details() else FlowContainer.ALIGNMENT_BEGIN
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 6)
	box.add_child(row)
	if host.prog().node_unlocked(const_id, n["id"]):
		row.add_child(_chip("star", "LIT", Host.UITheme.GOLD_BRIGHT, true))
		return
	var price = host.prog().node_cost(const_id, n["id"])
	if price.is_empty():
		row.add_child(_chip("star", "Free", Host.UITheme.GOLD_BRIGHT))
	for k in price:
		row.add_child(_chip(CURRENCY_ICONS.get(k, "coin"), "%d %s" % [int(price[k]), Host.CURRENCY_NAMES.get(k, k).to_lower()], Color("#e8e4f4")))

func _chip(icon, words, colour, lit = false) -> Control:
	var chip = PanelContainer.new()
	var st = Host.UITheme.box(Color(0.05, 0.07, 0.16, 0.95) if not lit else Color(0.22, 0.16, 0.04, 0.95), Color(Host.UITheme.GOLD, 0.55 if lit else 0.3), 1, 12)
	st.content_margin_left = 10
	st.content_margin_right = 12
	st.content_margin_top = 4
	st.content_margin_bottom = 4
	chip.add_theme_stylebox_override("panel", st)
	var h = HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	chip.add_child(h)
	h.add_child(StatIcon.make(icon, 16))
	var l = ui._add_label(h, words, 13, colour)
	if lit:
		Host.UITheme.heading(l, 13, colour, 3, 700)
	return chip

func _star_ladder(box, const_id, n):
	var stars = host.db().constellations[const_id]["nodes"].filter(func(x): return x.get("kind", "") == "star")
	if stars.size() < 2:
		return
	stars.sort_custom(func(a, b): return int(a.get("star", 0)) < int(b.get("star", 0)))
	Host.UITheme.caption(ui._add_label(box, "THE STARS", 12))
	var list = VBoxContainer.new()
	list.name = "StarLadder"
	list.add_theme_constant_override("separation", 3)
	box.add_child(list)
	for st in stars:
		var lit = host.prog().node_unlocked(const_id, st["id"])
		var here = st["id"] == n.get("id", "")
		var row = HBoxContainer.new()
		row.name = "StarStep_" + str(st["id"])
		row.add_theme_constant_override("separation", 8)
		list.add_child(row)
		var ic = StatIcon.make("star", 14, Host.UITheme.GOLD_BRIGHT if lit else Color("#59607c"))
		row.add_child(ic)
		var parts = str(st["name"]).split(": ", true, 1)
		var l = ui._add_label(row, "%s  %s" % [str(int(st.get("star", 0))), parts[-1]], 13,
			Host.UITheme.GOLD_BRIGHT if here else (Color("#e8e4f4") if lit else Host.UITheme.DIM))
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.clip_text = true
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if here:
			Host.UITheme.heading(l, 13, Host.UITheme.GOLD_BRIGHT, 1, 700)

func _star_head(box, n):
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
	var title = ui._add_label(head, str(n["name"]), 17, Host.UITheme.GOLD_BRIGHT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _star_action(box, champ_id, const_id, n, chosen):
	if not chosen:
		return
	var why = host.prog().why_cannot_unlock(const_id, n["id"])
	if host.prog().node_unlocked(const_id, n["id"]):
		return   # (its LIT seal shows with the price chips)
	if why != "":
		ui._add_label(box, why, 13, Host.UITheme.DIM).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var go = Host.UITheme.primary(ui._add_button(box, "Unlock", _unlock_star.bind(champ_id, const_id, n["id"])))
	go.name = "UnlockStar"
	go.custom_minimum_size = Vector2(0, 48 if Host.UITheme.touch else 40)
	go.disabled = why != ""
	go.tooltip_text = why

# The picture of a star's power (the first power it gives that has one), or null: the map and the Stars tab show it.
func star_picture(n, px = 100) -> Variant:
	for src in Host.StarEffects.picture_source(n.get("effect", {})):
		var path = Host.ArtFolder.find(src[0], src[1])
		if path != "":
			# a thumbnail (star pictures show at 100 px or less): decoded once, then read from user://art_thumbs, so a
			# constellation of 11+ stars no longer decodes every full-size picture each time it opens
			var tex = ui.CardWidget.card_texture(path, px)
			if tex != null:
				return tex
	return null

# A champion's prestige badge (its region crest in the tier colour), or null before its first prestige.
func prestige_badge(champ_id, px = 28.0) -> Variant:
	var tier = host.prog().prestige_tier(champ_id)
	if tier <= 0 or not host.db().champions.has(champ_id):
		return null
	return Host.PrestigeBadge.make(tier, str(host.db().champions[champ_id].get("region", "")), px)

# Puts a champion's prestige look on a ChampionPortrait (nothing before its first prestige).
func prestige_portrait(w, champ_id):
	# Win marks: the seal of the hardest adventure this champion has beaten (src/progression/win_marks.gd).
	w.win_best = Host.WinMarks.champion_best(host.db(), ui.profile, champ_id)
	w.win_text = Host.WinMarks.best_text(w.win_best)
	if "is_new" in w and host.prog().has_method("new_champions"):
		w.is_new = host.prog().new_champions().has(champ_id)
	if "rating" in w:   # the letter of its overall power (src/content/champion_ratings.gd)
		w.rating = str(Host.RatingParts.rating(host, champ_id).get("tier", ""))
	var tier = host.prog().prestige_tier(champ_id)
	if tier > 0:
		w.set_prestige(tier, host.prog().prestige_stars(champ_id), str(host.db().champions[champ_id].get("region", "")))

# The champion a constellation belongs to ("" when none).
func _const_champion(const_id) -> String:
	var con = host.db().constellations.get(const_id, {})
	var champ = str(con.get("champion", ""))
	if champ != "" and host.db().champions.has(champ):
		return champ
	if host.selected_champion != null and host.db().champions.has(str(host.selected_champion)):
		return str(host.selected_champion)
	return ""

# Prestige on the constellation page: a PRESTIGE button once every star and bonus star is lit (it asks first),
# and after the first prestige a disabled tier badge that tells you what is still to light.
func _prestige_button(row, champ_id):
	var tier = host.prog().prestige_tier(champ_id)
	var why = host.prog().why_cannot_prestige(champ_id)
	if tier <= 0 and why != "":
		return
	var text = "PRESTIGE" if why == "" else "%s PRESTIGE" % Host.PrestigeLook.label(tier)
	var b = ui._add_button(row, text, open_prestige_confirm.bind(champ_id))
	b.name = "PrestigeButton"
	b.custom_minimum_size = Vector2(0, 48 if Host.UITheme.touch else 42)
	var col = Host.PrestigeLook.colour(tier + 1 if why == "" else tier)
	b.add_theme_color_override("font_color", col)
	b.add_theme_color_override("font_disabled_color", col)
	b.add_theme_stylebox_override("normal", Host.UITheme.glow_box(Color(0.04, 0.05, 0.12, 0.95), col, Color(Host.PrestigeLook.glow(tier + 1 if why == "" else tier), 0.35), 2, 10, 8))
	b.disabled = why != ""
	b.tooltip_text = why if why != "" else "Start %s: your stars start again at 0 and every power you have stays on." % Host.Prestige.tier_name(tier + 1)

# Asks before a prestige: what the next tier gives and that every power stays on.
func open_prestige_confirm(champ_id):
	if host.prog().why_cannot_prestige(champ_id) != "":
		return
	var old = ui.screen_root.find_child("PrestigeConfirm", true, false)
	if old != null and old.visible:
		return
	var next = host.prog().prestige_tier(champ_id) + 1
	var col = Host.PrestigeLook.colour(next)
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
	box.add_theme_stylebox_override("panel", Host.UITheme.glow_box(Color(0.03, 0.04, 0.12, 0.98), col, Color(Host.PrestigeLook.glow(next), 0.35), 2, 12, 22))
	centre.add_child(box)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.custom_minimum_size.x = 440
	box.add_child(v)
	var h = ui._add_label(v, "%s PRESTIGE" % Host.PrestigeLook.label(next), 20)
	Host.UITheme.heading(h, 20, col, 4, 700)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var rules = host.prog().prestige_rules()
	var lines = [
		"%s starts again at 0 stars. Every power you have stays on." % host.db().champions[champ_id]["name"],
		"Light each star and bonus star again to make it %s: numbers x%s, and its powers fire %s." % [Host.Prestige.tier_name(next),
			_plain_number(Host.Prestige.pick(rules, "scale", next)), "twice" if int(Host.Prestige.pick(rules, "fires", next)) == 2 else ("three times" if int(Host.Prestige.pick(rules, "fires", next)) >= 3 else "once")],
		"Stars cost x%s. %s adventures open for this champion." % [_plain_number(Host.Prestige.pick(rules, "cost_mult", next)), Host.Prestige.tier_name(next)],
	]
	for line in lines:
		var t = ui._add_label(v, line, 14, Host.UITheme.DIM if line != lines[0] else Host.UITheme.TEXT)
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
	Host.UITheme.primary(go)
	go.custom_minimum_size = Vector2(160, 44)
	ui._click()

# 3 for 3.0, 1.5 for 1.5.
static func _plain_number(v) -> String:
	return str(int(v)) if float(v) == float(int(v)) else str(snappedf(float(v), 0.01))

func _do_prestige(champ_id):
	if not host.prog().prestige(champ_id):
		ui.message = host.prog().why_cannot_prestige(champ_id)
		ui.sfx("deny")
	else:
		ui.saves.save(ui.PROFILE, ui.profile)
		ui.sfx("star")
		ui.message = "%s reached %s prestige." % [host.db().champions[champ_id]["name"], Host.Prestige.tier_name(host.prog().prestige_tier(champ_id))]
		Host.MenuFx.prestige(ui, Host.Prestige.tier_name(host.prog().prestige_tier(champ_id)), Host.PrestigeLook.colour(host.prog().prestige_tier(champ_id)))
		host.star_selected.erase(champ_id)
	show_constellation(champ_id)

func _star_text(const_id, n, with_state = true, chips = false):
	var lines = [n["name"]]
	if str(n.get("text", "")) != "":
		lines.append(str(n["text"]))
	var champ_id = _const_champion(const_id)
	var ptier = host.prog().prestige_tier(champ_id) if champ_id != "" else 0
	var effect = n.get("effect", {})
	if ptier > 0 and str(n.get("kind", "")) in ["star", "bonus"]:
		# after a prestige the words are the tier's version; until lit again the star plays at the tier below
		effect = Host.Prestige.tier_effect(host.db(), effect, ptier)
		var now = host.prog().node_tier(champ_id, const_id, n["id"])
		if now < ptier:
			lines.append("Below: its %s version. Until you light it again at %s, it plays at %s." % [Host.Prestige.tier_name(ptier), Host.Prestige.tier_name(ptier), Host.Prestige.tier_name(now)])
		else:
			lines.append("Lit at %s." % Host.Prestige.tier_name(ptier))
	var said = Host.StarEffects.describe(host.db(), effect)
	if chips:   # the title already names it: "Power: Red Oath - Game Start: ..." reads "Game Start: ..."
		var title = str(n["name"]).split(": ", true, 1)[-1]
		said = said.map(func(line): return str(line).trim_prefix("Power: %s - " % title))
	lines.append_array(said)
	if n.has("replaces"):
		lines.append("Replaces the power of %s." % host.prog().const_node(const_id, n["replaces"])["name"])
	if chips:   # the price and LIT seal are chips under the words
		return Host.CardView.join_lines(lines, "\n\n")
	var cost = []
	var price = host.prog().node_cost(const_id, n["id"])
	for k in price:
		cost.append("%d %s" % [int(price[k]), Host.CURRENCY_NAMES.get(k, k).to_lower()])
	lines.append("Cost: " + (", ".join(PackedStringArray(cost)) if not cost.is_empty() else "free"))
	var why = host.prog().why_cannot_unlock(const_id, n["id"])
	if with_state:
		lines.append("UNLOCKED" if host.prog().node_unlocked(const_id, n["id"]) else ("Available" if why == "" else why))
	return Host.CardView.join_lines(lines, "\n\n")

# Pressing a star shows it (phones have no hover); pressing the shown star again unlocks it when it can be.
func _on_star(champ_id, const_id, node_id):
	if host.star_selected.get(champ_id, "") == node_id and host.prog().why_cannot_unlock(const_id, node_id) == "" and not host.prog().node_unlocked(const_id, node_id):
		_unlock_star(champ_id, const_id, node_id)
		return
	host.star_selected[champ_id] = node_id
	ui.message = ""
	ui.sfx("select")
	show_constellation(champ_id)

func _unlock_star(champ_id, const_id, node_id):
	var why = host.prog().why_cannot_unlock(const_id, node_id)
	ui.message = why
	if why != "":
		ui.sfx("deny")
	if why == "":
		host.prog().unlock_node(const_id, node_id)
		ui.saves.save(ui.PROFILE, ui.profile)
		if not _moves():   # (with effects on, its name crosses the sky as it bursts)
			ui.message = "Unlocked " + host.prog().const_node(const_id, node_id)["name"] + "."
		host.star_selected.erase(champ_id)   # move on to the next star you can take
	show_constellation(champ_id)
	if why == "":
		_light_up(const_id, node_id)

# The star lights on the page that now shows it lit: its light gathers, then it bursts with its name over the sky.
func _light_up(const_id, node_id):
	var chart = sky if is_instance_valid(sky) else null
	var n = host.prog().const_node(const_id, node_id)
	var star = int(n.get("star", 0)) if str(n.get("kind", "")) == "star" else 0
	var last = star > 0 and chart != null and chart.lit_stars >= chart.star_max
	if chart == null or not chart.live:
		ui.sfx("star")
		Host.MenuFx.star_unlocked(ui, node_id)
		return
	await ui.get_tree().process_frame   # (the page lays itself out first)
	if not is_instance_valid(chart) or not chart.is_inside_tree():
		return
	ui.sfx("select")
	chart.ignite(node_id, func():
		ui.sfx("fanfare" if last else "star")
		var at = chart.get_global_transform() * chart.orb_point(node_id)
		Host.MenuFx.star_burst(ui, at, n, star, last, chart.tone, chart.get_global_rect()))

func _on_variant(index, champ_id, pick):
	host.prog().set_active_constellation(champ_id, pick.get_item_metadata(index))
	ui.saves.save(ui.PROFILE, ui.profile)
	show_constellation(champ_id)
