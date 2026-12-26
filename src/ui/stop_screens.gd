extends RefCounted
# The adventure's stop pages: shop, healer, card removal, event and trader. Split out of
# src/ui/adventure_screens.gd (refactor, 2026-12-11); AdventureScreens loads it on first use and forwards its calls
# here. `host` is the AdventureScreens, `ui` the running main.gd; AdventureScreens' constants and inner classes are
# read as Host.<NAME>.
const DayNight = preload("res://src/adventure/day_night.gd")
const CardWidget = preload("res://src/ui/card_widget.gd")
const Host = preload("res://src/ui/adventure_screens.gd")
const CardGrid = preload("res://src/ui/card_grid.gd")
const OptionIcons = preload("res://src/ui/option_icons.gd")
const CampFusion = preload("res://src/adventure/camp_fusion.gd")
const Heist = preload("res://src/adventure/heist.gd")
const HeistUI = preload("res://src/ui/heist_ui.gd")

var ui
var fuse_page = null   # the Fuse page, made on first use
var host:
	get: return ui.adventure_ui

func _init(screens):
	ui = screens.ui

# ---------- shop ----------
const SHOP_SCENE = "base--story_reach_red_market"

func show_shop():
	var offer = host.run().state["offer"]
	var parts = host._layout("Shop", true)
	var main = parts[0]
	_shop_head(main)
	# Everything for sale and the removal list scroll together; Leave shop sits in the page's footer, outside every
	# scroll list, so it is always on screen. (0.35: every card bought added a removal chip, and a big deck's list pushed the
	# Leave button off the bottom of the screen.)
	var shelf_scroll = ScrollContainer.new()
	shelf_scroll.name = "ShopScroll"
	shelf_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shelf_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main.add_child(shelf_scroll)
	var leave_row = HBoxContainer.new()
	leave_row.name = "ShopLeaveRow"
	leave_row.alignment = BoxContainer.ALIGNMENT_END
	leave_row.add_theme_constant_override("separation", 12)
	host.page_footer().add_child(leave_row)
	HeistUI.add_bribe(host, leave_row)   # a heist: the fence calms the watch for gold
	var leave = Host.UITheme.primary(ui._add_button(leave_row, "Leave shop", _on_leave))
	leave.name = "LeaveShop"
	leave.custom_minimum_size.x = 180
	main = VBoxContainer.new()
	main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main.add_theme_constant_override("separation", 10)
	shelf_scroll.add_child(main)
	# the market's painting fills the page (UI overhaul part 3; it was a stall drawn in code), the wares stand on glass
	Host.SceneBackdrop.add(ui.screen_root, scene_file(SHOP_SCENE), ui.edge_margins, ui.effects_level() if ui.is_inside_tree() else "off", DayNight.now(host.run()))
	var counter = PanelContainer.new()
	counter.name = "ShopCounter"
	var glass = Host.UITheme.glass()
	glass.bg_color = Color(0.03, 0.04, 0.10, 0.62)   # (the market shows through)
	counter.add_theme_stylebox_override("panel", glass)
	main.add_child(counter)
	var ware_box = VBoxContainer.new()
	ware_box.add_theme_constant_override("separation", 8)
	counter.add_child(ware_box)
	# Everything for sale fits on one page (Thomas, 0.35: eight wares ran off the right edge of his phone and took
	# Leave shop with them). The wares are made as large as the room allows; when that would leave them small, the
	# run panel gives its width to the shelf (the title bar keeps the run's numbers, the removal list names the deck).
	var side_panel = parts[1].get_parent()
	var bar = shelf_scroll.get_v_scroll_bar().get_combined_minimum_size().x
	if sideways_phone_shelf():
		# a sideways phone (UI review 2026-12-11): fitting every ware into one screen's width left them at the
		# smallest size with their texts cut; they keep a readable size and the shelf slides sideways instead
		var slide = ScrollContainer.new()
		slide.name = "WareSlide"
		slide.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		slide.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
		ware_box.add_child(slide)
		var fit_h = _fit_wares(slide, offer, Vector2(100000.0, slide_room()))
		host.ware_scale = fit_h[1]
		_shop_rest(main, offer)
		return
	if Host.UITheme.upright and Host.UITheme.phone_pages:
		# upright phones (UI pass 6): the whole shop scrolls up and down, so the wares keep their full size and wrap
		# three to a row instead of shrinking four or more into one row of thumbnails
		_build_wares(ware_box, offer, 1.0, true)
		host.ware_scale = 1.0
		_shop_rest(main, offer)
		return
	var fit = _fit_wares(ware_box, offer, ware_room(true, bar))
	if fit[1] < Host.WARE_PANEL_SCALE and not host.run().state.has("guided") and not host.drawer_mode:   # the guided adventure's coach lives in that panel
		_drop_wares(fit[0])
		side_panel.visible = false
		fit = _fit_wares(ware_box, offer, ware_room(false, bar))
	host.ware_scale = fit[1]
	_shop_rest(main, offer)

# The stop's name in the display face and what can be done here (2026-12-25: a gold sentence was all the page said).
func _shop_head(main):
	var up = Host.UITheme.upright and Host.UITheme.phone_pages
	var head = VBoxContainer.new() if up else HBoxContainer.new()
	head.name = "ShopHead"
	head.add_theme_constant_override("separation", 0 if up else 18)
	main.add_child(head)
	var size = 22 if Host.UITheme.phone else 30
	var stop = host.run().current_node()
	var title = ui._add_label(head, str(stop.get("name", "Shop") if stop != null else "Shop").to_upper(), size)
	Host.UITheme.heading(title, size, Host.UITheme.GOLD_BRIGHT, 3, 700)
	var line = ui._add_label(head, "Tap a ware to buy it. You may also remove one card from your deck.", 13 if Host.UITheme.phone else 15, Host.UITheme.DIM)
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL

