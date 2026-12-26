extends RefCounted
# The champion page's Relics tab: relic slots, the picture-card relic picker, the signature slot, saved relic builds
# and relic upgrades. Split out of src/ui/menu_screens.gd (refactor, 2026-12-11); MenuScreens loads it on first use
# and forwards its public calls here. `host` is the MenuScreens, `ui` the running main.gd; MenuScreens' constants and
# inner classes are read as Host.<NAME>.
const Host = preload("res://src/ui/menu_screens.gd")
const RelicForge = preload("res://src/progression/relic_forge.gd")

var ui
var host:
	get: return ui.menus

func _init(screens):
	ui = screens.ui

const SLOT_ROOM_PAD = 26.0      # the section panel's padding and scroll bar around the slot boxes (phones)
const SLOT_ROOM_PAD_PC = 64.0   # the same on PC, where the panel pads more and its scroll bar is wider

func _relic_tab(body, id):
	var slots = host.prog().loadout(id)
	if host.relic_pick_slot >= slots.size():
		host.relic_pick_slot = -1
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
		panel.add_theme_stylebox_override("panel", Host.UITheme.glass(host.relic_pick_slot == i, 8))
		slot_row.add_child(panel)
		var v = VBoxContainer.new()
		v.add_theme_constant_override("separation", 6)
		panel.add_child(v)
		Host.UITheme.caption(ui._add_label(v, "SLOT %d" % (i + 1), 12))
		if i >= slots.size():
			var lrow = HBoxContainer.new()
			lrow.add_theme_constant_override("separation", 8)
			v.add_child(lrow)
			lrow.add_child(Host.StatIcon.make("lock", 22))
			ui._add_label(lrow, "Unlocks at a higher level.", 13, Host.UITheme.FAINT)
			continue
		if slots[i] != "":
			_relic_face(v, slots[i])
		else:
			ui._add_label(v, "Empty. Choose a relic to take into every adventure.", 12, Host.UITheme.DIM).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var brow = HBoxContainer.new()
		brow.add_theme_constant_override("separation", 8)
		v.add_child(brow)
		var choose = ui._add_button(brow, "Close" if host.relic_pick_slot == i else ("Change" if slots[i] != "" else "Choose relic"), _on_relic_slot.bind(id, i))
		choose.name = "ChooseRelic%d" % i
		if slots[i] == "" and host.relic_pick_slot != i:
			Host.UITheme.pick(choose)
		if slots[i] != "":
			var rm = ui._add_button(brow, "Remove", _on_relic_set.bind(id, i, ""))
			rm.name = "RemoveRelic%d" % i
	# every slot box as wide as the widest (UI pass 16: each box took its own words' width, so the rows were ragged)
	var widest = 240.0
	for c in slot_row.get_children():
		widest = max(widest, c.get_combined_minimum_size().x)
	# four boxes that don't fit one row go two a row across the whole section (UI pass 35: three and a lone fourth)
	var room = host.champion_section_w() - (SLOT_ROOM_PAD if Host.UITheme.phone_pages else SLOT_ROOM_PAD_PC)
	if ui.screen == "adventure_setup":   # (that page's Relics section, beside its champion)
		room = host.adventure_setup().right_room()
	var count = slot_row.get_child_count()
	if count * widest + 12.0 * (count - 1) > room and 2.0 * widest + 12.0 <= room:
		widest = floor((room - 12.0) / 2.0)
	elif count * widest + 12.0 * (count - 1) <= room:   # one row: across the whole section (it ended short of it)
		widest = max(widest, floor((room - 12.0 * (count - 1)) / count))
	elif widest < room:   # one a row (upright phones): the section's width, not half of it (UI pass 51)
		widest = floor(room)
	for c in slot_row.get_children():
		c.custom_minimum_size.x = widest
	if host.relic_pick_slot >= 0:
		_relic_picker(body, id, host.relic_pick_slot)
	host.treasures().slot_section(body, id)
	_relic_set_lines(body, host.prog().equipped_relics(id))
	_builds_section(body, id)
	Host.UITheme.caption(ui._add_label(body, "RELIC INVENTORY", 13))
	if _relic_ids().is_empty():
		ui._add_label(body, "No relics yet. Bosses and some rewards give relics; champion levels unlock signature relics.", 13, Host.UITheme.DIM)
	if not _relic_ids().is_empty():
		ui._add_label(body, "Level a relic up to 10 to raise its numbers for every champion; at level 10 it is Ascended and every effect happens twice. A relic you find again gives it a free level up to level 5, then turns into wild fragments and gemstones.", 12, Host.UITheme.FAINT)
	for rid in _sorted_relics(_relic_ids()):
		var rank = host.prog().relic_rank(rid)
		var r = host.db().ability_source(host.prog().ranked_relic(rid))
		var line = HBoxContainer.new()
		line.name = "Inventory_" + rid.replace(":", "_")
		line.set_meta("ref_source", host.prog().ranked_relic(rid))   # hover: the cards and keywords it names (ref_peek.gd)
		line.add_theme_constant_override("separation", 10)
		body.add_child(line)
		host._relic_icon(line, rid, 44)
		var col = VBoxContainer.new()
		col.add_theme_constant_override("separation", 0)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(col)
		var colour = Host.RARITY_COLORS.get(r.get("rarity", "common"), Host.UITheme.TEXT)
		var title = ui._add_label(col, "%s  -  %s" % [(r["name"] if rank > 1 else r["name"] + " " + Host.RelicRanks.numeral(1)), str(r.get("rarity", "common")).capitalize()], 13)
		Host.UITheme.heading(title, 13, colour, 1, 700)
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # (a long name and its rarity widened the upright page to 707)
		var l = ui._add_label(col, r["text"], 12, Host.UITheme.TEXT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if rank < host.prog().max_relic_rank():
			var cost = host.prog().relic_upgrade_cost(rid)
			var why = host.prog().why_cannot_upgrade_relic(rid)
			var b = ui._add_button(line, "Level up to %d" % (rank + 1), _on_upgrade_relic.bind(id, rid))
			b.name = "Upgrade_" + rid.replace(":", "_")
			b.disabled = why != ""
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var next = host.db().ability_source(Host.RelicRanks.ranked_id(rid, rank + 1))
			b.tooltip_text = "Costs %s.%s" % [", ".join(PackedStringArray(cost.keys().map(func(k): return "%d %s" % [int(cost[k]), Host.CURRENCY_NAMES.get(k, k).to_lower()]))),
				("\nNext: " + next["text"]) if next != null else ""] + ("\n" + why if why != "" else "")
		else:
			ui._add_label(line, "Ascended" if host.prog().relic_ascended(rid) else "Max level", 12, Host.UITheme.GOLD_DIM).size_flags_vertical = Control.SIZE_SHRINK_CENTER

func _sorted_relics(ids):
	var out = ids.duplicate()
	out.sort_custom(func(a, b):
		var ra = Host.RARITY_ORDER.find(str(host.db().relics[a].get("rarity", "common")))
		var rb = Host.RARITY_ORDER.find(str(host.db().relics[b].get("rarity", "common")))
		if ra != rb:
			return ra < rb
		return str(host.db().relics[a]["name"]) < str(host.db().relics[b]["name"]))
	return out

# A relic in a slot: its picture, name, rarity and full text.
func _relic_face(parent, rid, faded = false):
	var r = host.db().ability_source(host.prog().ranked_relic(rid))
	var row = HBoxContainer.new()
	row.name = "RelicFace"
	row.set_meta("ref_source", host.prog().ranked_relic(rid))
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	host._relic_icon(row, rid, 64, faded)
	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var colour = Host.RARITY_COLORS.get(r.get("rarity", "common"), Host.UITheme.TEXT)
	var name = ui._add_label(col, str(r["name"]), 14)
	Host.UITheme.heading(name, 14, colour, 1, 700)
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var t = ui._add_label(col, str(r["text"]), 12, Host.UITheme.TEXT)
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
	panel.add_theme_stylebox_override("panel", Host.UITheme.glow_box(Color(0.03, 0.05, 0.15, 0.95), Host.UITheme.GOLD_DIM, Color(0, 0, 0, 0.5), 1, 10, 8))
	body.add_child(panel)
	host.relic_picker = panel
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var choices = relic_choices(id, slot)
	v.add_child(Host.UITheme.SectionTitle.new("Choose a relic for slot %d" % (slot + 1), "%d owned" % choices.size()))
	if choices.is_empty():
		ui._add_label(v, "No relics to choose from yet. Bosses and some rewards give relics.", 13, Host.UITheme.DIM)
		return
	ui._add_label(v, "%s a relic to put it in slot %d." % ["Tap" if Host.TouchInput.is_touch() else "Click", slot + 1], 12, Host.UITheme.DIM)
	# many relics: a search box and rarity/keyword filters (src/ui/filter_bar.gd), typing refills only the cards
	var entries = relic_entries(choices)
	if choices.size() > Host.RELIC_FILTER_FROM:
		if host.relic_bar == null:
			host.relic_bar = load("res://src/ui/filter_bar.gd").new(ui, {"text": "", "rarities": [], "keywords": []}, func(): host.refresh_champion(id), _fill_relic_grid)
			host.relic_bar.name_prefix = "Relic"
		host.relic_bar.changed = func(): host.refresh_champion(id)
		host.relic_bar.build(v, {"rarities": Host.EntryFilter.rarities(entries), "keywords": func(): return Host.EntryFilter.keyword_counts(host.db(), entries),
			"placeholder": "Search relics", "drawer_h": 200})
	var grid = VBoxContainer.new()
	grid.name = "RelicGrid"
	v.add_child(grid)
	host.relic_grid = [grid, id, slot, entries]
	_fill_relic_grid()

# The picker's relics as filter entries {id, rid, name, text, rarity, kind} (ranked relics read as their level).
func relic_entries(choices) -> Array:
	var out = []
	for rid in choices:
		var r = host.db().ability_source(host.prog().ranked_relic(rid))
		if r == null:
			continue
		out.append({"id": rid, "name": str(r.get("name", rid)), "text": str(r.get("text", "")), "rarity": str(r.get("rarity", "common")), "kind": "relic"})
	return out

func _fill_relic_grid():
	if host.relic_grid.is_empty() or not is_instance_valid(host.relic_grid[0]):
		return
	var box = host.relic_grid[0]
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	var id = host.relic_grid[1]
	var slot = host.relic_grid[2]
	var shown = host.relic_grid[3]
	if host.relic_bar != null and host.relic_grid[3].size() > Host.RELIC_FILTER_FROM:
		shown = Host.EntryFilter.filter(host.db(), shown, host.relic_bar.filters)
	if shown.is_empty():
		ui._add_label(box, "No relic matches. Try fewer words or take a filter off.", 13, Host.UITheme.DIM)
		return
	var current = host.prog().loadout(id)[slot]
	var builds = []
	for e in shown:
		builds.append(_relic_choice.bind(id, slot, e["id"], current))
	# a LazyList grid: the sandbox owns every relic (hundreds), so only the cards near the screen are built
	if box.is_inside_tree():
		Host.LazyList.grid(box, relic_card_size(), builds, Vector2(10, 10), Host.UITheme.phone_pages and Host.UITheme.upright)   # upright: one a row, as wide as the page
	else:
		var flow = HFlowContainer.new()
		flow.name = "RelicChoices"
		flow.add_theme_constant_override("h_separation", 10)
		flow.add_theme_constant_override("v_separation", 10)
		box.add_child(flow)
		Host.LazyList.grid(flow, relic_card_size(), builds)

# The relics a slot's picker lists, in a fixed order (rarity, then name): the one in the slot, relics it can take
# and relics in another slot (picking one of those moves it here).
func relic_choices(id, slot) -> Array:
	var current = host.prog().loadout(id)[slot]
	var out = []
	for rid in _sorted_relics(_relic_ids()):
		var why = host.prog().why_cannot_equip(id, slot, rid)
		if rid == current or why == "" or (why == "That relic is already equipped." and _can_move_relic(id, slot, rid)):
			out.append(rid)
	return out

func relic_card_size() -> Vector2:
	if Host.UITheme.phone_pages:
		return Vector2(340, 138)
	return Vector2(306 if ui._content_w() < 1220.0 else 320, 112)   # (two side by side on a 1280 window too)

# One relic card of the picker: the whole card is the button.
func _relic_choice(cell, id, slot, rid, current):
	var r = host.db().ability_source(host.prog().ranked_relic(rid))
	var b = Button.new()
	b.name = "RelicChoice_" + rid.replace(":", "_")
	b.set_meta("ref_source", host.prog().ranked_relic(rid))
	b.custom_minimum_size = relic_card_size()
	b.clip_contents = true
	var half = host.db().relic_half(rid)   # two-half relics (tools/relic_halves.py)
	var full_text = str(r["text"]) + (" Card: " + str(host.db().items[half]["text"]) if half != "" else "")
	b.tooltip_text = "%s (%s)\n%s" % [r["name"], str(r.get("rarity", "common")).capitalize(), full_text]
	cell.add_child(b)
	var colour = Host.RARITY_COLORS.get(r.get("rarity", "common"), Host.UITheme.TEXT)
	_style_tile(b, colour, rid == current)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	b.add_child(row)
	var icon = host._relic_icon(row, rid, 64 if Host.UITheme.phone_pages else 56)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)
	var name = ui._add_label(col, str(r["name"]), 13)
	Host.UITheme.heading(name, 13, colour, 1, 700)
	name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name.clip_text = true
	var sub = str(r.get("rarity", "common")).capitalize()
	var rank = host.prog().relic_rank(rid)
	if rank > 1:
		sub += "  -  level %d" % rank
	var sub_colour = Host.UITheme.DIM
	var from = host.prog().loadout(id).find(rid)
	if rid == current:
		sub += "  -  EQUIPPED"
		sub_colour = Host.UITheme.GOLD
	elif from >= 0 and from != slot:
		sub += "  -  in slot %d" % (from + 1)
		sub_colour = Host.UITheme.GOLD_DIM
	var sl = ui._add_label(col, sub, 11, sub_colour)
	sl.name = "RelicChoiceState"
	sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t = ui._add_label(col, full_text, 12, Host.UITheme.TEXT)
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
	var s = Host.UITheme.box(Color(colour, 0.16) if chosen else Color(0.03, 0.05, 0.14, 0.85), colour if chosen else Color(colour, 0.35), 2 if chosen else 1, 8)
	var h = s.duplicate()
	h.border_color = colour
	for st in ["normal", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, s)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("hover_pressed", h)

