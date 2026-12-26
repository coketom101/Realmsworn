extends RefCounted
# The Relic Forge page (Collection > Relic Forge): design a relic from parts and forge it with the materials bosses
# drop. Rules: src/progression/relic_forge.gd, pictures: src/ui/forge_art.gd.
# One side shows the relic as it stands (picture, name, rules text, cost, FORGE), the other the parts, one question at
# a time: when it works, what it does, how it is bound, and an optional crown. A design is whole at every moment: a part
# that no longer goes with a new choice changes to one that does. "Yours" lists the relics made so far.
const UITheme = preload("res://src/ui/ui_theme.gd")
const RelicForge = preload("res://src/progression/relic_forge.gd")
const ForgeArt = preload("res://src/ui/forge_art.gd")
const MenuFx = preload("res://src/ui/menu_fx.gd")

const TABS = [["moment", "When"], ["rune", "What"], ["binding", "How"], ["second", "Crown"], ["yours", "Yours"]]
const ASK = {"moment": "When does it work?", "rune": "What does it do?", "binding": "How is it bound? A binding makes it stronger, at a cost.",
	"second": "Add a second rune? It needs a Crown Shard and makes the relic Legendary.", "yours": "Relics you have forged. Wear them on a champion's Relics page."}
const OFTEN = {0: "Often: small effects", 1: "Now and then: fair effects", 3: "Rarely: big effects", 4: "Once at most: huge effects"}
const TILE_MIN = 236.0
const MATERIAL_W = 142.0
const PHONE_MATERIAL_W = 152.0   # bigger letters
const EPIC = Color("#c79bff")
const SHORT = Color("#ff8a78")   # a cost you can't pay yet

var ui
var menus
var parts = {"moment": "horn", "rune": "flame", "binding": "plain", "second": ""}
var own_name = ""
var tab = "moment"
var trade_from = ""      # the material a tap picked to trade away
var melting = ""         # the relic whose Melt was pressed once
var renaming = ""
var rng = RandomNumberGenerator.new()   # "Surprise me" only: nothing in a run depends on it
var _purse
var _relic_box
var _tab_row
var _ask
var _list

func _init(main_ui, menu_screens):
	ui = main_ui
	menus = menu_screens

func _prog():
	return ui.progression

func show():
	ui.screen = "forge"
	ui.feature_look("forge")
	trade_from = ""
	melting = ""
	renaming = ""
	var page = menus.hub_page("Collection", "collection", "forge")
	var upright = menus.upright_pages()
	_purse = VBoxContainer.new()
	_purse.name = "ForgeMaterials"
	_purse.add_theme_constant_override("separation", 6)
	page.add_child(_purse)
	var body = VBoxContainer.new() if upright else HBoxContainer.new()
	body.name = "ForgeBody"
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	if upright:   # one long page: the parts would have only a slit left under the rest
		var whole = ScrollContainer.new()
		whole.name = "ForgeScroll"
		whole.size_flags_vertical = Control.SIZE_EXPAND_FILL
		whole.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		page.add_child(whole)
		body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		whole.add_child(body)
	else:
		page.add_child(body)
	_relic_box = PanelContainer.new()
	_relic_box.name = "ForgeRelic"
	_relic_box.add_theme_stylebox_override("panel", UITheme.glass())
	if not upright:
		_relic_box.custom_minimum_size.x = clampf(menus.page_w() * 0.30, 300.0, 420.0)
	body.add_child(_relic_box)
	var right = VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	body.add_child(right)
	_tab_row = HFlowContainer.new()
	_tab_row.name = "ForgeTabs"
	_tab_row.add_theme_constant_override("h_separation", 6)
	_tab_row.add_theme_constant_override("v_separation", 6)
	right.add_child(_tab_row)
	_ask = ui._add_label(right, "", 14, UITheme.DIM)
	_ask.name = "ForgeAsk"
	var scroll = right
	if not upright:
		scroll = ScrollContainer.new()
		scroll.name = "ForgeScroll"
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		right.add_child(scroll)
	_list = GridContainer.new()
	_list.name = "ForgeParts"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("h_separation", 8)
	_list.add_theme_constant_override("v_separation", 8)
	scroll.add_child(_list)
	refresh()
	ui.render_count += 1

func refresh():
	_draw_purse()
	_draw_relic()
	_draw_tabs()
	_draw_list()

func _empty(box):
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()