# The height the sliding shelf's wares have: the page less the title bar, the shop's name
# and the footer (the removal tray scrolls below, so ware_room's PC sum of the whole page does not apply).
func slide_room() -> float:
	var m = ui.edge_margins
	var page_h = ui.size.y if ui.is_inside_tree() and ui.size.y >= 400 else 600.0
	return max(200.0, page_h - m[1] - m[3] - SLIDE_PAGE_REST - (26 if ui.message != "" else 0))

const SLIDE_PAGE_REST = 222   # run bar 78, the shop's name 34, footer 76, gaps

# The sideways phone shop slides its wares sideways (see show_shop); upright phones and PC fit them to the page.
func sideways_phone_shelf() -> bool:
	return Host.UITheme.phone_pages and not Host.UITheme.upright and not host.run().state.has("guided")

# Under the wares: card removal (the tray of your deck) or a note that it was used.
func _shop_rest(main, offer):
	var removed = offer["removed"]
	if removed:
		main.add_child(Host.UITheme.SectionTitle.new("Card removal: already used here"))
	else:
		# Thomas (2026-12-06): the cards themselves, in an ember-lit tray; the one under the pointer shows REMOVE and
		# its price (SceneBackdrop.RemoveMark). Tap a card to remove one copy.
		var tray = PanelContainer.new()
		tray.name = "RemovalTray"
		tray.add_theme_stylebox_override("panel", Host.SceneBackdrop.removal_tray_style())
		main.add_child(tray)
		var tray_box = VBoxContainer.new()
		tray_box.add_theme_constant_override("separation", 8)
		tray.add_child(tray_box)
		var price = int(offer["removal_price"])
		tray_box.add_child(Host.UITheme.SectionTitle.new("Remove a card for %d gold" % price, "tap the card to remove one copy"))
		var flow = HFlowContainer.new()
		flow.name = "RemovalList"
		flow.add_theme_constant_override("h_separation", 10)
		flow.add_theme_constant_override("v_separation", 10)
		tray_box.add_child(flow)
		var shown = {}
		var deck = host.run().state["deck"]
		for i in range(deck.size()):
			if shown.has(deck[i]):
				continue
			shown[deck[i]] = true
			Host.LazyList.slot(flow, remove_card_size(), _removal_card.bind(deck[i], deck.count(deck[i]), i, host.run().why_cannot_remove(i), price))
	ui.render_count += 1

# A card of the removal tray: a quarter bigger on a PC window 1000+ tall (UI pass 30: at 1080p the tray's cards were
# thumbnails over a bare strip of page).
func remove_card_size() -> Vector2:
	var tall = not Host.UITheme.phone_pages and ui.is_inside_tree() and ui.size.y >= 1000.0
	return (Host.SceneBackdrop.REMOVE_CARD * (REMOVE_GROW if tall else 1.0)).round()

const REMOVE_GROW = 1.25

# One card of the shop's removal tray (built inside its LazyList slot).
func _removal_card(parent, id, copies, i, why, price):
	var info = ui._card_info(id)
	if copies > 1:
		info["status"] = ["x%d in deck" % copies]
	var b = ui._card_widget(parent, info, "none" if why != "" else "offer", remove_card_size(), true, _on_remove.bind(i),
		Host.CardView.card_info(host.db(), id) + ("" if why == "" else "\n\n" + why))
	b.name = "RemoveCard"
	b.set_meta("remove_card", id)   # (in the tests the cards share one parent, so only the first keeps the name)
	b.set_meta("zoom_card", id)   # right-click or hold-and-let-go shows the card full size
	b.dim = why != ""
	b.disabled = why != ""
	b.add_child(Host.SceneBackdrop.RemoveMark.new().setup(b, price))

# The room the wares have: Vector2(width, height) of the shelf, with or without the run panel beside it.
# `bar` is the width of the shelf's scroll bar, which shows (and takes that much) once the removal list is long.
func ware_room(with_panel, bar = 0.0) -> Vector2:
	var m = ui.edge_margins
	var page_h = ui.size.y if ui.is_inside_tree() and ui.size.y >= 600 else 800.0
	var w = ui._content_w() - Host.UITheme.glass().get_minimum_size().x - (host.run_panel_room() if with_panel else 0.0) - bar
	var h = page_h - m[1] - m[3] - Host.WARE_PAGE_REST - (Host.PHONE_PAGE_REST if Host.UITheme.phone else 0) - (26 if ui.message != "" else 0)
	h -= remove_card_size().y - Host.SceneBackdrop.REMOVE_CARD.y   # (a tall PC page's bigger removal cards)
	return Vector2(max(w, 200.0), max(h, 200.0))

func _drop_wares(row):
	if row != null and is_instance_valid(row):
		if row.get_parent() != null:
			row.get_parent().remove_child(row)
		row.queue_free()

# Builds the wares at the largest size (1 down to WARE_SCALE_MIN) at which one row fits `room`; if even the smallest
# is too wide, the row wraps. Returns [the row, the scale]. The row's own minimum size is the measure, so the fit
# follows whatever is for sale (cards, powers, items, upgrades with one or two versions).
func _fit_wares(parent, offer, room) -> Array:
	# PC (UI pass 7): the wares may grow past full size into a page that has the room (they sat at the top of a
	# third of empty page), and on a sideways phone's sliding shelf; upright phones stay at most full size
	var top = WARE_GROW_MAX if not Host.UITheme.phone_pages or sideways_phone_shelf() else 1.0
	return _fit_row(func(scale, wrap): return _build_wares(parent, offer, scale, wrap), room, Host.WARE_SCALE_MIN, top)

const WARE_GROW_MAX = 1.3