# Would `rid`, equipped in another slot, be allowed here once it leaves that slot?
func _can_move_relic(id, slot, rid) -> bool:
	var from = host.prog().loadout(id).find(rid)
	if from < 0 or from == slot:
		return false
	var saved = host.prog().profile["loadouts"]
	var had = saved.has(id)
	var keep = saved.get(id, []).duplicate()
	host.prog().equip_relic(id, from, "")
	var ok = host.prog().why_cannot_equip(id, slot, rid) == ""
	if had:
		saved[id] = keep
	else:
		saved.erase(id)
	return ok

# A tap on a relic card: equip it in the slot and close the picker. A relic from another slot moves here, and the
# relic this slot held goes to that slot when it may. Tapping the relic already in the slot just closes the picker.
func pick_relic(id, slot, rid):
	_show_relic_slot(slot)
	var before = host.prog().loadout(id)
	if rid != before[slot]:
		var from = before.find(rid)
		if from >= 0 and from != slot and host.prog().why_cannot_equip(id, slot, rid) != "" and _can_move_relic(id, slot, rid):
			host.prog().equip_relic(id, from, "")
			host.prog().equip_relic(id, slot, rid)
			if before[slot] != "":
				host.prog().equip_relic(id, from, before[slot])
			ui.saves.save(ui.PROFILE, ui.profile)
			host.relic_pick_slot = -1
			ui.message = ""
			ui.sfx("equip")
			Host.MenuFx.relic_set(ui, slot)
			host.refresh_champion(id)
		else:
			_on_relic_set(id, slot, rid)
	else:
		host.relic_pick_slot = -1
		host.refresh_champion(id)