func _icon(parent, path, side) -> TextureRect:
	var t = TextureRect.new()
	t.texture = load(path)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(side, side)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t

func _words(parent, text, font_size, color, wrap = true) -> Label:
	var l = ui._add_label(parent, text, font_size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

# ---------- the materials ----------
func _draw_purse():
	_empty(_purse)
	var row = HFlowContainer.new()
	row.name = "ForgePurse"
	row.add_theme_constant_override("h_separation", 6)
	row.add_theme_constant_override("v_separation", 6)
	_purse.add_child(row)
	for key in RelicForge.MATERIALS:
		var m = RelicForge.MATERIALS[key]
		var w = MATERIAL_W
		if menus.upright_pages():   # all in one row: the number only, a tap names it
			w = floor((menus.page_w() - 6.0 * (RelicForge.MATERIALS.size() - 1)) / RelicForge.MATERIALS.size())
		elif UITheme.phone_pages:
			w = PHONE_MATERIAL_W
		else:   # they share out the row
			w = max(MATERIAL_W, floor((menus.page_w() - 6.0 * (RelicForge.MATERIALS.size() - 1)) / RelicForge.MATERIALS.size()))
		var b = _tile(row, Vector2(w, 46), key == trade_from)
		b.name = "Material_" + key
		b.tooltip_text = "%s: %s" % [m["name"], _where(key)]
		b.pressed.connect(_on_material.bind(key))
		var line = b.get_node("Line")
		var tight = menus.upright_pages()   # seven side by side: a smaller picture, so three numbers fit beside it
		_icon(line, ForgeArt.piece(m["art"]), 26 if tight else 34)
		if tight:
			line.add_theme_constant_override("separation", 3)
			line.offset_left = 5
			line.offset_right = -3
		var have = int(_prog().currency(key))
		var col = VBoxContainer.new()
		col.add_theme_constant_override("separation", -3)
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(col)
		UITheme.heading(_words(col, "%dk" % (have / 1000) if tight and have >= 1000 else UITheme.amount(have), 17, UITheme.TEXT, false), 17, Color(m["colour"]), 1, 700)
		if not menus.upright_pages():
			_words(col, m["name"], 12, UITheme.DIM, false)
	if trade_from == "":
		return
	var trade = HFlowContainer.new()
	trade.name = "ForgeTrade"
	trade.add_theme_constant_override("h_separation", 6)
	trade.add_theme_constant_override("v_separation", 6)
	_purse.add_child(trade)
	_words(trade, "Trade %d %s for 1:" % [RelicForge.TRADE, RelicForge.MATERIALS[trade_from]["name"]], 14, UITheme.TEXT, false).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for key in RelicForge.COMMON:
		if key == trade_from:
			continue
		var b = ui._add_button(trade, RelicForge.MATERIALS[key]["name"], _on_trade.bind(key))
		b.name = "TradeFor_" + key
		b.custom_minimum_size = Vector2(0, 0)
		b.disabled = _prog().currency(trade_from) < RelicForge.TRADE
		UITheme.chip(b, false)

func _where(key) -> String:
	if key == RelicForge.CROWN:
		return "from giants, secret bosses and the last boss of a Nightmare"
	return "from bosses of " + ", ".join(PackedStringArray(RelicForge.LANDS[key]))

func _on_material(key):
	ui.sfx("select")
	if key == RelicForge.CROWN:
		_say("Crown Shards come %s." % _where(key))
		return
	trade_from = "" if trade_from == key else key
	_draw_purse()

func _on_trade(to):
	if RelicForge.trade(_prog(), trade_from, to):
		ui.save_profile()
	refresh()

func _say(text):
	if ui.toasts != null:
		ui.toasts.say(text)

# ---------- the relic as it stands ----------
func _draw_relic():
	_empty(_relic_box)
	var compact = UITheme.phone_pages   # the picture beside the name: a phone page has no room for it above
	var relic = RelicForge.build(parts)
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_relic_box.add_child(v)
	var name_box = LineEdit.new()
	name_box.name = "ForgeName"
	name_box.text = own_name
	name_box.placeholder_text = RelicForge.default_name(parts)
	name_box.max_length = RelicForge.NAME_MAX
	name_box.alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_box.tooltip_text = "Give it a name of its own"
	name_box.text_changed.connect(func(t): own_name = t)
	if compact:
		v.add_child(name_box)
	var top = HBoxContainer.new() if compact else VBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	top.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(top)
	var side = 116.0 if compact else clampf(ui.size.y - 550.0 if ui.is_inside_tree() else 0.0, 190.0, _relic_box.custom_minimum_size.x - 32.0)
	var pic = ForgeArt.Picture.new().setup(parts, side)
	pic.name = "ForgePicture"
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top.add_child(pic)
	if not compact:
		top.add_child(name_box)
	var words = VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 5)
	top.add_child(words)
	var kind = UITheme.caption(_words(words, "%s relic" % str(relic["rarity"]), 12, UITheme.DIM, false), UITheme.GOLD if relic["rarity"] == "legendary" else EPIC)
	var text = _words(words, relic["text"], 16 if not compact else 14, UITheme.TEXT)
	text.name = "ForgeText"
	if not compact:
		kind.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var cost = HFlowContainer.new()
	cost.name = "ForgeCost"
	cost.alignment = FlowContainer.ALIGNMENT_CENTER if not compact else FlowContainer.ALIGNMENT_BEGIN
	cost.add_theme_constant_override("h_separation", 10)
	cost.add_theme_constant_override("v_separation", 2)
	v.add_child(cost)
	for r in RelicForge.rows(RelicForge.cost_of(parts)):
		var have = _prog().currency(r[0])
		var one = HBoxContainer.new()
		one.add_theme_constant_override("separation", 3)
		one.tooltip_text = RelicForge.MATERIALS[r[0]]["name"]
		cost.add_child(one)
		_icon(one, ForgeArt.piece(RelicForge.MATERIALS[r[0]]["art"]), 26)
		_words(one, "%s/%d" % [UITheme.amount(have), r[1]], 15, UITheme.TEXT if have >= r[1] else SHORT, false)
	var why = RelicForge.why_cannot_forge(_prog(), parts)
	var foot = HBoxContainer.new()
	foot.add_theme_constant_override("separation", 8)
	v.add_child(foot)
	var luck = ui._add_button(foot, "Surprise me", _on_surprise)
	luck.name = "ForgeSurprise"
	luck.custom_minimum_size.x = 0
	luck.tooltip_text = "Put a relic together at random"
	var go = UITheme.primary(ui._add_button(foot, "Forge", _on_forge))
	go.name = "ForgeGo"
	go.custom_minimum_size.x = 0
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go.disabled = why != ""
	go.tooltip_text = why
	var mine = _prog().owned(RelicForge.id_of(parts)) > 0
	var hint = _words(v, "Yours. Wear it on a champion's Relics page." if mine else (why if why != "" else "Yours for good, for every champion."), 13,
		UITheme.READY if mine else (UITheme.DIM if why == "" else SHORT))
	hint.name = "ForgeWhy"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _on_surprise():
	ui.sfx("select")
	var moment = _any(RelicForge.MOMENTS.keys())
	var rune = _any(_open_runes(moment))
	var binding = _any(RelicForge.BINDINGS.keys().filter(func(b): return RelicForge.why_not_binding(moment, [rune], b) == ""))
	parts = {"moment": moment, "rune": rune, "binding": binding, "second": ""}
	own_name = ""
	refresh()

