extends RefCounted
# The Pets page (Collection > Pets, Quests > Pets): all 100 pets (assets/pets/pets.json, src/progression/pets.gd)
# by tier, each moving in its tile with its perk, how it joins you and Wear / Adopt. Pet Treats come from every
# adventure you finish (Pets.treats_for); Cosmetics.adopt spends them. Tiles sit in LazyList slots, and pets in tiles
# redraw at TILE_FPS, so a page of a hundred moving pets stays light on phones.
const UITheme = preload("res://src/ui/ui_theme.gd")
const Cosmetics = preload("res://src/progression/cosmetics.gd")
const Pets = preload("res://src/progression/pets.gd")
const PetScript = preload("res://src/ui/pet.gd")
const LazyList = preload("res://src/ui/lazy_list.gd")
const RowParts = preload("res://src/ui/row_parts.gd")
const StatIcon = preload("res://src/ui/stat_icon.gd")

const FILTERS = ["all", "yours", "common", "rare", "epic", "legendary"]
const FILTER_NAMES = {"all": "All", "yours": "Yours"}
const TILE = Vector2(200, 318)
const TILE_PHONE = Vector2(178, 330)
const TILE_FPS = 20.0

var ui
var filter = "all"
var buttons = {}   # pet id -> its Wear/Adopt button (tests press them)

func _init(main_ui):
	ui = main_ui

func book():
	return ui.cosmetics()

# The pets shown for a filter, in tier order (cheapest first inside a tier).
func listed(f = filter) -> Array:
	var out = []
	for tier in Pets.TIERS:
		if f != "all" and f != "yours" and f != tier:
			continue
		for id in pets_of(tier):
			if f == "yours" and not book().is_owned(id):
				continue
			out.append(id)
	return out

func pets_of(tier) -> Array:
	var out = []
	for id in book().in_slot(Pets.SLOT):
		var kind = str(book().items[id].get("look", {}).get("kind", ""))
		if kind != "" and Pets.tier_of(kind) == tier:
			out.append(id)
	return out

func owned_of(tier) -> int:
	return pets_of(tier).filter(func(id): return book().is_owned(id)).size()