# Before the picker closes: when the slot's panel is scrolled up out of view (a pick far down a long list), scroll
# the list up to it, so the page that is rebuilt next (it keeps the scroll place) shows the slot with its new relic.
func _show_relic_slot(slot):
	var sc = host.detail_scroll
	if not is_instance_valid(sc) or not sc.is_inside_tree():
		return
	var panel = sc.find_child("RelicSlot%d" % slot, true, false)
	if panel == null:
		return
	var top = panel.global_position.y - sc.global_position.y
	if top < 0 or top + panel.size.y > sc.size.y:
		sc.scroll_vertical = int(max(0.0, sc.scroll_vertical + top - 60))

func _on_relic_slot(id, slot):
	host.relic_pick_slot = -1 if host.relic_pick_slot == slot else slot
	host.refresh_champion(id)
	if host.relic_pick_slot >= 0:
		_scroll_to(host.detail_scroll, host.relic_picker)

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
	var why = host.prog().why_cannot_equip(id, slot, rid)
	ui.message = why
	if why != "":
		ui.sfx("deny")
	if why == "":
		host.prog().equip_relic(id, slot, rid)
		ui.saves.save(ui.PROFILE, ui.profile)
		host.relic_pick_slot = -1
		if rid != "":
			ui.sfx("equip")
			Host.MenuFx.relic_set(ui, slot)
	host.refresh_champion(id)