func _any(list):
	return list[rng.randi_range(0, list.size() - 1)]

func _open_runes(moment) -> Array:
	return RelicForge.RUNES.keys().filter(func(r): return RelicForge.why_not_rune(moment, r) == "")

func _on_forge():
	var id = RelicForge.forge(_prog(), parts, own_name)
	if id == "":
		return
	ui.goals.record_event({"relics_forged": 1}, ui.local_now())
	ui.save_profile()
	ui.sfx("equip")
	own_name = ""
	refresh()
	MenuFx.forged(ui, id, ForgeArt.glow(parts["rune"]), _relic_box)
	_say("Forged: %s. Wear it on any champion's Relics page." % ui.db.relics[id]["name"])

# ---------- the parts ----------
func _draw_tabs():
	_empty(_tab_row)
	var mine = RelicForge.owned_ids(ui.profile).size()
	for t in TABS:
		var b = ui._add_button(_tab_row, t[1] if t[0] != "yours" or mine == 0 else "%s  %d" % [t[1], mine], set_tab.bind(t[0]))
		b.name = "ForgeTab_" + t[0]
		b.custom_minimum_size = Vector2(0, 0)
		UITheme.tab(b, tab == t[0])

func set_tab(id):
	tab = id
	melting = ""
	renaming = ""
	_draw_tabs()
	_draw_list()