func show(page):
	buttons = {}
	var c = book()
	c.mark_seen()
	var all = listed("all")
	var mine = all.filter(func(id): return c.is_owned(id)).size()
	var plate = PanelContainer.new()
	plate.name = "PetHead"
	page.add_child(plate)
	var stack = VBoxContainer.new()
	stack.add_theme_constant_override("separation", 8)
	plate.add_child(stack)
	var top = HBoxContainer.new()
	top.add_theme_constant_override("separation", 18)
	stack.add_child(top)
	top.add_child(_worn_panel())
	var info = VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_theme_constant_override("separation", 6)
	top.add_child(info)
	var worn = c.equipped(Pets.SLOT)
	var n = ui._add_label(info, str(c.items.get(worn, {}).get("name", "No pet")) if _kind(worn) != "" else "No pet with you", 24)
	UITheme.heading(n, 24, UITheme.GOLD_BRIGHT, 1, 800)
	if _kind(worn) != "":
		_perk(info, worn, 15)
	var sums = HFlowContainer.new()
	sums.add_theme_constant_override("h_separation", 18)
	info.add_child(sums)
	var purse = HBoxContainer.new()
	purse.add_theme_constant_override("separation", 5)
	sums.add_child(purse)
	purse.add_child(StatIcon.make("heart", 20))
	var treats = ui._add_label(purse, "Pet Treats: %d" % c.treats(), 16)
	treats.name = "PetTreats"
	UITheme.heading(treats, 16, UITheme.TEXT, 0, 600)
	ui._add_label(sums, "%d of %d pets are yours" % [mine, all.size()], 14, UITheme.DIM)
	var how = ui._add_label(info, "Adventures pay Treats. Tap a pet to pet it." if UITheme.phone_pages else "Every adventure you finish gives Pet Treats. Each pet brings a small perk, a bigger one in a higher tier. Tap a pet to pet it.", 13, UITheme.DIM)
	how.custom_minimum_size.x = 240
	how.tooltip_text = "More treats for a win, for harder adventures and for each battle won."
	how.mouse_filter = Control.MOUSE_FILTER_PASS
	var chips = HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 6)
	chips.add_theme_constant_override("v_separation", 6)
	(stack if ui.menus.upright_pages() else info).add_child(chips)   # 600 wide: on a line of their own
	for f in FILTERS:
		var label = FILTER_NAMES.get(f, Pets.TIER_NAMES.get(f, f))
		if Pets.TIERS.has(f):
			label += " %d/%d" % [owned_of(f), pets_of(f).size()]
		var b = Button.new()
		b.text = label
		b.name = "PetFilter_" + f
		b.toggle_mode = true
		b.button_pressed = f == filter
		UITheme.chip(b, f == filter)
		if Pets.TIER_COLOURS.has(f):
			b.add_theme_color_override("font_color", Pets.TIER_COLOURS[f])
		b.pressed.connect(set_filter.bind(f))
		chips.add_child(b)
	var scroll = ScrollContainer.new()
	scroll.name = "PetScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	var body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	scroll.add_child(body)
	var shown = listed()
	if shown.is_empty():
		ui._add_label(body, "No pets here yet.", 14, UITheme.DIM)
	for tier in Pets.TIERS:
		var ids = shown.filter(func(id): return Pets.tier_of(_kind(id)) == tier)
		if ids.is_empty():
			continue
		var cap = ui._add_label(body, "%s  -  %d of %d" % [Pets.TIER_NAMES[tier].to_upper(), owned_of(tier), pets_of(tier).size()], 14)
		UITheme.caption(cap, Pets.TIER_COLOURS[tier])
		var flow = HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 10)
		flow.add_theme_constant_override("v_separation", 10)
		body.add_child(flow)
		var size = fit_tile(TILE_PHONE if UITheme.phone_pages else TILE, ui.menus.page_w() - SCROLL_BAR)
		for id in ids:
			LazyList.slot(flow, size, func(slot): _tile(slot, id, size))

const SCROLL_BAR = 20.0
const TILE_GAP = 10.0

# A tile as many to the row as fit, then widened so the row is filled (UI pass 51: upright phones left a third empty).
static func fit_tile(size: Vector2, room: float) -> Vector2:
	var n = max(1, int(floor((room + TILE_GAP) / (size.x + TILE_GAP))))
	return Vector2(max(size.x, floor((room - TILE_GAP * (n - 1)) / n)), size.y)

func set_filter(f):
	filter = str(f)
	ui.menus.show_pets(ui.menus.pets_back)

func _kind(id) -> String:
	return str(book().items.get(id, {}).get("look", {}).get("kind", ""))

# The pet you wear, big on its stand, at the top of the page.
func _worn_panel() -> Control:
	var kind = _kind(book().equipped(Pets.SLOT))
	var room = Vector2(180, 168)
	var on = null
	if kind == "":
		on = Label.new()
		on.text = "No pet"
		on.add_theme_color_override("font_color", UITheme.FAINT)
		on.custom_minimum_size = Vector2(130, 0)
	else:
		on = _pet(kind, 150.0, 0.0)
	var s = RowParts.stand(on, room, Pets.TIER_COLOURS.get(Pets.tier_of(kind), UITheme.GOLD) if kind != "" else UITheme.DIM)
	s.name = "WornPet"
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return s

# What a pet does for you: the perk's name, then its rule.
func _perk(parent, id, px) -> Label:
	var line = Pets.perk_line(ui.db, str(book().items[id].get("look", {}).get("perk", "")))
	var at = line.find(": ")
	if at > 0:
		var t = ui._add_label(parent, line.substr(0, at), px)
		UITheme.heading(t, px, UITheme.GOLD, 0, 600)
	return ui._add_label(parent, line.substr(at + 2) if at > 0 else line, px - 1, UITheme.TEXT)