# The signature slot: holds only this champion's signature relic, fills itself once the relic is owned, and can
# be switched off (Progression.signature_on).
func _signature_slot(slot_row, id):
	var panel = PanelContainer.new()
	panel.name = "SignatureSlot"
	panel.custom_minimum_size = Vector2(240, 150)
	panel.add_theme_stylebox_override("panel", Host.UITheme.glass(false, 8))
	slot_row.add_child(panel)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	Host.UITheme.caption(ui._add_label(v, "SIGNATURE", 12))
	var sig = host.prog().signature_relic(id)
	if sig == "":
		ui._add_label(v, "No signature relic.", 13, Host.UITheme.FAINT)
		return
	_relic_face(v, sig, not host.prog().signature_on(id))
	var half = host.db().relic_half(sig)   # its card half rides on the champion card (tools/relic_halves.py)
	if half != "":
		var hl = ui._add_label(v, "On the champion card: " + str(host.db().items[half]["text"]), 12, Host.UITheme.GOLD_DIM)
		hl.name = "SignatureHalf"
		hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hl.custom_minimum_size.x = 220
	if not host.prog().signature_owned(id):
		ui._add_label(v, host.prog().why_no_signature(id), 12, Host.UITheme.FAINT).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		return
	var on = host.prog().signature_on(id)
	var b = ui._add_button(v, "Switch off" if on else "Switch on", _on_signature_toggle.bind(id, not on))
	b.name = "SignatureToggle"
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN

func _on_signature_toggle(id, on):
	host.prog().set_signature_on(id, on)
	ui.saves.save(ui.PROFILE, ui.profile)
	host.refresh_champion(id)

# Relic sets (src/content/relic_sets.gd): which sets the equipped relics belong to and the bonuses they turn on.
func _relic_set_lines(body, equipped):
	var sets = Host.RelicSets.progress(host.db(), equipped)
	for st in sets:
		var row = HBoxContainer.new()
		row.name = "RelicSet"
		row.add_theme_constant_override("separation", 10)
		body.add_child(row)
		row.add_child(Host.StatIcon.make("gem", 20, Host.UITheme.GOLD if st["active"] else Host.UITheme.DIM))
		var col = VBoxContainer.new()
		col.add_theme_constant_override("separation", 0)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		Host.UITheme.heading(ui._add_label(col, "SET: %s  %d / %d" % [st["name"].to_upper(), int(st["have"]), int(st["size"])], 12), 12,
			Host.UITheme.GOLD if st["active"] else Host.UITheme.DIM, 1, 700)
		for b in st["bonuses"]:
			var l = ui._add_label(col, "%s %d relics: %s" % ["ON" if b["active"] else "-", int(b["count"]), b["text"]], 12,
				Host.UITheme.TEXT if b["active"] else Host.UITheme.FAINT)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