# The same for any row of choices: `build` is func(scale, wrap) -> the row it added (measured by its minimum size).
# `top` is the biggest scale tried (1 = full size).
func _fit_row(build: Callable, room, least_scale, top = 1.0) -> Array:
	var row = build.call(top, false)
	var full = row.get_combined_minimum_size()
	if full.x <= room.x and full.y <= room.y:
		return [row, top]
	_drop_wares(row)
	row = build.call(least_scale, false)
	var least = row.get_combined_minimum_size()
	if least.x > room.x:
		_drop_wares(row)
		return [build.call(least_scale, true), least_scale]
	# the size grows about evenly between the two measured scales: take the scale that just fits, then check it
	var s = top
	for axis in [0, 1]:
		var per = (full[axis] - least[axis]) / (top - least_scale)
		if full[axis] > room[axis] and per > 0.0:
			s = min(s, least_scale + (room[axis] - least[axis]) / per)
	s = clamp(snappedf(s - 0.005, 0.01), least_scale, top)
	while s > least_scale:
		_drop_wares(row)
		row = build.call(s, false)
		var need = row.get_combined_minimum_size()
		if need.x <= room.x and need.y <= room.y + 1.0:
			return [row, s]
		s = max(least_scale, s - 0.04)
	_drop_wares(row)
	return [build.call(least_scale, false), least_scale]

func _build_wares(parent, offer, scale, wrap):
	var row = HFlowContainer.new() if wrap else HBoxContainer.new()
	row.name = "Wares"
	row.alignment = FlowContainer.ALIGNMENT_CENTER if wrap else BoxContainer.ALIGNMENT_CENTER
	var gap = int(round(lerp(8.0, 22.0, clamp(inverse_lerp(Host.WARE_SCALE_MIN, 1.0, scale), 0.0, 1.0))))
	if wrap:
		row.add_theme_constant_override("h_separation", gap)
		row.add_theme_constant_override("v_separation", 12)
	else:
		row.add_theme_constant_override("separation", gap)
	parent.add_child(row)
	var card = (Host.WARE_CARD * scale).round()
	# why each ware suits your deck, under its price (src/ui/reward_helper.gd): two lines at most, small on small wares
	var says = offer["items"].map(func(item): return _ware_reason(item))
	var why_letters = clampi(int(round((10 if Host.UITheme.phone_pages else 12) * scale)), 9, 14)
	var short_price = scale < 0.9   # a narrow ware shows the coin and the number only
	for i in range(offer["items"].size()):
		var item = offer["items"][i]
		var why = host.run().why_cannot_buy(i)
		var price = "SOLD" if item["sold"] else (str(int(item["price"])) if short_price else "%d gold" % item["price"])
		var is_card = item["kind"] == "card"
		var col = VBoxContainer.new()
		col.name = "Ware%d" % i
		col.add_theme_constant_override("separation", 6)
		row.add_child(col)
		if item["kind"] in ["upgrade", "item"]:
			_armed_ware(col, item, i, card, why == "", price, says[i], why_letters)
			continue
		var fits = host.synergy_names(item["id"]) if is_card and (says[i].is_empty() or host.two_walk()) else ""   # (the helper's line says it; with two champions the head says whose card it is)
		var copies = host.run().card_copies(item["id"]) if is_card else 1
		var gild = str(item.get("gilded", ""))   # its first copy comes in gold (src/adventure/gilded.gd)
		_ware_head(col, ("GILDED" if gild != "" else host.pair_fit(item["id"], "SYNERGY").to_upper() if fits != "" else ("CARD" if is_card else ("SHOWPIECE" if item.get("showpiece", false) else "POWER"))) + (" x%d" % copies if copies > 1 else ""),
			gild != "" or fits != "" or item.get("showpiece", false))
		var info = ui._card_info(host.arrival(item["id"], str(item.get("unit_item", "")), gild)) if is_card else host.power_info(item["id"])
		var detail = host.helper().with_words(says[i], Host.CardView.card_info(host.db(), item["id"]) if is_card else host.power_face(item["id"]))
		if fits != "":
			detail = "Fits your synergy: %s\n\n%s" % [fits, detail]
		var bonds = host.bond_note(item["id"], copies) if is_card else ""
		if bonds != "":
			detail = "%s\n\n%s" % [bonds, detail]
		var note = host.arrival_note(item["id"], str(item.get("unit_item", "")), gild) if is_card else ""
		if note != "":
			detail = "%s\n\n%s" % [note, detail]
		var b = ui._card_widget(col, info, "offer" if why == "" else "none", card, false, _on_buy.bind(i), detail)
		host._hover(b, detail)
		if is_card and says[i].is_empty() and not item["sold"] and host.bond_tier_up(item["id"], copies):
			host._bond_badge(b, scale)
		b.dim = why != ""
		_price_tag(col, price.to_upper(), why == "", item["sold"], b)
		host.helper().add(col, says[i], card.x, 2, why_letters)
	_settle_labels(row)
	return row

# Why a ware suits your deck ({}: nothing to say, or it is sold).
func _ware_reason(item) -> Dictionary:
	if item["sold"]:
		return {}
	match item["kind"]:
		"upgrade":
			return host.helper().reason("upgrade", {"item": item["id"], "items": Host.AdventureRunScript.upgrade_versions(item), "card": item["card"]})
		"item":
			return host.helper().reason("item", {"item": item["id"], "card": item["card"]})
	return host.helper().reason(item["kind"], item["id"], str(item.get("unit_item", "")), str(item.get("gilded", "")))

# An item on a card of your deck, or an upgrade of one in its versions: the card (or both, side by side) with the
# price under it like every other ware and the item's words under that; on the sliding shelf of a sideways phone the
# words stand beside the card, which leaves the shelf its whole height for the cards.
func _armed_ware(col, item, i, card, can, price, says, why_letters):
	var upgrade = item["kind"] == "upgrade"
	var versions = Host.AdventureRunScript.upgrade_versions(item) if upgrade else [item["id"]]
	_ware_head(col, "ITEM" if not upgrade else "UPGRADE" if versions.size() < 2 else "UPGRADE: PICK ONE", false)
	var box = VBoxContainer.new()
	box.name = "UpgradeChoice" if upgrade else "ItemWare"
	box.add_theme_constant_override("separation", 6)
	col.add_child(box)
	var beside = sideways_phone_shelf()
	var cards = HBoxContainer.new()
	cards.add_theme_constant_override("separation", 8)
	box.add_child(cards)
	var words = cards
	if not beside:
		words = HBoxContainer.new()
		words.add_theme_constant_override("separation", 8)
	var first = null
	for v in range(versions.size()):
		var press = _on_buy_version.bind(v, i) if upgrade else _on_buy.bind(i)
		var b = host.armed_card(cards, versions[v], item["card"], press, card, "offer" if can else "none", says)
		if upgrade:
			b.name = "Version%d" % v
		b.dim = not can
		first = b if first == null else first
		ware_words(words, versions[v], card, beside)
	_price_tag(box, price.to_upper(), can, item["sold"], first if versions.size() == 1 else null)
	var wide = card.x * versions.size() + 8.0 * (versions.size() - 1) + (versions.size() * (BESIDE_WORDS_W + 8.0) if beside else 0.0)
	host.helper().add(box, says, wide, 1 if wide > 200.0 else 2, why_letters)
	if not beside:
		box.add_child(words)