func _draw_list():
	_empty(_list)
	_ask.text = ASK[tab]
	_list.columns = 1
	if tab == "yours":
		_draw_yours()
		return
	var room = menus.page_w() - (0.0 if menus.upright_pages() else _relic_box.custom_minimum_size.x + 12.0) - 16.0
	_list.columns = 2 if menus.upright_pages() else clampi(int(room / TILE_MIN), 2, 4)
	var w = floor((room - 8.0 * (_list.columns - 1)) / _list.columns)
	for id in _choices():
		_part_tile(id, w)

func _choices() -> Array:
	match tab:
		"moment": return RelicForge.MOMENTS.keys()
		"binding": return RelicForge.BINDINGS.keys()
		"second": return [""] + RelicForge.RUNES.keys()
	return RelicForge.RUNES.keys()

# A part to pick: its picture, what it is, what it would do here, and the material it takes. One that doesn't go with
# the parts before it is dim and says why.
func _part_tile(id, w):
	var no = _why_not(id)
	var tall = 1.0   # the rows share out what room a PC window has
	if not UITheme.phone_pages and ui.is_inside_tree():
		var rows = ceil(float(_choices().size()) / _list.columns)
		tall = clampf(((ui.size.y - 236.0) / rows - 8.0) / 82.0, 1.0, 1.3)
	var tile = _tile(_list, Vector2(w, (82.0 if not menus.upright_pages() else 100.0) * tall), parts[tab] == id)
	tile.name = "ForgePart_" + (id if id != "" else "none")
	tile.disabled = no != ""
	tile.tooltip_text = no if no != "" else _hint(id)
	tile.pressed.connect(choose.bind(id))
	var line = tile.get_node("Line")
	var art = {"moment": ForgeArt.vessel(id), "binding": ForgeArt.chain(id)}.get(tab, ForgeArt.gem(id))
	if id != "":
		_icon(line, art, 54.0 * min(tall, 1.1) if not menus.upright_pages() else 44.0)
	var col = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 0)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(col)
	var entry = {"moment": RelicForge.MOMENTS, "binding": RelicForge.BINDINGS}.get(tab, RelicForge.RUNES).get(id, {"label": "No crown", "mat": ""})
	var label = _words(col, entry["label"], 14, UITheme.TEXT)
	var hint = _words(col, no if no != "" else _hint(id), 12, UITheme.DIM if no == "" else SHORT)
	# a name that takes two lines leaves room for one line under it (the tile's own size is fixed)
	var icon_w = 0.0 if id == "" else (54.0 * min(tall, 1.1) if not menus.upright_pages() else 44.0) + 8.0
	var words_w = w - 16.0 - icon_w - (32.0 if entry["mat"] != "" else 0.0)
	var name_w = label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x
	hint.max_lines_visible = 1 if name_w > words_w and tall == 1.0 else 2
	hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if no != "":
		tile.modulate = Color(1, 1, 1, 0.5)
	if entry["mat"] != "":
		var price = VBoxContainer.new()
		price.alignment = BoxContainer.ALIGNMENT_CENTER
		price.add_theme_constant_override("separation", -2)
		price.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(price)
		_icon(price, ForgeArt.piece(RelicForge.MATERIALS[entry["mat"]]["art"]), 24)
		var n = _words(price, str(RelicForge.COST[tab]), 12, UITheme.DIM, false)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _why_not(id) -> String:
	match tab:
		"rune":
			return RelicForge.why_not_rune(parts["moment"], id)
		"binding":
			return RelicForge.why_not_binding(parts["moment"], RelicForge.runes_of(parts), id)
		"second":
			return RelicForge.why_not(_with("second", id)) if id != "" else ""
	return ""

func _with(slot, id) -> Dictionary:
	var out = parts.duplicate()
	out[slot] = id
	return out

func _hint(id) -> String:
	match tab:
		"moment":
			return OFTEN[int(RelicForge.MOMENTS[id]["pace"])]
		"binding":
			return RelicForge.BINDINGS[id]["hint"]
		"second":
			if id == "":
				return "One rune is enough"
	var trial = _with(tab, id)
	var step = RelicForge.step_of(trial) - (1 if tab == "second" else 0)
	var said = RelicForge.rune_effect(id, step, RelicForge.MOMENTS[parts["moment"]].get("unit", false), parts["moment"] == "key")[0]
	return said[0].to_upper() + said.substr(1)

