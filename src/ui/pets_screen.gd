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
	var top = HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	page.add_child(top)
	top.add_child(_worn_panel())
	var info = VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 6)
	top.add_child(info)
	var treats = ui._add_label(info, "Pet Treats: %d" % c.treats(), 20)
	treats.name = "PetTreats"
	UITheme.heading(treats, 20, UITheme.GOLD_BRIGHT, 1, 800)
	ui._add_label(info, "%d of %d pets are yours." % [mine, all.size()], 14)
	var how = ui._add_label(info, "Every adventure you finish gives Pet Treats: more for a win, more for harder adventures and more for each battle won. Each pet brings a small perk to your adventures, and the higher its tier, the bigger the perk. Tap a pet to pet it.", 12, UITheme.DIM)
	how.custom_minimum_size.x = 240
	var chips = HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 6)
	chips.add_theme_constant_override("v_separation", 6)
	info.add_child(chips)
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

# The pet you wear, big, at the top of the page.
func _worn_panel() -> Control:
	var panel = PanelContainer.new()
	panel.name = "WornPet"
	var sb = UITheme.glass(true, 12)
	sb.border_color = UITheme.GOLD_BRIGHT
	panel.add_theme_stylebox_override("panel", sb)
	var v = VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(v)
	var id = book().equipped(Pets.SLOT)
	var kind = _kind(id)
	var holder = CenterContainer.new()
	holder.custom_minimum_size = Vector2(170, 150)
	v.add_child(holder)
	if kind == "":
		ui._add_label(holder, "No pet", 14, UITheme.FAINT)
	else:
		holder.add_child(_pet(kind, 150.0, 0.0))
	var n = ui._add_label(v, "Wearing: " + str(book().items.get(id, {}).get("name", "No pet")), 14)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.custom_minimum_size.x = 170
	return panel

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
	var holder = CenterContainer.new()
	holder.custom_minimum_size = Vector2(inner, 112)
	v.add_child(holder)
	holder.add_child(_pet(kind, 108.0, TILE_FPS))
	if not owned:
		holder.modulate = Color(0.55, 0.55, 0.62, 1.0)
	var n = ui._add_label(v, str(item.get("name", id)), 15)
	UITheme.heading(n, 15, UITheme.TEXT if owned else UITheme.DIM, 1, 700)
	var e = Pets.entry(kind)
	var sub = ui._add_label(v, "%s %s" % [Pets.TIER_NAMES.get(tier, ""), str(e.get("species", ""))], 11, colour)
	sub.autowrap_mode = TextServer.AUTOWRAP_OFF
	var perk = Pets.perk_line(ui.db, str(item.get("look", {}).get("perk", "")))
	var pl = ui._add_label(v, perk, 12, UITheme.GOLD)
	pl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pl.custom_minimum_size.x = inner
	pl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var how = "" if owned else c.unlock_text(id)
	if how != "" and c.price(id) == 0:
		var u = ui._add_label(v, how, 11, UITheme.FAINT)
		u.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		u.custom_minimum_size.x = inner
	var b = ui._add_button(v, _button_text(id), _press.bind(id))
	b.name = "PetButton_" + id
	b.clip_text = true
	b.custom_minimum_size.x = 0
	b.tooltip_text = c.unlock_text(id) if not owned else ""
	b.disabled = worn or (not owned and not c.can_adopt(id))
	if (owned and not worn) or c.can_adopt(id):
		UITheme.primary(b)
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