# An item's name and words under (or beside) the card that would wear it.
func ware_words(parent, item_id, card, beside):
	var it = host.db().items[item_id]
	var w = max(BESIDE_WORDS_W if beside else card.x, 110.0)
	var box = VBoxContainer.new()
	box.name = "WareWords"
	box.add_theme_constant_override("separation", 2)
	box.custom_minimum_size.x = w
	if beside:
		box.alignment = BoxContainer.ALIGNMENT_CENTER
	parent.add_child(box)
	var title = ui._add_label(box, str(it["name"]).to_upper(), 13)
	Host.UITheme.heading(title, 13, Host.RARITY_COLORS.get(it.get("rarity", "common"), Host.UITheme.TEXT), 1, 800)
	var sub = ui._add_label(box, it["text"], 12, Host.UITheme.TEXT if beside else Host.UITheme.DIM)
	for l in [title, sub]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if beside else HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = w
	sub.max_lines_visible = 7 if beside else 4
	sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	sub.tooltip_text = it["text"]
	sub.mouse_filter = Control.MOUSE_FILTER_PASS

const BESIDE_WORDS_W = 158.0   # an item's words beside its card on the sliding shelf

# The small line over a ware: what it is (gold when it fits your synergy or is the shop's showpiece).
func _ware_head(col, text, gold):
	var head = ui._add_label(col, text, 14)
	head.name = "WareHead"
	Host.UITheme.heading(head, 14, Host.UITheme.GOLD if gold else Host.UITheme.DIM, 2, 800)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

# A wrapping label only knows its height once it has a width, and before the first layout it has none (it would
# report one word per line). Gives every wrapping label under `node` the width its column will have, so the row's
# minimum size can be measured at once. Returns the width of `node` with those labels left out.
func _settle_labels(node) -> float:
	var own = node.custom_minimum_size.x
	if node is Label and node.autowrap_mode != TextServer.AUTOWRAP_OFF:
		return own
	if not (node is Container):
		if node is Label:
			node.update_minimum_size()   # turning wrapping off (UITheme.heading) leaves the old size cached
		return max(own, node.get_combined_minimum_size().x)
	var widest = 0.0
	var total = 0.0
	var count = 0
	for c in node.get_children():
		if not (c is Control) or not c.visible:
			continue
		var w = _settle_labels(c)
		widest = max(widest, w)
		total += w
		count += 1
	var inner = widest
	if node is HBoxContainer:
		inner = total + node.get_theme_constant("separation") * max(0, count - 1)
	for c in node.get_children():
		if c is Label and c.autowrap_mode != TextServer.AUTOWRAP_OFF:
			c.size.x = max(c.custom_minimum_size.x, inner, 40.0)
			c.update_minimum_size()
	if node is PanelContainer:
		inner += node.get_theme_stylebox("panel").get_minimum_size().x
	return max(own, inner)

# The price tag under a ware, as wide as what is sold: a gold coin and the price on a cut metal plate, dull with a red
# number when you are short of gold, SOLD when it is gone. A tap on the tag of a single card buys it, like the card.
func _price_tag(parent, text, can_buy, sold, card):
	var tag = PanelContainer.new()
	tag.name = "Price"
	var st = Host.UITheme.plate(Color(0.20, 0.155, 0.075, 0.96), Color(0.085, 0.062, 0.035, 0.96), Color(Host.UITheme.GOLD, 0.55), Host.UITheme.GOLD_BRIGHT, 6) if can_buy \
		else Host.UITheme.plate(Color(0.075, 0.085, 0.14, 0.9), Color(0.035, 0.04, 0.075, 0.9), Color(1, 1, 1, 0.08), Color(1, 1, 1, 0.2), 6)
	tag.add_theme_stylebox_override("panel", st.margins(8, 3))
	parent.add_child(tag)
	var row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 7)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.add_child(row)
	if not sold:
		var coin = Host.Coin.new()
		coin.custom_minimum_size = Vector2(18, 18)
		coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(coin)
	var l = ui._add_label(row, text, 16)
	Host.UITheme.heading(l, 16, Host.UITheme.GOLD_BRIGHT if can_buy else Host.UITheme.FAINT if sold else SHORT_OF_GOLD, 1, 800)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.mouse_filter = Control.MOUSE_FILTER_PASS
	if card == null:
		return
	tag.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				tag.set_meta("press_at", e.global_position)
			elif tag.has_meta("press_at") and e.global_position.distance_to(tag.get_meta("press_at")) < 14.0 and is_instance_valid(card):
				tag.remove_meta("press_at")   # (a drag that scrolls the shelf buys nothing)
				card.pressed.emit())

const SHORT_OF_GOLD = Color("#e08a78")

func _on_buy(i):
	var why = host.run().why_cannot_buy(i)
	ui.message = why
	ui.sfx("buy" if why == "" else "deny")
	if why == "":
		var spot = _ware_rect(i)
		host.run().buy(i)
		ui.save_run()
		Host.MenuFx.bought(ui, spot, "BOUGHT")
	show_shop()

# Buys an upgrade ware's version v (Callable.bind puts the bound shop index last).
func _on_buy_version(v, i):
	var why = host.run().why_cannot_buy(i)
	ui.message = why
	ui.sfx("buy" if why == "" else "deny")
	if why == "":
		var spot = _ware_rect(i)
		host.run().buy(i, v)
		ui.save_run()
		Host.MenuFx.bought(ui, spot, "UPGRADED")
	show_shop()