# A new part. Later parts that don't go with it change to ones that do, so the design stays whole.
func choose(id):
	ui.sfx("select")
	parts = _with(tab, id)
	if RelicForge.why_not_rune(parts["moment"], parts["rune"]) != "":
		parts["rune"] = _open_runes(parts["moment"])[0]
	if parts["second"] == parts["rune"] or (parts["second"] != "" and RelicForge.why_not_rune(parts["moment"], parts["second"]) != ""):
		parts["second"] = ""
	if RelicForge.why_not_binding(parts["moment"], RelicForge.runes_of(parts), parts["binding"]) != "":
		parts["binding"] = "plain"
	_draw_relic()
	_draw_list()

# ---------- the relics made so far ----------
func _draw_yours():
	var ids = RelicForge.owned_ids(ui.profile)
	if ids.is_empty():
		_words(_list, "None yet. Beat bosses for materials: every boss drops the material of its land, even when the run is lost afterwards.", 15, UITheme.TEXT).name = "ForgeNone"
	for id in ids:
		_yours_row(id)

func _yours_row(id):
	var relic = ui.db.relics[id]
	var box = PanelContainer.new()
	box.name = "Forged_" + id.replace(":", "_").replace(".", "_")
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_stylebox_override("panel", UITheme.glass())
	box.set_meta("ref_source", id)
	_list.add_child(box)
	var line = HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	box.add_child(line)
	var pic = ForgeArt.Picture.new().setup(RelicForge.parts_of(id), 76)
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(pic)
	var col = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.add_theme_constant_override("separation", 3)
	line.add_child(col)
	if renaming == id:
		var edit = LineEdit.new()
		edit.name = "ForgeRename"
		edit.text = RelicForge.own_name(ui.profile, id)
		edit.placeholder_text = RelicForge.default_name(RelicForge.parts_of(id))
		edit.max_length = RelicForge.NAME_MAX
		edit.text_submitted.connect(func(_t): _on_rename(id, edit))
		col.add_child(edit)
	else:
		UITheme.upright_wrap(UITheme.heading(_words(col, relic["name"], 17, UITheme.TEXT, false), 17, UITheme.GOLD if relic["rarity"] == "legendary" else UITheme.TEXT, 1, 700))
	_words(col, relic["text"], 14, UITheme.DIM)
	var rank = _prog().relic_rank(id)
	if rank > 1:
		_words(col, "Level %d" % rank, 13, UITheme.GOLD, false)
	var acts = VBoxContainer.new()
	acts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	acts.add_theme_constant_override("separation", 6)
	line.add_child(acts)
	var named = ui._add_button(acts, "Save" if renaming == id else "Rename", _on_rename.bind(id, col.get_node_or_null("ForgeRename")))
	named.name = "ForgeRenameButton"
	named.custom_minimum_size.x = 104
	var melt = ui._add_button(acts, "Melt" if melting != id else "Really melt", _on_melt.bind(id))
	melt.name = "ForgeMelt"
	melt.custom_minimum_size.x = 104
	melt.tooltip_text = "Break it up for %s" % RelicForge.words(RelicForge.melt_value(id))
	if melting == id:
		_words(col, "Gives back %s. The relic and its levels are gone for good." % RelicForge.words(RelicForge.melt_value(id)), 13, SHORT)

func _on_rename(id, edit):
	if renaming != id:
		renaming = id
		melting = ""
	else:
		RelicForge.rename(ui.db, ui.profile, id, edit.text)
		ui.save_profile()
		renaming = ""
	_draw_list()

func _on_melt(id):
	if melting != id:
		melting = id
		renaming = ""
		_draw_list()
		return
	var back = RelicForge.melt(_prog(), id)
	melting = ""
	ui.save_profile()
	refresh()
	_say("Melted down: %s." % RelicForge.words(back))

# A flat button with a row for pictures and words ("Line") that fills it.
func _tile(parent, room: Vector2, chosen: bool) -> Button:
	var b = Button.new()
	b.custom_minimum_size = room
	UITheme.choice_box(b, chosen)
	var line = HBoxContainer.new()
	line.name = "Line"
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override("separation", 8)
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.offset_left = 8
	line.offset_right = -8
	b.add_child(line)
	parent.add_child(b)
	return b