# Saved relic builds: name the current loadout and switch between builds outside an adventure.
func _builds_section(body, id):
	Host.UITheme.caption(ui._add_label(body, "SAVED BUILDS", 13))
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	body.add_child(row)
	var name_box = LineEdit.new()
	name_box.placeholder_text = "Build name"
	name_box.custom_minimum_size.x = 220 if not host.upright_pages() else 0
	name_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL if host.upright_pages() else Control.SIZE_FILL
	name_box.max_length = 30
	row.add_child(name_box)
	ui._add_button(row, "Save current relics", _on_save_build.bind(id, name_box))
	var builds = host.prog().relic_builds(id)
	if builds.is_empty():
		ui._add_label(body, "No saved builds yet. Equip relics, name the build and save it.", 13, Host.UITheme.DIM)
	for i in range(builds.size()):
		var b = builds[i]
		var line = HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		body.add_child(line)
		var names = []
		for rid in b["relics"]:
			if str(rid) != "":
				names.append(host.db().relics.get(rid, {}).get("name", "(missing relic)"))
		var l = ui._add_label(line, "%s:  %s" % [b["name"], ", ".join(PackedStringArray(names)) if not names.is_empty() else "(no relics)"], 13)
		# the names wrap beside the two buttons (a fixed 420 ran the adventure options page 98 px past a 1280 window)
		l.custom_minimum_size.x = 0 if host.upright_pages() else 240
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ui._add_button(line, "Equip", _on_apply_build.bind(id, i))
		ui._add_button(line, "Delete", _on_delete_build.bind(id, i))

func _on_save_build(id, name_box):
	ui.message = host.prog().save_relic_build(id, name_box.text)
	if ui.message == "":
		ui.message = "Build saved."
		ui.saves.save(ui.PROFILE, ui.profile)
	host.refresh_champion(id)

func _on_apply_build(id, index):
	var problems = host.prog().apply_relic_build(id, index)
	ui.message = "Build equipped." if problems.is_empty() else "Equipped what was possible. " + " ".join(PackedStringArray(problems))
	ui.saves.save(ui.PROFILE, ui.profile)
	host.refresh_champion(id)

func _on_delete_build(id, index):
	host.prog().delete_relic_build(id, index)
	ui.saves.save(ui.PROFILE, ui.profile)
	host.refresh_champion(id)

func _relic_ids():
	var out = []
	for rid in host.db().relics:
		if str(rid).contains(Host.RelicRanks.SEP):   # upgraded relics are built from these, not listed
			continue
		if int(ui.profile["relics"].get(rid, 0)) > 0 or (ui.profile.get("sandbox", false) and not RelicForge.is_forged(rid)):
			out.append(rid)
	return out

func _on_upgrade_relic(champ_id, relic_id):
	ui.message = host.prog().why_cannot_upgrade_relic(relic_id)
	if ui.message == "":
		host.prog().upgrade_relic(relic_id)
		ui.sfx("gem")
		ui.message = "%s upgraded." % host.db().relics[relic_id]["name"]
		ui.save_profile()
	host.refresh_champion(champ_id)