# Where ware i is shown now (for the buy effect, before the shop redraws); the page middle when it can't be found.
func _ware_rect(i) -> Rect2:
	var w = ui.screen_root.find_child("Ware%d" % i, true, false) if is_instance_valid(ui.screen_root) else null
	if w is Control and w.is_inside_tree():
		return w.get_global_rect()
	return Rect2(ui.get_viewport_rect().size / 2 - Vector2(60, 80), Vector2(120, 160)) if ui.is_inside_tree() else Rect2()

func _on_remove(i):
	var why = host.run().why_cannot_remove(i)
	ui.message = why
	ui.sfx("tear" if why == "" else "deny")
	if why == "":
		host.run().remove_card(i)
		ui.save_run()
	show_shop()

func _on_leave():
	ui.message = ""
	host.run().leave()
	ui.save_run()
	ui.show_run()

# ---------- healer ----------
func show_healer():
	var parts = host._layout("Healer", true)
	var main = parts[0]
	var run = host.run()
	var amount = run.heal_amount()
	var guided = run.state.has("guided")
	var box = _scene(main, run.current_node().get("name", "Healer"),
		"Rest here to restore up to %d Nexus health." % amount if guided else "Make camp. There is time for one thing.", "equipment", scene_id(run.current_node()), true)
	# what resting does, as a meter: your Nexus now and the part the rest gives back (UI review 2026-12-11: the
	# panel held one line and one button over empty glass)
	var st = run.state
	var now_hp = int(st.get("nexus", 0))
	var top = int(st.get("max_nexus", now_hp))
	var after = min(top, now_hp + amount)
	var meter = HealMeter.new()
	meter.name = "HealMeter"
	meter.now = now_hp
	meter.after = after
	meter.top = top
	meter.custom_minimum_size = Vector2(0, 30 if Host.UITheme.phone_pages else 34)
	box.add_child(meter)
	var full = after <= now_hp
	var rest_line = "Nexus %d to %d of %d" % [now_hp, after, top] if not full else "Your Nexus is already full"
	if guided:
		var note = ui._add_label(box, rest_line, 14, Host.UITheme.DIM)
		note.name = "HealNote"
		var go = Host.UITheme.primary(ui._add_button(box, "Rest (heal %d)" % amount if not full else "Rest and move on", _on_heal))
		go.name = "HealButton"
		go.custom_minimum_size = Vector2(260, 52 if Host.UITheme.phone_pages else 46)
	else:
		# the camp (2026-12-22, Thomas): rest, train a card or scout the boss, one of the three
		var sleeps = DayNight.can_sleep(run)   # at night resting brings the dawn (src/adventure/day_night.gd)
		var rest_title = ("Sleep until dawn" if sleeps else "Rest") + ("" if full else (", heal %d" if sleeps else " and heal %d") % (after - now_hp))
		_camp_choice(box, "HealButton", "heal", rest_title, rest_line + (". You wake at dawn" if sleeps else ""), _on_heal)
		if Heist.on(run.state):   # hide until they stop looking
			_camp_choice(box, "HealLieLow", "bell", "Lie low", HeistUI.lie_low_line(run), HeistUI.lie_low.bind(host)).disabled = not Heist.can_lie_low(run)
		var train = _camp_choice(box, "HealTrain", "card", "Train", "Upgrade a card: choose one of %d" % run.TRAIN_OPTIONS, _on_train)
		train.disabled = not run.can_train()
		if CampFusion.can(run):
			_camp_choice(box, "HealFuse", "fuse", "Fuse", "Merge two cards into one with both effects", show_fuse)
		var boss = run.scout_target()
		if boss != null:
			var known = run.is_scouted(boss)
			var sc = _camp_choice(box, "HealScout", "sword", "Scout %s" % boss.get("name", "the boss"),
				"Already scouted: it starts with %d%% less health" % run.SCOUT_PERCENT if known else "It starts with %d%% less health. See the road there" % run.SCOUT_PERCENT, _on_scout)
			sc.disabled = not run.can_scout()
	# the healer's blessing: more max Nexus for gold, once per healer (AdventureRun.buy_blessing)
	if not guided and not Heist.on(run.state):   # (nobody in a heist's attic to bless you)
		var used = str(run.state.get("blessed", "")) == str(run.state.get("node", ""))
		var price = run.blessing_price()
		var bless = _camp_choice(box, "HealBlessing", "heart", "Blessed" if used else "Also: a blessing",
			"+%d max Nexus" % run.BLESSING_MAX if used else "+%d max Nexus for %d gold" % [run.BLESSING_MAX, price], _on_bless)
		bless.disabled = not run.can_bless()
		bless.tooltip_text = "" if used or run.can_bless() else "Costs %d gold. You have %d." % [price, int(run.state.get("gold", 0))]
	ui.render_count += 1

# The camp's Fuse page (src/ui/fuse_screen.gd).
func show_fuse():
	ui.sfx("click")
	if fuse_page == null:
		fuse_page = load("res://src/ui/fuse_screen.gd").new(host)
	fuse_page.show()

# One of the camp's choices: what you do over what it brings, with its sign in a medal at the left.
func _camp_choice(box, id, icon, title, line, on_press) -> Button:
	var b = ui._add_button(box, "%s  -  %s" % [title, line], on_press)
	b.name = id
	Host.UITheme.option_box(b, title, line)
	# (sideways phones: the camp's five rows fit the page without scrolling)
	b.custom_minimum_size.y = (64 if Host.UITheme.upright else 55) if Host.UITheme.phone_pages else 62
	OptionIcons.dress(b, [icon])
	return b