func _pet(kind, side, fps) -> Control:
	var pet = PetScript.new(kind, side)
	pet.can_sleep = false
	pet.on_pat = ui.pet_patted
	pet.on_sound = ui.pet_sound
	pet.frame_gap = 0.0 if fps <= 0.0 else 1.0 / fps
	return pet

func _tile(parent, id, size):
	var c = book()
	var item = c.items[id]
	var kind = _kind(id)
	var tier = Pets.tier_of(kind)
	var colour = Pets.TIER_COLOURS.get(tier, UITheme.DIM)
	var owned = c.is_owned(id)
	var worn = c.equipped(Pets.SLOT) == id
	var panel = PanelContainer.new()
	panel.name = "Pet_" + id
	panel.custom_minimum_size = size
	var sb = UITheme.glass(worn, 10)
	sb.border_color = UITheme.GOLD_BRIGHT if worn else Color(colour, 0.85 if owned else 0.4)
	sb.set_border_width_all(2)
	panel.add_theme_stylebox_override("panel", sb)
	parent.add_child(panel)
	var inner = size.x - sb.get_minimum_size().x   # the parts stay inside the tile's own padding (UI pass 51)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	panel.add_child(v)
	var holder = RowParts.stand(_pet(kind, 108.0, TILE_FPS), Vector2(inner, 118), colour if owned else colour.lerp(Color("#5a688f"), 0.6))
	v.add_child(holder)
	if not owned:
		holder.modulate = Color(0.62, 0.62, 0.70, 1.0)
	var n = ui._add_label(v, str(item.get("name", id)), 15)
	UITheme.heading(n, 15, UITheme.TEXT if owned else UITheme.DIM, 1, 700)
	var e = Pets.entry(kind)
	var sub = ui._add_label(v, "%s %s" % [Pets.TIER_NAMES.get(tier, ""), str(e.get("species", ""))], 11, colour)
	sub.autowrap_mode = TextServer.AUTOWRAP_OFF
	var pl = _perk(v, id, 13)
	pl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pl.custom_minimum_size.x = inner
	pl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if not owned:
		pl.add_theme_color_override("font_color", UITheme.DIM)
	var way = [] if owned else c.unlock_progress(id)
	if not way.is_empty():
		var need = c.unlock_name(id)
		if UITheme.phone_pages:
			need = need.trim_prefix("Achievement: ")   # a phone's narrow card has room for its name only
		var u = ui._add_label(v, need, 12, UITheme.FAINT)
		u.autowrap_mode = TextServer.AUTOWRAP_OFF
		u.clip_text = true
		u.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		u.custom_minimum_size.x = inner
	var b = ui._add_button(v, _button_text(id), _press.bind(id))
	b.name = "PetButton_" + id
	b.clip_text = true
	b.custom_minimum_size.x = 0
	b.tooltip_text = c.unlock_text(id) if not owned else ""
	b.disabled = worn or (not owned and not c.can_adopt(id))
	if worn:
		RowParts.worn(b)
	elif not way.is_empty():
		RowParts.goal(b, way[0], way[1])
	elif owned or c.can_adopt(id):
		UITheme.pick(b)
	buttons[id] = b

func _button_text(id) -> String:
	var c = book()
	if c.equipped(Pets.SLOT) == id:
		return "Wearing"
	if c.is_owned(id):
		return "Wear"
	if c.price(id) > 0:
		return "Adopt: %d" % c.price(id) if c.can_adopt(id) else "%d treats" % c.price(id)
	return "Locked"

func _press(id):
	var c = book()
	var name = str(c.items[id].get("name", id))
	if not c.is_owned(id):
		if not adopt(id):
			return
		ui.message = "%s joined you! Wear it to bring it on your adventures." % name
	elif ui.equip_cosmetic(id):
		ui.message = "%s comes along on your adventures now." % name
	ui.menus.show_pets(ui.menus.pets_back)

# Adopting spends treats, counts towards the adoption quests and says hello.
func adopt(id) -> bool:
	if not book().adopt(id):
		return false
	if ui.goals != null:
		ui.goals.record_event({"pets_adopted": 1}, ui.local_now())
	ui.save_profile()
	ui.pet_sound(_kind(id), "happy")
	return true