# The healer's Nexus bar: red to your health now, green to where resting takes it, dark for the rest.
class HealMeter extends Control:
	var now = 0
	var after = 0
	var top = 1
	func _draw():
		Host.UITheme.plate(Color(0.02, 0.025, 0.07, 0.95), Color(0.04, 0.05, 0.12, 0.95), Color(Host.UITheme.GOLD, 0.35), Color(Host.UITheme.GOLD, 0.8), 7).draw(get_canvas_item(), Rect2(Vector2.ZERO, size))
		var room = size - Vector2(6, 6)
		_part(room, after, Color("#4fd68a"))
		_part(room, now, Color("#d8464e"))
		var f = Host.UITheme.ui_font(600, 1)
		if f == null:
			return
		var words = "%d" % now if after <= now else "%d  \u2192  %d" % [now, after]
		var fs = int(size.y * 0.55)
		var at = Vector2((size.x - f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x) / 2.0, size.y / 2.0 + fs * 0.36)
		draw_string_outline(f, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0, 0, 0, 0.65))
		draw_string(f, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
	func _part(room: Vector2, value: int, col: Color):
		var w = room.x * clampf(value / float(maxi(1, top)), 0.0, 1.0)
		if w >= 10.0:
			Host.UITheme.plate(col.lightened(0.12), col.darkened(0.3), Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.0), 5).draw(get_canvas_item(), Rect2(Vector2(3, 3), Vector2(w, room.y)))

# ---------- card removal ----------
func show_removal():
	var parts = host._layout("Card removal", true)
	var main = parts[0]
	var offer = host.run().state["offer"]
	var left = int(offer.get("left", 0))
	var head = ui._add_label(main, "Remove up to %d more card%s from your deck. Click a card to remove it." % [left, "" if left == 1 else "s"], 16, ui.PROMPT_COLOR)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var panel = PanelContainer.new()
	panel.name = "RemovalPanel"
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", Host.UITheme.glass())
	main.add_child(panel)
	var inner = VBoxContainer.new()
	inner.add_theme_constant_override("separation", 6)
	panel.add_child(inner)
	var deck = host.run().state["deck"]
	inner.add_child(Host.UITheme.SectionTitle.new("Your deck", "%d cards" % deck.size()))
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inner.add_child(scroll)
	var flow = CardGrid.new().setup(Vector2(120, 168))
	scroll.add_child(flow)
	var shown = {}
	for i in range(deck.size()):
		if shown.has(deck[i]):
			continue
		shown[deck[i]] = true
		var info = ui._card_info(deck[i])
		var copies = deck.count(deck[i])
		if copies > 1:
			info["status"] = ["x%d in deck" % copies]
		var why = host.run().why_cannot_purge(i)
		var b = ui._card_widget(flow, info, "none" if why != "" else "offer", Vector2(120, 168), true, _on_purge.bind(i),
			Host.CardView.card_info(host.db(), deck[i]) + ("" if why == "" else "\n\n" + why))
		b.dim = why != ""
	var leave_row = HBoxContainer.new()
	leave_row.alignment = BoxContainer.ALIGNMENT_END
	main.add_child(leave_row)
	Host.UITheme.primary(ui._add_button(leave_row, "Done" if int(offer.get("removed", 0)) > 0 else "Keep my deck", _on_leave)).custom_minimum_size.x = 180
	ui.render_count += 1

func _on_purge(i):
	var why = host.run().why_cannot_purge(i)
	ui.message = why
	ui.sfx("tear" if why == "" else "deny")
	if why == "":
		host.run().purge_card(i)
		ui.save_run()
	ui.show_run()

# The painted scene picture for a stop (art/scenes/<id>.jpg): an event's "art", else the stop's own "art", else one
# picture per stop type ("healer", "event"). A pack names its own scenes "<pack>:<id>".
static func scene_id(n) -> String:
	if typeof(n) != TYPE_DICTIONARY:
		return ""
	var ev = n.get("event", {})
	if typeof(ev) == TYPE_DICTIONARY and str(ev.get("art", "")) != "":
		return str(ev["art"])
	if str(n.get("art", "")) != "":
		return str(n["art"])
	return str(n.get("type", ""))

# The picture file for a scene id, falling back to the stop type's picture ("event" for an unknown event), or "".
static func scene_file(id, fallback = "") -> String:
	var hit = Host.ArtFolder.find("scenes", id) if str(id) != "" else ""
	# "region:<slug>_<n>": one of the regional paintings (art/regions), which story events reuse as their scene.
	if str(id).begins_with("region:"):
		hit = Host.ArtFolder.find("regions", str(id).substr(7))
	if hit == "" and fallback != "":
		hit = Host.ArtFolder.find("scenes", fallback)
	return hit

# A painted scene with a title and text; returns the column to put choices in.
func _scene(main, title, text, kind, scene = "", backdrop = false):
	var picture = scene_file(scene, {"landmark": "event", "equipment": "healer", "champion": "defeat"}.get(kind, ""))
	if backdrop:
		return _scene_side_panel(main, title, text, kind, picture)
	var panel = PanelContainer.new()
	panel.name = "ScenePanel"
	panel.add_theme_stylebox_override("panel", Host.UITheme.glass())
	main.add_child(panel)
	var upright = Host.UITheme.upright and Host.UITheme.phone_pages
	var row = HBoxContainer.new() if not upright else VBoxContainer.new()   # upright: the picture above the words
	row.add_theme_constant_override("separation", 24 if not upright else 10)
	panel.add_child(row)
	var art = ui.CardWidget.new()
	art.name = "SceneArt"
	art.custom_minimum_size = Vector2(400, 266) if not upright else Vector2(400, 220)
	if upright:
		art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	art.size = art.custom_minimum_size
	art.setup({"art_only": true, "id": title, "kind": kind, "art_file": picture})
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(art)
	var col = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 10)
	row.add_child(col)
	var st = Host.UITheme.heading(ui._add_label(col, title.to_upper(), 26), 26 if not upright else 22, Host.UITheme.GOLD, 4 if not upright else 2, 700)
	# a long stop name wraps between words (a late run's "NOSY NEIGHBOURS" pushed the panel 12 px past the page)
	st.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var t = ui._add_label(col, text, 16)
	t.custom_minimum_size.x = 300
	var gap = Control.new()
	gap.custom_minimum_size.y = 10
	col.add_child(gap)
	return col

func _scene_side_panel(main, title, text, kind, picture):
	Host.SceneBackdrop.add(ui.screen_root, picture, ui.edge_margins, ui.effects_level(), DayNight.now(host.run()))
	# Upright phones (600 wide): the scene shows above and the story panel sits at the bottom, sized to its words,
	# where a thumb reaches the choices (a full-width side panel hid the whole picture, UI pass 4).
	var upright = Host.UITheme.upright and Host.UITheme.phone_pages
	var row = HBoxContainer.new() if not upright else VBoxContainer.new()
	row.name = "SceneRow"
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 0)
	main.add_child(row)
	var above = Control.new()   # the open part of the page, where the scene shows
	above.name = "SceneAbove"
	above.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if upright:
		above.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(above)
	var panel = PanelContainer.new()
	panel.name = "ScenePanel"
	var glass = Host.UITheme.glass()
	glass.bg_color = Color(0.02, 0.03, 0.08, 0.9)
	glass.border_color = Color(Host.UITheme.GOLD, 0.45)
	glass.shadow_size = 16
	glass.shadow_color = Color(0, 0, 0, 0.55)
	glass.content_margin_left = 18
	glass.content_margin_right = 18
	glass.content_margin_top = 16
	glass.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel", glass)
	panel.custom_minimum_size.x = Host.PHONE_SCENE_PANEL_W if Host.UITheme.phone_pages else round(max(Host.SCENE_PANEL_W, ui._content_w() * 0.36))
	# sized to its words (UI pass 8: a full-height panel was mostly empty glass over the picture): at the foot on
	# phones, by the thumb and the footer, in the middle of the page on PC
	panel.size_flags_vertical = Control.SIZE_SHRINK_END if Host.UITheme.phone_pages else Control.SIZE_SHRINK_CENTER
	row.add_child(panel)
	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 8 if Host.UITheme.phone_pages else 10)
	panel.add_child(col)
	var aw = panel.custom_minimum_size.x - 36
	# The scene behind is the picture on every layout (UI pass 29: PC repeated the same painting inside the panel;
	# the backdrop shows brighter instead, SceneBackdrop.DIM).
	var h = ui._add_label(col, title.to_upper(), 24)
	Host.UITheme.heading(h, 24, Host.UITheme.GOLD, 4, 700)
	h.name = "SceneTitle"
	h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var rule = ColorRect.new()   # a thin gold line under the stop's name
	rule.name = "SceneRule"
	rule.color = Color(Host.UITheme.GOLD, 0.35)
	rule.custom_minimum_size = Vector2(min(aw, 220), 1)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(rule)
	var t = ui._add_label(col, text, 15)
	t.name = "SceneText"
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size.x = aw
	return col

func _on_bless():
	if host.run().buy_blessing():
		ui.sfx("heal")
		ui.save_run()
		ui.show_run()

func _on_train():
	ui.sfx("click")
	host.run().train()
	ui.save_run()
	ui.show_run()

func _on_scout():
	if host.run().scout():
		ui.sfx("rise")
		ui.save_run()
		ui.show_run()

func _on_heal():
	ui.sfx("heal")
	host.run().use_healer()
	ui.save_run()
	ui.show_run()

# ---------- event ----------
func show_event():
	var parts = host._layout("Event", true)
	var main = parts[0]
	# A story stop or road moment (src/adventure/stories.gd) shows the event the story deck dealt.
	var ev = host.run().current_event()
	var title = str(ev.get("name", "Event"))
	if ev.get("road", false):
		title = "On the road: " + title
	var box = _scene(main, title, str(ev.get("event", {}).get("text", "")), "landmark", scene_id(ev), true)
	var options = host.run().event_options()
	for i in range(options.size()):
		var why = host.run().why_cannot_pick(i)
		var b = ui._add_button(box, options[i]["label"] + ("" if why == "" else "   (" + why + ")"), _on_pick.bind(i))
		b.name = "EventOption%d" % i
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.disabled = why != ""
		# Realmsworn 2.0: astralab's choice box, the choice over a smaller line of what it does
		var said = Host.UITheme.split_option(options[i]["label"])
		Host.UITheme.option_box(b, said[0], said[1] if why == "" else why, Host.UITheme.GOLD if why == "" else Host.UITheme.BAD)
		OptionIcons.dress(b, OptionIcons.kinds_for(said[1]), 24.0 if Host.UITheme.phone_pages else 20.0)   # what it pays and costs, as icons (pass 62)
		# Chance outcomes show their odds under the option (src/adventure/wayfarers.gd).
		var chances = Host.Wayfarers.odds(options[i])
		if not chances.is_empty():
			var odds = ui._add_label(box, "      " + "   ".join(PackedStringArray(chances)), 12, Host.UITheme.DIM)
			odds.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	ui.render_count += 1

func show_trader():
	var offer = host.run().state["offer"]
	var parts = host._layout("Trader", true)
	var main = parts[0]
	var n = host.run().current_node()
	var text = str(offer.get("text", ""))
	var tier = host.run().stop_tier(n)
	if tier != "common":
		text += "\n\n" + host.tier_text(tier)
	var art = str(offer.get("art", ""))
	var box = _scene(main, str(offer.get("name", n.get("name", "Trader"))), text, "equipment", art if art != "" else scene_id(n), true)
	var list = host.run().wayfarers().services()
	for i in range(list.size()):
		var sv = list[i]
		var why = host.run().wayfarers().why_cannot_use(i, 0 if host.run().wayfarers().needs_card(sv) else -1,
			host.run().state["powers"][0] if host.run().wayfarers().needs_power(sv) and not host.run().state["powers"].is_empty() else "")
		if host.run().wayfarers().needs_card(sv) or host.run().wayfarers().needs_power(sv):
			why = why if why in ["Sold out.", "Not enough gold.", "That would destroy your Nexus."] else ""
		var label = str(sv.get("label", sv["service"]))
		if sv["service"] == "burden_ware":
			label = "%s: %s" % [label, host.db().cards[sv["card"]]["name"]]
		var price = _cost_text(sv["cost"])
		var b = ui._add_button(box, "%s  -  %s%s" % [label, price, "" if why == "" else "   (" + why + ")"], _on_service.bind(i))
		b.name = "TraderService%d" % i
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.disabled = why != ""
		var said = Host.UITheme.split_option(label)
		var line = price.substr(0, 1).to_upper() + price.substr(1) + ("" if said[1] == "" else "  -  " + said[1])
		Host.UITheme.option_box(b, said[0], line if why == "" else "%s  -  %s" % [line, why], Host.UITheme.GOLD if why == "" else Host.UITheme.BAD)
		OptionIcons.dress(b, OptionIcons.kinds_for(said[0] + ", " + line), 24.0 if Host.UITheme.phone_pages else 20.0)
		if sv["service"] == "burden_ware":
			host._hover(b, Host.CardView.card_info(host.db(), sv["card"]))
	if host.trader_pick >= 0 and host.trader_pick < list.size():
		_trader_choice(main, list[host.trader_pick])
	var leave_row = HBoxContainer.new()
	leave_row.alignment = BoxContainer.ALIGNMENT_END
	main.add_child(leave_row)
	Host.UITheme.primary(ui._add_button(leave_row, "Leave", _on_trader_leave)).custom_minimum_size.x = 180
	ui.render_count += 1

static func _cost_text(cost) -> String:
	var bits = []
	if int(cost.get("gold", 0)) > 0:
		bits.append("%d gold" % int(cost["gold"]))
	if int(cost.get("nexus", 0)) > 0:
		bits.append("%d Nexus health" % int(cost["nexus"]))
	return "free" if bits.is_empty() else " and ".join(PackedStringArray(bits))

# The card or power picker for the service in trader_pick.
func _trader_choice(main, sv):
	var panel = PanelContainer.new()
	panel.name = "TraderPick"
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", Host.UITheme.glass())
	main.add_child(panel)
	var inner = VBoxContainer.new()
	panel.add_child(inner)
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var flow = CardGrid.new().setup(Vector2(110, 154)) if not host.run().wayfarers().needs_power(sv) else HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(flow)
	var w = host.run().wayfarers()
	if w.needs_power(sv):
		inner.add_child(Host.UITheme.SectionTitle.new("Choose a power to trade", "%d powers" % host.run().state["powers"].size()))
		inner.add_child(scroll)
		for pw in host.run().state["powers"]:
			var why = w.why_cannot_use(host.trader_pick, -1, pw)
			var b = ui._add_button(flow, host.db().powers[pw]["name"], _on_trade_power.bind(pw))
			b.set_meta("ref_source", pw)
			b.disabled = why != ""
			host._hover(b, host.db().powers[pw].get("text", "") + ("" if why == "" else "\n\n" + why))
		return
	var deck = host.run().state["deck"]
	inner.add_child(Host.UITheme.SectionTitle.new("Choose a card: " + str(sv.get("label", "")), "%d cards" % deck.size()))
	inner.add_child(scroll)
	var shown = {}
	for i in range(deck.size()):
		if shown.has(deck[i]):
			continue
		shown[deck[i]] = true
		var info = ui._card_info(deck[i])
		var copies = deck.count(deck[i])
		var status = ["x%d in deck" % copies] if copies > 1 else []
		if sv["service"] == "sell_card":
			status.append("sells for %d" % w.sell_value(sv, i))
		info["status"] = status
		var why = w.why_cannot_use(host.trader_pick, i)
		var b = ui._card_widget(flow, info, "none" if why != "" else "offer", Vector2(110, 154), true, _on_trade_card.bind(i),
			Host.CardView.card_info(host.db(), deck[i]) + ("" if why == "" else "\n\n" + why))
		b.dim = why != ""

func _on_service(i):
	var sv = host.run().wayfarers().services()[i]
	if host.run().wayfarers().needs_card(sv) or host.run().wayfarers().needs_power(sv):
		host.trader_pick = -1 if host.trader_pick == i else i
		show_trader()
		return
	_use_service(i)

func _use_service(i, deck_index = -1, power_id = ""):
	var why = host.run().wayfarers().why_cannot_use(i, deck_index, power_id)
	ui.message = why
	host.trader_pick = -1
	ui.sfx("buy" if why == "" else "deny")
	if why == "":
		host.run().wayfarers().use(i, deck_index, power_id)
		ui.save_run()
	ui.show_run()

func _on_trade_card(deck_index):
	_use_service(host.trader_pick, deck_index)

func _on_trade_power(pw):
	_use_service(host.trader_pick, -1, pw)

func _on_trader_leave():
	host.trader_pick = -1
	_on_leave()

func _on_pick(i):
	var before = run_sound_state(host.run().state)
	host.run().pick_event(i)
	ui.sfx("page")
	for name in change_sounds(before, run_sound_state(host.run().state)):
		ui.sfx(name)
	ui.save_run()
	ui.show_run()

# What an event's outcome changed, for its sounds: gold, the Nexus, the deck, powers, relics and curses.
static func run_sound_state(st) -> Dictionary:
	return {"gold": int(st.get("gold", 0)), "nexus": int(st.get("nexus", 0)), "deck": st.get("deck", []).size(),
		"powers": st.get("powers", []).size(), "relics": st.get("relics", []).size(), "curses": st.get("curses", []).size()}

# The sounds of an event's outcome (pure, tested): coins for gold won, a hit for Nexus lost, a heal, a card, a power
# or relic gained, a curse taken.
static func change_sounds(before, after) -> Array:
	var out = []
	if after["curses"] > before["curses"]:
		out.append("curse")
	if after["gold"] > before["gold"]:
		out.append("coins")
	if after["nexus"] < before["nexus"]:
		out.append("hit")
	elif after["nexus"] > before["nexus"]:
		out.append("heal")
	if after["powers"] > before["powers"]:
		out.append("rise")
	if after["relics"] > before["relics"]:
		out.append("gem")
	if after["deck"] > before["deck"]:
		out.append("card_add")
	elif after["deck"] < before["deck"]:
		out.append("card_remove")
	return out.slice(0, 3)
